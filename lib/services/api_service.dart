import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../models/api_result.dart';
import '../models/provider.dart';
import '../models/request_params.dart';

/// 带官方错误码语义的异常。
class ApiException implements Exception {
  ApiException({
    this.statusCode,
    required this.message,
    this.type,
    this.code,
    this.requestId,
  });

  final int? statusCode;
  final String message;
  final String? type;
  final String? code;
  final String? requestId;

  /// 面向用户的中文提示。
  String get friendlyMessage {
    if (code == 'moderation_blocked') {
      return '内容被审核拦截，请调整提示词或输入图片后重试';
    }
    if (type == 'image_generation_user_error') {
      return '请求参数或输入不被接受：$message';
    }
    switch (statusCode) {
      case 400:
        return '请求无效：$message';
      case 401:
        return 'API Key 无效或权限不足，请检查密钥';
      case 403:
        return '无权访问该模型，可能需要完成组织验证';
      case 404:
        return '模型或端点不存在，请检查模型 ID 与路径';
      case 413:
        return '上传内容过大，单文件需小于 50MB';
      case 429:
        return '触发限流或额度不足，请稍后重试';
      default:
        final int? s = statusCode;
        if (s != null && s >= 500) return '服务端错误（$s），请稍后重试';
    }
    return message;
  }

  @override
  String toString() => friendlyMessage;
}

/// 封装官方 `/v1/images/generations` 与 `/v1/images/edits`。
class ApiService {
  ApiService(this.config, {http.Client? client})
    : _client = client ?? http.Client();

  final ProviderConfig config;
  final http.Client _client;

  static const Duration _timeout = Duration(minutes: 5);

  /// 文生图（application/json）。
  Future<ApiResult> generate(
    RequestParams p, {
    void Function(Uint8List bytes)? onPartial,
  }) async {
    final http.Request req = http.Request(
      'POST',
      config.buildUri('images/generations'),
    );
    req.headers.addAll(config.jsonHeaders());
    req.body = jsonEncode(p.toGenerateJson(sendModel: config.sendModelField));
    return _dispatch(req, params: p, onPartial: onPartial);
  }

  /// 图像编辑。
  ///
  /// [useJson] = true 使用官方参考页的 application/json + `images[].image_url`（data URL）；
  /// false 使用兼容性最好的 multipart/form-data（`image[]` / `mask` / `markup` 文件）。
  Future<ApiResult> edit(
    RequestParams p, {
    required bool useJson,
    void Function(Uint8List bytes)? onPartial,
  }) async {
    final Uri uri = config.buildUri('images/edits');

    if (useJson) {
      final http.Request req = http.Request('POST', uri);
      req.headers.addAll(config.jsonHeaders());
      req.body = jsonEncode(p.toEditJson(sendModel: config.sendModelField));
      return _dispatch(req, params: p, onPartial: onPartial);
    }

    final http.MultipartRequest req = http.MultipartRequest('POST', uri);
    req.headers.addAll(config.baseHeaders());
    req.fields.addAll(
      p.toEditMultipartFields(sendModel: config.sendModelField),
    );
    for (final PickedImage img in p.images) {
      req.files.add(_part('image[]', img));
    }
    final PickedImage? msk = p.mask;
    if (msk != null) req.files.add(_part('mask', msk));
    final PickedImage? mk = p.markup;
    if (mk != null) req.files.add(_part('markup', mk));
    return _dispatch(req, params: p, onPartial: onPartial);
  }

  http.MultipartFile _part(String field, PickedImage img) {
    return http.MultipartFile.fromBytes(
      field,
      img.bytes,
      filename: img.name,
      contentType: MediaType.parse(img.mimeType),
    );
  }

  Future<ApiResult> _dispatch(
    http.BaseRequest request, {
    required RequestParams params,
    void Function(Uint8List bytes)? onPartial,
  }) async {
    late final http.StreamedResponse resp;
    try {
      resp = await _client.send(request).timeout(_timeout);
    } on TimeoutException {
      throw ApiException(message: '请求超时，请稍后重试');
    } catch (e) {
      throw ApiException(message: '网络请求失败：$e');
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final String body = await resp.stream.transform(utf8.decoder).join();
      throw _errorFrom(resp.statusCode, body, resp.headers);
    }

    if (params.stream) {
      return _readStream(resp, params, onPartial);
    }
    final String body = await resp.stream.transform(utf8.decoder).join();
    return _successFrom(body, params.outputFormat);
  }

  /// 解析 SSE：`image_generation.partial_image` / `image_edit.partial_image`
  /// 与 `image_generation.completed` / `image_edit.completed`。
  Future<ApiResult> _readStream(
    http.StreamedResponse resp,
    RequestParams params,
    void Function(Uint8List bytes)? onPartial,
  ) async {
    final Stream<String> lines = resp.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    String event = '';
    final StringBuffer buffer = StringBuffer();

    ApiResult? consume() {
      if (buffer.isEmpty) return null;
      final String data = buffer.toString().trim();
      buffer.clear();
      final ApiResult? r = _handleSse(event, data, params, onPartial);
      event = '';
      return r;
    }

    await for (final String line in lines) {
      if (line.isEmpty) {
        final ApiResult? r = consume();
        if (r != null) return r;
        continue;
      }
      if (line.startsWith(':')) continue;
      if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        buffer.writeln(line.substring(5).trim());
      }
    }
    final ApiResult? r = consume();
    if (r != null) return r;
    throw ApiException(message: '流式响应已结束，但未收到完成事件。');
  }

  ApiResult? _handleSse(
    String event,
    String data,
    RequestParams params,
    void Function(Uint8List bytes)? onPartial,
  ) {
    if (data.isEmpty || data == '[DONE]') return null;
    try {
      final dynamic decoded = jsonDecode(data);
      if (decoded is! Map) return null;
      final String? b64 = decoded['b64_json'] as String?;
      if (b64 == null || b64.isEmpty) return null;
      final Uint8List bytes = base64Decode(b64);
      final String type = (decoded['type'] as String?) ?? '';
      final bool completed =
          event.endsWith('completed') || type.endsWith('.completed');
      if (completed) {
        final Map<String, dynamic> raw = <String, dynamic>{
          'created': decoded['created'] ?? 0,
          'usage': decoded['usage'],
          'data': <Map<String, dynamic>>[
            <String, dynamic>{'b64_json': b64},
          ],
        };
        return ApiResult(
          images: <GeneratedImage>[
            GeneratedImage(bytes: bytes, format: params.outputFormat),
          ],
          raw: raw,
          created: (decoded['created'] as num?)?.toInt() ?? 0,
        );
      }
      onPartial?.call(bytes);
    } catch (_) {
      // 忽略无法解析的心跳或占位事件。
    }
    return null;
  }

  ApiResult _successFrom(String body, String requestedFormat) {
    late final Map<String, dynamic> obj;
    try {
      final dynamic decoded = jsonDecode(body);
      if (decoded is! Map) {
        throw const FormatException('response is not an object');
      }
      obj = Map<String, dynamic>.from(decoded);
    } catch (e) {
      final String snippet = body.length > 200
          ? '${body.substring(0, 200)}…'
          : body;
      throw ApiException(message: '响应不是合法 JSON：$snippet');
    }

    final String fmt = (obj['output_format'] as String?) ?? requestedFormat;
    final List<dynamic> data = (obj['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<GeneratedImage> images = <GeneratedImage>[];
    for (final dynamic d in data) {
      if (d is! Map) continue;
      final String? b64 = d['b64_json'] as String?;
      if (b64 != null && b64.isNotEmpty) {
        images.add(
          GeneratedImage(
            bytes: base64Decode(b64),
            format: fmt,
            revisedPrompt: d['revised_prompt'] as String?,
          ),
        );
      }
    }
    if (images.isEmpty) {
      throw ApiException(
        message: '响应中没有图像数据',
      );
    }
    return ApiResult(
      images: images,
      raw: obj,
      created: (obj['created'] as num?)?.toInt() ?? 0,
    );
  }

  ApiException _errorFrom(
    int status,
    String body,
    Map<String, String> headers,
  ) {
    String message = body.isEmpty ? 'HTTP $status' : body;
    String? type;
    String? code;
    try {
      final dynamic decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        final Map<dynamic, dynamic> e = Map<dynamic, dynamic>.from(
          decoded['error'] as Map,
        );
        message = (e['message'] as String?) ?? message;
        type = e['type'] as String?;
        code = e['code'] as String?;
      }
    } catch (_) {
      // 非 JSON 错误体，保留原文。
    }
    if (message.length > 500) message = '${message.substring(0, 500)}…';
    return ApiException(
      statusCode: status,
      message: message,
      type: type,
      code: code,
      requestId: headers['x-request-id'],
    );
  }

  void dispose() => _client.close();
}

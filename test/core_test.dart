import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gpt_image_studio/models/api_result.dart';
import 'package:gpt_image_studio/models/constants.dart';
import 'package:gpt_image_studio/models/provider.dart';
import 'package:gpt_image_studio/models/request_params.dart';
import 'package:gpt_image_studio/services/api_service.dart';

PickedImage _png({bool rgba = true}) {
  final Uint8List b = Uint8List(40);
  b.setRange(0, 8, <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  b[8] = 0;
  b[9] = 0;
  b[10] = 0;
  b[11] = 13;
  b.setRange(12, 16, <int>[0x49, 0x48, 0x44, 0x52]); // IHDR
  b[25] = rgba ? 6 : 2;
  return PickedImage(name: 'mask.png', bytes: b);
}

void main() {
  group('模型清单（官方核实）', () {
    test('仅包含 2 / 2.5 / 2.6 系列，共 8 个 ID', () {
      expect(ApiConstants.models.length, 8);
      final Set<String> ids = ApiConstants.models
          .map((ImageModelInfo m) => m.id)
          .toSet();
      expect(ids, <String>{
        'gpt-image-2',
        'gpt-image-2-2026-04-21',
        'gpt-image-2.5-sunburst',
        'gpt-image-2.5-sunburst-2026-09-08',
        'gpt-image-2.5-flare',
        'gpt-image-2.5-flare-2026-09-08',
        'gpt-image-2.6-sunburst',
        'gpt-image-2.6-flare',
      });
      expect(ids.any((String id) => id.contains('gpt-image-1')), isFalse);
      expect(ids.any((String id) => id.contains('dall-e')), isFalse);
    });

    test('xhigh / max 仅 2.5 系列支持', () {
      expect(
        ApiConstants.qualitiesFor('gpt-image-2.5-flare'),
        containsAll(<String>['xhigh', 'max']),
      );
      expect(
        ApiConstants.qualitiesFor('gpt-image-2.6-flare'),
        isNot(contains('xhigh')),
      );
      expect(ApiConstants.qualitiesFor('gpt-image-2'), isNot(contains('max')));
    });
  });

  group('自定义尺寸校验', () {
    test('合法尺寸通过', () {
      expect(ApiConstants.validateCustomSize('1536x864'), isNull);
      expect(ApiConstants.validateCustomSize('1024x1024'), isNull);
      expect(ApiConstants.validateCustomSize('auto'), isNull);
    });

    test('非法尺寸被拒绝', () {
      expect(ApiConstants.validateCustomSize('100x100'), isNotNull);
      expect(ApiConstants.validateCustomSize('abc'), isNotNull);
      expect(ApiConstants.validateCustomSize('4000x1024'), isNotNull);
      expect(ApiConstants.validateCustomSize('64x10000'), isNotNull);
    });
  });

  group('生图参数序列化', () {
    test('覆盖全部核心字段', () {
      final RequestParams p = RequestParams();
      p.prompt = '  a cute otter  ';
      p.model = 'gpt-image-2.6-flare';
      p.n = 3;
      p.size = '1536x1024';
      p.quality = 'high';
      p.background = 'auto';
      p.outputFormat = 'webp';
      p.outputCompression = 70;
      p.moderation = 'low';
      p.complexity = 'high';
      p.stream = true;
      p.partialImages = 2;
      p.safetyIdentifier = 'user-1234';

      final Map<String, dynamic> j = p.toGenerateJson();
      expect(j['model'], 'gpt-image-2.6-flare');
      expect(j['prompt'], 'a cute otter');
      expect(j['n'], 3);
      expect(j['size'], '1536x1024');
      expect(j['quality'], 'high');
      expect(j['background'], 'auto');
      expect(j['output_format'], 'webp');
      expect(j['output_compression'], 70);
      expect(j['moderation'], 'low');
      expect(j['complexity'], 'high');
      expect(j['stream'], true);
      expect(j['partial_images'], 2);
      expect(j['safety_identifier'], 'user-1234');
      expect(j.containsKey('frame_count'), isFalse);
      expect(j.containsKey('svg'), isFalse);
    });

    test('GIF 附加帧参数且不发送压缩率', () {
      final RequestParams p = RequestParams()..prompt = 'loop';
      p.outputFormat = 'gif';
      p.frameCount = 12;
      p.frameDurationMs = 120;
      final Map<String, dynamic> j = p.toGenerateJson();
      expect(j['frame_count'], 12);
      expect(j['frame_duration_ms'], 120);
      expect(j.containsKey('output_compression'), isFalse);
    });

    test('SVG 附加 svg 对象', () {
      final RequestParams p = RequestParams()..prompt = 'icon';
      p.outputFormat = 'svg';
      p.svgModel = 'o3';
      p.svgReasoningEffort = 'high';
      final Map<String, dynamic> j = p.toGenerateJson();
      expect(j['svg'], <String, dynamic>{
        'model': 'o3',
        'reasoning': <String, dynamic>{'effort': 'high'},
      });
    });

    test('Azure 模式不发送 model 字段', () {
      final RequestParams p = RequestParams()..prompt = 'x';
      expect(p.toGenerateJson(sendModel: false).containsKey('model'), isFalse);
    });
  });

  group('编辑参数序列化', () {
    test('JSON 形式包含 images / mask / markup 的 data URL', () {
      final RequestParams p = RequestParams()..prompt = 'recolor';
      p.images.add(_png());
      p.mask = _png();
      final Map<String, dynamic> j = p.toEditJson();
      expect(j['images'], isA<List<dynamic>>());
      expect((j['images'] as List<dynamic>).length, 1);
      final String url =
          (j['images'] as List<dynamic>).first['image_url'] as String;
      expect(url, startsWith('data:image/png;base64,'));
      expect(j['mask'], isA<Map<String, dynamic>>());
    });

    test('multipart 字段不含嵌套对象', () {
      final RequestParams p = RequestParams()..prompt = 'recolor';
      p.images.add(_png());
      p.mask = _png();
      final Map<String, String> f = p.toEditMultipartFields();
      expect(f['prompt'], 'recolor');
      expect(f.containsKey('images'), isFalse);
      expect(f.containsKey('mask'), isFalse);
      expect(f['output_format'], 'png');
    });
  });

  group('参数校验', () {
    test('缺少提示词 / 原图', () {
      expect(RequestParams().validate(isEdit: false), isNotNull);
      final RequestParams p = RequestParams()..prompt = 'x';
      expect(p.validate(isEdit: true), isNotNull);
    });

    test('透明背景需 png / webp', () {
      final RequestParams p = RequestParams()..prompt = 'x';
      p.background = 'transparent';
      p.outputFormat = 'jpeg';
      expect(p.validate(isEdit: false), contains('透明背景'));
    });

    test('SVG 要求 n=1，GIF 不支持流式', () {
      final RequestParams svg = RequestParams()..prompt = 'x';
      svg.outputFormat = 'svg';
      svg.n = 2;
      expect(svg.validate(isEdit: false), contains('n = 1'));

      final RequestParams gif = RequestParams()..prompt = 'x';
      gif.outputFormat = 'gif';
      gif.stream = true;
      expect(gif.validate(isEdit: false), contains('流式'));
    });

    test('mask 与 markup 互斥', () {
      final RequestParams p = RequestParams()..prompt = 'x';
      p.images.add(_png());
      p.mask = _png();
      p.markup = _png();
      expect(p.validate(isEdit: true), contains('不能同时使用'));
    });
  });

  group('提供商 URL 与鉴权', () {
    test('OpenAI 官方', () {
      final ProviderConfig c = ProviderConfig()..apiKey = 'sk-test';
      expect(
        c.buildUri('images/generations').toString(),
        'https://api.openai.com/v1/images/generations',
      );
      expect(c.jsonHeaders()['Authorization'], 'Bearer sk-test');
      expect(c.sendModelField, isTrue);
    });

    test('自定义中转自动补 /v1', () {
      final ProviderConfig c = ProviderConfig(kind: ProviderKind.custom)
        ..apiKey = 'k'
        ..baseUrl = 'https://relay.example.com/';
      expect(
        c.buildUri('images/edits').toString(),
        'https://relay.example.com/v1/images/edits',
      );
    });

    test('Azure 部署路径 + api-key 头', () {
      final ProviderConfig c = ProviderConfig(kind: ProviderKind.azure)
        ..apiKey = 'azure-key'
        ..azureResource = 'my-res'
        ..azureDeployment = 'gpt-image-dep';
      final Uri u = c.buildUri('images/generations');
      expect(u.host, 'my-res.openai.azure.com');
      expect(u.path, contains('/openai/deployments/gpt-image-dep/'));
      expect(u.queryParameters['api-version'], isNotEmpty);
      expect(c.baseHeaders()['api-key'], 'azure-key');
      expect(c.sendModelField, isFalse);
    });
  });

  group('图片 MIME 与 alpha 通道检测', () {
    test('PNG 魔数', () {
      expect(
        PickedImage.detectMime(_png().bytes, fallback: 'image/jpeg'),
        'image/png',
      );
    });

    test('JPEG 魔数', () {
      expect(
        PickedImage.detectMime(
          Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0]),
          fallback: 'image/png',
        ),
        'image/jpeg',
      );
    });

    test('RGBA PNG 含 alpha 通道', () {
      expect(_png().hasAlphaChannel, isTrue);
      expect(_png(rgba: false).hasAlphaChannel, isFalse);
    });
  });

  group('API 服务', () {
    test('成功响应解析 b64_json', () async {
      final String b64 = base64Encode(<int>[1, 2, 3, 4]);
      final MockClient client = MockClient((http.BaseRequest request) async {
        expect(request.url.path, endsWith('/images/generations'));
        return http.Response(
          jsonEncode(<String, dynamic>{
            'created': 1713833628,
            'output_format': 'png',
            'data': <Map<String, dynamic>>[
              <String, dynamic>{'b64_json': b64},
            ],
            'usage': <String, dynamic>{'total_tokens': 100},
          }),
          200,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final ApiService api = ApiService(
        ProviderConfig()..apiKey = 'sk-test',
        client: client,
      );
      final ApiResult r = await api.generate(RequestParams()..prompt = 'a cat');
      expect(r.images.length, 1);
      expect(r.images.first.bytes, <int>[1, 2, 3, 4]);
      expect(r.images.first.format, 'png');
      expect(r.usageSummary, contains('100'));
      api.dispose();
    });

    test('审核拦截返回友好中文提示', () async {
      final MockClient client = MockClient((http.BaseRequest request) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'error': <String, dynamic>{
              'message': 'blocked',
              'type': 'image_generation_user_error',
              'code': 'moderation_blocked',
            },
          }),
          400,
          headers: <String, String>{'content-type': 'application/json'},
        );
      });
      final ApiService api = ApiService(
        ProviderConfig()..apiKey = 'sk-test',
        client: client,
      );
      try {
        await api.generate(RequestParams()..prompt = 'x');
        fail('应抛出 ApiException');
      } on ApiException catch (e) {
        expect(e.code, 'moderation_blocked');
        expect(e.friendlyMessage, contains('审核'));
      }
      api.dispose();
    });
  });
}

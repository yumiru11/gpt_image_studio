/// 支持的 API 提供商类型。
enum ProviderKind {
  /// OpenAI 官方直连：https://api.openai.com/v1
  openai('OpenAI 官方'),

  /// Azure OpenAI（Microsoft Foundry）部署路径。
  azure('Azure OpenAI'),

  /// 任意 OpenAI 兼容端点 / 国内中转服务，自定义 Base URL。
  custom('自定义 / 中转');

  const ProviderKind(this.label);

  final String label;
}

/// 连接配置：负责构造请求 URL 与鉴权头。
///
/// OpenAI 官方：POST {base}/v1/images/generations，Authorization: Bearer
/// Azure：POST https://{resource}/openai/deployments/{deployment}/images/generations?api-version={version}，
///        使用 api-key 头，且 model 字段由部署名决定，不在 body 中发送。
/// 自定义：POST {baseUrl}/images/generations，Authorization: Bearer。
class ProviderConfig {
  ProviderConfig({
    this.kind = ProviderKind.openai,
    this.apiKey = '',
    this.baseUrl = 'https://api.openai.com/v1',
    this.organization = '',
    this.azureResource = '',
    this.azureDeployment = '',
    this.azureApiVersion = '2025-04-01-preview',
    this.extraHeaderName = '',
    this.extraHeaderValue = '',
  });

  ProviderKind kind;
  String apiKey;
  String baseUrl;
  String organization;
  String azureResource;
  String azureDeployment;
  String azureApiVersion;

  /// 可选：某些中转服务要求额外的自定义请求头。
  String extraHeaderName;
  String extraHeaderValue;

  /// Azure 通过部署名选择模型，body 中不应带 model 字段。
  bool get sendModelField => kind != ProviderKind.azure;

  /// 是否已完成必要配置。
  bool get isConfigured {
    if (apiKey.trim().isEmpty) return false;
    switch (kind) {
      case ProviderKind.openai:
        return true;
      case ProviderKind.azure:
        return azureResource.trim().isNotEmpty &&
            azureDeployment.trim().isNotEmpty;
      case ProviderKind.custom:
        return baseUrl.trim().isNotEmpty;
    }
  }

  /// 未完成配置时的说明。
  String get configurationHint {
    if (apiKey.trim().isEmpty) return '请先填写 API Key';
    switch (kind) {
      case ProviderKind.openai:
        return '';
      case ProviderKind.azure:
        if (azureResource.trim().isEmpty) return '请填写 Azure 资源名';
        if (azureDeployment.trim().isEmpty) return '请填写 Azure 部署名';
        return '';
      case ProviderKind.custom:
        if (baseUrl.trim().isEmpty) return '请填写 Base URL';
        return '';
    }
  }

  /// 构造端点完整 URL。
  Uri buildUri(String endpoint) {
    switch (kind) {
      case ProviderKind.azure:
        String host = azureResource.trim();
        if (!host.contains('.')) {
          host = '$host.openai.azure.com';
        }
        host = host
            .replaceAll(RegExp(r'^https?://'), '')
            .replaceAll(RegExp(r'/+$'), '');
        final String deployment = Uri.encodeComponent(azureDeployment.trim());
        final String version = azureApiVersion.trim().isEmpty
            ? '2025-04-01-preview'
            : Uri.encodeComponent(azureApiVersion.trim());
        return Uri.parse(
          'https://$host/openai/deployments/$deployment/$endpoint?api-version=$version',
        );

      case ProviderKind.openai:
        return Uri.parse('https://api.openai.com/v1/$endpoint');

      case ProviderKind.custom:
        String b = baseUrl.trim();
        if (b.isEmpty) b = 'https://api.openai.com/v1';
        while (b.endsWith('/')) {
          b = b.substring(0, b.length - 1);
        }
        // 用户若把地址填到了 /images/... 级别，回退到其父路径，
        // 避免拼出 /images/images/generations 这类重复路径。
        final int imagesAt = b.toLowerCase().lastIndexOf('/images');
        if (imagesAt >= 0) b = b.substring(0, imagesAt);
        // 只有缺少版本段时才补 /v1，兼容中转服务自定义的版本路径。
        if (!b.toLowerCase().contains('/v1')) {
          b = '$b/v1';
        }
        return Uri.parse('$b/$endpoint');
    }
  }

  /// 仅鉴权/通用头（multipart 请求由 http 自动生成 Content-Type）。
  Map<String, String> baseHeaders() {
    final Map<String, String> h = <String, String>{
      'Accept': 'application/json',
    };
    if (kind == ProviderKind.azure) {
      h['api-key'] = apiKey.trim();
    } else {
      h['Authorization'] = 'Bearer ${apiKey.trim()}';
      if (organization.trim().isNotEmpty) {
        h['OpenAI-Organization'] = organization.trim();
      }
    }
    if (extraHeaderName.trim().isNotEmpty) {
      h[extraHeaderName.trim()] = extraHeaderValue;
    }
    return h;
  }

  /// JSON 请求头。
  Map<String, String> jsonHeaders() => <String, String>{
    ...baseHeaders(),
    'Content-Type': 'application/json; charset=utf-8',
  };

  /// 用于界面展示的当前端点地址。
  String previewEndpoint(String endpoint) => buildUri(endpoint).toString();

  Map<String, dynamic> toMap() => <String, dynamic>{
    'kind': kind.index,
    'apiKey': apiKey,
    'baseUrl': baseUrl,
    'organization': organization,
    'azureResource': azureResource,
    'azureDeployment': azureDeployment,
    'azureApiVersion': azureApiVersion,
    'extraHeaderName': extraHeaderName,
    'extraHeaderValue': extraHeaderValue,
  };

  void applyMap(Map<String, dynamic> m) {
    final int idx = (m['kind'] as num?)?.toInt() ?? 0;
    kind = (idx >= 0 && idx < ProviderKind.values.length)
        ? ProviderKind.values[idx]
        : ProviderKind.openai;
    apiKey = (m['apiKey'] as String?) ?? '';
    baseUrl = (m['baseUrl'] as String?) ?? 'https://api.openai.com/v1';
    organization = (m['organization'] as String?) ?? '';
    azureResource = (m['azureResource'] as String?) ?? '';
    azureDeployment = (m['azureDeployment'] as String?) ?? '';
    azureApiVersion = (m['azureApiVersion'] as String?) ?? '2025-04-01-preview';
    extraHeaderName = (m['extraHeaderName'] as String?) ?? '';
    extraHeaderValue = (m['extraHeaderValue'] as String?) ?? '';
  }

  @override
  String toString() =>
      'ProviderConfig(${kind.name}, ${previewEndpoint('images/generations')})';
}

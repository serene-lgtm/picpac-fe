class ApiConfig {
  const ApiConfig._();

  static const environment = String.fromEnvironment(
    'PICPAC_ENV',
    defaultValue: 'local',
  );

  static String get baseUrl {
    final configuredUrl = switch (environment) {
      'local' => const String.fromEnvironment(
        'LOCAL_API_BASE_URL',
        defaultValue: 'http://localhost:9090',
      ),
      'prod' => const String.fromEnvironment('PROD_API_BASE_URL'),
      _ => throw StateError('未知环境：$environment（仅支持 local / prod）'),
    };
    // 保留旧命令的显式地址覆盖能力。
    const override = String.fromEnvironment('PICPAC_API_BASE_URL');
    final url = (override.isEmpty ? configuredUrl : override).trim();
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        !const ['http', 'https'].contains(uri.scheme)) {
      throw StateError(
        '$environment 后端地址无效，请在 config.json 中填写完整的 HTTP(S) 地址。',
      );
    }
    return url;
  }
}

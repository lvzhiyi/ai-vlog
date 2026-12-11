class AppConfig {
  const AppConfig._();

  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static String _apiBaseUrl = defaultApiBaseUrl;

  static String get apiBaseUrl => _apiBaseUrl;

  static void setApiBaseUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    _apiBaseUrl = trimmed.isEmpty
        ? defaultApiBaseUrl
        : trimmed.replaceFirst(RegExp(r'/+$'), '');
  }
}

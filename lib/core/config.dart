/// Values set at build time with --dart-define. Nothing here may be secret:
/// whatever is compiled in can be read by anyone.
abstract final class AppConfig {
  static const env = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8080/api/v1',
  );
}

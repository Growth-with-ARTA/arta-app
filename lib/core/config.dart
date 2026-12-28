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

  /// The same as in pubspec.yaml; test/core_test.dart compares them. A plugin
  /// would ask the server on the web, and always find itself up to date.
  static const version = '0.12.0';

  /// Where people can buy the maker a coffee.
  static final support = Uri.https('saweria.co', '/seihitsuyu');

  /// Where people reach ARTA about their data; shown in the privacy policy.
  static const contactEmail = 'arta.application@gmail.com';
  static const contactPlace = 'Kasomalang, Subang';
}

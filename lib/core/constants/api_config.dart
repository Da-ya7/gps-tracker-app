abstract final class ApiConfig {
  // Android emulators use 10.0.2.2 to reach the development machine's localhost.
  static const String baseUrl = 'http://10.0.2.2:8000';
  static const Duration connectionTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}

class ApiConfig {
  /// Atur saat menjalankan:
  ///   Web      : flutter run -d chrome
  ///   Emulator : flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
  ///   HP fisik : flutter run --dart-define=API_BASE_URL=http://<IP-LAN-PC>:3000/api
  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:3000/api');
  static const String loginUrl = '$baseUrl/login';
  static const String registerUrl = '$baseUrl/register';
}
/// Konfigurasi alamat API. Diatur saat menjalankan/build aplikasi, bukan hardcode:
///
///   Web      : flutter run -d chrome, http://localhost:3000/api
///   Emulator : flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
///   HP fisik : flutter run --dart-define=API_BASE_URL=http://IP-LAN-PC:3000/api
///   Produksi : flutter build apk --release --dart-define=API_BASE_URL=https://domain-anda.com/api
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.205.90:3000/api',
  );
}

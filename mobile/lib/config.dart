class Config {
  /// Alamat server Laravel.
  /// - Emulator Android : http://10.0.2.2:8000
  /// - HP fisik         : http://<IP-laptop>:8000 (mis. http://192.168.1.5:8000), jalankan server dengan --host=0.0.0.0
  static const String origin = 'http://10.0.2.2:8000';
  static const String baseUrl = '$origin/api';
}

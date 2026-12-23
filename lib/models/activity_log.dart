class ActivityLog {
  // Atribut Private (-)
  final int? _logId;
  final String? _userId;
  final String _modul;
  final String _aksi;
  final String? _detail;
  final DateTime? _waktuKejadian;

  // Constructor
  ActivityLog({
    int? logId,
    String? userId,
    required String modul,
    required String aksi,
    String? detail,
    DateTime? waktuKejadian,
  })  : _logId = logId,
        _userId = userId,
        _modul = modul,
        _aksi = aksi,
        _detail = detail,
        _waktuKejadian = waktuKejadian;

  // Public Getters (+)
  int? get logId => _logId;
  String? get userId => _userId;
  String get modul => _modul;
  String get aksi => _aksi;
  String? get detail => _detail;
  DateTime? get waktuKejadian => _waktuKejadian;

  // Public Methods (+) - Log umumnya append-only
  Future<bool> addLog() async => true;
  Future<List<ActivityLog>> getLogs() async => const [];
}
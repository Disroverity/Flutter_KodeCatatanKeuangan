class User {
  final String? _userId;
  final String _namaLengkap;
  final String _username;
  final String _email;
  final String? _nomorTelepon;
  final String? _fotoProfil;

  // Constructor
  User({
    String? userId,
    required String namaLengkap,
    required String username,
    required String email,
    String? nomorTelepon,
    String? fotoProfil,
  })  : _userId = userId,
        _namaLengkap = namaLengkap,
        _username = username,
        _email = email,
        _nomorTelepon = nomorTelepon,
        _fotoProfil = fotoProfil;

  // Public Getters (+)
  String? get userId => _userId;
  String get namaLengkap => _namaLengkap;
  String get username => _username;
  String get email => _email;
  String? get nomorTelepon => _nomorTelepon;
  String? get fotoProfil => _fotoProfil;

  // Method copyWith untuk membuat salinan User dengan beberapa field yang diperbarui
  User copyWith({
    String? userId,
    String? namaLengkap,
    String? username,
    String? email,
    String? nomorTelepon,
    String? fotoProfil,
  }) {
    return User(
      userId: userId ?? _userId,
      namaLengkap: namaLengkap ?? _namaLengkap,
      username: username ?? _username,
      email: email ?? _email,
      nomorTelepon: nomorTelepon ?? _nomorTelepon,
      fotoProfil: fotoProfil ?? _fotoProfil,
    );
  }

  // Factory Constructor dari Response JSON API Login
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: (json['user_id'] ?? json['id'] ?? json['userId'])?.toString(),
      namaLengkap: (json['nama_lengkap'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      nomorTelepon: (json['no_telp'] ?? json['nomor_telepon'])?.toString(),
      fotoProfil: json['foto_profil']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': _userId,
      'nama_lengkap': _namaLengkap,
      'username': _username,
      'email': _email,
      'no_telp': _nomorTelepon,
      'foto_profil': _fotoProfil,
    };
  }
}
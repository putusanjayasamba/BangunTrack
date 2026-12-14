/// Informasi ringkas pengguna yang sedang terautentikasi.
class AuthUserInfo {
  const AuthUserInfo({required this.id, required this.email, this.fullName});

  final String id;
  final String email;
  final String? fullName;

  /// Membentuk user dari baris tabel lokal users.
  factory AuthUserInfo.fromMap(Map<String, dynamic> map) {
    return AuthUserInfo(
      id: (map['id'] ?? '').toString(),
      email: (map['email'] ?? '-').toString(),
      fullName: map['full_name']?.toString(),
    );
  }

  /// Serialisasi kolom publik tabel users.
  ///
  /// password_hash sengaja tidak dimasukkan ke model sesi agar hash tidak
  /// ikut terbawa ke layer UI/state.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{'id': id, 'email': email, 'full_name': fullName};
  }
}

/// Hasil proses registrasi atau login.
class AuthActionResult {
  const AuthActionResult({
    required this.requiresEmailConfirmation,
    required this.message,
    this.user,
  });

  final bool requiresEmailConfirmation;
  final String message;
  final AuthUserInfo? user;
}

/// Exception terstruktur untuk operasi autentikasi di layer aplikasi.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak repository autentikasi agar UI dan state sesi mudah diuji.
abstract class AuthRepository {
  AuthUserInfo? get currentUser;

  Stream<AuthUserInfo?> get authStateChanges;

  Future<AuthActionResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<AuthActionResult> signUpWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signOut();
}

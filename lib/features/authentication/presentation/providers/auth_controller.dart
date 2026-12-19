import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';

/// Status autentikasi tingkat aplikasi.
enum AuthStatus { initializing, unauthenticated, authenticated }

/// State autentikasi yang dibagikan ke seluruh widget melalui Provider.
///
/// Controller hanya mengelola state. Operasi login, register, dan logout tetap
/// dijalankan oleh [AuthRepository] agar logic dan UI tetap terpisah.
class AuthController extends ChangeNotifier {
  AuthController(this.repository);

  final AuthRepository repository;

  AuthStatus _status = AuthStatus.initializing;
  AuthUserInfo? _user;
  String? _errorMessage;
  StreamSubscription<AuthUserInfo?>? _subscription;
  bool _initialized = false;

  AuthStatus get status => _status;

  AuthUserInfo? get user => _user;

  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Mulai mendengarkan repository. Stream pertama memuat sesi tersimpan.
  void initialize() {
    if (_initialized) return;
    _initialized = true;
    _subscription = repository.authStateChanges.listen(
      _handleUser,
      onError: _handleError,
    );
  }

  void _handleUser(AuthUserInfo? user) {
    _user = user;
    _errorMessage = null;
    _status = user == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    notifyListeners();
  }

  void _handleError(Object error) {
    // Bila stream gagal, coba gunakan sesi yang sudah terbaca agar pengguna
    // tidak terlempar ke halaman login tanpa alasan yang jelas.
    final fallback = repository.currentUser;
    _user = fallback;
    _status = fallback == null
        ? AuthStatus.unauthenticated
        : AuthStatus.authenticated;
    _errorMessage = 'Gagal memulihkan sesi autentikasi.';
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

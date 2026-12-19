import 'package:progres_proyek_rab/models/auth_models.dart';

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

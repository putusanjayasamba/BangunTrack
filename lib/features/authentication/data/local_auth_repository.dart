import 'dart:async';
import 'dart:math';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/features/authentication/data/password_hasher.dart';
import 'package:sqflite_common/sqlite_api.dart';

/// Implementasi [AuthRepository] berbasis SQLite lokal.
///
/// Seluruh data autentikasi disimpan pada tabel `users` dan `app_session`
/// yang dibuat pada Tahap 1. Kata sandi hanya disimpan sebagai hash PBKDF2
/// dengan salt acak; kata sandi asli tidak pernah ditulis ke database.
///
/// Sesi aktif disimpan di `app_session`. Karena tabel tersebut berada di
/// database persisten, sesi otomatis pulih ketika aplikasi dibuka kembali.
class LocalAuthRepository implements AuthRepository {
  factory LocalAuthRepository({
    required LocalDatabaseService databaseService,
    PasswordHasher? passwordHasher,
    Random? random,
  }) {
    return LocalAuthRepository._(
      databaseService,
      passwordHasher ?? PasswordHasher(),
      random ?? Random.secure(),
    );
  }

  LocalAuthRepository._(
    this._databaseService,
    this._passwordHasher,
    this._random,
  );

  static const String _invalidCredentials =
      'Email atau kata sandi tidak sesuai.';
  static const String _duplicateEmail =
      'Email ini sudah terdaftar. Silakan masuk menggunakan akun yang sudah ada.';

  final LocalDatabaseService _databaseService;
  final PasswordHasher _passwordHasher;
  final Random _random;

  /// Database lokal yang dipakai autentikasi.
  ///
  /// Getter ini dipakai saat bootstrap agar repository lain, seperti proyek,
  /// memakai koneksi SQLite yang sama tanpa membuka database kedua.
  LocalDatabaseService get databaseService => _databaseService;

  final StreamController<AuthUserInfo?> _changes =
      StreamController<AuthUserInfo?>.broadcast();

  AuthUserInfo? _currentUser;
  bool _sessionLoaded = false;
  Future<AuthUserInfo?>? _loadingSession;

  @override
  AuthUserInfo? get currentUser => _currentUser;

  /// Memancarkan sesi yang tersimpan, lalu seluruh perubahan sesi berikutnya.
  @override
  Stream<AuthUserInfo?> get authStateChanges async* {
    yield await restoreSession();
    yield* _changes.stream;
  }

  /// Memuat sesi aktif dari SQLite bila belum dimuat.
  ///
  /// Dipakai juga oleh pengujian dan proses bootstrap aplikasi untuk
  /// memastikan sesi lama tetap aktif setelah aplikasi dibuka kembali.
  Future<AuthUserInfo?> restoreSession() async {
    if (_sessionLoaded) return _currentUser;

    final existing = _loadingSession;
    if (existing != null) return existing;

    final future = _loadSession();
    _loadingSession = future;
    try {
      return await future;
    } finally {
      _loadingSession = null;
    }
  }

  @override
  Future<AuthActionResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (normalizedEmail.isEmpty) {
      throw const AuthFailure('Email wajib diisi.');
    }
    if (password.isEmpty) {
      throw const AuthFailure('Kata sandi wajib diisi.');
    }

    final database = await _databaseService.database;
    final row = await _findUserByEmail(database, normalizedEmail);
    if (row == null) {
      throw const AuthFailure(_invalidCredentials);
    }

    final storedHash = (row['password_hash'] ?? '').toString();
    if (!_passwordHasher.verify(password, storedHash)) {
      throw const AuthFailure(_invalidCredentials);
    }

    final user = AuthUserInfo.fromMap(row);
    await _replaceSession(database, user.id);
    _emit(user);

    return AuthActionResult(
      requiresEmailConfirmation: false,
      message: 'Berhasil masuk ke BangunTrack.',
      user: user,
    );
  }

  @override
  Future<AuthActionResult> signUpWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanedName = fullName.trim();
    final normalizedEmail = _normalizeEmail(email);

    if (cleanedName.length < 2) {
      throw const AuthFailure('Nama lengkap minimal 2 karakter.');
    }
    if (!_emailPattern.hasMatch(normalizedEmail)) {
      throw const AuthFailure('Format email tidak valid.');
    }
    if (password.length < 8) {
      throw const AuthFailure('Kata sandi minimal 8 karakter.');
    }

    final database = await _databaseService.database;
    final existing = await _findUserByEmail(database, normalizedEmail);
    if (existing != null) {
      throw const AuthFailure(_duplicateEmail);
    }

    final now = _nowIso();
    final user = AuthUserInfo(
      id: _newId('user'),
      email: normalizedEmail,
      fullName: cleanedName,
    );
    final passwordHash = _passwordHasher.hash(password);

    try {
      await database.transaction((transaction) async {
        await transaction.insert(LocalDatabaseService.tableUsers, {
          'id': user.id,
          'full_name': cleanedName,
          'email': normalizedEmail,
          'password_hash': passwordHash,
          'created_at': now,
        });
        await _replaceSessionIn(transaction, user.id, now);
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const AuthFailure(_duplicateEmail);
      }
      rethrow;
    }

    _emit(user);
    return AuthActionResult(
      requiresEmailConfirmation: false,
      message: 'Akun berhasil dibuat.',
      user: user,
    );
  }

  @override
  Future<void> signOut() async {
    final database = await _databaseService.database;
    await database.delete(LocalDatabaseService.tableAppSession);
    _emit(null);
  }

  /// Menutup stream internal. Database tetap terbuka dan datanya tidak hilang.
  void dispose() {
    _changes.close();
  }

  Future<AuthUserInfo?> _loadSession() async {
    final database = await _databaseService.database;
    final rows = await database.rawQuery('''
      SELECT u.id, u.email, u.full_name, s.logged_in_at
      FROM ${LocalDatabaseService.tableAppSession} AS s
      INNER JOIN ${LocalDatabaseService.tableUsers} AS u
        ON u.id = s.user_id
      ORDER BY s.logged_in_at DESC
      LIMIT 1
    ''');

    if (!_sessionLoaded) {
      _currentUser = rows.isEmpty ? null : AuthUserInfo.fromMap(rows.first);
      _sessionLoaded = true;
    }
    return _currentUser;
  }

  Future<Map<String, dynamic>?> _findUserByEmail(
    Database database,
    String normalizedEmail,
  ) async {
    final rows = await database.query(
      LocalDatabaseService.tableUsers,
      columns: const <String>['id', 'email', 'full_name', 'password_hash'],
      where: 'LOWER(email) = ?',
      whereArgs: <Object?>[normalizedEmail],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> _replaceSession(Database database, String userId) async {
    await database.transaction(
      (transaction) => _replaceSessionIn(transaction, userId, _nowIso()),
    );
  }

  Future<void> _replaceSessionIn(
    DatabaseExecutor executor,
    String userId,
    String loggedInAt,
  ) async {
    await executor.delete(LocalDatabaseService.tableAppSession);
    await executor.insert(LocalDatabaseService.tableAppSession, {
      'id': _newId('session'),
      'user_id': userId,
      'logged_in_at': loggedInAt,
    });
  }

  void _emit(AuthUserInfo? user) {
    _currentUser = user;
    _sessionLoaded = true;
    if (!_changes.isClosed) {
      _changes.add(user);
    }
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  String _newId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_$suffix';
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
}

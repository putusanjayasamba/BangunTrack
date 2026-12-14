import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/features/authentication/data/local_auth_repository.dart';
import 'package:progres_proyek_rab/features/authentication/data/password_hasher.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _name = 'Putu Sanjaya Samba';
const String _email = 'putu@banguntrack.id';
const String _password = 'rahasia123';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDirectory;
  late String databasePath;
  late LocalDatabaseService databaseService;
  late LocalAuthRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('banguntrack_auth_');
    databasePath = p.join(tempDirectory.path, 'banguntrack_test.db');
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    await databaseService.init();
    repository = LocalAuthRepository(databaseService: databaseService);
  });

  tearDown(() async {
    repository.dispose();
    await databaseService.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('LocalAuthRepository register', () {
    test('stores a salted hash and creates an active session', () async {
      final result = await repository.signUpWithEmailAndPassword(
        fullName: '  $_name  ',
        email: '  ${_email.toUpperCase()}  ',
        password: _password,
      );

      expect(result.requiresEmailConfirmation, isFalse);
      expect(result.message, 'Akun berhasil dibuat.');
      expect(result.user, isNotNull);
      expect(result.user!.email, _email);
      expect(result.user!.fullName, _name);
      expect(repository.currentUser?.id, result.user!.id);

      final row = await _findUser(databaseService, _email);
      final storedHash = row['password_hash'] as String;

      expect(row['full_name'], _name);
      expect(storedHash, startsWith('pbkdf2_sha256\$'));
      expect(storedHash, isNot(contains(_password)));
      expect(storedHash.split(r'$'), hasLength(4));
      expect(PasswordHasher().verify(_password, storedHash), isTrue);

      final sessions = await _sessions(databaseService);
      expect(sessions, hasLength(1));
      expect(sessions.single['user_id'], result.user!.id);
    });

    test(
      'uses a different salt for every user with the same password',
      () async {
        await repository.signUpWithEmailAndPassword(
          fullName: _name,
          email: _email,
          password: _password,
        );
        await repository.signUpWithEmailAndPassword(
          fullName: 'Andi Wijaya',
          email: 'andi@banguntrack.id',
          password: _password,
        );

        final firstHash =
            (await _findUser(databaseService, _email))['password_hash']
                as String;
        final secondHash =
            (await _findUser(
                  databaseService,
                  'andi@banguntrack.id',
                ))['password_hash']
                as String;

        expect(firstHash, isNot(secondHash));

        final hasher = PasswordHasher();
        expect(hasher.verify(_password, firstHash), isTrue);
        expect(hasher.verify(_password, secondHash), isTrue);
      },
    );

    test('rejects duplicate email case-insensitively', () async {
      await repository.signUpWithEmailAndPassword(
        fullName: _name,
        email: _email,
        password: _password,
      );

      await expectLater(
        repository.signUpWithEmailAndPassword(
          fullName: 'Nama Lain',
          email: '  ${_email.toUpperCase()}  ',
          password: 'password456',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.message,
            'message',
            'Email ini sudah terdaftar. Silakan masuk menggunakan akun yang sudah ada.',
          ),
        ),
      );

      expect(await _userCount(databaseService), 1);
      expect(await _sessions(databaseService), hasLength(1));
    });
  });

  group('LocalAuthRepository login', () {
    test('signs in with the correct password', () async {
      final registered = await repository.signUpWithEmailAndPassword(
        fullName: _name,
        email: _email,
        password: _password,
      );
      await repository.signOut();

      final result = await repository.signInWithEmailAndPassword(
        email: '  ${_email.toUpperCase()}  ',
        password: _password,
      );

      expect(result.requiresEmailConfirmation, isFalse);
      expect(result.message, 'Berhasil masuk ke BangunTrack.');
      expect(result.user?.id, registered.user!.id);
      expect(result.user?.email, _email);
      expect(repository.currentUser?.id, registered.user!.id);
      expect(await _sessions(databaseService), hasLength(1));
    });

    test('rejects a wrong password without opening a session', () async {
      await repository.signUpWithEmailAndPassword(
        fullName: _name,
        email: _email,
        password: _password,
      );
      await repository.signOut();

      await expectLater(
        repository.signInWithEmailAndPassword(
          email: _email,
          password: 'password-salah',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.message,
            'message',
            'Email atau kata sandi tidak sesuai.',
          ),
        ),
      );

      expect(repository.currentUser, isNull);
      expect(await _sessions(databaseService), isEmpty);
    });

    test('rejects an unknown email with the same neutral message', () async {
      await expectLater(
        repository.signInWithEmailAndPassword(
          email: 'tidak-ada@banguntrack.id',
          password: _password,
        ),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.message,
            'message',
            'Email atau kata sandi tidak sesuai.',
          ),
        ),
      );
    });
  });

  group('LocalAuthRepository session', () {
    test('logout removes the persisted session', () async {
      await repository.signUpWithEmailAndPassword(
        fullName: _name,
        email: _email,
        password: _password,
      );
      expect(await _sessions(databaseService), hasLength(1));

      await repository.signOut();

      expect(repository.currentUser, isNull);
      expect(await repository.authStateChanges.first, isNull);
      expect(await _sessions(databaseService), isEmpty);
      expect(await _userCount(databaseService), 1);
    });

    test('restores the session from SQLite after an app restart', () async {
      final registered = await repository.signUpWithEmailAndPassword(
        fullName: _name,
        email: _email,
        password: _password,
      );

      // Simulasi aplikasi ditutup: koneksi dan repository lama dibuang.
      repository.dispose();
      await databaseService.close();

      databaseService = LocalDatabaseService(
        databaseFactory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      await databaseService.init();
      repository = LocalAuthRepository(databaseService: databaseService);

      final restored = await repository.restoreSession();

      expect(restored, isNotNull);
      expect(restored!.id, registered.user!.id);
      expect(restored.email, _email);
      expect(restored.fullName, _name);
      expect(repository.currentUser?.id, registered.user!.id);
      expect(await _sessions(databaseService), hasLength(1));
    });
  });

  group('PasswordHasher', () {
    test('hashes with a fresh salt and verifies safely', () {
      final hasher = PasswordHasher(iterations: 1000);
      final first = hasher.hash(_password);
      final second = hasher.hash(_password);

      expect(first, isNot(second));
      expect(first, startsWith('pbkdf2_sha256\$1000\$'));
      expect(first, isNot(contains(_password)));
      expect(hasher.verify(_password, first), isTrue);
      expect(hasher.verify(_password, second), isTrue);
      expect(hasher.verify('kata-sandi-salah', first), isFalse);
      expect(hasher.verify(_password, 'format-tidak-dikenal'), isFalse);
    });

    test('matches a published PBKDF2-HMAC-SHA256 vector', () {
      final hasher = PasswordHasher();
      const encoded =
          r'pbkdf2_sha256$1$c2FsdA==$Eg+2z/z4syxD5yJSVsT4N6hlSMkszDVICAWYfLcL4Xs=';

      expect(hasher.verify('password', encoded), isTrue);
      expect(hasher.verify('Password', encoded), isFalse);
    });
  });
}

Future<Map<String, Object?>> _findUser(
  LocalDatabaseService service,
  String email,
) async {
  final database = await service.database;
  final rows = await database.query(
    LocalDatabaseService.tableUsers,
    where: 'email = ?',
    whereArgs: <Object?>[email],
    limit: 1,
  );
  return rows.single;
}

Future<List<Map<String, Object?>>> _sessions(
  LocalDatabaseService service,
) async {
  final database = await service.database;
  return database.query(LocalDatabaseService.tableAppSession);
}

Future<int> _userCount(LocalDatabaseService service) async {
  final database = await service.database;
  final rows = await database.rawQuery(
    'SELECT COUNT(*) AS total FROM ${LocalDatabaseService.tableUsers}',
  );
  return (rows.single['total'] as num).toInt();
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/core/services/local_database_factory.dart';
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _now = '2026-12-13T00:00:00.000Z';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    // Pada VM/pengujian, plugin `sqflite` tidak terdaftar sehingga factory
    // global harus diarahkan ke implementasi FFI.
    databaseFactory = databaseFactoryFfi;
  });

  late LocalDatabaseService service;
  late Database database;

  setUp(() async {
    service = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    await service.init();
    database = await service.database;
  });

  tearDown(() async {
    await service.close();
  });

  group('LocalDatabaseService schema', () {
    test('creates exactly the seven planned tables', () async {
      final rows = await database.rawQuery(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
      );
      final names = rows.map((row) => row['name'] as String).toSet();

      expect(LocalDatabaseService.tableNames, hasLength(7));
      expect(names, containsAll(LocalDatabaseService.tableNames));
      expect(names, hasLength(LocalDatabaseService.tableNames.length));
    });

    test('enables foreign key enforcement for every connection', () async {
      final result = await database.rawQuery('PRAGMA foreign_keys');
      expect(result.single.values.first, 1);
    });

    test('declares ON DELETE CASCADE on every foreign key', () async {
      final expectations = <String, String>{
        LocalDatabaseService.tableAppSession: LocalDatabaseService.tableUsers,
        LocalDatabaseService.tableProjects: LocalDatabaseService.tableUsers,
        LocalDatabaseService.tableWorkItems: LocalDatabaseService.tableProjects,
        LocalDatabaseService.tableCostTransactions:
            LocalDatabaseService.tableWorkItems,
        LocalDatabaseService.tableProgressHistory:
            LocalDatabaseService.tableWorkItems,
        LocalDatabaseService.tableWorkItemPhotos:
            LocalDatabaseService.tableWorkItems,
      };

      for (final entry in expectations.entries) {
        final foreignKeys = await database.rawQuery(
          'PRAGMA foreign_key_list(${entry.key})',
        );
        expect(foreignKeys, isNotEmpty, reason: '${entry.key} tanpa FK');
        final parent = foreignKeys.firstWhere(
          (row) => row['table'] == entry.value,
          orElse: () =>
              throw StateError('${entry.key} tidak mengarah ke ${entry.value}'),
        );
        expect(
          (parent['on_delete'] as String).toUpperCase(),
          'CASCADE',
          reason: '${entry.key} tidak memakai ON DELETE CASCADE',
        );
      }
    });

    test('rejects orphan child rows when foreign keys are active', () async {
      await expectLater(
        database.insert(LocalDatabaseService.tableProjects, <String, dynamic>{
          'id': 'prj-orphan',
          'owner_id': 'missing-user',
          'code': 'PRJ-X',
          'name': 'Proyek Yatim',
          'location': 'Denpasar',
          'status': 'ongoing',
          'created_at': _now,
          'updated_at': _now,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('cascades a user delete through all six dependent tables', () async {
      await _seedFullHierarchy(database);

      final deleted = await database.delete(
        LocalDatabaseService.tableUsers,
        where: 'id = ?',
        whereArgs: <Object?>['user-1'],
      );
      expect(deleted, 1);

      for (final table in LocalDatabaseService.tableNames) {
        final count = await _count(database, table);
        expect(count, 0, reason: '$table masih memiliki baris');
      }
    });

    test('cascades a project delete without removing the owner', () async {
      await _seedFullHierarchy(database);

      await database.delete(
        LocalDatabaseService.tableProjects,
        where: 'id = ?',
        whereArgs: <Object?>['prj-1'],
      );

      for (final table in <String>[
        LocalDatabaseService.tableWorkItems,
        LocalDatabaseService.tableCostTransactions,
        LocalDatabaseService.tableProgressHistory,
        LocalDatabaseService.tableWorkItemPhotos,
      ]) {
        final count = await _count(database, table);
        expect(count, 0, reason: '$table masih memiliki baris');
      }

      final users = await _count(database, LocalDatabaseService.tableUsers);
      final sessions = await _count(
        database,
        LocalDatabaseService.tableAppSession,
      );
      expect(users, 1);
      expect(sessions, 1);
    });

    test('factory resolves the native databaseFactory on io platforms', () {
      // Pengujian berjalan di VM Windows/Linux/macOS (dart.library.io).
      expect(LocalDatabaseFactory.isWeb, isFalse);
      expect(LocalDatabaseFactory.create(), isNotNull);
    });
  });
}

Future<int> _count(Database db, String table) async {
  final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM $table');
  return (rows.single['total'] as num).toInt();
}

Future<void> _seedFullHierarchy(Database db) async {
  await db.insert(LocalDatabaseService.tableUsers, <String, dynamic>{
    'id': 'user-1',
    'full_name': 'Putu Sanjaya Samba',
    'email': 'putu@banguntrack.id',
    'password_hash': 'hash',
    'created_at': _now,
  });

  await db.insert(LocalDatabaseService.tableAppSession, <String, dynamic>{
    'id': 'session-1',
    'user_id': 'user-1',
    'logged_in_at': _now,
  });

  await db.insert(LocalDatabaseService.tableProjects, <String, dynamic>{
    'id': 'prj-1',
    'owner_id': 'user-1',
    'code': 'PRJ-001',
    'name': 'Pembangunan Rumah Tinggal',
    'location': 'Denpasar, Bali',
    'status': 'ongoing',
    'description': 'Proyek pengujian cascade.',
    'start_date': '2026-12-13',
    'created_at': _now,
    'updated_at': _now,
  });

  await db.insert(LocalDatabaseService.tableWorkItems, <String, dynamic>{
    'id': 'item-1',
    'project_id': 'prj-1',
    'name': 'Pondasi',
    'volume': 50.0,
    'unit': 'm³',
    'unit_price': 1000000.0,
    'progress': 40.0,
    'created_at': _now,
    'updated_at': _now,
  });

  await db.insert(LocalDatabaseService.tableCostTransactions, <String, dynamic>{
    'id': 'tx-1',
    'work_item_id': 'item-1',
    'amount': 15000000.0,
    'description': 'Pembelian material',
    'transaction_date': '2026-12-13',
    'created_at': _now,
  });

  await db.insert(LocalDatabaseService.tableProgressHistory, <String, dynamic>{
    'id': 'history-1',
    'work_item_id': 'item-1',
    'old_progress': 20.0,
    'new_progress': 40.0,
    'changed_at': _now,
  });

  await db.insert(LocalDatabaseService.tableWorkItemPhotos, <String, dynamic>{
    'id': 'photo-1',
    'work_item_id': 'item-1',
    'file_name': 'pondasi.jpg',
    'image_bytes': Uint8List.fromList(<int>[1, 2, 3, 4]),
    'description': 'Pengecoran pondasi',
    'created_at': _now,
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

void main() {
  group('ProjectSummary.toMap/fromMap', () {
    test('round-trips persisted project fields', () {
      final original = ProjectSummary(
        id: 'prj-1',
        ownerId: 'user-1',
        code: 'PRJ-001',
        name: 'Pembangunan Rumah Tinggal',
        location: 'Denpasar, Bali',
        status: ProjectStatus.planned,
        description: 'Pekerjaan struktur dan atap.',
        startDate: DateTime(2026, 12, 13),
      );

      final map = original.toMap();
      expect(map['status'], 'planned');
      expect(map['start_date'], '2026-12-13');
      expect(map['owner_id'], 'user-1');

      final restored = ProjectSummary.fromMap(map);
      expect(restored.id, original.id);
      expect(restored.ownerId, original.ownerId);
      expect(restored.code, original.code);
      expect(restored.name, original.name);
      expect(restored.location, original.location);
      expect(restored.status, original.status);
      expect(restored.description, original.description);
      expect(restored.startDate, original.startDate);
    });

    test('keeps nullable owner and date as null', () {
      final original = ProjectSummary(
        id: 'prj-2',
        code: 'PRJ-002',
        name: 'Renovasi Kantor',
        location: 'Jakarta',
        status: ProjectStatus.ongoing,
      );

      final restored = ProjectSummary.fromMap(original.toMap());
      expect(restored.ownerId, isNull);
      expect(restored.startDate, isNull);
      expect(restored.description, isNull);
    });
  });

  group('RabWorkItem.toMap/fromMap', () {
    test('serializes only base columns and preserves progress', () {
      final original = RabWorkItem(
        id: 'item-1',
        projectId: 'prj-1',
        name: 'Dinding',
        volume: 200,
        unit: 'm²',
        unitPrice: 150000,
        weightPercent: 30,
        progressPercent: 50,
        realizationAmount: 18000000,
        photoCount: 2,
      );

      final map = original.toMap();
      expect(map, <String, dynamic>{
        'id': 'item-1',
        'project_id': 'prj-1',
        'name': 'Dinding',
        'volume': 200.0,
        'unit': 'm²',
        'unit_price': 150000.0,
        'progress': 50.0,
      });

      final restored = RabWorkItem.fromMap(
        map,
        weightPercent: original.weightPercent,
        realizationAmount: original.realizationAmount,
        photoCount: original.photoCount,
      );
      expect(restored.id, original.id);
      expect(restored.projectId, original.projectId);
      expect(restored.name, original.name);
      expect(restored.volume, original.volume);
      expect(restored.unit, original.unit);
      expect(restored.unitPrice, original.unitPrice);
      expect(restored.progressPercent, original.progressPercent);
      expect(restored.weightPercent, original.weightPercent);
      expect(restored.realizationAmount, original.realizationAmount);
      expect(restored.photoCount, original.photoCount);
    });
  });

  group('CostTransactionEntry.toMap/fromMap', () {
    test('round-trips transaction ledger columns', () {
      final original = CostTransactionEntry(
        id: 'tx-1',
        workItemId: 'item-1',
        workItemName: 'Pondasi',
        amount: 3500000,
        transactionDate: DateTime(2026, 12, 11),
        description: 'Pembelian semen',
        createdAt: DateTime.utc(2026, 12, 11, 8, 30),
      );

      final map = original.toMap();
      expect(map['work_item_id'], 'item-1');
      expect(map['transaction_date'], '2026-12-11');
      expect(map['created_at'], '2026-12-11T08:30:00.000Z');
      expect(map.containsKey('work_item_name'), isFalse);

      final restored = CostTransactionEntry.fromMap(
        map,
        workItemName: 'Pondasi',
      );
      expect(restored.id, original.id);
      expect(restored.workItemId, original.workItemId);
      expect(restored.workItemName, original.workItemName);
      expect(restored.amount, original.amount);
      expect(restored.description, original.description);
      expect(restored.formattedDate, original.formattedDate);
      expect(restored.createdAt, original.createdAt);
    });
  });

  group('WorkItemPhotoEntry.toMap/fromMap', () {
    test('keeps binary photo and file name for local SQLite', () {
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
      final original = WorkItemPhotoEntry(
        id: 'photo-1',
        workItemId: 'item-1',
        storagePath: 'user-1/prj-1/item-1/pondasi.jpg',
        fileName: 'pondasi.jpg',
        createdAt: DateTime.utc(2026, 12, 11, 7),
        description: 'Pengecoran pondasi',
        imageBytes: bytes,
      );

      final map = original.toMap();
      expect(map['file_name'], 'pondasi.jpg');
      expect(map['image_bytes'], bytes);
      expect(map.containsKey('storage_path'), isFalse);

      final restored = WorkItemPhotoEntry.fromMap(map);
      expect(restored.id, original.id);
      expect(restored.workItemId, original.workItemId);
      expect(restored.resolvedFileName, 'pondasi.jpg');
      expect(restored.description, original.description);
      expect(restored.createdAt, original.createdAt);
      expect(restored.imageBytes, orderedEquals(bytes));
    });

    test('reads legacy storage_path rows', () {
      final restored = WorkItemPhotoEntry.fromMap(<String, dynamic>{
        'id': 'photo-2',
        'work_item_id': 'item-1',
        'storage_path': 'u1/p1/w1/foto.jpg',
        'description': 'Rangka atap',
        'created_at': '2026-12-11T07:00:00Z',
      });
      expect(restored.storagePath, 'u1/p1/w1/foto.jpg');
      expect(restored.resolvedFileName, 'foto.jpg');
      expect(restored.imageBytes, isNull);
    });
  });

  group('ProgressHistoryEntry.toMap/fromMap', () {
    test('round-trips progress history columns', () {
      final original = ProgressHistoryEntry(
        id: 'history-1',
        workItemId: 'item-1',
        workItemName: 'Atap',
        previousProgress: 25,
        newProgress: 50,
        updatedAt: DateTime.utc(2026, 12, 10, 10, 30),
      );

      final map = original.toMap();
      expect(map, <String, dynamic>{
        'id': 'history-1',
        'work_item_id': 'item-1',
        'old_progress': 25.0,
        'new_progress': 50.0,
        'changed_at': '2026-12-10T10:30:00.000Z',
      });

      final restored = ProgressHistoryEntry.fromMap(map, workItemName: 'Atap');
      expect(restored.id, original.id);
      expect(restored.workItemId, original.workItemId);
      expect(restored.workItemName, original.workItemName);
      expect(restored.previousProgress, original.previousProgress);
      expect(restored.newProgress, original.newProgress);
      expect(restored.updatedAt, original.updatedAt);
    });
  });

  group('AuthUserInfo.toMap/fromMap', () {
    test('round-trips public user fields', () {
      const original = AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      );

      final map = original.toMap();
      expect(map, <String, dynamic>{
        'id': 'user-1',
        'email': 'putu@banguntrack.id',
        'full_name': 'Putu Sanjaya Samba',
      });

      final restored = AuthUserInfo.fromMap(map);
      expect(restored.id, original.id);
      expect(restored.email, original.email);
      expect(restored.fullName, original.fullName);
    });
  });
}

import 'dart:math';
import 'dart:typed_data';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Repository SQLite lokal untuk dokumentasi foto item pekerjaan.
///
/// Foto disimpan sebagai BLOB pada tabel `work_item_photos` dan selalu
/// diverifikasi kepemilikannya melalui relasi item -> proyek -> owner.
class LocalPhotoRepository {
  LocalPhotoRepository({
    required this.databaseService,
    required this.currentUserIdProvider,
  });

  final LocalDatabaseService databaseService;
  final String? Function() currentUserIdProvider;

  static const int maxPhotoBytes = 5 * 1024 * 1024; // 5 MB

  String _requireOwnerId() {
    final ownerId = currentUserIdProvider()?.trim();
    if (ownerId == null || ownerId.isEmpty) {
      throw StateError(
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mengelola foto.',
      );
    }
    return ownerId;
  }

  String _newId() {
    final bytes = List<int>.generate(12, (_) => Random.secure().nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'ph_$suffix';
  }

  String _sanitizeFileName(String rawName) {
    final trimmed = rawName.trim().split(RegExp(r'[/\\]')).last;
    final sanitized = trimmed.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (sanitized.isEmpty) return 'foto_progres.jpg';
    return sanitized;
  }

  Future<void> _ensureOwnedWorkItem(String workItemId, {String? ownerId}) async {
    final owner = ownerId ?? _requireOwnerId();
    final db = await databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT wi.id
      FROM ${LocalDatabaseService.tableWorkItems} wi
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE wi.id = ? AND p.owner_id = ?
      LIMIT 1
      ''',
      <Object?>[workItemId, owner],
    );
    if (rows.isEmpty) {
      throw StateError(
        'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses.',
      );
    }
  }

  Future<List<WorkItemPhotoEntry>> loadPhotos(String workItemId) async {
    final ownerId = _requireOwnerId();
    await _ensureOwnedWorkItem(workItemId, ownerId: ownerId);
    final db = await databaseService.database;
    final rows = await db.rawQuery(
      '''
      SELECT ph.id, ph.work_item_id, ph.file_name, ph.image_bytes,
             ph.description, ph.created_at
      FROM ${LocalDatabaseService.tableWorkItemPhotos} ph
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ph.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE ph.work_item_id = ? AND p.owner_id = ?
      ORDER BY datetime(ph.created_at) DESC, ph.id DESC
      ''',
      <Object?>[workItemId, ownerId],
    );
    return rows
        .map(
          (row) => WorkItemPhotoEntry.fromMap(
            row,
            imageBytes: row['image_bytes'] is Uint8List
                ? row['image_bytes'] as Uint8List
                : (row['image_bytes'] is List<int>
                      ? Uint8List.fromList(row['image_bytes'] as List<int>)
                      : null),
          ),
        )
        .toList(growable: false);
  }

  Future<WorkItemPhotoEntry> addPhoto({
    required String workItemId,
    required Uint8List bytes,
    required String fileName,
    String? description,
  }) async {
    if (bytes.isEmpty) {
      throw StateError('File foto kosong atau tidak dapat dibaca.');
    }
    if (bytes.length > maxPhotoBytes) {
      throw StateError(
        'Ukuran foto terlalu besar. Gunakan foto dengan ukuran maksimal 5 MB.',
      );
    }
    final ownerId = _requireOwnerId();
    await _ensureOwnedWorkItem(workItemId, ownerId: ownerId);

    final cleanedName = _sanitizeFileName(fileName);
    final cleanedDesc = description?.trim();
    final entry = WorkItemPhotoEntry(
      id: _newId(),
      workItemId: workItemId,
      storagePath: cleanedName,
      fileName: cleanedName,
      createdAt: DateTime.now().toUtc(),
      description: (cleanedDesc == null || cleanedDesc.isEmpty)
          ? null
          : cleanedDesc,
      imageBytes: bytes,
    );

    final db = await databaseService.database;
    await db.insert(LocalDatabaseService.tableWorkItemPhotos, entry.toMap());
    return entry;
  }

  Future<void> deletePhoto({
    required String photoId,
    required String workItemId,
  }) async {
    final ownerId = _requireOwnerId();
    final db = await databaseService.database;
    final deleted = await db.rawDelete(
      '''
      DELETE FROM ${LocalDatabaseService.tableWorkItemPhotos}
      WHERE id = ?
        AND work_item_id = ?
        AND work_item_id IN (
          SELECT wi.id
          FROM ${LocalDatabaseService.tableWorkItems} wi
          INNER JOIN ${LocalDatabaseService.tableProjects} p
            ON p.id = wi.project_id
          WHERE p.owner_id = ?
        )
      ''',
      <Object?>[photoId, workItemId, ownerId],
    );
    if (deleted == 0) {
      throw StateError('Foto tidak ditemukan atau Anda tidak memiliki akses.');
    }
  }
}

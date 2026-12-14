import 'dart:math';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/work_items/domain/progress_rules.dart';

/// Hasil pembaruan progres yang sudah tersimpan di SQLite.
class LocalProgressUpdateResult {
  const LocalProgressUpdateResult({
    required this.item,
    required this.historyEntry,
  });

  final RabWorkItem item;
  final ProgressHistoryEntry historyEntry;
}

/// Repository progres pekerjaan dan riwayat progres berbasis SQLite lokal.
///
/// Progres terbaru disimpan pada kolom `work_items.progress`, sedangkan setiap
/// perubahan dicatat pada tabel `progress_history`. Kedua penulisan dilakukan
/// dalam satu transaksi SQLite sehingga kegagalan pencatatan riwayat tidak
/// meninggalkan progres yang setengah tersimpan.
///
/// Kepemilikan data selalu diperiksa melalui relasi
/// `work_items.project_id -> projects.owner_id`. ID item saja tidak cukup.
class LocalProgressRepository {
  LocalProgressRepository({
    required LocalDatabaseService databaseService,
    String? Function()? currentUserIdProvider,
    Random? random,
  }) : this._(
         databaseService,
         currentUserIdProvider,
         random ?? Random.secure(),
       );

  LocalProgressRepository._(
    this._databaseService,
    this._currentUserIdProvider,
    this._random,
  );

  final LocalDatabaseService _databaseService;
  final String? Function()? _currentUserIdProvider;
  final Random _random;

  /// Memuat riwayat progres satu proyek milik pengguna aktif.
  ///
  /// Riwayat selalu dihubungkan ke item pekerjaan yang benar melalui
  /// `progress_history.work_item_id`, lalu difilter berdasarkan pemilik proyek.
  Future<List<ProgressHistoryEntry>> loadHistoryForProject(
    String projectId,
  ) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <ProgressHistoryEntry>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT
        ph.id,
        ph.work_item_id,
        ph.old_progress,
        ph.new_progress,
        ph.changed_at,
        wi.name AS work_item_name
      FROM ${LocalDatabaseService.tableProgressHistory} ph
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ph.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND wi.project_id = ?
      ORDER BY ph.changed_at DESC, ph.rowid DESC
      ''',
      <Object?>[ownerId, projectId],
    );
    return rows
        .map((row) => ProgressHistoryEntry.fromMap(row))
        .toList(growable: false);
  }

  /// Memuat riwayat progres satu item milik pengguna aktif.
  Future<List<ProgressHistoryEntry>> loadHistoryForWorkItem(
    String workItemId,
  ) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <ProgressHistoryEntry>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT
        ph.id,
        ph.work_item_id,
        ph.old_progress,
        ph.new_progress,
        ph.changed_at,
        wi.name AS work_item_name
      FROM ${LocalDatabaseService.tableProgressHistory} ph
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ph.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND ph.work_item_id = ?
      ORDER BY ph.changed_at DESC, ph.rowid DESC
      ''',
      <Object?>[ownerId, workItemId],
    );
    return rows
        .map((row) => ProgressHistoryEntry.fromMap(row))
        .toList(growable: false);
  }

  /// Memperbarui progres terbaru dan mencatat riwayat secara atomik.
  ///
  /// Bila update `work_items` atau insert `progress_history` gagal, seluruh
  /// perubahan pada transaksi ini di-rollback oleh SQLite.
  Future<LocalProgressUpdateResult> updateProgress({
    required String workItemId,
    required double progressPercent,
    String? note,
  }) async {
    final ownerId = _requireOwner();

    final database = await _databaseService.database;
    return database.transaction<LocalProgressUpdateResult>((transaction) async {
      final rows = await transaction.query(
        LocalDatabaseService.tableWorkItems,
        where: 'id = ? AND $_ownedProjectClause',
        whereArgs: <Object?>[workItemId, ownerId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError(
          'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses '
          'untuk memperbarui progresnya.',
        );
      }

      final current = RabWorkItem.fromMap(rows.first);
      ProgressRules.validateTransition(
        currentProgress: current.progressPercent,
        newProgress: progressPercent,
      );

      final now = DateTime.now().toUtc();
      final affected = await transaction.update(
        LocalDatabaseService.tableWorkItems,
        <String, dynamic>{
          'progress': progressPercent,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ? AND $_ownedProjectClause',
        whereArgs: <Object?>[workItemId, ownerId],
      );
      if (affected == 0) {
        throw StateError(
          'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses '
          'untuk memperbarui progresnya.',
        );
      }

      final historyEntry = ProgressHistoryEntry(
        id: _newId('ph'),
        workItemId: workItemId,
        workItemName: current.name,
        previousProgress: current.progressPercent,
        newProgress: progressPercent,
        updatedAt: now,
        note: _cleanNote(note),
      );

      // `ProgressHistoryEntry.toMap()` hanya memuat kolom tabel lokal
      // (id, work_item_id, old_progress, new_progress, changed_at).
      await transaction.insert(
        LocalDatabaseService.tableProgressHistory,
        historyEntry.toMap(),
      );

      return LocalProgressUpdateResult(
        item: current.copyWith(progressPercent: progressPercent),
        historyEntry: historyEntry,
      );
    });
  }

  static const String _ownedProjectClause =
      'project_id IN (SELECT id FROM ${LocalDatabaseService.tableProjects} '
      'WHERE owner_id = ?)';

  String? _currentUserId() {
    final provider = _currentUserIdProvider;
    if (provider == null) return null;
    final value = provider()?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  String _requireOwner() {
    final ownerId = _currentUserId();
    if (ownerId == null) {
      throw StateError(
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mengelola '
        'progres pekerjaan.',
      );
    }
    return ownerId;
  }

  String? _cleanNote(String? note) {
    final cleaned = note?.trim();
    return (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  String _newId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_$suffix';
  }
}

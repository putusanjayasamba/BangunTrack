import 'dart:math';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:sqflite_common/sqlite_api.dart';

/// Repository item pekerjaan RAB berbasis SQLite lokal.
///
/// Tabel `work_items` tidak memiliki kolom `owner_id`; kepemilikan ditentukan
/// melalui relasi `work_items.project_id -> projects.owner_id`. Setiap query
/// karena itu menyertakan subquery ke tabel `projects` milik pengguna aktif.
///
/// Nilai item dan total RAB tidak disimpan sebagai kolom terpisah. Keduanya
/// dihitung dari `volume × unit_price` melalui [RabWorkItem.rabValue] dan
/// [DashboardSnapshot.totalRabBudget] agar tidak ada data turunan yang bisa
/// tidak konsisten.
class LocalWorkItemRepository {
  LocalWorkItemRepository({
    required LocalDatabaseService databaseService,
    String? Function()? currentUserIdProvider,
    Random? random,
  }) : this._(
         databaseService,
         currentUserIdProvider,
         random ?? Random.secure(),
       );

  LocalWorkItemRepository._(
    this._databaseService,
    this._currentUserIdProvider,
    this._random,
  );

  final LocalDatabaseService _databaseService;
  final String? Function()? _currentUserIdProvider;
  final Random _random;

  /// Memuat item pekerjaan pada satu proyek milik pengguna aktif.
  Future<List<RabWorkItem>> loadWorkItems(String projectId) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <RabWorkItem>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT wi.*,
        (
          SELECT COUNT(*)
          FROM ${LocalDatabaseService.tableWorkItemPhotos} ph
          WHERE ph.work_item_id = wi.id
        ) AS photo_count
      FROM ${LocalDatabaseService.tableWorkItems} wi
      WHERE wi.project_id = ? AND $_ownedProjectClause
      ORDER BY wi.created_at ASC
      ''',
      <Object?>[projectId, ownerId],
    );
    return rows
        .map(
          (row) => RabWorkItem.fromMap(
            row,
            photoCount: _asInt(row['photo_count']),
          ),
        )
        .toList(growable: false);
  }

  /// Memuat seluruh item pekerjaan dari semua proyek milik pengguna aktif.
  ///
  /// Dipakai dashboard untuk menghitung progres dan jumlah item pada kartu
  /// setiap proyek tanpa membocorkan data pengguna lain.
  Future<List<RabWorkItem>> loadAllOwnedWorkItems() async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <RabWorkItem>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT wi.*,
        (
          SELECT COUNT(*)
          FROM ${LocalDatabaseService.tableWorkItemPhotos} ph
          WHERE ph.work_item_id = wi.id
        ) AS photo_count
      FROM ${LocalDatabaseService.tableWorkItems} wi
      WHERE $_ownedProjectClause
      ORDER BY wi.created_at ASC
      ''',
      <Object?>[ownerId],
    );
    return rows
        .map(
          (row) => RabWorkItem.fromMap(
            row,
            photoCount: _asInt(row['photo_count']),
          ),
        )
        .toList(growable: false);
  }

  /// Mencari satu item pekerjaan milik pengguna aktif.
  Future<RabWorkItem?> findWorkItem(String id) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return null;

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT wi.*,
        (
          SELECT COUNT(*)
          FROM ${LocalDatabaseService.tableWorkItemPhotos} ph
          WHERE ph.work_item_id = wi.id
        ) AS photo_count
      FROM ${LocalDatabaseService.tableWorkItems} wi
      WHERE wi.id = ? AND $_ownedProjectClause
      LIMIT 1
      ''',
      <Object?>[id, ownerId],
    );
    return rows.isEmpty
        ? null
        : RabWorkItem.fromMap(rows.first, photoCount: _asInt(rows.first['photo_count']));
  }

  /// Menambah item pekerjaan pada proyek milik pengguna aktif.
  Future<RabWorkItem> createWorkItem({
    required String projectId,
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
  }) async {
    final ownerId = _requireOwner();
    _validateWorkItem(
      name: name,
      volume: volume,
      unit: unit,
      unitPrice: unitPrice,
    );

    final database = await _databaseService.database;
    await _requireOwnedProject(database, projectId, ownerId);

    final now = _nowIso();
    final item = RabWorkItem(
      id: _newId('wi'),
      projectId: projectId,
      name: name.trim(),
      volume: volume,
      unit: unit.trim(),
      unitPrice: unitPrice,
      weightPercent: 0,
      progressPercent: 0,
      realizationAmount: 0,
    );

    await database.insert(
      LocalDatabaseService.tableWorkItems,
      <String, dynamic>{...item.toMap(), 'created_at': now, 'updated_at': now},
    );
    return item;
  }

  /// Memperbarui nama, volume, satuan, dan harga satuan item pekerjaan.
  ///
  /// Progres tidak diubah di sini agar aturan progres monoton tetap terjaga
  /// oleh alur pembaruan progres yang terpisah.
  Future<RabWorkItem> updateWorkItem({
    required String id,
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
  }) async {
    final ownerId = _requireOwner();
    _validateWorkItem(
      name: name,
      volume: volume,
      unit: unit,
      unitPrice: unitPrice,
    );

    final database = await _databaseService.database;
    final affected = await database.update(
      LocalDatabaseService.tableWorkItems,
      <String, dynamic>{
        'name': name.trim(),
        'volume': volume,
        'unit': unit.trim(),
        'unit_price': unitPrice,
        'updated_at': _nowIso(),
      },
      where: 'id = ? AND $_ownedProjectClause',
      whereArgs: <Object?>[id, ownerId],
    );

    if (affected == 0) {
      throw StateError(
        'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses untuk mengubahnya.',
      );
    }

    final updated = await findWorkItem(id);
    if (updated == null) {
      throw StateError('Item pekerjaan tidak ditemukan setelah diperbarui.');
    }
    return updated;
  }

  /// Menghapus item pekerjaan milik pengguna aktif.
  ///
  /// Riwayat progres, transaksi biaya, dan foto lokal yang terkait ikut
  /// terhapus melalui foreign key `ON DELETE CASCADE` pada skema SQLite.
  Future<void> deleteWorkItem(String id) async {
    final ownerId = _requireOwner();
    final database = await _databaseService.database;
    final affected = await database.delete(
      LocalDatabaseService.tableWorkItems,
      where: 'id = ? AND $_ownedProjectClause',
      whereArgs: <Object?>[id, ownerId],
    );
    if (affected == 0) {
      throw StateError(
        'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses untuk menghapusnya.',
      );
    }
  }

  static const String _ownedProjectClause =
      'project_id IN (SELECT id FROM ${LocalDatabaseService.tableProjects} '
      'WHERE owner_id = ?)';

  Future<void> _requireOwnedProject(
    Database database,
    String projectId,
    String ownerId,
  ) async {
    final rows = await database.query(
      LocalDatabaseService.tableProjects,
      columns: const <String>['id'],
      where: 'id = ? AND owner_id = ?',
      whereArgs: <Object?>[projectId, ownerId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError(
        'Proyek tidak ditemukan atau Anda tidak memiliki akses untuk menambah item.',
      );
    }
  }

  void _validateWorkItem({
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
  }) {
    if (name.trim().isEmpty) {
      throw StateError('Nama pekerjaan wajib diisi.');
    }
    if (!volume.isFinite || volume <= 0) {
      throw StateError(
        'Volume pekerjaan harus berupa angka dan lebih besar dari nol.',
      );
    }
    if (unit.trim().isEmpty) {
      throw StateError('Satuan pekerjaan wajib diisi.');
    }
    if (!unitPrice.isFinite || unitPrice < 0) {
      throw StateError('Harga satuan tidak boleh negatif atau tidak valid.');
    }
  }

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
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mengelola item pekerjaan.',
      );
    }
    return ownerId;
  }

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _newId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_$suffix';
  }
}

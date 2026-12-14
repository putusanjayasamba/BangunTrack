import 'dart:math';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/cost_realization/domain/cost_rules.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Repository realisasi biaya berbasis SQLite lokal.
///
/// Setiap transaksi disimpan pada tabel `cost_transactions` dan selalu
/// dihubungkan ke `work_items.id`. Kepemilikan tidak ditentukan oleh ID
/// transaksi/item saja, tetapi melalui relasi
/// `cost_transactions.work_item_id -> work_items.project_id -> projects.owner_id`.
///
/// Nilai realisasi item dan proyek tidak disimpan sebagai kolom tersendiri.
/// Keduanya dijumlahkan dari transaksi agar tidak ada data turunan yang bisa
/// tidak konsisten.
class LocalCostRepository {
  LocalCostRepository({
    required LocalDatabaseService databaseService,
    String? Function()? currentUserIdProvider,
    Random? random,
  }) : this._(
         databaseService,
         currentUserIdProvider,
         random ?? Random.secure(),
       );

  LocalCostRepository._(
    this._databaseService,
    this._currentUserIdProvider,
    this._random,
  );

  final LocalDatabaseService _databaseService;
  final String? Function()? _currentUserIdProvider;
  final Random _random;

  /// Memuat seluruh transaksi realisasi pada satu proyek milik pengguna aktif.
  Future<List<CostTransactionEntry>> loadTransactionsForProject(
    String projectId,
  ) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <CostTransactionEntry>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT
        ct.id,
        ct.work_item_id,
        ct.amount,
        ct.description,
        ct.transaction_date,
        ct.created_at,
        wi.name AS work_item_name
      FROM ${LocalDatabaseService.tableCostTransactions} ct
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ct.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND wi.project_id = ?
      ORDER BY ct.transaction_date DESC, ct.created_at DESC, ct.rowid DESC
      ''',
      <Object?>[ownerId, projectId],
    );
    return rows.map(_entryFromRow).toList(growable: false);
  }

  /// Memuat transaksi realisasi satu item milik pengguna aktif.
  Future<List<CostTransactionEntry>> loadTransactionsForWorkItem(
    String workItemId,
  ) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <CostTransactionEntry>[];

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT
        ct.id,
        ct.work_item_id,
        ct.amount,
        ct.description,
        ct.transaction_date,
        ct.created_at,
        wi.name AS work_item_name
      FROM ${LocalDatabaseService.tableCostTransactions} ct
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ct.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND ct.work_item_id = ?
      ORDER BY ct.transaction_date DESC, ct.created_at DESC, ct.rowid DESC
      ''',
      <Object?>[ownerId, workItemId],
    );
    return rows.map(_entryFromRow).toList(growable: false);
  }

  /// Menjumlahkan realisasi per item untuk satu proyek milik pengguna aktif.
  ///
  /// Item tanpa transaksi tidak muncul di map; pemanggil memakai nilai 0.
  Future<Map<String, double>> loadRealizationByWorkItemForProject(
    String projectId,
  ) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <String, double>{};

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT ct.work_item_id, SUM(ct.amount) AS total
      FROM ${LocalDatabaseService.tableCostTransactions} ct
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ct.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND wi.project_id = ?
      GROUP BY ct.work_item_id
      ''',
      <Object?>[ownerId, projectId],
    );
    return <String, double>{
      for (final row in rows)
        (row['work_item_id'] ?? '').toString(): _toDouble(row['total']),
    };
  }

  /// Total realisasi satu proyek milik pengguna aktif.
  Future<double> totalRealizationForProject(String projectId) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return 0;

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT COALESCE(SUM(ct.amount), 0) AS total
      FROM ${LocalDatabaseService.tableCostTransactions} ct
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ct.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND wi.project_id = ?
      ''',
      <Object?>[ownerId, projectId],
    );
    return rows.isEmpty ? 0 : _toDouble(rows.first['total']);
  }

  /// Total realisasi satu item milik pengguna aktif.
  Future<double> totalRealizationForWorkItem(String workItemId) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return 0;

    final database = await _databaseService.database;
    final rows = await database.rawQuery(
      '''
      SELECT COALESCE(SUM(ct.amount), 0) AS total
      FROM ${LocalDatabaseService.tableCostTransactions} ct
      INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
        ON wi.id = ct.work_item_id
      INNER JOIN ${LocalDatabaseService.tableProjects} p
        ON p.id = wi.project_id
      WHERE p.owner_id = ? AND ct.work_item_id = ?
      ''',
      <Object?>[ownerId, workItemId],
    );
    return rows.isEmpty ? 0 : _toDouble(rows.first['total']);
  }

  /// Mencatat transaksi realisasi baru secara atomik.
  ///
  /// Validasi nominal dan kepemilikan dilakukan sebelum insert. Bila item tidak
  /// ditemukan atau bukan milik pengguna aktif, tidak ada baris yang ditulis.
  Future<CostTransactionEntry> addTransaction({
    required String workItemId,
    required double amount,
    required DateTime transactionDate,
    String? description,
  }) async {
    final ownerId = _requireOwner();
    CostRules.validateAmount(amount);

    final database = await _databaseService.database;
    return database.transaction<CostTransactionEntry>((transaction) async {
      final rows = await transaction.rawQuery(
        '''
        SELECT wi.name AS work_item_name
        FROM ${LocalDatabaseService.tableWorkItems} wi
        INNER JOIN ${LocalDatabaseService.tableProjects} p
          ON p.id = wi.project_id
        WHERE wi.id = ? AND p.owner_id = ?
        LIMIT 1
        ''',
        <Object?>[workItemId, ownerId],
      );
      if (rows.isEmpty) {
        throw StateError(
          'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses '
          'untuk mencatat realisasi biaya.',
        );
      }

      final normalizedDate = DateTime(
        transactionDate.year,
        transactionDate.month,
        transactionDate.day,
      );
      final entry = CostTransactionEntry(
        id: _newId('ct'),
        workItemId: workItemId,
        workItemName: (rows.first['work_item_name'] ?? 'Item Pekerjaan')
            .toString(),
        amount: amount,
        transactionDate: normalizedDate,
        description: _cleanDescription(description),
        createdAt: DateTime.now().toUtc(),
      );

      await transaction.insert(
        LocalDatabaseService.tableCostTransactions,
        entry.toMap(),
      );
      return entry;
    });
  }

  CostTransactionEntry _entryFromRow(Map<String, Object?> row) {
    return CostTransactionEntry.fromMap(
      row,
      workItemName: row['work_item_name']?.toString(),
    );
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
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mencatat '
        'realisasi biaya.',
      );
    }
    return ownerId;
  }

  String? _cleanDescription(String? description) {
    final cleaned = description?.trim();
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

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

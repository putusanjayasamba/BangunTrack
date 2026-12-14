import 'dart:math';
import 'dart:typed_data';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/cost_realization/data/local_cost_repository.dart';
import 'package:progres_proyek_rab/features/cost_realization/domain/cost_rules.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_photo_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_progress_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_work_item_repository.dart';
import 'package:progres_proyek_rab/features/work_items/domain/progress_rules.dart';

/// Implementasi [DashboardRepository] lokal (SQLite) untuk Tahap 7.
///
/// Daftar proyek, seluruh CRUD item pekerjaan RAB, progres, riwayat progres,
/// realisasi biaya, peringatan biaya, dan dokumentasi foto memakai SQLite.
/// Nilai item, bobot, total RAB, total realisasi, dan progres keseluruhan
/// proyek dihitung dari data SQLite yang sama.
class LocalProjectDashboardRepository implements DashboardRepository {
  LocalProjectDashboardRepository({
    required LocalProjectRepository projectRepository,
    LocalWorkItemRepository? workItemRepository,
    LocalProgressRepository? progressRepository,
    LocalCostRepository? costRepository,
    LocalPhotoRepository? photoRepository,
  }) : this._(
         projectRepository,
         workItemRepository ??
             LocalWorkItemRepository(
               databaseService: projectRepository.databaseService,
               currentUserIdProvider: projectRepository.currentUserIdProvider,
             ),
         progressRepository ??
             LocalProgressRepository(
               databaseService: projectRepository.databaseService,
               currentUserIdProvider: projectRepository.currentUserIdProvider,
             ),
         costRepository ??
             LocalCostRepository(
               databaseService: projectRepository.databaseService,
               currentUserIdProvider: projectRepository.currentUserIdProvider,
             ),
         photoRepository ??
             LocalPhotoRepository(
               databaseService: projectRepository.databaseService,
               currentUserIdProvider: () => projectRepository.currentUserIdProvider?.call(),
             ),
       );

  LocalProjectDashboardRepository._(
    this._projectRepository,
    this._workItemRepository,
    this._progressRepository,
    this._costRepository,
    this._photoRepository,
  );

  static const String _sampleMutationError =
      'Data contoh tidak dapat diubah. Buat proyek baru untuk mulai mencatat data.';
  static const String _emptyProjectMutationError =
      'Belum ada proyek. Buat proyek baru untuk mulai mencatat data.';

  final LocalProjectRepository _projectRepository;
  final LocalWorkItemRepository _workItemRepository;
  final LocalProgressRepository _progressRepository;
  final LocalCostRepository _costRepository;
  final LocalPhotoRepository _photoRepository;

  DashboardSnapshot? _cachedSnapshot;
  String? _selectedProjectId;

  @override
  Future<DashboardSnapshot> loadDashboard({String? activeProjectId}) async {
    if (activeProjectId != null) {
      _selectedProjectId = activeProjectId;
    }

    final projects = await _projectRepository.loadProjects();
    if (projects.isEmpty) {
      _selectedProjectId = null;
      _cachedSnapshot = DashboardSnapshot.empty();
      return _cachedSnapshot!;
    }

    final activeProject = projects.firstWhere(
      (project) => project.id == _selectedProjectId,
      orElse: () => projects.first,
    );
    _selectedProjectId = activeProject.id;

    final activeItems = await _workItemRepository.loadWorkItems(
      activeProject.id,
    );
    final realizationByItem = await _costRepository
        .loadRealizationByWorkItemForProject(activeProject.id);
    final itemsWithRealization = activeItems
        .map(
          (item) =>
              item.copyWith(realizationAmount: realizationByItem[item.id] ?? 0),
        )
        .toList(growable: false);
    final weightedItems = withComputedWeights(itemsWithRealization);
    final history = await _progressRepository.loadHistoryForProject(
      activeProject.id,
    );
    final transactions = await _costRepository.loadTransactionsForProject(
      activeProject.id,
    );

    // Metrik kartu proyek memakai seluruh item milik pengguna aktif, bukan
    // hanya item proyek yang sedang dibuka.
    final allOwnedItems = await _workItemRepository.loadAllOwnedWorkItems();
    final metrics = computeProjectMetrics(allOwnedItems);

    _cachedSnapshot = DashboardSnapshot(
      projects: projects,
      activeProject: activeProject,
      workItems: weightedItems,
      progressHistory: history,
      costTransactions: transactions,
      projectMetricsById: <String, ProjectCardMetrics>{
        for (final project in projects)
          project.id:
              metrics[project.id] ??
              const ProjectCardMetrics(progressPercent: 0, itemCount: 0),
      },
      isSampleData: false,
    );
    return _cachedSnapshot!;
  }

  @override
  Future<DashboardSnapshot> selectActiveProject(String projectId) {
    return loadDashboard(activeProjectId: projectId);
  }

  @override
  Future<DashboardSnapshot> createProject({
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async {
    final created = await _projectRepository.createProject(
      name: name,
      code: code,
      location: location,
      startDate: startDate,
      description: description,
    );
    _selectedProjectId = created.id;
    return loadDashboard(activeProjectId: created.id);
  }

  @override
  Future<DashboardSnapshot> updateProject({
    required String id,
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async {
    await _projectRepository.updateProject(
      id: id,
      name: name,
      code: code,
      location: location,
      startDate: startDate,
      description: description,
    );
    return loadDashboard(activeProjectId: id);
  }

  @override
  Future<DashboardSnapshot> deleteProject(String id) async {
    await _projectRepository.deleteProject(id);
    if (_selectedProjectId == id) {
      _selectedProjectId = null;
    }
    return loadDashboard();
  }

  @override
  Future<DashboardSnapshot> addWorkItem({
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _workItemRepository.createWorkItem(
      projectId: current.activeProject.id,
      name: name,
      volume: volume,
      unit: unit,
      unitPrice: unitPrice,
    );
    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  @override
  Future<DashboardSnapshot> updateWorkItem({
    required String id,
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _workItemRepository.updateWorkItem(
      id: id,
      name: name,
      volume: volume,
      unit: unit,
      unitPrice: unitPrice,
    );
    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  @override
  Future<DashboardSnapshot> deleteWorkItem(String id) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _workItemRepository.deleteWorkItem(id);
    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  // ---------------------------------------------------------------------------
  // Progres, riwayat progres, dan realisasi biaya sudah memakai SQLite (Tahap 6).

  // ---------------------------------------------------------------------------

  @override
  Future<DashboardSnapshot> updateProgressAndRealization({
    required String id,
    required double progressPercent,
    required double realizationAmount,
    String? note,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    final target = current.workItems.firstWhere(
      (item) => item.id == id,
      orElse: () => throw StateError('Item pekerjaan tidak ditemukan.'),
    );

    // Aturan progres tetap divalidasi sebelum ada penulisan apa pun.
    ProgressRules.validateTransition(
      currentProgress: target.progressPercent,
      newProgress: progressPercent,
    );
    if (!realizationAmount.isFinite || realizationAmount < 0) {
      throw StateError('Realisasi biaya tidak boleh negatif atau tidak valid.');
    }
    if (realizationAmount < target.realizationAmount) {
      throw StateError(
        'Realisasi biaya tidak dapat diturunkan. '
        'Perubahan realisasi harus dicatat melalui transaksi biaya.',
      );
    }

    final realizationDelta = realizationAmount - target.realizationAmount;
    if (realizationDelta > 0) {
      CostRules.validateAmount(realizationDelta);
    }

    final ownerId = _requireOwner();
    final database = _projectRepository.databaseService;
    final db = await database.database;

    await db.transaction<void>((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT wi.id, wi.project_id, wi.name, wi.volume, wi.unit,
               wi.unit_price, wi.progress, wi.created_at, wi.updated_at
        FROM ${LocalDatabaseService.tableWorkItems} wi
        INNER JOIN ${LocalDatabaseService.tableProjects} p
          ON p.id = wi.project_id
        WHERE wi.id = ? AND p.owner_id = ?
        LIMIT 1
        ''',
        <Object?>[id, ownerId],
      );
      if (rows.isEmpty) {
        throw StateError(
          'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses '
          'untuk memperbarui progresnya.',
        );
      }

      final currentRow = RabWorkItem.fromMap(rows.first);
      ProgressRules.validateTransition(
        currentProgress: currentRow.progressPercent,
        newProgress: progressPercent,
      );

      final now = DateTime.now().toUtc();
      if (realizationDelta > 0) {
        final normalizedDate = DateTime(now.year, now.month, now.day);
        final txEntry = CostTransactionEntry(
          id: _newId('ct'),
          workItemId: id,
          workItemName: currentRow.name,
          amount: realizationDelta,
          transactionDate: normalizedDate,
          description: _cleanNote(note),
          createdAt: now,
        );
        await txn.insert(
          LocalDatabaseService.tableCostTransactions,
          txEntry.toMap(),
        );
      }

      final updatedCount = await txn.update(
        LocalDatabaseService.tableWorkItems,
        <String, dynamic>{
          'progress': progressPercent,
          'updated_at': now.toIso8601String(),
        },
        where:
            'id = ? AND project_id IN (SELECT id FROM ${LocalDatabaseService.tableProjects} WHERE owner_id = ?)',
        whereArgs: <Object?>[id, ownerId],
      );
      if (updatedCount == 0) {
        throw StateError(
          'Item pekerjaan tidak ditemukan atau Anda tidak memiliki akses '
          'untuk memperbarui progresnya.',
        );
      }

      final historyEntry = ProgressHistoryEntry(
        id: _newId('ph'),
        workItemId: id,
        workItemName: currentRow.name,
        previousProgress: currentRow.progressPercent,
        newProgress: progressPercent,
        updatedAt: now,
        note: _cleanNote(note),
      );
      await txn.insert(
        LocalDatabaseService.tableProgressHistory,
        historyEntry.toMap(),
      );
    });

    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  @override
  Future<DashboardSnapshot> addCostTransaction({
    required String workItemId,
    required double amount,
    required DateTime transactionDate,
    String? description,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _costRepository.addTransaction(
      workItemId: workItemId,
      amount: amount,
      transactionDate: transactionDate,
      description: description,
    );

    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  @override
  Future<List<WorkItemPhotoEntry>> loadWorkItemPhotos(String workItemId) {
    final snapshot = _cachedSnapshot;
    if (snapshot != null && (snapshot.isSampleData || !snapshot.hasProjects)) {
      return Future<List<WorkItemPhotoEntry>>.value(
        const <WorkItemPhotoEntry>[],
      );
    }
    return _photoRepository.loadPhotos(workItemId);
  }

  @override
  Future<DashboardSnapshot> uploadWorkItemPhoto({
    required String workItemId,
    required Uint8List bytes,
    required String fileName,
    String? description,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _photoRepository.addPhoto(
      workItemId: workItemId,
      bytes: bytes,
      fileName: fileName,
      description: description,
    );

    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  @override
  Future<DashboardSnapshot> deleteWorkItemPhoto({
    required String photoId,
    required String workItemId,
  }) async {
    final current = await _currentOrLoad();
    _ensureNotSampleData(current);

    await _photoRepository.deletePhoto(photoId: photoId, workItemId: workItemId);
    return loadDashboard(activeProjectId: current.activeProject.id);
  }

  Future<DashboardSnapshot> _currentOrLoad() async {
    return _cachedSnapshot ?? await loadDashboard();
  }

  void _ensureNotSampleData(DashboardSnapshot snapshot) {
    if (snapshot.isSampleData) {
      throw StateError(_sampleMutationError);
    }
    if (!snapshot.hasProjects) {
      throw StateError(_emptyProjectMutationError);
    }
  }

  String _requireOwner() {
    final provider = _projectRepository.currentUserIdProvider;
    final ownerId = provider?.call()?.trim();
    if (ownerId == null || ownerId.isEmpty) {
      throw StateError(
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mencatat data.',
      );
    }
    return ownerId;
  }

  String? _cleanNote(String? note) {
    final cleaned = note?.trim();
    return (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  String _newId(String prefix) {
    final bytes = List<int>.generate(12, (_) => Random.secure().nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_$suffix';
  }
}

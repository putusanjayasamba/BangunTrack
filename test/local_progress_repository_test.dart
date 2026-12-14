import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_dashboard_repository.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_progress_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_work_item_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDirectory;
  late LocalDatabaseService databaseService;
  late String currentUserId;
  late LocalProjectRepository projectRepository;
  late LocalWorkItemRepository workItemRepository;
  late LocalProgressRepository progressRepository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'banguntrack_progress_',
    );
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'progress_test.db'),
    );
    await databaseService.init();

    currentUserId = '';
    String? currentUserIdProvider() => currentUserId;
    projectRepository = LocalProjectRepository(
      databaseService: databaseService,
      currentUserIdProvider: currentUserIdProvider,
    );
    workItemRepository = LocalWorkItemRepository(
      databaseService: databaseService,
      currentUserIdProvider: currentUserIdProvider,
    );
    progressRepository = LocalProgressRepository(
      databaseService: databaseService,
      currentUserIdProvider: currentUserIdProvider,
    );
  });

  tearDown(() async {
    await databaseService.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  Future<void> seedUser(String id, String email) async {
    final database = await databaseService.database;
    await database.insert(LocalDatabaseService.tableUsers, <String, dynamic>{
      'id': id,
      'full_name': 'Pengguna $id',
      'email': email,
      'password_hash': 'hash-tidak-dipakai-pada-tes-progres',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<ProjectSummary> createProject({
    String name = 'Pembangunan Rumah',
    String code = 'PRJ-001',
  }) {
    return projectRepository.createProject(
      name: name,
      code: code,
      location: 'Denpasar, Bali',
      startDate: DateTime(2026, 12, 13),
    );
  }

  Future<RabWorkItem> createItem(
    String projectId, {
    String name = 'Pondasi',
    double volume = 10,
    double unitPrice = 100000,
  }) {
    return workItemRepository.createWorkItem(
      projectId: projectId,
      name: name,
      volume: volume,
      unit: 'm³',
      unitPrice: unitPrice,
    );
  }

  group('LocalProgressRepository initial state', () {
    test('new work item starts at 0% with no history', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      expect(item.progressPercent, 0);
      expect(
        await progressRepository.loadHistoryForProject(project.id),
        isEmpty,
      );
      expect(await progressRepository.loadHistoryForWorkItem(item.id), isEmpty);
    });
  });

  group('LocalProgressRepository updates', () {
    test('stores latest progress and writes a history entry', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      final result = await progressRepository.updateProgress(
        workItemId: item.id,
        progressPercent: 40,
        note: 'Pengecoran tahap 1',
      );

      expect(result.item.progressPercent, 40);
      expect(result.historyEntry.workItemId, item.id);
      expect(result.historyEntry.workItemName, 'Pondasi');
      expect(result.historyEntry.previousProgress, 0);
      expect(result.historyEntry.newProgress, 40);
      expect(result.historyEntry.note, 'Pengecoran tahap 1');

      final reloaded = await workItemRepository.findWorkItem(item.id);
      expect(reloaded!.progressPercent, 40);

      final history = await progressRepository.loadHistoryForProject(
        project.id,
      );
      expect(history, hasLength(1));
      expect(history.single.workItemId, item.id);
      expect(history.single.previousProgress, 0);
      expect(history.single.newProgress, 40);
    });

    test('rejects progress lower than the previous value', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      await progressRepository.updateProgress(
        workItemId: item.id,
        progressPercent: 40,
      );

      await expectLater(
        progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 30,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Progres tidak dapat diturunkan'),
          ),
        ),
      );

      final reloaded = await workItemRepository.findWorkItem(item.id);
      expect(reloaded!.progressPercent, 40);
      final history = await progressRepository.loadHistoryForProject(
        project.id,
      );
      expect(history, hasLength(1));
    });

    test('rejects progress outside the 0-100 range', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      for (final invalid in <double>[
        -0.01,
        -10,
        100.01,
        150,
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        await expectLater(
          progressRepository.updateProgress(
            workItemId: item.id,
            progressPercent: invalid,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('Progres harus berada di antara 0 dan 100'),
            ),
          ),
          reason: 'progress $invalid harus ditolak',
        );
      }

      final reloaded = await workItemRepository.findWorkItem(item.id);
      expect(reloaded!.progressPercent, 0);
      expect(
        await progressRepository.loadHistoryForProject(project.id),
        isEmpty,
      );
    });

    test(
      'records every successful progress change in newest-first order',
      () async {
        await seedUser('user-a', 'a@banguntrack.id');
        currentUserId = 'user-a';
        final project = await createProject();
        final item = await createItem(project.id);

        await progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 20,
        );
        await progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 55,
        );
        await progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 80,
        );

        final history = await progressRepository.loadHistoryForProject(
          project.id,
        );
        expect(history, hasLength(3));
        expect(history[0].previousProgress, 55);
        expect(history[0].newProgress, 80);
        expect(history[1].previousProgress, 20);
        expect(history[1].newProgress, 55);
        expect(history[2].previousProgress, 0);
        expect(history[2].newProgress, 20);
        expect(
          history.every((entry) => entry.workItemName == 'Pondasi'),
          isTrue,
        );

        final itemHistory = await progressRepository.loadHistoryForWorkItem(
          item.id,
        );
        expect(itemHistory.map((entry) => entry.newProgress), <double>[
          80,
          55,
          20,
        ]);
      },
    );

    test('rolls back progress when history insertion fails', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      final database = await databaseService.database;
      await database.execute('''
        CREATE TRIGGER fail_progress_history_insert
        BEFORE INSERT ON ${LocalDatabaseService.tableProgressHistory}
        BEGIN
          SELECT RAISE(ABORT, 'forced history failure');
        END;
      ''');

      await expectLater(
        progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 50,
        ),
        throwsA(isA<DatabaseException>()),
      );

      final reloaded = await workItemRepository.findWorkItem(item.id);
      expect(reloaded!.progressPercent, 0);
      expect(
        await progressRepository.loadHistoryForProject(project.id),
        isEmpty,
      );
    });

    test('requires an active local session', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      currentUserId = '';

      await expectLater(
        progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 10,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Sesi login tidak ditemukan'),
          ),
        ),
      );
    });
  });

  group('LocalProgressRepository ownership', () {
    test('isolates progress updates and history between users', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      await seedUser('user-b', 'b@banguntrack.id');

      currentUserId = 'user-a';
      final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');
      final itemA = await createItem(projectA.id, name: 'Pondasi A');
      await progressRepository.updateProgress(
        workItemId: itemA.id,
        progressPercent: 30,
      );

      currentUserId = 'user-b';
      expect(
        await progressRepository.loadHistoryForProject(projectA.id),
        isEmpty,
      );
      expect(
        await progressRepository.loadHistoryForWorkItem(itemA.id),
        isEmpty,
      );

      await expectLater(
        progressRepository.updateProgress(
          workItemId: itemA.id,
          progressPercent: 60,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('tidak memiliki akses'),
          ),
        ),
      );

      currentUserId = 'user-a';
      final reloaded = await workItemRepository.findWorkItem(itemA.id);
      expect(reloaded!.progressPercent, 30);
      expect(
        await progressRepository.loadHistoryForProject(projectA.id),
        hasLength(1),
      );
    });
  });

  group('Overall project progress', () {
    test('uses weight x progress for every work item', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();

      final itemA = await createItem(
        project.id,
        name: 'Pekerjaan A',
        volume: 10,
        unitPrice: 100000,
      );
      final itemB = await createItem(
        project.id,
        name: 'Pekerjaan B',
        volume: 30,
        unitPrice: 100000,
      );

      await progressRepository.updateProgress(
        workItemId: itemA.id,
        progressPercent: 100,
      );
      await progressRepository.updateProgress(
        workItemId: itemB.id,
        progressPercent: 20,
      );

      final items = withComputedWeights(
        await workItemRepository.loadWorkItems(project.id),
      );
      final itemAById = items.firstWhere((item) => item.id == itemA.id);
      final itemBById = items.firstWhere((item) => item.id == itemB.id);

      expect(itemAById.weightPercent, closeTo(25, 0.0001));
      expect(itemBById.weightPercent, closeTo(75, 0.0001));

      final snapshot = DashboardSnapshot(
        projects: <ProjectSummary>[project],
        activeProject: project,
        workItems: items,
        progressHistory: const <ProgressHistoryEntry>[],
      );

      // 25% x 100 + 75% x 20 = 40.
      expect(snapshot.overallProgressPercent, closeTo(40, 0.0001));
      expect(
        snapshot.metricsForProject(project.id).progressPercent,
        closeTo(40, 0.0001),
      );
    });
  });

  group('LocalProjectDashboardRepository progress integration', () {
    late LocalProjectDashboardRepository dashboard;

    setUp(() async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      dashboard = LocalProjectDashboardRepository(
        projectRepository: projectRepository,
        workItemRepository: workItemRepository,
        progressRepository: progressRepository,
      );
    });

    test('saves progress through the dashboard and reloads history', () async {
      final project = await createProject();
      final withItem = await dashboard.addWorkItem(
        name: 'Pondasi',
        volume: 10,
        unit: 'm³',
        unitPrice: 100000,
        weightPercent: 100,
      );
      final itemId = withItem.workItems.single.id;

      final updated = await dashboard.updateProgressAndRealization(
        id: itemId,
        progressPercent: 45,
        realizationAmount: 0,
      );

      expect(updated.workItems.single.progressPercent, 45);
      expect(updated.progressHistory, hasLength(1));
      expect(updated.progressHistory.single.workItemName, 'Pondasi');
      expect(updated.progressHistory.single.previousProgress, 0);
      expect(updated.progressHistory.single.newProgress, 45);
      expect(updated.overallProgressPercent, 45);

      final reloaded = await dashboard.loadDashboard(
        activeProjectId: project.id,
      );
      expect(reloaded.workItems.single.progressPercent, 45);
      expect(reloaded.progressHistory.single.newProgress, 45);
    });

    test('rejects a lower progress through the dashboard', () async {
      final project = await createProject();
      final withItem = await dashboard.addWorkItem(
        name: 'Pondasi',
        volume: 10,
        unit: 'm³',
        unitPrice: 100000,
        weightPercent: 100,
      );
      final itemId = withItem.workItems.single.id;

      await dashboard.updateProgressAndRealization(
        id: itemId,
        progressPercent: 50,
        realizationAmount: 0,
      );

      await expectLater(
        dashboard.updateProgressAndRealization(
          id: itemId,
          progressPercent: 40,
          realizationAmount: 0,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Progres tidak dapat diturunkan'),
          ),
        ),
      );

      final reloaded = await dashboard.loadDashboard(
        activeProjectId: project.id,
      );
      expect(reloaded.workItems.single.progressPercent, 50);
      expect(reloaded.progressHistory, hasLength(1));
    });

    test(
      'verifies UAS example: RAB 100 jt, progress 65%, Dinding 18 jt over budget, and rejects 50% -> 40%',
      () async {
        await seedUser('user-uas', 'uas@banguntrack.id');
        currentUserId = 'user-uas';
        final project = await projectRepository.createProject(
          name: 'Pembangunan Rumah Tinggal',
          code: 'PRJ-001',
          location: 'Denpasar',
          startDate: DateTime(2026, 12, 11),
        );

        await dashboard.addWorkItem(
          name: 'Pondasi',
          volume: 50,
          unit: 'm³',
          unitPrice: 1000000,
          weightPercent: 0,
        );
        await dashboard.addWorkItem(
          name: 'Dinding',
          volume: 200,
          unit: 'm²',
          unitPrice: 150000,
          weightPercent: 0,
        );
        final afterItems = await dashboard.addWorkItem(
          name: 'Atap',
          volume: 100,
          unit: 'm²',
          unitPrice: 200000,
          weightPercent: 0,
        );

        expect(afterItems.totalRabBudget, 100000000);

        final pondasi = afterItems.workItems.firstWhere(
          (item) => item.name == 'Pondasi',
        );
        final dinding = afterItems.workItems.firstWhere(
          (item) => item.name == 'Dinding',
        );

        await dashboard.updateProgressAndRealization(
          id: pondasi.id,
          progressPercent: 100,
          realizationAmount: 0,
        );
        final afterDindingProgress = await dashboard
            .updateProgressAndRealization(
              id: dinding.id,
              progressPercent: 50,
              realizationAmount: 18000000,
              note: 'Realisasi dinding melebihi batas progres',
            );

        expect(afterDindingProgress.totalRabBudget, 100000000);
        expect(
          afterDindingProgress.overallProgressPercent,
          closeTo(65, 0.0001),
        );

        final updatedDinding = afterDindingProgress.workItems.firstWhere(
          (item) => item.id == dinding.id,
        );
        expect(updatedDinding.rabValue, 30000000);
        expect(updatedDinding.progressBudgetLimit, 15000000);
        expect(updatedDinding.isOverBudget, isTrue);
        expect(updatedDinding.overBudgetAmount, 3000000);
        expect(
          afterDindingProgress.overBudgetItems.map((item) => item.name),
          contains('Dinding'),
        );

        await expectLater(
          dashboard.updateProgressAndRealization(
            id: dinding.id,
            progressPercent: 40,
            realizationAmount: 18000000,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('Progres tidak dapat diturunkan'),
            ),
          ),
        );

        final persisted = await dashboard.loadDashboard(
          activeProjectId: project.id,
        );
        expect(
          persisted.workItems.firstWhere((item) => item.id == dinding.id).progressPercent,
          50,
        );
        expect(persisted.overallProgressPercent, closeTo(65, 0.0001));
      },
    );
  });
}

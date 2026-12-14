import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/cost_realization/data/local_cost_repository.dart';
import 'package:progres_proyek_rab/features/cost_realization/domain/cost_rules.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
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
  late LocalCostRepository costRepository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('banguntrack_cost_');
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'cost_test.db'),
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
    costRepository = LocalCostRepository(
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
      'password_hash': 'hash-tidak-dipakai-pada-tes-biaya',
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

  group('LocalCostRepository', () {
    test('adds and reads cost transactions for an owned work item', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      final saved = await costRepository.addTransaction(
        workItemId: item.id,
        amount: 250000,
        transactionDate: DateTime(2026, 12, 10),
        description: 'Pembelian semen',
      );

      expect(saved.workItemId, item.id);
      expect(saved.workItemName, 'Pondasi');
      expect(saved.amount, 250000);
      expect(saved.description, 'Pembelian semen');
      expect(saved.formattedDate, '2026-12-10');

      final transactions = await costRepository.loadTransactionsForProject(
        project.id,
      );
      expect(transactions, hasLength(1));
      expect(transactions.single.amount, 250000);
      expect(transactions.single.workItemName, 'Pondasi');

      final byItem = await costRepository.loadRealizationByWorkItemForProject(
        project.id,
      );
      expect(byItem[item.id], 250000);
      expect(
        await costRepository.totalRealizationForProject(project.id),
        250000,
      );
      expect(await costRepository.totalRealizationForWorkItem(item.id), 250000);
    });

    test('rejects negative, zero, and invalid nominal values', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      for (final invalid in <double>[
        -1,
        -1000,
        0,
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        await expectLater(
          costRepository.addTransaction(
            workItemId: item.id,
            amount: invalid,
            transactionDate: DateTime(2026, 12, 10),
          ),
          throwsA(isA<StateError>()),
          reason: 'amount $invalid harus ditolak',
        );
      }

      expect(
        await costRepository.loadTransactionsForProject(project.id),
        isEmpty,
      );
    });

    test('computes total realization across items in a project', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final itemA = await createItem(project.id, name: 'Pondasi');
      final itemB = await createItem(
        project.id,
        name: 'Atap',
        unitPrice: 50000,
      );

      await costRepository.addTransaction(
        workItemId: itemA.id,
        amount: 100000,
        transactionDate: DateTime(2026, 12, 10),
      );
      await costRepository.addTransaction(
        workItemId: itemB.id,
        amount: 200000,
        transactionDate: DateTime(2026, 12, 11),
      );
      await costRepository.addTransaction(
        workItemId: itemA.id,
        amount: 50000,
        transactionDate: DateTime(2026, 12, 12),
      );

      expect(
        await costRepository.totalRealizationForProject(project.id),
        350000,
      );
      expect(
        await costRepository.totalRealizationForWorkItem(itemA.id),
        150000,
      );
      expect(
        await costRepository.totalRealizationForWorkItem(itemB.id),
        200000,
      );
    });

    test('isolates cost data between users', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      await seedUser('user-b', 'b@banguntrack.id');

      currentUserId = 'user-a';
      final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');
      final itemA = await createItem(projectA.id, name: 'Pondasi A');
      await costRepository.addTransaction(
        workItemId: itemA.id,
        amount: 100000,
        transactionDate: DateTime(2026, 12, 10),
      );

      currentUserId = 'user-b';
      expect(
        await costRepository.loadTransactionsForProject(projectA.id),
        isEmpty,
      );
      expect(
        await costRepository.loadRealizationByWorkItemForProject(projectA.id),
        isEmpty,
      );
      await expectLater(
        costRepository.addTransaction(
          workItemId: itemA.id,
          amount: 50000,
          transactionDate: DateTime(2026, 12, 11),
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
      expect(
        await costRepository.totalRealizationForProject(projectA.id),
        100000,
      );
    });

    test('persists transactions after the database is reopened', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();
      final item = await createItem(project.id);

      await costRepository.addTransaction(
        workItemId: item.id,
        amount: 125000,
        transactionDate: DateTime(2026, 12, 10),
        description: 'Persisted',
      );

      final dbPath = await databaseService.databasePath;
      await databaseService.close();

      databaseService = LocalDatabaseService(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      await databaseService.init();
      costRepository = LocalCostRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => currentUserId,
      );

      final transactions = await costRepository.loadTransactionsForProject(
        project.id,
      );
      expect(transactions, hasLength(1));
      expect(transactions.single.amount, 125000);
      expect(transactions.single.description, 'Persisted');
    });
  });

  group('Cost warning rules', () {
    test('warns only when realization exceeds progress-based budget limit', () {
      // nilai item = 10 * 100000 = 1.000.000, progres 40% => batas 400.000
      expect(
        CostRules.progressBudgetLimit(rabValue: 1000000, progressPercent: 40),
        400000,
      );
      expect(
        CostRules.isOverBudget(
          realizationAmount: 400000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        isFalse,
      );
      expect(
        CostRules.isOverBudget(
          realizationAmount: 400001,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        isTrue,
      );
      expect(
        CostRules.overBudgetAmount(
          realizationAmount: 450000,
          rabValue: 1000000,
          progressPercent: 40,
        ),
        50000,
      );
    });

    test('RabWorkItem exposes over-budget status based on progress', () {
      const item = RabWorkItem(
        id: 'wi-1',
        projectId: 'prj-1',
        name: 'Pondasi',
        volume: 10,
        unit: 'm3',
        unitPrice: 100000,
        weightPercent: 100,
        progressPercent: 40,
        realizationAmount: 450000,
      );

      expect(item.rabValue, 1000000);
      expect(item.progressBudgetLimit, 400000);
      expect(item.isOverBudget, isTrue);
      expect(item.overBudgetAmount, 50000);
    });
  });

  group('LocalProjectDashboardRepository cost integration', () {
    late LocalProjectDashboardRepository dashboard;

    setUp(() async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      dashboard = LocalProjectDashboardRepository(
        projectRepository: projectRepository,
        workItemRepository: workItemRepository,
        progressRepository: progressRepository,
        costRepository: costRepository,
      );
    });

    test('adds transaction and updates dashboard totals and warning', () async {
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
        progressPercent: 40,
        realizationAmount: 0,
      );

      final afterCost = await dashboard.addCostTransaction(
        workItemId: itemId,
        amount: 450000,
        transactionDate: DateTime(2026, 12, 10),
        description: 'Belanja material',
      );

      expect(afterCost.totalRealization, 450000);
      expect(afterCost.costTransactions, hasLength(1));
      expect(afterCost.costTransactions.single.workItemName, 'Pondasi');
      expect(afterCost.workItems.single.realizationAmount, 450000);
      expect(afterCost.overBudgetItems, hasLength(1));
      expect(afterCost.overBudgetItems.single.overBudgetAmount, 50000);

      final reloaded = await dashboard.loadDashboard(
        activeProjectId: project.id,
      );
      expect(reloaded.totalRealization, 450000);
      expect(reloaded.costTransactions.single.amount, 450000);
      expect(reloaded.overBudgetItems.single.name, 'Pondasi');
    });

    test('no warning when realization is within progress limit', () async {
      await createProject();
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
        progressPercent: 40,
        realizationAmount: 0,
      );
      final afterCost = await dashboard.addCostTransaction(
        workItemId: itemId,
        amount: 400000,
        transactionDate: DateTime(2026, 12, 10),
      );

      expect(afterCost.overBudgetItems, isEmpty);
      expect(afterCost.workItems.single.isOverBudget, isFalse);
    });

    test(
      'combined progress+realization dialog path works atomically',
      () async {
        await createProject();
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
          progressPercent: 30,
          realizationAmount: 200000,
          note: 'Pekerjaan awal + pembelian material',
        );

        expect(updated.workItems.single.progressPercent, 30);
        expect(updated.workItems.single.realizationAmount, 200000);
        expect(updated.progressHistory, hasLength(1));
        expect(updated.costTransactions, hasLength(1));
        expect(updated.costTransactions.single.amount, 200000);
        expect(updated.overBudgetItems, isEmpty);
      },
    );

    test('rejects lower realization through dashboard update', () async {
      await createProject();
      final withItem = await dashboard.addWorkItem(
        name: 'Pondasi',
        volume: 10,
        unit: 'm3',
        unitPrice: 100000,
        weightPercent: 100,
      );
      final itemId = withItem.workItems.single.id;

      await dashboard.updateProgressAndRealization(
        id: itemId,
        progressPercent: 20,
        realizationAmount: 200000,
      );

      await expectLater(
        dashboard.updateProgressAndRealization(
          id: itemId,
          progressPercent: 30,
          realizationAmount: 100000,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('tidak dapat diturunkan'),
          ),
        ),
      );
    });

    test('persists dashboard cost data after database reopen', () async {
      final project = await createProject();
      final withItem = await dashboard.addWorkItem(
        name: 'Pondasi',
        volume: 10,
        unit: 'm3',
        unitPrice: 100000,
        weightPercent: 100,
      );
      final itemId = withItem.workItems.single.id;
      await dashboard.updateProgressAndRealization(
        id: itemId,
        progressPercent: 50,
        realizationAmount: 0,
      );
      await dashboard.addCostTransaction(
        workItemId: itemId,
        amount: 300000,
        transactionDate: DateTime(2026, 12, 10),
        description: 'Persist',
      );

      final dbPath = await databaseService.databasePath;
      await databaseService.close();
      databaseService = LocalDatabaseService(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      await databaseService.init();
      projectRepository = LocalProjectRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => currentUserId,
      );
      workItemRepository = LocalWorkItemRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => currentUserId,
      );
      progressRepository = LocalProgressRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => currentUserId,
      );
      costRepository = LocalCostRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => currentUserId,
      );
      dashboard = LocalProjectDashboardRepository(
        projectRepository: projectRepository,
        workItemRepository: workItemRepository,
        progressRepository: progressRepository,
        costRepository: costRepository,
      );

      final reloaded = await dashboard.loadDashboard(activeProjectId: project.id);
      expect(reloaded.totalRealization, 300000);
      expect(reloaded.costTransactions.single.description, 'Persist');
      expect(reloaded.workItems.single.realizationAmount, 300000);
    });
  });
}

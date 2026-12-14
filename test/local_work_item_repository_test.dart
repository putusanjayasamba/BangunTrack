import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_dashboard_repository.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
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

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'banguntrack_work_items_',
    );
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'work_items_test.db'),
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
      'password_hash': 'hash-tidak-dipakai-pada-tes-rab',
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

  group('LocalWorkItemRepository CRUD', () {
    test(
      'creates, lists, updates, and deletes a work item in SQLite',
      () async {
        await seedUser('user-a', 'a@banguntrack.id');
        currentUserId = 'user-a';
        final project = await createProject();

        expect(await workItemRepository.loadWorkItems(project.id), isEmpty);

        final created = await workItemRepository.createWorkItem(
          projectId: project.id,
          name: '  Pondasi Batu Kali  ',
          volume: 10,
          unit: ' m³ ',
          unitPrice: 100000,
        );

        expect(created.id, startsWith('wi_'));
        expect(created.projectId, project.id);
        expect(created.name, 'Pondasi Batu Kali');
        expect(created.volume, 10);
        expect(created.unit, 'm³');
        expect(created.unitPrice, 100000);
        expect(created.progressPercent, 0);
        expect(created.realizationAmount, 0);
        expect(created.rabValue, 1000000);

        final listed = await workItemRepository.loadWorkItems(project.id);
        expect(listed, hasLength(1));
        expect(listed.single.id, created.id);

        final updated = await workItemRepository.updateWorkItem(
          id: created.id,
          name: 'Pondasi Beton',
          volume: 12.5,
          unit: 'm³',
          unitPrice: 120000,
        );

        expect(updated.name, 'Pondasi Beton');
        expect(updated.volume, 12.5);
        expect(updated.unitPrice, 120000);
        expect(updated.rabValue, 1500000);

        final reloaded = await workItemRepository.findWorkItem(created.id);
        expect(reloaded, isNotNull);
        expect(reloaded!.name, 'Pondasi Beton');
        expect(reloaded.rabValue, 1500000);

        await workItemRepository.deleteWorkItem(created.id);
        expect(await workItemRepository.loadWorkItems(project.id), isEmpty);
        expect(await workItemRepository.findWorkItem(created.id), isNull);
      },
    );

    test('persists RAB columns in the SQLite work_items table', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();

      final created = await workItemRepository.createWorkItem(
        projectId: project.id,
        name: 'Dinding',
        volume: 200,
        unit: 'm²',
        unitPrice: 150000,
      );

      final database = await databaseService.database;
      final rows = await database.query(
        LocalDatabaseService.tableWorkItems,
        where: 'id = ?',
        whereArgs: <Object?>[created.id],
      );

      expect(rows, hasLength(1));
      expect(rows.single['project_id'], project.id);
      expect(rows.single['name'], 'Dinding');
      expect(rows.single['volume'], 200.0);
      expect(rows.single['unit'], 'm²');
      expect(rows.single['unit_price'], 150000.0);
      expect(rows.single['progress'], 0.0);
      expect(rows.single['created_at'], isNotEmpty);
      expect(rows.single['updated_at'], isNotEmpty);
    });
  });

  group('LocalWorkItemRepository validation', () {
    late ProjectSummary project;

    setUp(() async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      project = await createProject();
    });

    test('requires a non-empty name', () async {
      await expectLater(
        workItemRepository.createWorkItem(
          projectId: project.id,
          name: '   ',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Nama pekerjaan wajib diisi'),
          ),
        ),
      );
    });

    test('requires a positive finite volume', () async {
      for (final volume in <double>[0, -1, double.nan, double.infinity]) {
        await expectLater(
          workItemRepository.createWorkItem(
            projectId: project.id,
            name: 'Pekerjaan',
            volume: volume,
            unit: 'm²',
            unitPrice: 1000,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('Volume pekerjaan'),
            ),
          ),
        );
      }
    });

    test('requires a non-empty unit', () async {
      await expectLater(
        workItemRepository.createWorkItem(
          projectId: project.id,
          name: 'Pekerjaan',
          volume: 1,
          unit: '  ',
          unitPrice: 1000,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Satuan pekerjaan wajib diisi'),
          ),
        ),
      );
    });

    test('rejects negative or non-finite unit prices', () async {
      for (final price in <double>[-1, double.infinity, double.nan]) {
        await expectLater(
          workItemRepository.createWorkItem(
            projectId: project.id,
            name: 'Pekerjaan',
            volume: 1,
            unit: 'm²',
            unitPrice: price,
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              contains('Harga satuan'),
            ),
          ),
        );
      }
    });

    test('rejects mutations without an active local session', () async {
      currentUserId = '';

      await expectLater(
        workItemRepository.createWorkItem(
          projectId: project.id,
          name: 'Pekerjaan',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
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

  group('LocalWorkItemRepository ownership', () {
    test('isolates work items through the project owner', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      await seedUser('user-b', 'b@banguntrack.id');

      currentUserId = 'user-a';
      final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');
      final itemA = await workItemRepository.createWorkItem(
        projectId: projectA.id,
        name: 'Pondasi A',
        volume: 5,
        unit: 'm³',
        unitPrice: 200000,
      );

      currentUserId = 'user-b';
      expect(await workItemRepository.loadWorkItems(projectA.id), isEmpty);
      expect(await workItemRepository.loadAllOwnedWorkItems(), isEmpty);
      expect(await workItemRepository.findWorkItem(itemA.id), isNull);

      await expectLater(
        workItemRepository.createWorkItem(
          projectId: projectA.id,
          name: 'Item Ilegal',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('tidak memiliki akses'),
          ),
        ),
      );

      await expectLater(
        workItemRepository.updateWorkItem(
          id: itemA.id,
          name: 'Item Diubah',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('tidak memiliki akses'),
          ),
        ),
      );

      await expectLater(
        workItemRepository.deleteWorkItem(itemA.id),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('tidak memiliki akses'),
          ),
        ),
      );

      currentUserId = 'user-a';
      final itemsOfA = await workItemRepository.loadWorkItems(projectA.id);
      expect(itemsOfA.single.id, itemA.id);
      expect(itemsOfA.single.name, 'Pondasi A');
    });
  });

  group('RAB value and total', () {
    test('computes item value as volume times unit price', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();

      final item = await workItemRepository.createWorkItem(
        projectId: project.id,
        name: 'Atap',
        volume: 100,
        unit: 'm²',
        unitPrice: 200000,
      );

      expect(item.rabValue, 20000000);
    });

    test('sums all item values into the total RAB budget', () async {
      await seedUser('user-a', 'a@banguntrack.id');
      currentUserId = 'user-a';
      final project = await createProject();

      await workItemRepository.createWorkItem(
        projectId: project.id,
        name: 'Pondasi',
        volume: 10,
        unit: 'm³',
        unitPrice: 100000,
      );
      await workItemRepository.createWorkItem(
        projectId: project.id,
        name: 'Dinding',
        volume: 20,
        unit: 'm²',
        unitPrice: 50000,
      );
      await workItemRepository.createWorkItem(
        projectId: project.id,
        name: 'Atap',
        volume: 5,
        unit: 'm²',
        unitPrice: 200000,
      );

      final items = withComputedWeights(
        await workItemRepository.loadWorkItems(project.id),
      );
      final snapshot = DashboardSnapshot(
        projects: <ProjectSummary>[project],
        activeProject: project,
        workItems: items,
        progressHistory: const <ProgressHistoryEntry>[],
      );

      expect(snapshot.totalRabBudget, 3000000);
      expect(snapshot.workItemCount, 3);
      expect(
        items.fold<double>(0, (sum, item) => sum + item.weightPercent),
        closeTo(100, 0.0001),
      );
      expect(
        items.firstWhere((item) => item.name == 'Atap').weightPercent,
        closeTo((1000000 / 3000000) * 100, 0.0001),
      );
    });
  });

  group('LocalProjectDashboardRepository RAB integration', () {
    late LocalProjectDashboardRepository dashboard;

    setUp(() async {
      await seedUser('user-a', 'a@banguntrack.id');
      await seedUser('user-b', 'b@banguntrack.id');
      currentUserId = 'user-a';
      dashboard = LocalProjectDashboardRepository(
        projectRepository: projectRepository,
        workItemRepository: workItemRepository,
      );
    });

    test('uses SQLite work items for dashboard totals and mutations', () async {
      final project = await createProject();
      final initial = await dashboard.loadDashboard();
      expect(initial.isSampleData, isFalse);
      expect(initial.workItems, isEmpty);

      final afterAdd = await dashboard.addWorkItem(
        name: 'Pengecatan',
        volume: 100,
        unit: 'm²',
        unitPrice: 50000,
        weightPercent: 99,
      );

      expect(afterAdd.workItems, hasLength(1));
      expect(afterAdd.workItems.single.name, 'Pengecatan');
      expect(afterAdd.workItems.single.rabValue, 5000000);
      expect(afterAdd.totalRabBudget, 5000000);
      expect(afterAdd.workItems.single.weightPercent, closeTo(100, 0.0001));
      expect(afterAdd.metricsForProject(project.id).itemCount, 1);

      final itemId = afterAdd.workItems.single.id;
      final afterSecond = await dashboard.addWorkItem(
        name: 'Plafon',
        volume: 50,
        unit: 'm²',
        unitPrice: 100000,
        weightPercent: 0,
      );
      expect(afterSecond.totalRabBudget, 10000000);
      expect(
        afterSecond.workItems
            .firstWhere((item) => item.name == 'Pengecatan')
            .weightPercent,
        closeTo(50, 0.0001),
      );

      final afterUpdate = await dashboard.updateWorkItem(
        id: itemId,
        name: 'Pengecatan Dinding',
        volume: 200,
        unit: 'm²',
        unitPrice: 50000,
        weightPercent: 0,
      );
      expect(afterUpdate.totalRabBudget, 15000000);
      expect(
        afterUpdate.workItems.firstWhere((item) => item.id == itemId).name,
        'Pengecatan Dinding',
      );

      final afterDelete = await dashboard.deleteWorkItem(itemId);
      expect(afterDelete.workItems, hasLength(1));
      expect(afterDelete.totalRabBudget, 5000000);

      final persisted = await workItemRepository.loadWorkItems(project.id);
      expect(persisted, hasLength(1));
      expect(persisted.single.name, 'Plafon');
    });

    test(
      'does not expose another user RAB items through the dashboard',
      () async {
        final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');
        await dashboard.addWorkItem(
          name: 'Item A',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
          weightPercent: 100,
        );

        currentUserId = 'user-b';
        final snapshotB = await dashboard.loadDashboard();
        expect(snapshotB.isSampleData, isFalse);
        expect(snapshotB.hasProjects, isFalse);
        expect(snapshotB.projects, isEmpty);
        expect(
          snapshotB.workItems.map((item) => item.name),
          isNot(contains('Item A')),
        );
        expect(
          snapshotB.projects.map((project) => project.id),
          isNot(contains(projectA.id)),
        );

        currentUserId = 'user-a';
        final snapshotA = await dashboard.loadDashboard();
        expect(snapshotA.isSampleData, isFalse);
        expect(snapshotA.workItems.single.name, 'Item A');
        expect(snapshotA.totalRabBudget, 1000);
      },
    );

    test('rejects work item mutation when user has no project yet', () async {
      final snapshot = await dashboard.loadDashboard();
      expect(snapshot.isSampleData, isFalse);
      expect(snapshot.hasProjects, isFalse);

      await expectLater(
        dashboard.addWorkItem(
          name: 'Item',
          volume: 1,
          unit: 'm²',
          unitPrice: 1000,
          weightPercent: 100,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('Belum ada proyek'),
          ),
        ),
      );
    });
  });
}

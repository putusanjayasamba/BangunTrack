import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_dashboard_repository.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDirectory;
  late LocalDatabaseService databaseService;
  late String currentUserId;
  late LocalProjectRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'banguntrack_projects_',
    );
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'projects_test.db'),
    );
    await databaseService.init();

    currentUserId = '';
    repository = LocalProjectRepository(
      databaseService: databaseService,
      currentUserIdProvider: () => currentUserId,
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
      'password_hash': 'hash-tidak-dipakai-pada-tes-proyek',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<ProjectSummary> createProject({
    String name = 'Pembangunan Rumah',
    String code = 'PRJ-001',
    String location = 'Denpasar, Bali',
  }) {
    return repository.createProject(
      name: name,
      code: code,
      location: location,
      startDate: DateTime(2026, 12, 13),
      description: 'Pekerjaan struktur dan finishing.',
    );
  }

  test('creates a project owned by the active local user', () async {
    await seedUser('user-a', 'a@banguntrack.id');
    currentUserId = 'user-a';

    expect(await repository.loadProjects(), isEmpty);

    final created = await createProject();

    expect(created.id, startsWith('prj_'));
    expect(created.name, 'Pembangunan Rumah');
    expect(created.code, 'PRJ-001');
    expect(created.location, 'Denpasar, Bali');
    expect(created.status, ProjectStatus.ongoing);
    expect(created.ownerId, 'user-a');
    expect(created.description, 'Pekerjaan struktur dan finishing.');
    expect(created.startDate, DateTime(2026, 12, 13));

    final loaded = await repository.loadProjects();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, created.id);
    expect(loaded.single.ownerId, 'user-a');
  });

  test('updates and deletes a project through SQLite', () async {
    await seedUser('user-a', 'a@banguntrack.id');
    currentUserId = 'user-a';
    final created = await createProject();

    final updated = await repository.updateProject(
      id: created.id,
      name: 'Renovasi Rumah',
      code: 'PRJ-002',
      location: 'Badung, Bali',
      startDate: DateTime(2027, 1, 5),
      description: 'Renovasi total lantai dua.',
    );

    expect(updated.name, 'Renovasi Rumah');
    expect(updated.code, 'PRJ-002');
    expect(updated.location, 'Badung, Bali');
    expect(updated.startDate, DateTime(2027, 1, 5));
    expect(updated.ownerId, 'user-a');

    final reloaded = await repository.loadProjects();
    expect(reloaded.single.name, 'Renovasi Rumah');

    await repository.deleteProject(created.id);
    expect(await repository.loadProjects(), isEmpty);
    expect(await repository.findProject(created.id), isNull);
  });

  test('isolates projects between local users', () async {
    await seedUser('user-a', 'a@banguntrack.id');
    await seedUser('user-b', 'b@banguntrack.id');

    currentUserId = 'user-a';
    final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');

    currentUserId = 'user-b';
    final projectB = await createProject(name: 'Proyek B', code: 'PRJ-B');

    final projectsOfB = await repository.loadProjects();
    expect(projectsOfB.map((project) => project.id), <String>[projectB.id]);
    expect(
      projectsOfB.map((project) => project.name),
      isNot(contains(projectA.name)),
    );
    expect(await repository.findProject(projectA.id), isNull);

    await expectLater(
      repository.updateProject(
        id: projectA.id,
        name: 'Proyek Diretas',
        code: 'PRJ-X',
        location: 'Tidak diketahui',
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
      repository.deleteProject(projectA.id),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('tidak memiliki akses'),
        ),
      ),
    );

    currentUserId = 'user-a';
    final projectsOfA = await repository.loadProjects();
    expect(projectsOfA.map((project) => project.id), <String>[projectA.id]);
    expect(projectsOfA.single.name, 'Proyek A');
  });

  test('requires an active local user for project mutations', () async {
    await seedUser('user-a', 'a@banguntrack.id');

    expect(await repository.loadProjects(), isEmpty);
    await expectLater(
      createProject(),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('Sesi login tidak ditemukan'),
        ),
      ),
    );
  });

  test(
    'dashboard reads projects from SQLite and applies owner isolation',
    () async {
      await seedUser('user-a', 'a@banguntrack.id');
      await seedUser('user-b', 'b@banguntrack.id');

      currentUserId = 'user-a';
      final projectA = await createProject(name: 'Proyek A', code: 'PRJ-A');

      final dashboard = LocalProjectDashboardRepository(
        projectRepository: repository,
      );

      final snapshotA = await dashboard.loadDashboard();
      expect(snapshotA.isSampleData, isFalse);
      expect(snapshotA.projects.map((project) => project.id), <String>[
        projectA.id,
      ]);
      expect(snapshotA.activeProject.id, projectA.id);

      currentUserId = 'user-b';
      final snapshotB = await dashboard.loadDashboard();
      expect(snapshotB.isSampleData, isFalse);
      expect(snapshotB.hasProjects, isFalse);
      expect(snapshotB.projects, isEmpty);
      expect(snapshotB.totalRabBudget, 0);
      expect(snapshotB.overallProgressPercent, 0);
      expect(snapshotB.totalRealization, 0);
      expect(
        snapshotB.projects.map((project) => project.id),
        isNot(contains(projectA.id)),
      );

      currentUserId = 'user-a';
      final reloadedSnapshot = await dashboard.loadDashboard();
      expect(reloadedSnapshot.isSampleData, isFalse);
      expect(reloadedSnapshot.projects.single.id, projectA.id);
    },
  );

  test('new user sees empty dashboard without sample data and can create first project', () async {
    await seedUser('user-a', 'a@banguntrack.id');
    currentUserId = 'user-a';

    final dashboard = LocalProjectDashboardRepository(
      projectRepository: repository,
    );

    final initial = await dashboard.loadDashboard();
    expect(initial.isSampleData, isFalse);
    expect(initial.hasProjects, isFalse);
    expect(initial.projects, isEmpty);
    expect(initial.totalRabBudget, 0);
    expect(initial.overallProgressPercent, 0);
    expect(initial.totalRealization, 0);

    final afterCreate = await dashboard.createProject(
      name: 'Proyek Baru',
      code: 'PRJ-NEW',
      location: 'Denpasar',
      startDate: DateTime(2026, 1, 1),
    );
    expect(afterCreate.isSampleData, isFalse);
    expect(afterCreate.hasProjects, isTrue);
    expect(afterCreate.projects, hasLength(1));

    final afterAdd = await dashboard.addWorkItem(
      name: 'Pondasi',
      volume: 10,
      unit: 'm3',
      unitPrice: 100000,
      weightPercent: 100,
    );
    expect(afterAdd.isSampleData, isFalse);
    expect(afterAdd.workItems, hasLength(1));
    expect(afterAdd.workItems.single.name, 'Pondasi');
    expect(afterAdd.totalRabBudget, 1000000);
  });
}


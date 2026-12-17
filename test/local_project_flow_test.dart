import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/app/app.dart';
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/local_auth_repository.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/pages/login_page.dart';
import 'package:progres_proyek_rab/features/cost_realization/presentation/pages/cost_realization_page.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:progres_proyek_rab/features/projects/presentation/pages/projects_page.dart';
import 'package:progres_proyek_rab/features/work_items/presentation/pages/work_items_page.dart';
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
  late LocalAuthRepository authRepository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'banguntrack_project_flow_',
    );
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'project_flow.db'),
    );
    await databaseService.init();
    authRepository = LocalAuthRepository(databaseService: databaseService);
  });

  tearDown(() async {
    authRepository.dispose();
    await databaseService.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  testWidgets(
    'app root stores a new project in SQLite locally',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => authRepository.signUpWithEmailAndPassword(
          fullName: 'Putu Sanjaya Samba',
          email: 'putu@banguntrack.id',
          password: 'rahasia123',
        ),
      );

      await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
      await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));

      await tester.tap(find.text('Data Proyek'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Proyek'), findsOneWidget);

      await tester.tap(find.text('Tambah Proyek'));
      await tester.pumpAndSettle();

      final dialogFinder = find.byType(AlertDialog);
      final dialogFields = find.descendant(
        of: dialogFinder,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(dialogFields.at(0), 'Renovasi Kantor Denpasar');
      await tester.enterText(dialogFields.at(1), 'PRJ-002');
      await tester.enterText(dialogFields.at(2), 'Denpasar, Bali');
      await tester.tap(
        find.descendant(of: dialogFinder, matching: find.text('Tambah Proyek')),
      );
      await _pumpUntilGone(tester, find.byType(AlertDialog));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Renovasi Kantor Denpasar'), findsWidgets);

      final user = authRepository.currentUser;
      expect(user, isNotNull);
      final userId = user!.id;

      final rows = await tester.runAsync(() async {
        final database = await databaseService.database;
        return database.query(
          LocalDatabaseService.tableProjects,
          where: 'owner_id = ?',
          whereArgs: <Object?>[userId],
        );
      });
      expect(rows, hasLength(1));
      expect(rows!.single['name'], 'Renovasi Kantor Denpasar');
      expect(rows.single['owner_id'], userId);
    },
  );

  testWidgets(
    'add work item form stores RAB data in SQLite and shows it in the UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => authRepository.signUpWithEmailAndPassword(
          fullName: 'Putu Sanjaya Samba',
          email: 'rab@banguntrack.id',
          password: 'rahasia123',
        ),
      );

      final user = authRepository.currentUser!;
      final createdProject = await tester.runAsync(() async {
        final projectRepository = LocalProjectRepository(
          databaseService: databaseService,
          currentUserIdProvider: () => user.id,
        );
        return projectRepository.createProject(
          name: 'Renovasi Rumah RAB',
          code: 'PRJ-RAB',
          location: 'Denpasar, Bali',
          startDate: DateTime(2026, 12, 13),
        );
      });
      final project = createdProject!;

      await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
      await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));
      expect(find.text('Renovasi Rumah RAB'), findsWidgets);

      await tester.tap(
        find.descendant(
          of: find.byType(DashboardSidebar),
          matching: find.text('Item Pekerjaan'),
        ),
      );
      await _pumpUntilFound(tester, find.text('Daftar Pekerjaan RAB'));

      await tester.tap(
        find.descendant(
          of: find.byType(WorkItemsPage),
          matching: find.text('Tambah Item'),
        ),
      );
      await tester.pumpAndSettle();

      final dialogFinder = find.byType(AlertDialog);
      final dialogFields = find.descendant(
        of: dialogFinder,
        matching: find.byType(TextFormField),
      );
      expect(dialogFields, findsNWidgets(4));
      expect(
        find.textContaining('Bobot pekerjaan dihitung otomatis'),
        findsOneWidget,
      );
      await tester.enterText(dialogFields.at(0), 'Pengecatan Dinding');
      await tester.enterText(dialogFields.at(1), '120');
      await tester.enterText(dialogFields.at(2), 'm²');
      await tester.enterText(dialogFields.at(3), '50000');
      await tester.tap(
        find.descendant(of: dialogFinder, matching: find.text('Tambah')),
      );
      await _pumpUntilGone(tester, find.byType(AlertDialog));
      await _pumpUntilFound(tester, find.text('Pengecatan Dinding'));

      final rows = await tester.runAsync(() async {
        final database = await databaseService.database;
        return database.query(
          LocalDatabaseService.tableWorkItems,
          where: 'project_id = ?',
          whereArgs: <Object?>[project.id],
        );
      });

      expect(rows, hasLength(1));
      expect(rows!.single['name'], 'Pengecatan Dinding');
      expect(rows.single['volume'], 120.0);
      expect(rows.single['unit'], 'm²');
      expect(rows.single['unit_price'], 50000.0);
      expect(rows.single['project_id'], project.id);
    },
  );

  testWidgets('progress form saves work item progress and history in SQLite', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(
      () => authRepository.signUpWithEmailAndPassword(
        fullName: 'Putu Sanjaya Samba',
        email: 'progress@banguntrack.id',
        password: 'rahasia123',
      ),
    );

    final user = authRepository.currentUser!;
    final project = await tester.runAsync(() async {
      final projectRepository = LocalProjectRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => user.id,
      );
      final created = await projectRepository.createProject(
        name: 'Renovasi Rumah Progres',
        code: 'PRJ-PROG',
        location: 'Denpasar, Bali',
        startDate: DateTime(2026, 12, 13),
      );
      final workItemRepository = LocalWorkItemRepository(
        databaseService: databaseService,
        currentUserIdProvider: () => user.id,
      );
      await workItemRepository.createWorkItem(
        projectId: created.id,
        name: 'Pengecoran Pondasi',
        volume: 20,
        unit: 'mÂ³',
        unitPrice: 150000,
      );
      return created;
    });

    await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
    await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));
    expect(find.text('Renovasi Rumah Progres'), findsWidgets);

    await tester.tap(
      find.descendant(
        of: find.byType(DashboardSidebar),
        matching: find.text('Item Pekerjaan'),
      ),
    );
    await _pumpUntilFound(tester, find.text('Daftar Pekerjaan RAB'));
    await _pumpUntilFound(tester, find.text('Update Progres'));

    await tester.tap(find.text('Update Progres'));
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    final dialogFields = find.descendant(
      of: dialogFinder,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), '65');
    await tester.enterText(dialogFields.at(2), 'Pengecoran selesai');
    await tester.tap(
      find.descendant(of: dialogFinder, matching: find.text('Simpan Progres')),
    );
    await _pumpUntilGone(tester, find.byType(AlertDialog));
    await _pumpUntilFound(
      tester,
      find.textContaining('Pengecoran Pondasi'),
    );

    final snapshot = await tester.runAsync(() async {
      final database = await databaseService.database;
      final workItemRows = await database.query(
        LocalDatabaseService.tableWorkItems,
        where: 'project_id = ?',
        whereArgs: <Object?>[project!.id],
      );
      final historyRows = await database.query(
        LocalDatabaseService.tableProgressHistory,
        where: 'work_item_id = ?',
        whereArgs: <Object?>[workItemRows.single['id']],
      );
      return (workItemRows: workItemRows, historyRows: historyRows);
    });

    expect(snapshot, isNotNull);
    expect(snapshot!.workItemRows, hasLength(1));
    expect(snapshot.workItemRows.single['progress'], 65.0);
    expect(snapshot.historyRows, hasLength(1));
    expect(snapshot.historyRows.single['old_progress'], 0.0);
    expect(snapshot.historyRows.single['new_progress'], 65.0);

    expect(find.text('65%'), findsWidgets);
  });

  testWidgets(
    'cost transaction form saves realization to SQLite and updates UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => authRepository.signUpWithEmailAndPassword(
          fullName: 'Putu Sanjaya Samba',
          email: 'cost@banguntrack.id',
          password: 'rahasia123',
        ),
      );

      final user = authRepository.currentUser!;
      final project = await tester.runAsync(() async {
        final projectRepository = LocalProjectRepository(
          databaseService: databaseService,
          currentUserIdProvider: () => user.id,
        );
        final created = await projectRepository.createProject(
          name: 'Renovasi Rumah Biaya',
          code: 'PRJ-COST',
          location: 'Denpasar, Bali',
          startDate: DateTime(2026, 12, 13),
        );
        final workItemRepository = LocalWorkItemRepository(
          databaseService: databaseService,
          currentUserIdProvider: () => user.id,
        );
        final item = await workItemRepository.createWorkItem(
          projectId: created.id,
          name: 'Pondasi',
          volume: 10,
          unit: 'mÂ³',
          unitPrice: 100000,
        );
        final progressRepository = LocalProgressRepository(
          databaseService: databaseService,
          currentUserIdProvider: () => user.id,
        );
        await progressRepository.updateProgress(
          workItemId: item.id,
          progressPercent: 40,
        );
        return created;
      });

      await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
      await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));

      await tester.tap(
        find.descendant(
          of: find.byType(DashboardSidebar),
          matching: find.text('Realisasi Biaya'),
        ),
      );
      await _pumpUntilFound(tester, find.text('Catat Transaksi'));

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pondasi').last);
      await tester.pumpAndSettle();

      final formFields = find.byType(TextFormField);
      await tester.enterText(formFields.at(0), '450000');
      await tester.enterText(formFields.at(2), 'Belanja material');

      await tester.tap(find.text('Simpan Transaksi'));
      await _pumpUntilFound(tester, find.text('Belanja material'));

      // Nominal ditampilkan di UI; verifikasi kuat dilakukan lewat DB di bawah.

      final rows = await tester.runAsync(() async {
        final database = await databaseService.database;
        return database.rawQuery(
          '''
        SELECT ct.amount, ct.description, wi.name AS work_item_name
        FROM ${LocalDatabaseService.tableCostTransactions} ct
        INNER JOIN ${LocalDatabaseService.tableWorkItems} wi
          ON wi.id = ct.work_item_id
        WHERE wi.project_id = ?
        ''',
          <Object?>[project!.id],
        );
      });

      expect(rows, hasLength(1));
      expect(rows!.single['amount'], 450000.0);
      expect(rows.single['description'], 'Belanja material');
      expect(rows.single['work_item_name'], 'Pondasi');
    },
  );

  testWidgets(
    'new user sees empty dashboard with Tambah Proyek and zero KPIs without sample data',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => authRepository.signUpWithEmailAndPassword(
          fullName: 'Pengguna Baru',
          email: 'newuser@banguntrack.id',
          password: 'password123',
        ),
      );

      await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
      await _pumpUntilFound(tester, find.text('Belum ada proyek tersimpan'));

      expect(find.text('Tambah Proyek'), findsWidgets);
      expect(find.text('Pembangunan Rumah Tinggal'), findsNothing);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('Rp0'), findsWidgets);
    },
  );

  testWidgets(
    'navigates between full pages via Navigator, supports back navigation, and logs out cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => authRepository.signUpWithEmailAndPassword(
          fullName: 'Navigator Tester',
          email: 'nav@banguntrack.id',
          password: 'password123',
        ),
      );

      await tester.pumpWidget(BangunTrackApp(authRepository: authRepository));
      await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));

      // 1. Navigasi ke halaman penuh Data Proyek
      await tester.tap(
        find.descendant(
          of: find.byType(DashboardSidebar),
          matching: find.text('Data Proyek'),
        ),
      );
      await _pumpUntilFound(tester, find.byType(ProjectsPage));
      expect(find.byTooltip('Kembali'), findsOneWidget);

      // Kembali ke Ringkasan (DashboardPage) via tombol Kembali
      await tester.tap(find.byTooltip('Kembali'));
      await _pumpUntilGone(tester, find.byType(ProjectsPage));
      expect(find.text('Ringkasan Proyek'), findsOneWidget);

      // 2. Navigasi ke halaman penuh Item Pekerjaan lalu pindah ke Realisasi Biaya
      await tester.tap(
        find.descendant(
          of: find.byType(DashboardSidebar),
          matching: find.text('Item Pekerjaan'),
        ),
      );
      await _pumpUntilFound(tester, find.byType(WorkItemsPage));

      await tester.tap(
        find.descendant(
          of: find.byType(WorkItemsPage),
          matching: find.text('Realisasi Biaya'),
        ),
      );
      await _pumpUntilFound(tester, find.byType(CostRealizationPage));

      // 3. Logout dari halaman terdalam harus kembali bersih ke LoginPage
      await tester.tap(
        find.descendant(
          of: find.byType(CostRealizationPage),
          matching: find.byTooltip('Keluar'),
        ),
      );
      await _pumpUntilGone(tester, find.byType(CostRealizationPage));
      expect(find.byType(LoginPage), findsOneWidget);
    },
  );
}
Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 600; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 5));
    if (finder.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  fail('Widget tidak muncul: ');
}

Future<void> _pumpUntilGone(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 600; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 5));
    if (finder.evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  fail('Widget tidak hilang: ');
}

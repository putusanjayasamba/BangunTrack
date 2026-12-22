import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/app/app.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/models/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';
import 'package:progres_proyek_rab/features/dashboard/data/rab_calculations.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/dashboard_sidebar.dart';
import 'package:progres_proyek_rab/features/dashboard/presentation/widgets/rab_work_items_section.dart';
import 'package:progres_proyek_rab/features/work_items/data/photo_picker_service.dart';

final Uint8List _testPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class FakePhotoPickerService implements PhotoPickerService {
  FakePhotoPickerService({this.galleryPhoto, this.cameraPhoto});

  PickedPhotoData? galleryPhoto;
  PickedPhotoData? cameraPhoto;

  @override
  Future<PickedPhotoData?> pickFromGallery() async => galleryPhoto;

  @override
  Future<PickedPhotoData?> pickFromCamera() async => cameraPhoto;
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.requireEmailConfirmation = true,
    this.emitInitialState = true,
    AuthUserInfo? initialUser,
  }) : _currentUser = initialUser;

  final bool requireEmailConfirmation;
  final bool emitInitialState;
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _currentUser;

  String? forcedError;
  Duration artificialDelay = Duration.zero;

  @override
  AuthUserInfo? get currentUser => _currentUser;

  @override
  Stream<AuthUserInfo?> get authStateChanges async* {
    if (emitInitialState) {
      yield _currentUser;
    }
    yield* _controller.stream;
  }

  void emitUser(AuthUserInfo? user) {
    _currentUser = user;
    if (!_controller.isClosed) {
      _controller.add(user);
    }
  }

  @override
  Future<AuthActionResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (artificialDelay > Duration.zero) {
      await Future<void>.delayed(artificialDelay);
    }
    if (forcedError != null) {
      throw AuthFailure(forcedError!);
    }

    final user = AuthUserInfo(
      id: 'fake-user-1',
      email: email.trim(),
      fullName: 'Putu Sanjaya Samba',
    );
    emitUser(user);
    return AuthActionResult(
      requiresEmailConfirmation: false,
      message: 'Berhasil masuk ke BangunTrack.',
      user: user,
    );
  }

  @override
  Future<AuthActionResult> signUpWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (artificialDelay > Duration.zero) {
      await Future<void>.delayed(artificialDelay);
    }
    if (forcedError != null) {
      throw AuthFailure(forcedError!);
    }

    final user = AuthUserInfo(
      id: 'fake-user-2',
      email: email.trim(),
      fullName: fullName.trim(),
    );

    if (requireEmailConfirmation) {
      return AuthActionResult(
        requiresEmailConfirmation: true,
        message:
            'Pendaftaran berhasil. Silakan cek kotak masuk email Anda untuk verifikasi sebelum masuk.',
        user: user,
      );
    }

    emitUser(user);
    return AuthActionResult(
      requiresEmailConfirmation: false,
      message: 'Akun berhasil dibuat.',
      user: user,
    );
  }

  @override
  Future<void> signOut() async {
    if (artificialDelay > Duration.zero) {
      await Future<void>.delayed(artificialDelay);
    }
    emitUser(null);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({DashboardSnapshot? initialSnapshot})
      : _snapshot = initialSnapshot ?? DashboardSampleData.createDefaultSampleSnapshot();

  DashboardSnapshot _snapshot;
  final Map<String, List<RabWorkItem>> _itemsByProject = {};
  final Map<String, List<WorkItemPhotoEntry>> _photosByItem = {};
  Object? forcedUpdateError;

  @override
  Future<DashboardSnapshot> loadDashboard({String? activeProjectId}) async {
    _itemsByProject.putIfAbsent(
      _snapshot.activeProject.id,
      () => _snapshot.workItems,
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> selectActiveProject(String projectId) async {
    final target = _snapshot.projects.firstWhere((p) => p.id == projectId);
    _itemsByProject[_snapshot.activeProject.id] = _snapshot.workItems;
    _snapshot = _snapshot.copyWith(
      activeProject: target,
      workItems: _itemsByProject[projectId] ?? const [],
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> createProject({
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async {
    _itemsByProject[_snapshot.activeProject.id] = _snapshot.workItems;
    final created = ProjectSummary(
      id: 'fake-prj-${_snapshot.projects.length + 1}',
      code: code,
      name: name,
      location: location,
      status: ProjectStatus.ongoing,
      startDate: startDate,
      description: description,
    );
    _itemsByProject[created.id] = const [];
    _snapshot = _snapshot.copyWith(
      projects: [..._snapshot.projects, created],
      activeProject: created,
      workItems: const [],
    );
    return _snapshot;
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
    final updatedProjects = _snapshot.projects
        .map(
          (p) => p.id == id
              ? p.copyWith(
                  name: name,
                  code: code,
                  location: location,
                  startDate: startDate,
                  description: description,
                )
              : p,
        )
        .toList();
    final updatedActive = _snapshot.activeProject.id == id
        ? updatedProjects.firstWhere((p) => p.id == id)
        : _snapshot.activeProject;
    _snapshot = _snapshot.copyWith(
      projects: updatedProjects,
      activeProject: updatedActive,
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> deleteProject(String id) async {
    final remaining = _snapshot.projects.where((p) => p.id != id).toList();
    if (remaining.isEmpty) {
      _snapshot = DashboardSampleData.createDefaultSampleSnapshot();
      return _snapshot;
    }
    final nextActive = _snapshot.activeProject.id == id
        ? remaining.first
        : _snapshot.activeProject;
    _snapshot = _snapshot.copyWith(
      projects: remaining,
      activeProject: nextActive,
      workItems: _itemsByProject[nextActive.id] ?? const [],
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> addWorkItem({
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  }) async {
    final item = RabWorkItem(
      id: 'fake-item-${_snapshot.workItems.length + 1}',
      projectId: _snapshot.activeProject.id,
      name: name,
      volume: volume,
      unit: unit,
      unitPrice: unitPrice,
      weightPercent: weightPercent,
      progressPercent: 0,
      realizationAmount: 0,
    );
    _snapshot = _snapshot.copyWith(
      workItems: [..._snapshot.workItems, item],
    );
    return _snapshot;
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
    _snapshot = _snapshot.copyWith(
      workItems: _snapshot.workItems
          .map(
            (item) => item.id == id
                ? item.copyWith(
                    name: name,
                    volume: volume,
                    unit: unit,
                    unitPrice: unitPrice,
                    weightPercent: weightPercent,
                  )
                : item,
          )
          .toList(),
    );
    return _snapshot;
  }


  @override
  Future<DashboardSnapshot> deleteWorkItemPhoto({
    required String photoId,
    required String workItemId,
  }) async {
    final list = (_photosByItem[workItemId] ?? const <WorkItemPhotoEntry>[])
        .where((p) => p.id != photoId)
        .toList(growable: false);
    _photosByItem[workItemId] = list;
    final updatedItems = _snapshot.workItems
        .map((item) => item.id == workItemId
            ? item.copyWith(photoCount: list.length)
            : item)
        .toList(growable: false);
    _snapshot = _snapshot.copyWith(workItems: updatedItems);
    return _snapshot;
  }
  @override
  Future<DashboardSnapshot> updateProgressAndRealization({
    required String id,
    required double progressPercent,
    required double realizationAmount,
    String? note,
  }) async {
    if (forcedUpdateError != null) {
      throw forcedUpdateError!;
    }
    final target = _snapshot.workItems.firstWhere((item) => item.id == id);
    final log = ProgressHistoryEntry(
      id: 'log-${_snapshot.progressHistory.length + 1}',
      workItemId: id,
      workItemName: target.name,
      previousProgress: target.progressPercent,
      newProgress: progressPercent,
      previousRealization: target.realizationAmount,
      newRealization: realizationAmount,
      updatedAt: DateTime(2026, 12, 10),
      note: note,
    );
    _snapshot = _snapshot.copyWith(
      workItems: _snapshot.workItems
          .map(
            (item) => item.id == id
                ? item.copyWith(
                    progressPercent: progressPercent,
                    realizationAmount: realizationAmount,
                  )
                : item,
          )
          .toList(),
      progressHistory: [log, ..._snapshot.progressHistory],
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> deleteWorkItem(String id) async {
    _snapshot = _snapshot.copyWith(
      workItems: _snapshot.workItems.where((item) => item.id != id).toList(),
      costTransactions:
          _snapshot.costTransactions.where((tx) => tx.workItemId != id).toList(),
    );
    return _snapshot;
  }

  @override
  Future<DashboardSnapshot> addCostTransaction({
    required String workItemId,
    required double amount,
    required DateTime transactionDate,
    String? description,
  }) async {
    final target =
        _snapshot.workItems.firstWhere((item) => item.id == workItemId);
    final tx = CostTransactionEntry(
      id: 'fake-tx-${_snapshot.costTransactions.length + 1}',
      workItemId: target.id,
      workItemName: target.name,
      amount: amount,
      transactionDate: transactionDate,
      description: (description == null || description.trim().isEmpty)
          ? 'Transaksi ${target.name}'
          : description.trim(),
    );

    _snapshot = _snapshot.copyWith(
      workItems: _snapshot.workItems
          .map(
            (item) => item.id == target.id
                ? item.copyWith(realizationAmount: item.realizationAmount + amount)
                : item,
          )
          .toList(),
      costTransactions: [tx, ..._snapshot.costTransactions],
    );
    return _snapshot;
  }

  @override
  Future<List<WorkItemPhotoEntry>> loadWorkItemPhotos(String workItemId) async {
    return _photosByItem[workItemId] ?? const [];
  }

  @override
  Future<DashboardSnapshot> uploadWorkItemPhoto({
    required String workItemId,
    required Uint8List bytes,
    required String fileName,
    String? description,
  }) async {
    final cleaned = description?.trim();
    final entry = WorkItemPhotoEntry(
      id: 'fake-photo-${(_photosByItem[workItemId]?.length ?? 0) + 1}',
      workItemId: workItemId,
      storagePath: 'user-1/prj-1/$workItemId/$fileName',
      createdAt: DateTime(2026, 12, 11, 14, 20),
      description: (cleaned == null || cleaned.isEmpty) ? null : cleaned,
    );

    _photosByItem[workItemId] = [entry, ...?_photosByItem[workItemId]];
    _snapshot = _snapshot.copyWith(
      workItems: _snapshot.workItems
          .map(
            (item) => item.id == workItemId
                ? item.copyWith(photoCount: item.photoCount + 1)
                : item,
          )
          .toList(),
    );
    return _snapshot;
  }
}

void main() {
  testWidgets('LoginPage renders cleanly on desktop web viewport without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeAuthRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: repo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kendali proyek dalam satu tempat'), findsOneWidget);
    expect(find.text('Masuk ke BangunTrack'), findsOneWidget);
    expect(find.text('Lihat'), findsOneWidget);
  });

  testWidgets('LoginPage validates empty fields and toggles password visibility',
      (WidgetTester tester) async {
    final repo = FakeAuthRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: repo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Masuk ke Dashboard'));
    await tester.tap(find.text('Masuk ke Dashboard'));
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await tester.tap(find.text('Lihat'));
    await tester.pump();
    expect(find.text('Sembunyikan'), findsOneWidget);
  });

  testWidgets('Login flow handles error, shows Dashboard, and logs out', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeAuthRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: repo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    repo.forcedError = 'Email atau kata sandi tidak sesuai.';
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@banguntrack.id',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.ensureVisible(find.text('Masuk ke Dashboard'));
    await tester.tap(find.text('Masuk ke Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau kata sandi tidak sesuai.'), findsOneWidget);

    repo.forcedError = null;
    await tester.tap(find.text('Masuk ke Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Proyek'), findsOneWidget);
    expect(find.text('Pembangunan Rumah Tinggal'), findsOneWidget);

    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke BangunTrack'), findsOneWidget);
  });

  testWidgets(
      'RegisterPage validates password confirmation and handles email verification',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeAuthRepository(requireEmailConfirmation: true);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: repo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Mulai kelola proyek'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Andi Wijaya');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'andi@banguntrack.id',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'rahasia123');
    await tester.enterText(find.byType(TextFormField).at(3), 'beda1234');

    await tester.tap(find.text('Buat Akun'));
    await tester.pump();
    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(3), 'rahasia123');
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pendaftaran berhasil. Silakan cek kotak masuk email Anda untuk verifikasi sebelum masuk.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Masuk di sini'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke BangunTrack'), findsOneWidget);
  });

  testWidgets(
      'Dashboard renders Figma sections cleanly on desktop Web viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Proyek'), findsOneWidget);
    expect(find.text('Pembangunan Rumah Tinggal'), findsOneWidget);
    expect(find.text('SEDANG BERJALAN'), findsOneWidget);
    expect(find.text('Jumlah Proyek'), findsOneWidget);
    expect(find.text('Statistik Proyek'), findsOneWidget);
    expect(find.text('Total Anggaran RAB'), findsOneWidget);
    expect(find.text('Realisasi Biaya'), findsWidgets);
    expect(find.text('Peringatan Biaya'), findsOneWidget);
    expect(find.text('Rp100.000.000'), findsWidgets);
    expect(find.text('Rp65.000.000'), findsWidgets);
    expect(
      find.text('Perhatian: Realisasi biaya melampaui progres'),
      findsOneWidget,
    );
    expect(find.text('Daftar Pekerjaan RAB'), findsOneWidget);
    expect(find.text('Pondasi'), findsOneWidget);
    expect(find.text('Dinding'), findsOneWidget);
    expect(find.text('Atap'), findsOneWidget);
    expect(find.text('Aktivitas Terbaru'), findsOneWidget);
  });

  testWidgets(
      'Dashboard renders responsively on Android mobile viewport with bottom navigation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Halo,'), findsOneWidget);
    expect(find.text('Statistik Proyek'), findsOneWidget);
    expect(find.byTooltip('Profil akun'), findsOneWidget);
    expect(find.byTooltip('Keluar'), findsNothing);
    expect(find.text('Keluar'), findsNothing);
    expect(find.byTooltip('Buka menu'), findsNothing);

    await tester.tap(find.byTooltip('Profil akun'));
    await tester.pumpAndSettle();
    expect(find.text('AKUN TERDAFTAR'), findsOneWidget);
    expect(find.text('Putu Sanjaya Samba'), findsWidgets);
    expect(find.text('putu@banguntrack.id'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Proyek').last);
    await tester.pumpAndSettle();
    expect(find.text('Daftar Proyek'), findsOneWidget);

    await tester.tap(find.text('Item Pekerjaan').last);
    await tester.pumpAndSettle();
    expect(find.text('Daftar Pekerjaan RAB'), findsOneWidget);

    await tester.tap(find.text('Realisasi Biaya').last);
    await tester.pumpAndSettle();
    expect(find.text('Catat Transaksi'), findsOneWidget);
  });

  testWidgets('Dashboard adds a new work item and updates total RAB', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Item'));
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    final dialogFields = find.descendant(
      of: dialogFinder,
      matching: find.byType(TextFormField),
    );
    expect(dialogFields, findsNWidgets(4));
    expect(find.textContaining('Bobot pekerjaan dihitung otomatis'), findsOneWidget);

    await tester.enterText(dialogFields.at(0), 'Pengecatan');
    await tester.enterText(dialogFields.at(1), '100');
    await tester.enterText(dialogFields.at(2), 'm²');
    await tester.enterText(dialogFields.at(3), '50000');

    await tester.tap(find.descendant(of: dialogFinder, matching: find.text('Tambah')));
    await tester.pumpAndSettle();

    expect(find.text('Pengecatan'), findsOneWidget);
    expect(find.text('Rp105.000.000'), findsOneWidget);
  });

  test('Dashboard models map database columns accurately', () {
    final project = ProjectSummary.fromMap({
      'id': 'p1',
      'owner_id': 'u1',
      'code': 'PRJ-001',
      'name': 'Pembangunan Rumah Tinggal',
      'location': 'Denpasar, Bali',
      'status': 'ongoing',
    });
    expect(project.ownerId, 'u1');
    expect(project.code, 'PRJ-001');
    expect(project.name, 'Pembangunan Rumah Tinggal');

    final workItem = RabWorkItem.fromMap(
      {
        'id': 'w1',
        'project_id': 'p1',
        'name': 'Dinding',
        'volume': 200,
        'unit': 'm²',
        'unit_price': 150000,
        'progress': 50,
      },
      weightPercent: 30,
      realizationAmount: 18000000,
      photoCount: 2,
    );
    expect(workItem.progressPercent, 50);
    expect(workItem.rabValue, 30000000);
    expect(workItem.isOverBudget, isTrue);
    expect(workItem.overBudgetAmount, 3000000);
    expect(workItem.photoCount, 2);

    final history = ProgressHistoryEntry.fromMap(
      {
        'id': 'h1',
        'work_item_id': 'w1',
        'old_progress': 25,
        'new_progress': 50,
        'changed_at': '2026-12-10T10:30:00Z',
      },
      workItemName: 'Dinding',
    );
    expect(history.workItemName, 'Dinding');
    expect(history.previousProgress, 25);
    expect(history.newProgress, 50);
    expect(history.previousRealization, isNull);
    expect(history.updatedAt.toUtc().year, 2026);
  });

  testWidgets(
      'Data Proyek renders Figma sections, saves project info, and adds new project',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Proyek'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Proyek'), findsOneWidget);
    expect(find.text('Aktif'), findsWidgets);
    expect(find.text('Informasi Proyek'), findsOneWidget);
    expect(find.text('Simpan Proyek'), findsOneWidget);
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
      find.descendant(
        of: dialogFinder,
        matching: find.text('Tambah Proyek'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('(2)'), findsOneWidget);
    expect(find.text('Renovasi Kantor Denpasar'), findsWidgets);

    await tester.ensureVisible(find.text('Simpan Proyek'));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Renovasi Kantor Utama',
    );
    await tester.tap(find.text('Simpan Proyek'));
    await tester.pumpAndSettle();

    expect(find.text('Renovasi Kantor Utama'), findsWidgets);
  });

  testWidgets('Data Proyek renders responsively on Android mobile viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Proyek').last);
    await tester.pumpAndSettle();

    expect(find.text('Informasi Proyek'), findsOneWidget);
    expect(find.text('Simpan Proyek'), findsOneWidget);
  });

  testWidgets(
      'Item Pekerjaan renders hero banner, RAB table, and progress history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Item Pekerjaan').first);
    await tester.pumpAndSettle();

    expect(find.text('Item Pekerjaan'), findsWidgets);
    expect(find.text('Pembangunan Rumah Tinggal'), findsOneWidget);
    expect(find.text('Daftar Pekerjaan RAB'), findsOneWidget);
    expect(find.text('Riwayat Perubahan Progres'), findsOneWidget);
    expect(find.text('Pondasi'), findsOneWidget);
  });

  testWidgets(
      'Realisasi Biaya records new transaction and updates Riwayat Transaksi', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(DashboardSidebar),
        matching: find.text('Realisasi Biaya'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catat Transaksi'), findsOneWidget);
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    expect(find.text('Total: Rp65.000.000'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atap').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '2500000');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'Pembelian genteng',
    );
    await tester.tap(find.text('Simpan Transaksi'));
    await tester.pumpAndSettle();

    expect(find.text('Total: Rp67.500.000'), findsOneWidget);
    expect(find.text('Rp2.500.000'), findsOneWidget);
  });

  testWidgets(
      'Realisasi Biaya renders responsively on Android mobile viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Realisasi Biaya').last);
    await tester.pumpAndSettle();

    expect(find.text('Catat Transaksi'), findsOneWidget);
    expect(find.text('Simpan Transaksi'), findsOneWidget);
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
  });

  test('CostTransactionEntry maps cost_transactions columns', () {
    final tx = CostTransactionEntry.fromMap(
      {
        'id': 'tx-1',
        'work_item_id': 'w-1',
        'amount': 3500000,
        'description': 'Pembelian semen',
        'transaction_date': '2026-12-11',
        'created_at': '2026-12-11T08:00:00Z',
      },
      workItemName: 'Pondasi',
    );

    expect(tx.id, 'tx-1');
    expect(tx.workItemId, 'w-1');
    expect(tx.workItemName, 'Pondasi');
    expect(tx.amount, 3500000);
    expect(tx.description, 'Pembelian semen');
    expect(tx.formattedDate, '2026-12-11');
  });

  testWidgets(
      'Update Progres accepts Atap 30% and Rp5.000.000 and records history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    final updateAtapBtn = find.text('Update Progres').at(2);
    await tester.ensureVisible(updateAtapBtn);
    await tester.tap(updateAtapBtn);
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    final dialogFields = find.descendant(
      of: dialogFinder,
      matching: find.byType(TextFormField),
    );

    await tester.enterText(dialogFields.at(0), '30');
    await tester.enterText(dialogFields.at(1), '5.000.000');
    await tester.tap(find.text('Simpan Progres'));
    await tester.pumpAndSettle();

    expect(find.text('Progres "Atap" berhasil disimpan.'), findsOneWidget);
    expect(find.text('Rp5.000.000'), findsOneWidget);
    expect(find.text('Atap'), findsWidgets);
    expect(find.textContaining('0%'), findsWidgets);
    expect(find.textContaining('30%'), findsWidgets);
  });

  testWidgets(
      'Dashboard surfaces specific repository error message instead of generic text',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    final dashboardRepo = FakeDashboardRepository()
      ..forcedUpdateError = StateError(
        'Data contoh tidak dapat diubah. Buat proyek baru untuk mulai mencatat data.',
      );

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: dashboardRepo,
      ),
    );
    await tester.pumpAndSettle();

    final updateAtapBtn = find.text('Update Progres').at(2);
    await tester.ensureVisible(updateAtapBtn);
    await tester.tap(updateAtapBtn);
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(AlertDialog);
    final dialogFields = find.descendant(
      of: dialogFinder,
      matching: find.byType(TextFormField),
    );

    await tester.enterText(dialogFields.at(0), '30');
    await tester.enterText(dialogFields.at(1), '5000000');
    await tester.tap(find.text('Simpan Progres'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Data contoh tidak dapat diubah. Buat proyek baru untuk mulai mencatat data.',
      ),
      findsOneWidget,
    );
    expect(find.text('Terjadi kesalahan saat menyimpan data.'), findsNothing);
  });

  testWidgets(
      'WorkItemPhotosDialog picks, previews, uploads photo, and updates Foto count',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = FakeAuthRepository(
      initialUser: const AuthUserInfo(
        id: 'user-1',
        email: 'putu@banguntrack.id',
        fullName: 'Putu Sanjaya Samba',
      ),
    );
    addTearDown(authRepo.dispose);

    final photoPicker = FakePhotoPickerService(
      galleryPhoto: PickedPhotoData(
        bytes: _testPngBytes,
        fileName: 'pondasi_tahap1.png',
      ),
    );

    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: authRepo,
        dashboardRepository: FakeDashboardRepository(),
        photoPickerService: photoPicker,
      ),
    );
    await tester.pumpAndSettle();

    final fotoBtn = find.text('Foto (0)').first;
    await tester.ensureVisible(fotoBtn);
    await tester.tap(fotoBtn);
    await tester.pumpAndSettle();

    expect(find.text('Dokumentasi · Pondasi'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    expect(find.text('Ambil Foto'), findsOneWidget);

    await tester.tap(find.text('Pilih dari Galeri'));
    await tester.pumpAndSettle();

    expect(find.text('pondasi_tahap1.png'), findsOneWidget);
    expect(find.text('Unggah Foto'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Pengecoran pondasi selesai',
    );
    await tester.tap(find.text('Unggah Foto'));
    await tester.pumpAndSettle();

    expect(find.text('Foto dokumentasi berhasil diunggah.'), findsOneWidget);
    expect(find.text('1 foto tersimpan'), findsOneWidget);
    expect(find.text('Pengecoran pondasi selesai'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Foto (1)'), findsOneWidget);
  });

  test('WorkItemPhotoEntry maps work_item_photos columns', () {
    final entry = WorkItemPhotoEntry.fromMap(
      {
        'id': 'photo-1',
        'work_item_id': 'w-1',
        'storage_path': 'u1/p1/w-1/foto.jpg',
        'description': 'Rangka atap',
        'created_at': '2026-12-11T07:00:00Z',
      },
      imageUrl: 'https://example.com/signed.jpg',
    );

    expect(entry.id, 'photo-1');
    expect(entry.workItemId, 'w-1');
    expect(entry.storagePath, 'u1/p1/w-1/foto.jpg');
    expect(entry.description, 'Rangka atap');
    expect(entry.imageUrl, 'https://example.com/signed.jpg');
  });

  testWidgets(
      'RabWorkItemsSection shows Bobot Pekerjaan below Nilai RAB and Realisasi on mobile cards',
      (WidgetTester tester) async {
    final items = withComputedWeights(<RabWorkItem>[
      const RabWorkItem(
        id: 'w-1',
        projectId: 'p-1',
        name: 'Pondasi',
        volume: 10,
        unit: 'm³',
        unitPrice: 125000,
        weightPercent: 0,
        progressPercent: 40,
        realizationAmount: 500000,
      ),
      const RabWorkItem(
        id: 'w-2',
        projectId: 'p-1',
        name: 'Dinding',
        volume: 10,
        unit: 'm²',
        unitPrice: 875000,
        weightPercent: 0,
        progressPercent: 80,
        realizationAmount: 7000000,
      ),
    ]);

    expect(
      items.fold<double>(0, (sum, item) => sum + item.weightPercent),
      closeTo(100, 0.0001),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 360,
                child: RabWorkItemsSection(
                  items: items,
                  onEdit: (_) {},
                  onUpdateProgress: (_) {},
                  onShowPhotos: (_) {},
                  onDelete: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Bobot Pekerjaan'), findsNWidgets(2));
    expect(find.text('12.5%'), findsOneWidget);
    expect(find.text('87.5%'), findsOneWidget);

    final firstNilaiRabTop = tester.getTopLeft(find.text('Nilai RAB').first).dy;
    final firstRealisasiTop = tester.getTopLeft(find.text('Realisasi').first).dy;
    final firstBobotTop =
        tester.getTopLeft(find.text('Bobot Pekerjaan').first).dy;
    expect(firstBobotTop, greaterThan(firstNilaiRabTop));
    expect(firstBobotTop, greaterThan(firstRealisasiTop));
  });

  testWidgets(
      'RabWorkItemsSection shows computed weight percentages cleanly on desktop table',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final items = withComputedWeights(<RabWorkItem>[
      const RabWorkItem(
        id: 'w-1',
        projectId: 'p-1',
        name: 'Pondasi',
        volume: 10,
        unit: 'm³',
        unitPrice: 125000,
        weightPercent: 0,
        progressPercent: 40,
        realizationAmount: 500000,
      ),
      const RabWorkItem(
        id: 'w-2',
        projectId: 'p-1',
        name: 'Dinding',
        volume: 10,
        unit: 'm²',
        unitPrice: 875000,
        weightPercent: 0,
        progressPercent: 80,
        realizationAmount: 7000000,
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: 1100,
              child: RabWorkItemsSection(
                items: items,
                onEdit: (_) {},
                onUpdateProgress: (_) {},
                onShowPhotos: (_) {},
                onDelete: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Bobot'), findsOneWidget);
    expect(find.text('12.5%'), findsOneWidget);
    expect(find.text('87.5%'), findsOneWidget);
  });
}

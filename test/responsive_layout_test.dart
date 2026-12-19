import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progres_proyek_rab/app/app.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/models/dashboard_models.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _currentUser;

  _FakeAuthRepository({AuthUserInfo? user}) : _currentUser = user;

  @override
  AuthUserInfo? get currentUser => _currentUser;

  @override
  Stream<AuthUserInfo?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthActionResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = AuthUserInfo(
      id: 'u-responsive',
      email: email,
      fullName: 'Responsive Tester',
    );
    _currentUser = user;
    _controller.add(user);
    return AuthActionResult(
      requiresEmailConfirmation: false,
      message: 'Berhasil masuk.',
      user: user,
    );
  }

  @override
  Future<AuthActionResult> signUpWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

class _FakeDashboardRepository implements DashboardRepository {
  final DashboardSnapshot _snapshot =
      DashboardSampleData.createDefaultSampleSnapshot();

  @override
  Future<DashboardSnapshot> loadDashboard({String? activeProjectId}) async =>
      _snapshot;

  @override
  Future<DashboardSnapshot> selectActiveProject(String projectId) async =>
      _snapshot;

  @override
  Future<DashboardSnapshot> createProject({
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> updateProject({
    required String id,
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> deleteProject(String id) async => _snapshot;

  @override
  Future<DashboardSnapshot> addWorkItem({
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> updateWorkItem({
    required String id,
    required String name,
    required double volume,
    required String unit,
    required double unitPrice,
    required double weightPercent,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> deleteWorkItem(String id) async => _snapshot;

  @override
  Future<DashboardSnapshot> updateProgressAndRealization({
    required String id,
    required double progressPercent,
    required double realizationAmount,
    String? note,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> addCostTransaction({
    required String workItemId,
    required double amount,
    required DateTime transactionDate,
    String? description,
  }) async => _snapshot;

  @override
  Future<List<WorkItemPhotoEntry>> loadWorkItemPhotos(String workItemId) async =>
      const [];

  @override
  Future<DashboardSnapshot> uploadWorkItemPhoto({
    required String workItemId,
    required List<int> bytes,
    required String fileName,
    String? description,
  }) async => _snapshot;

  @override
  Future<DashboardSnapshot> deleteWorkItemPhoto({
    required String photoId,
    required String workItemId,
  }) async => _snapshot;
}

void main() {
  const user = AuthUserInfo(
    id: 'u-responsive',
    email: 'responsive@banguntrack.id',
    fullName: 'Responsive Tester',
  );

  for (final width in <double>[360, 390, 430]) {
    testWidgets('login page has no horizontal overflow at ${width.round()}px',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = _FakeAuthRepository();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        BangunTrackApp(
          authRepository: auth,
          dashboardRepository: _FakeDashboardRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Masuk ke BangunTrack'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsWidgets);
    });

    testWidgets('dashboard sections have no overflow at ${width.round()}px',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = _FakeAuthRepository(user: user);
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        BangunTrackApp(
          authRepository: auth,
          dashboardRepository: _FakeDashboardRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Profil akun'), findsOneWidget);
      expect(find.byTooltip('Buka menu'), findsNothing);

      for (final label in <String>[
        'Data Proyek',
        'Item Pekerjaan',
        'Realisasi Biaya',
        'Ringkasan',
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // Konten tetap dapat di-scroll dan tidak tertutup bottom navigation.
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Realisasi Biaya'), findsOneWidget);
    });
  }

  testWidgets('form dialogs remain usable on a 360px phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = _FakeAuthRepository(user: user);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      BangunTrackApp(
        authRepository: auth,
        dashboardRepository: _FakeDashboardRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Item Pekerjaan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Item').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      findsNWidgets(4),
    );
    await tester.tap(find.text('Batal').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Proyek').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Proyek').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      findsNWidgets(5),
    );
    await tester.tap(find.text('Batal').last);
    await tester.pumpAndSettle();
  });
}

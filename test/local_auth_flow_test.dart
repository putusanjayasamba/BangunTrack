import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/app/app.dart';
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/authentication/data/local_auth_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String _email = 'putu@banguntrack.id';
const String _password = 'rahasia123';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDirectory;
  late LocalDatabaseService databaseService;
  late LocalAuthRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'banguntrack_auth_flow_',
    );
    databaseService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDirectory.path, 'flow_test.db'),
    );
    await databaseService.init();
    repository = LocalAuthRepository(databaseService: databaseService);
  });

  tearDown(() async {
    repository.dispose();
    await databaseService.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  testWidgets(
    'register, logout, and login are wired through LocalAuthRepository',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(BangunTrackApp(authRepository: repository));
      await _pumpUntilFound(tester, find.text('Masuk ke BangunTrack'));

      await tester.tap(find.text('Daftar sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai kelola proyek'), findsOneWidget);

      final registerFields = find.byType(TextFormField);
      await tester.enterText(registerFields.at(0), 'Putu Sanjaya Samba');
      await tester.enterText(registerFields.at(1), _email);
      await tester.enterText(registerFields.at(2), _password);
      await tester.enterText(registerFields.at(3), _password);
      await tester.ensureVisible(find.text('Buat Akun'));
      await tester.tap(find.text('Buat Akun'));
      await _pumpUntilFound(tester, find.text('Ringkasan Proyek'));

      expect(find.text('Putu Sanjaya Samba'), findsWidgets);

      await tester.tap(find.byTooltip('Keluar').first);
      await _pumpUntilFound(tester, find.text('Masuk ke BangunTrack'));

      await tester.enterText(find.byType(TextFormField).at(0), _email);
      await tester.enterText(find.byType(TextFormField).at(1), _password);
      await tester.ensureVisible(find.text('Masuk ke Dashboard'));
      await tester.tap(find.text('Masuk ke Dashboard'));
      await _pumpUntilFound(tester, find.text('Belum ada proyek tersimpan'));

      expect(find.text('Putu Sanjaya Samba'), findsWidgets);
    },
  );
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 400; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 5));
    if (finder.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  fail('Widget tidak muncul: $finder');
}

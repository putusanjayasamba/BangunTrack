import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/projects/data/local_project_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_photo_repository.dart';
import 'package:progres_proyek_rab/features/work_items/data/local_work_item_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late LocalDatabaseService dbService;
  late String currentUserId;
  late LocalProjectRepository projectRepo;
  late LocalWorkItemRepository workItemRepo;
  late LocalPhotoRepository photoRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('banguntrack_photo_');
    dbService = LocalDatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePath: p.join(tempDir.path, 'photo_test.db'),
    );
    await dbService.init();
    currentUserId = '';
    projectRepo = LocalProjectRepository(
      databaseService: dbService,
      currentUserIdProvider: () => currentUserId,
    );
    workItemRepo = LocalWorkItemRepository(
      databaseService: dbService,
      currentUserIdProvider: () => currentUserId,
    );
    photoRepo = LocalPhotoRepository(
      databaseService: dbService,
      currentUserIdProvider: () => currentUserId,
    );
  });

  tearDown(() async {
    await dbService.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<void> seedUser(String id, String email) async {
    final db = await dbService.database;
    await db.insert(LocalDatabaseService.tableUsers, <String, Object?>{
      'id': id,
      'full_name': 'User ',
      'email': email,
      'password_hash': 'hash',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  test('adds, loads, and deletes photo for owned work item', () async {
    await seedUser('u1', 'u1@a.com');
    currentUserId = 'u1';
    final project = await projectRepo.createProject(
      name: 'Proyek', code: 'P1', location: 'Denpasar', startDate: DateTime(2026, 1, 1));
    final item = await workItemRepo.createWorkItem(
      projectId: project.id, name: 'Pondasi', volume: 1, unit: 'm3', unitPrice: 1000);

    final bytes = Uint8List.fromList(List<int>.generate(32, (i) => i));
    final saved = await photoRepo.addPhoto(
      workItemId: item.id,
      bytes: bytes,
      fileName: 'foto pondasi.jpg',
      description: 'Kondisi awal',
    );

    expect(saved.workItemId, item.id);
    expect(saved.resolvedFileName, 'foto_pondasi.jpg');
    expect(saved.imageBytes, bytes);
    expect(saved.description, 'Kondisi awal');

    final loaded = await photoRepo.loadPhotos(item.id);
    expect(loaded, hasLength(1));
    expect(loaded.single.id, saved.id);
    expect(loaded.single.imageBytes, bytes);

    final itemAfterAdd = await workItemRepo.findWorkItem(item.id);
    expect(itemAfterAdd?.photoCount, 1);

    await photoRepo.deletePhoto(photoId: saved.id, workItemId: item.id);
    expect(await photoRepo.loadPhotos(item.id), isEmpty);

    final itemAfterDelete = await workItemRepo.findWorkItem(item.id);
    expect(itemAfterDelete?.photoCount, 0);
  });

  test('rejects empty/too-large photo and enforces ownership', () async {
    await seedUser('u1', 'u1@a.com');
    await seedUser('u2', 'u2@a.com');
    currentUserId = 'u1';
    final project = await projectRepo.createProject(
      name: 'Proyek', code: 'P1', location: 'Denpasar', startDate: DateTime(2026, 1, 1));
    final item = await workItemRepo.createWorkItem(
      projectId: project.id, name: 'Pondasi', volume: 1, unit: 'm3', unitPrice: 1000);

    await expectLater(
      photoRepo.addPhoto(workItemId: item.id, bytes: Uint8List(0), fileName: 'x.jpg'),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      photoRepo.addPhoto(
        workItemId: item.id,
        bytes: Uint8List(LocalPhotoRepository.maxPhotoBytes + 1),
        fileName: 'big.jpg',
      ),
      throwsA(isA<StateError>().having((e) => e.message, 'msg', contains('5 MB'))),
    );

    currentUserId = 'u2';
    await expectLater(photoRepo.loadPhotos(item.id), throwsA(isA<StateError>()));
    await expectLater(
      photoRepo.addPhoto(workItemId: item.id, bytes: Uint8List.fromList([1,2,3]), fileName: 'x.jpg'),
      throwsA(isA<StateError>()),
    );
  });

  test('persists photos after database reopen', () async {
    await seedUser('u1', 'u1@a.com');
    currentUserId = 'u1';
    final project = await projectRepo.createProject(
      name: 'Proyek', code: 'P1', location: 'Denpasar', startDate: DateTime(2026, 1, 1));
    final item = await workItemRepo.createWorkItem(
      projectId: project.id, name: 'Pondasi', volume: 1, unit: 'm3', unitPrice: 1000);
    final bytes = Uint8List.fromList([9, 8, 7, 6, 5]);
    await photoRepo.addPhoto(workItemId: item.id, bytes: bytes, fileName: 'persist.png');

    final dbPath = await dbService.databasePath;
    await dbService.close();
    dbService = LocalDatabaseService(databaseFactory: databaseFactoryFfi, databasePath: dbPath);
    await dbService.init();
    photoRepo = LocalPhotoRepository(databaseService: dbService, currentUserIdProvider: () => currentUserId);

    final loaded = await photoRepo.loadPhotos(item.id);
    expect(loaded, hasLength(1));
    expect(loaded.single.imageBytes, bytes);
    expect(loaded.single.resolvedFileName, 'persist.png');

    final reopenedWorkItemRepo = LocalWorkItemRepository(
      databaseService: dbService,
      currentUserIdProvider: () => currentUserId,
    );
    final reloadedItem = await reopenedWorkItemRepo.findWorkItem(item.id);
    expect(reloadedItem?.photoCount, 1);
  });
}

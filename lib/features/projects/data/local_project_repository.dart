import 'dart:math';

import 'package:progres_proyek_rab/core/services/local_database_service.dart';
import 'package:progres_proyek_rab/features/dashboard/data/dashboard_models.dart';

/// Repository proyek berbasis SQLite lokal.
///
/// Setiap operasi dibatasi oleh `owner_id` milik pengguna lokal yang sedang
/// login. Pengguna tidak dapat membaca, mengubah, atau menghapus proyek milik
/// pengguna lain, walaupun mengetahui ID proyek tersebut.
///
/// Seluruh akses database dilakukan di lapisan ini agar widget tetap bebas
/// dari detail penyimpanan.
class LocalProjectRepository {
  LocalProjectRepository({
    required LocalDatabaseService databaseService,
    String? Function()? currentUserIdProvider,
    Random? random,
  }) : this._(
         databaseService,
         currentUserIdProvider,
         random ?? Random.secure(),
       );

  LocalProjectRepository._(
    this._databaseService,
    this._currentUserIdProvider,
    this._random,
  );

  final LocalDatabaseService _databaseService;
  final String? Function()? _currentUserIdProvider;
  final Random _random;

  /// Akses database dipakai repository lokal lain (misalnya item pekerjaan)
  /// agar seluruh data proyek dan RAB memakai koneksi SQLite yang sama.
  LocalDatabaseService get databaseService => _databaseService;

  /// Sumber identitas pengguna aktif yang sama dengan repository proyek.
  String? Function()? get currentUserIdProvider => _currentUserIdProvider;

  /// Memuat seluruh proyek milik pengguna yang sedang login.
  ///
  /// Bila belum ada sesi login, hasilnya kosong (bukan error) supaya dashboard
  /// dapat menampilkan keadaan awal tanpa membocorkan data pengguna lain.
  Future<List<ProjectSummary>> loadProjects() async {
    final ownerId = _currentUserId();
    if (ownerId == null) return const <ProjectSummary>[];

    final database = await _databaseService.database;
    final rows = await database.query(
      LocalDatabaseService.tableProjects,
      where: 'owner_id = ?',
      whereArgs: <Object?>[ownerId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ProjectSummary.fromMap).toList(growable: false);
  }

  /// Membuat proyek baru untuk pengguna yang sedang login.
  Future<ProjectSummary> createProject({
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async {
    final ownerId = _requireOwner();
    final now = _nowIso();
    final project = ProjectSummary(
      id: _newId('prj'),
      code: code.trim(),
      name: name.trim(),
      location: location.trim(),
      status: ProjectStatus.ongoing,
      ownerId: ownerId,
      description: _cleanDescription(description),
      startDate: startDate,
    );

    final database = await _databaseService.database;
    await database.insert(LocalDatabaseService.tableProjects, <String, dynamic>{
      ...project.toMap(),
      'owner_id': ownerId,
      'created_at': now,
      'updated_at': now,
    });
    return project;
  }

  /// Memperbarui proyek milik pengguna yang sedang login.
  ///
  /// Melempar [StateError] bila proyek tidak ada atau bukan milik pengguna.
  Future<ProjectSummary> updateProject({
    required String id,
    required String name,
    required String code,
    required String location,
    DateTime? startDate,
    String? description,
  }) async {
    final ownerId = _requireOwner();
    final cleanedDescription = _cleanDescription(description);
    final database = await _databaseService.database;

    final affected = await database.update(
      LocalDatabaseService.tableProjects,
      <String, dynamic>{
        'name': name.trim(),
        'code': code.trim(),
        'location': location.trim(),
        'description': cleanedDescription,
        'start_date': startDate?.toIso8601String().split('T').first,
        'updated_at': _nowIso(),
      },
      where: 'id = ? AND owner_id = ?',
      whereArgs: <Object?>[id, ownerId],
    );

    if (affected == 0) {
      throw StateError(
        'Proyek tidak ditemukan atau Anda tidak memiliki akses untuk mengubahnya.',
      );
    }

    final project = await findProject(id);
    if (project == null) {
      throw StateError('Proyek tidak ditemukan setelah diperbarui.');
    }
    return project;
  }

  /// Menghapus proyek milik pengguna yang sedang login.
  ///
  /// Foreign key `ON DELETE CASCADE` akan ikut menghapus item RAB lokal beserta
  /// transaksi, riwayat, dan foto yang terkait melalui item tersebut.
  Future<void> deleteProject(String id) async {
    final ownerId = _requireOwner();
    final database = await _databaseService.database;
    final affected = await database.delete(
      LocalDatabaseService.tableProjects,
      where: 'id = ? AND owner_id = ?',
      whereArgs: <Object?>[id, ownerId],
    );
    if (affected == 0) {
      throw StateError(
        'Proyek tidak ditemukan atau Anda tidak memiliki akses untuk menghapusnya.',
      );
    }
  }

  /// Mencari proyek berdasarkan ID, tetap dibatasi pada pemilik aktif.
  Future<ProjectSummary?> findProject(String id) async {
    final ownerId = _currentUserId();
    if (ownerId == null) return null;

    final database = await _databaseService.database;
    final rows = await database.query(
      LocalDatabaseService.tableProjects,
      where: 'id = ? AND owner_id = ?',
      whereArgs: <Object?>[id, ownerId],
      limit: 1,
    );
    return rows.isEmpty ? null : ProjectSummary.fromMap(rows.first);
  }

  String? _currentUserId() {
    final provider = _currentUserIdProvider;
    if (provider == null) return null;
    final value = provider()?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  String _requireOwner() {
    final ownerId = _currentUserId();
    if (ownerId == null) {
      throw StateError(
        'Sesi login tidak ditemukan. Silakan masuk kembali sebelum mengelola proyek.',
      );
    }
    return ownerId;
  }

  String? _cleanDescription(String? value) {
    final cleaned = value?.trim();
    return (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  String _newId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    final suffix = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_$suffix';
  }
}

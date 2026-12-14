import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

import 'local_database_factory.dart';

/// Pengelola koneksi SQLite lokal BangunTrack.
///
/// Skema Tahap 1 terdiri dari tujuh tabel:
/// 1. `users`
/// 2. `app_session`
/// 3. `projects`
/// 4. `work_items`
/// 5. `cost_transactions`
/// 6. `progress_history`
/// 7. `work_item_photos`
///
/// Seluruh foreign key memakai `ON DELETE CASCADE` sehingga menghapus pemilik
/// data (user/proyek/item) tidak meninggalkan baris yatim. SQLite tidak
/// mengaktifkan foreign key secara default, jadi `PRAGMA foreign_keys = ON`
/// dijalankan pada `onConfigure` untuk setiap koneksi.
class LocalDatabaseService {
  LocalDatabaseService({
    DatabaseFactory? databaseFactory,
    String? databasePath,
    String databaseName = defaultDatabaseName,
  }) : this._(
         databaseFactory ?? LocalDatabaseFactory.create(),
         databasePath,
         databaseName,
       );

  LocalDatabaseService._(
    this._databaseFactory,
    this._databasePath,
    this._databaseName,
  );

  /// Nama database default yang dipakai Android dan Web.
  static const String defaultDatabaseName = 'banguntrack.db';

  /// Versi skema saat ini. Naikkan saat ada migrasi baru.
  static const int schemaVersion = 1;

  static const String tableUsers = 'users';
  static const String tableAppSession = 'app_session';
  static const String tableProjects = 'projects';
  static const String tableWorkItems = 'work_items';
  static const String tableCostTransactions = 'cost_transactions';
  static const String tableProgressHistory = 'progress_history';
  static const String tableWorkItemPhotos = 'work_item_photos';

  /// Urutan tabel dari induk ke anak, dipakai untuk pembuatan skema dan
  /// verifikasi pengujian.
  static const List<String> tableNames = <String>[
    tableUsers,
    tableAppSession,
    tableProjects,
    tableWorkItems,
    tableCostTransactions,
    tableProgressHistory,
    tableWorkItemPhotos,
  ];

  /// Alias agar pemanggil dapat memakai nama yang lebih ringkas.
  static const List<String> tables = tableNames;

  final DatabaseFactory _databaseFactory;
  final String? _databasePath;
  final String _databaseName;

  Database? _database;
  Future<Database>? _opening;
  String? _resolvedPath;

  DatabaseFactory get databaseFactory => _databaseFactory;

  /// Path/name database yang benar-benar dipakai.
  ///
  /// Di Android berupa path file; di Web berupa nama database yang disimpan
  /// di IndexedDB. Pengujian dapat menyuntikkan `inMemoryDatabasePath`.
  Future<String> get databasePath async {
    final cached = _resolvedPath;
    if (cached != null) return cached;

    final path = _databasePath;
    if (path != null) {
      _resolvedPath = path;
      return path;
    }

    final basePath = await _databaseFactory.getDatabasesPath();
    final resolved = p.join(basePath, _databaseName);
    _resolvedPath = resolved;
    return resolved;
  }

  /// Membuka database bila belum terbuka, lalu mengembalikan koneksinya.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final opening = _opening;
    if (opening != null) return opening;

    final future = _open();
    _opening = future;
    try {
      return await future;
    } finally {
      _opening = null;
    }
  }

  /// Alias eksplisit untuk inisialisasi saat aplikasi dimulai.
  Future<Database> open() => database;

  /// Memastikan database sudah dibuat dan skema siap dipakai.
  Future<void> init() async {
    await database;
  }

  /// Menutup koneksi tanpa menghapus data.
  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  /// Menghapus database beserta seluruh isinya.
  ///
  /// Hanya dipakai untuk pengujian atau reset eksplisit, bukan alur normal
  /// aplikasi.
  Future<void> delete() async {
    await close();
    final path = await databasePath;
    await _databaseFactory.deleteDatabase(path);
    _resolvedPath = null;
  }

  Future<Database> _open() async {
    final path = await databasePath;
    final db = await _databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _database = db;
    return db;
  }

  Future<void> _onConfigure(Database db) async {
    // WAJIB: SQLite mengabaikan ON DELETE CASCADE bila pragma ini nonaktif.
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createSchema(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Tahap 1 masih memakai versi 1. Migrasi bertahap berikutnya ditambahkan
    // di sini tanpa membuat ulang tabel yang sudah ada.
    if (oldVersion < 1) {
      await _createSchema(db);
    }
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        id TEXT PRIMARY KEY NOT NULL,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableAppSession (
        id TEXT PRIMARY KEY NOT NULL,
        user_id TEXT NOT NULL,
        logged_in_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES $tableUsers (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableProjects (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        location TEXT NOT NULL,
        status TEXT NOT NULL,
        description TEXT,
        start_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (owner_id) REFERENCES $tableUsers (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableWorkItems (
        id TEXT PRIMARY KEY NOT NULL,
        project_id TEXT NOT NULL,
        name TEXT NOT NULL,
        volume REAL NOT NULL DEFAULT 0,
        unit TEXT NOT NULL,
        unit_price REAL NOT NULL DEFAULT 0,
        progress REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (project_id) REFERENCES $tableProjects (id)
          ON DELETE CASCADE,
        CHECK (progress >= 0 AND progress <= 100)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableCostTransactions (
        id TEXT PRIMARY KEY NOT NULL,
        work_item_id TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (work_item_id) REFERENCES $tableWorkItems (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableProgressHistory (
        id TEXT PRIMARY KEY NOT NULL,
        work_item_id TEXT NOT NULL,
        old_progress REAL NOT NULL,
        new_progress REAL NOT NULL,
        changed_at TEXT NOT NULL,
        FOREIGN KEY (work_item_id) REFERENCES $tableWorkItems (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableWorkItemPhotos (
        id TEXT PRIMARY KEY NOT NULL,
        work_item_id TEXT NOT NULL,
        file_name TEXT NOT NULL,
        image_bytes BLOB,
        description TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (work_item_id) REFERENCES $tableWorkItems (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_app_session_user_id
        ON $tableAppSession (user_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_projects_owner_id
        ON $tableProjects (owner_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_work_items_project_id
        ON $tableWorkItems (project_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_cost_transactions_work_item_id
        ON $tableCostTransactions (work_item_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_progress_history_work_item_id
        ON $tableProgressHistory (work_item_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_work_item_photos_work_item_id
        ON $tableWorkItemPhotos (work_item_id)
    ''');
  }
}

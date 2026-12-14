import 'package:sqflite_common/sqlite_api.dart';

import 'local_database_factory_stub.dart'
    if (dart.library.io) 'local_database_factory_io.dart'
    if (dart.library.js_interop) 'local_database_factory_web.dart'
    as platform;

/// Penentu implementasi SQLite sesuai platform aplikasi.
///
/// - Android/iOS/macOS memakai plugin `sqflite` bawaan platform.
/// - Web memakai `sqflite_common_ffi_web`, yaitu SQLite berbasis WebAssembly
///   yang menyimpan database di IndexedDB melalui shared worker. Penyimpanan
///   ini persisten dan tetap tersedia setelah tab atau browser ditutup, selama
///   origin (skema + host + port) tidak berubah.
///
/// Factory tidak pernah di-hardcode di layer repository agar pengujian dapat
/// menyuntikkan `databaseFactoryFfi` untuk SQLite in-memory.
class LocalDatabaseFactory {
  const LocalDatabaseFactory._();

  /// Membuat factory database yang sesuai dengan platform saat ini.
  static DatabaseFactory create() => platform.createDatabaseFactory();

  /// Alias eksplisit untuk pemanggil yang lebih suka nama deskriptif.
  static DatabaseFactory resolveDatabaseFactory() => create();

  /// Apakah kode sedang berjalan di browser.
  static bool get isWeb => platform.isWeb;
}

import 'package:sqflite_common/sqlite_api.dart';

/// Fallback ketika tidak ada implementasi platform yang cocok.
const bool isWeb = false;

DatabaseFactory createDatabaseFactory() {
  throw UnsupportedError(
    'SQLite lokal belum tersedia untuk platform ini. '
    'Gunakan Android atau Web sesuai target BangunTrack.',
  );
}

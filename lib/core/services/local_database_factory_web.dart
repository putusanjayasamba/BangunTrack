import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Implementasi factory untuk Flutter Web.
///
/// `databaseFactoryFfiWeb` menjalankan SQLite di shared worker dan menyimpan
/// database ke IndexedDB. Data tetap ada setelah halaman ditutup atau di-refresh.
const bool isWeb = true;

DatabaseFactory createDatabaseFactory() => databaseFactoryFfiWeb;

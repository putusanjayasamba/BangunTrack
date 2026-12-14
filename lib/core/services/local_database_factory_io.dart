import 'package:sqflite/sqflite.dart';

/// Implementasi factory untuk platform native (Android/iOS/desktop).
const bool isWeb = false;

DatabaseFactory createDatabaseFactory() => databaseFactory;

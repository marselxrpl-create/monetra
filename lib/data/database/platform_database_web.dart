import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Browser: SQLite compiled to WebAssembly, persisted in IndexedDB.
DatabaseFactory get platformDatabaseFactory => databaseFactoryFfiWeb;

/// Browser: the web factory stores databases by name, not by file path.
Future<String> platformDatabasePath(String fileName) async => fileName;

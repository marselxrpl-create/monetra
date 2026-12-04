import 'package:sqflite/sqflite.dart';

import 'platform_database_io.dart'
    if (dart.library.js_interop) 'platform_database_web.dart' as impl;

/// The SQLite implementation for the current platform.
DatabaseFactory get platformDatabaseFactory => impl.platformDatabaseFactory;

/// Resolves where [fileName] is stored on the current platform.
Future<String> platformDatabasePath(String fileName) =>
    impl.platformDatabasePath(fileName);

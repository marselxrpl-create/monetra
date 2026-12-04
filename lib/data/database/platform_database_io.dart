import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Mobile/desktop: the file-backed sqflite implementation.
DatabaseFactory get platformDatabaseFactory => databaseFactory;

/// Mobile/desktop: databases live in the platform's databases directory.
Future<String> platformDatabasePath(String fileName) async =>
    p.join(await getDatabasesPath(), fileName);

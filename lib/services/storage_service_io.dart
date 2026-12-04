import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database/app_database.dart';
import '../data/models/transaction_model.dart';
import 'storage_models.dart';
import 'transaction_csv.dart';

/// Mobile and desktop have a real file system, so backups work.
const bool canBackup = true;

const String _backupFolder = 'backups';

Future<Directory> _backupDirectory() async {
  final Directory documents = await getApplicationDocumentsDirectory();
  final Directory directory = Directory(p.join(documents.path, _backupFolder));
  if (!directory.existsSync()) {
    await directory.create(recursive: true);
  }
  return directory;
}

Future<void> _shareFile(File file, {String? subject}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path)],
      subject: subject,
      text: subject,
    ),
  );
}

Future<String> exportTransactionsCsv(List<TransactionModel> transactions) async {
  final Directory documents = await getApplicationDocumentsDirectory();
  final Directory exportDir = Directory(p.join(documents.path, 'exports'));
  if (!exportDir.existsSync()) {
    await exportDir.create(recursive: true);
  }

  final String name =
      'monetra-transaksi-${fileStamp(DateTime.now())}.csv';
  final File file = File(p.join(exportDir.path, name));
  await file.writeAsString(transactionsCsv(transactions));
  await _shareFile(file, subject: 'Ekspor transaksi Monetra');
  return name;
}

Future<String> createBackup() async {
  final AppDatabase database = AppDatabase.instance;
  final Database db = await database.database;
  try {
    // Make sure WAL contents are flushed into the main file before copying.
    await db.execute('PRAGMA wal_checkpoint(TRUNCATE)');
  } catch (_) {
    // Older SQLite builds may not support the pragma; the copy still works.
  }

  final Directory directory = await _backupDirectory();
  final File source = File(await database.path);
  final String name = 'monetra-backup-${fileStamp(DateTime.now())}.db';
  final File target = await source.copy(p.join(directory.path, name));
  await _shareFile(target, subject: 'Backup database Monetra');
  return p.basename(target.path);
}

Future<List<BackupEntry>> localBackups() async {
  final Directory directory = await _backupDirectory();
  final List<File> files = directory.listSync().whereType<File>().where((
    File file,
  ) {
    return file.path.toLowerCase().endsWith('.db');
  }).toList()..sort((File a, File b) => b.path.compareTo(a.path));

  return <BackupEntry>[
    for (final File file in files)
      BackupEntry(
        path: file.path,
        name: p.basename(file.path),
        sizeBytes: file.lengthSync(),
      ),
  ];
}

Future<BackupValidation> validateBackup(String sourcePath) async {
  final File source = File(sourcePath);
  if (!source.existsSync()) {
    return const BackupValidation(
      isValid: false,
      message: 'File tidak ditemukan.',
    );
  }
  final int size = source.lengthSync();
  final Directory temp = await Directory.systemTemp.createTemp(
    'monetra_check',
  );
  final String copyPath = p.join(temp.path, 'probe.db');
  Database? probe;
  try {
    await source.copy(copyPath);
    probe = await databaseFactory.openDatabase(
      copyPath,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    final List<Map<String, Object?>> integrity = await probe.rawQuery(
      'PRAGMA integrity_check',
    );
    final String integrityResult = integrity.isEmpty
        ? 'unknown'
        : '${integrity.first.values.first}';
    if (integrityResult.toLowerCase() != 'ok') {
      return BackupValidation(
        isValid: false,
        message: 'File backup rusak (integrity_check: $integrityResult).',
        fileSizeBytes: size,
      );
    }

    final List<Map<String, Object?>> tableRows = await probe.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final Set<String> tables = tableRows
        .map((Map<String, Object?> row) => row['name']?.toString() ?? '')
        .toSet();
    final List<String> missing = AppDatabase.tables
        .where((String table) => !tables.contains(table))
        .toList(growable: false);
    if (missing.isNotEmpty) {
      return BackupValidation(
        isValid: false,
        message:
            'Bukan backup Monetra. Tabel tidak ditemukan: '
            '${missing.join(', ')}.',
        fileSizeBytes: size,
      );
    }

    final int version = await probe.getVersion();
    final List<Map<String, Object?>> counted = await probe.rawQuery(
      'SELECT COUNT(*) AS total FROM transactions',
    );
    final int count = (counted.first['total'] as num?)?.toInt() ?? 0;

    return BackupValidation(
      isValid: true,
      message: 'Backup valid • $count transaksi • $version skema',
      transactionCount: count,
      schemaVersion: version,
      fileSizeBytes: size,
    );
  } catch (error) {
    return BackupValidation(
      isValid: false,
      message: 'File tidak dapat dibaca sebagai database: $error',
      fileSizeBytes: size,
    );
  } finally {
    try {
      await probe?.close();
    } catch (_) {
      // Ignore close errors on a throwaway probe.
    }
    try {
      await temp.delete(recursive: true);
    } catch (_) {
      // temp cleanup is best-effort
    }
  }
}

Future<void> restoreBackup(String sourcePath) async {
  final BackupValidation validation = await validateBackup(sourcePath);
  if (!validation.isValid) {
    throw StateError(validation.message);
  }
  if (validation.schemaVersion > AppDatabase.schemaVersion) {
    throw StateError(
      'Backup dibuat oleh versi Monetra yang lebih baru. '
      'Perbarui aplikasi terlebih dahulu.',
    );
  }

  final AppDatabase database = AppDatabase.instance;
  final String dbPath = await database.path;
  await database.close();

  final File current = File(dbPath);
  if (current.existsSync()) {
    await current.copy('$dbPath.pre-restore');
  }
  for (final String suffix in <String>['-wal', '-shm']) {
    final File sidecar = File('$dbPath$suffix');
    if (sidecar.existsSync()) {
      await sidecar.delete();
    }
  }
  await File(sourcePath).copy(dbPath);

  // Reopen so migrations run for older backup files.
  await database.database;
}

Future<String> persistPickedImage(XFile file) async {
  final Directory documents = await getApplicationDocumentsDirectory();
  final File target = File(
    p.join(
      documents.path,
      'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
    ),
  );
  await File(file.path).copy(target.path);
  return target.path;
}

ImageProvider<Object> imageFrom(String path) => FileImage(File(path));

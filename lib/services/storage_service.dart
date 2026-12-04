import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../data/models/transaction_model.dart';
import 'storage_models.dart';
import 'storage_service_io.dart'
    if (dart.library.js_interop) 'storage_service_web.dart' as impl;

export 'storage_models.dart';

/// File-system work: CSV export, database backup/restore, and the profile
/// photo. The implementation is picked at compile time — browser APIs on web,
/// `dart:io` everywhere else — so the rest of the app stays platform agnostic.
class StorageService {
  const StorageService._();

  /// Whether database backup and restore are available on this platform.
  static bool get canBackup => impl.canBackup;

  /// Writes the CSV and hands it to the share sheet / browser download.
  /// Returns the suggested file name.
  static Future<String> exportTransactionsCsv(
    List<TransactionModel> transactions,
  ) => impl.exportTransactionsCsv(transactions);

  /// Copies the live database into a timestamped backup and shares it.
  /// Returns the backup file name.
  static Future<String> createBackup() => impl.createBackup();

  /// Backup files currently stored on the device.
  static Future<List<BackupEntry>> localBackups() => impl.localBackups();

  /// Checks that [path] is a readable Monetra database.
  static Future<BackupValidation> validateBackup(String path) =>
      impl.validateBackup(path);

  /// Replaces the live database with the backup at [path].
  static Future<void> restoreBackup(String path) => impl.restoreBackup(path);

  /// Stores a picked gallery image and returns the value to persist.
  static Future<String> persistPickedImage(XFile file) =>
      impl.persistPickedImage(file);

  /// Renders a photo saved by [persistPickedImage].
  static ImageProvider<Object> imageFrom(String path) => impl.imageFrom(path);
}

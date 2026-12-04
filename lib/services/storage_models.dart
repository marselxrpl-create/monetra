/// Result of checking a `.db` file before it replaces the live database.
class BackupValidation {
  const BackupValidation({
    required this.isValid,
    required this.message,
    this.transactionCount = 0,
    this.schemaVersion = 0,
    this.fileSizeBytes = 0,
  });

  final bool isValid;
  final String message;
  final int transactionCount;
  final int schemaVersion;
  final int fileSizeBytes;

  String get sizeLabel {
    final double kb = fileSizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

/// A backup file found on the device.
class BackupEntry {
  const BackupEntry({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final int sizeBytes;
}

/// Timestamp used in exported file names: `20261030-184500`.
String fileStamp(DateTime value) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${value.year}${two(value.month)}${two(value.day)}'
      '-${two(value.hour)}${two(value.minute)}${two(value.second)}';
}

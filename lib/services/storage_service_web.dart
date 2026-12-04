import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

import '../data/models/transaction_model.dart';
import 'storage_models.dart';
import 'transaction_csv.dart';

/// The browser has no file system to copy the database into, so backups are
/// disabled here; settings hides those actions when this is false.
const bool canBackup = false;

Future<String> exportTransactionsCsv(List<TransactionModel> transactions) async {
  final String name = 'monetra-transaksi-${fileStamp(DateTime.now())}.csv';
  _download(transactionsCsv(transactions), name, 'text/csv;charset=utf-8');
  return name;
}

void _download(String content, String fileName, String mimeType) {
  final web.Blob blob = web.Blob(
    <JSAny>[content.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final String url = web.URL.createObjectURL(blob);
  final web.HTMLAnchorElement anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}

Future<String> createBackup() async => throw UnsupportedError(
  'Backup database tidak tersedia di versi web.',
);

Future<List<BackupEntry>> localBackups() async => const <BackupEntry>[];

Future<BackupValidation> validateBackup(String path) async =>
    const BackupValidation(
      isValid: false,
      message: 'Backup tidak tersedia di versi web.',
    );

Future<void> restoreBackup(String path) async => throw UnsupportedError(
  'Pemulihan database tidak tersedia di versi web.',
);

/// The browser keeps the picked image as a blob URL, so that URL is stored.
Future<String> persistPickedImage(XFile file) async => file.path;

ImageProvider<Object> imageFrom(String path) => NetworkImage(path);

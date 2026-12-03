import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../db/database_helper.dart';

class RestoreSummary {
  final String format;
  final int? categoriesCount;
  final int? transactionsCount;

  const RestoreSummary({
    required this.format,
    this.categoriesCount,
    this.transactionsCount,
  });
}

class StorageInfo {
  final int categoryCount;
  final int transactionCount;
  final int databaseBytes;

  const StorageInfo({
    required this.categoryCount,
    required this.transactionCount,
    required this.databaseBytes,
  });

  String get formattedSize {
    if (databaseBytes < 1024) return '$databaseBytes B';
    if (databaseBytes < 1024 * 1024) {
      return '${(databaseBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(databaseBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class BackupService {
  static final DateFormat _fileStamp = DateFormat('yyyyMMdd_HHmmss');

  static Future<StorageInfo> getStorageInfo() async {
    final dbHelper = DatabaseHelper.instance;
    final categories = await dbHelper.getCategories();
    final transactions = await dbHelper.getTransactions();
    final dbPath = await dbHelper.getDatabaseFilePath();
    final dbFile = File(dbPath);
    final bytes = await dbFile.exists() ? await dbFile.length() : 0;

    return StorageInfo(
      categoryCount: categories.length,
      transactionCount: transactions.length,
      databaseBytes: bytes,
    );
  }

  static Future<String> exportTransactionsCsv({
    required List<TransactionModel> transactions,
    required Map<int, CategoryModel> categoryMap,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Date,Type,Category,Amount,Payment Mode,Payment App,Merchant,Note,Source,Status',
    );

    for (final txn in transactions) {
      final categoryName = txn.categoryId != null
          ? (categoryMap[txn.categoryId]?.name ?? 'Uncategorized')
          : 'Uncategorized';
      final row = [
        txn.id?.toString() ?? '',
        txn.date.toIso8601String(),
        txn.type,
        categoryName,
        txn.amount.toStringAsFixed(2),
        txn.paymentMode,
        txn.paymentApp ?? '',
        txn.merchantName ?? '',
        txn.note ?? '',
        txn.source,
        txn.status,
      ].map(_escapeCsv).join(',');
      buffer.writeln(row);
    }

    final dir = await getTemporaryDirectory();
    final fileName = 'finzy_transactions_${_fileStamp.format(DateTime.now())}.csv';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(buffer.toString(), flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Finzy Transactions CSV Export',
        text: 'Finzy transactions export (${transactions.length} records)',
      ),
    );
    return file.path;
  }

  static Future<String> exportJsonBackup() async {
    final payload = await DatabaseHelper.instance.exportJsonMap();
    final prettyJson = const JsonEncoder.withIndent('  ').convert(payload);

    final dir = await getTemporaryDirectory();
    final fileName = 'finzy_backup_${_fileStamp.format(DateTime.now())}.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(prettyJson, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Finzy Local Backup (JSON)',
        text: 'Finzy local backup file',
      ),
    );
    return file.path;
  }

  static Future<String> exportSqliteBackup() async {
    final dbHelper = DatabaseHelper.instance;
    final dbPath = await dbHelper.getDatabaseFilePath();
    final sourceFile = File(dbPath);
    if (!await sourceFile.exists()) {
      await dbHelper.database;
    }

    final dir = await getTemporaryDirectory();
    final fileName = 'finzy_db_${_fileStamp.format(DateTime.now())}.db';
    final copyFile = await sourceFile.copy(p.join(dir.path, fileName));

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(copyFile.path)],
        subject: 'Finzy SQLite Database Backup',
        text: 'Finzy raw SQLite database backup',
      ),
    );
    return copyFile.path;
  }

  static Future<PlatformFile?> pickBackupFile() async {
    return FilePicker.pickFile(
      dialogTitle: 'Select Finzy Backup (.json or .db)',
      type: FileType.any,
      withData: true,
    );
  }

  static Future<RestoreSummary> restoreFromPlatformFile(
    PlatformFile pickedFile,
  ) async {
    Uint8List bytes;
    if (pickedFile.bytes != null) {
      bytes = pickedFile.bytes!;
    } else if (pickedFile.path != null) {
      bytes = await File(pickedFile.path!).readAsBytes();
    } else {
      throw const FormatException('Could not read the selected backup file.');
    }

    if (_isSqliteHeader(bytes)) {
      final dbHelper = DatabaseHelper.instance;
      final dbPath = await dbHelper.getDatabaseFilePath();
      await dbHelper.closeDatabase();
      final dbFile = File(dbPath);
      await dbFile.writeAsBytes(bytes, flush: true);
      final cats = await dbHelper.getCategories();
      final txns = await dbHelper.getTransactions();
      return RestoreSummary(
        format: 'SQLite Database',
        categoriesCount: cats.length,
        transactionsCount: txns.length,
      );
    }

    final content = utf8.decode(bytes);
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Selected file is neither a valid Finzy JSON backup nor a SQLite database.',
      );
    }

    final counts = await DatabaseHelper.instance.restoreFromJsonMap(decoded);
    return RestoreSummary(
      format: 'JSON Backup',
      categoriesCount: counts.categoriesCount,
      transactionsCount: counts.transactionsCount,
    );
  }

  static bool _isSqliteHeader(Uint8List bytes) {
    const header = 'SQLite format 3';
    if (bytes.length < header.length) return false;
    final prefix = ascii.decode(
      bytes.sublist(0, header.length),
      allowInvalid: true,
    );
    return prefix == header;
  }

  static String _escapeCsv(String value) {
    final needsQuotes =
        value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}

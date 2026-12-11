import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../models/user_profile.dart';
import '../db/daos/category_dao.dart';
import '../db/daos/subscription_dao.dart';
import '../db/daos/transaction_dao.dart';
import '../db/daos/udhar_dao.dart';
import '../db/daos/voucher_dao.dart';
import '../db/database_helper.dart';
import 'notification_service.dart';
import 'profile_service.dart';

class RestoreSummary {
  final String format;
  final int? categoriesCount;
  final int? transactionsCount;
  final int? udharCount;
  final int? subscriptionsCount;

  const RestoreSummary({
    required this.format,
    this.categoriesCount,
    this.transactionsCount,
    this.udharCount,
    this.subscriptionsCount,
  });
}

class StorageInfo {
  final int categoryCount;
  final int transactionCount;
  final int udharCount;
  final int subscriptionCount;
  final int voucherCount;
  final int databaseBytes;

  const StorageInfo({
    required this.categoryCount,
    required this.transactionCount,
    required this.udharCount,
    required this.subscriptionCount,
    required this.voucherCount,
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
    final categories = await CategoryDao().getCategories();
    final transactions = await TransactionDao().getAll();
    final udharEntries = await UdharDao().getAll();
    final subscriptions = await SubscriptionDao().getAll();
    final vouchers = await VoucherDao().getAll();
    final dbPath = await DatabaseHelper.instance.getDatabaseFilePath();
    final dbFile = File(dbPath);
    final bytes = await dbFile.exists() ? await dbFile.length() : 0;

    return StorageInfo(
      categoryCount: categories.length,
      transactionCount: transactions.length,
      udharCount: udharEntries.length,
      subscriptionCount: subscriptions.length,
      voucherCount: vouchers.length,
      databaseBytes: bytes,
    );
  }

  static Future<String> exportTransactionsCsv({
    required List<TransactionModel> transactions,
    required Map<int, CategoryModel> categoryMap,
    Rect? sharePositionOrigin,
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
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return file.path;
  }

  static Future<String> exportJsonBackup({
    Rect? sharePositionOrigin,
    UserProfile? profile,
  }) async {
    final payload = await DatabaseHelper.instance.exportJsonMap(
      profileJson: profile?.toJson(),
    );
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
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return file.path;
  }

  static Future<String> exportSqliteBackup({Rect? sharePositionOrigin}) async {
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
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return copyFile.path;
  }

  static Future<PlatformFile?> pickBackupFile() async {
    return FilePicker.pickFile(
      dialogTitle: 'Select Finzy Backup (.json or .db)',
      type: FileType.any,
    );
  }

  static Future<RestoreSummary> restoreFromPlatformFile(
    PlatformFile pickedFile,
  ) async {
    final bytes = await pickedFile.readAsBytes();

    if (_isSqliteHeader(bytes)) {
      final dbHelper = DatabaseHelper.instance;
      final dbPath = await dbHelper.getDatabaseFilePath();
      await dbHelper.closeDatabase();
      final dbFile = File(dbPath);
      await dbFile.writeAsBytes(bytes, flush: true);
      final cats = await CategoryDao().getCategories();
      final txns = await TransactionDao().getAll();
      final udhars = await UdharDao().getAll();
      final subs = await SubscriptionDao().getAll();
      final vouchers = await VoucherDao().getAll();
      await NotificationService.instance.rescheduleAll(
        subs,
        transactions: txns,
        vouchers: vouchers,
      );
      return RestoreSummary(
        format: 'SQLite Database',
        categoriesCount: cats.length,
        transactionsCount: txns.length,
        udharCount: udhars.length,
        subscriptionsCount: subs.length,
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
    final rawProfile = decoded['profile'];
    if (rawProfile is Map) {
      await ProfileService.saveProfile(
        UserProfile.fromJson(Map<String, dynamic>.from(rawProfile)),
      );
    }
    final subs = await SubscriptionDao().getAll();
    final txns = await TransactionDao().getAll();
    final vouchers = await VoucherDao().getAll();
    await NotificationService.instance.rescheduleAll(
      subs,
      transactions: txns,
      vouchers: vouchers,
    );

    return RestoreSummary(
      format: 'JSON Backup',
      categoriesCount: counts.categoriesCount,
      transactionsCount: counts.transactionsCount,
      udharCount: counts.udharCount,
      subscriptionsCount: counts.subscriptionsCount,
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

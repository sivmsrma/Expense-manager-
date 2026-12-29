import 'package:sqflite/sqflite.dart';

import 'database_service.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  final DatabaseService _service = DatabaseService.instance;

  DatabaseHelper._init();

  Future<Database> get database => _service.database;
  Future<String> getDatabaseFilePath() => _service.getDatabaseFilePath();
  Future<void> closeDatabase() => _service.closeDatabase();

  Future<Map<String, dynamic>> exportJsonMap({
    Map<String, dynamic>? profileJson,
  }) async {
    final db = await database;
    final results = await Future.wait([
      db.query('categories', orderBy: 'id ASC'),
      db.query('accounts', orderBy: 'id ASC'),
      db.query('tags', orderBy: 'id ASC'),
      db.query('budgets', orderBy: 'id ASC'),
      db.query('savings_goals', orderBy: 'id ASC'),
      db.query('quick_templates', orderBy: 'id ASC'),
      db.query('transactions', orderBy: 'date DESC, id DESC'),
      db.query('udhar_entries', orderBy: 'date DESC, id DESC'),
      db.query('subscriptions', orderBy: 'expiry_date ASC, id DESC'),
      db.query('vouchers', orderBy: 'expiry_date ASC, id DESC'),
      db.query('security_events', orderBy: 'captured_at DESC, id DESC'),
    ]);

    return {
      'app': 'Finzy',
      'schema_version': 6,
      'exported_at': DateTime.now().toIso8601String(),
      'profile': ?profileJson,
      'categories': results[0],
      'accounts': results[1],
      'tags': results[2],
      'budgets': results[3],
      'savings_goals': results[4],
      'quick_templates': results[5],
      'transactions': results[6],
      'udhar_entries': results[7],
      'subscriptions': results[8],
      'vouchers': results[9],
      'security_events': results[10],
    };
  }

  Future<
    ({
      int categoriesCount,
      int transactionsCount,
      int udharCount,
      int subscriptionsCount,
      int vouchersCount,
    })
  > restoreFromJsonMap(Map<String, dynamic> data) async {
    final rawCategories = data['categories'];
    final rawTransactions = data['transactions'];
    if (rawCategories is! List || rawTransactions is! List) {
      throw const FormatException(
        'Invalid backup format: missing categories or transactions list.',
      );
    }

    final db = await database;
    var udharCount = 0;
    var subsCount = 0;
    var vouchersCount = 0;

    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('quick_templates');
      await txn.delete('budgets');
      await txn.delete('categories');
      await txn.delete('accounts');
      await txn.delete('tags');
      await txn.delete('savings_goals');
      await txn.delete('udhar_entries');
      await txn.delete('subscriptions');
      await txn.delete('vouchers');
      await txn.delete('notification_logs');
      await txn.delete('security_events');

      final catIds = <int>{};
      for (final item in rawCategories.whereType<Map>()) {
        final m = Map<String, dynamic>.from(item);
        final id = await txn.insert('categories', {
          'id': m['id'],
          'name': m['name'] as String,
          'type': m['type'] as String,
          'icon_key': m['icon_key'] as String? ?? 'other',
          'color_hex': (m['color_hex'] as num).toInt(),
          'is_default': (m['is_default'] as num?)?.toInt() ?? 0,
        });
        catIds.add(id);
      }

      final accIds = <int>{};
      final rawAccounts = data['accounts'];
      if (rawAccounts is List) {
        for (final item in rawAccounts.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final id = await txn.insert('accounts', {
            'id': m['id'],
            'name': m['name'] as String,
            'type': m['type'] as String? ?? 'bank',
            'initial_balance': (m['initial_balance'] as num?)?.toDouble() ?? 0,
            'color_hex': (m['color_hex'] as num).toInt(),
            'icon_key': m['icon_key'] as String? ?? 'bank',
            'is_default': (m['is_default'] as num?)?.toInt() ?? 0,
          });
          accIds.add(id);
        }
      }

      final tagIds = <int>{};
      final rawTags = data['tags'];
      if (rawTags is List) {
        for (final item in rawTags.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final id = await txn.insert('tags', {
            'id': m['id'],
            'name': m['name'] as String,
            'color_hex': (m['color_hex'] as num).toInt(),
            'is_archived': (m['is_archived'] as num?)?.toInt() ?? 0,
          });
          tagIds.add(id);
        }
      }

      final rawBudgets = data['budgets'];
      if (rawBudgets is List) {
        for (final item in rawBudgets.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final cid = (m['category_id'] as num?)?.toInt();
          if (cid != null && catIds.contains(cid)) {
            await txn.insert('budgets', {
              'id': m['id'],
              'category_id': cid,
              'monthly_limit': (m['monthly_limit'] as num).toDouble(),
              'alert_at_percent':
                  (m['alert_at_percent'] as num?)?.toInt() ?? 80,
            });
          }
        }
      }

      final rawGoals = data['savings_goals'];
      if (rawGoals is List) {
        for (final item in rawGoals.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          await txn.insert('savings_goals', {
            'id': m['id'],
            'name': m['name'] as String,
            'target_amount': (m['target_amount'] as num).toDouble(),
            'saved_amount': (m['saved_amount'] as num?)?.toDouble() ?? 0,
            'target_date': m['target_date'] as String?,
            'color_hex': (m['color_hex'] as num).toInt(),
            'icon_key': m['icon_key'] as String? ?? 'savings',
            'status': m['status'] as String? ?? 'active',
          });
        }
      }

      final rawTemplates = data['quick_templates'];
      if (rawTemplates is List) {
        for (final item in rawTemplates.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final cid = (m['category_id'] as num?)?.toInt();
          final aid = (m['account_id'] as num?)?.toInt();
          await txn.insert('quick_templates', {
            'id': m['id'],
            'title': m['title'] as String,
            'amount': (m['amount'] as num).toDouble(),
            'type': m['type'] as String? ?? 'expense',
            'category_id': cid != null && catIds.contains(cid) ? cid : null,
            'payment_mode': m['payment_mode'] as String? ?? 'UPI',
            'account_id': aid != null && accIds.contains(aid) ? aid : null,
            'icon_key': m['icon_key'] as String? ?? 'coffee',
            'color_hex': (m['color_hex'] as num?)?.toInt() ?? 0xFFFF6B6B,
          });
        }
      }

      for (final item in rawTransactions.whereType<Map>()) {
        final m = Map<String, dynamic>.from(item);
        final cid = (m['category_id'] as num?)?.toInt();
        final aid = (m['account_id'] as num?)?.toInt();
        final tid = (m['tag_id'] as num?)?.toInt();
        await txn.insert('transactions', {
          'id': m['id'],
          'amount': (m['amount'] as num).toDouble(),
          'type': m['type'] as String,
          'category_id': cid != null && catIds.contains(cid) ? cid : null,
          'payment_mode': m['payment_mode'] as String? ?? 'UPI',
          'account_id': aid != null && accIds.contains(aid) ? aid : null,
          'tag_id': tid != null && tagIds.contains(tid) ? tid : null,
          'receipt_path': m['receipt_path'] as String?,
          'warranty_expiry': m['warranty_expiry'] as String?,
          'payment_app': m['payment_app'] as String?,
          'merchant_name': m['merchant_name'] as String?,
          'note': m['note'] as String?,
          'date': m['date'] as String,
          'source': m['source'] as String? ?? 'manual',
          'status': m['status'] as String? ?? 'confirmed',
          'dedup_hash': m['dedup_hash'] as String?,
        });
      }

      final rawUdhar = data['udhar_entries'];
      if (rawUdhar is List) {
        for (final item in rawUdhar.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          await txn.insert('udhar_entries', {
            'id': m['id'],
            'person_name': m['person_name'] as String,
            'amount': (m['amount'] as num).toDouble(),
            'type': m['type'] as String,
            'note': m['note'] as String?,
            'date': m['date'] as String,
            'due_date': m['due_date'] as String?,
            'status': m['status'] as String? ?? 'pending',
            'settled_at': m['settled_at'] as String?,
            'affect_balance': (m['affect_balance'] as num?)?.toInt() ?? 1,
          });
          udharCount++;
        }
      }

      final rawSubscriptions = data['subscriptions'];
      if (rawSubscriptions is List) {
        for (final item in rawSubscriptions.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          await txn.insert('subscriptions', {
            'id': m['id'],
            'name': m['name'] as String,
            'service_key': m['service_key'] as String? ?? 'custom',
            'entry_kind': m['entry_kind'] as String? ?? 'subscription',
            'color_hex': (m['color_hex'] as num).toInt(),
            'amount': (m['amount'] as num).toDouble(),
            'billing_cycle': m['billing_cycle'] as String? ?? 'monthly',
            'start_date': m['start_date'] as String,
            'expiry_date': m['expiry_date'] as String,
            'remind_days_before':
                (m['remind_days_before'] as num?)?.toInt() ?? 3,
            'auto_renew': (m['auto_renew'] as num?)?.toInt() ?? 1,
            'payment_mode': m['payment_mode'] as String? ?? 'UPI',
            'status': m['status'] as String? ?? 'active',
            'note': m['note'] as String?,
          });
          subsCount++;
        }
      }

      final rawVouchers = data['vouchers'];
      if (rawVouchers is List) {
        for (final item in rawVouchers.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          await txn.insert('vouchers', {
            'id': m['id'],
            'title': m['title'] as String,
            'brand': m['brand'] as String? ?? 'Brand',
            'code': m['code'] as String?,
            'value_amount': (m['value_amount'] as num?)?.toDouble(),
            'discount_label': m['discount_label'] as String?,
            'category': m['category'] as String? ?? 'Gift Card',
            'expiry_date': m['expiry_date'] as String,
            'status': m['status'] as String? ?? 'active',
            'remind_days_before':
                (m['remind_days_before'] as num?)?.toInt() ?? 3,
            'color_hex': (m['color_hex'] as num?)?.toInt() ?? 0xFFFF6B6B,
            'note': m['note'] as String?,
            'created_at':
                m['created_at'] as String? ?? DateTime.now().toIso8601String(),
          });
          vouchersCount++;
        }
      }

      final rawSecurityEvents = data['security_events'];
      if (rawSecurityEvents is List) {
        for (final item in rawSecurityEvents.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          await txn.insert('security_events', {
            'id': m['id'],
            'source': m['source'] as String? ?? 'app_lock',
            'attempt_count': (m['attempt_count'] as num?)?.toInt() ?? 5,
            'photo_path': m['photo_path'] as String?,
            'note': m['note'] as String?,
            'captured_at':
                m['captured_at'] as String? ?? DateTime.now().toIso8601String(),
            'acknowledged': (m['acknowledged'] as num?)?.toInt() ?? 0,
          });
        }
      }
    });

    return (
      categoriesCount: rawCategories.length,
      transactionsCount: rawTransactions.length,
      udharCount: udharCount,
      subscriptionsCount: subsCount,
      vouchersCount: vouchersCount,
    );
  }
}

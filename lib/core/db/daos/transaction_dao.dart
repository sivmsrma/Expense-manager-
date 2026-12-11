import '../../../models/transaction_model.dart';
import '../database_service.dart';

class TransactionDao {
  final DatabaseService _service;

  TransactionDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<TransactionModel>> getAll({int? limit, int? offset}) async {
    final db = await _service.database;
    final maps = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(TransactionModel.fromMap).toList();
  }

  Future<int> insert(TransactionModel txn) async {
    final db = await _service.database;
    return db.insert('transactions', txn.toMap());
  }

  Future<int> update(TransactionModel txn) async {
    final db = await _service.database;
    return db.update(
      'transactions',
      txn.toMap(),
      where: 'id = ?',
      whereArgs: [txn.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Fast indexed SQL aggregation for category spending in a given month.
  Future<Map<int, double>> getCategorySpentForMonth(int year, int month) async {
    final db = await _service.database;
    final start = DateTime(year, month, 1).toIso8601String();
    final end = DateTime(year, month + 1, 1).toIso8601String();
    final rows = await db.rawQuery(
      '''
      SELECT category_id, COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense' AND date >= ? AND date < ? AND category_id IS NOT NULL
      GROUP BY category_id
      ''',
      [start, end],
    );
    return {
      for (final r in rows)
        (r['category_id'] as num).toInt(): (r['total'] as num).toDouble(),
    };
  }

  /// Fast indexed SQL aggregation for net cash flow per account/wallet.
  Future<Map<int, double>> getNetDeltaByAccount() async {
    final db = await _service.database;
    final rows = await db.rawQuery('''
      SELECT account_id,
             COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE -amount END), 0) AS delta
      FROM transactions
      WHERE account_id IS NOT NULL
      GROUP BY account_id
    ''');
    return {
      for (final r in rows)
        (r['account_id'] as num).toInt(): (r['delta'] as num).toDouble(),
    };
  }

  /// Fast SQL aggregation for tag/trip expenses.
  Future<Map<int, double>> getExpenseTotalsByTag() async {
    final db = await _service.database;
    final rows = await db.rawQuery('''
      SELECT tag_id, COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense' AND tag_id IS NOT NULL
      GROUP BY tag_id
    ''');
    return {
      for (final r in rows)
        (r['tag_id'] as num).toInt(): (r['total'] as num).toDouble(),
    };
  }
}

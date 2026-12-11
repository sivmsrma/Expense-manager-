import '../database_service.dart';

class NotificationLogDao {
  final DatabaseService _service;

  NotificationLogDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  static String dayKeyFor(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<int> getCountForDay(String topicKey, DateTime date) async {
    final db = await _service.database;
    final rows = await db.query(
      'notification_logs',
      columns: ['count'],
      where: 'topic_key = ? AND day_key = ?',
      whereArgs: [topicKey, dayKeyFor(date)],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['count'] as num?)?.toInt() ?? 0;
  }

  /// Atomically checks and increments today's notification count for [topicKey].
  /// Returns `true` when under [maxPerDay] and recorded; `false` once capped.
  Future<bool> tryConsumeDailySlot(
    String topicKey, {
    DateTime? date,
    int maxPerDay = 2,
  }) async {
    final targetDate = date ?? DateTime.now();
    final dayKey = dayKeyFor(targetDate);
    final db = await _service.database;

    return db.transaction((txn) async {
      final rows = await txn.query(
        'notification_logs',
        columns: ['id', 'count'],
        where: 'topic_key = ? AND day_key = ?',
        whereArgs: [topicKey, dayKey],
        limit: 1,
      );
      if (rows.isEmpty) {
        await txn.insert('notification_logs', {
          'topic_key': topicKey,
          'day_key': dayKey,
          'count': 1,
        });
        return true;
      }

      final current = (rows.first['count'] as num?)?.toInt() ?? 0;
      if (current >= maxPerDay) {
        return false;
      }

      await txn.update(
        'notification_logs',
        {'count': current + 1},
        where: 'id = ?',
        whereArgs: [rows.first['id']],
      );
      return true;
    });
  }

  /// Removes logs older than 14 days so the log table stays tiny.
  Future<void> pruneOldLogs() async {
    final db = await _service.database;
    final cutoff = dayKeyFor(
      DateTime.now().subtract(const Duration(days: 14)),
    );
    await db.delete(
      'notification_logs',
      where: 'day_key < ?',
      whereArgs: [cutoff],
    );
  }
}

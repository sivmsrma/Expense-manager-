import '../../../models/subscription_model.dart';
import '../database_service.dart';

class SubscriptionDao {
  final DatabaseService _service;

  SubscriptionDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<SubscriptionModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query(
      'subscriptions',
      orderBy: 'status ASC, expiry_date ASC, id DESC',
    );
    return maps.map(SubscriptionModel.fromMap).toList();
  }

  Future<int> insert(SubscriptionModel sub) async {
    final db = await _service.database;
    return db.insert('subscriptions', sub.toMap());
  }

  Future<int> update(SubscriptionModel sub) async {
    final db = await _service.database;
    return db.update(
      'subscriptions',
      sub.toMap(),
      where: 'id = ?',
      whereArgs: [sub.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
  }
}

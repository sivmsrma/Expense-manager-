import '../../../models/security_event_model.dart';
import '../database_service.dart';

class SecurityEventDao {
  final DatabaseService _service;

  SecurityEventDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<SecurityEventModel>> getAll() async {
    final db = await _service.database;
    final rows = await db.query(
      'security_events',
      orderBy: 'captured_at DESC, id DESC',
    );
    return rows.map(SecurityEventModel.fromMap).toList();
  }

  Future<int> insert(SecurityEventModel event) async {
    final db = await _service.database;
    return db.insert('security_events', event.toMap());
  }

  Future<void> markAllAcknowledged() async {
    final db = await _service.database;
    await db.update('security_events', {'acknowledged': 1});
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('security_events', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    final db = await _service.database;
    await db.delete('security_events');
  }
}

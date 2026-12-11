import '../../../models/udhar_model.dart';
import '../database_service.dart';

class UdharDao {
  final DatabaseService _service;

  UdharDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<UdharModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query(
      'udhar_entries',
      orderBy: 'status ASC, date DESC, id DESC',
    );
    return maps.map(UdharModel.fromMap).toList();
  }

  Future<int> insert(UdharModel entry) async {
    final db = await _service.database;
    return db.insert('udhar_entries', entry.toMap());
  }

  Future<int> update(UdharModel entry) async {
    final db = await _service.database;
    return db.update(
      'udhar_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('udhar_entries', where: 'id = ?', whereArgs: [id]);
  }
}

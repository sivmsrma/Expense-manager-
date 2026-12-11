import '../../../models/tag_model.dart';
import '../database_service.dart';

class TagDao {
  final DatabaseService _service;

  TagDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<TagModel>> getAll({bool includeArchived = false}) async {
    final db = await _service.database;
    final maps = await db.query(
      'tags',
      where: includeArchived ? null : 'is_archived = 0',
      orderBy: 'id DESC',
    );
    return maps.map(TagModel.fromMap).toList();
  }

  Future<int> insert(TagModel tag) async {
    final db = await _service.database;
    return db.insert('tags', tag.toMap());
  }

  Future<int> update(TagModel tag) async {
    final db = await _service.database;
    return db.update(
      'tags',
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }
}

import '../../../models/goal_model.dart';
import '../database_service.dart';

class GoalDao {
  final DatabaseService _service;

  GoalDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<GoalModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query(
      'savings_goals',
      orderBy: 'status ASC, id DESC',
    );
    return maps.map(GoalModel.fromMap).toList();
  }

  Future<int> insert(GoalModel goal) async {
    final db = await _service.database;
    return db.insert('savings_goals', goal.toMap());
  }

  Future<int> update(GoalModel goal) async {
    final db = await _service.database;
    return db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }
}

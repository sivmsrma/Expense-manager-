import 'package:sqflite/sqflite.dart';

import '../../../models/budget_model.dart';
import '../database_service.dart';

class BudgetDao {
  final DatabaseService _service;

  BudgetDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<BudgetModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query('budgets', orderBy: 'id ASC');
    return maps.map(BudgetModel.fromMap).toList();
  }

  Future<int> upsert(BudgetModel budget) async {
    final db = await _service.database;
    return db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteByCategory(int categoryId) async {
    final db = await _service.database;
    return db.delete(
      'budgets',
      where: 'category_id = ?',
      whereArgs: [categoryId],
    );
  }
}

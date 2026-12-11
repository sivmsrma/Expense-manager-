import '../../../models/category_model.dart';
import '../database_service.dart';

class CategoryDao {
  final DatabaseService _service;

  CategoryDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<CategoryModel>> getCategories({String? type}) async {
    final db = await _service.database;
    final maps = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'is_default DESC, name ASC',
    );
    return maps.map(CategoryModel.fromMap).toList();
  }

  Future<int> insert(CategoryModel category) async {
    final db = await _service.database;
    return db.insert('categories', category.toMap());
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete(
      'categories',
      where: 'id = ? AND is_default = 0',
      whereArgs: [id],
    );
  }
}

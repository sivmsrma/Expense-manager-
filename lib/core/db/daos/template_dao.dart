import '../../../models/quick_template_model.dart';
import '../database_service.dart';

class TemplateDao {
  final DatabaseService _service;

  TemplateDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<QuickTemplateModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query('quick_templates', orderBy: 'id DESC');
    return maps.map(QuickTemplateModel.fromMap).toList();
  }

  Future<int> insert(QuickTemplateModel template) async {
    final db = await _service.database;
    return db.insert('quick_templates', template.toMap());
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('quick_templates', where: 'id = ?', whereArgs: [id]);
  }
}

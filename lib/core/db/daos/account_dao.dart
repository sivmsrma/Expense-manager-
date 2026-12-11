import '../../../models/account_model.dart';
import '../database_service.dart';

class AccountDao {
  final DatabaseService _service;

  AccountDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<AccountModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query(
      'accounts',
      orderBy: 'is_default DESC, id ASC',
    );
    return maps.map(AccountModel.fromMap).toList();
  }

  Future<int> insert(AccountModel account) async {
    final db = await _service.database;
    return db.insert('accounts', account.toMap());
  }

  Future<int> update(AccountModel account) async {
    final db = await _service.database;
    return db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete(
      'accounts',
      where: 'id = ? AND is_default = 0',
      whereArgs: [id],
    );
  }
}

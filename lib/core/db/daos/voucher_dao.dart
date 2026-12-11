import '../../../models/voucher_model.dart';
import '../database_service.dart';

class VoucherDao {
  final DatabaseService _service;

  VoucherDao([DatabaseService? service])
      : _service = service ?? DatabaseService.instance;

  Future<List<VoucherModel>> getAll() async {
    final db = await _service.database;
    final maps = await db.query(
      'vouchers',
      orderBy:
          "CASE status WHEN 'active' THEN 0 WHEN 'expired' THEN 1 ELSE 2 END, expiry_date ASC, id DESC",
    );
    return maps.map(VoucherModel.fromMap).toList();
  }

  Future<int> insert(VoucherModel voucher) async {
    final db = await _service.database;
    return db.insert('vouchers', voucher.toMap());
  }

  Future<int> update(VoucherModel voucher) async {
    final db = await _service.database;
    return db.update(
      'vouchers',
      voucher.toMap(),
      where: 'id = ?',
      whereArgs: [voucher.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _service.database;
    return db.delete('vouchers', where: 'id = ?', whereArgs: [id]);
  }
}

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

  /// Updates the opening balance (`initial_balance`) across each payment mode
  /// (`cash`, `bank`, `upi`, `card`) in one atomic transaction.
  Future<void> upsertModeOpeningBalances(
    Map<String, double> balancesByType,
  ) async {
    if (balancesByType.isEmpty) return;
    final db = await _service.database;
    final existing = await getAll();

    const modeMeta = <String, ({String name, int colorHex, String iconKey})>{
      'cash': (name: 'Cash in Hand', colorHex: 0xFF2ECC71, iconKey: 'cash'),
      'bank': (name: 'Bank Account', colorHex: 0xFF42A5F5, iconKey: 'bank'),
      'upi': (name: 'UPI Wallet', colorHex: 0xFF9B51E0, iconKey: 'upi'),
      'card': (name: 'Credit Card', colorHex: 0xFFFF6B6B, iconKey: 'card'),
    };

    await db.transaction((txn) async {
      for (final entry in balancesByType.entries) {
        final type = entry.key;
        final amount = entry.value;
        final matching = existing.where((a) => a.type == type).toList();
        if (matching.isNotEmpty) {
          final target = matching.firstWhere(
            (a) => a.isDefault,
            orElse: () => matching.first,
          );
          await txn.update(
            'accounts',
            {'initial_balance': amount},
            where: 'id = ?',
            whereArgs: [target.id],
          );
        } else {
          final meta = modeMeta[type] ??
              (
                name: '${type[0].toUpperCase()}${type.substring(1)} Wallet',
                colorHex: 0xFF42A5F5,
                iconKey: type,
              );
          await txn.insert('accounts', {
            'name': meta.name,
            'type': type,
            'initial_balance': amount,
            'color_hex': meta.colorHex,
            'icon_key': meta.iconKey,
            'is_default': 1,
          });
        }
      }
    });
  }
}

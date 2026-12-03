import 'package:material_ui/material_ui.dart';

import '../core/db/database_helper.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class FinzyStore extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  bool _isLoading = true;
  String _defaultPaymentMode = 'UPI';
  String _userName = 'Shivam';

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  String get defaultPaymentMode => _defaultPaymentMode;
  String get userName => _userName;

  List<CategoryModel> get expenseCategories =>
      categories.where((c) => c.type == 'expense').toList();

  List<CategoryModel> get incomeCategories =>
      categories.where((c) => c.type == 'income').toList();

  Map<int, CategoryModel> get categoryById => {
        for (final cat in categories)
          if (cat.id != null) cat.id!: cat,
      };

  CategoryModel? categoryFor(int? categoryId) =>
      categoryId == null ? null : categoryById[categoryId];

  void setDefaultPaymentMode(String mode) {
    if (_defaultPaymentMode == mode) return;
    _defaultPaymentMode = mode;
    notifyListeners();
  }

  void setUserName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _userName == trimmed) return;
    _userName = trimmed;
    notifyListeners();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _db.getCategories(),
        _db.getTransactions(),
      ]);
      _categories = results[0] as List<CategoryModel>;
      _transactions = results[1] as List<TransactionModel>;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionModel txn) async {
    await _db.insertTransaction(txn);
    _transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel txn) async {
    await _db.updateTransaction(txn);
    _transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    _transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> addCategory(CategoryModel category) async {
    await _db.insertCategory(category);
    _categories = await _db.getCategories();
    notifyListeners();
  }

  Future<void> deleteCategory(int id) async {
    await _db.deleteCategory(id);
    final results = await Future.wait([
      _db.getCategories(),
      _db.getTransactions(),
    ]);
    _categories = results[0] as List<CategoryModel>;
    _transactions = results[1] as List<TransactionModel>;
    notifyListeners();
  }
}

class FinzyScope extends InheritedNotifier<FinzyStore> {
  const FinzyScope({
    super.key,
    required FinzyStore store,
    required super.child,
  }) : super(notifier: store);

  static FinzyStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FinzyScope>();
    assert(scope != null, 'No FinzyScope found in widget tree.');
    return scope!.notifier!;
  }
}

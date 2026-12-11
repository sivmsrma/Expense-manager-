import 'package:material_ui/material_ui.dart';

import '../core/db/daos/account_dao.dart';
import '../core/db/daos/budget_dao.dart';
import '../core/db/daos/category_dao.dart';
import '../core/db/daos/tag_dao.dart';
import '../core/db/daos/template_dao.dart';
import '../core/db/daos/transaction_dao.dart';
import '../core/services/notification_service.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/quick_template_model.dart';
import '../models/tag_model.dart';
import '../models/transaction_model.dart';

class BudgetProgress {
  final BudgetModel budget;
  final CategoryModel category;
  final double spent;

  const BudgetProgress({
    required this.budget,
    required this.category,
    required this.spent,
  });

  double get ratio =>
      budget.monthlyLimit <= 0 ? 0 : spent / budget.monthlyLimit;
  int get percentUsed => (ratio * 100).round();
  bool get isWarning => percentUsed >= budget.alertAtPercent;
  bool get isExceeded => spent > budget.monthlyLimit;
}

class FinanceStore extends ChangeNotifier {
  final CategoryDao _categoryDao = CategoryDao();
  final TransactionDao _transactionDao = TransactionDao();
  final AccountDao _accountDao = AccountDao();
  final BudgetDao _budgetDao = BudgetDao();
  final TagDao _tagDao = TagDao();
  final TemplateDao _templateDao = TemplateDao();

  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  List<AccountModel> _accounts = [];
  List<BudgetModel> _budgets = [];
  List<TagModel> _tags = [];
  List<QuickTemplateModel> _templates = [];

  Map<int, double> _currentMonthSpentByCat = {};
  Map<int, double> _accountDeltas = {};
  Map<int, double> _tagTotals = {};

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<AccountModel> get accounts => List.unmodifiable(_accounts);
  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  List<TagModel> get tags => List.unmodifiable(_tags);
  List<QuickTemplateModel> get templates => List.unmodifiable(_templates);
  Map<int, double> get currentMonthSpentByCategory =>
      Map.unmodifiable(_currentMonthSpentByCat);
  Map<int, double> get expenseTotalsByTag => Map.unmodifiable(_tagTotals);

  List<CategoryModel> get expenseCategories =>
      categories.where((c) => c.type == 'expense').toList();
  List<CategoryModel> get incomeCategories =>
      categories.where((c) => c.type == 'income').toList();

  Map<int, CategoryModel> get categoryById => {
        for (final cat in categories)
          if (cat.id != null) cat.id!: cat,
      };

  Map<int, AccountModel> get accountById => {
        for (final acc in accounts)
          if (acc.id != null) acc.id!: acc,
      };

  Map<int, TagModel> get tagById => {
        for (final tag in tags)
          if (tag.id != null) tag.id!: tag,
      };

  double get totalAccountInitialBalance =>
      accounts.fold<double>(0, (sum, a) => sum + a.initialBalance);

  AccountModel? defaultAccountForPaymentMode(String mode) {
    if (accounts.isEmpty) return null;
    final lower = mode.toLowerCase();
    final direct = accounts.where((a) => a.type == lower);
    if (direct.isNotEmpty) return direct.first;
    if (lower == 'upi') {
      final bank = accounts.where((a) => a.type == 'bank');
      if (bank.isNotEmpty) return bank.first;
    }
    return accounts.first;
  }

  double balanceForAccount(AccountModel account) {
    final delta = account.id == null ? 0.0 : (_accountDeltas[account.id!] ?? 0.0);
    return account.initialBalance + delta;
  }

  List<BudgetProgress> get budgetProgressList {
    final catMap = categoryById;
    final list = <BudgetProgress>[];
    for (final b in budgets) {
      final cat = catMap[b.categoryId];
      if (cat == null) continue;
      final spent = _currentMonthSpentByCat[b.categoryId] ?? 0;
      list.add(BudgetProgress(budget: b, category: cat, spent: spent));
    }
    list.sort((a, b) => b.ratio.compareTo(a.ratio));
    return list;
  }

  List<BudgetProgress> get warningBudgets =>
      budgetProgressList.where((b) => b.isWarning).toList();

  double get totalMonthlyBudgetLimit =>
      budgets.fold<double>(0, (sum, b) => sum + b.monthlyLimit);

  double get currentMonthTotalSpent {
    final now = DateTime.now();
    double sum = 0;
    for (final t in transactions) {
      if (t.type == 'expense' &&
          t.date.year == now.year &&
          t.date.month == now.month) {
        sum += t.amount;
      }
    }
    return sum;
  }

  /// Safe daily spending allowance for the remainder of the current month.
  /// Returns null when no budgets are configured.
  double? get safeToSpendToday {
    final totalLimit = totalMonthlyBudgetLimit;
    if (totalLimit <= 0) return null;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final remainingDays = (daysInMonth - now.day + 1).clamp(1, 31);
    final remainingBudget = totalLimit - currentMonthTotalSpent;
    return remainingBudget <= 0 ? 0 : remainingBudget / remainingDays;
  }

  Future<void> load() async {
    final now = DateTime.now();
    final results = await Future.wait([
      _categoryDao.getCategories(),
      _transactionDao.getAll(),
      _accountDao.getAll(),
      _budgetDao.getAll(),
      _tagDao.getAll(),
      _templateDao.getAll(),
      _transactionDao.getCategorySpentForMonth(now.year, now.month),
      _transactionDao.getNetDeltaByAccount(),
      _transactionDao.getExpenseTotalsByTag(),
    ]);

    _categories = results[0] as List<CategoryModel>;
    _transactions = results[1] as List<TransactionModel>;
    _accounts = results[2] as List<AccountModel>;
    _budgets = results[3] as List<BudgetModel>;
    _tags = results[4] as List<TagModel>;
    _templates = results[5] as List<QuickTemplateModel>;
    _currentMonthSpentByCat = results[6] as Map<int, double>;
    _accountDeltas = results[7] as Map<int, double>;
    _tagTotals = results[8] as Map<int, double>;
    notifyListeners();
  }

  Future<void> _refreshAggregates() async {
    final now = DateTime.now();
    final results = await Future.wait([
      _transactionDao.getAll(),
      _transactionDao.getCategorySpentForMonth(now.year, now.month),
      _transactionDao.getNetDeltaByAccount(),
      _transactionDao.getExpenseTotalsByTag(),
    ]);
    _transactions = results[0] as List<TransactionModel>;
    _currentMonthSpentByCat = results[1] as Map<int, double>;
    _accountDeltas = results[2] as Map<int, double>;
    _tagTotals = results[3] as Map<int, double>;
  }

  Future<void> addTransaction(TransactionModel txn) async {
    final id = await _transactionDao.insert(txn);
    await _refreshAggregates();
    final saved = txn.copyWith(id: id);
    if (saved.warrantyExpiry != null) {
      await NotificationService.instance.syncWarrantyReminder(saved);
    }
    await _checkBudgetThresholdAlert(saved);
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel txn) async {
    await _transactionDao.update(txn);
    await _refreshAggregates();
    if (txn.id != null) {
      await NotificationService.instance.syncWarrantyReminder(txn);
    }
    await _checkBudgetThresholdAlert(txn);
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _transactionDao.delete(id);
    await NotificationService.instance.cancelWarrantyReminder(id);
    await _refreshAggregates();
    notifyListeners();
  }

  Future<void> _checkBudgetThresholdAlert(TransactionModel txn) async {
    if (txn.type != 'expense' || txn.categoryId == null) return;
    final now = DateTime.now();
    if (txn.date.year != now.year || txn.date.month != now.month) return;

    final match = budgets.where((b) => b.categoryId == txn.categoryId);
    if (match.isEmpty) return;
    final budget = match.first;
    final spent = _currentMonthSpentByCat[txn.categoryId!] ?? 0;
    if (budget.monthlyLimit <= 0) return;

    final pct = ((spent / budget.monthlyLimit) * 100).round();
    if (pct >= budget.alertAtPercent) {
      final catName = categoryById[txn.categoryId!]?.name ?? 'Category';
      await NotificationService.instance.showBudgetAlert(
        categoryId: txn.categoryId!,
        categoryName: catName,
        percentUsed: pct,
        spent: spent,
        limit: budget.monthlyLimit,
      );
    }
  }

  Future<void> addCategory(CategoryModel category) async {
    await _categoryDao.insert(category);
    _categories = await _categoryDao.getCategories();
    notifyListeners();
  }

  Future<void> deleteCategory(int id) async {
    await _categoryDao.delete(id);
    _categories = await _categoryDao.getCategories();
    _budgets = await _budgetDao.getAll();
    await _refreshAggregates();
    notifyListeners();
  }

  Future<void> addAccount(AccountModel account) async {
    await _accountDao.insert(account);
    _accounts = await _accountDao.getAll();
    notifyListeners();
  }

  Future<void> updateAccount(AccountModel account) async {
    await _accountDao.update(account);
    _accounts = await _accountDao.getAll();
    notifyListeners();
  }

  Future<void> deleteAccount(int id) async {
    await _accountDao.delete(id);
    _accounts = await _accountDao.getAll();
    await _refreshAggregates();
    notifyListeners();
  }

  Future<void> applyModeOpeningBalances(
    Map<String, double> balancesByType,
  ) async {
    await _accountDao.upsertModeOpeningBalances(balancesByType);
    _accounts = await _accountDao.getAll();
    notifyListeners();
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    await _budgetDao.upsert(budget);
    _budgets = await _budgetDao.getAll();
    notifyListeners();
  }

  Future<void> deleteBudgetForCategory(int categoryId) async {
    await _budgetDao.deleteByCategory(categoryId);
    _budgets = await _budgetDao.getAll();
    notifyListeners();
  }

  Future<void> addTag(TagModel tag) async {
    await _tagDao.insert(tag);
    _tags = await _tagDao.getAll();
    notifyListeners();
  }

  Future<void> deleteTag(int id) async {
    await _tagDao.delete(id);
    _tags = await _tagDao.getAll();
    await _refreshAggregates();
    notifyListeners();
  }

  Future<void> addTemplate(QuickTemplateModel template) async {
    await _templateDao.insert(template);
    _templates = await _templateDao.getAll();
    notifyListeners();
  }

  Future<void> deleteTemplate(int id) async {
    await _templateDao.delete(id);
    _templates = await _templateDao.getAll();
    notifyListeners();
  }

  Future<void> logQuickTemplate(QuickTemplateModel template) {
    return addTransaction(
      TransactionModel(
        amount: template.amount,
        type: template.type,
        categoryId: template.categoryId,
        paymentMode: template.paymentMode,
        accountId: template.accountId,
        note: template.title,
        date: DateTime.now(),
        source: 'template',
      ),
    );
  }
}

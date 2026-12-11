import 'package:material_ui/material_ui.dart';

import '../core/db/database_helper.dart';
import '../core/services/notification_service.dart';
import '../core/services/profile_service.dart';
import '../models/category_model.dart';
import '../models/subscription_model.dart';
import '../models/transaction_model.dart';
import '../models/udhar_model.dart';
import '../models/user_profile.dart';

class FinzyStore extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<CategoryModel> _categories = [];
  List<TransactionModel> _transactions = [];
  List<UdharModel> _udharEntries = [];
  List<SubscriptionModel> _subscriptions = [];
  UserProfile _profile = const UserProfile(name: '');
  bool _isLoading = true;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<UdharModel> get udharEntries => List.unmodifiable(_udharEntries);
  List<SubscriptionModel> get subscriptions => List.unmodifiable(_subscriptions);
  UserProfile get profile => _profile;
  bool get isLoading => _isLoading;

  bool get isOnboarded => _profile.isOnboarded;
  String get userName => _profile.name.isEmpty ? 'Friend' : _profile.name;
  double get openingBalance => _profile.openingBalance;
  String get defaultPaymentMode => _profile.defaultPaymentMode;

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

  double get pendingUdharToReceive {
    double sum = 0;
    for (final u in udharEntries) {
      if (u.isPending && u.isGiven) sum += u.amount;
    }
    return sum;
  }

  double get pendingUdharToPay {
    double sum = 0;
    for (final u in udharEntries) {
      if (u.isPending && !u.isGiven) sum += u.amount;
    }
    return sum;
  }

  double get pendingUdharBalanceImpact {
    double impact = 0;
    for (final u in udharEntries) {
      if (!u.isPending || !u.affectBalance) continue;
      impact += u.isGiven ? -u.amount : u.amount;
    }
    return impact;
  }

  double get monthlySubscriptionSpend {
    double sum = 0;
    for (final sub in subscriptions) {
      if (sub.isActive) {
        sum += sub.monthlyEquivalent;
      }
    }
    return sum;
  }

  List<SubscriptionModel> get expiringSoonSubscriptions =>
      subscriptions.where((s) => s.isExpiringSoon()).toList();

  double computeAllTimeBalance() {
    double income = 0;
    double expense = 0;
    for (final txn in transactions) {
      if (txn.type == 'income') {
        income += txn.amount;
      } else {
        expense += txn.amount;
      }
    }
    return openingBalance + income - expense + pendingUdharBalanceImpact;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _db.getCategories(),
        _db.getTransactions(),
        _db.getUdharEntries(),
        _db.getSubscriptions(),
        ProfileService.loadProfile(),
      ]);
      _categories = results[0] as List<CategoryModel>;
      _transactions = results[1] as List<TransactionModel>;
      _udharEntries = results[2] as List<UdharModel>;
      _subscriptions = results[3] as List<SubscriptionModel>;
      _profile = results[4] as UserProfile;
      await NotificationService.instance.rescheduleAll(_subscriptions);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> completeOnboarding({
    required String name,
    required double openingBalance,
    required String defaultPaymentMode,
  }) async {
    _profile = UserProfile(
      name: name.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
      isOnboarded: true,
    );
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
  }) async {
    _profile = _profile.copyWith(
      name: name?.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
    );
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> setDefaultPaymentMode(String mode) =>
      updateProfile(defaultPaymentMode: mode);

  Future<void> setUserName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return Future.value();
    return updateProfile(name: trimmed);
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

  Future<void> addUdhar(UdharModel entry) async {
    await _db.insertUdhar(entry);
    _udharEntries = await _db.getUdharEntries();
    notifyListeners();
  }

  Future<void> updateUdhar(UdharModel entry) async {
    await _db.updateUdhar(entry);
    _udharEntries = await _db.getUdharEntries();
    notifyListeners();
  }

  Future<void> toggleSettleUdhar(UdharModel entry) async {
    final nowSettling = entry.isPending;
    final updated = entry.copyWith(
      status: nowSettling ? 'settled' : 'pending',
      settledAt: nowSettling ? DateTime.now() : null,
      clearSettledAt: !nowSettling,
    );
    await _db.updateUdhar(updated);
    _udharEntries = await _db.getUdharEntries();
    notifyListeners();
  }

  Future<void> deleteUdhar(int id) async {
    await _db.deleteUdhar(id);
    _udharEntries = await _db.getUdharEntries();
    notifyListeners();
  }

  Future<void> addSubscription(SubscriptionModel sub) async {
    if (sub.remindDaysBefore >= 0 && sub.isActive) {
      await NotificationService.instance.requestPermissions();
    }
    final insertedId = await _db.insertSubscription(sub);
    _subscriptions = await _db.getSubscriptions();
    final saved = sub.copyWith(id: insertedId);
    await NotificationService.instance.syncSubscriptionReminders(saved);
    notifyListeners();
  }

  Future<void> updateSubscription(SubscriptionModel sub) async {
    if (sub.remindDaysBefore >= 0 && sub.isActive) {
      await NotificationService.instance.requestPermissions();
    }
    await _db.updateSubscription(sub);
    _subscriptions = await _db.getSubscriptions();
    await NotificationService.instance.syncSubscriptionReminders(sub);
    notifyListeners();
  }

  Future<void> renewSubscription(
    SubscriptionModel sub, {
    bool logExpense = true,
  }) async {
    final nextExpiry = sub.computeNextExpiryDate();
    final updated = sub.copyWith(
      expiryDate: nextExpiry,
      status: 'active',
    );
    await _db.updateSubscription(updated);
    await NotificationService.instance.syncSubscriptionReminders(updated);

    if (logExpense) {
      final matchingCategory = expenseCategories.where(
        (c) =>
            c.iconKey == 'entertainment' ||
            c.iconKey == 'bills' ||
            c.iconKey == 'subscriptions',
      );
      final categoryId = matchingCategory.isNotEmpty
          ? matchingCategory.first.id
          : (expenseCategories.isNotEmpty ? expenseCategories.first.id : null);

      await _db.insertTransaction(
        TransactionModel(
          amount: sub.amount,
          type: 'expense',
          categoryId: categoryId,
          paymentMode: sub.paymentMode,
          merchantName: sub.name,
          note: '${sub.billingCycleLabel} subscription renewal',
          date: DateTime.now(),
        ),
      );
      _transactions = await _db.getTransactions();
    }

    _subscriptions = await _db.getSubscriptions();
    notifyListeners();
  }

  Future<void> deleteSubscription(int id) async {
    await _db.deleteSubscription(id);
    await NotificationService.instance.cancelSubscriptionReminders(id);
    _subscriptions = await _db.getSubscriptions();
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

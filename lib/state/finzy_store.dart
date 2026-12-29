import 'package:material_ui/material_ui.dart';

import '../core/services/device_customizer_service.dart';
import '../core/services/notification_service.dart';
import '../core/utils/formatters.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/goal_model.dart';
import '../models/quick_template_model.dart';
import '../models/subscription_model.dart';
import '../models/tag_model.dart';
import '../models/transaction_model.dart';
import '../models/udhar_model.dart';
import '../models/user_profile.dart';
import '../models/voucher_model.dart';
import 'finance_store.dart';
import 'planning_store.dart';
import 'profile_store.dart';

export 'finance_store.dart';
export 'planning_store.dart';
export 'profile_store.dart';

/// Lightweight coordinator combining the 3 focused stores so screens can
/// either listen globally or subscribe selectively to Profile / Finance / Planning.
class FinzyStore extends ChangeNotifier {
  final ProfileStore profileStore;
  final FinanceStore financeStore;
  final PlanningStore planningStore;

  bool _isLoading = true;

  FinzyStore({
    ProfileStore? profileStore,
    FinanceStore? financeStore,
    PlanningStore? planningStore,
  }) : profileStore = profileStore ?? ProfileStore(),
       financeStore = financeStore ?? FinanceStore(),
       planningStore = planningStore ?? PlanningStore() {
    this.profileStore.addListener(notifyListeners);
    this.financeStore.addListener(notifyListeners);
    this.planningStore.addListener(notifyListeners);
  }

  @override
  void dispose() {
    profileStore.removeListener(notifyListeners);
    financeStore.removeListener(notifyListeners);
    planningStore.removeListener(notifyListeners);
    profileStore.dispose();
    financeStore.dispose();
    planningStore.dispose();
    super.dispose();
  }

  bool get isLoading => _isLoading;

  // Profile delegates
  UserProfile get profile => profileStore.profile;
  bool get isOnboarded => profileStore.isOnboarded;
  String get userName => profileStore.userName;
  double get openingBalance => effectiveOpeningBalance;
  String get defaultPaymentMode => profileStore.defaultPaymentMode;

  double get effectiveOpeningBalance {
    final accountTotal = financeStore.totalAccountInitialBalance;
    if (accountTotal > 0) return accountTotal;
    return profileStore.openingBalance;
  }

  // Finance delegates
  List<CategoryModel> get categories => financeStore.categories;
  List<CategoryModel> get expenseCategories => financeStore.expenseCategories;
  List<CategoryModel> get incomeCategories => financeStore.incomeCategories;
  Map<int, CategoryModel> get categoryById => financeStore.categoryById;
  List<TransactionModel> get transactions => financeStore.transactions;
  List<AccountModel> get accounts => financeStore.accounts;
  Map<int, AccountModel> get accountById => financeStore.accountById;
  List<BudgetModel> get budgets => financeStore.budgets;
  List<BudgetProgress> get budgetProgressList => financeStore.budgetProgressList;
  List<TagModel> get tags => financeStore.tags;
  Map<int, TagModel> get tagById => financeStore.tagById;
  List<QuickTemplateModel> get templates => financeStore.templates;

  // Planning delegates
  List<UdharModel> get udharEntries => planningStore.udharEntries;
  List<SubscriptionModel> get subscriptions => planningStore.subscriptions;
  List<GoalModel> get goals => planningStore.goals;
  List<VoucherModel> get vouchers => planningStore.vouchers;
  List<VoucherModel> get activeVouchers => planningStore.activeVouchers;
  List<VoucherModel> get expiringSoonVouchers =>
      planningStore.expiringSoonVouchers;
  double get activeVoucherTotalValue => planningStore.activeVoucherTotalValue;
  double get pendingUdharToReceive => planningStore.pendingUdharToReceive;
  double get pendingUdharToPay => planningStore.pendingUdharToPay;
  double get pendingUdharBalanceImpact => planningStore.pendingUdharBalanceImpact;
  double get monthlySubscriptionSpend => planningStore.monthlySubscriptionSpend;
  List<SubscriptionModel> get expiringSoonSubscriptions =>
      planningStore.expiringSoonSubscriptions;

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
    return effectiveOpeningBalance + income - expense + pendingUdharBalanceImpact;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.wait([
        profileStore.load(),
        financeStore.load(),
        planningStore.load(),
      ]);
      await NotificationService.instance.rescheduleAll(
        planningStore.subscriptions,
        transactions: financeStore.transactions,
        vouchers: planningStore.vouchers,
      );
      await syncNativeWidgetSummary();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncNativeWidgetSummary() async {
    final now = DateTime.now();
    var todaySpent = 0.0;
    for (final t in transactions) {
      if (t.type == 'expense' &&
          t.date.year == now.year &&
          t.date.month == now.month &&
          t.date.day == now.day) {
        todaySpent += t.amount;
      }
    }
    final safe = financeStore.safeToSpendToday;
    await DeviceCustomizerService.syncNativePrefs(
      profileStore.s24Config,
      balanceText: CurrencyFormatter.format(computeAllTimeBalance()),
      todaySpentText: CurrencyFormatter.format(todaySpent),
      safeSpendText: safe == null ? null : CurrencyFormatter.format(safe),
    );
  }

  // Convenience proxies for tests & screens
  Future<void> completeOnboarding({
    required String name,
    double openingBalance = 0,
    Map<String, double>? openingBalancesByMode,
    required String defaultPaymentMode,
  }) async {
    var effectiveTotal = openingBalance;
    if (openingBalancesByMode != null && openingBalancesByMode.isNotEmpty) {
      effectiveTotal = openingBalancesByMode.values.fold<double>(
        0,
        (sum, val) => sum + val,
      );
      await financeStore.applyModeOpeningBalances(openingBalancesByMode);
    }
    await profileStore.completeOnboarding(
      name: name,
      openingBalance: effectiveTotal,
      defaultPaymentMode: defaultPaymentMode,
    );
  }

  Future<void> updateMultiModeOpeningBalances({
    String? name,
    required Map<String, double> balancesByType,
  }) async {
    final total = balancesByType.values.fold<double>(0, (s, v) => s + v);
    await financeStore.applyModeOpeningBalances(balancesByType);
    await profileStore.updateProfile(name: name, openingBalance: total);
  }

  Future<void> syncOpeningBalanceFromWallets() async {
    await profileStore.updateProfile(
      openingBalance: financeStore.totalAccountInitialBalance,
    );
  }

  Future<void> updateProfile({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
    String? themeKey,
  }) => profileStore.updateProfile(
        name: name,
        openingBalance: openingBalance,
        defaultPaymentMode: defaultPaymentMode,
        themeKey: themeKey,
      );

  Future<void> setDefaultPaymentMode(String mode) =>
      profileStore.updateProfile(defaultPaymentMode: mode);

  Future<void> addTransaction(TransactionModel txn) async {
    await financeStore.addTransaction(txn);
    await syncNativeWidgetSummary();
  }

  Future<void> updateTransaction(TransactionModel txn) async {
    await financeStore.updateTransaction(txn);
    await syncNativeWidgetSummary();
  }

  Future<void> deleteTransaction(int id) async {
    await financeStore.deleteTransaction(id);
    await syncNativeWidgetSummary();
  }
  Future<void> addCategory(CategoryModel cat) => financeStore.addCategory(cat);
  Future<void> deleteCategory(int id) => financeStore.deleteCategory(id);
  Future<void> addUdhar(UdharModel entry) => planningStore.addUdhar(entry);
  Future<void> updateUdhar(UdharModel entry) =>
      planningStore.updateUdhar(entry);
  Future<void> toggleSettleUdhar(UdharModel entry) =>
      planningStore.toggleSettleUdhar(entry);
  Future<void> deleteUdhar(int id) => planningStore.deleteUdhar(id);
  Future<void> addSubscription(SubscriptionModel sub) =>
      planningStore.addSubscription(sub);
  Future<void> updateSubscription(SubscriptionModel sub) =>
      planningStore.updateSubscription(sub);
  Future<void> deleteSubscription(int id) =>
      planningStore.deleteSubscription(id);
  Future<void> addVoucher(VoucherModel voucher) =>
      planningStore.addVoucher(voucher);
  Future<void> updateVoucher(VoucherModel voucher) =>
      planningStore.updateVoucher(voucher);
  Future<void> toggleRedeemVoucher(VoucherModel voucher) =>
      planningStore.toggleRedeemVoucher(voucher);
  Future<void> deleteVoucher(int id) => planningStore.deleteVoucher(id);

  Future<void> renewSubscription(
    SubscriptionModel sub, {
    bool logExpense = true,
  }) async {
    await planningStore.markSubscriptionRenewed(sub);
    if (logExpense) {
      final matching = expenseCategories.where(
        (c) =>
            c.iconKey == 'entertainment' ||
            c.iconKey == 'bills' ||
            c.iconKey == 'subscriptions',
      );
      final categoryId = matching.isNotEmpty
          ? matching.first.id
          : (expenseCategories.isNotEmpty ? expenseCategories.first.id : null);

      await financeStore.addTransaction(
        TransactionModel(
          amount: sub.amount,
          type: 'expense',
          categoryId: categoryId,
          paymentMode: sub.paymentMode,
          merchantName: sub.name,
          note: '${sub.billingCycleLabel} ${sub.entryKindLabel.toLowerCase()} renewal',
          date: DateTime.now(),
        ),
      );
    }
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

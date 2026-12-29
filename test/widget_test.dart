import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finzy/core/services/notification_service.dart';
import 'package:finzy/core/services/pin_lock_service.dart';
import 'package:finzy/core/utils/formatters.dart';
import 'package:finzy/main.dart';
import 'package:finzy/models/account_model.dart';
import 'package:finzy/models/budget_model.dart';
import 'package:finzy/models/category_model.dart';
import 'package:finzy/models/goal_model.dart';
import 'package:finzy/models/quick_template_model.dart';
import 'package:finzy/models/s24_studio_config.dart';
import 'package:finzy/models/security_event_model.dart';
import 'package:finzy/models/subscription_model.dart';
import 'package:finzy/models/tag_model.dart';
import 'package:finzy/models/transaction_model.dart';
import 'package:finzy/models/udhar_model.dart';
import 'package:finzy/models/user_profile.dart';
import 'package:finzy/models/voucher_model.dart';
import 'package:finzy/screens/add_transaction_sheet.dart';
import 'package:finzy/state/finzy_store.dart';

class InMemoryProfileStore extends ProfileStore {
  InMemoryProfileStore([UserProfile? initial]) {
    setProfileForTest(
      initial ??
          const UserProfile(
            name: 'Aarav',
            openingBalance: 10000,
            defaultPaymentMode: 'UPI',
            isOnboarded: true,
          ),
    );
  }

  @override
  Future<void> load() async => notifyListeners();

  @override
  Future<void> completeOnboarding({
    required String name,
    required double openingBalance,
    required String defaultPaymentMode,
  }) async {
    setProfileForTest(
      UserProfile(
        name: name.trim(),
        openingBalance: openingBalance,
        defaultPaymentMode: defaultPaymentMode,
        isOnboarded: true,
        themeKey: themeKey,
      ),
    );
  }

  @override
  Future<void> updateProfile({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
    String? themeKey,
  }) async {
    setProfileForTest(
      profile.copyWith(
        name: name?.trim(),
        openingBalance: openingBalance,
        defaultPaymentMode: defaultPaymentMode,
        themeKey: themeKey,
      ),
    );
  }

  @override
  Future<void> updateS24Config(
    S24StudioConfig next, {
    String? balanceText,
    String? todaySpentText,
    String? safeSpendText,
  }) async {
    notifyListeners();
  }

  @override
  Future<void> recordSecurityEvent(SecurityEventModel event) async {
    notifyListeners();
  }
}

class InMemoryFinanceStore extends FinanceStore {
  final List<CategoryModel> _cats;
  final List<TransactionModel> _txns;
  final List<AccountModel> _accounts;
  final List<BudgetModel> _budgets;
  final List<TagModel> _tags;
  final List<QuickTemplateModel> _templates;
  int _nextId = 100;

  InMemoryFinanceStore({
    List<CategoryModel>? categories,
    List<TransactionModel>? transactions,
    List<AccountModel>? accounts,
    List<BudgetModel>? budgets,
  }) : _cats = List.of(categories ?? _defaultCategories()),
       _txns = List.of(transactions ?? _defaultTransactions()),
       _accounts = List.of(accounts ?? _defaultAccounts()),
       _budgets = List.of(budgets ?? []),
       _tags = [],
       _templates = [];

  static List<CategoryModel> _defaultCategories() => [
    CategoryModel(
      id: 1,
      name: 'Food & Dining',
      type: 'expense',
      iconKey: 'food',
      colorHex: 0xFFFF6B6B,
      isDefault: true,
    ),
    CategoryModel(
      id: 2,
      name: 'Travel & Fuel',
      type: 'expense',
      iconKey: 'travel',
      colorHex: 0xFF42A5F5,
      isDefault: true,
    ),
    CategoryModel(
      id: 3,
      name: 'Salary',
      type: 'income',
      iconKey: 'salary',
      colorHex: 0xFF2ECC71,
      isDefault: true,
    ),
  ];

  static List<AccountModel> _defaultAccounts() => const [
    AccountModel(
      id: 1,
      name: 'Bank Account',
      type: 'bank',
      initialBalance: 0,
      colorHex: 0xFF42A5F5,
      iconKey: 'bank',
      isDefault: true,
    ),
    AccountModel(
      id: 2,
      name: 'Cash in Hand',
      type: 'cash',
      initialBalance: 0,
      colorHex: 0xFF2ECC71,
      iconKey: 'cash',
      isDefault: true,
    ),
  ];

  static List<TransactionModel> _defaultTransactions() {
    final now = DateTime.now();
    return [
      TransactionModel(
        id: 1,
        amount: 50000,
        type: 'income',
        categoryId: 3,
        paymentMode: 'Bank',
        accountId: 1,
        note: 'Monthly salary',
        date: now,
      ),
      TransactionModel(
        id: 2,
        amount: 1250,
        type: 'expense',
        categoryId: 1,
        paymentMode: 'UPI',
        accountId: 1,
        paymentApp: 'GPay',
        merchantName: 'Zomato',
        note: 'Dinner',
        date: now,
      ),
    ];
  }

  @override
  List<CategoryModel> get categories => List.unmodifiable(_cats);
  @override
  List<TransactionModel> get transactions => List.unmodifiable(_txns);
  @override
  List<AccountModel> get accounts => List.unmodifiable(_accounts);
  @override
  List<BudgetModel> get budgets => List.unmodifiable(_budgets);
  @override
  List<TagModel> get tags => List.unmodifiable(_tags);
  @override
  List<QuickTemplateModel> get templates => List.unmodifiable(_templates);

  @override
  Map<int, double> get currentMonthSpentByCategory {
    final now = DateTime.now();
    final map = <int, double>{};
    for (final t in _txns) {
      if (t.type == 'expense' &&
          t.categoryId != null &&
          t.date.year == now.year &&
          t.date.month == now.month) {
        map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount;
      }
    }
    return map;
  }

  @override
  Future<void> load() async => notifyListeners();

  @override
  Future<void> addTransaction(TransactionModel txn) async {
    _txns.insert(0, txn.copyWith(id: txn.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> updateTransaction(TransactionModel txn) async {
    final idx = _txns.indexWhere((t) => t.id == txn.id);
    if (idx != -1) {
      _txns[idx] = txn;
      notifyListeners();
    }
  }

  @override
  Future<void> deleteTransaction(int id) async {
    _txns.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    _budgets.removeWhere((b) => b.categoryId == budget.categoryId);
    _budgets.add(budget.copyWith(id: budget.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> addCategory(CategoryModel category) async {
    _cats.add(
      CategoryModel(
        id: _nextId++,
        name: category.name,
        type: category.type,
        iconKey: category.iconKey,
        colorHex: category.colorHex,
        isDefault: category.isDefault,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> deleteCategory(int id) async {
    _cats.removeWhere((c) => c.id == id && !c.isDefault);
    notifyListeners();
  }

  @override
  Future<void> applyModeOpeningBalances(
    Map<String, double> balancesByType,
  ) async {
    for (final entry in balancesByType.entries) {
      final idx = _accounts.indexWhere((a) => a.type == entry.key);
      if (idx != -1) {
        _accounts[idx] = _accounts[idx].copyWith(initialBalance: entry.value);
      } else {
        _accounts.add(
          AccountModel(
            id: _nextId++,
            name: entry.key.toUpperCase(),
            type: entry.key,
            initialBalance: entry.value,
            colorHex: 0xFF42A5F5,
            iconKey: entry.key,
            isDefault: true,
          ),
        );
      }
    }
    notifyListeners();
  }
}

class InMemoryPlanningStore extends PlanningStore {
  final List<UdharModel> _udhars = [];
  final List<SubscriptionModel> _subs = [];
  final List<GoalModel> _goals = [];
  final List<VoucherModel> _vouchers = [];
  int _nextId = 100;

  @override
  List<UdharModel> get udharEntries => List.unmodifiable(_udhars);
  @override
  List<SubscriptionModel> get subscriptions => List.unmodifiable(_subs);
  @override
  List<GoalModel> get goals => List.unmodifiable(_goals);
  @override
  List<VoucherModel> get vouchers => List.unmodifiable(_vouchers);

  @override
  Future<void> load() async => notifyListeners();

  @override
  Future<void> addUdhar(UdharModel entry) async {
    _udhars.insert(0, entry.copyWith(id: entry.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> updateUdhar(UdharModel entry) async {
    final idx = _udhars.indexWhere((u) => u.id == entry.id);
    if (idx != -1) {
      _udhars[idx] = entry;
      notifyListeners();
    }
  }

  @override
  Future<void> toggleSettleUdhar(UdharModel entry) async {
    final settling = entry.isPending;
    await updateUdhar(
      entry.copyWith(
        status: settling ? 'settled' : 'pending',
        settledAt: settling ? DateTime.now() : null,
        clearSettledAt: !settling,
      ),
    );
  }

  @override
  Future<void> deleteUdhar(int id) async {
    _udhars.removeWhere((u) => u.id == id);
    notifyListeners();
  }

  @override
  Future<void> addSubscription(SubscriptionModel sub) async {
    _subs.add(sub.copyWith(id: sub.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> updateSubscription(SubscriptionModel sub) async {
    final idx = _subs.indexWhere((s) => s.id == sub.id);
    if (idx != -1) {
      _subs[idx] = sub;
      notifyListeners();
    }
  }

  @override
  Future<SubscriptionModel> markSubscriptionRenewed(SubscriptionModel sub) async {
    final updated = sub.copyWith(
      expiryDate: sub.computeNextExpiryDate(),
      status: 'active',
    );
    await updateSubscription(updated);
    return updated;
  }

  @override
  Future<void> deleteSubscription(int id) async {
    _subs.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  @override
  Future<void> addGoal(GoalModel goal) async {
    _goals.add(goal.copyWith(id: goal.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> contributeToGoal(GoalModel goal, double amount) async {
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx != -1) {
      final newSaved = goal.savedAmount + amount;
      _goals[idx] = goal.copyWith(
        savedAmount: newSaved,
        status: newSaved >= goal.targetAmount ? 'completed' : 'active',
      );
      notifyListeners();
    }
  }

  @override
  Future<void> addVoucher(VoucherModel voucher) async {
    _vouchers.add(voucher.copyWith(id: voucher.id ?? _nextId++));
    notifyListeners();
  }

  @override
  Future<void> updateVoucher(VoucherModel voucher) async {
    final idx = _vouchers.indexWhere((v) => v.id == voucher.id);
    if (idx != -1) {
      _vouchers[idx] = voucher;
      notifyListeners();
    }
  }

  @override
  Future<void> toggleRedeemVoucher(VoucherModel voucher) async {
    await updateVoucher(
      voucher.copyWith(status: voucher.isRedeemed ? 'active' : 'redeemed'),
    );
  }

  @override
  Future<void> deleteVoucher(int id) async {
    _vouchers.removeWhere((v) => v.id == id);
    notifyListeners();
  }
}

class InMemoryFinzyStore extends FinzyStore {
  InMemoryFinzyStore({
    UserProfile? profile,
    List<TransactionModel>? transactions,
  }) : super(
         profileStore: InMemoryProfileStore(profile),
         financeStore: InMemoryFinanceStore(transactions: transactions),
         planningStore: InMemoryPlanningStore(),
       );

  @override
  bool get isLoading => false;

  @override
  Future<void> loadAll() async => notifyListeners();
}

void main() {
  group('CurrencyFormatter & PIN Lock', () {
    test('formats en_IN currency accurately', () {
      expect(CurrencyFormatter.format(125000), '₹1,25,000');
      expect(CurrencyFormatter.format(1250.5), '₹1,250.50');
      expect(CurrencyFormatter.format(-500), '-₹500');
      expect(CurrencyFormatter.formatCompact(150000), '₹1.5L');
    });

    test('hashes and verifies 4-digit PIN', () {
      final hash = PinLockService.hashPin('2468');
      expect(PinLockService.verifyPin('2468', hash), true);
      expect(PinLockService.verifyPin('1111', hash), false);
    });

    test('serializes S24StudioConfig & SecurityEventModel accurately', () {
      const cfg = S24StudioConfig(
        wallpaperMode: 'video',
        chargingStyle: 'cyber',
        clockFaceStyle: 'analog_minimal',
        activeIconKey: 'emerald',
        intruderSelfieEnabled: true,
        failedPinThreshold: 5,
      );
      final restored = S24StudioConfig.fromJson(cfg.toJson());
      expect(restored.wallpaperMode, 'video');
      expect(restored.chargingStyle, 'cyber');
      expect(restored.clockFaceStyle, 'analog_minimal');
      expect(restored.activeIconKey, 'emerald');
      expect(restored.intruderSelfieEnabled, true);
      expect(restored.failedPinThreshold, 5);

      final sec = SecurityEventModel(source: 'app_lock', attemptCount: 5);
      expect(SecurityEventModel.fromMap(sec.toMap()).sourceLabel, 'Finzy App Lock');
    });
  });

  group('Budgets, Goals, Lending & Subscriptions', () {
    test('Lending balance adjustment & settle', () async {
      final store = InMemoryFinzyStore(
        transactions: [],
        profile: const UserProfile(
          name: 'Rohan',
          openingBalance: 10000,
          isOnboarded: true,
        ),
      );
      await store.addUdhar(
        UdharModel(
          personName: 'Aman',
          amount: 1500,
          type: 'given',
          date: DateTime.now(),
        ),
      );
      expect(store.computeAllTimeBalance(), 8500);
      await store.toggleSettleUdhar(store.udharEntries.first);
      expect(store.computeAllTimeBalance(), 10000);
    });

    test('Monthly budgets, Safe to Spend, Goals & Subscriptions', () async {
      final store = InMemoryFinzyStore(transactions: []);
      await store.financeStore.upsertBudget(
        const BudgetModel(categoryId: 1, monthlyLimit: 5000),
      );
      await store.addTransaction(
        TransactionModel(
          amount: 4200,
          type: 'expense',
          categoryId: 1,
          paymentMode: 'UPI',
          date: DateTime.now(),
        ),
      );
      expect(store.financeStore.warningBudgets.length, 1);
      expect(store.financeStore.safeToSpendToday, isNotNull);

      await store.planningStore.addGoal(
        const GoalModel(
          name: 'New Phone',
          targetAmount: 10000,
          colorHex: 0xFF9B51E0,
        ),
      );
      await store.planningStore.contributeToGoal(store.goals.first, 4000);
      expect(store.goals.first.savedAmount, 4000);

      final jan31 = DateTime(2026, 1, 31);
      final sub = SubscriptionModel(
        name: 'Netflix',
        serviceKey: 'netflix',
        colorHex: 0xFFE50914,
        amount: 600,
        billingCycle: 'monthly',
        startDate: jan31,
        expiryDate: jan31,
      );
      await store.addSubscription(sub);
      await store.renewSubscription(store.subscriptions.first, logExpense: true);
      expect(store.subscriptions.first.expiryDate, DateTime(2026, 2, 28));
      expect(store.transactions.length, 2);
    });

    test('Vouchers 3-day expiry alerts & max 2 per day topic cap', () {
      final now = DateTime(2026, 12, 11, 8, 0);
      final vouchers = [
        VoucherModel(
          id: 1,
          brand: 'Amazon',
          title: 'Gift Card',
          code: 'AMZ500',
          valueAmount: 500,
          expiryDate: DateTime(2026, 12, 14),
          colorHex: 0xFFFF6B6B,
        ),
        VoucherModel(
          id: 2,
          brand: 'Swiggy',
          title: 'Flat ₹150 Off',
          code: 'SWG150',
          valueAmount: 150,
          expiryDate: DateTime(2026, 12, 14),
          colorHex: 0xFFFFA726,
        ),
      ];

      final plan = NotificationService.buildVoucherReminderPlan(vouchers, now);
      // Alerts must cover Dec 11, 12, 13, 14 (4 days * max 2/day = 8 total)
      expect(plan.length, 8);
      final perDay = <String, int>{};
      for (final item in plan) {
        final key =
            '${item.scheduledAt.year}-${item.scheduledAt.month}-${item.scheduledAt.day}';
        perDay[key] = (perDay[key] ?? 0) + 1;
      }
      for (final count in perDay.values) {
        expect(count, lessThanOrEqualTo(2));
      }
    });
  });

  group('Finzy Modular UI Navigation', () {
    testWidgets('onboarding -> Home -> Lending -> Budgets -> Goals -> Settings', (
      WidgetTester tester,
    ) async {
      final store = InMemoryFinzyStore(
        transactions: [],
        profile: const UserProfile(name: '', isOnboarded: false),
      );
      await tester.pumpWidget(FinzyApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Finzy'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your name (e.g. Rohan)'),
        'Kabir',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Cash in Hand'),
        '5000',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Bank Account'),
        '10000',
      );
      await tester.tap(find.text('Start Tracking'));
      await tester.pumpAndSettle();

      expect(find.text('Hello, Kabir'), findsOneWidget);
      expect(find.text('₹15,000'), findsOneWidget);

      await tester.tap(find.text('Lending'));
      await tester.pumpAndSettle();
      expect(find.text('Lending & Borrowing'), findsOneWidget);

      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Analytics & Insights'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings & Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Profile'), findsOneWidget);
      expect(find.text('Monthly Budgets'), findsOneWidget);
      expect(find.text('Savings Goals'), findsOneWidget);
      expect(find.text('Gradient Theme'), findsOneWidget);
    });

    testWidgets('AddTransactionSheet pre-fills initial automation props', (
      WidgetTester tester,
    ) async {
      final store = InMemoryFinzyStore();
      await tester.pumpWidget(
        FinzyScope(
          store: store,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAddTransactionSheet(
                    context,
                    initialAmount: 349,
                    initialMerchant: 'Uber',
                    initialApp: 'GPay',
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('349'), findsOneWidget);
      expect(find.text('Uber'), findsWidgets);
      expect(find.text('GPay'), findsOneWidget);
    });
  });
}

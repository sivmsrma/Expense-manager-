import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finzy/core/utils/formatters.dart';
import 'package:finzy/main.dart';
import 'package:finzy/models/category_model.dart';
import 'package:finzy/models/subscription_model.dart';
import 'package:finzy/models/transaction_model.dart';
import 'package:finzy/models/udhar_model.dart';
import 'package:finzy/models/user_profile.dart';
import 'package:finzy/screens/add_transaction_sheet.dart';
import 'package:finzy/state/finzy_store.dart';

class InMemoryFinzyStore extends FinzyStore {
  final List<CategoryModel> _cats;
  final List<TransactionModel> _txns;
  final List<UdharModel> _udhars;
  final List<SubscriptionModel> _subs;
  UserProfile _memProfile;
  int _nextCatId = 100;
  int _nextTxnId = 100;
  int _nextUdharId = 100;
  int _nextSubId = 100;

  InMemoryFinzyStore({
    List<CategoryModel>? categories,
    List<TransactionModel>? transactions,
    List<UdharModel>? udhars,
    List<SubscriptionModel>? subscriptions,
    UserProfile? profile,
  }) : _cats = List.of(categories ?? _defaultCategories()),
       _txns = List.of(transactions ?? _defaultTransactions()),
       _udhars = List.of(udhars ?? []),
       _subs = List.of(subscriptions ?? []),
       _memProfile =
           profile ??
           const UserProfile(
             name: 'Aarav',
             openingBalance: 10000,
             defaultPaymentMode: 'UPI',
             isOnboarded: true,
           );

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

  static List<TransactionModel> _defaultTransactions() {
    final now = DateTime.now();
    return [
      TransactionModel(
        id: 1,
        amount: 50000,
        type: 'income',
        categoryId: 3,
        paymentMode: 'Bank',
        note: 'Monthly salary',
        date: now,
      ),
      TransactionModel(
        id: 2,
        amount: 1250,
        type: 'expense',
        categoryId: 1,
        paymentMode: 'UPI',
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
  List<UdharModel> get udharEntries => List.unmodifiable(_udhars);

  @override
  List<SubscriptionModel> get subscriptions => List.unmodifiable(_subs);

  @override
  UserProfile get profile => _memProfile;

  @override
  bool get isLoading => false;

  @override
  Future<void> loadAll() async => notifyListeners();

  @override
  Future<void> completeOnboarding({
    required String name,
    required double openingBalance,
    required String defaultPaymentMode,
  }) async {
    _memProfile = UserProfile(
      name: name.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
      isOnboarded: true,
    );
    notifyListeners();
  }

  @override
  Future<void> updateProfile({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
  }) async {
    _memProfile = _memProfile.copyWith(
      name: name?.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
    );
    notifyListeners();
  }

  @override
  Future<void> addTransaction(TransactionModel txn) async {
    _txns.insert(
      0,
      TransactionModel(
        id: txn.id ?? _nextTxnId++,
        amount: txn.amount,
        type: txn.type,
        categoryId: txn.categoryId,
        paymentMode: txn.paymentMode,
        paymentApp: txn.paymentApp,
        merchantName: txn.merchantName,
        note: txn.note,
        date: txn.date,
        source: txn.source,
        status: txn.status,
        dedupHash: txn.dedupHash,
      ),
    );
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
  Future<void> addCategory(CategoryModel category) async {
    _cats.add(
      CategoryModel(
        id: _nextCatId++,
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
  Future<void> addUdhar(UdharModel entry) async {
    _udhars.insert(0, entry.copyWith(id: entry.id ?? _nextUdharId++));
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
    _subs.add(sub.copyWith(id: sub.id ?? _nextSubId++));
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
  Future<void> renewSubscription(
    SubscriptionModel sub, {
    bool logExpense = true,
  }) async {
    final updated = sub.copyWith(
      expiryDate: sub.computeNextExpiryDate(),
      status: 'active',
    );
    await updateSubscription(updated);
    if (logExpense) {
      await addTransaction(
        TransactionModel(
          amount: sub.amount,
          type: 'expense',
          categoryId: expenseCategories.first.id,
          paymentMode: sub.paymentMode,
          merchantName: sub.name,
          date: DateTime.now(),
        ),
      );
    }
  }

  @override
  Future<void> deleteSubscription(int id) async {
    _subs.removeWhere((s) => s.id == id);
    notifyListeners();
  }
}

void main() {
  group('CurrencyFormatter (en_IN)', () {
    test('formats whole and fractional rupee amounts accurately', () {
      expect(CurrencyFormatter.format(125000), '₹1,25,000');
      expect(CurrencyFormatter.format(1250.5), '₹1,250.50');
      expect(CurrencyFormatter.format(-500), '-₹500');
      expect(CurrencyFormatter.formatCompact(150000), '₹1.5L');
    });
  });

  group('Model serialization & Udhar balance math', () {
    test('TransactionModel preserves manual and future automation fields', () {
      final now = DateTime(2026, 12, 3, 10, 30);
      final txn = TransactionModel(
        id: 7,
        amount: 420.5,
        type: 'expense',
        categoryId: 1,
        paymentMode: 'UPI',
        paymentApp: 'PhonePe',
        merchantName: 'Swiggy',
        note: 'Lunch',
        date: now,
        source: 'auto_notif',
        status: 'pending_review',
        dedupHash: 'abc123',
      );

      final roundTrip = TransactionModel.fromMap(txn.toMap());
      expect(roundTrip.id, 7);
      expect(roundTrip.amount, 420.5);
      expect(roundTrip.paymentApp, 'PhonePe');
      expect(roundTrip.merchantName, 'Swiggy');
      expect(roundTrip.source, 'auto_notif');
      expect(roundTrip.status, 'pending_review');
      expect(roundTrip.dedupHash, 'abc123');
    });

    test('UdharModel serialization & balance adjustment on settle', () async {
      final store = InMemoryFinzyStore(
        transactions: [],
        profile: const UserProfile(
          name: 'Rohan',
          openingBalance: 10000,
          isOnboarded: true,
        ),
      );
      expect(store.computeAllTimeBalance(), 10000);

      final udhar = UdharModel(
        personName: 'Aman',
        amount: 1500,
        type: 'given',
        note: 'Dinner split',
        date: DateTime.now(),
        affectBalance: true,
      );
      final roundTrip = UdharModel.fromMap(udhar.toMap());
      expect(roundTrip.personName, 'Aman');
      expect(roundTrip.affectBalance, true);

      await store.addUdhar(udhar);
      expect(store.pendingUdharToReceive, 1500);
      expect(store.computeAllTimeBalance(), 8500);

      await store.toggleSettleUdhar(store.udharEntries.first);
      expect(store.pendingUdharToReceive, 0);
      expect(store.computeAllTimeBalance(), 10000);
    });

    test('SubscriptionModel cycle math, monthly spend & renewal', () async {
      final jan31 = DateTime(2026, 1, 31);
      final sub = SubscriptionModel(
        name: 'Netflix',
        serviceKey: 'netflix',
        colorHex: 0xFFE50914,
        amount: 600,
        billingCycle: 'monthly',
        startDate: jan31,
        expiryDate: jan31,
        remindDaysBefore: 3,
      );

      final roundTrip = SubscriptionModel.fromMap(sub.toMap());
      expect(roundTrip.name, 'Netflix');
      expect(roundTrip.monthlyEquivalent, 600);
      expect(sub.computeNextExpiryDate(), DateTime(2026, 2, 28));

      final annual = sub.copyWith(amount: 1200, billingCycle: 'yearly');
      expect(annual.monthlyEquivalent, 100);

      final store = InMemoryFinzyStore(transactions: []);
      await store.addSubscription(sub);
      expect(store.monthlySubscriptionSpend, 600);
      await store.renewSubscription(store.subscriptions.first, logExpense: true);
      expect(store.transactions.length, 1);
      expect(store.subscriptions.first.expiryDate, DateTime(2026, 2, 28));
    });
  });

  group('Finzy UI & Onboarding', () {
    testWidgets('shows onboarding first when user profile is not created', (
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
        find.widgetWithText(TextField, '0'),
        '15000',
      );
      await tester.tap(find.text('Start Tracking'));
      await tester.pumpAndSettle();

      expect(find.text('Hello, Kabir'), findsOneWidget);
      expect(find.text('₹15,000'), findsOneWidget);
    });

    testWidgets('navigates across Home, History, Udhar, Analytics & Settings', (
      WidgetTester tester,
    ) async {
      final store = InMemoryFinzyStore();
      await tester.pumpWidget(FinzyApp(store: store));
      await tester.pumpAndSettle();

      // Home: 10,000 opening + 50,000 income - 1,250 expense = 58,750
      expect(find.text('Hello, Aarav'), findsOneWidget);
      expect(find.text('₹58,750'), findsOneWidget);

      // History
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Transactions'), findsOneWidget);

      // Lending
      await tester.tap(find.text('Lending'));
      await tester.pumpAndSettle();
      expect(find.text('Lending & Borrowing'), findsOneWidget);

      // Analytics
      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Analytics & Insights'), findsOneWidget);

      // Settings via Home
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings & Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Profile'), findsOneWidget);
      expect(find.text('Profile & Opening Balance'), findsOneWidget);

      // Subscriptions via Settings
      await tester.tap(find.text('OTTs & Subscriptions'));
      await tester.pumpAndSettle();
      expect(find.text('OTTs & Subscriptions'), findsOneWidget);
      expect(find.text('Monthly Spend'), findsOneWidget);
    });

    testWidgets('AddTransactionSheet pre-fills future-proof initial props', (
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

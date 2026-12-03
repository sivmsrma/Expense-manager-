import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finzy/core/utils/formatters.dart';
import 'package:finzy/main.dart';
import 'package:finzy/models/category_model.dart';
import 'package:finzy/models/transaction_model.dart';
import 'package:finzy/screens/add_transaction_sheet.dart';
import 'package:finzy/state/finzy_store.dart';

class InMemoryFinzyStore extends FinzyStore {
  final List<CategoryModel> _cats;
  final List<TransactionModel> _txns;
  int _nextCatId = 100;
  int _nextTxnId = 100;

  InMemoryFinzyStore({
    List<CategoryModel>? categories,
    List<TransactionModel>? transactions,
  }) : _cats = List.of(categories ?? _defaultCategories()),
       _txns = List.of(transactions ?? _defaultTransactions());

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
    CategoryModel(
      id: 4,
      name: 'Coffee',
      type: 'expense',
      iconKey: 'coffee',
      colorHex: 0xFF8D6E63,
      isDefault: false,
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
  bool get isLoading => false;

  @override
  Future<void> loadAll() async => notifyListeners();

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

  group('Model serialization', () {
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
  });

  group('Finzy 6-Screen UI', () {
    testWidgets('navigates across Home, History, Analytics, Settings & Category Manager', (
      WidgetTester tester,
    ) async {
      final store = InMemoryFinzyStore();
      await tester.pumpWidget(FinzyApp(store: store));
      await tester.pumpAndSettle();

      // Screen 1: Home Dashboard
      expect(find.text('Finzy'), findsOneWidget);
      expect(find.text('Net Balance'), findsOneWidget);
      expect(find.text('₹48,750'), findsOneWidget);
      expect(find.text('Recent Transactions'), findsOneWidget);
      expect(find.text('Zomato'), findsOneWidget);

      // Screen 3: Add Modal via center + FAB
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Add Transaction'), findsOneWidget);
      expect(find.text('UPI'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Screen 2: History
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('2 entries'), findsOneWidget);

      // Screen 4: Analytics
      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('Expense Breakdown'), findsOneWidget);
      expect(find.text('Monthly Comparison'), findsOneWidget);
      expect(find.text('Top Spending Categories'), findsOneWidget);

      // Screen 5: Settings & Screen 6: Category Manager
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings & Backup'), findsOneWidget);
      expect(find.text('Export to CSV'), findsOneWidget);
      expect(find.text('Restore Local Backup'), findsOneWidget);

      await tester.tap(find.text('Manage Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Category Manager'), findsOneWidget);
      expect(find.text('Food & Dining'), findsOneWidget);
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

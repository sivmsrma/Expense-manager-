import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _typeFilter;
  String? _modeFilter;

  static const List<String> _chips = [
    'All',
    'Expense',
    'Income',
    'UPI',
    'Cash',
    'Card',
    'Bank',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isChipSelected(String chip) {
    switch (chip) {
      case 'All':
        return _typeFilter == null && _modeFilter == null;
      case 'Expense':
        return _typeFilter == 'expense';
      case 'Income':
        return _typeFilter == 'income';
      default:
        return _modeFilter == chip;
    }
  }

  void _onChipTapped(String chip) {
    setState(() {
      switch (chip) {
        case 'All':
          _typeFilter = null;
          _modeFilter = null;
          break;
        case 'Expense':
          _typeFilter = _typeFilter == 'expense' ? null : 'expense';
          break;
        case 'Income':
          _typeFilter = _typeFilter == 'income' ? null : 'income';
          break;
        default:
          _modeFilter = _modeFilter == chip ? null : chip;
          break;
      }
    });
  }

  List<TransactionModel> _filterTransactions(
    List<TransactionModel> all,
    Map<int, CategoryModel> categoryMap,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    return all.where((txn) {
      if (_typeFilter != null && txn.type != _typeFilter) return false;
      if (_modeFilter != null && txn.paymentMode != _modeFilter) return false;

      if (query.isEmpty) return true;
      final catName = (categoryMap[txn.categoryId]?.name ?? '').toLowerCase();
      final note = (txn.note ?? '').toLowerCase();
      final merchant = (txn.merchantName ?? '').toLowerCase();
      final mode = txn.paymentMode.toLowerCase();
      final app = (txn.paymentApp ?? '').toLowerCase();

      return catName.contains(query) ||
          note.contains(query) ||
          merchant.contains(query) ||
          mode.contains(query) ||
          app.contains(query);
    }).toList();
  }

  List<_DateGroup> _groupByDate(List<TransactionModel> txns) {
    final groups = <_DateGroup>[];
    for (final txn in txns) {
      final day = DateTime(txn.date.year, txn.date.month, txn.date.day);
      if (groups.isEmpty || groups.last.day != day) {
        groups.add(_DateGroup(day: day, transactions: [txn]));
      } else {
        groups.last.transactions.add(txn);
      }
    }
    return groups;
  }

  Future<void> _handleDelete(
    BuildContext context,
    FinzyStore store,
    TransactionModel txn,
  ) async {
    if (txn.id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    await store.deleteTransaction(txn.id!);

    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Transaction deleted'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.primaryCoral,
          onPressed: () {
            store.addTransaction(
              TransactionModel(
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
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final categoryMap = store.categoryById;
    final filtered = _filterTransactions(store.transactions, categoryMap);
    final groups = _groupByDate(filtered);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Text(
              'Transactions',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.textMuted,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips: All (Gradient), Expense, Income, UPI, Cash, Card, Bank
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: _chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final chip = _chips[index];
                final selected = _isChipSelected(chip);
                return GestureDetector(
                  onTap: () => _onChipTapped(chip),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: selected ? AppTheme.primaryGradient : null,
                      color: selected ? null : const Color(0xFFF1F3F6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      chip,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: selected ? Colors.white : AppTheme.textDark,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // Date-wise Grouped List
          Expanded(
            child: groups.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 56,
                            color: AppTheme.textMuted.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No matching transactions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Try adjusting your search or filter chips.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: groups.length,
                    itemBuilder: (context, groupIndex) {
                      final group = groups[groupIndex];

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
                            child: Text(
                              DateFormatter.formatGroupHeader(group.day),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ),
                          ...group.transactions.map((txn) {
                            return Dismissible(
                              key: ValueKey(
                                'hist_txn_${txn.id}_${txn.date.microsecondsSinceEpoch}',
                              ),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.only(right: 20),
                                alignment: Alignment.centerRight,
                                decoration: BoxDecoration(
                                  color: AppTheme.expenseRed,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Delete',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              onDismissed: (_) =>
                                  _handleDelete(context, store, txn),
                              child: TransactionTile(
                                transaction: txn,
                                category: categoryMap[txn.categoryId],
                                onTap: () => showAddTransactionSheet(
                                  context,
                                  existingTransaction: txn,
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DateGroup {
  final DateTime day;
  final List<TransactionModel> transactions;

  _DateGroup({required this.day, required this.transactions});
}

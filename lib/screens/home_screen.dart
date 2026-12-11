import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';
import '../widgets/summary_pill_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';
import 'budgets_screen.dart';
import 'goals_screen.dart';
import 'home_widgets/home_alerts_banner.dart';
import 'home_widgets/home_balance_card.dart';
import 'home_widgets/home_quick_templates.dart';
import 'home_widgets/home_wallets_strip.dart';
import 'subscriptions_screen.dart';
import 'vouchers_screen.dart';
import 'wallets_tags_screen.dart';

enum HomeQuickFilter { all, today, week, month, custom }

class HomeScreen extends StatefulWidget {
  final VoidCallback onSeeAllPressed;
  final VoidCallback onOpenUdharPressed;
  final VoidCallback onOpenSettingsPressed;

  const HomeScreen({
    super.key,
    required this.onSeeAllPressed,
    required this.onOpenUdharPressed,
    required this.onOpenSettingsPressed,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeQuickFilter _selectedFilter = HomeQuickFilter.all;
  DateTimeRange? _customRange;

  List<TransactionModel> _applyFilter(List<TransactionModel> all) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    switch (_selectedFilter) {
      case HomeQuickFilter.all:
        return all;
      case HomeQuickFilter.today:
        return all.where((t) => !t.date.isBefore(todayStart)).toList();
      case HomeQuickFilter.week:
        final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
        return all.where((t) => !t.date.isBefore(weekStart)).toList();
      case HomeQuickFilter.month:
        final monthStart = DateTime(now.year, now.month, 1);
        return all.where((t) => !t.date.isBefore(monthStart)).toList();
      case HomeQuickFilter.custom:
        if (_customRange == null) return all;
        final start = DateTime(
          _customRange!.start.year,
          _customRange!.start.month,
          _customRange!.start.day,
        );
        final end = DateTime(
          _customRange!.end.year,
          _customRange!.end.month,
          _customRange!.end.day,
          23,
          59,
          59,
        );
        return all
            .where((t) => !t.date.isBefore(start) && !t.date.isAfter(end))
            .toList();
    }
  }

  Future<void> _onFilterTap(HomeQuickFilter filter) async {
    if (filter == HomeQuickFilter.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year + 1, 12, 31),
        initialDateRange: _customRange ??
            DateTimeRange(
              start: now.subtract(const Duration(days: 7)),
              end: now,
            ),
      );
      if (picked != null && mounted) {
        setState(() {
          _customRange = picked;
          _selectedFilter = HomeQuickFilter.custom;
        });
      }
      return;
    }
    setState(() => _selectedFilter = filter);
  }

  String _filterLabel(HomeQuickFilter filter) {
    switch (filter) {
      case HomeQuickFilter.all:
        return 'All';
      case HomeQuickFilter.today:
        return 'Today';
      case HomeQuickFilter.week:
        return 'Week';
      case HomeQuickFilter.month:
        return 'Month';
      case HomeQuickFilter.custom:
        return 'Custom';
    }
  }

  void _pushScreen(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final finance = store.financeStore;
    final profile = store.profileStore;
    final filtered = _applyFilter(finance.transactions);

    double totalIncome = 0;
    double totalExpense = 0;
    for (final txn in filtered) {
      if (txn.type == 'income') {
        totalIncome += txn.amount;
      } else {
        totalExpense += txn.amount;
      }
    }

    final isAllFilter = _selectedFilter == HomeQuickFilter.all;
    final displayBalance = isAllFilter
        ? store.computeAllTimeBalance()
        : (totalIncome - totalExpense);
    final recentTxns = filtered.take(10).toList();
    final categoryMap = finance.categoryById;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: store.loadAll,
        color: profile.themePreset.secondary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${profile.userName}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormatter.formatMonthYear(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Settings & Profile',
                  onPressed: widget.onOpenSettingsPressed,
                  icon: const Icon(
                    Icons.settings_outlined,
                    color: AppTheme.textDark,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: widget.onOpenSettingsPressed,
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        profile.themePreset.secondary.withValues(alpha: 0.16),
                    child: Text(
                      profile.userName[0].toUpperCase(),
                      style: TextStyle(
                        color: profile.themePreset.secondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            HomeBalanceCard(
              themePreset: profile.themePreset,
              title: isAllFilter ? 'Total Balance' : 'Period Net',
              amount: displayBalance,
              openingBalance: store.effectiveOpeningBalance,
              showOpeningChip: isAllFilter,
              safeToSpendToday: finance.safeToSpendToday,
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: SummaryPillCard(
                    label: 'Income:',
                    value: CurrencyFormatter.format(totalIncome),
                    bgColor: const Color(0xFFE8F8F0),
                    accentColor: AppTheme.incomeGreen,
                    icon: Icons.arrow_upward_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryPillCard(
                    label: 'Expense:',
                    value: CurrencyFormatter.format(totalExpense),
                    bgColor: const Color(0xFFFDECEC),
                    accentColor: AppTheme.expenseRed,
                    icon: Icons.arrow_downward_rounded,
                  ),
                ),
              ],
            ),

            if (finance.accounts.isNotEmpty) ...[
              const SizedBox(height: 14),
              HomeWalletsStrip(
                finance: finance,
                onManageWallets: () =>
                    _pushScreen(const WalletsTagsScreen(initialTab: 0)),
              ),
            ],

            if (finance.templates.isNotEmpty) ...[
              const SizedBox(height: 14),
              HomeQuickTemplates(
                finance: finance,
                onManageTemplates: () =>
                    _pushScreen(const WalletsTagsScreen(initialTab: 1)),
              ),
            ],

            HomeAlertsBanner(
              store: store,
              onOpenLending: widget.onOpenUdharPressed,
              onOpenSubscriptions: () =>
                  _pushScreen(const SubscriptionsScreen()),
              onOpenBudgets: () => _pushScreen(const BudgetsScreen()),
              onOpenGoals: () => _pushScreen(const GoalsScreen()),
              onOpenVouchers: () => _pushScreen(const VouchersScreen()),
            ),
            const SizedBox(height: 16),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: HomeQuickFilter.values.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _onFilterTap(filter),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardWhite,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppTheme.textDark
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          _filterLabel(filter),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.textDark
                                : AppTheme.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                TextButton(
                  onPressed: widget.onSeeAllPressed,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'See All',
                    style: TextStyle(
                      color: profile.themePreset.secondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (store.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (recentTxns.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 34,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: profile.themePreset.secondary
                            .withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.receipt_long_rounded,
                        size: 30,
                        color: profile.themePreset.secondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No transactions yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap the + button to record your first income or expense.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softCardShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(recentTxns.length, (index) {
                    final txn = recentTxns[index];
                    return Column(
                      children: [
                        TransactionTile(
                          transaction: txn,
                          category: categoryMap[txn.categoryId],
                          compactHomeStyle: true,
                          onTap: () => showAddTransactionSheet(
                            context,
                            existingTransaction: txn,
                          ),
                        ),
                        if (index < recentTxns.length - 1)
                          const Divider(
                            height: 1,
                            indent: 74,
                            endIndent: 16,
                            color: Color(0xFFF1F5F9),
                          ),
                      ],
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

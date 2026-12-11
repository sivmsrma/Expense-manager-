import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';
import 'subscriptions_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final filtered = _applyFilter(store.transactions);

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
    final categoryMap = store.categoryById;
    final hasUdhar =
        store.pendingUdharToReceive > 0 || store.pendingUdharToPay > 0;
    final expiringSubs = store.expiringSoonSubscriptions;
    final hasSubs = store.subscriptions.isNotEmpty;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: store.loadAll,
        color: AppTheme.primaryPurple,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            // Header: Hello, <Name> + Month/Year + Settings + Avatar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${store.userName}',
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
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurple.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        store.userName[0].toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.primaryPurple,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Subscriptions & OTTs Quick Banner
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriptionsScreen(),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: expiringSubs.isNotEmpty
                      ? const Color(0xFFFFF8EC)
                      : AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: (expiringSubs.isNotEmpty
                                ? const Color(0xFFF59E0B)
                                : AppTheme.primaryCoral)
                            .withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        expiringSubs.isNotEmpty
                            ? Icons.notifications_active_rounded
                            : Icons.subscriptions_rounded,
                        color: expiringSubs.isNotEmpty
                            ? const Color(0xFFD97706)
                            : AppTheme.primaryCoral,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        expiringSubs.isNotEmpty
                            ? '${expiringSubs.length} subscription${expiringSubs.length == 1 ? '' : 's'} expiring soon • ${CurrencyFormatter.format(store.monthlySubscriptionSpend)}/mo'
                            : (hasSubs
                                ? 'Subscriptions • ${CurrencyFormatter.format(store.monthlySubscriptionSpend)}/mo'
                                : 'OTTs & Subscriptions • Track renewals & alerts'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Total Balance Gradient Card
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.28),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    top: -28,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 34,
                    bottom: -44,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAllFilter ? 'Total Balance' : 'Period Net',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (isAllFilter && store.openingBalance > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Opening: ${CurrencyFormatter.format(store.openingBalance)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                CurrencyFormatter.format(displayBalance),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              displayBalance >= 0
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              color: Colors.white.withValues(alpha: 0.9),
                              size: 28,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Income (Pastel Green) & Expense (Pastel Red) Summary Pills
            Row(
              children: [
                Expanded(
                  child: _PastelSummaryCard(
                    label: 'Income:',
                    amount: totalIncome,
                    bgColor: const Color(0xFFE8F8F0),
                    accentColor: AppTheme.incomeGreen,
                    icon: Icons.arrow_upward_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PastelSummaryCard(
                    label: 'Expense:',
                    amount: totalExpense,
                    bgColor: const Color(0xFFFDECEC),
                    accentColor: AppTheme.expenseRed,
                    icon: Icons.arrow_downward_rounded,
                  ),
                ),
              ],
            ),

            // Udhar Quick Summary Strip (if any pending Udhar)
            if (hasUdhar) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: widget.onOpenUdharPressed,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.softCardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.handshake_rounded,
                          color: AppTheme.primaryPurple,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Lending • Receive ${CurrencyFormatter.format(store.pendingUdharToReceive)} • Pay ${CurrencyFormatter.format(store.pendingUdharToPay)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            // Subscriptions & OTTs Quick Banner
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriptionsScreen(),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: expiringSubs.isNotEmpty
                      ? const Color(0xFFFFF8EC)
                      : AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: (expiringSubs.isNotEmpty
                                ? const Color(0xFFF59E0B)
                                : AppTheme.primaryCoral)
                            .withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        expiringSubs.isNotEmpty
                            ? Icons.notifications_active_rounded
                            : Icons.subscriptions_rounded,
                        color: expiringSubs.isNotEmpty
                            ? const Color(0xFFD97706)
                            : AppTheme.primaryCoral,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        expiringSubs.isNotEmpty
                            ? '${expiringSubs.length} subscription${expiringSubs.length == 1 ? '' : 's'} expiring soon • ${CurrencyFormatter.format(store.monthlySubscriptionSpend)}/mo'
                            : (hasSubs
                                ? 'Subscriptions • ${CurrencyFormatter.format(store.monthlySubscriptionSpend)}/mo'
                                : 'OTTs & Subscriptions • Track renewals & alerts'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textMuted,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Quick Filter Pills: All, Today, Week, Month, Custom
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
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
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

            // Recent Transactions Header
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
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: AppTheme.primaryPurple,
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
                        color: AppTheme.primaryPurple.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        size: 30,
                        color: AppTheme.primaryPurple,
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

class _PastelSummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color bgColor;
  final Color accentColor;
  final IconData icon;

  const _PastelSummaryCard({
    required this.label,
    required this.amount,
    required this.bgColor,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  CurrencyFormatter.format(amount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

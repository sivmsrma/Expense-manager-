import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';

enum AnalyticsRange { thisMonth, threeMonths, allTime }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.thisMonth;
  int _touchedPieIndex = -1;

  List<TransactionModel> _filterByRange(List<TransactionModel> all) {
    final now = DateTime.now();
    switch (_range) {
      case AnalyticsRange.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        return all.where((t) => !t.date.isBefore(start)).toList();
      case AnalyticsRange.threeMonths:
        final start = DateTime(now.year, now.month - 2, 1);
        return all.where((t) => !t.date.isBefore(start)).toList();
      case AnalyticsRange.allTime:
        return all;
    }
  }

  String _rangeLabel(AnalyticsRange range) {
    switch (range) {
      case AnalyticsRange.thisMonth:
        return 'This Month';
      case AnalyticsRange.threeMonths:
        return 'Last 3 Months';
      case AnalyticsRange.allTime:
        return 'All Time';
    }
  }

  List<_CategorySpend> _buildCategorySpend(
    List<TransactionModel> txns,
    Map<int, CategoryModel> categoryMap,
  ) {
    final totals = <int, double>{};
    final counts = <int, int>{};

    for (final txn in txns) {
      if (txn.type != 'expense') continue;
      final key = txn.categoryId ?? -1;
      totals[key] = (totals[key] ?? 0) + txn.amount;
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final list = totals.entries.map((entry) {
      final cat = entry.key == -1 ? null : categoryMap[entry.key];
      return _CategorySpend(
        category: cat,
        amount: entry.value,
        count: counts[entry.key] ?? 0,
      );
    }).toList();

    list.sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  List<_MonthlyTotals> _buildMonthlyComparison(List<TransactionModel> all) {
    final now = DateTime.now();
    final months = <DateTime>[];
    for (int i = 5; i >= 0; i--) {
      months.add(DateTime(now.year, now.month - i, 1));
    }

    return months.map((monthStart) {
      double income = 0;
      double expense = 0;
      for (final txn in all) {
        if (txn.date.year == monthStart.year &&
            txn.date.month == monthStart.month) {
          if (txn.type == 'income') {
            income += txn.amount;
          } else {
            expense += txn.amount;
          }
        }
      }
      return _MonthlyTotals(
        month: monthStart,
        income: income,
        expense: expense,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final categoryMap = store.categoryById;
    final scopedTxns = _filterByRange(store.transactions);

    final categorySpends = _buildCategorySpend(scopedTxns, categoryMap);
    final totalSpent = categorySpends.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final monthlyData = _buildMonthlyComparison(store.transactions);

    double maxMonthlyVal = 0;
    for (final m in monthlyData) {
      maxMonthlyVal = math.max(maxMonthlyVal, math.max(m.income, m.expense));
    }
    final chartMaxY = maxMonthlyVal <= 0 ? 1000.0 : maxMonthlyVal * 1.2;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: const Text(
                'Analytics',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ),

          // Range Selector
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: AnalyticsRange.values.map((r) {
                  final selected = _range == r;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _range = r;
                            _touchedPieIndex = -1;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? AppTheme.primaryGradient
                                : null,
                            color: selected ? null : AppTheme.cardWhite,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: selected
                                ? null
                                : AppTheme.softCardShadow,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _rangeLabel(r),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Donut Chart Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Expense Breakdown',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (categorySpends.isEmpty)
                      const SizedBox(
                        height: 180,
                        child: Center(
                          child: Text(
                            'No expenses recorded for this period.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      )
                    else ...[
                      SizedBox(
                        height: 230,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(
                              PieChartData(
                                pieTouchData: PieTouchData(
                                  touchCallback: (event, response) {
                                    setState(() {
                                      if (!event.isInterestedForInteractions ||
                                          response == null ||
                                          response.touchedSection == null) {
                                        _touchedPieIndex = -1;
                                        return;
                                      }
                                      _touchedPieIndex = response
                                          .touchedSection!
                                          .touchedSectionIndex;
                                    });
                                  },
                                ),
                                borderData: FlBorderData(show: false),
                                sectionsSpace: 3,
                                centerSpaceRadius: 62,
                                sections: List.generate(
                                  categorySpends.length,
                                  (index) {
                                    final item = categorySpends[index];
                                    final isTouched =
                                        index == _touchedPieIndex;
                                    final percent = totalSpent > 0
                                        ? (item.amount / totalSpent) * 100
                                        : 0.0;
                                    return PieChartSectionData(
                                      color: item.color,
                                      value: item.amount,
                                      radius: isTouched ? 52 : 44,
                                      title: percent >= 7
                                          ? '${percent.toStringAsFixed(0)}%'
                                          : '',
                                      titleStyle: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _touchedPieIndex >= 0 &&
                                          _touchedPieIndex <
                                              categorySpends.length
                                      ? categorySpends[_touchedPieIndex].name
                                      : 'Total Spent',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _touchedPieIndex >= 0 &&
                                          _touchedPieIndex <
                                              categorySpends.length
                                      ? CurrencyFormatter.format(
                                          categorySpends[_touchedPieIndex]
                                              .amount,
                                        )
                                      : CurrencyFormatter.format(totalSpent),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Monthly Income vs Expense Bar Chart Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Monthly Comparison',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Row(
                          children: const [
                            _LegendDot(
                              color: AppTheme.incomeGreen,
                              label: 'Income',
                            ),
                            SizedBox(width: 10),
                            _LegendDot(
                              color: AppTheme.expenseRed,
                              label: 'Expense',
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 210,
                      child: BarChart(
                        BarChartData(
                          maxY: chartMaxY,
                          alignment: BarChartAlignment.spaceAround,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: chartMaxY / 4,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Colors.grey.shade200,
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => AppTheme.textDark,
                              getTooltipItem: (group, groupIndex, rod, rodIdx) {
                                final label =
                                    rodIdx == 0 ? 'Income' : 'Expense';
                                return BarTooltipItem(
                                  '$label\n${CurrencyFormatter.format(rod.toY)}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 48,
                                interval: chartMaxY / 4,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    CurrencyFormatter.formatCompact(value),
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= monthlyData.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      DateFormatter.formatMonthShort(
                                        monthlyData[idx].month,
                                      ),
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(monthlyData.length, (index) {
                            final item = monthlyData[index];
                            return BarChartGroupData(
                              x: index,
                              barsSpace: 4,
                              barRods: [
                                BarChartRodData(
                                  toY: item.income,
                                  color: AppTheme.incomeGreen,
                                  width: 10,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                                BarChartRodData(
                                  toY: item.expense,
                                  color: AppTheme.expenseRed,
                                  width: 10,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Top Spending Categories List
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Top Spending Categories',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (categorySpends.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'Add expenses to see category insights.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      )
                    else
                      ...categorySpends.map((item) {
                        final ratio =
                            totalSpent > 0 ? (item.amount / totalSpent) : 0.0;
                        final pct = (ratio * 100).toStringAsFixed(1);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: item.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      item.icon,
                                      color: item.color,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textDark,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${item.count} txn${item.count == 1 ? '' : 's'} • $pct%',
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.format(item.amount),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textDark,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: ratio.clamp(0.0, 1.0),
                                  minHeight: 7,
                                  backgroundColor: Colors.grey.shade100,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    item.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySpend {
  final CategoryModel? category;
  final double amount;
  final int count;

  _CategorySpend({
    required this.category,
    required this.amount,
    required this.count,
  });

  String get name => category?.name ?? 'Uncategorized';
  Color get color => category?.color ?? const Color(0xFF78909C);
  IconData get icon => category?.icon ?? Icons.grid_view_rounded;
}

class _MonthlyTotals {
  final DateTime month;
  final double income;
  final double expense;

  _MonthlyTotals({
    required this.month,
    required this.income,
    required this.expense,
  });
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}


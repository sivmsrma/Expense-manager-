import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/pdf_report_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late DateTime? _selectedMonth;
  int _touchedPieIndex = -1;
  bool _exportingPdf = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month, 1);
  }

  List<DateTime?> _monthOptions() {
    final now = DateTime.now();
    return [
      for (int i = 0; i < 6; i++) DateTime(now.year, now.month - i, 1),
      null,
    ];
  }

  String _selectedLabel() => _selectedMonth == null
      ? 'All Time'
      : DateFormatter.formatMonthYear(_selectedMonth!);

  List<TransactionModel> _filterByPeriod(List<TransactionModel> all) {
    if (_selectedMonth == null) return all;
    return all
        .where(
          (t) =>
              t.date.year == _selectedMonth!.year &&
              t.date.month == _selectedMonth!.month,
        )
        .toList();
  }

  Future<void> _exportPdf(FinzyStore store) async {
    final targetMonth = _selectedMonth ?? DateTime.now();
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null && box.hasSize ? (box.localToGlobal(Offset.zero) & box.size) : null;

    setState(() => _exportingPdf = true);
    try {
      await PdfReportService.generateAndShareMonthlyReport(
        userName: store.userName,
        month: targetMonth,
        transactions: store.transactions,
        categoryMap: store.categoryById,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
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
    final anchor = _selectedMonth ?? DateTime.now();
    final months = <DateTime>[];
    for (int i = 4; i >= 0; i--) {
      months.add(DateTime(anchor.year, anchor.month - i, 1));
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
    final finance = store.financeStore;
    final categoryMap = finance.categoryById;
    final scopedTxns = _filterByPeriod(finance.transactions);

    final categorySpends = _buildCategorySpend(scopedTxns, categoryMap);
    final totalSpent = categorySpends.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final monthlyData = _buildMonthlyComparison(finance.transactions);

    double maxMonthlyVal = 0;
    for (final m in monthlyData) {
      maxMonthlyVal = math.max(maxMonthlyVal, math.max(m.income, m.expense));
    }
    final chartMaxY = maxMonthlyVal <= 0 ? 1000.0 : maxMonthlyVal * 1.2;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Analytics & Insights',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Export Monthly PDF',
                onPressed: _exportingPdf ? null : () => _exportPdf(store),
                icon: _exportingPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined),
              ),
              PopupMenuButton<DateTime?>(
                onSelected: (value) {
                  setState(() {
                    _selectedMonth = value;
                    _touchedPieIndex = -1;
                  });
                },
                itemBuilder: (_) => _monthOptions()
                    .map(
                      (m) => PopupMenuItem<DateTime?>(
                        value: m,
                        child: Text(
                          m == null
                              ? 'All Time'
                              : DateFormatter.formatMonthYear(m),
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _selectedLabel(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppTheme.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Donut Chart wrapped in RepaintBoundary for 60fps scroll
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: categorySpends.isEmpty
                  ? const SizedBox(
                      height: 180,
                      child: Center(
                        child: Text(
                          'No expenses recorded for this period.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        SizedBox(
                          height: 215,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  pieTouchData: PieTouchData(
                                    touchCallback: (event, response) {
                                      setState(() {
                                        if (!event
                                                .isInterestedForInteractions ||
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
                                  centerSpaceRadius: 56,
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
                                        radius: isTouched ? 52 : 45,
                                        title: percent >= 7
                                            ? '${percent.toStringAsFixed(0)}%'
                                            : '',
                                        titleStyle: const TextStyle(
                                          fontSize: 11.5,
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
                                        ? CurrencyFormatter.format(
                                            categorySpends[_touchedPieIndex]
                                                .amount,
                                          )
                                        : CurrencyFormatter.format(totalSpent),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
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
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: categorySpends.take(5).map((item) {
                            return _LegendDot(
                              color: item.color,
                              label: item.shortName,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),

          // Bar Chart wrapped in RepaintBoundary
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Income vs Expense',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Monthly overview',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _LegendDot(
                            color: AppTheme.incomeGreen,
                            label: 'Income',
                          ),
                          SizedBox(height: 4),
                          _LegendDot(
                            color: AppTheme.expenseRed,
                            label: 'Expenses',
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 180,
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
                                  rodIdx == 0 ? 'Income' : 'Expenses';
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
                              reservedSize: 44,
                              interval: chartMaxY / 4,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  CurrencyFormatter.formatCompact(value),
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 10.5,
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
                                      fontSize: 11.5,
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
                                width: 11,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(5),
                                ),
                              ),
                              BarChartRodData(
                                toY: item.expense,
                                color: AppTheme.expenseRed,
                                width: 11,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(5),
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
          const SizedBox(height: 16),

          // Top Spending Category Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Top Spending Category',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                if (categorySpends.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        'Add expenses to see category breakdown.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ),
                  )
                else
                  ...categorySpends.map((item) {
                    final ratio =
                        totalSpent > 0 ? (item.amount / totalSpent) : 0.0;
                    final pct = (ratio * 100).toStringAsFixed(0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: item.color,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.icon,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textDark,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$pct% • ${CurrencyFormatter.format(item.amount)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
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
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),

          if (finance.tags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Trip & Event Tags',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...finance.tags.map((tag) {
                    final total = tag.id == null
                        ? 0.0
                        : (finance.expenseTotalsByTag[tag.id!] ?? 0.0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: tag.color.withValues(alpha: 0.16),
                            child: Icon(
                              Icons.label_rounded,
                              size: 16,
                              color: tag.color,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tag.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(total),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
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
  String get shortName => name.split('&').first.trim();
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
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

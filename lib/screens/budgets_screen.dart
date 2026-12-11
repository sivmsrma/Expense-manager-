import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../state/finzy_store.dart';
import '../widgets/summary_pill_card.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _openBudgetDialog(
    BuildContext context,
    FinanceStore finance,
    CategoryModel category, {
    BudgetModel? existing,
  }) async {
    final limitController = TextEditingController(
      text: existing != null ? existing.monthlyLimit.toStringAsFixed(0) : '',
    );
    var alertPct = existing?.alertAtPercent ?? 80;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('${category.name} Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: limitController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Monthly Limit (₹)',
                  hintText: 'e.g. 5000',
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Alert threshold: $alertPct%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Slider(
                value: alertPct.toDouble(),
                min: 50,
                max: 95,
                divisions: 9,
                label: '$alertPct%',
                onChanged: (v) =>
                    setDialogState(() => alertPct = v.round()),
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('delete'),
                child: const Text(
                  'Remove',
                  style: TextStyle(color: AppTheme.expenseRed),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop('save'),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (action == 'delete' && category.id != null) {
      await finance.deleteBudgetForCategory(category.id!);
    } else if (action == 'save' && category.id != null) {
      final parsed = double.tryParse(limitController.text.trim());
      if (parsed != null && parsed > 0) {
        await finance.upsertBudget(
          BudgetModel(
            id: existing?.id,
            categoryId: category.id!,
            monthlyLimit: parsed,
            alertAtPercent: alertPct,
          ),
        );
      }
    }
    limitController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final finance = store.financeStore;
    final budgetByCat = {
      for (final b in finance.budgets) b.categoryId: b,
    };
    final spentMap = finance.currentMonthSpentByCategory;
    final safeDaily = finance.safeToSpendToday;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Monthly Budgets')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: SummaryPillCard(
                    label: 'Total Budget',
                    value: CurrencyFormatter.format(
                      finance.totalMonthlyBudgetLimit,
                    ),
                    bgColor: const Color(0xFFF3ECFF),
                    accentColor: AppTheme.primaryPurple,
                    icon: Icons.pie_chart_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryPillCard(
                    label: 'Safe Today',
                    value: safeDaily == null
                        ? 'Not set'
                        : CurrencyFormatter.format(safeDaily),
                    bgColor: const Color(0xFFE8F8F0),
                    accentColor: AppTheme.incomeGreen,
                    icon: Icons.today_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Tap any category below to set or edit its monthly spending limit. Finzy alerts you automatically at 80%.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            ...finance.expenseCategories.map((cat) {
              final budget = cat.id == null ? null : budgetByCat[cat.id!];
              final spent = cat.id == null ? 0.0 : (spentMap[cat.id!] ?? 0.0);
              final limit = budget?.monthlyLimit ?? 0.0;
              final ratio = limit > 0 ? (spent / limit) : 0.0;
              final pct = (ratio * 100).round();

              Color barColor = AppTheme.incomeGreen;
              if (budget != null && pct >= 100) {
                barColor = AppTheme.expenseRed;
              } else if (budget != null && pct >= budget.alertAtPercent) {
                barColor = AppTheme.warningAmber;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _openBudgetDialog(
                      context,
                      finance,
                      cat,
                      existing: budget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: cat.color,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  cat.icon,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      budget == null
                                          ? 'Spent ${CurrencyFormatter.format(spent)} • No limit set'
                                          : '${CurrencyFormatter.format(spent)} of ${CurrencyFormatter.format(limit)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (budget != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: barColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$pct%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: barColor,
                                    ),
                                  ),
                                )
                              else
                                const Text(
                                  'Set Limit',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.primaryPurple,
                                  ),
                                ),
                            ],
                          ),
                          if (budget != null) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: Colors.grey.shade100,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(barColor),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

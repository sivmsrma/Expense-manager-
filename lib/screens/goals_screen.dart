import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/goal_model.dart';
import '../state/finzy_store.dart';
import '../widgets/amount_input_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/modal_sheet_header.dart';
import '../widgets/summary_pill_card.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _openGoalSheet(
    BuildContext context, {
    GoalModel? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddGoalSheet(existing: existing),
    );
  }

  Future<void> _contributeDialog(
    BuildContext context,
    PlanningStore planning,
    GoalModel goal,
  ) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Savings to ${goal.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(
            labelText: 'Amount (₹)',
            hintText: 'e.g. 2000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add Savings'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(controller.text.trim());
      if (amount != null && amount > 0) {
        await planning.contributeToGoal(goal, amount);
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final planning = FinzyScope.of(context).planningStore;
    final goals = planning.goals;
    final totalSaved = goals.fold<double>(0, (s, g) => s + g.savedAmount);
    final completedCount = goals.where((g) => g.isCompleted).length;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Savings Goals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openGoalSheet(context),
        backgroundColor: AppTheme.primaryPurple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Goal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
          children: [
            Row(
              children: [
                Expanded(
                  child: SummaryPillCard(
                    label: 'Total Saved',
                    value: CurrencyFormatter.format(totalSaved),
                    bgColor: const Color(0xFFE8F8F0),
                    accentColor: AppTheme.incomeGreen,
                    icon: Icons.savings_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryPillCard(
                    label: 'Completed',
                    value: '$completedCount / ${goals.length}',
                    bgColor: const Color(0xFFF3ECFF),
                    accentColor: AppTheme.primaryPurple,
                    icon: Icons.emoji_events_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (goals.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.savings_rounded,
                      size: 46,
                      color: AppTheme.primaryPurple,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No savings goals yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Create a target for a new phone, trip, or emergency fund and track progress monthly.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              )
            else
              ...goals.map((goal) {
                final pct = (goal.progress * 100).round();
                return Dismissible(
                  key: ValueKey('goal_${goal.id}_${goal.name}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.only(right: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: AppTheme.expenseRed,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white,
                    ),
                  ),
                  onDismissed: (_) {
                    if (goal.id != null) planning.deleteGoal(goal.id!);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.softCardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: goal.color,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                goal.icon,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () =>
                                    _openGoalSheet(context, existing: goal),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      goal.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      '${CurrencyFormatter.format(goal.savedAmount)} of ${CurrencyFormatter.format(goal.targetAmount)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (goal.isCompleted)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.incomeGreen.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Completed ✓',
                                  style: TextStyle(
                                    color: AppTheme.incomeGreen,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11.5,
                                  ),
                                ),
                              )
                            else
                              GestureDetector(
                                onTap: () =>
                                    _contributeDialog(context, planning, goal),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: goal.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '+ Add',
                                    style: TextStyle(
                                      color: goal.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$pct% reached',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            if (goal.targetDate != null)
                              Text(
                                'Target: ${DateFormatter.formatFullDate(goal.targetDate!)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: goal.progress,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade100,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(goal.color),
                          ),
                        ),
                      ],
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

class _AddGoalSheet extends StatefulWidget {
  final GoalModel? existing;

  const _AddGoalSheet({this.existing});

  @override
  State<_AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<_AddGoalSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late int _colorHex;
  late String _iconKey;
  DateTime? _targetDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _targetController = TextEditingController(
      text: e != null ? e.targetAmount.toStringAsFixed(0) : '',
    );
    _colorHex = e?.colorHex ?? CategoryModel.colorPalette[1];
    _iconKey = e?.iconKey ?? 'savings';
    _targetDate = e?.targetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final target = double.tryParse(_targetController.text.trim());
    if (name.isEmpty || target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a goal name and valid target amount.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final planning = FinzyScope.of(context).planningStore;
      final existing = widget.existing;
      final goal = GoalModel(
        id: existing?.id,
        name: name,
        targetAmount: target,
        savedAmount: existing?.savedAmount ?? 0,
        targetDate: _targetDate,
        colorHex: _colorHex,
        iconKey: _iconKey,
        status: (existing?.savedAmount ?? 0) >= target ? 'completed' : 'active',
      );
      if (existing != null) {
        await planning.updateGoal(goal);
      } else {
        await planning.addGoal(goal);
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ModalSheetHeader(
              title: widget.existing == null ? 'New Savings Goal' : 'Edit Goal',
            ),
            const SizedBox(height: 10),
            AmountInputField(
              controller: _targetController,
              caption: 'Target Amount',
              autofocus: widget.existing == null,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Goal Name',
                hintText: 'e.g. New Phone, Europe Trip',
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: GoalModel.goalIcons.entries.map((entry) {
                final selected = _iconKey == entry.key;
                final color = Color(_colorHex);
                return GestureDetector(
                  onTap: () => setState(() => _iconKey = entry.key),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withValues(alpha: 0.18)
                          : AppTheme.bgLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? color : Colors.grey.shade200,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      color: selected ? color : AppTheme.textMuted,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: CategoryModel.colorPalette.take(8).map((hex) {
                final selected = _colorHex == hex;
                return GestureDetector(
                  onTap: () => setState(() => _colorHex = hex),
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Color(hex),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 16,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: widget.existing == null ? 'Create Goal' : 'Update Goal',
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

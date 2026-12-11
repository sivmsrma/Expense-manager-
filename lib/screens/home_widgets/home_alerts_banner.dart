import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/finzy_store.dart';

class HomeAlertsBanner extends StatelessWidget {
  final FinzyStore store;
  final VoidCallback onOpenLending;
  final VoidCallback onOpenSubscriptions;
  final VoidCallback onOpenBudgets;
  final VoidCallback onOpenGoals;

  const HomeAlertsBanner({
    super.key,
    required this.store,
    required this.onOpenLending,
    required this.onOpenSubscriptions,
    required this.onOpenBudgets,
    required this.onOpenGoals,
  });

  @override
  Widget build(BuildContext context) {
    final finance = store.financeStore;
    final planning = store.planningStore;

    final warningBudgets = finance.warningBudgets;
    final expiringSubs = planning.expiringSoonSubscriptions;
    final hasLending =
        planning.pendingUdharToReceive > 0 || planning.pendingUdharToPay > 0;

    return Column(
      children: [
        if (warningBudgets.isNotEmpty) ...[
          const SizedBox(height: 12),
          _ActionStrip(
            icon: Icons.warning_amber_rounded,
            color: warningBudgets.first.isExceeded
                ? AppTheme.expenseRed
                : AppTheme.warningAmber,
            bgColor: warningBudgets.first.isExceeded
                ? const Color(0xFFFDECEC)
                : const Color(0xFFFFF8EC),
            text:
                '${warningBudgets.first.category.name} budget at ${warningBudgets.first.percentUsed}% (${CurrencyFormatter.format(warningBudgets.first.spent)} / ${CurrencyFormatter.format(warningBudgets.first.budget.monthlyLimit)})',
            onTap: onOpenBudgets,
          ),
        ],
        if (hasLending) ...[
          const SizedBox(height: 10),
          _ActionStrip(
            icon: Icons.handshake_rounded,
            color: AppTheme.primaryPurple,
            bgColor: AppTheme.cardWhite,
            text:
                'Lending • Receive ${CurrencyFormatter.format(planning.pendingUdharToReceive)} • Pay ${CurrencyFormatter.format(planning.pendingUdharToPay)}',
            onTap: onOpenLending,
          ),
        ],
        const SizedBox(height: 10),
        _ActionStrip(
          icon: expiringSubs.isNotEmpty
              ? Icons.notifications_active_rounded
              : Icons.subscriptions_rounded,
          color: expiringSubs.isNotEmpty
              ? const Color(0xFFD97706)
              : AppTheme.primaryCoral,
          bgColor: expiringSubs.isNotEmpty
              ? const Color(0xFFFFF8EC)
              : AppTheme.cardWhite,
          text: expiringSubs.isNotEmpty
              ? '${expiringSubs.length} OTT / bill${expiringSubs.length == 1 ? '' : 's'} due soon • ${CurrencyFormatter.format(planning.monthlySubscriptionSpend)}/mo'
              : (planning.subscriptions.isNotEmpty
                  ? 'OTTs, EMIs & Bills • ${CurrencyFormatter.format(planning.monthlySubscriptionSpend)}/mo'
                  : 'OTTs, EMIs & Card Bills • Set renewal reminders'),
          onTap: onOpenSubscriptions,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickHubButton(
                icon: Icons.pie_chart_outline_rounded,
                label: finance.budgets.isEmpty
                    ? 'Set Budgets'
                    : '${finance.budgets.length} Budgets',
                color: AppTheme.primaryPurple,
                onTap: onOpenBudgets,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickHubButton(
                icon: Icons.savings_outlined,
                label: planning.goals.isEmpty
                    ? 'Savings Goals'
                    : '${planning.goals.length} Goals',
                color: AppTheme.incomeGreen,
                onTap: onOpenGoals,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionStrip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String text;
  final VoidCallback onTap;

  const _ActionStrip({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.softCardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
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
    );
  }
}

class _QuickHubButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickHubButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.softCardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

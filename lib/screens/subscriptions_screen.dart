import 'package:material_ui/material_ui.dart';

import '../core/services/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/subscription_model.dart';
import '../state/finzy_store.dart';
import 'add_subscription_sheet.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  String _filter = 'All';

  static const List<String> _filters = [
    'All',
    'Expiring Soon',
    'Active',
    'Paused',
  ];

  List<SubscriptionModel> _applyFilter(List<SubscriptionModel> all) {
    switch (_filter) {
      case 'Expiring Soon':
        return all.where((s) => s.isExpiringSoon()).toList();
      case 'Active':
        return all.where((s) => s.status == 'active').toList();
      case 'Paused':
        return all.where((s) => s.status != 'active').toList();
      default:
        return all;
    }
  }

  Future<void> _sendTestNotification() async {
    final granted = await NotificationService.instance.sendTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Test notification sent! Expiry alerts are ready.'
              : 'Notification sent. Please ensure notifications are allowed in system settings.',
        ),
      ),
    );
  }

  Future<void> _confirmRenew(
    BuildContext context,
    FinzyStore store,
    SubscriptionModel sub,
  ) async {
    var logExpense = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Renew ${sub.name}?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Next renewal date will update to ${DateFormatter.formatFullDate(sub.computeNextExpiryDate())}.',
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: logExpense,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Log ${CurrencyFormatter.format(sub.amount)} as an Expense',
                  style: const TextStyle(fontSize: 13.5),
                ),
                onChanged: (val) =>
                    setDialogState(() => logExpense = val ?? true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryPurple,
              ),
              child: const Text('Mark Renewed'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      await store.renewSubscription(sub, logExpense: logExpense);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${sub.name} renewed and reminder updated.')),
        );
      }
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    FinzyStore store,
    SubscriptionModel sub,
  ) async {
    if (sub.id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    await store.deleteSubscription(sub.id!);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed ${sub.name}'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.primaryCoral,
          onPressed: () => store.addSubscription(sub.copyWith(id: null)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final filtered = _applyFilter(store.subscriptions);
    final expiringCount = store.expiringSoonSubscriptions.length;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('OTTs & Subscriptions'),
        actions: [
          IconButton(
            tooltip: 'Send Test Notification',
            onPressed: _sendTestNotification,
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryCoral.withValues(alpha: 0.34),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () => showAddSubscriptionSheet(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'Add OTT',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Summary Cards
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _SubSummaryCard(
                      label: 'Monthly Spend',
                      value: CurrencyFormatter.format(
                        store.monthlySubscriptionSpend,
                      ),
                      bgColor: const Color(0xFFF3ECFF),
                      accentColor: AppTheme.primaryPurple,
                      icon: Icons.subscriptions_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SubSummaryCard(
                      label: 'Expiring Soon',
                      value: '$expiringCount',
                      bgColor: expiringCount > 0
                          ? const Color(0xFFFFF4E5)
                          : const Color(0xFFE8F8F0),
                      accentColor: expiringCount > 0
                          ? const Color(0xFFF59E0B)
                          : AppTheme.incomeGreen,
                      icon: Icons.notifications_active_rounded,
                    ),
                  ),
                ],
              ),
            ),

            // Filter Chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final chip = _filters[index];
                  final selected = _filter == chip;
                  return GestureDetector(
                    onTap: () => setState(() => _filter = chip),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: selected ? AppTheme.primaryGradient : null,
                        color: selected ? null : AppTheme.cardWhite,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        chip,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w500,
                          color: selected ? Colors.white : AppTheme.textDark,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Subscription List
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryPurple.withValues(
                                  alpha: 0.1,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.live_tv_rounded,
                                size: 34,
                                color: AppTheme.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No subscriptions yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Add Netflix, Prime, Spotify, or any recurring plan to get offline expiry alerts.',
                              textAlign: TextAlign.center,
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
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 96),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final sub = filtered[index];
                        return Dismissible(
                          key: ValueKey('sub_${sub.id}_${sub.name}'),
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
                              _handleDelete(context, store, sub),
                          child: _SubscriptionCard(
                            subscription: sub,
                            onTap: () => showAddSubscriptionSheet(
                              context,
                              existingSubscription: sub,
                            ),
                            onRenewTap: () =>
                                _confirmRenew(context, store, sub),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color bgColor;
  final Color accentColor;
  final IconData icon;

  const _SubSummaryCard({
    required this.label,
    required this.value,
    required this.bgColor,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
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

class _SubscriptionCard extends StatelessWidget {
  final SubscriptionModel subscription;
  final VoidCallback onTap;
  final VoidCallback onRenewTap;

  const _SubscriptionCard({
    required this.subscription,
    required this.onTap,
    required this.onRenewTap,
  });

  ({String text, Color bg, Color fg}) _expiryBadge() {
    if (!subscription.isActive) {
      return (
        text: subscription.status == 'paused' ? 'Paused' : 'Cancelled',
        bg: Colors.grey.shade200,
        fg: AppTheme.textMuted,
      );
    }

    final days = subscription.daysRemaining();
    if (days < 0) {
      return (
        text: 'Expired ${days.abs()}d ago',
        bg: AppTheme.expenseRed.withValues(alpha: 0.14),
        fg: AppTheme.expenseRed,
      );
    }
    if (days == 0) {
      return (
        text: 'Expires today',
        bg: AppTheme.expenseRed.withValues(alpha: 0.14),
        fg: AppTheme.expenseRed,
      );
    }
    if (days <= 7) {
      return (
        text: 'In $days day${days == 1 ? '' : 's'}',
        bg: const Color(0xFFFFF3E0),
        fg: const Color(0xFFD97706),
      );
    }
    return (
      text: 'In $days days',
      bg: AppTheme.incomeGreen.withValues(alpha: 0.14),
      fg: AppTheme.incomeGreen,
    );
  }

  String _reminderLabel() {
    if (!subscription.isActive || subscription.remindDaysBefore < 0) {
      return 'Alerts off';
    }
    if (subscription.remindDaysBefore == 0) {
      return 'Alert on expiry day';
    }
    return 'Alert ${subscription.remindDaysBefore}d before';
  }

  @override
  Widget build(BuildContext context) {
    final badge = _expiryBadge();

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
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: subscription.color,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        subscription.icon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subscription.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${subscription.billingCycleLabel} • ${subscription.paymentMode} • ${DateFormatter.formatFullDate(subscription.expiryDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          CurrencyFormatter.format(subscription.amount),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badge.bg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badge.text,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: badge.fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          subscription.remindDaysBefore >= 0 &&
                                  subscription.isActive
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_off_outlined,
                          size: 14,
                          color: AppTheme.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _reminderLabel(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    if (subscription.isActive)
                      GestureDetector(
                        onTap: onRenewTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryPurple.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Mark Renewed',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryPurple,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

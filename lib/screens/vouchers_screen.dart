import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/voucher_model.dart';
import '../state/finzy_store.dart';
import 'add_voucher_sheet.dart';

class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  String _filter = 'All';
  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _filters = [
    'All',
    'Expiring Soon',
    'Active',
    'Redeemed',
    'Expired',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<VoucherModel> _filteredVouchers(List<VoucherModel> all) {
    return all.where((v) {
      final effective = v.effectiveStatus;
      final matchesFilter = switch (_filter) {
        'Expiring Soon' => v.isExpiringSoon(withinDays: 3),
        'Active' => effective == 'active',
        'Redeemed' => effective == 'redeemed',
        'Expired' => effective == 'expired',
        _ => true,
      };
      if (!matchesFilter) return false;

      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return v.brand.toLowerCase().contains(q) ||
          v.title.toLowerCase().contains(q) ||
          (v.code?.toLowerCase().contains(q) ?? false) ||
          (v.note?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _sendTestNotification() async {
    final granted = await NotificationService.instance.sendTestNotification();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Test alert sent! Voucher reminders start 3 days before expiry (max 2/day/topic).'
              : 'Alert triggered. Check device notification permission if unseen.',
        ),
      ),
    );
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied code "$code" to clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final planning = store.planningStore;
    final profile = store.profileStore;
    final all = planning.vouchers;
    final visible = _filteredVouchers(all);
    final activeCount = planning.activeVouchers.length;
    final expiringCount = planning.expiringSoonVouchers.length;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Vouchers & Coupons'),
        actions: [
          IconButton(
            tooltip: 'Test Expiry Alert',
            onPressed: _sendTestNotification,
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: profile.themePreset.secondary,
        foregroundColor: Colors.white,
        onPressed: () => showAddVoucherSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Voucher'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 96),
        children: [
          // Summary Banner Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: profile.themePreset.gradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: profile.themePreset.secondary.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Active Voucher Value',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        '3-Day Alerts • Max 2/day',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.format(planning.activeVoucherTotalValue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '$activeCount active',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      expiringCount > 0
                          ? '$expiringCount expiring within 3 days'
                          : 'No urgent expiries',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Box
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search brand, offer, or coupon code...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((f) {
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),

          if (visible.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 46,
                    color: profile.themePreset.secondary.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No vouchers or coupons here',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Save gift cards, cashback codes, and discount coupons. Finzy alerts you starting 3 days before expiry.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                ],
              ),
            )
          else
            ...visible.map(
              (v) => _VoucherCard(
                voucher: v,
                onTap: () => showAddVoucherSheet(context, existingVoucher: v),
                onCopyCode: v.code != null && v.code!.isNotEmpty
                    ? () => _copyCode(v.code!)
                    : null,
                onToggleRedeem: () => store.toggleRedeemVoucher(v),
                onDelete: v.id == null
                    ? null
                    : () => store.deleteVoucher(v.id!),
              ),
            ),
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  final VoucherModel voucher;
  final VoidCallback onTap;
  final VoidCallback? onCopyCode;
  final VoidCallback onToggleRedeem;
  final VoidCallback? onDelete;

  const _VoucherCard({
    required this.voucher,
    required this.onTap,
    this.onCopyCode,
    required this.onToggleRedeem,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final days = voucher.daysUntilExpiry();
    final effective = voucher.effectiveStatus;
    final isUrgent = voucher.isExpiringSoon(withinDays: 3);

    final Color badgeBg;
    final Color badgeFg;
    final String statusText;
    if (effective == 'redeemed') {
      badgeBg = const Color(0xFFE8F8F0);
      badgeFg = AppTheme.incomeGreen;
      statusText = 'Redeemed';
    } else if (effective == 'expired') {
      badgeBg = const Color(0xFFFDECEC);
      badgeFg = AppTheme.expenseRed;
      statusText = days == -1 ? 'Expired yesterday' : 'Expired ${days.abs()}d ago';
    } else if (days == 0) {
      badgeBg = const Color(0xFFFDECEC);
      badgeFg = AppTheme.expenseRed;
      statusText = 'Expires Today';
    } else if (days == 1) {
      badgeBg = const Color(0xFFFFF8EC);
      badgeFg = const Color(0xFFD97706);
      statusText = 'Expires Tomorrow';
    } else if (isUrgent) {
      badgeBg = const Color(0xFFFFF8EC);
      badgeFg = const Color(0xFFD97706);
      statusText = '$days days left';
    } else {
      badgeBg = AppTheme.bgLight;
      badgeFg = AppTheme.textMuted;
      statusText = DateFormatter.formatMonthDay(voucher.expiryDate);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: voucher.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        voucher.brand.isNotEmpty
                            ? voucher.brand[0].toUpperCase()
                            : 'V',
                        style: TextStyle(
                          color: voucher.color,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                voucher.brand,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                statusText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: badgeFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          voucher.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppTheme.textDark.withValues(alpha: 0.85),
                            decoration: effective == 'redeemed'
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: voucher.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      voucher.benefitSummary,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: voucher.color,
                      ),
                    ),
                  ),
                  if (voucher.code != null && voucher.code!.isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: onCopyCode,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.bgLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              voucher.code!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.6,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: AppTheme.primaryPurple,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              if (voucher.note != null && voucher.note!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  voucher.note!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
              const Divider(height: 20),
              Row(
                children: [
                  Text(
                    'Valid till ${DateFormatter.formatFullDate(voucher.expiryDate)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onToggleRedeem,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(
                      voucher.isRedeemed
                          ? Icons.undo_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 16,
                      color: AppTheme.incomeGreen,
                    ),
                    label: Text(
                      voucher.isRedeemed ? 'Reactivate' : 'Mark Used',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.incomeGreen,
                      ),
                    ),
                  ),
                  if (onDelete != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: onDelete,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppTheme.expenseRed,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

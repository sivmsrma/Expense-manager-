import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/udhar_model.dart';
import '../state/finzy_store.dart';
import 'add_udhar_sheet.dart';

class UdharScreen extends StatefulWidget {
  const UdharScreen({super.key});

  @override
  State<UdharScreen> createState() => _UdharScreenState();
}

class _UdharScreenState extends State<UdharScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'Pending'; // All | Pending | Settled | Given | Taken

  static const List<String> _filters = [
    'Pending',
    'All',
    'Given',
    'Taken',
    'Settled',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<UdharModel> _applyFilter(List<UdharModel> all) {
    final q = _query.trim().toLowerCase();
    return all.where((u) {
      switch (_filter) {
        case 'Pending':
          if (!u.isPending) return false;
          break;
        case 'Settled':
          if (!u.isSettled) return false;
          break;
        case 'Given':
          if (!u.isGiven) return false;
          break;
        case 'Taken':
          if (u.isGiven) return false;
          break;
      }
      if (q.isEmpty) return true;
      return u.personName.toLowerCase().contains(q) ||
          (u.note ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _handleDelete(
    BuildContext context,
    FinzyStore store,
    UdharModel entry,
  ) async {
    if (entry.id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    await store.deleteUdhar(entry.id!);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed Udhar with ${entry.personName}'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.primaryCoral,
          onPressed: () {
            store.addUdhar(entry.copyWith(id: null));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final filtered = _applyFilter(store.udharEntries);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Udhar & Friends',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        'Track money lent & borrowed',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => showAddUdharSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 4),
                        Text(
                          'Add Udhar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Summary Cards: To Receive (Green) vs To Pay (Red)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: _UdharSummaryCard(
                    label: 'To Receive (Lena)',
                    amount: store.pendingUdharToReceive,
                    bgColor: const Color(0xFFE8F8F0),
                    accentColor: AppTheme.incomeGreen,
                    icon: Icons.call_received_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _UdharSummaryCard(
                    label: 'To Pay (Dena)',
                    amount: store.pendingUdharToPay,
                    bgColor: const Color(0xFFFDECEC),
                    accentColor: AppTheme.expenseRed,
                    icon: Icons.call_made_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: 'Search friend or note...',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.textMuted,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),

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
          const SizedBox(height: 12),

          // Udhar List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryPurple.withValues(
                                alpha: 0.1,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.handshake_outlined,
                              size: 32,
                              color: AppTheme.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Udhar records here',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Keep track of money lent to or borrowed from friends — completely free & offline.',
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
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 120),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return Dismissible(
                        key: ValueKey('udhar_${item.id}_${item.personName}'),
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
                        onDismissed: (_) => _handleDelete(context, store, item),
                        child: _UdharTile(
                          entry: item,
                          onTap: () => showAddUdharSheet(
                            context,
                            existingUdhar: item,
                          ),
                          onToggleSettle: () => store.toggleSettleUdhar(item),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _UdharSummaryCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color bgColor;
  final Color accentColor;
  final IconData icon;

  const _UdharSummaryCard({
    required this.label,
    required this.amount,
    required this.bgColor,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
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

class _UdharTile extends StatelessWidget {
  final UdharModel entry;
  final VoidCallback onTap;
  final VoidCallback onToggleSettle;

  const _UdharTile({
    required this.entry,
    required this.onTap,
    required this.onToggleSettle,
  });

  @override
  Widget build(BuildContext context) {
    final accent = entry.isGiven ? AppTheme.incomeGreen : AppTheme.expenseRed;
    final initial = entry.personName.trim().isNotEmpty
        ? entry.personName.trim()[0].toUpperCase()
        : '?';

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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: accent.withValues(alpha: 0.16),
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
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
                          Flexible(
                            child: Text(
                              entry.personName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              entry.isGiven ? 'Given' : 'Taken',
                              style: TextStyle(
                                color: accent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (entry.note != null && entry.note!.isNotEmpty)
                            entry.note!,
                          DateFormatter.formatMonthDay(entry.date),
                          if (entry.dueDate != null)
                            'Due ${DateFormatter.formatMonthDay(entry.dueDate!)}',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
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
                      CurrencyFormatter.format(entry.amount),
                      style: TextStyle(
                        color: entry.isSettled ? AppTheme.textMuted : accent,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        decoration: entry.isSettled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: onToggleSettle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: entry.isSettled
                              ? AppTheme.incomeGreen.withValues(alpha: 0.14)
                              : AppTheme.primaryPurple.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          entry.isSettled ? 'Settled ✓' : 'Settle',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: entry.isSettled
                                ? AppTheme.incomeGreen
                                : AppTheme.primaryPurple,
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

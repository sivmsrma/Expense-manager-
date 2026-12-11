import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel? category;
  final VoidCallback? onTap;
  final bool compactHomeStyle;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.compactHomeStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'income';
    final catColor = category?.color ?? const Color(0xFF78909C);
    final catIcon = category?.icon ?? Icons.grid_view_rounded;
    final catName = category?.name ?? 'Uncategorized';

    final titleText =
        (transaction.merchantName != null &&
            transaction.merchantName!.trim().isNotEmpty)
        ? transaction.merchantName!.trim()
        : catName;

    final subtitleText = (transaction.note != null &&
            transaction.note!.trim().isNotEmpty)
        ? transaction.note!.trim()
        : (transaction.paymentApp != null &&
                  transaction.paymentApp!.trim().isNotEmpty
              ? '${transaction.paymentMode} • ${transaction.paymentApp}'
              : transaction.paymentMode);

    final amountText = isIncome
        ? '+ ${CurrencyFormatter.format(transaction.amount)}'
        : '- ${CurrencyFormatter.format(transaction.amount)}';

    final compactAmountText = isIncome
        ? '+${CurrencyFormatter.format(transaction.amount)}'
        : '-${CurrencyFormatter.format(transaction.amount)}';

    final content = InkWell(
      borderRadius: BorderRadius.circular(compactHomeStyle ? 14 : 20),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compactHomeStyle ? 16 : 14,
          vertical: compactHomeStyle ? 12 : 13,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: catColor,
                shape: BoxShape.circle,
              ),
              child: Icon(catIcon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!compactHomeStyle) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  compactHomeStyle ? compactAmountText : amountText,
                  style: TextStyle(
                    color: isIncome
                        ? AppTheme.incomeGreen
                        : AppTheme.expenseRed,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (transaction.hasReceipt)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.receipt_outlined,
                          size: 12,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                    if (transaction.hasWarranty)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.verified_user_outlined,
                          size: 12,
                          color: AppTheme.incomeGreen,
                        ),
                      ),
                    Text(
                      compactHomeStyle
                          ? DateFormatter.formatMonthDay(transaction.date)
                          : DateFormatter.formatTimeOnly(transaction.date),
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (compactHomeStyle) {
      return Material(color: Colors.transparent, child: content);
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
        child: content,
      ),
    );
  }
}

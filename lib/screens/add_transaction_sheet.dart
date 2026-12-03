import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';

Future<void> showAddTransactionSheet(
  BuildContext context, {
  TransactionModel? existingTransaction,
  double? initialAmount,
  String? initialMerchant,
  String? initialApp,
  String? initialType,
  String? initialPaymentMode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddTransactionSheet(
      existingTransaction: existingTransaction,
      initialAmount: initialAmount,
      initialMerchant: initialMerchant,
      initialApp: initialApp,
      initialType: initialType,
      initialPaymentMode: initialPaymentMode,
    ),
  );
}

class AddTransactionSheet extends StatefulWidget {
  final TransactionModel? existingTransaction;
  final double? initialAmount;
  final String? initialMerchant;
  final String? initialApp;
  final String? initialType;
  final String? initialPaymentMode;

  const AddTransactionSheet({
    super.key,
    this.existingTransaction,
    this.initialAmount,
    this.initialMerchant,
    this.initialApp,
    this.initialType,
    this.initialPaymentMode,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  static const List<({String label, IconData icon})> _paymentModes = [
    (label: 'UPI', icon: Icons.arrow_circle_right_outlined),
    (label: 'Cash', icon: Icons.payments_outlined),
    (label: 'Card', icon: Icons.credit_card_outlined),
    (label: 'Bank', icon: Icons.account_balance_outlined),
  ];

  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _selectedType;
  int? _selectedCategoryId;
  String? _selectedPaymentMode;
  late DateTime _selectedDate;
  String? _merchantName;
  String? _paymentApp;
  bool _isSaving = false;
  bool _didInit = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;

    _selectedType = existing?.type ?? widget.initialType ?? 'expense';
    _selectedPaymentMode = existing?.paymentMode ?? widget.initialPaymentMode;
    _selectedDate = existing?.date ?? DateTime.now();
    _selectedCategoryId = existing?.categoryId;
    _merchantName = existing?.merchantName ?? widget.initialMerchant;
    _paymentApp = existing?.paymentApp ?? widget.initialApp;

    final startAmount = existing?.amount ?? widget.initialAmount;
    _amountController = TextEditingController(
      text: startAmount != null
          ? (startAmount == startAmount.truncateToDouble()
                ? startAmount.toStringAsFixed(0)
                : startAmount.toStringAsFixed(2))
          : '',
    );

    final defaultNote = existing?.note ??
        (widget.initialMerchant != null && widget.initialMerchant!.isNotEmpty
            ? widget.initialMerchant!
            : '');
    _noteController = TextEditingController(text: defaultNote);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _didInit = true;
      _selectedPaymentMode ??= widget.initialApp != null
          ? 'UPI'
          : FinzyScope.of(context).defaultPaymentMode;
      _ensureValidCategorySelected();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _ensureValidCategorySelected() {
    final store = FinzyScope.of(context);
    final list = _selectedType == 'expense'
        ? store.expenseCategories
        : store.incomeCategories;
    if (list.isEmpty) {
      _selectedCategoryId = null;
      return;
    }
    if (!list.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = list.first.id;
    }
  }

  void _onTypeChanged(String newType) {
    if (_selectedType == newType) return;
    setState(() {
      _selectedType = newType;
      _selectedCategoryId = null;
      _ensureValidCategorySelected();
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryPurple,
              secondary: AppTheme.primaryCoral,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDate.hour,
        _selectedDate.minute,
        _selectedDate.second,
      );
    });
  }

  Future<void> _saveTransaction() async {
    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final parsedAmount = double.tryParse(rawAmount);
    if (parsedAmount == null || parsedAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount greater than 0'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final store = FinzyScope.of(context);
      final existing = widget.existingTransaction;
      final noteText = _noteController.text.trim();

      final txn = TransactionModel(
        id: existing?.id,
        amount: parsedAmount,
        type: _selectedType,
        categoryId: _selectedCategoryId,
        paymentMode: _selectedPaymentMode ?? 'UPI',
        paymentApp: _paymentApp,
        merchantName: _merchantName,
        note: noteText.isEmpty ? null : noteText,
        date: _selectedDate,
        source: existing?.source ??
            (widget.initialApp != null || widget.initialAmount != null
                ? 'auto_shortcut'
                : 'manual'),
        status: 'confirmed',
        dedupHash: existing?.dedupHash,
      );

      if (_isEditing) {
        await store.updateTransaction(txn);
      } else {
        await store.addTransaction(txn);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final categories = _selectedType == 'expense'
        ? store.expenseCategories
        : store.incomeCategories;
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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Back arrow, Centered Title, Close X
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Transaction' : 'Add Transaction',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Top Segmented Toggle: Expense / Income
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  _SegmentPill(
                    label: 'Expense',
                    isSelected: _selectedType == 'expense',
                    activeColor: const Color(0xFFF26B5B),
                    onTap: () => _onTypeChanged('expense'),
                  ),
                  _SegmentPill(
                    label: 'Income',
                    isSelected: _selectedType == 'income',
                    activeColor: AppTheme.incomeGreen,
                    onTap: () => _onTypeChanged('income'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Centered Bold ₹ Amount Input
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      '₹',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IntrinsicWidth(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 64),
                        child: TextField(
                          controller: _amountController,
                          autofocus: !_isEditing && widget.initialAmount == null,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Amount',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (_merchantName != null || _paymentApp != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (_merchantName != null && _merchantName!.isNotEmpty)
                        Chip(
                          avatar: const Icon(Icons.storefront_rounded, size: 15),
                          label: Text(_merchantName!),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (_paymentApp != null && _paymentApp!.isNotEmpty)
                        Chip(
                          avatar: const Icon(Icons.apps_rounded, size: 15),
                          label: Text(_paymentApp!),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Category 3-column pastel card grid
            const Text(
              'Category',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            if (categories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No categories available.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.06,
                ),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final isSelected = cat.id == _selectedCategoryId;
                  return _PastelCategoryGridTile(
                    category: cat,
                    isSelected: isSelected,
                    onTap: () => setState(() => _selectedCategoryId = cat.id),
                  );
                },
              ),
            const SizedBox(height: 16),

            // Payment Mode Chips
            const Text(
              'Payment Mode',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: _paymentModes.map((mode) {
                final isSelected = _selectedPaymentMode == mode.label;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          setState(() => _selectedPaymentMode = mode.label),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFF26B5B)
                              : AppTheme.cardWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFF26B5B)
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              mode.icon,
                              size: 15,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.textDark,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              mode.label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Note / Description
            const Text(
              'Note / Description',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Dinner with friends at café',
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),

            // Date
            const Text(
              'Date',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: AppTheme.textDark,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      DateFormatter.formatGroupHeader(_selectedDate),
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Gradient Save Button
            Container(
              height: 52,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryCoral.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Update Transaction' : 'Save Transaction',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _PastelCategoryGridTile extends StatelessWidget {
  final CategoryModel category;
  final bool isSelected;
  final VoidCallback onTap;

  const _PastelCategoryGridTile({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: category.color.withValues(alpha: isSelected ? 0.2 : 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? category.color
                : category.color.withValues(alpha: 0.28),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: category.color,
                shape: BoxShape.circle,
              ),
              child: Icon(category.icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

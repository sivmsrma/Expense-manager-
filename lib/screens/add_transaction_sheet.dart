import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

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
    (label: 'UPI', icon: Icons.qr_code_scanner_rounded),
    (label: 'Cash', icon: Icons.payments_rounded),
    (label: 'Card', icon: Icons.credit_card_rounded),
    (label: 'Bank', icon: Icons.account_balance_rounded),
  ];

  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _selectedType;
  int? _selectedCategoryId;
  late String _selectedPaymentMode;
  late DateTime _selectedDate;
  String? _merchantName;
  String? _paymentApp;
  bool _isSaving = false;
  bool _didInitCategory = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;

    _selectedType = existing?.type ?? widget.initialType ?? 'expense';
    _selectedPaymentMode =
        existing?.paymentMode ??
        widget.initialPaymentMode ??
        (widget.initialApp != null ? 'UPI' : 'UPI');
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
    if (!_didInitCategory) {
      _didInitCategory = true;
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
    final exists = list.any((c) => c.id == _selectedCategoryId);
    if (!exists) {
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
        const SnackBar(content: Text('Please enter a valid amount greater than 0')),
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
        paymentMode: _selectedPaymentMode,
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
      if (mounted) {
        setState(() => _isSaving = false);
      }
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
        color: AppTheme.bgLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEditing ? 'Edit Transaction' : 'Add Transaction',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Top Toggle: Expense / Income
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: Row(
                children: [
                  _TypeToggleButton(
                    label: 'Expense',
                    icon: Icons.arrow_upward_rounded,
                    isSelected: _selectedType == 'expense',
                    activeColor: AppTheme.expenseRed,
                    onTap: () => _onTypeChanged('expense'),
                  ),
                  _TypeToggleButton(
                    label: 'Income',
                    icon: Icons.arrow_downward_rounded,
                    isSelected: _selectedType == 'income',
                    activeColor: AppTheme.incomeGreen,
                    onTap: () => _onTypeChanged('income'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Bold ₹ Amount Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Amount',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '₹',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: _selectedType == 'expense'
                              ? AppTheme.expenseRed
                              : AppTheme.incomeGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          autofocus: !_isEditing && widget.initialAmount == null,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 34,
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
                    ],
                  ),
                  if (_merchantName != null || _paymentApp != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (_merchantName != null && _merchantName!.isNotEmpty)
                          Chip(
                            avatar: const Icon(Icons.storefront_rounded, size: 16),
                            label: Text(_merchantName!),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (_paymentApp != null && _paymentApp!.isNotEmpty)
                          Chip(
                            avatar: const Icon(Icons.apps_rounded, size: 16),
                            label: Text(_paymentApp!),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Category Picker
            const Text(
              'Category',
              style: TextStyle(
                color: AppTheme.textDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (categories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No categories available for this type.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              )
            else
              SizedBox(
                height: 102,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final isSelected = cat.id == _selectedCategoryId;
                    return _CategoryPickerCard(
                      category: cat,
                      isSelected: isSelected,
                      onTap: () {
                        setState(() => _selectedCategoryId = cat.id);
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 18),

            // Payment Mode Chips
            const Text(
              'Payment Mode',
              style: TextStyle(
                color: AppTheme.textDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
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
                      onTap: () {
                        setState(() => _selectedPaymentMode = mode.label);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppTheme.primaryGradient : null,
                          color: isSelected ? null : AppTheme.cardWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? Colors.transparent
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              mode.icon,
                              size: 18,
                              color: isSelected ? Colors.white : AppTheme.textMuted,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mode.label,
                              style: TextStyle(
                                fontSize: 12,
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
            const SizedBox(height: 18),

            // Date Picker & Note
            Row(
              children: [
                Expanded(
                  child: InkWell(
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
                            Icons.calendar_today_rounded,
                            size: 18,
                            color: AppTheme.primaryPurple,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              DateFormatter.formatGroupHeader(_selectedDate) ==
                                      'Today'
                                  ? 'Today (${DateFormatter.formatFullDate(_selectedDate)})'
                                  : DateFormatter.formatFullDate(_selectedDate),
                              style: const TextStyle(
                                color: AppTheme.textDark,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppTheme.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              maxLength: 100,
              decoration: const InputDecoration(
                hintText: 'Add a note (e.g. Lunch with team)',
                prefixIcon: Icon(
                  Icons.edit_note_rounded,
                  color: AppTheme.textMuted,
                ),
                counterText: '',
              ),
            ),
            const SizedBox(height: 20),

            // Gradient Save Button
            Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryCoral.withValues(alpha: 0.3),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveTransaction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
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

class _TypeToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _TypeToggleButton({
    required this.label,
    required this.icon,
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
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : AppTheme.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPickerCard extends StatelessWidget {
  final CategoryModel category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryPickerCard({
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
        width: 88,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? category.color.withValues(alpha: 0.14)
              : AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? category.color : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: isSelected ? 0.22 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(category.icon, color: category.color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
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


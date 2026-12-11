import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../state/finzy_store.dart';
import '../widgets/amount_input_field.dart';
import '../widgets/gradient_button.dart';
import '../widgets/modal_sheet_header.dart';
import '../widgets/type_segmented_toggle.dart';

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
  int? _selectedAccountId;
  int? _selectedTagId;
  String? _receiptPath;
  DateTime? _warrantyExpiry;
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
    _selectedAccountId = existing?.accountId;
    _selectedTagId = existing?.tagId;
    _receiptPath = existing?.receiptPath;
    _warrantyExpiry = existing?.warrantyExpiry;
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
      final store = FinzyScope.of(context);
      _selectedPaymentMode ??=
          widget.initialApp != null ? 'UPI' : store.defaultPaymentMode;
      _selectedAccountId ??= store.financeStore
              .defaultAccountForPaymentMode(_selectedPaymentMode!)
              ?.id ??
          (store.accounts.isNotEmpty ? store.accounts.first.id : null);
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

  Future<void> _pickDate({bool isWarranty = false}) async {
    final now = DateTime.now();
    final initial = isWarranty ? (_warrantyExpiry ?? now) : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (isWarranty) {
        _warrantyExpiry = picked;
      } else {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
          _selectedDate.second,
        );
      }
    });
  }

  Future<void> _pickReceiptImage() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select Receipt / Bill Image',
      type: FileType.image,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final docsDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory(p.join(docsDir.path, 'receipts'));
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }
    final ext = p.extension(picked.name).isEmpty
        ? '.jpg'
        : p.extension(picked.name);
    final destPath = p.join(
      receiptsDir.path,
      'receipt_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await File(destPath).writeAsBytes(bytes, flush: true);
    if (mounted) {
      setState(() => _receiptPath = destPath);
    }
  }

  void _previewReceipt() {
    if (_receiptPath == null) return;
    final file = File(_receiptPath!);
    if (!file.existsSync()) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Image.file(file, fit: BoxFit.contain),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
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
        accountId: _selectedAccountId,
        tagId: _selectedTagId,
        receiptPath: _receiptPath,
        warrantyExpiry: _warrantyExpiry,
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
      if (mounted) Navigator.of(context).pop();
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
            ModalSheetHeader(
              title: _isEditing ? 'Edit Transaction' : 'Add Transaction',
            ),
            const SizedBox(height: 8),

            TypeSegmentedToggle(
              selectedType: _selectedType,
              onChanged: _onTypeChanged,
            ),
            const SizedBox(height: 18),

            AmountInputField(
              controller: _amountController,
              caption: 'Amount',
              autofocus: !_isEditing && widget.initialAmount == null,
            ),
            if (_merchantName != null || _paymentApp != null) ...[
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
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
            const SizedBox(height: 16),

            const Text(
              'Category',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 10),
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
                      onTap: () => setState(() {
                        _selectedPaymentMode = mode.label;
                        final matched = FinzyScope.of(context)
                            .financeStore
                            .defaultAccountForPaymentMode(mode.label);
                        if (matched != null) {
                          _selectedAccountId = matched.id;
                        }
                      }),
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

            if (store.accounts.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Wallet / Account',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: store.accounts.map((acc) {
                    final selected = _selectedAccountId == acc.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(acc.icon, size: 16, color: acc.color),
                        label: Text(acc.name),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedAccountId = acc.id),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            if (store.tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Trip / Event Tag (Optional)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: store.tags.map((tag) {
                    final selected = _selectedTagId == tag.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(tag.name),
                        selected: selected,
                        onSelected: (_) => setState(
                          () => _selectedTagId = selected ? null : tag.id,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 14),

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

            const Text(
              'Date & Warranty',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _pickDate(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: AppTheme.textDark,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              DateFormatter.formatGroupHeader(_selectedDate),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _pickDate(isWarranty: true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: AppTheme.primaryPurple,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _warrantyExpiry == null
                                  ? 'Warranty (Opt.)'
                                  : DateFormatter.formatFullDate(
                                      _warrantyExpiry!,
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _warrantyExpiry == null
                                    ? AppTheme.textMuted
                                    : AppTheme.textDark,
                              ),
                            ),
                          ),
                          if (_warrantyExpiry != null)
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _warrantyExpiry = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Receipt Photo Attach
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickReceiptImage,
                  icon: const Icon(Icons.receipt_outlined, size: 18),
                  label: Text(
                    _receiptPath == null
                        ? 'Attach Receipt Photo'
                        : 'Change Receipt',
                  ),
                ),
                if (_receiptPath != null) ...[
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: _previewReceipt,
                    child: const Text('View'),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _receiptPath = null),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.expenseRed,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),

            GradientButton(
              label: _isEditing ? 'Update Transaction' : 'Save Transaction',
              isLoading: _isSaving,
              onPressed: _saveTransaction,
            ),
          ],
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

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/voucher_model.dart';
import '../state/finzy_store.dart';
import '../widgets/gradient_button.dart';
import '../widgets/modal_sheet_header.dart';

Future<void> showAddVoucherSheet(
  BuildContext context, {
  VoucherModel? existingVoucher,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddVoucherSheet(existingVoucher: existingVoucher),
  );
}

class AddVoucherSheet extends StatefulWidget {
  final VoucherModel? existingVoucher;

  const AddVoucherSheet({super.key, this.existingVoucher});

  @override
  State<AddVoucherSheet> createState() => _AddVoucherSheetState();
}

class _AddVoucherSheetState extends State<AddVoucherSheet> {
  late final TextEditingController _brandController;
  late final TextEditingController _titleController;
  late final TextEditingController _codeController;
  late final TextEditingController _valueController;
  late final TextEditingController _discountController;
  late final TextEditingController _noteController;

  late String _category;
  late DateTime _expiryDate;
  late int _remindDaysBefore;
  late int _colorHex;
  bool _isSaving = false;

  bool get _isEditing => widget.existingVoucher != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingVoucher;
    _brandController = TextEditingController(text: e?.brand ?? '');
    _titleController = TextEditingController(text: e?.title ?? '');
    _codeController = TextEditingController(text: e?.code ?? '');
    _valueController = TextEditingController(
      text: e?.valueAmount != null
          ? (e!.valueAmount! == e.valueAmount!.truncateToDouble()
              ? e.valueAmount!.toStringAsFixed(0)
              : e.valueAmount!.toStringAsFixed(2))
          : '',
    );
    _discountController = TextEditingController(text: e?.discountLabel ?? '');
    _noteController = TextEditingController(text: e?.note ?? '');

    _category = e?.category ?? VoucherModel.voucherCategories.first;
    _expiryDate = e?.expiryDate ?? DateTime.now().add(const Duration(days: 14));
    _remindDaysBefore = e?.remindDaysBefore ?? 3;
    _colorHex = e?.colorHex ?? VoucherModel.colorPalette.first;
  }

  @override
  void dispose() {
    _brandController.dispose();
    _titleController.dispose();
    _codeController.dispose();
    _valueController.dispose();
    _discountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  Future<void> _save() async {
    final brand = _brandController.text.trim();
    final title = _titleController.text.trim();
    if (brand.isEmpty || title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both Brand and Voucher Title.'),
        ),
      );
      return;
    }

    final rawVal = _valueController.text.trim().replaceAll(',', '');
    double? valueAmount;
    if (rawVal.isNotEmpty) {
      valueAmount = double.tryParse(rawVal);
      if (valueAmount == null || valueAmount < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid voucher value.'),
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final store = FinzyScope.of(context);
      final e = widget.existingVoucher;
      final codeText = _codeController.text.trim().toUpperCase();
      final discountText = _discountController.text.trim();
      final noteText = _noteController.text.trim();

      final model = VoucherModel(
        id: e?.id,
        brand: brand,
        title: title,
        code: codeText.isEmpty ? null : codeText,
        valueAmount: valueAmount,
        discountLabel: discountText.isEmpty ? null : discountText,
        category: _category,
        expiryDate: _expiryDate,
        status: e?.isRedeemed == true ? 'redeemed' : 'active',
        remindDaysBefore: _remindDaysBefore,
        colorHex: _colorHex,
        note: noteText.isEmpty ? null : noteText,
        createdAt: e?.createdAt,
      );

      if (_isEditing) {
        await store.updateVoucher(model);
      } else {
        await store.addVoucher(model);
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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ModalSheetHeader(
              title: _isEditing ? 'Edit Voucher / Coupon' : 'Add Voucher / Coupon',
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _brandController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Brand / Store',
                      hintText: 'e.g. Amazon, Swiggy',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _codeController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Coupon Code',
                      hintText: 'e.g. SAVE250',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Offer / Voucher Title',
                hintText: 'e.g. Gift Card or Flat ₹150 Off on Orders ₹499+',
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _valueController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Value (₹) Optional',
                      hintText: '500',
                      prefixText: '₹ ',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _discountController,
                    decoration: const InputDecoration(
                      labelText: 'Offer Badge',
                      hintText: 'e.g. 20% OFF',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            const Text(
              'Category',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: VoucherModel.voucherCategories.map((cat) {
                final selected = _category == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            const Text(
              'Expiry Date',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickExpiryDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.bgLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event_available_rounded,
                      size: 18,
                      color: AppTheme.primaryPurple,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      DateFormatter.formatFullDate(_expiryDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Change',
                      style: TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Expiry Alerts Start',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final opt in const [
                  (days: 3, label: '3 days before'),
                  (days: 5, label: '5 days before'),
                  (days: 1, label: '1 day before'),
                  (days: -1, label: 'Muted'),
                ])
                  ChoiceChip(
                    label: Text(opt.label),
                    selected: _remindDaysBefore == opt.days,
                    onSelected: (_) =>
                        setState(() => _remindDaysBefore = opt.days),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Alerts run at 9:00 AM & 6:00 PM (max 2 notifications per day for vouchers).',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),

            const Text(
              'Card Accent',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: VoucherModel.colorPalette.map((hex) {
                final sel = _colorHex == hex;
                return GestureDetector(
                  onTap: () => setState(() => _colorHex = hex),
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: Color(hex),
                    child: sel
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _noteController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Terms / Notes (Optional)',
                hintText: 'e.g. Valid on minimum order ₹500',
              ),
            ),
            const SizedBox(height: 20),

            GradientButton(
              label: _isEditing ? 'Update Voucher' : 'Save Voucher',
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

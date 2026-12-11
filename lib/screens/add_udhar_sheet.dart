import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/udhar_model.dart';
import '../state/finzy_store.dart';

Future<void> showAddUdharSheet(
  BuildContext context, {
  UdharModel? existingUdhar,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AddUdharSheet(existingUdhar: existingUdhar),
  );
}

class AddUdharSheet extends StatefulWidget {
  final UdharModel? existingUdhar;

  const AddUdharSheet({super.key, this.existingUdhar});

  @override
  State<AddUdharSheet> createState() => _AddUdharSheetState();
}

class _AddUdharSheetState extends State<AddUdharSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _personController;
  late final TextEditingController _noteController;

  late String _type; // 'given' | 'taken'
  late DateTime _date;
  DateTime? _dueDate;
  late bool _affectBalance;
  bool _isSaving = false;

  bool get _isEditing => widget.existingUdhar != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingUdhar;
    _type = existing?.type ?? 'given';
    _date = existing?.date ?? DateTime.now();
    _dueDate = existing?.dueDate;
    _affectBalance = existing?.affectBalance ?? true;

    _amountController = TextEditingController(
      text: existing != null
          ? (existing.amount == existing.amount.truncateToDouble()
                ? existing.amount.toStringAsFixed(0)
                : existing.amount.toStringAsFixed(2))
          : '',
    );
    _personController = TextEditingController(text: existing?.personName ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _personController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isDueDate}) async {
    final now = DateTime.now();
    final initial = isDueDate ? (_dueDate ?? now) : _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (isDueDate) {
        _dueDate = picked;
      } else {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      }
    });
  }

  Future<void> _save() async {
    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final amount = double.tryParse(rawAmount);
    final person = _personController.text.trim();

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount > 0.')),
      );
      return;
    }
    if (person.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your friend's name.")),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final store = FinzyScope.of(context);
      final existing = widget.existingUdhar;
      final note = _noteController.text.trim();

      final entry = UdharModel(
        id: existing?.id,
        personName: person,
        amount: amount,
        type: _type,
        note: note.isEmpty ? null : note,
        date: _date,
        dueDate: _dueDate,
        status: existing?.status ?? 'pending',
        settledAt: existing?.settledAt,
        affectBalance: _affectBalance,
      );

      if (_isEditing) {
        await store.updateUdhar(entry);
      } else {
        await store.addUdhar(entry);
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
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Entry' : 'Add Entry',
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

            // Lent (Given) vs Borrowed (Taken)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  _UdharTypePill(
                    label: 'Lent (Given)',
                    isSelected: _type == 'given',
                    activeColor: AppTheme.incomeGreen,
                    onTap: () => setState(() => _type = 'given'),
                  ),
                  _UdharTypePill(
                    label: 'Borrowed (Taken)',
                    isSelected: _type == 'taken',
                    activeColor: const Color(0xFFF26B5B),
                    onTap: () => setState(() => _type = 'taken'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bold ₹ Amount
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '₹',
                      style: TextStyle(
                        fontSize: 38,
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
                          autofocus: !_isEditing,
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
                            fontSize: 38,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 38,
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
                Text(
                  _type == 'given'
                      ? 'Money you lent (to receive back)'
                      : 'Money you borrowed (to pay back)',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            const Text(
              'Friend / Person Name',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _personController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'e.g. Aman, Rahul',
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                  color: AppTheme.primaryPurple,
                ),
              ),
            ),
            const SizedBox(height: 14),

            const Text(
              'Note / Reason',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'e.g. Dinner split, Cab fare',
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),

            // Date & Due Date row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _pickDate(isDueDate: false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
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
                              DateFormatter.formatFullDate(_date),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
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
                    onTap: () => _pickDate(isDueDate: true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_available_outlined,
                            size: 16,
                            color: AppTheme.primaryPurple,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _dueDate == null
                                  ? 'Due Date (Opt.)'
                                  : DateFormatter.formatFullDate(_dueDate!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _dueDate == null
                                    ? AppTheme.textMuted
                                    : AppTheme.textDark,
                              ),
                            ),
                          ),
                          if (_dueDate != null)
                            GestureDetector(
                              onTap: () => setState(() => _dueDate = null),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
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

            // Reflect in Total Balance toggle
            Container(
              decoration: BoxDecoration(
                color: AppTheme.bgLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: SwitchListTile(
                value: _affectBalance,
                onChanged: (val) => setState(() => _affectBalance = val),
                activeThumbColor: AppTheme.primaryPurple,
                title: const Text(
                  'Reflect in Total Balance',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                subtitle: const Text(
                  'Adjusts available balance while pending & restores automatically when settled',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 18),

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
                onPressed: _isSaving ? null : _save,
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
                        _isEditing ? 'Update Entry' : 'Save Entry',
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

class _UdharTypePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _UdharTypePill({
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
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

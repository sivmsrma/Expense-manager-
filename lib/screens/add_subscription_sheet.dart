import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/subscription_model.dart';
import '../state/finzy_store.dart';

Future<void> showAddSubscriptionSheet(
  BuildContext context, {
  SubscriptionModel? existingSubscription,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        AddSubscriptionSheet(existingSubscription: existingSubscription),
  );
}

class AddSubscriptionSheet extends StatefulWidget {
  final SubscriptionModel? existingSubscription;

  const AddSubscriptionSheet({super.key, this.existingSubscription});

  @override
  State<AddSubscriptionSheet> createState() => _AddSubscriptionSheetState();
}

class _AddSubscriptionSheetState extends State<AddSubscriptionSheet> {
  static const List<({String key, String label})> _cycles = [
    (key: 'monthly', label: 'Monthly'),
    (key: 'quarterly', label: 'Quarterly'),
    (key: 'yearly', label: 'Yearly'),
    (key: 'custom', label: 'Custom'),
  ];

  static const List<({int days, String label})> _reminderOptions = [
    (days: -1, label: 'Off'),
    (days: 0, label: 'Same day'),
    (days: 1, label: '1d before'),
    (days: 3, label: '3d before'),
    (days: 7, label: '7d before'),
  ];

  static const List<String> _paymentModes = ['UPI', 'Card', 'Bank', 'Cash'];
  static const List<({String key, String label})> _statuses = [
    (key: 'active', label: 'Active'),
    (key: 'paused', label: 'Paused'),
    (key: 'cancelled', label: 'Cancelled'),
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _serviceKey;
  late String _entryKind;
  late int _colorHex;
  late String _billingCycle;
  late DateTime _startDate;
  late DateTime _expiryDate;
  late int _remindDaysBefore;
  late bool _autoRenew;
  late String _status;
  String? _paymentMode;
  bool _isSaving = false;
  bool _didInit = false;

  bool get _isEditing => widget.existingSubscription != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSubscription;
    final firstPreset = SubscriptionModel.presets.first;

    _serviceKey = existing?.serviceKey ?? firstPreset.key;
    _entryKind = existing?.entryKind ?? firstPreset.defaultKind;
    _colorHex = existing?.colorHex ?? firstPreset.colorHex;
    _billingCycle = existing?.billingCycle ?? firstPreset.defaultCycle;
    _startDate = existing?.startDate ?? DateTime.now();
    _expiryDate =
        existing?.expiryDate ?? _defaultExpiryFor(_startDate, _billingCycle);
    _remindDaysBefore = existing?.remindDaysBefore ?? 3;
    _autoRenew = existing?.autoRenew ?? true;
    _status = existing?.status ?? 'active';
    _paymentMode = existing?.paymentMode;

    _nameController = TextEditingController(
      text: existing?.name ?? firstPreset.name,
    );
    final startAmount = existing?.amount ?? firstPreset.defaultAmount;
    _amountController = TextEditingController(
      text: startAmount == startAmount.truncateToDouble()
          ? startAmount.toStringAsFixed(0)
          : startAmount.toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _didInit = true;
      _paymentMode ??= FinzyScope.of(context).defaultPaymentMode;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  DateTime _defaultExpiryFor(DateTime start, String cycle) {
    final seed = SubscriptionModel(
      name: '',
      serviceKey: 'custom',
      colorHex: 0xFFFF6B6B,
      amount: 0,
      billingCycle: cycle,
      startDate: start,
      expiryDate: start,
    );
    return seed.computeNextExpiryDate();
  }

  void _applyPreset(SubscriptionPreset preset) {
    setState(() {
      _serviceKey = preset.key;
      _entryKind = preset.defaultKind;
      _colorHex = preset.colorHex;
      if (!_isEditing) {
        _nameController.text =
            preset.key == 'custom' ? '' : preset.name;
        _amountController.text =
            preset.defaultAmount == preset.defaultAmount.truncateToDouble()
                ? preset.defaultAmount.toStringAsFixed(0)
                : preset.defaultAmount.toStringAsFixed(2);
        _billingCycle = preset.defaultCycle;
        _expiryDate = _defaultExpiryFor(_startDate, _billingCycle);
      }
    });
  }

  Future<void> _pickDate({required bool isExpiry}) async {
    final now = DateTime.now();
    final initial = isExpiry ? _expiryDate : _startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (isExpiry) {
        _expiryDate = picked;
      } else {
        _startDate = picked;
        if (!_isEditing) {
          _expiryDate = _defaultExpiryFor(_startDate, _billingCycle);
        }
      }
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final rawAmount = _amountController.text.trim().replaceAll(',', '');
    final amount = double.tryParse(rawAmount);

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a service or OTT name.')),
      );
      return;
    }
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount > 0.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final store = FinzyScope.of(context);
      final noteText = _noteController.text.trim();
      final sub = SubscriptionModel(
        id: widget.existingSubscription?.id,
        name: name,
        serviceKey: _serviceKey,
        entryKind: _entryKind,
        colorHex: _colorHex,
        amount: amount,
        billingCycle: _billingCycle,
        startDate: _startDate,
        expiryDate: _expiryDate,
        remindDaysBefore: _remindDaysBefore,
        autoRenew: _autoRenew,
        paymentMode: _paymentMode ?? 'UPI',
        status: _status,
        note: noteText.isEmpty ? null : noteText,
      );

      if (_isEditing) {
        await store.updateSubscription(sub);
      } else {
        await store.addSubscription(sub);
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
                    _isEditing ? 'Edit Subscription' : 'Add Subscription',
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
            const SizedBox(height: 10),

            // Quick OTT & Service Presets
            const Text(
              'Service Preset',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: SubscriptionModel.presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final preset = SubscriptionModel.presets[index];
                  final selected = _serviceKey == preset.key;
                  final color = Color(preset.colorHex);
                  final icon = SubscriptionModel.serviceIcons[preset.key] ??
                      Icons.subscriptions_rounded;
                  return GestureDetector(
                    onTap: () => _applyPreset(preset),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? color.withValues(alpha: 0.16)
                            : AppTheme.bgLight,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? color : Colors.grey.shade200,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 17, color: color),
                          const SizedBox(width: 6),
                          Text(
                            preset.name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Amount Input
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
                const Text(
                  'Plan Amount',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Service Name
            const Text(
              'Subscription Name',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'e.g. Netflix, Spotify, Broadband',
                prefixIcon: Icon(
                  SubscriptionModel.serviceIcons[_serviceKey] ??
                      Icons.subscriptions_rounded,
                  color: Color(_colorHex),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Billing Cycle
            const Text(
              'Billing Cycle',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: _cycles.map((cycle) {
                final selected = _billingCycle == cycle.key;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _billingCycle = cycle.key;
                          if (!_isEditing) {
                            _expiryDate =
                                _defaultExpiryFor(_startDate, _billingCycle);
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          gradient: selected ? AppTheme.primaryGradient : null,
                          color: selected ? null : AppTheme.bgLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cycle.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppTheme.textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Start & Expiry Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Start Date',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _pickDate(isExpiry: false),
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
                                size: 15,
                                color: AppTheme.textDark,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  DateFormatter.formatFullDate(_startDate),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Expiry / Renewal Date',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _pickDate(isExpiry: true),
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
                                Icons.event_outlined,
                                size: 15,
                                color: AppTheme.primaryPurple,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  DateFormatter.formatFullDate(_expiryDate),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Expiry Notification Timing
            const Text(
              'Expiry Notification Alert',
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
                children: _reminderOptions.map((opt) {
                  final selected = _remindDaysBefore == opt.days;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _remindDaysBefore = opt.days),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.primaryPurple
                              : AppTheme.bgLight,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppTheme.textDark,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // Payment Mode
            const Text(
              'Payment Mode',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: _paymentModes.map((mode) {
                final selected = _paymentMode == mode;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () => setState(() => _paymentMode = mode),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFF26B5B)
                              : AppTheme.bgLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          mode,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppTheme.textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            if (_isEditing) ...[
              const SizedBox(height: 14),
              const Text(
                'Status',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: _statuses.map((st) {
                  final selected = _status == st.key;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setState(() => _status = st.key),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.textDark
                                : AppTheme.bgLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            st.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color:
                                  selected ? Colors.white : AppTheme.textDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: AppTheme.bgLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: SwitchListTile(
                value: _autoRenew,
                onChanged: (val) => setState(() => _autoRenew = val),
                activeThumbColor: AppTheme.primaryPurple,
                title: const Text(
                  'Auto-Renew Enabled',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                subtitle: const Text(
                  'Reminder notifies you before automatic charge',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _noteController,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Note (e.g. Family plan shared with 3 people)',
                counterText: '',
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
                        _isEditing
                            ? 'Update Subscription'
                            : 'Save Subscription',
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

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/backup_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/pdf_report_service.dart';
import '../core/services/pin_lock_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../state/finzy_store.dart';
import 'budgets_screen.dart';
import 'category_manager_screen.dart';
import 'goals_screen.dart';
import 's24_studio/intruder_logs_screen.dart';
import 's24_studio/s24_studio_screen.dart';
import 'subscriptions_screen.dart';
import 'vouchers_screen.dart';
import 'wallets_tags_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isBusy = false;

  Rect? _shareOriginRect() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _exportCsv(FinzyStore store) async {
    if (store.transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions available to export.')),
      );
      return;
    }
    final origin = _shareOriginRect();
    setState(() => _isBusy = true);
    try {
      await BackupService.exportTransactionsCsv(
        transactions: store.transactions,
        categoryMap: store.categoryById,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportMonthlyPdf(FinzyStore store) async {
    final origin = _shareOriginRect();
    setState(() => _isBusy = true);
    try {
      await PdfReportService.generateAndShareMonthlyReport(
        userName: store.userName,
        month: DateTime.now(),
        transactions: store.transactions,
        categoryMap: store.categoryById,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF report failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _showBackupFormatSheet(FinzyStore store) async {
    final origin = _shareOriginRect();
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Export Local Backup',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Save a copy to Files, Drive, or another device.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(
                  Icons.data_object_rounded,
                  color: Color(0xFF42A5F5),
                ),
                title: const Text('JSON Backup (.json)'),
                subtitle: const Text(
                  'Includes profile, wallets, budgets, goals, transactions, lending & subscriptions',
                ),
                onTap: () => Navigator.of(ctx).pop('json'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.storage_rounded,
                  color: AppTheme.primaryCoral,
                ),
                title: const Text('SQLite Database (.db)'),
                subtitle: const Text('Raw local SQLite database file'),
                onTap: () => Navigator.of(ctx).pop('db'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !mounted) return;
    setState(() => _isBusy = true);
    try {
      if (choice == 'json') {
        await BackupService.exportJsonBackup(
          sharePositionOrigin: origin,
          profile: store.profile,
        );
      } else {
        await BackupService.exportSqliteBackup(sharePositionOrigin: origin);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _restoreBackup(FinzyStore store) async {
    final picked = await BackupService.pickBackupFile();
    if (picked == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Data?'),
        content: Text(
          'Restoring "${picked.name}" will replace your current local data. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final summary = await BackupService.restoreFromPlatformFile(picked);
      await store.loadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restored ${summary.format}: ${summary.categoriesCount ?? 0} categories, ${summary.transactionsCount ?? 0} transactions.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _pickDefaultPaymentMode(FinzyStore store) async {
    const modes = ['UPI', 'Cash', 'Card', 'Bank'];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Default Payment Mode',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...modes.map(
                (mode) => ListTile(
                  title: Text(mode),
                  trailing: store.defaultPaymentMode == mode
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryPurple,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(mode),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) await store.setDefaultPaymentMode(chosen);
  }

  Future<void> _pickGradientTheme(FinzyStore store) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gradient Theme',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ...AppTheme.presets.map(
                (preset) => ListTile(
                  leading: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: preset.gradient,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(preset.name),
                  trailing: store.profileStore.themeKey == preset.key
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: preset.secondary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(preset.key),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) {
      await store.updateProfile(themeKey: chosen);
    }
  }

  Future<void> _configureAppLock(FinzyStore store) async {
    final profileStore = store.profileStore;
    final bioAvailable = await PinLockService.isBiometricAvailable();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Security & App Lock',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.pin_outlined),
                title: Text(
                  profileStore.hasPinLock ? 'Change 4-Digit PIN' : 'Set 4-Digit PIN',
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await _promptSetPin(profileStore);
                },
              ),
              if (bioAvailable)
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded),
                  title: const Text('Fingerprint / Face ID'),
                  value: profileStore.biometricEnabled,
                  onChanged: (val) async {
                    await profileStore.setBiometricEnabled(val);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
              if (profileStore.isAppLockEnabled)
                ListTile(
                  leading: const Icon(
                    Icons.lock_open_rounded,
                    color: AppTheme.expenseRed,
                  ),
                  title: const Text(
                    'Disable App Lock',
                    style: TextStyle(color: AppTheme.expenseRed),
                  ),
                  onTap: () async {
                    await profileStore.disableAppLock();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _promptSetPin(ProfileStore profileStore) async {
    final controller = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set 4-Digit PIN'),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: '4-digit PIN',
            counterText: '',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
    if (saved == true && controller.text.length == 4) {
      await profileStore.setPinLock(controller.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('4-digit App Lock PIN enabled.')),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _editProfileAndOpeningBalance(FinzyStore store) async {
    final nameController = TextEditingController(text: store.userName);

    double initialForType(String type) {
      final matches = store.accounts.where((a) => a.type == type);
      if (matches.isEmpty) return 0;
      return matches.fold<double>(0, (sum, a) => sum + a.initialBalance);
    }

    String fmtInit(double val) => val == val.truncateToDouble()
        ? val.toStringAsFixed(0)
        : val.toStringAsFixed(2);

    final cashCtrl = TextEditingController(
      text: fmtInit(initialForType('cash')),
    );
    final bankCtrl = TextEditingController(
      text: fmtInit(initialForType('bank')),
    );
    final upiCtrl = TextEditingController(
      text: fmtInit(initialForType('upi')),
    );
    final cardCtrl = TextEditingController(
      text: fmtInit(initialForType('card')),
    );

    double parseCtrl(TextEditingController c) {
      final raw = c.text.trim().replaceAll(',', '');
      if (raw.isEmpty) return 0;
      final parsed = double.tryParse(raw);
      return (parsed != null && parsed >= 0) ? parsed : 0;
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final total = parseCtrl(cashCtrl) +
              parseCtrl(bankCtrl) +
              parseCtrl(upiCtrl) +
              parseCtrl(cardCtrl);
          Widget modeField(String label, TextEditingController ctrl) =>
              TextField(
                controller: ctrl,
                onChanged: (_) => setDlg(() {}),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: label,
                  prefixText: '₹ ',
                  isDense: true,
                ),
              );

          return AlertDialog(
            title: const Text('Profile & Opening Balances'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Display Name',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Opening by Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Total: ${CurrencyFormatter.format(total)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppTheme.incomeGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  modeField('Cash in Hand', cashCtrl),
                  const SizedBox(height: 8),
                  modeField('Bank Account', bankCtrl),
                  const SizedBox(height: 8),
                  modeField('UPI Wallet', upiCtrl),
                  const SizedBox(height: 8),
                  modeField('Credit Card', cardCtrl),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      final name = nameController.text.trim();
      await store.updateMultiModeOpeningBalances(
        name: name.isEmpty ? store.userName : name,
        balancesByType: {
          'cash': parseCtrl(cashCtrl),
          'bank': parseCtrl(bankCtrl),
          'upi': parseCtrl(upiCtrl),
          'card': parseCtrl(cardCtrl),
        },
      );
    }

    nameController.dispose();
    cashCtrl.dispose();
    bankCtrl.dispose();
    upiCtrl.dispose();
    cardCtrl.dispose();
  }

  Future<void> _showStorageDialog() async {
    final info = await BackupService.getStorageInfo();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Local Storage & Privacy'),
        content: Text(
          '• Storage Engine: On-device SQLite (WAL)\n'
          '• Categories: ${info.categoryCount}\n'
          '• Transactions: ${info.transactionCount}\n'
          '• Lending Entries: ${info.udharCount}\n'
          '• Subscriptions / Bills: ${info.subscriptionCount}\n'
          '• Vouchers & Coupons: ${info.voucherCount}\n'
          '• Database Size: ${info.formattedSize}\n\n'
          'Finzy is 100% offline. No data ever leaves your device unless you export a backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Settings & Profile'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => _editProfileAndOpeningBalance(store),
              child: CircleAvatar(
                radius: 18,
                backgroundColor:
                    profile.themePreset.secondary.withValues(alpha: 0.16),
                child: Text(
                  store.userName[0].toUpperCase(),
                  style: TextStyle(
                    color: profile.themePreset.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _SettingsSectionCard(
                  title: 'Profile & Planning',
                  children: [
                    _SettingsRow(
                      icon: Icons.person_outline_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'Profile & Opening Balance',
                      trailingText:
                          '${store.userName} • ${CurrencyFormatter.format(store.openingBalance)}',
                      onTap: () => _editProfileAndOpeningBalance(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.grid_view_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'Manage Categories',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CategoryManagerScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: const Color(0xFF42A5F5),
                      title: 'Wallets, Templates & Tags',
                      trailingText: '${store.accounts.length} wallets',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WalletsTagsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.pie_chart_outline_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'Monthly Budgets',
                      trailingText: '${store.budgets.length} active',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BudgetsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.savings_outlined,
                      iconColor: AppTheme.incomeGreen,
                      title: 'Savings Goals',
                      trailingText: '${store.goals.length} goals',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GoalsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.subscriptions_rounded,
                      iconColor: AppTheme.primaryCoral,
                      title: 'OTTs, EMIs & Card Bills',
                      trailingText: '${store.subscriptions.length} saved',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SubscriptionsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.confirmation_number_outlined,
                      iconColor: const Color(0xFFFFA726),
                      title: 'Vouchers & Coupons',
                      trailingText: store.expiringSoonVouchers.isNotEmpty
                          ? '${store.expiringSoonVouchers.length} expiring'
                          : '${store.activeVouchers.length} active',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const VouchersScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.credit_card_rounded,
                      iconColor: AppTheme.primaryCoral,
                      title: 'Default Payment Mode',
                      trailingText: store.defaultPaymentMode,
                      onTap: () => _pickDefaultPaymentMode(store),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                _SettingsSectionCard(
                  title: 'Data, Reports & Backup',
                  children: [
                    _SettingsRow(
                      icon: Icons.picture_as_pdf_outlined,
                      iconColor: AppTheme.expenseRed,
                      title: 'Export Monthly PDF Report',
                      onTap: _isBusy ? null : () => _exportMonthlyPdf(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.table_chart_rounded,
                      iconColor: const Color(0xFF26A69A),
                      title: 'Export to CSV / Excel',
                      onTap: _isBusy ? null : () => _exportCsv(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.backup_rounded,
                      iconColor: const Color(0xFF42A5F5),
                      title: 'Local Backup (JSON / DB)',
                      onTap: _isBusy
                          ? null
                          : () => _showBackupFormatSheet(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.history_rounded,
                      iconColor: const Color(0xFFFFB74D),
                      title: 'Restore Data',
                      onTap: _isBusy ? null : () => _restoreBackup(store),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                _SettingsSectionCard(
                  title: 'Security, S24 Studio & App Info',
                  children: [
                    _SettingsRow(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'S24 Studio (Wallpapers, Charging, Widgets, Icons)',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const S24StudioScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.shield_outlined,
                      iconColor: AppTheme.expenseRed,
                      title: 'Intruder Security & Lock Audit',
                      trailingText: profile.unacknowledgedSecurityCount > 0
                          ? '${profile.unacknowledgedSecurityCount} new'
                          : '${profile.securityEvents.length} logs',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const IntruderLogsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.lock_outline_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'App Lock (PIN / Biometrics)',
                      trailingText: profile.isAppLockEnabled ? 'On' : 'Off',
                      onTap: () => _configureAppLock(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.palette_rounded,
                      iconColor: profile.themePreset.primary,
                      title: 'Gradient Theme',
                      trailingText: profile.themePreset.name,
                      onTap: () => _pickGradientTheme(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.notifications_active_outlined,
                      iconColor: AppTheme.warningAmber,
                      title: 'Test Notification Alert',
                      onTap: () async {
                        final granted = await NotificationService.instance
                            .sendTestNotification();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? 'Test notification sent!'
                                  : 'Triggered test alert. Check device notification settings if hidden.',
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.sd_storage_rounded,
                      iconColor: const Color(0xFF26A69A),
                      title: 'Storage & Privacy',
                      trailingText: '${store.transactions.length} txns',
                      onTap: _showStorageDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'Version 1.0.0 • Made with Flutter',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ),
              ],
            ),
            if (_isBusy)
              Container(
                color: Colors.black.withValues(alpha: 0.14),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: Material(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? trailingText;
  final VoidCallback? onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.trailingText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 19),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 14,
          color: AppTheme.textDark,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                trailingText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppTheme.textMuted,
          ),
        ],
      ),
    );
  }
}

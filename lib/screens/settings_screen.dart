import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/backup_service.dart';
import '../core/services/notification_service.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../state/finzy_store.dart';
import 'category_manager_screen.dart';
import 'subscriptions_screen.dart';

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
                  'Includes profile, categories, transactions, lending & subscriptions',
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
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryPurple,
            ),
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
              'Restored ${summary.format}: ${summary.categoriesCount ?? 0} categories, ${summary.transactionsCount ?? 0} transactions, ${summary.udharCount ?? 0} lending, ${summary.subscriptionsCount ?? 0} subscriptions.',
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
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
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
    if (chosen != null) {
      await store.setDefaultPaymentMode(chosen);
    }
  }

  Future<void> _editProfileAndOpeningBalance(FinzyStore store) async {
    final nameController = TextEditingController(text: store.userName);
    final balanceController = TextEditingController(
      text: store.openingBalance == store.openingBalance.truncateToDouble()
          ? store.openingBalance.toStringAsFixed(0)
          : store.openingBalance.toStringAsFixed(2),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Profile & Opening Balance'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Display Name',
                hintText: 'Enter your name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: balanceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Opening Balance (₹)',
                hintText: '0',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryPurple,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final name = nameController.text.trim();
      final rawBal = balanceController.text.trim().replaceAll(',', '');
      final parsedBal = rawBal.isEmpty ? 0.0 : double.tryParse(rawBal);
      await store.updateProfile(
        name: name.isEmpty ? store.userName : name,
        openingBalance: parsedBal != null && parsedBal >= 0
            ? parsedBal
            : store.openingBalance,
      );
    }

    nameController.dispose();
    balanceController.dispose();
  }

  Future<void> _showStorageDialog() async {
    final info = await BackupService.getStorageInfo();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Local Storage & Privacy'),
        content: Text(
          '• Storage Engine: On-device SQLite\n'
          '• Categories: ${info.categoryCount}\n'
          '• Transactions: ${info.transactionCount}\n'
          '• Lending Entries: ${info.udharCount}\n'
          '• Subscriptions: ${info.subscriptionCount}\n'
          '• Database Size: ${info.formattedSize}\n\n'
          'Finzy is 100% offline. No data ever leaves your phone unless you explicitly export or share a backup.',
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
                backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.16),
                child: Text(
                  store.userName[0].toUpperCase(),
                  style: const TextStyle(
                    color: AppTheme.primaryPurple,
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
                // Card 1: Profile & Preferences
                _SettingsSectionCard(
                  title: 'Profile & Preferences',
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
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CategoryManagerScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.subscriptions_rounded,
                      iconColor: AppTheme.primaryCoral,
                      title: 'OTTs & Subscriptions',
                      trailingText: '${store.subscriptions.length} saved',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SubscriptionsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.notifications_active_outlined,
                      iconColor: const Color(0xFFF59E0B),
                      title: 'Test Expiry Notification',
                      onTap: () async {
                        final granted = await NotificationService.instance
                            .sendTestNotification();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              granted
                                  ? 'Test notification sent!'
                                  : 'Triggered test alert. Verify notification permission in Settings if not visible.',
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.credit_card_rounded,
                      iconColor: AppTheme.primaryCoral,
                      title: 'Default Payment Mode',
                      trailingText: store.defaultPaymentMode,
                      onTap: () => _pickDefaultPaymentMode(store),
                    ),
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.currency_rupee_rounded,
                      iconColor: AppTheme.incomeGreen,
                      title: 'Currency',
                      trailingText: 'Indian Rupee (₹ INR)',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Currency is configured to ₹ INR (en_IN).',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Card 2: Data & Backup
                _SettingsSectionCard(
                  title: 'Data & Backup',
                  children: [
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
                      onTap:
                          _isBusy ? null : () => _showBackupFormatSheet(store),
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

                // Card 3: App Info & Appearance
                _SettingsSectionCard(
                  title: 'App Info & Appearance',
                  children: [
                    _SettingsRow(
                      icon: Icons.palette_rounded,
                      iconColor: AppTheme.primaryPurple,
                      title: 'App Theme',
                      trailingText: 'Light Mode',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Finzy uses Bright Light Mode.'),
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
                    const Divider(height: 1, indent: 60),
                    _SettingsRow(
                      icon: Icons.favorite_rounded,
                      iconColor: const Color(0xFFEC407A),
                      title: 'About & Support',
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'Finzy',
                          applicationVersion: '1.0.0',
                          applicationLegalese:
                              '100% Offline Local-First Expense Manager',
                        );
                      },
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
                style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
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

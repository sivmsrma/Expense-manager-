import 'package:material_ui/material_ui.dart';

import '../core/services/backup_service.dart';
import '../core/theme/app_theme.dart';
import '../state/finzy_store.dart';
import 'category_manager_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isBusy = false;

  Future<void> _exportCsv(FinzyStore store) async {
    if (store.transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions available to export.')),
      );
      return;
    }
    setState(() => _isBusy = true);
    try {
      await BackupService.exportTransactionsCsv(
        transactions: store.transactions,
        categoryMap: store.categoryById,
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

  Future<void> _exportJson() async {
    setState(() => _isBusy = true);
    try {
      await BackupService.exportJsonBackup();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('JSON backup failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _exportDb() async {
    setState(() => _isBusy = true);
    try {
      await BackupService.exportSqliteBackup();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('SQLite export failed: $e')),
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
        title: const Text('Restore Backup?'),
        content: Text(
          'Restoring "${picked.name}" will replace your current local categories and transactions. Continue?',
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

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);

    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              const Text(
                'Settings & Backup',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 18),

              // Manage Categories
              const _SectionHeader(title: 'Customization'),
              const SizedBox(height: 8),
              _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.category_rounded,
                    iconColor: AppTheme.primaryPurple,
                    title: 'Manage Categories',
                    subtitle:
                        '${store.expenseCategories.length} Expense • ${store.incomeCategories.length} Income',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CategoryManagerScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Export & Local Backup
              const _SectionHeader(title: 'Export & Backup'),
              const SizedBox(height: 8),
              _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.table_chart_rounded,
                    iconColor: AppTheme.incomeGreen,
                    title: 'Export to CSV',
                    subtitle: 'Share spreadsheet for Excel or Google Sheets',
                    onTap: _isBusy ? null : () => _exportCsv(store),
                  ),
                  const Divider(height: 1, indent: 68),
                  _SettingsTile(
                    icon: Icons.data_object_rounded,
                    iconColor: const Color(0xFF42A5F5),
                    title: 'Export JSON Backup',
                    subtitle: 'Full portable backup for switching devices',
                    onTap: _isBusy ? null : _exportJson,
                  ),
                  const Divider(height: 1, indent: 68),
                  _SettingsTile(
                    icon: Icons.storage_rounded,
                    iconColor: AppTheme.primaryCoral,
                    title: 'Export SQLite Database (.db)',
                    subtitle: 'Raw local database snapshot',
                    onTap: _isBusy ? null : _exportDb,
                  ),
                  const Divider(height: 1, indent: 68),
                  _SettingsTile(
                    icon: Icons.restore_page_rounded,
                    iconColor: const Color(0xFFFFA726),
                    title: 'Restore Local Backup',
                    subtitle: 'Import a saved .json or .db backup file',
                    onTap: _isBusy ? null : () => _restoreBackup(store),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Currency & Storage Info
              const _SectionHeader(title: 'App & Storage Info'),
              const SizedBox(height: 8),
              FutureBuilder<StorageInfo>(
                future: BackupService.getStorageInfo(),
                builder: (context, snapshot) {
                  final info = snapshot.data;
                  return _SettingsCard(
                    children: [
                      const _SettingsTile(
                        icon: Icons.currency_rupee_rounded,
                        iconColor: AppTheme.incomeGreen,
                        title: 'Currency Format',
                        subtitle: '₹ INR (Indian Numbering • en_IN)',
                      ),
                      const Divider(height: 1, indent: 68),
                      _SettingsTile(
                        icon: Icons.sd_storage_rounded,
                        iconColor: AppTheme.primaryPurple,
                        title: 'Local SQLite Storage',
                        subtitle: info == null
                            ? '${store.transactions.length} transactions • ${store.categories.length} categories'
                            : '${info.transactionCount} transactions • ${info.categoryCount} categories • ${info.formattedSize}',
                      ),
                      const Divider(height: 1, indent: 68),
                      const _SettingsTile(
                        icon: Icons.lock_rounded,
                        iconColor: Color(0xFF26A69A),
                        title: '100% Offline Privacy',
                        subtitle: 'All data stays strictly on your device',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          if (_isBusy)
            Container(
              color: Colors.black.withValues(alpha: 0.15),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.textMuted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: AppTheme.textDark,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
      ),
      trailing: onTap != null
          ? const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMuted,
            )
          : null,
    );
  }
}


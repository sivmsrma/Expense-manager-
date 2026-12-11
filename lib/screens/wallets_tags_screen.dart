import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/quick_template_model.dart';
import '../models/tag_model.dart';
import '../state/finzy_store.dart';

class WalletsTagsScreen extends StatefulWidget {
  final int initialTab;

  const WalletsTagsScreen({super.key, this.initialTab = 0});

  @override
  State<WalletsTagsScreen> createState() => _WalletsTagsScreenState();
}

class _WalletsTagsScreenState extends State<WalletsTagsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _addOrEditAccount(
    BuildContext context,
    FinanceStore finance, {
    AccountModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balCtrl = TextEditingController(
      text: existing != null ? existing.initialBalance.toStringAsFixed(0) : '0',
    );
    var type = existing?.type ?? 'bank';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Wallet' : 'Edit ${existing.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Wallet Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: balCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Opening Balance (₹)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(value: 'bank', child: Text('Bank Account')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'card', child: Text('Credit Card')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI Wallet')),
                ],
                onChanged: (v) {
                  if (v != null) setDlg(() => type = v);
                },
                decoration: const InputDecoration(labelText: 'Type'),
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final name = nameCtrl.text.trim();
      final bal = double.tryParse(balCtrl.text.trim()) ?? 0;
      if (name.isNotEmpty) {
        final model = AccountModel(
          id: existing?.id,
          name: name,
          type: type,
          initialBalance: bal,
          colorHex: existing?.colorHex ?? 0xFF42A5F5,
          iconKey: type,
          isDefault: existing?.isDefault ?? false,
        );
        if (existing == null) {
          await finance.addAccount(model);
        } else {
          await finance.updateAccount(model);
        }
        if (context.mounted) {
          await FinzyScope.of(context).syncOpeningBalanceFromWallets();
        }
      }
    }
    nameCtrl.dispose();
    balCtrl.dispose();
  }

  Future<void> _addTemplateDialog(
    BuildContext context,
    FinanceStore finance,
  ) async {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final expCats = finance.expenseCategories;
    var catId = expCats.isNotEmpty ? expCats.first.id : null;
    var mode = 'UPI';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('New Quick Template'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Label',
                  hintText: 'e.g. Coffee, Metro, Lunch',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
              const SizedBox(height: 10),
              if (expCats.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue: catId,
                  items: expCats
                      .where((c) => c.id != null)
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id!,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDlg(() => catId = v),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: mode,
                items: const [
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'Card', child: Text('Card')),
                  DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                ],
                onChanged: (v) {
                  if (v != null) setDlg(() => mode = v);
                },
                decoration: const InputDecoration(labelText: 'Payment Mode'),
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
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final title = titleCtrl.text.trim();
      final amt = double.tryParse(amtCtrl.text.trim());
      if (title.isNotEmpty && amt != null && amt > 0) {
        final cat = catId == null ? null : finance.categoryById[catId];
        await finance.addTemplate(
          QuickTemplateModel(
            title: title,
            amount: amt,
            categoryId: catId,
            paymentMode: mode,
            iconKey: cat?.iconKey ?? 'coffee',
            colorHex: cat?.colorHex ?? 0xFFFF6B6B,
          ),
        );
      }
    }
    titleCtrl.dispose();
    amtCtrl.dispose();
  }

  Future<void> _addTagDialog(BuildContext context, FinanceStore finance) async {
    final nameCtrl = TextEditingController();
    var colorHex = CategoryModel.colorPalette[3];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('New Trip / Event Tag'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Tag Name',
                  hintText: 'e.g. Goa Trip, Home Renovation',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategoryModel.colorPalette.take(8).map((hex) {
                  final sel = hex == colorHex;
                  return GestureDetector(
                    onTap: () => setDlg(() => colorHex = hex),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(hex),
                      child: sel
                          ? const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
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
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await finance.addTag(
        TagModel(name: nameCtrl.text.trim(), colorHex: colorHex),
      );
    }
    nameCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = FinzyScope.of(context).financeStore;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Wallets, Templates & Tags'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Wallets'),
            Tab(text: 'Templates'),
            Tab(text: 'Trip Tags'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primaryPurple,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_tabController.index == 0) {
            _addOrEditAccount(context, finance);
          } else if (_tabController.index == 1) {
            _addTemplateDialog(context, finance);
          } else {
            _addTagDialog(context, finance);
          }
        },
        child: const Icon(Icons.add_rounded),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Wallets Tab
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
            itemCount: finance.accounts.length,
            itemBuilder: (context, index) {
              final acc = finance.accounts[index];
              final bal = finance.balanceForAccount(acc);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: ListTile(
                  onTap: () =>
                      _addOrEditAccount(context, finance, existing: acc),
                  leading: CircleAvatar(
                    backgroundColor: acc.color.withValues(alpha: 0.16),
                    child: Icon(acc.icon, color: acc.color),
                  ),
                  title: Text(
                    acc.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Opening: ${CurrencyFormatter.format(acc.initialBalance)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        CurrencyFormatter.format(bal),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: bal >= 0
                              ? AppTheme.textDark
                              : AppTheme.expenseRed,
                        ),
                      ),
                      if (!acc.isDefault && acc.id != null)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.expenseRed,
                            size: 20,
                          ),
                          onPressed: () async {
                            await finance.deleteAccount(acc.id!);
                            if (context.mounted) {
                              await FinzyScope.of(context)
                                  .syncOpeningBalanceFromWallets();
                            }
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Quick Templates Tab
          finance.templates.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Create 1-tap shortcuts like "Coffee ₹40" or "Metro ₹50" to log daily expenses instantly from Home.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
                  itemCount: finance.templates.length,
                  itemBuilder: (context, index) {
                    final tpl = finance.templates[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.cardWhite,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.softCardShadow,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: tpl.color.withValues(alpha: 0.16),
                          child: Icon(tpl.icon, color: tpl.color),
                        ),
                        title: Text(
                          tpl.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${CurrencyFormatter.format(tpl.amount)} • ${tpl.paymentMode}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.expenseRed,
                          ),
                          onPressed: () {
                            if (tpl.id != null) {
                              finance.deleteTemplate(tpl.id!);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),

          // Trip / Event Tags Tab
          finance.tags.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Create tags like "Goa Trip" or "Home Renovation" and assign transactions to track event totals separately.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
                  itemCount: finance.tags.length,
                  itemBuilder: (context, index) {
                    final tag = finance.tags[index];
                    final spent = tag.id == null
                        ? 0.0
                        : (finance.expenseTotalsByTag[tag.id!] ?? 0.0);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.cardWhite,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.softCardShadow,
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: tag.color.withValues(alpha: 0.16),
                          child: Icon(Icons.label_rounded, color: tag.color),
                        ),
                        title: Text(
                          tag.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Total spent: ${CurrencyFormatter.format(spent)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.expenseRed,
                          ),
                          onPressed: () {
                            if (tag.id != null) finance.deleteTag(tag.id!);
                          },
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

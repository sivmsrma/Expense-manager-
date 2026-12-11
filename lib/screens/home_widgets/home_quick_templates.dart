import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/quick_template_model.dart';
import '../../state/finance_store.dart';

class HomeQuickTemplates extends StatelessWidget {
  final FinanceStore finance;
  final VoidCallback onManageTemplates;

  const HomeQuickTemplates({
    super.key,
    required this.finance,
    required this.onManageTemplates,
  });

  Future<void> _tapTemplate(
    BuildContext context,
    QuickTemplateModel template,
  ) async {
    await finance.logQuickTemplate(template);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Logged ${template.title} (${CurrencyFormatter.format(template.amount)})',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (finance.templates.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '1-Tap Quick Log',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            GestureDetector(
              onTap: onManageTemplates,
              child: const Text(
                'Edit',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryPurple,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: finance.templates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final tpl = finance.templates[index];
              return GestureDetector(
                onTap: () => _tapTemplate(context, tpl),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: tpl.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tpl.icon, size: 15, color: tpl.color),
                      const SizedBox(width: 6),
                      Text(
                        '${tpl.title} ${CurrencyFormatter.format(tpl.amount)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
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
      ],
    );
  }
}

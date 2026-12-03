import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class TypeSegmentedToggle extends StatelessWidget {
  final String selectedType;
  final ValueChanged<String> onChanged;

  const TypeSegmentedToggle({
    super.key,
    required this.selectedType,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F6),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          _SegmentPill(
            label: 'Expense',
            isSelected: selectedType == 'expense',
            activeColor: const Color(0xFFF26B5B),
            onTap: () => onChanged('expense'),
          ),
          _SegmentPill(
            label: 'Income',
            isSelected: selectedType == 'income',
            activeColor: AppTheme.incomeGreen,
            onTap: () => onChanged('income'),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentPill({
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
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

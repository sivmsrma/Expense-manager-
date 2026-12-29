import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../state/finzy_store.dart';

class WidgetStudioScreen extends StatelessWidget {
  const WidgetStudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;
    final c = profile.s24Config;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Widgets & Clock Faces')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          // Live Preview Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: c.widgetThemeStyle == 'gradient'
                  ? LinearGradient(
                      colors: [
                        Color(c.primaryColorHex),
                        Color(c.secondaryColorHex),
                      ],
                    )
                  : null,
              color: switch (c.widgetThemeStyle) {
                'amoled' => const Color(0xFF0A0E17),
                'light' => Colors.white,
                'gradient' => null,
                _ => const Color(0xFF1E293B),
              }?.withValues(alpha: c.widgetOpacity),
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preview • ${c.clockFaceStyle.replaceAll('_', ' ').toUpperCase()}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.widgetThemeStyle == 'light'
                        ? AppTheme.textMuted
                        : Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '09:41',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    fontFamily: c.fontStyle == 'mono' ? 'monospace' : null,
                    color: c.widgetThemeStyle == 'light'
                        ? AppTheme.textDark
                        : Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Font: ${c.fontStyle.toUpperCase()} • ${c.maskWidgetBalance ? 'Balance Hidden' : 'Balance Visible'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: c.widgetThemeStyle == 'light'
                        ? AppTheme.textMuted
                        : Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'Clock Face Style',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opt in const [
                (k: 's24_stack', l: 'S24 Digital Stack'),
                (k: 'analog_minimal', l: 'Minimal Analog'),
                (k: 'flip_card', l: 'Flip Tiles'),
                (k: 'finance_combo', l: 'Finance + Clock'),
              ])
                ChoiceChip(
                  label: Text(opt.l),
                  selected: c.clockFaceStyle == opt.k,
                  onSelected: (_) => profile.updateS24Config(
                    c.copyWith(clockFaceStyle: opt.k),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Widget Surface & Font',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in const [
                (k: 'glass', l: 'Glass'),
                (k: 'amoled', l: 'AMOLED Black'),
                (k: 'light', l: 'Light Card'),
                (k: 'gradient', l: 'Theme Gradient'),
              ])
                ChoiceChip(
                  label: Text(t.l),
                  selected: c.widgetThemeStyle == t.k,
                  onSelected: (_) => profile.updateS24Config(
                    c.copyWith(widgetThemeStyle: t.k),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final f in const [
                (k: 'sans', l: 'Geometric Sans'),
                (k: 'rounded', l: 'Rounded'),
                (k: 'condensed', l: 'Condensed S24'),
                (k: 'mono', l: 'Tech Mono'),
              ])
                ChoiceChip(
                  label: Text(f.l),
                  selected: c.fontStyle == f.k,
                  onSelected: (_) =>
                      profile.updateS24Config(c.copyWith(fontStyle: f.k)),
                ),
            ],
          ),
          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text(
                      'Transparency',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Expanded(
                      child: Slider(
                        value: c.widgetOpacity,
                        min: 0.35,
                        max: 1.0,
                        onChanged: (v) => profile.updateS24Config(
                          c.copyWith(widgetOpacity: v),
                        ),
                      ),
                    ),
                    Text('${(c.widgetOpacity * 100).round()}%'),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hide Balance on Home Widgets'),
                  value: c.maskWidgetBalance,
                  onChanged: (v) => profile.updateS24Config(
                    c.copyWith(maskWidgetBalance: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text(
            'Pin to Samsung Home Screen',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          _PinWidgetButton(
            icon: Icons.access_time_rounded,
            label: 'Pin Clock Face Widget',
            onPressed: () => _pin(context, 'clock'),
          ),
          const SizedBox(height: 8),
          _PinWidgetButton(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Pin Finance Quick Widget',
            onPressed: () => _pin(context, 'finance'),
          ),
          const SizedBox(height: 8),
          _PinWidgetButton(
            icon: Icons.donut_large_rounded,
            label: 'Pin Goal & Battery Ring Widget',
            onPressed: () => _pin(context, 'countdown'),
          ),
        ],
      ),
    );
  }

  Future<void> _pin(BuildContext context, String kind) async {
    await FinzyScope.of(context).syncNativeWidgetSummary();
    final ok = await DeviceCustomizerService.pinHomeWidget(kind);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pinning from launcher: Long-press Home Screen → Widgets → Finzy.',
          ),
        ),
      );
    }
  }
}

class _PinWidgetButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _PinWidgetButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../state/finzy_store.dart';

class AppIconScreen extends StatelessWidget {
  const AppIconScreen({super.key});

  static const List<({String key, String name, List<Color> colors, bool lightFg})>
      _icons = [
    (
      key: 'default',
      name: 'Coral Purple (Default)',
      colors: [Color(0xFFFF6B6B), Color(0xFF9B51E0)],
      lightFg: true,
    ),
    (
      key: 'dark',
      name: 'Obsidian Dark S24',
      colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      lightFg: true,
    ),
    (
      key: 'emerald',
      name: 'Emerald Vault',
      colors: [Color(0xFF10B981), Color(0xFF0D9488)],
      lightFg: true,
    ),
    (
      key: 'gold',
      name: 'Royal Gold',
      colors: [Color(0xFFF59E0B), Color(0xFFB45309)],
      lightFg: true,
    ),
    (
      key: 'minimal',
      name: 'Pure Minimal White',
      colors: [Color(0xFFF8F9FE), Color(0xFFE2E8F0)],
      lightFg: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final profile = FinzyScope.of(context).profileStore;
    final active = profile.s24Config.activeIconKey;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('App Icon Customizer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: const Text(
              'Tap an icon below to update Finzy on your Samsung One UI Home Screen. Launcher refresh may take 1–2 seconds.',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemCount: _icons.length,
            itemBuilder: (ctx, index) {
              final item = _icons[index];
              final isSelected = active == item.key;
              return GestureDetector(
                onTap: () async {
                  await profile.updateS24Config(
                    profile.s24Config.copyWith(activeIconKey: item.key),
                  );
                  final ok = await DeviceCustomizerService.switchAppIcon(
                    item.key,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'App icon changed to ${item.name}.'
                              : 'Icon switching is supported on Android launchers.',
                        ),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryPurple
                          : Colors.transparent,
                      width: 2,
                    ),
                    boxShadow: AppTheme.softCardShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: item.colors),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 32,
                          color: item.lightFg
                              ? Colors.white
                              : AppTheme.primaryPurple,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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

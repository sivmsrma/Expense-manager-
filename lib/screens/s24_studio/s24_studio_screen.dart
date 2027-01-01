import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/s24_studio_config.dart';
import '../../state/finzy_store.dart';
import 'app_icon_screen.dart';
import 'charging_studio_screen.dart';
import 'intruder_logs_screen.dart';
import 'wallpaper_studio_screen.dart';
import 'widget_studio_screen.dart';

class S24StudioScreen extends StatelessWidget {
  const S24StudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;
    final config = profile.s24Config;
    final unreadAlerts = profile.unacknowledgedSecurityCount;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('S24 & Pixel Studio')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(config.primaryColorHex),
                  Color(config.secondaryColorHex),
                ],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Color(config.secondaryColorHex).withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'KWGT & One UI Studio',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        config.widgetShape.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  DeviceCustomizerService.isAndroid
                      ? 'Pixel shapes, Music & System widgets, Live Wallpapers, Charging animations, App Icons, and Intruder Camera.'
                      : 'Android-native wallpaper, widget, and icon APIs are unavailable on iOS; preview and security tools remain active.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Studio Presets
          const Text(
            'One-Tap Studio Presets',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _PresetPill(
                  label: 'Pixel Scallop Pastel',
                  colors: const [Color(0xFF00B4D8), Color(0xFF2563EB)],
                  onTap: () => profile.updateS24Config(
                    config.copyWith(
                      widgetShape: 'scallop',
                      widgetThemeStyle: 'pixel_pastel',
                      clockFaceStyle: 'pixel_scallop',
                      primaryColorHex: 0xFF00B4D8,
                      secondaryColorHex: 0xFF2563EB,
                    ),
                  ),
                ),
                _PresetPill(
                  label: 'AMOLED Cyber',
                  colors: const [Color(0xFF1E293B), Color(0xFFFF6B6B)],
                  onTap: () => profile.updateS24Config(
                    config.copyWith(
                      widgetShape: 'squircle',
                      widgetThemeStyle: 'amoled',
                      chargingStyle: 'cyber',
                      fontStyle: 'mono',
                      primaryColorHex: 0xFFFF6B6B,
                      secondaryColorHex: 0xFF9B51E0,
                    ),
                  ),
                ),
                _PresetPill(
                  label: 'Emerald Clover',
                  colors: const [Color(0xFF10B981), Color(0xFF0D9488)],
                  onTap: () => profile.updateS24Config(
                    config.copyWith(
                      widgetShape: 'clover',
                      widgetThemeStyle: 'gradient',
                      primaryColorHex: 0xFF10B981,
                      secondaryColorHex: 0xFF0D9488,
                    ),
                  ),
                ),
                _PresetPill(
                  label: 'Reset Defaults',
                  colors: const [Color(0xFF64748B), Color(0xFF475569)],
                  onTap: () => profile.updateS24Config(const S24StudioConfig()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Bento Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.06,
            children: [
              _BentoTile(
                icon: Icons.widgets_outlined,
                color: const Color(0xFF42A5F5),
                title: 'KWGT Widgets',
                subtitle: 'Pixel shapes, Music, Clock & System',
                badge: config.widgetShape.toUpperCase(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WidgetStudioScreen(),
                  ),
                ),
              ),
              _BentoTile(
                icon: Icons.wallpaper_rounded,
                color: AppTheme.primaryPurple,
                title: 'Wallpapers',
                subtitle: 'Bundled, Vault MP4 & HD API',
                badge: config.wallpaperMode.toUpperCase(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WallpaperStudioScreen(),
                  ),
                ),
              ),
              _BentoTile(
                icon: Icons.bolt_rounded,
                color: AppTheme.incomeGreen,
                title: 'Charging Show',
                subtitle: 'AMOLED rings & edge glow',
                badge: config.chargingStyle.toUpperCase(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ChargingStudioScreen(),
                  ),
                ),
              ),
              _BentoTile(
                icon: Icons.apps_rounded,
                color: AppTheme.primaryCoral,
                title: 'App Icons',
                subtitle: '10 packs & Home shortcuts',
                badge: config.activeIconKey.toUpperCase(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AppIconScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: AppTheme.expenseRed.withValues(alpha: 0.14),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppTheme.expenseRed,
                ),
              ),
              title: const Text(
                'Intruder Security & Lock Audit',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Front-camera capture on 5 wrong PINs & lock monitor',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              trailing: unreadAlerts > 0
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.expenseRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unreadAlerts NEW',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textMuted,
                    ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const IntruderLogsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: SwitchListTile(
              title: const Text(
                'Tactile Haptics',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Subtle vibration on PIN pad and studio actions',
                style: TextStyle(fontSize: 12),
              ),
              value: config.hapticsEnabled,
              onChanged: (val) => profile.updateS24Config(
                config.copyWith(hapticsEnabled: val),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  const _PresetPill({
    required this.label,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: CircleAvatar(
          backgroundColor: colors.first,
          radius: 9,
        ),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  const _BentoTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppTheme.softCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textMuted,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

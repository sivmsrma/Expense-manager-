import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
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
      appBar: AppBar(title: const Text('S24 Studio & Personalize')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: profile.themePreset.gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: profile.themePreset.secondary.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All-in-One Device Studio',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DeviceCustomizerService.isAndroid
                      ? 'Customize Live Wallpapers, Charging Animations, Clock & Finance Widgets, App Icons, and Intruder Security.'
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
          const SizedBox(height: 18),

          _StudioCard(
            icon: Icons.wallpaper_rounded,
            color: AppTheme.primaryPurple,
            title: 'Wallpapers & Live Engine',
            subtitle: 'Bundled, local MP4/photos, free HD API & 3D parallax',
            badge: config.wallpaperMode.toUpperCase(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WallpaperStudioScreen(),
              ),
            ),
          ),
          _StudioCard(
            icon: Icons.bolt_rounded,
            color: AppTheme.incomeGreen,
            title: 'Charging Animations',
            subtitle: 'Plasma, Liquid Wave, Cyber Gauge & Edge Glow',
            badge: config.chargingAnimationEnabled ? 'ON' : 'OFF',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ChargingStudioScreen(),
              ),
            ),
          ),
          _StudioCard(
            icon: Icons.widgets_outlined,
            color: const Color(0xFF42A5F5),
            title: 'Home Widgets & Clock Faces',
            subtitle: 'S24 Stack, Analog, Flip Clock, Finance & Goal Ring',
            badge: config.fontStyle.toUpperCase(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WidgetStudioScreen(),
              ),
            ),
          ),
          _StudioCard(
            icon: Icons.apps_rounded,
            color: AppTheme.primaryCoral,
            title: 'App Icon Customizer',
            subtitle: 'Switch launcher icon style on your Home screen',
            badge: config.activeIconKey.toUpperCase(),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AppIconScreen()),
            ),
          ),
          _StudioCard(
            icon: Icons.shield_outlined,
            color: AppTheme.expenseRed,
            title: 'Intruder Security & Lock Audit',
            subtitle: 'Front-camera capture on 5 wrong PINs & lock monitor',
            badge: unreadAlerts > 0 ? '$unreadAlerts NEW' : null,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const IntruderLogsScreen(),
              ),
            ),
          ),
          const SizedBox(height: 6),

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

class _StudioCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const _StudioCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge != null)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge!,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

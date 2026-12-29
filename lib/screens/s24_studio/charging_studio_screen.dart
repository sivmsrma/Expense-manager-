import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../state/finzy_store.dart';

class ChargingStudioScreen extends StatefulWidget {
  const ChargingStudioScreen({super.key});

  @override
  State<ChargingStudioScreen> createState() => _ChargingStudioScreenState();
}

class _ChargingStudioScreenState extends State<ChargingStudioScreen> {
  bool _canDrawOverlays = false;

  @override
  void initState() {
    super.initState();
    _checkOverlay();
  }

  Future<void> _checkOverlay() async {
    final ok = await DeviceCustomizerService.canDrawOverlays();
    if (mounted) setState(() => _canDrawOverlays = ok);
  }

  @override
  Widget build(BuildContext context) {
    final profile = FinzyScope.of(context).profileStore;
    final config = profile.s24Config;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('Charging Animations')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.bolt_rounded,
                  size: 46,
                  color: Color(config.primaryColorHex),
                ),
                const SizedBox(height: 8),
                const Text(
                  'AMOLED Charging Show',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Style: ${config.chargingStyle.toUpperCase()}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: DeviceCustomizerService.previewChargingAnimation,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Preview Fullscreen Animation'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softCardShadow,
            ),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Live Wallpaper Charging Glow'),
                  subtitle: const Text(
                    'Pulses edge lighting & battery % on Finzy Live Wallpaper',
                  ),
                  value: config.chargingAnimationEnabled,
                  onChanged: (v) => profile.updateS24Config(
                    config.copyWith(chargingAnimationEnabled: v),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Fullscreen Plug-In Overlay'),
                  subtitle: Text(
                    _canDrawOverlays
                        ? 'Launches AMOLED animation when charger connects'
                        : 'Requires "Appear on top" permission on Android',
                  ),
                  value: config.chargingFullscreenOverlay,
                  onChanged: (v) async {
                    if (v && !_canDrawOverlays) {
                      await DeviceCustomizerService.requestOverlayPermission();
                      await _checkOverlay();
                    }
                    await profile.updateS24Config(
                      config.copyWith(chargingFullscreenOverlay: v),
                    );
                  },
                ),
                if (!_canDrawOverlays)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton(
                        onPressed: () async {
                          await DeviceCustomizerService.requestOverlayPermission();
                          await _checkOverlay();
                        },
                        child: const Text('Grant "Appear on top"'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Animation Style',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in const [
                (key: 'plasma', label: 'Plasma Core'),
                (key: 'liquid', label: 'Liquid Wave'),
                (key: 'cyber', label: 'Cyber Gauge'),
                (key: 'aurora_edge', label: 'Aurora Edge'),
              ])
                ChoiceChip(
                  label: Text(s.label),
                  selected: config.chargingStyle == s.key,
                  onSelected: (_) => profile.updateS24Config(
                    config.copyWith(chargingStyle: s.key),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Auto-Dismiss Duration',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final sec in const [10, 15, 20, 0])
                ChoiceChip(
                  label: Text(sec == 0 ? 'Until Tapped' : '${sec}s'),
                  selected: config.chargingDisplaySeconds == sec,
                  onSelected: (_) => profile.updateS24Config(
                    config.copyWith(chargingDisplaySeconds: sec),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

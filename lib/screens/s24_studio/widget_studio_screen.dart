import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/finzy_store.dart';
import 'kwgt_preview_canvas.dart';

class WidgetStudioScreen extends StatefulWidget {
  const WidgetStudioScreen({super.key});

  @override
  State<WidgetStudioScreen> createState() => _WidgetStudioScreenState();
}

class _WidgetStudioScreenState extends State<WidgetStudioScreen> {
  String _selectedKind = 'clock'; // clock | music | finance | countdown | utility
  int _editorTab = 0; // 0 = Shape & Face, 1 = Surface & Color, 2 = Content & Font
  bool _hasMediaAccess = false;
  late TextEditingController _quoteCtrl;
  late TextEditingController _countdownCtrl;

  @override
  void initState() {
    super.initState();
    _quoteCtrl = TextEditingController();
    _countdownCtrl = TextEditingController();
    _checkMediaPermission();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cfg = FinzyScope.of(context).profileStore.s24Config;
    if (_quoteCtrl.text.isEmpty) _quoteCtrl.text = cfg.customQuote;
    if (_countdownCtrl.text.isEmpty) _countdownCtrl.text = cfg.countdownLabel;
  }

  @override
  void dispose() {
    _quoteCtrl.dispose();
    _countdownCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkMediaPermission() async {
    final ok = await DeviceCustomizerService.hasNotificationListenerPermission();
    if (mounted) setState(() => _hasMediaAccess = ok);
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;
    final c = profile.s24Config;

    final safe = store.financeStore.safeToSpendToday;
    final balanceText = CurrencyFormatter.format(store.computeAllTimeBalance());
    final safeText = safe == null ? 'N/A' : CurrencyFormatter.format(safe);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(title: const Text('KWGT & Pixel Widget Studio')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Widget Type Selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in const [
                  (k: 'clock', l: 'Clock Faces', i: Icons.access_time_rounded),
                  (k: 'music', l: 'Music Player', i: Icons.music_note_rounded),
                  (k: 'finance', l: 'Finance Hub', i: Icons.account_balance_wallet_outlined),
                  (k: 'countdown', l: 'Goal Ring', i: Icons.donut_large_rounded),
                  (k: 'utility', l: 'System & Quote', i: Icons.memory_rounded),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(item.i, size: 16),
                      label: Text(item.l),
                      selected: _selectedKind == item.k,
                      onSelected: (_) => setState(() => _selectedKind = item.k),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Live KWGT Canvas Preview
          KwgtPreviewCanvas(
            config: c,
            widgetKind: _selectedKind,
            balanceText: balanceText,
            todaySpentText: '₹0',
            safeSpendText: safeText,
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: profile.themePreset.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _pin(context, _selectedKind),
              icon: const Icon(Icons.push_pin_outlined),
              label: Text(
                'Pin ${_selectedKind[0].toUpperCase()}${_selectedKind.substring(1)} Widget to Home Screen',
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Editor Layer Tabs
          Row(
            children: [
              _LayerTab(
                label: 'Shape & Face',
                selected: _editorTab == 0,
                onTap: () => setState(() => _editorTab = 0),
              ),
              const SizedBox(width: 8),
              _LayerTab(
                label: 'Surface & Color',
                selected: _editorTab == 1,
                onTap: () => setState(() => _editorTab = 1),
              ),
              const SizedBox(width: 8),
              _LayerTab(
                label: 'Font & Data',
                selected: _editorTab == 2,
                onTap: () => setState(() => _editorTab = 2),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_editorTab == 0) _buildShapeAndFaceTab(profile),
          if (_editorTab == 1) _buildSurfaceTab(profile),
          if (_editorTab == 2) _buildFontAndDataTab(profile),
        ],
      ),
    );
  }

  Widget _buildShapeAndFaceTab(ProfileStore profile) {
    final c = profile.s24Config;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pixel & S24 Shapes',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in const [
                (k: 'squircle', l: 'Squircle'),
                (k: 'pill', l: 'Pill'),
                (k: 'circle', l: 'Circle'),
                (k: 'scallop', l: 'Pixel Scallop'),
                (k: 'clover', l: 'Pixel Clover'),
              ])
                ChoiceChip(
                  label: Text(s.l),
                  selected: c.widgetShape == s.k,
                  onSelected: (_) =>
                      profile.updateS24Config(c.copyWith(widgetShape: s.k)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (_selectedKind == 'music') ...[
            const Text(
              'Music Widget Style',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final m in const [
                  (k: 'pixel_wave', l: 'Pixel Wave'),
                  (k: 'vinyl_card', l: 'Vinyl Disc'),
                  (k: 'minimal_bar', l: 'Minimal Bar'),
                ])
                  ChoiceChip(
                    label: Text(m.l),
                    selected: c.musicWidgetStyle == m.k,
                    onSelected: (_) => profile.updateS24Config(
                      c.copyWith(musicWidgetStyle: m.k),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_hasMediaAccess)
              OutlinedButton.icon(
                onPressed: () async {
                  await DeviceCustomizerService.openNotificationListenerSettings();
                  await _checkMediaPermission();
                },
                icon: const Icon(Icons.music_note_rounded),
                label: const Text('Grant Notification Access for Live Song Info'),
              ),
          ] else ...[
            const Text(
              'Clock Face Style',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in const [
                  (k: 's24_stack', l: 'S24 Digital Stack'),
                  (k: 'pixel_scallop', l: 'Pixel Material Dial'),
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
          ],
          const Divider(height: 20),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('24-Hour Clock Format'),
            value: c.use24HourClock,
            onChanged: (v) =>
                profile.updateS24Config(c.copyWith(use24HourClock: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show Date Label'),
            value: c.showDateOnWidget,
            onChanged: (v) =>
                profile.updateS24Config(c.copyWith(showDateOnWidget: v)),
          ),
        ],
      ),
    );
  }

  Widget _buildSurfaceTab(ProfileStore profile) {
    final c = profile.s24Config;
    const paletteSwatches = [
      (p: 0xFFFF6B6B, s: 0xFF9B51E0),
      (p: 0xFF00B4D8, s: 0xFF2563EB),
      (p: 0xFF10B981, s: 0xFF0D9488),
      (p: 0xFFF59E0B, s: 0xFFEF4444),
      (p: 0xFFEC4899, s: 0xFF8B5CF6),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Surface Material',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in const [
                (k: 'glass', l: 'Frosted Glass'),
                (k: 'amoled', l: 'AMOLED Black'),
                (k: 'pixel_pastel', l: 'Pixel Pastel'),
                (k: 'light', l: 'Pure Light'),
                (k: 'gradient', l: 'Gradient'),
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
          const SizedBox(height: 14),
          const Text(
            'Accent Color Pair',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Row(
            children: paletteSwatches.map((pair) {
              final selected = c.primaryColorHex == pair.p;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () => profile.updateS24Config(
                    c.copyWith(
                      primaryColorHex: pair.p,
                      secondaryColorHex: pair.s,
                    ),
                  ),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(pair.p), Color(pair.s)],
                      ),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: AppTheme.textDark, width: 2.5)
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Opacity'),
              Expanded(
                child: Slider(
                  value: c.widgetOpacity,
                  min: 0.35,
                  max: 1.0,
                  onChanged: (v) =>
                      profile.updateS24Config(c.copyWith(widgetOpacity: v)),
                ),
              ),
              Text('${(c.widgetOpacity * 100).round()}%'),
            ],
          ),
          Row(
            children: [
              const Text('Border'),
              Expanded(
                child: Slider(
                  value: c.widgetBorderWidth,
                  min: 0.0,
                  max: 4.0,
                  onChanged: (v) =>
                      profile.updateS24Config(c.copyWith(widgetBorderWidth: v)),
                ),
              ),
              Text('${c.widgetBorderWidth.toStringAsFixed(1)}dp'),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Drop Shadow'),
            value: c.widgetShadowEnabled,
            onChanged: (v) =>
                profile.updateS24Config(c.copyWith(widgetShadowEnabled: v)),
          ),
        ],
      ),
    );
  }

  Widget _buildFontAndDataTab(ProfileStore profile) {
    final c = profile.s24Config;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Font Family',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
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
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Text Scale'),
              Expanded(
                child: Slider(
                  value: c.widgetTextScale,
                  min: 0.85,
                  max: 1.25,
                  onChanged: (v) =>
                      profile.updateS24Config(c.copyWith(widgetTextScale: v)),
                ),
              ),
              Text('${(c.widgetTextScale * 100).round()}%'),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mask Balance on Widgets'),
            value: c.maskWidgetBalance,
            onChanged: (v) =>
                profile.updateS24Config(c.copyWith(maskWidgetBalance: v)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quoteCtrl,
            decoration: const InputDecoration(
              labelText: 'System Hub Daily Quote',
              isDense: true,
            ),
            onSubmitted: (v) =>
                profile.updateS24Config(c.copyWith(customQuote: v.trim())),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _countdownCtrl,
            decoration: const InputDecoration(
              labelText: 'Goal Ring Label',
              isDense: true,
            ),
            onSubmitted: (v) =>
                profile.updateS24Config(c.copyWith(countdownLabel: v.trim())),
          ),
        ],
      ),
    );
  }

  Future<void> _pin(BuildContext context, String kind) async {
    final profile = FinzyScope.of(context).profileStore;
    await profile.updateS24Config(
      profile.s24Config.copyWith(
        customQuote: _quoteCtrl.text.trim(),
        countdownLabel: _countdownCtrl.text.trim(),
      ),
    );
    if (!context.mounted) return;
    await FinzyScope.of(context).syncNativeWidgetSummary();
    final ok = await DeviceCustomizerService.pinHomeWidget(kind);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Long-press Home Screen → Widgets → Finzy to place widgets manually.',
          ),
        ),
      );
    }
  }
}

class _LayerTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LayerTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryPurple : AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : AppTheme.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

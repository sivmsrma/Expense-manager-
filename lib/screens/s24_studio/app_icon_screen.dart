import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../state/finzy_store.dart';

class AppIconScreen extends StatefulWidget {
  const AppIconScreen({super.key});

  @override
  State<AppIconScreen> createState() => _AppIconScreenState();
}

class _AppIconScreenState extends State<AppIconScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _selectedPackForShortcut = 'nothing';
  String _appQuery = '';
  List<Map<String, String>> _apps = [];
  bool _loadingApps = false;

  static const List<
      ({
        String key,
        String name,
        String tag,
        List<Color> colors,
        Color fgColor,
        bool dotted,
      })> _packs = [
    (
      key: 'default',
      name: 'Coral Purple',
      tag: 'Default',
      colors: [Color(0xFFFF6B6B), Color(0xFF9B51E0)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'nothing',
      name: 'Nothing OS',
      tag: 'Dot Matrix',
      colors: [Color(0xFF0D0D0D), Color(0xFF1F1F1F)],
      fgColor: Colors.white,
      dotted: true,
    ),
    (
      key: 'pixel',
      name: 'Pixel Material',
      tag: 'Pastel',
      colors: [Color(0xFFD3E3FD), Color(0xFFC2E7FF)],
      fgColor: Color(0xFF0B57D0),
      dotted: false,
    ),
    (
      key: 'monochrome',
      name: 'Monochrome',
      tag: 'B&W',
      colors: [Color(0xFF18181B), Color(0xFF27272A)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'neon',
      name: 'Cyber Neon',
      tag: 'Glow',
      colors: [Color(0xFF090D16), Color(0xFF1E1B4B)],
      fgColor: Color(0xFF00F5D4),
      dotted: false,
    ),
    (
      key: 'glass',
      name: 'Frosted Glass',
      tag: 'Translucent',
      colors: [Color(0xFF60A5FA), Color(0xFFA78BFA)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'dark',
      name: 'Obsidian Dark',
      tag: 'S24 Dark',
      colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'emerald',
      name: 'Emerald Vault',
      tag: 'Green',
      colors: [Color(0xFF10B981), Color(0xFF0D9488)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'gold',
      name: 'Royal Gold',
      tag: 'Luxury',
      colors: [Color(0xFFF59E0B), Color(0xFFB45309)],
      fgColor: Colors.white,
      dotted: false,
    ),
    (
      key: 'minimal',
      name: 'Pure Minimal',
      tag: 'Light',
      colors: [Color(0xFFF8F9FE), Color(0xFFE2E8F0)],
      fgColor: Color(0xFF9B51E0),
      dotted: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index == 1 && _apps.isEmpty && !_loadingApps) {
        _loadApps();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    setState(() => _loadingApps = true);
    final apps = await DeviceCustomizerService.getInstalledApps();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _loadingApps = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = FinzyScope.of(context).profileStore;
    final active = profile.s24Config.activeIconKey;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Icon Pack Studio (10 Packs)'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Finzy App Icon'),
            Tab(text: 'Home App Shortcuts'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFinzyIconsTab(profile, active),
          _buildHomeShortcutsTab(),
        ],
      ),
    );
  }

  Widget _buildFinzyIconsTab(ProfileStore profile, String active) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: const Text(
            'Choose from 10 adaptive icon packs (Nothing, Pixel, Monochrome, Neon, Glass & more) for Finzy on your Samsung One UI Home Screen.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.02,
          ),
          itemCount: _packs.length,
          itemBuilder: (ctx, index) {
            final item = _packs[index];
            final isSelected = active == item.key;
            return GestureDetector(
              onTap: () async {
                await profile.updateS24Config(
                  profile.s24Config.copyWith(activeIconKey: item.key),
                );
                final ok = await DeviceCustomizerService.switchAppIcon(item.key);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Finzy icon changed to ${item.name} (${item.tag}).'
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
                    _PackIconPreview(item: item),
                    const SizedBox(height: 10),
                    Text(
                      item.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      item.tag,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHomeShortcutsTab() {
    final filtered = _appQuery.trim().isEmpty
        ? _apps
        : _apps
              .where(
                (a) => a['label']!.toLowerCase().contains(
                  _appQuery.trim().toLowerCase(),
                ),
              )
              .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: const Text(
            'Pick an icon pack style below, then tap any installed app to pin a custom themed 1×1 icon shortcut onto your Samsung Home Screen.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _packs.map((p) {
              final sel = _selectedPackForShortcut == p.key;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p.name),
                  selected: sel,
                  onSelected: (_) =>
                      setState(() => _selectedPackForShortcut = p.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _appQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search installed apps (WhatsApp, YouTube, etc.)...',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        if (_loadingApps)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'No launchable apps found on this device.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          ...filtered.map((app) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: ListTile(
                title: Text(
                  app['label'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  app['package'] ?? '',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    final ok = await DeviceCustomizerService.pinThemedAppShortcut(
                      packageName: app['package']!,
                      label: app['label']!,
                      packKey: _selectedPackForShortcut,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Pinned ${app['label']} in $_selectedPackForShortcut style.'
                                : 'Pinning is only supported on Android launchers.',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Pin Icon'),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _PackIconPreview extends StatelessWidget {
  final ({
    String key,
    String name,
    String tag,
    List<Color> colors,
    Color fgColor,
    bool dotted,
  }) item;

  const _PackIconPreview({required this.item});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: item.colors),
            borderRadius: BorderRadius.circular(item.key == 'pixel' ? 30 : 18),
            border: item.key == 'neon'
                ? Border.all(color: const Color(0xFF00F5D4), width: 2)
                : (item.dotted
                      ? Border.all(color: Colors.white38, width: 1.5)
                      : null),
          ),
          child: Icon(
            Icons.account_balance_wallet_rounded,
            size: 30,
            color: item.fgColor,
          ),
        ),
        if (item.dotted)
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.all(5),
            decoration: const BoxDecoration(
              color: Color(0xFFFF2E2E),
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

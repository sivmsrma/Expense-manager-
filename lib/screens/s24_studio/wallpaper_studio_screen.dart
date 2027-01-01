import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/wallpaper_api_config.dart';
import '../../core/services/device_customizer_service.dart';
import '../../core/services/wallpaper_api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/wallpaper_item.dart';
import '../../state/finzy_store.dart';

class WallpaperStudioScreen extends StatefulWidget {
  const WallpaperStudioScreen({super.key});

  @override
  State<WallpaperStudioScreen> createState() => _WallpaperStudioScreenState();
}

class _WallpaperStudioScreenState extends State<WallpaperStudioScreen> {
  final TextEditingController _searchCtrl = TextEditingController(
    text: 'minimal amoled',
  );
  int _tabIndex = 0; // 0 = My & Bundled, 1 = Online HD API, 2 = Engine Options
  List<WallpaperItem> _bundled = [];
  List<WallpaperItem> _localCustom = [];
  List<WallpaperItem> _onlineItems = [];
  bool _loadingOnline = false;
  bool _applying = false;
  String? _onlineError;

  @override
  void initState() {
    super.initState();
    _loadLocalAndBundled();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalAndBundled() async {
    final results = await Future.wait([
      WallpaperApiService.loadBundledWallpapers(),
      WallpaperApiService.loadLocalCustomWallpapers(),
    ]);
    if (!mounted) return;
    setState(() {
      _bundled = results[0];
      _localCustom = results[1];
    });
  }

  Future<void> _fetchOnline({bool videosOnly = false}) async {
    setState(() {
      _loadingOnline = true;
      _onlineError = null;
    });
    try {
      final list = await WallpaperApiService.fetchOnlineWallpapers(
        query: _searchCtrl.text.trim().isEmpty
            ? 'minimal abstract'
            : _searchCtrl.text.trim(),
        videosOnly: videosOnly,
      );
      if (!mounted) return;
      setState(() => _onlineItems = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _onlineError = 'Could not fetch online wallpapers: $e');
    } finally {
      if (mounted) setState(() => _loadingOnline = false);
    }
  }

  Future<void> _importFromDevice({FileType fileType = FileType.media}) async {
    final picked = await FilePicker.pickFile(
      dialogTitle: fileType == FileType.video
          ? 'Upload Live Wallpaper Video (MP4)'
          : fileType == FileType.image
              ? 'Upload HD Photo Wallpaper'
              : 'Select HD Photo or MP4 Live Wallpaper',
      type: fileType,
    );
    if (picked == null || !mounted) return;

    setState(() => _applying = true);
    try {
      Uint8List? bytes;
      if (picked.path == null) {
        bytes = await picked.readAsBytes();
      }
      final savedPath = await WallpaperApiService.importLocalWallpaper(
        fileName: picked.name,
        sourcePath: picked.path,
        bytes: bytes,
      );
      await _loadLocalAndBundled();
      if (!mounted) return;
      final importedItem = _localCustom.firstWhere(
        (w) => w.localFilePath == savedPath,
        orElse: () => WallpaperItem(
          id: 'local:$savedPath',
          title: picked.name,
          sourceKind: WallpaperSourceKind.local,
          isVideo: picked.name.toLowerCase().endsWith('.mp4') ||
              picked.name.toLowerCase().endsWith('.mov') ||
              picked.name.toLowerCase().endsWith('.webm'),
          localFilePath: savedPath,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved "${picked.name}" inside Finzy vault (safe even if deleted from device).',
          ),
          action: SnackBarAction(
            label: 'Apply',
            onPressed: () => _applyItem(importedItem),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _deleteLocalWallpaper(WallpaperItem item) async {
    final path = item.localFilePath;
    if (path == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Saved Wallpaper?'),
        content: Text(
          'Delete "${item.title}" from Finzy\'s private wallpaper vault?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final profile = FinzyScope.of(context).profileStore;
    await WallpaperApiService.deleteCustomWallpaper(path);
    if (profile.s24Config.wallpaperSourcePath == path) {
      await profile.updateS24Config(
        profile.s24Config.copyWith(
          wallpaperMode: 'aurora',
          clearWallpaperSource: true,
        ),
      );
    }
    await _loadLocalAndBundled();
  }

  Future<void> _applyItem(WallpaperItem item) async {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;
    setState(() => _applying = true);
    try {
      final filePath = await WallpaperApiService.downloadToCache(item);
      if (!mounted) return;

      if (item.isVideo) {
        final next = profile.s24Config.copyWith(
          wallpaperMode: 'video',
          wallpaperSourcePath: filePath,
        );
        await profile.updateS24Config(next);
        await DeviceCustomizerService.openLiveWallpaperPicker();
      } else {
        final action = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: AppTheme.cardWhite,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_rounded),
                    title: const Text('Use in Finzy Live Wallpaper (3D Parallax)'),
                    onTap: () => Navigator.of(ctx).pop('live'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.home_outlined),
                    title: const Text('Set as Static Home Screen Wallpaper'),
                    onTap: () => Navigator.of(ctx).pop('home'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: const Text('Set as Static Lock Screen Wallpaper'),
                    onTap: () => Navigator.of(ctx).pop('lock'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.smartphone_rounded),
                    title: const Text('Set for Both Home & Lock Screen'),
                    onTap: () => Navigator.of(ctx).pop('both'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Sync App & Widget Colors from Image'),
                    onTap: () => Navigator.of(ctx).pop('palette'),
                  ),
                ],
              ),
            ),
          ),
        );

        if (action == null || !mounted) return;
        if (action == 'live') {
          await profile.updateS24Config(
            profile.s24Config.copyWith(
              wallpaperMode: 'photo',
              wallpaperSourcePath: filePath,
            ),
          );
          await DeviceCustomizerService.openLiveWallpaperPicker();
        } else if (action == 'home') {
          await DeviceCustomizerService.setStaticWallpaper(filePath, target: 1);
        } else if (action == 'lock') {
          await DeviceCustomizerService.setStaticWallpaper(filePath, target: 2);
        } else if (action == 'both') {
          await DeviceCustomizerService.setStaticWallpaper(filePath, target: 3);
        } else if (action == 'palette') {
          final colors = await WallpaperApiService.extractColorsFromImage(
            filePath,
          );
          if (colors != null) {
            await profile.updateS24Config(
              profile.s24Config.copyWith(
                primaryColorHex: colors.primaryHex,
                secondaryColorHex: colors.secondaryHex,
              ),
            );
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Synced widget, clock & charging colors to wallpaper.'),
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Action failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = FinzyScope.of(context);
    final profile = store.profileStore;
    final config = profile.s24Config;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Wallpaper Studio'),
        actions: [
          IconButton(
            tooltip: 'Import Photo or MP4',
            onPressed: _importFromDevice,
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            child: Row(
              children: [
                _TabChip(
                  label: 'My & Bundled',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                const SizedBox(width: 8),
                _TabChip(
                  label: 'Online HD API',
                  selected: _tabIndex == 1,
                  onTap: () {
                    setState(() => _tabIndex = 1);
                    if (_onlineItems.isEmpty && !_loadingOnline) {
                      _fetchOnline();
                    }
                  },
                ),
                const SizedBox(width: 8),
                _TabChip(
                  label: 'Live Engine',
                  selected: _tabIndex == 2,
                  onTap: () => setState(() => _tabIndex = 2),
                ),
              ],
            ),
          ),
          if (_applying) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: switch (_tabIndex) {
              0 => _buildLocalAndBundledTab(profile),
              1 => _buildOnlineTab(),
              _ => _buildEngineSettingsTab(profile, config),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLocalAndBundledTab(ProfileStore profile) {
    final all = [..._localCustom, ..._bundled];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(profile.s24Config.primaryColorHex),
                Color(profile.s24Config.secondaryColorHex),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Finzy Live Aurora Wallpaper',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Built-in 3D gradient engine + optional live balance pill',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.textDark,
                ),
                onPressed: () async {
                  await profile.updateS24Config(
                    profile.s24Config.copyWith(
                      wallpaperMode: 'aurora',
                      clearWallpaperSource: true,
                    ),
                  );
                  await DeviceCustomizerService.openLiveWallpaperPicker();
                },
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Private App Vault Upload Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    color: AppTheme.primaryPurple,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Upload to App Vault',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Copies photos & MP4 live wallpapers into Finzy\'s private storage so they stay safe even if deleted from your device.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted, height: 1.35),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _applying
                          ? null
                          : () => _importFromDevice(fileType: FileType.video),
                      icon: const Icon(Icons.videocam_outlined, size: 18),
                      label: const Text('Live Video (MP4)'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _applying
                          ? null
                          : () => _importFromDevice(fileType: FileType.image),
                      icon: const Icon(Icons.photo_outlined, size: 18),
                      label: const Text('HD Photo'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Saved & Bundled (${all.length})',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 10),
        if (all.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardWhite,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'No saved wallpapers yet. Upload a Live Video (MP4) or HD Photo above — it stays stored inside Finzy even if you remove the original from your gallery.',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: all.length,
            itemBuilder: (ctx, i) => _WallpaperTile(
              item: all[i],
              onTap: () => _applyItem(all[i]),
              onDelete: all[i].sourceKind == WallpaperSourceKind.local
                  ? () => _deleteLocalWallpaper(all[i])
                  : null,
            ),
          ),
      ],
    );
  }

  Widget _buildOnlineTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _fetchOnline(),
                decoration: const InputDecoration(
                  hintText: 'Search HD wallpapers (e.g. cyber, minimal)...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _loadingOnline ? null : () => _fetchOnline(),
              child: const Text('Go'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final q in const [
                'AMOLED',
                'Minimal',
                'Abstract',
                'Cyberpunk',
                'Nature',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(q),
                    onPressed: () {
                      _searchCtrl.text = q.toLowerCase();
                      _fetchOnline();
                    },
                  ),
                ),
              if (WallpaperApiConfig.hasPexelsKey)
                ActionChip(
                  avatar: const Icon(Icons.play_circle_outline_rounded, size: 16),
                  label: const Text('Live Videos'),
                  onPressed: () => _fetchOnline(videosOnly: true),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_loadingOnline)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_onlineError != null)
          Text(_onlineError!, style: const TextStyle(color: AppTheme.expenseRed))
        else if (_onlineItems.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                'No wallpapers found. Try another keyword or check internet.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemCount: _onlineItems.length,
            itemBuilder: (ctx, i) => _WallpaperTile(
              item: _onlineItems[i],
              onTap: () => _applyItem(_onlineItems[i]),
            ),
          ),
      ],
    );
  }

  Widget _buildEngineSettingsTab(ProfileStore profile, dynamic config) {
    final c = profile.s24Config;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppTheme.cardWhite,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('3D Gyroscope Parallax'),
                subtitle: const Text('Subtle S24 motion tilt on Home & Lock Screen'),
                value: c.parallaxEnabled,
                onChanged: (v) =>
                    profile.updateS24Config(c.copyWith(parallaxEnabled: v)),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Double-Tap Home to Cycle Wallpaper'),
                subtitle: const Text('Cycles through your saved/imported photos'),
                value: c.doubleTapCycleEnabled,
                onChanged: (v) => profile.updateS24Config(
                  c.copyWith(doubleTapCycleEnabled: v),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Show Finance Pill on Live Wallpaper'),
                subtitle: const Text('Displays Total Balance & Safe-to-Spend'),
                value: c.showFinanceOverlayOnWallpaper,
                onChanged: (v) => profile.updateS24Config(
                  c.copyWith(showFinanceOverlayOnWallpaper: v),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Mask Balance on Lock Screen'),
                subtitle: const Text('Hides exact ₹ figure until phone unlocks'),
                value: c.hideBalanceOnLockScreen,
                onChanged: (v) => profile.updateS24Config(
                  c.copyWith(hideBalanceOnLockScreen: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: profile.themePreset.secondary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: DeviceCustomizerService.openLiveWallpaperPicker,
            icon: const Icon(Icons.wallpaper_rounded),
            label: const Text('Open Samsung Live Wallpaper Picker'),
          ),
        ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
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

class _WallpaperTile extends StatelessWidget {
  final WallpaperItem item;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _WallpaperTile({
    required this.item,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (item.localFilePath != null && !item.isVideo) {
      preview = Image.file(File(item.localFilePath!), fit: BoxFit.cover);
    } else if (item.assetPath != null && !item.isVideo) {
      preview = Image.asset(item.assetPath!, fit: BoxFit.cover);
    } else if (item.thumbUrl != null) {
      preview = Image.network(
        item.thumbUrl!,
        headers: WallpaperApiService.imageRequestHeaders,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.broken_image_outlined, color: AppTheme.textMuted),
        ),
      );
    } else {
      preview = Container(
        color: const Color(0xFF1E293B),
        child: const Center(
          child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 42),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            preview,
            if (onDelete != null)
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onDelete,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    if (item.isVideo)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.videocam_rounded, color: Colors.white, size: 15),
                      ),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

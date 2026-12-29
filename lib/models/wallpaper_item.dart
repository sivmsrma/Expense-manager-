enum WallpaperSourceKind { bundled, local, remote }

class WallpaperItem {
  final String id;
  final String title;
  final WallpaperSourceKind sourceKind;
  final bool isVideo;
  final String? assetPath;
  final String? localFilePath;
  final String? thumbUrl;
  final String? fullUrl;
  final String category;

  const WallpaperItem({
    required this.id,
    required this.title,
    required this.sourceKind,
    this.isVideo = false,
    this.assetPath,
    this.localFilePath,
    this.thumbUrl,
    this.fullUrl,
    this.category = 'General',
  });
}

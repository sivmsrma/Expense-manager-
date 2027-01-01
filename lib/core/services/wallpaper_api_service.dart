import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/wallpaper_item.dart';
import '../config/wallpaper_api_config.dart';

class WallpaperApiService {
  static const Map<String, String> imageRequestHeaders = {
    'User-Agent': 'FinzyApp/1.0 (Android; S24 Studio)',
  };

  static const List<String> _imageExtensions = [
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  ];
  static const List<String> _videoExtensions = ['.mp4', '.mov', '.webm'];

  /// Discovers all user-bundled static & live wallpapers under `assets/wallpapers/`.
  static Future<List<WallpaperItem>> loadBundledWallpapers() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final allAssets = manifest.listAssets();
      final items = <WallpaperItem>[];

      for (final assetPath in allAssets) {
        if (!assetPath.startsWith('assets/wallpapers/')) continue;
        final lower = assetPath.toLowerCase();
        final isImage = _imageExtensions.any(lower.endsWith);
        final isVideo = _videoExtensions.any(lower.endsWith);
        if (!isImage && !isVideo) continue;

        final fileName = p.basenameWithoutExtension(assetPath);
        final cleanTitle = fileName
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .trim();
        items.add(
          WallpaperItem(
            id: 'bundle:$assetPath',
            title: cleanTitle.isEmpty ? 'Bundled Wallpaper' : cleanTitle,
            sourceKind: WallpaperSourceKind.bundled,
            isVideo: isVideo,
            assetPath: assetPath,
            category: isVideo ? 'Live Video' : 'Bundled HD',
          ),
        );
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  /// Loads custom wallpapers imported or downloaded locally on device.
  static Future<List<WallpaperItem>> loadLocalCustomWallpapers() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'wallpapers_custom'));
    if (!await dir.exists()) return const [];

    final files = await dir.list().toList();
    final items = <WallpaperItem>[];
    for (final entity in files.whereType<File>()) {
      final lower = entity.path.toLowerCase();
      final isImage = _imageExtensions.any(lower.endsWith);
      final isVideo = _videoExtensions.any(lower.endsWith);
      if (!isImage && !isVideo) continue;
      items.add(
        WallpaperItem(
          id: 'local:${entity.path}',
          title: p.basenameWithoutExtension(entity.path),
          sourceKind: WallpaperSourceKind.local,
          isVideo: isVideo,
          localFilePath: entity.path,
          category: isVideo ? 'My Live Video' : 'My Photos',
        ),
      );
    }
    items.sort((a, b) => b.id.compareTo(a.id));
    return items;
  }

  /// Copies a bundled asset into a real file on disk so native Android
  /// `WallpaperService` / `WallpaperManager` can read it directly.
  static Future<String> materializeBundledAsset(String assetPath) async {
    final docs = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(docs.path, 'wallpapers_bundled_cache'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final destFile = File(p.join(cacheDir.path, p.basename(assetPath)));
    if (await destFile.exists()) return destFile.path;

    final data = await rootBundle.load(assetPath);
    await destFile.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return destFile.path;
  }

  /// Saves a user-picked photo or MP4 video into Finzy's private `wallpapers_custom/`
  /// directory so it stays available even if the user deletes the original file.
  static Future<String> importLocalWallpaper({
    required String fileName,
    String? sourcePath,
    Uint8List? bytes,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'wallpapers_custom'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final safeExt = p.extension(fileName).isEmpty ? '.jpg' : p.extension(fileName);
    final base = p.basenameWithoutExtension(fileName).replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );
    final prefix = base.isEmpty ? 'wallpaper' : base;
    final dest = File(
      p.join(dir.path, '${prefix}_${DateTime.now().millisecondsSinceEpoch}$safeExt'),
    );

    if (sourcePath != null && await File(sourcePath).exists()) {
      await File(sourcePath).copy(dest.path);
    } else if (bytes != null) {
      await dest.writeAsBytes(bytes, flush: true);
    } else {
      throw StateError('No file data available to import.');
    }
    return dest.path;
  }

  static Future<void> deleteCustomWallpaper(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Legacy byte-based helper.
  static Future<String> importLocalFile(
    String fileName,
    Uint8List bytes,
  ) =>
      importLocalWallpaper(fileName: fileName, bytes: bytes);

  /// Fetches HD or video wallpapers from configured free-source APIs
  /// (Wallhaven public SFW API by default, plus Pexels or custom manifest when configured).
  static Future<List<WallpaperItem>> fetchOnlineWallpapers({
    String query = 'minimal abstract amoled',
    bool videosOnly = false,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12)
      ..userAgent = 'FinzyApp/1.0 (Android; S24 Studio)';
    try {
      if (WallpaperApiConfig.hasCustomManifest) {
        return await _fetchFromCustomManifest(client);
      }
      if (WallpaperApiConfig.hasPexelsKey) {
        final pexels = await _fetchFromPexels(
          client,
          query: query,
          videosOnly: videosOnly,
        );
        if (pexels.isNotEmpty) return pexels;
      }
      if (videosOnly) {
        return const [];
      }
      final wallhaven = await _fetchFromWallhaven(client, query: query);
      if (wallhaven.isNotEmpty) return wallhaven;
      return await _fetchFromPicsum(client);
    } finally {
      client.close();
    }
  }

  static Future<List<WallpaperItem>> _fetchFromWallhaven(
    HttpClient client, {
    required String query,
  }) async {
    Future<List<WallpaperItem>> runQuery(Map<String, String> params) async {
      final uri = Uri.parse(WallpaperApiConfig.wallhavenSearchEndpoint)
          .replace(queryParameters: params);
      final req = await client.getUrl(uri);
      req.headers.set('User-Agent', 'FinzyApp/1.0 (Android; S24 Studio)');
      req.headers.set('Accept', 'application/json');
      final res = await req.close();
      if (res.statusCode != 200) return const [];
      final raw = await utf8.decoder.bind(res).join();
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['data'] is! List) return const [];

      final list = <WallpaperItem>[];
      for (final rawItem in (decoded['data'] as List).whereType<Map>()) {
        final id = rawItem['id']?.toString() ?? '';
        final fullUrl = rawItem['path'] as String?;
        final thumbs = rawItem['thumbs'] as Map?;
        final thumbUrl =
            (thumbs?['large'] ?? thumbs?['original'] ?? fullUrl) as String?;
        if (fullUrl == null || thumbUrl == null) continue;
        list.add(
          WallpaperItem(
            id: 'wallhaven:$id',
            title: 'Wallhaven #$id',
            sourceKind: WallpaperSourceKind.remote,
            isVideo: false,
            thumbUrl: thumbUrl,
            fullUrl: fullUrl,
            category: (rawItem['category'] as String?) ?? 'HD',
          ),
        );
      }
      return list;
    }

    final portrait = await runQuery({
      'q': query,
      'purity': '100',
      'sorting': 'relevance',
      'ratios': '9x16,10x16,9x18',
    });
    if (portrait.isNotEmpty) return portrait;

    return runQuery({
      'q': query,
      'purity': '100',
      'sorting': 'toplist',
    });
  }

  static Future<List<WallpaperItem>> _fetchFromPicsum(HttpClient client) async {
    try {
      final uri = Uri.parse('https://picsum.photos/v2/list?page=1&limit=24');
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode != 200) return const [];
      final raw = await utf8.decoder.bind(res).join();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<Map>().map((m) {
        final id = m['id']?.toString() ?? '0';
        final author = (m['author'] as String?) ?? 'Picsum HD';
        return WallpaperItem(
          id: 'picsum:$id',
          title: author,
          sourceKind: WallpaperSourceKind.remote,
          isVideo: false,
          thumbUrl: 'https://picsum.photos/id/$id/540/960',
          fullUrl: 'https://picsum.photos/id/$id/1440/3120',
          category: 'Curated HD',
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<WallpaperItem>> _fetchFromPexels(
    HttpClient client, {
    required String query,
    required bool videosOnly,
  }) async {
    final endpoint = videosOnly
        ? WallpaperApiConfig.pexelsVideoSearchEndpoint
        : WallpaperApiConfig.pexelsPhotoSearchEndpoint;
    final uri = Uri.parse(endpoint).replace(
      queryParameters: {
        'query': query,
        'per_page': '24',
        'orientation': 'portrait',
      },
    );
    final req = await client.getUrl(uri);
    req.headers.set('Authorization', WallpaperApiConfig.pexelsApiKey);
    final res = await req.close();
    if (res.statusCode != 200) return const [];

    final raw = await utf8.decoder.bind(res).join();
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return const [];

    final list = <WallpaperItem>[];
    if (videosOnly && decoded['videos'] is List) {
      for (final rawVideo in (decoded['videos'] as List).whereType<Map>()) {
        final id = rawVideo['id']?.toString() ?? '';
        final thumb = rawVideo['image'] as String?;
        final files = (rawVideo['video_files'] as List?)?.whereType<Map>() ?? [];
        final hd = files.where((f) => f['quality'] == 'hd').toList();
        final chosen = hd.isNotEmpty
            ? hd.first
            : (files.isNotEmpty ? files.first : null);
        final videoUrl = chosen?['link'] as String?;
        if (thumb == null || videoUrl == null) continue;
        list.add(
          WallpaperItem(
            id: 'pexels_vid:$id',
            title: 'Live Loop #$id',
            sourceKind: WallpaperSourceKind.remote,
            isVideo: true,
            thumbUrl: thumb,
            fullUrl: videoUrl,
            category: 'Live Video',
          ),
        );
      }
    } else if (decoded['photos'] is List) {
      for (final rawPhoto in (decoded['photos'] as List).whereType<Map>()) {
        final id = rawPhoto['id']?.toString() ?? '';
        final src = rawPhoto['src'] as Map?;
        final thumb = src?['medium'] as String?;
        final full = (src?['portrait'] ?? src?['original']) as String?;
        if (thumb == null || full == null) continue;
        list.add(
          WallpaperItem(
            id: 'pexels:$id',
            title: (rawPhoto['alt'] as String?) ?? 'Pexels #$id',
            sourceKind: WallpaperSourceKind.remote,
            isVideo: false,
            thumbUrl: thumb,
            fullUrl: full,
            category: 'Pexels HD',
          ),
        );
      }
    }
    return list;
  }

  static Future<List<WallpaperItem>> _fetchFromCustomManifest(
    HttpClient client,
  ) async {
    final uri = Uri.parse(WallpaperApiConfig.customManifestUrl);
    final req = await client.getUrl(uri);
    final res = await req.close();
    if (res.statusCode != 200) return const [];
    final raw = await utf8.decoder.bind(res).join();
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];

    final list = <WallpaperItem>[];
    for (final rawItem in decoded.whereType<Map>()) {
      final full = rawItem['full_url'] as String?;
      if (full == null) continue;
      list.add(
        WallpaperItem(
          id: 'custom:${rawItem['id'] ?? full}',
          title: (rawItem['title'] as String?) ?? 'Wallpaper',
          sourceKind: WallpaperSourceKind.remote,
          isVideo: rawItem['is_video'] as bool? ?? false,
          thumbUrl: (rawItem['thumb_url'] as String?) ?? full,
          fullUrl: full,
          category: (rawItem['category'] as String?) ?? 'Featured',
        ),
      );
    }
    return list;
  }

  /// Downloads and caches a remote image/MP4 locally inside `wallpaper_cache/`.
  static Future<String> downloadToCache(WallpaperItem item) async {
    if (item.localFilePath != null) return item.localFilePath!;
    if (item.assetPath != null) {
      return materializeBundledAsset(item.assetPath!);
    }
    final url = item.fullUrl;
    if (url == null) {
      throw StateError('No wallpaper URL available.');
    }

    final docs = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(docs.path, 'wallpaper_cache'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final safeId = item.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final ext = p.extension(Uri.parse(url).path);
    final resolvedExt = ext.isNotEmpty
        ? ext
        : (item.isVideo ? '.mp4' : '.jpg');
    final targetFile = File(p.join(cacheDir.path, '$safeId$resolvedExt'));
    if (await targetFile.exists()) return targetFile.path;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('Download failed (${res.statusCode})');
      }
      final sink = targetFile.openWrite();
      await res.pipe(sink);
      return targetFile.path;
    } finally {
      client.close();
    }
  }

  /// Lightweight color palette extraction from an image file for Material Color Sync.
  static Future<({int primaryHex, int secondaryHex})?> extractColorsFromImage(
    String filePath,
  ) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 24,
        targetHeight: 24,
      );
      final frame = await codec.getNextFrame();
      final byteData = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      frame.image.dispose();
      if (byteData == null) return null;

      final pixels = byteData.buffer.asUint8List();
      int? bestPrimary;
      int? bestSecondary;
      var maxScore1 = -1.0;
      var maxScore2 = -1.0;

      for (var i = 0; i + 3 < pixels.length; i += 4) {
        final r = pixels[i];
        final g = pixels[i + 1];
        final b = pixels[i + 2];
        final maxC = [r, g, b].reduce((a, c) => a > c ? a : c);
        final minC = [r, g, b].reduce((a, c) => a < c ? a : c);
        final sat = maxC == 0 ? 0.0 : (maxC - minC) / maxC;
        final lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
        if (lum < 0.15 || lum > 0.92) continue;

        final score = sat * 2.0 + (1.0 - (lum - 0.5).abs());
        final argb = (0xFF << 24) | (r << 16) | (g << 8) | b;
        if (score > maxScore1) {
          maxScore2 = maxScore1;
          bestSecondary = bestPrimary;
          maxScore1 = score;
          bestPrimary = argb;
        } else if (score > maxScore2 && argb != bestPrimary) {
          maxScore2 = score;
          bestSecondary = argb;
        }
      }

      if (bestPrimary == null) return null;
      return (
        primaryHex: bestPrimary,
        secondaryHex: bestSecondary ?? bestPrimary,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Free-source HD & Live Wallpaper API configuration.
///
/// Wallhaven search works out of the box with no API key for SFW wallpapers.
/// You can optionally add your free Pexels API key below to unlock curated
/// HD photos and looping MP4 live wallpaper videos in the Wallpaper Studio.
class WallpaperApiConfig {
  /// Optional free Pexels API key (https://www.pexels.com/api/).
  static const String pexelsApiKey = '';

  /// Wallhaven public SFW JSON search endpoint (no key needed).
  static const String wallhavenSearchEndpoint =
      'https://wallhaven.cc/api/v1/search';

  /// Pexels curated / search endpoints (used when [pexelsApiKey] is set).
  static const String pexelsPhotoSearchEndpoint =
      'https://api.pexels.com/v1/search';
  static const String pexelsVideoSearchEndpoint =
      'https://api.pexels.com/videos/search';

  /// Optional custom JSON manifest URL returning a list of `{id, title, thumb_url, full_url, is_video}`.
  static const String customManifestUrl = '';

  static bool get hasPexelsKey => pexelsApiKey.trim().isNotEmpty;
  static bool get hasCustomManifest => customManifestUrl.trim().isNotEmpty;
}

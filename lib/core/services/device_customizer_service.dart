import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/s24_studio_config.dart';

class DeviceCustomizerService {
  static const MethodChannel _channel = MethodChannel(
    'com.shivam.finzy.finzy/device_customizer',
  );
  static const String _configFileName = 's24_studio_config.json';

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<File> _configFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _configFileName));
  }

  static Future<S24StudioConfig> loadConfig() async {
    try {
      final file = await _configFile();
      if (!await file.exists()) return const S24StudioConfig();
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return S24StudioConfig.fromJson(decoded);
      }
    } catch (_) {
      // Fallback to defaults
    }
    return const S24StudioConfig();
  }

  static Future<void> saveConfig(
    S24StudioConfig config, {
    String? balanceText,
    String? todaySpentText,
    String? safeSpendText,
  }) async {
    final file = await _configFile();
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(config.toJson()),
      flush: true,
    );
    await syncNativePrefs(
      config,
      balanceText: balanceText,
      todaySpentText: todaySpentText,
      safeSpendText: safeSpendText,
    );
  }

  static Future<void> syncNativePrefs(
    S24StudioConfig config, {
    String? balanceText,
    String? todaySpentText,
    String? safeSpendText,
  }) async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('syncConfig', {
        ...config.toJson(),
        'balance_text': ?balanceText,
        'today_spent_text': ?todaySpentText,
        'safe_spend_text': ?safeSpendText,
      });
    } catch (_) {}
  }

  static Future<String?> getInitialRoute() async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('getInitialRoute');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openLiveWallpaperPicker() async {
    if (!isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openLiveWallpaperPicker');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// target: 1 = Home, 2 = Lock Screen, 3 = Both
  static Future<bool> setStaticWallpaper(
    String filePath, {
    int target = 3,
  }) async {
    if (!isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('setStaticWallpaper', {
        'path': filePath,
        'target': target,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> canDrawOverlays() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<void> previewChargingAnimation() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('previewChargingAnimation');
    } catch (_) {}
  }

  static Future<bool> pinHomeWidget(String kind) async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('pinHomeWidget', {'kind': kind}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> refreshAllWidgets() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('refreshAllWidgets');
    } catch (_) {}
  }

  static Future<bool> hasNotificationListenerPermission() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'hasNotificationListenerPermission',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationListenerSettings() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {}
  }

  static Future<bool> switchAppIcon(String iconKey) async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('switchAppIcon', {
            'icon_key': iconKey,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, String>>> getInstalledApps() async {
    if (!isAndroid) return const [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map(
            (e) => {
              'package': e['package']?.toString() ?? '',
              'label': e['label']?.toString() ?? '',
            },
          )
          .where((e) => e['package']!.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<bool> pinThemedAppShortcut({
    required String packageName,
    required String label,
    required String packKey,
  }) async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('pinThemedAppShortcut', {
            'package': packageName,
            'label': label,
            'pack_key': packKey,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasCameraPermission() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('hasCameraPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestCameraPermission() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('requestCameraPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> captureIntruderSnapshot() async {
    if (!isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('captureIntruderSnapshot');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> isDeviceAdminActive() async {
    if (!isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isDeviceAdminActive') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestDeviceAdmin() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('requestDeviceAdmin');
    } catch (_) {}
  }

  static Future<void> removeDeviceAdmin() async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('removeDeviceAdmin');
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> consumePendingDeviceLockAlerts() async {
    if (!isAndroid) return const [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'consumePendingDeviceLockAlerts',
      );
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

import 'package:material_ui/material_ui.dart';

import '../core/db/daos/security_event_dao.dart';
import '../core/services/device_customizer_service.dart';
import '../core/services/pin_lock_service.dart';
import '../core/services/profile_service.dart';
import '../core/theme/app_theme.dart';
import '../models/s24_studio_config.dart';
import '../models/security_event_model.dart';
import '../models/user_profile.dart';

class ProfileStore extends ChangeNotifier {
  final SecurityEventDao _securityDao = SecurityEventDao();

  UserProfile _profile = const UserProfile(name: '');
  S24StudioConfig _s24Config = const S24StudioConfig();
  List<SecurityEventModel> _securityEvents = [];
  bool _isLocked = false;

  UserProfile get profile => _profile;
  S24StudioConfig get s24Config => _s24Config;
  List<SecurityEventModel> get securityEvents =>
      List.unmodifiable(_securityEvents);
  int get unacknowledgedSecurityCount =>
      _securityEvents.where((e) => !e.acknowledged).length;
  bool get isOnboarded => _profile.isOnboarded;
  String get userName => _profile.name.isEmpty ? 'Friend' : _profile.name;
  double get openingBalance => _profile.openingBalance;
  String get defaultPaymentMode => _profile.defaultPaymentMode;
  String get themeKey => _profile.themeKey;
  FinzyThemePreset get themePreset => AppTheme.presetFor(_profile.themeKey);
  bool get isAppLockEnabled => _profile.isAppLockEnabled;
  bool get hasPinLock => _profile.hasPinLock;
  bool get biometricEnabled => _profile.biometricEnabled;
  bool get isLocked => _isLocked;

  Future<void> load() async {
    _profile = await ProfileService.loadProfile();
    _s24Config = await DeviceCustomizerService.loadConfig();
    _securityEvents = await _securityDao.getAll();
    final pendingAlerts =
        await DeviceCustomizerService.consumePendingDeviceLockAlerts();
    for (final alert in pendingAlerts) {
      final attempts = (alert['attempts'] as num?)?.toInt() ?? 5;
      final rawAt = alert['captured_at'] as String?;
      final capturedAt =
          rawAt != null ? DateTime.tryParse(rawAt) : DateTime.now();
      await _securityDao.insert(
        SecurityEventModel(
          source: 'device_lock',
          attemptCount: attempts,
          note: 'Detected on Samsung lock screen',
          capturedAt: capturedAt,
        ),
      );
    }
    if (pendingAlerts.isNotEmpty) {
      _securityEvents = await _securityDao.getAll();
    }
    _isLocked = _profile.isOnboarded && _profile.isAppLockEnabled;
    notifyListeners();
  }

  Future<void> updateS24Config(
    S24StudioConfig next, {
    String? balanceText,
    String? todaySpentText,
    String? safeSpendText,
  }) async {
    _s24Config = next;
    await DeviceCustomizerService.saveConfig(
      next,
      balanceText: balanceText,
      todaySpentText: todaySpentText,
      safeSpendText: safeSpendText,
    );
    notifyListeners();
  }

  Future<void> recordSecurityEvent(SecurityEventModel event) async {
    await _securityDao.insert(event);
    _securityEvents = await _securityDao.getAll();
    notifyListeners();
  }

  Future<void> markSecurityEventsRead() async {
    await _securityDao.markAllAcknowledged();
    _securityEvents = await _securityDao.getAll();
    notifyListeners();
  }

  Future<void> deleteSecurityEvent(int id) async {
    await _securityDao.delete(id);
    _securityEvents = await _securityDao.getAll();
    notifyListeners();
  }

  Future<void> clearSecurityEvents() async {
    await _securityDao.clearAll();
    _securityEvents = [];
    notifyListeners();
  }

  void setProfileForTest(UserProfile profile) {
    _profile = profile;
    _isLocked = profile.isOnboarded && profile.isAppLockEnabled;
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String name,
    required double openingBalance,
    required String defaultPaymentMode,
  }) async {
    _profile = UserProfile(
      name: name.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
      isOnboarded: true,
      themeKey: _profile.themeKey,
    );
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
    String? themeKey,
  }) async {
    _profile = _profile.copyWith(
      name: name?.trim(),
      openingBalance: openingBalance,
      defaultPaymentMode: defaultPaymentMode,
      themeKey: themeKey,
    );
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> setPinLock(String pin) async {
    _profile = _profile.copyWith(pinHash: PinLockService.hashPin(pin));
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> disableAppLock() async {
    _profile = _profile.copyWith(clearPinHash: true, biometricEnabled: false);
    _isLocked = false;
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _profile = _profile.copyWith(biometricEnabled: enabled);
    await ProfileService.saveProfile(_profile);
    notifyListeners();
  }

  bool verifyPinAndUnlock(String pin) {
    if (PinLockService.verifyPin(pin, _profile.pinHash)) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> unlockWithBiometrics() async {
    final ok = await PinLockService.authenticateWithBiometrics();
    if (ok) {
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  void lockIfEnabled() {
    if (_profile.isOnboarded && _profile.isAppLockEnabled && !_isLocked) {
      _isLocked = true;
      notifyListeners();
    }
  }
}

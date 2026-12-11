import 'package:material_ui/material_ui.dart';

import '../core/services/pin_lock_service.dart';
import '../core/services/profile_service.dart';
import '../core/theme/app_theme.dart';
import '../models/user_profile.dart';

class ProfileStore extends ChangeNotifier {
  UserProfile _profile = const UserProfile(name: '');
  bool _isLocked = false;

  UserProfile get profile => _profile;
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
    _isLocked = _profile.isOnboarded && _profile.isAppLockEnabled;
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

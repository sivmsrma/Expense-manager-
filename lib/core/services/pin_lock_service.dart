import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class PinLockService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static String hashPin(String pin) {
    final bytes = utf8.encode('finzy_pin_v1:$pin');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPin(String pin, String? storedHash) {
    if (storedHash == null || storedHash.isEmpty) return true;
    return hashPin(pin) == storedHash;
  }

  static Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck && !isSupported) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateWithBiometrics() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Unlock Finzy to view your personal finances',
        biometricOnly: false,
      );
    } catch (_) {
      return false;
    }
  }
}

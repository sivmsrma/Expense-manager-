import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/device_customizer_service.dart';
import '../core/theme/app_theme.dart';
import '../models/security_event_model.dart';
import '../state/finzy_store.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  String _enteredPin = '';
  String? _errorText;
  bool _triedAutoBiometric = false;
  int _failedAttempts = 0;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profileStore = FinzyScope.of(context).profileStore;
    if (!_triedAutoBiometric && profileStore.biometricEnabled) {
      _triedAutoBiometric = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        profileStore.unlockWithBiometrics();
      });
    }
  }

  void _onDigitTap(String digit) {
    if (_cooldownSeconds > 0 || _enteredPin.length >= 4) return;
    final profileStore = FinzyScope.of(context).profileStore;
    if (profileStore.s24Config.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _errorText = null;
      _enteredPin += digit;
    });

    if (_enteredPin.length == 4) {
      final ok = profileStore.verifyPinAndUnlock(_enteredPin);
      if (ok) {
        _failedAttempts = 0;
      } else {
        _failedAttempts++;
        final threshold = profileStore.s24Config.failedPinThreshold;
        final hitThreshold = _failedAttempts > 0 && _failedAttempts % threshold == 0;
        if (hitThreshold) {
          _triggerIntruderCapture(profileStore, _failedAttempts);
          _startCooldown();
        }
        setState(() {
          _errorText = hitThreshold
              ? 'Too many failed attempts. Locked for 30s.'
              : 'Incorrect PIN ($_failedAttempts/$threshold attempts).';
          _enteredPin = '';
        });
      }
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _cooldownSeconds = 0;
          _errorText = null;
        });
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _triggerIntruderCapture(
    ProfileStore profileStore,
    int attempts,
  ) async {
    String? photoPath;
    if (profileStore.s24Config.intruderSelfieEnabled) {
      photoPath = await DeviceCustomizerService.captureIntruderSnapshot();
    }
    await profileStore.recordSecurityEvent(
      SecurityEventModel(
        source: 'app_lock',
        attemptCount: attempts,
        photoPath: photoPath,
        note: photoPath != null
            ? 'Front camera snapshot captured'
            : 'Failed PIN threshold reached',
      ),
    );
  }

  void _onBackspace() {
    if (_enteredPin.isEmpty) return;
    setState(() {
      _errorText = null;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profileStore = FinzyScope.of(context).profileStore;
    final preset = profileStore.themePreset;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: preset.gradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Welcome back, ${profileStore.userName}',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Enter your 4-digit PIN to unlock Finzy',
                style: TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 26),

              if (profileStore.hasPinLock) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _enteredPin.length;
                    return Container(
                      width: 18,
                      height: 18,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? preset.secondary
                            : Colors.grey.shade300,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 20,
                  child: _cooldownSeconds > 0
                      ? Text(
                          'Try again in ${_cooldownSeconds}s',
                          style: const TextStyle(
                            color: AppTheme.expenseRed,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      : (_errorText != null
                          ? Text(
                              _errorText!,
                              style: const TextStyle(
                                color: AppTheme.expenseRed,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null),
                ),
                const SizedBox(height: 20),
                _PinPad(
                  onDigit: _onDigitTap,
                  onBackspace: _onBackspace,
                  onBiometric: profileStore.biometricEnabled
                      ? () => profileStore.unlockWithBiometrics()
                      : null,
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: () => profileStore.unlockWithBiometrics(),
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: const Text('Unlock with Biometrics'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PinPad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  const _PinPad({
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      children: [
        ...rows.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row
                  .map((d) => _PinKey(label: d, onTap: () => onDigit(d)))
                  .toList(),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (onBiometric != null)
              _PinIconKey(
                icon: Icons.fingerprint_rounded,
                onTap: onBiometric!,
              )
            else
              const SizedBox(width: 68, height: 68),
            _PinKey(label: '0', onTap: () => onDigit('0')),
            _PinIconKey(
              icon: Icons.backspace_outlined,
              onTap: onBackspace,
            ),
          ],
        ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PinKey({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Material(
        color: AppTheme.cardWhite,
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinIconKey extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _PinIconKey({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: Icon(icon, size: 28, color: AppTheme.textDark),
          ),
        ),
      ),
    );
  }
}

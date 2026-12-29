import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/services/device_customizer_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/finzy_store.dart';

class IntruderLogsScreen extends StatefulWidget {
  const IntruderLogsScreen({super.key});

  @override
  State<IntruderLogsScreen> createState() => _IntruderLogsScreenState();
}

class _IntruderLogsScreenState extends State<IntruderLogsScreen> {
  bool _hasCamera = false;
  bool _deviceAdminActive = false;

  @override
  void initState() {
    super.initState();
    _refreshPermissions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FinzyScope.of(context).profileStore.markSecurityEventsRead();
      }
    });
  }

  Future<void> _refreshPermissions() async {
    final results = await Future.wait([
      DeviceCustomizerService.hasCameraPermission(),
      DeviceCustomizerService.isDeviceAdminActive(),
    ]);
    if (!mounted) return;
    setState(() {
      _hasCamera = results[0];
      _deviceAdminActive = results[1];
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = FinzyScope.of(context).profileStore;
    final config = profile.s24Config;
    final events = profile.securityEvents;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        title: const Text('Intruder Security & Audit'),
        actions: [
          if (events.isNotEmpty)
            IconButton(
              tooltip: 'Clear All Logs',
              onPressed: () => profile.clearSecurityEvents(),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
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
                  title: const Text('Intruder Selfie (Finzy App Lock)'),
                  subtitle: Text(
                    _hasCamera
                        ? 'Captures front photo silently on ${config.failedPinThreshold} wrong PINs'
                        : 'Requires Camera permission when enabled',
                  ),
                  value: config.intruderSelfieEnabled,
                  onChanged: (val) async {
                    if (val && !_hasCamera) {
                      final granted =
                          await DeviceCustomizerService.requestCameraPermission();
                      await _refreshPermissions();
                      if (!granted) return;
                    }
                    await profile.updateS24Config(
                      config.copyWith(intruderSelfieEnabled: val),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Phone Lock-Screen Monitor (Device Admin)'),
                  subtitle: Text(
                    _deviceAdminActive
                        ? 'Active: Logs timestamps if S24 unlock fails ${config.failedPinThreshold}+ times'
                        : 'Optional: Counts failed phone lock-screen attempts (Android blocks silent background camera while locked)',
                  ),
                  value: config.deviceAdminMonitorEnabled && _deviceAdminActive,
                  onChanged: (val) async {
                    if (val) {
                      await DeviceCustomizerService.requestDeviceAdmin();
                    } else {
                      await DeviceCustomizerService.removeDeviceAdmin();
                    }
                    await profile.updateS24Config(
                      config.copyWith(deviceAdminMonitorEnabled: val),
                    );
                    await _refreshPermissions();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'Wrong PIN Threshold',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final t in const [3, 5, 7])
                ChoiceChip(
                  label: Text('$t wrong attempts'),
                  selected: config.failedPinThreshold == t,
                  onSelected: (_) => profile.updateS24Config(
                    config.copyWith(failedPinThreshold: t),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),

          Text(
            'Security Events (${events.length})',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          if (events.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.softCardShadow,
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 42,
                    color: AppTheme.incomeGreen,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No intruder events recorded',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Failed unlock snapshots and lock-screen alerts appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
                  ),
                ],
              ),
            )
          else
            ...events.map((e) {
              final hasFile =
                  e.photoPath != null && File(e.photoPath!).existsSync();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppTheme.cardWhite,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: ListTile(
                  leading: hasFile
                      ? GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              child: Image.file(
                                File(e.photoPath!),
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(e.photoPath!),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          ),
                        )
                      : CircleAvatar(
                          backgroundColor:
                              AppTheme.expenseRed.withValues(alpha: 0.14),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: AppTheme.expenseRed,
                          ),
                        ),
                  title: Text(
                    '${e.sourceLabel} • ${e.attemptCount} failed attempts',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '${DateFormatter.formatFullDate(e.capturedAt)} at ${DateFormatter.formatTimeOnly(e.capturedAt)}'
                    '${e.note != null ? '\n${e.note}' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: e.id == null
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.expenseRed,
                          ),
                          onPressed: () => profile.deleteSecurityEvent(e.id!),
                        ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

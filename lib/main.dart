import 'package:material_ui/material_ui.dart';

import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'screens/app_lock_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/finzy_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.instance.init();
  runApp(const FinzyApp());
}

class FinzyApp extends StatefulWidget {
  final FinzyStore? store;

  const FinzyApp({super.key, this.store});

  @override
  State<FinzyApp> createState() => _FinzyAppState();
}

class _FinzyAppState extends State<FinzyApp> with WidgetsBindingObserver {
  late final FinzyStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.store != null) {
      _store = widget.store!;
      _ownsStore = false;
    } else {
      _store = FinzyStore();
      _ownsStore = true;
      _store.loadAll();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _store.profileStore.lockIfEnabled();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FinzyScope(
      store: _store,
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final profile = _store.profileStore;
          return MaterialApp(
            title: 'Finzy',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildLightTheme(profile.themeKey),
            home: _store.isLoading
                ? const Scaffold(
                    backgroundColor: AppTheme.bgLight,
                    body: Center(child: CircularProgressIndicator()),
                  )
                : (!profile.isOnboarded
                      ? const OnboardingScreen()
                      : (profile.isLocked
                            ? const AppLockScreen()
                            : const MainShell())),
          );
        },
      ),
    );
  }
}

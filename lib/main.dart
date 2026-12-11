import 'package:material_ui/material_ui.dart';

import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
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

class _FinzyAppState extends State<FinzyApp> {
  late final FinzyStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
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
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FinzyScope(
      store: _store,
      child: MaterialApp(
        title: 'Finzy',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            if (_store.isLoading) {
              return const Scaffold(
                backgroundColor: AppTheme.bgLight,
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return _store.isOnboarded
                ? const MainShell()
                : const OnboardingScreen();
          },
        ),
      ),
    );
  }
}

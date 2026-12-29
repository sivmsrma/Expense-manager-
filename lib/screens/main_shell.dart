import 'package:material_ui/material_ui.dart';

import '../core/services/device_customizer_service.dart';
import '../core/theme/app_theme.dart';
import 'add_transaction_sheet.dart';
import 'add_udhar_sheet.dart';
import 'analytics_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 's24_studio/intruder_logs_screen.dart';
import 's24_studio/s24_studio_screen.dart';
import 'settings_screen.dart';
import 'udhar_screen.dart';
import 'vouchers_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleInitialRoute());
  }

  Future<void> _handleInitialRoute() async {
    final route = await DeviceCustomizerService.getInitialRoute();
    if (!mounted || route == null) return;
    switch (route) {
      case 'add_transaction':
        await showAddTransactionSheet(context);
      case 'vouchers':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const VouchersScreen()),
        );
      case 's24_studio':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const S24StudioScreen()),
        );
      case 'intruder_logs':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const IntruderLogsScreen()),
        );
    }
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onSeeAllPressed: () => _switchTab(1),
        onOpenUdharPressed: () => _switchTab(2),
        onOpenSettingsPressed: _openSettings,
      ),
      const HistoryScreen(),
      const UdharScreen(),
      const AnalyticsScreen(),
    ];

    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),

          // Quick Add (+) Floating Button positioned cleanly above the pill bar
          Positioned(
            right: 20,
            bottom: bottomPadding + 92,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryCoral.withValues(alpha: 0.36),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    if (_currentIndex == 2) {
                      showAddUdharSheet(context);
                    } else {
                      showAddTransactionSheet(context);
                    }
                  },
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),

          // Floating Pill Bottom Navigation Bar matching reference design
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomPadding + 14,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.cardWhite,
                borderRadius: BorderRadius.circular(36),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.1),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _PillNavItem(
                    label: 'Home',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    isSelected: _currentIndex == 0,
                    onTap: () => _switchTab(0),
                  ),
                  _PillNavItem(
                    label: 'History',
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    isSelected: _currentIndex == 1,
                    onTap: () => _switchTab(1),
                  ),
                  _PillNavItem(
                    label: 'Lending',
                    icon: Icons.handshake_outlined,
                    activeIcon: Icons.handshake_rounded,
                    isSelected: _currentIndex == 2,
                    onTap: () => _switchTab(2),
                  ),
                  _PillNavItem(
                    label: 'Analytics',
                    icon: Icons.bar_chart_outlined,
                    activeIcon: Icons.bar_chart_rounded,
                    isSelected: _currentIndex == 3,
                    onTap: () => _switchTab(3),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillNavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PillNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
  });

  static const LinearGradient _activeIconGradient = LinearGradient(
    colors: [
      Color(0xFF00C853),
      Color(0xFF00B0FF),
      Color(0xFF9B51E0),
      Color(0xFFFF6B6B),
    ],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF3F4F9) : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected)
                ShaderMask(
                  shaderCallback: (bounds) =>
                      _activeIconGradient.createShader(bounds),
                  blendMode: BlendMode.srcIn,
                  child: Icon(activeIcon, size: 24, color: Colors.white),
                )
              else
                Icon(icon, size: 24, color: AppTheme.textMuted),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppTheme.textDark : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

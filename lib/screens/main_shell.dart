import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'add_transaction_sheet.dart';
import 'analytics_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    // Tab order matches reference mockups: Home | Analytics | + | History | Settings
    final screens = [
      HomeScreen(
        onSeeAllPressed: () => _switchTab(2),
        onProfilePressed: () => _switchTab(3),
      ),
      const AnalyticsScreen(),
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryCoral.withValues(alpha: 0.36),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () => showAddTransactionSheet(context),
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: AppTheme.cardWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 14,
        shadowColor: const Color(0xFF1E293B).withValues(alpha: 0.08),
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        padding: EdgeInsets.zero,
        height: 62,
        child: Row(
          children: [
            _NavIconTab(
              icon: Icons.home_rounded,
              tooltip: 'Home',
              isSelected: _currentIndex == 0,
              activeColor: AppTheme.primaryCoral,
              onTap: () => _switchTab(0),
            ),
            _NavIconTab(
              icon: Icons.bar_chart_rounded,
              tooltip: 'Analytics',
              isSelected: _currentIndex == 1,
              activeColor: AppTheme.primaryCoral,
              onTap: () => _switchTab(1),
            ),
            const SizedBox(width: 64),
            _NavIconTab(
              icon: Icons.account_balance_wallet_outlined,
              tooltip: 'History',
              isSelected: _currentIndex == 2,
              activeColor: AppTheme.primaryPurple,
              onTap: () => _switchTab(2),
            ),
            _NavIconTab(
              icon: Icons.person_outline_rounded,
              tooltip: 'Settings',
              isSelected: _currentIndex == 3,
              activeColor: AppTheme.primaryPurple,
              onTap: () => _switchTab(3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconTab extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _NavIconTab({
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Icon(
              icon,
              color: isSelected ? activeColor : AppTheme.textMuted,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

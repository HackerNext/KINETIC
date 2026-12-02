import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import 'home_screen.dart';
import 'apps_screen.dart';
import 'focus_screen.dart';
import 'stats_screen.dart';
import 'guard_screen.dart';

class MainShell extends StatefulWidget {
  final KineticController controller;

  const MainShell({super.key, required this.controller});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.refreshSystemState();
    }
  }

  void _navigateTo(int index) {
    setState(() => _currentIndex = index);
    widget.controller.refreshSystemState();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(controller: widget.controller, onNavigate: _navigateTo),
      AppsScreen(controller: widget.controller),
      FocusScreen(controller: widget.controller),
      StatsScreen(controller: widget.controller),
      GuardScreen(controller: widget.controller),
    ];

    return Scaffold(
      backgroundColor: BrutalColors.bgPitch,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: _BrutalBottomNav(
        currentIndex: _currentIndex,
        onSelect: _navigateTo,
      ),
    );
  }
}

class _BrutalBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _BrutalBottomNav({
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: BrutalColors.bgPitch,
        border: Border(
          top: BorderSide(color: BrutalColors.starkWhite, width: 2.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 74,
          child: Row(
            children: [
              _NavItem(
                label: 'HOME',
                icon: Icons.home_filled,
                selected: currentIndex == 0,
                onTap: () => onSelect(0),
              ),
              _NavItem(
                label: 'APPS',
                icon: Icons.grid_view_rounded,
                selected: currentIndex == 1,
                onTap: () => onSelect(1),
              ),
              _FocusCenterNavItem(
                selected: currentIndex == 2,
                onTap: () => onSelect(2),
              ),
              _NavItem(
                label: 'STATS',
                icon: Icons.schedule_rounded,
                selected: currentIndex == 3,
                onTap: () => onSelect(3),
              ),
              _NavItem(
                label: 'GUARD',
                icon: Icons.shield_rounded,
                selected: currentIndex == 4,
                onTap: () => onSelect(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? BrutalColors.accentYellow : BrutalColors.starkWhite;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: BrutalTypography.mono(10, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusCenterNavItem extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _FocusCenterNavItem({
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            width: 58,
            height: 52,
            decoration: BoxDecoration(
              color: BrutalColors.accentYellow,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: BrutalColors.pureBlack, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: BrutalColors.starkWhite,
                  offset: selected ? const Offset(2, 2) : const Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: BrutalColors.pureBlack,
                  size: 22,
                ),
                Text(
                  'FOCUS',
                  style: BrutalTypography.mono(9, color: BrutalColors.pureBlack),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

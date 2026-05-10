import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../settings/settings_screen.dart';
import 'driver_home_screen.dart';
import 'driver_provider.dart';
import 'earnings_screen.dart';

// ─── Main Shell ───────────────────────────────────────────────────────────────

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _tab = 0;

  static const _tabs = [
    _TabItem(icon: Icons.map_rounded,      activeIcon: Icons.map_rounded,      label: 'Accueil'),
    _TabItem(icon: Icons.payments_outlined, activeIcon: Icons.payments_rounded, label: 'Gains'),
    _TabItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Compte'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<DriverState>(driverProvider, (_, next) {
      if (next.pendingRequest != null && context.mounted) {
        context.push('/ride-request');
      }
      if (next.activeRide != null && context.mounted) {
        context.go('/ride-active');
      }
    });

    return Scaffold(
      // extendBody allows the map to go under the floating nav
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        children: const [
          DriverHomeScreen(),
          EarningsScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _FloatingNav(
        currentIndex: _tab,
        tabs: _tabs,
        isDark: isDark,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

// ─── Tab descriptor ───────────────────────────────────────────────────────────

class _TabItem {
  final IconData icon, activeIcon;
  final String label;
  const _TabItem({required this.icon, required this.activeIcon, required this.label});
}

// ─── Floating Nav Bar ─────────────────────────────────────────────────────────

class _FloatingNav extends StatelessWidget {
  final int currentIndex;
  final List<_TabItem> tabs;
  final bool isDark;
  final ValueChanged<int> onTap;

  const _FloatingNav({
    required this.currentIndex,
    required this.tabs,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkCard : Colors.white;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 8),
                spreadRadius: -2,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: tabs.asMap().entries.map((entry) {
              final i    = entry.key;
              final tab  = entry.value;
              final selected = i == currentIndex;
              return _NavPill(
                tab:      tab,
                selected: selected,
                isDark:   isDark,
                onTap:    () => onTap(i),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ─── Nav Pill Item ────────────────────────────────────────────────────────────

class _NavPill extends StatelessWidget {
  final _TabItem tab;
  final bool selected, isDark;
  final VoidCallback onTap;

  const _NavPill({
    required this.tab, required this.selected,
    required this.isDark, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unselectedColor = isDark ? Colors.white38 : Colors.black38;

    return Expanded(
      // Selected item gets more horizontal space for the label
      flex: selected ? 3 : 2,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: 46,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: selected
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(tab.activeIcon, size: 20, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      tab.label,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                )
              : Icon(tab.icon, size: 22, color: unselectedColor),
        ),
      ),
    );
  }
}

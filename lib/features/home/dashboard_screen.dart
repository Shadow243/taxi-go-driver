import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import 'driver_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverState = ref.watch(driverProvider);
    final authState   = ref.watch(authProvider);
    final isDark      = Theme.of(context).brightness == Brightness.dark;

    // Navigate to ride request when one arrives
    ref.listen<DriverState>(driverProvider, (_, next) {
      if (next.pendingRequest != null && context.mounted) {
        context.push('/ride-request');
      }
      if (next.activeRide != null && context.mounted) {
        context.go('/ride-active');
      }
    });

    final bg      = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  // Avatar
                  GestureDetector(
                    onTap: () => context.push('/settings'),
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.1),
                        border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: const Icon(Icons.person_rounded,
                          color: AppColors.primary, size: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour, ${authState.userName?.split(' ').first ?? 'Chauffeur'} 👋',
                          style: GoogleFonts.inter(
                              fontSize: 16, fontWeight: FontWeight.w700,
                              color: textPri),
                        ),
                        Text(
                          driverState.isOnline
                              ? 'En ligne · disponible'
                              : 'Hors ligne',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              color: driverState.isOnline
                                  ? AppColors.online
                                  : textSec),
                        ),
                      ],
                    ),
                  ),
                  // Earnings badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded,
                            size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          '${driverState.todayEarnings.toStringAsFixed(0)} CDF',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ── BIG Online/Offline toggle (hero of the screen) ─────────────
            _OnlineToggle(
              isOnline: driverState.isOnline,
              isLoading: driverState.isLoading,
              onToggle: () =>
                  ref.read(driverProvider.notifier).toggleOnline(),
            ),

            const SizedBox(height: 32),

            // ── Stats row ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Courses aujourd\'hui',
                      value: '${driverState.todayRides}',
                      icon: Icons.directions_car_rounded,
                      isDark: isDark, card: card, border: border,
                      textPri: textPri, textSec: textSec,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Gains du jour',
                      value: '${driverState.todayEarnings.toStringAsFixed(0)} CDF',
                      icon: Icons.payments_rounded,
                      isDark: isDark, card: card, border: border,
                      textPri: textPri, textSec: textSec,
                      highlight: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Info / hint card ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _HintCard(
                  isOnline: driverState.isOnline,
                  isDark: isDark, card: card,
                  border: border, textSec: textSec),
            ),

            const Spacer(),

            // ── Quick actions row ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 0, 20, MediaQuery.paddingOf(context).bottom + 16),
              child: Row(
                children: [
                  _QuickAction(
                    icon: Icons.history_rounded,
                    label: 'Historique',
                    onTap: () {},
                    isDark: isDark,
                  ),
                  const SizedBox(width: 10),
                  _QuickAction(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Gains',
                    onTap: () {},
                    isDark: isDark,
                  ),
                  const SizedBox(width: 10),
                  _QuickAction(
                    icon: Icons.settings_rounded,
                    label: 'Paramètres',
                    onTap: () => context.push('/settings'),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Big Online Toggle (hero widget) ─────────────────────────────────────────

class _OnlineToggle extends StatefulWidget {
  final bool isOnline, isLoading;
  final VoidCallback onToggle;
  const _OnlineToggle(
      {required this.isOnline, required this.isLoading,
       required this.onToggle});

  @override
  State<_OnlineToggle> createState() => _OnlineToggleState();
}

class _OnlineToggleState extends State<_OnlineToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _pulseAnim =
        Tween(begin: 0.95, end: 1.05).animate(
            CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color  = widget.isOnline ? AppColors.online : AppColors.offline;
    final label  = widget.isOnline ? 'EN LIGNE' : 'HORS LIGNE';
    final sublabel = widget.isOnline
        ? 'Vous recevez des demandes'
        : 'Appuyez pour commencer';

    return GestureDetector(
      onTap: widget.isLoading ? null : widget.onToggle,
      child: Column(
        children: [
          // Big circle button
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(
              scale: widget.isOnline ? _pulseAnim.value : 1.0,
              child: child,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer glow ring (only when online)
                if (widget.isOnline)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 160, height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.1),
                    ),
                  ),
                // Inner ring
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  width: 132, height: 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.15),
                  ),
                ),
                // Main button
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  width: 108, height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.45),
                        blurRadius: 28, spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: widget.isLoading
                      ? const Center(
                          child: SizedBox(
                            width: 28, height: 28,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 3),
                          ),
                        )
                      : Icon(
                          widget.isOnline
                              ? Icons.power_settings_new_rounded
                              : Icons.power_settings_new_rounded,
                          color: Colors.white,
                          size: 44,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              label,
              key: ValueKey(label),
              style: GoogleFonts.inter(
                fontSize: 18, fontWeight: FontWeight.w900,
                color: color, letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(sublabel,
              style: GoogleFonts.inter(
                  fontSize: 13, color: Colors.grey.shade500)),
        ],
      ),
    );
  }
}

// ─── Stat Card ────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool isDark, highlight;
  final Color card, border, textPri, textSec;

  const _StatCard({
    required this.label, required this.value, required this.icon,
    required this.isDark, required this.card, required this.border,
    required this.textPri, required this.textSec, this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.primary.withValues(alpha: 0.08)
            : card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: highlight ? AppColors.primary.withValues(alpha: 0.3) : border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon,
              size: 20,
              color: highlight ? AppColors.primary : textSec),
          const SizedBox(height: 8),
          Text(value,
              style: GoogleFonts.inter(
                  fontSize: 18, fontWeight: FontWeight.w900,
                  color: highlight ? AppColors.primary : textPri)),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.inter(fontSize: 11, color: textSec)),
        ],
      ),
    );
  }
}

// ─── Hint Card ────────────────────────────────────────────────────────────────

class _HintCard extends StatelessWidget {
  final bool isOnline, isDark;
  final Color card, border, textSec;

  const _HintCard({
    required this.isOnline, required this.isDark,
    required this.card, required this.border, required this.textSec,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Container(
        key: ValueKey(isOnline),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Icon(
              isOnline
                  ? Icons.wifi_rounded
                  : Icons.wifi_off_rounded,
              color: isOnline ? AppColors.online : Colors.grey,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isOnline
                    ? 'Vous êtes visible par les passagers à proximité. Les demandes de course apparaîtront ici.'
                    : 'Activez le mode en ligne pour commencer à recevoir des courses.',
                style: GoogleFonts.inter(fontSize: 13, color: textSec),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Quick Action ─────────────────────────────────────────────────────────────

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDark;

  const _QuickAction({
    required this.icon, required this.label,
    required this.onTap, required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkCard : Colors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Icon(icon, size: 22, color: AppColors.primary),
              const SizedBox(height: 4),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import 'driver_provider.dart';

class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverState = ref.watch(driverProvider);
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final bg      = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final topPad  = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mes gains',
                      style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.4)),
                  const SizedBox(height: 20),

                  // Today's earnings
                  Row(
                    children: [
                      Expanded(
                        child: _EarningCard(
                          label: "Aujourd'hui",
                          amount: driverState.todayEarnings,
                          icon: Icons.today_rounded,
                          light: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _EarningCard(
                          label: 'Courses',
                          amount: driverState.todayRides.toDouble(),
                          icon: Icons.directions_car_rounded,
                          isCurrency: false,
                          light: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Weekly summary ─────────────────────────────────────────
                Text('Cette semaine',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPri)),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      _WeekRow(day: 'Lun', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: 'Mar', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: 'Mer', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: 'Jeu', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: 'Ven', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: 'Sam', amount: 0, max: 50000, textSec: textSec, textPri: textPri),
                      _WeekRow(day: "Auj", amount: driverState.todayEarnings,
                          max: 50000, textSec: textSec, textPri: textPri, isToday: true),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Tips ──────────────────────────────────────────────────
                Text('Conseils pour gagner plus',
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPri)),
                const SizedBox(height: 10),

                _TipCard(
                  icon: Icons.access_time_rounded,
                  color: const Color(0xFF1DB954),
                  title: 'Heures de pointe',
                  subtitle: '06h30–09h00 et 17h00–20h00 en semaine',
                  isDark: isDark, border: border, card: card,
                ),
                const SizedBox(height: 8),
                _TipCard(
                  icon: Icons.trending_up_rounded,
                  color: AppColors.primary,
                  title: 'Zones à forte demande',
                  subtitle: 'Restez dans les zones actives pour plus de courses',
                  isDark: isDark, border: border, card: card,
                ),
                const SizedBox(height: 8),
                _TipCard(
                  icon: Icons.star_rounded,
                  color: const Color(0xFFFFC107),
                  title: 'Maintenez votre note',
                  subtitle: 'Note ≥ 4.8 → accès aux courses premium',
                  isDark: isDark, border: border, card: card,
                ),

                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Earning Card ─────────────────────────────────────────────────────────────

class _EarningCard extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final bool light, isCurrency;

  const _EarningCard({
    required this.label, required this.amount, required this.icon,
    this.light = false, this.isCurrency = true,
  });

  @override
  Widget build(BuildContext context) {
    final bg   = light ? Colors.white.withValues(alpha: 0.15) : Colors.white;
    final text = light ? Colors.white : AppColors.primary;
    final sub  = light ? Colors.white70 : Colors.black54;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: text),
          const SizedBox(height: 6),
          Text(
            isCurrency
                ? '${amount.toStringAsFixed(0)} CDF'
                : '${amount.toInt()}',
            style: GoogleFonts.inter(
                fontSize: 18, fontWeight: FontWeight.w900, color: text),
          ),
          Text(label,
              style: GoogleFonts.inter(fontSize: 11, color: sub)),
        ],
      ),
    );
  }
}

// ─── Week Row ─────────────────────────────────────────────────────────────────

class _WeekRow extends StatelessWidget {
  final String day;
  final double amount, max;
  final Color textSec, textPri;
  final bool isToday;

  const _WeekRow({
    required this.day, required this.amount, required this.max,
    required this.textSec, required this.textPri, this.isToday = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = max > 0 ? (amount / max).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(day,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                    color: isToday ? AppColors.primary : textSec)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation(
                    isToday ? AppColors.primary : AppColors.primaryLight),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(
              amount > 0 ? '${amount.toStringAsFixed(0)} CDF' : '—',
              textAlign: TextAlign.end,
              style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                  color: isToday ? AppColors.primary : textSec),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Tip Card ─────────────────────────────────────────────────────────────────

class _TipCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final bool isDark;
  final Color border, card;

  const _TipCard({
    required this.icon, required this.color,
    required this.title, required this.subtitle,
    required this.isDark, required this.border, required this.card,
  });

  @override
  Widget build(BuildContext context) {
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                        fontSize: 13, fontWeight: FontWeight.w700,
                        color: textPri)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.inter(fontSize: 11, color: textSec)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

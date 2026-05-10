import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import '../profile/profile_provider.dart';
import 'driver_provider.dart';

// ─── Driver Home Screen ───────────────────────────────────────────────────────

class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen>
    with SingleTickerProviderStateMixin {

  GoogleMapController? _mapCtrl;
  late final AnimationController _pulseCtrl;

  static const _defaultPos = LatLng(-4.3250, 15.3220);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController ctrl) {
    _mapCtrl = ctrl;
    _moveToDriver();
  }

  void _moveToDriver() {
    final pos = ref.read(driverProvider).currentPosition;
    if (pos != null && _mapCtrl != null) {
      _mapCtrl!.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 15));
    }
  }

  Set<Marker> _markers(DriverState s) {
    if (s.currentPosition == null) return {};
    return {
      Marker(
        markerId: const MarkerId('me'),
        position: LatLng(s.currentPosition!.latitude, s.currentPosition!.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Ma position'),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final driverState  = ref.watch(driverProvider);
    final profileState = ref.watch(profileProvider);
    final authState    = ref.watch(authProvider);
    final isDark       = Theme.of(context).brightness == Brightness.dark;
    final padding      = MediaQuery.paddingOf(context);

    ref.listen<DriverState>(driverProvider, (prev, next) {
      if (next.currentPosition != prev?.currentPosition) _moveToDriver();
    });

    final mapPos = driverState.currentPosition != null
        ? LatLng(driverState.currentPosition!.latitude,
                 driverState.currentPosition!.longitude)
        : _defaultPos;

    // Floating nav height = pill(62) + bottom padding(16) + system nav
    final navOffset = 94.0 + padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [

            // ── 1. Full-screen map (behind everything) ──────────────────────
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(target: mapPos, zoom: 15),
                markers: _markers(driverState),
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                onMapCreated: _onMapCreated,
              ),
            ),

            // ── 2. Top bar (pinned at top) ───────────────────────────────────
            Positioned(
              top: padding.top + 12,
              left: 16, right: 16,
              child: _TopBar(
                driverState:  driverState,
                profileState: profileState,
                authState:    authState,
              ),
            ),

            // ── 3. Bottom section (Column, grows from bottom up) ─────────────
            Positioned(
              left: 0, right: 0, bottom: navOffset,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Recenter button (right-aligned, above status card)
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _MapFab(
                          icon: Icons.my_location_rounded,
                          color: AppColors.primary,
                          onTap: _moveToDriver,
                        ),
                      ],
                    ),
                  ),

                  // GO button — centered, just above status card
                  Center(
                    child: _GoButton(
                      isOnline: driverState.isOnline,
                      isLoading: driverState.isLoading,
                      pulseCtrl: _pulseCtrl,
                      onTap: () =>
                          ref.read(driverProvider.notifier).toggleOnline(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Status card
                  _StatusCard(driverState: driverState, isDark: isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Top Bar ──────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final DriverState driverState;
  final ProfileState profileState;
  final AuthState authState;

  const _TopBar({
    required this.driverState,
    required this.profileState,
    required this.authState,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Search
        _MapFab(icon: Icons.search_rounded, color: Colors.black87, onTap: () {}),

        const Spacer(),

        // Earnings pill (center)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 14, offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${driverState.todayEarnings.toStringAsFixed(0)} CDF',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                "AUJOURD'HUI",
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: Colors.black38,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),

        const Spacer(),

        // Avatar
        GestureDetector(
          onTap: () => context.push('/settings'),
          child: Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 10),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: profileState.profile?.avatar != null
                ? Image.network(profileState.profile!.avatar!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _InitialsWidget(
                        text: profileState.profile?.initials ?? '?'))
                : _InitialsWidget(
                    text: profileState.profile?.initials ??
                        (authState.userName?.substring(0, 1).toUpperCase() ?? '?')),
          ),
        ),
      ],
    );
  }
}

class _InitialsWidget extends StatelessWidget {
  final String text;
  const _InitialsWidget({required this.text});
  @override
  Widget build(BuildContext context) => Center(
    child: Text(text,
        style: GoogleFonts.inter(
            fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
  );
}

// ─── Floating action button on map ───────────────────────────────────────────

class _MapFab extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _MapFab({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 42, height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 12, offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, size: 20, color: color),
    ),
  );
}

// ─── GO Button ────────────────────────────────────────────────────────────────

class _GoButton extends StatelessWidget {
  final bool isOnline, isLoading;
  final AnimationController pulseCtrl;
  final VoidCallback onTap;

  const _GoButton({
    required this.isOnline, required this.isLoading,
    required this.pulseCtrl, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final btnColor = isOnline ? AppColors.online : AppColors.primary;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedBuilder(
        animation: pulseCtrl,
        builder: (_, child) => Transform.scale(
          scale: isOnline ? 1.0 + pulseCtrl.value * 0.05 : 1.0,
          child: child,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            AnimatedBuilder(
              animation: pulseCtrl,
              builder: (_, __) => Container(
                width: 108, height: 108,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: btnColor.withValues(
                      alpha: isOnline ? 0.15 + pulseCtrl.value * 0.08 : 0.12),
                ),
              ),
            ),

            // Main button
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: 80, height: 80,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: btnColor,
                boxShadow: [
                  BoxShadow(
                    color: btnColor.withValues(alpha: 0.55),
                    blurRadius: 22, spreadRadius: 2,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: isLoading
                  ? const Center(
                      child: SizedBox(
                        width: 26, height: 26,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      ),
                    )
                  : isOnline
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.pause_rounded,
                                color: Colors.white, size: 26),
                            Text('EN LIGNE',
                                style: GoogleFonts.inter(
                                    fontSize: 7,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.5)),
                          ],
                        )
                      : Center(
                          child: Text(
                            'GO',
                            style: GoogleFonts.inter(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Status Card ─────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final DriverState driverState;
  final bool isDark;
  const _StatusCard({required this.driverState, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg      = isDark ? AppColors.darkCard : Colors.white;
    final surface = isDark ? AppColors.darkSurface : const Color(0xFFF5F5F5);
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final statusColor = driverState.isOnline ? AppColors.online : Colors.grey;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
            blurRadius: 20, offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Status row ─────────────────────────────────────────────────
          Row(
            children: [
              // Animated dot
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 9, height: 9,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: statusColor),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  key: ValueKey(driverState.isOnline),
                  driverState.isOnline
                      ? 'Vous êtes en ligne'
                      : 'Vous êtes hors ligne',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
              const Spacer(),
              if (driverState.todayRides > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${driverState.todayRides} course${driverState.todayRides > 1 ? 's' : ''}',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // ── Opportunities row ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.trending_up_rounded,
                      size: 17, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Opportunités du jour',
                          style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                      Text('Zones à forte demande à proximité',
                          style: GoogleFonts.inter(
                              fontSize: 10, color: textSec)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 16, color: textSec),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../home/driver_provider.dart';
import 'ride_model.dart';

class RideRequestScreen extends ConsumerStatefulWidget {
  const RideRequestScreen({super.key});

  @override
  ConsumerState<RideRequestScreen> createState() => _RideRequestScreenState();
}

class _RideRequestScreenState extends ConsumerState<RideRequestScreen>
    with TickerProviderStateMixin {

  static const int _totalSeconds = 30;
  int _remaining = _totalSeconds;
  Timer? _timer;

  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;

  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();

    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _slideAnim = Tween<Offset>(
            begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);

    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slideCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining > 0) {
        setState(() => _remaining--);
      } else {
        _autoDecline();
      }
    });
  }

  void _autoDecline() {
    _timer?.cancel();
    ref.read(driverProvider.notifier).declineRide();
    if (mounted) context.pop();
  }

  Future<void> _accept(int rideId) async {
    _timer?.cancel();
    await ref.read(driverProvider.notifier).acceptRide(rideId);
    if (mounted) context.go('/ride-active');
  }

  void _decline() {
    _timer?.cancel();
    ref.read(driverProvider.notifier).declineRide();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final driverState = ref.watch(driverProvider);
    final request     = driverState.pendingRequest;
    final isDark      = Theme.of(context).brightness == Brightness.dark;

    if (request == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pop();
      });
      return const SizedBox.shrink();
    }

    final bg      = isDark ? AppColors.darkBackground : const Color(0xFFF4F6F9);
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final progress = _remaining / _totalSeconds;
    final urgentColor = _remaining <= 10 ? AppColors.error : AppColors.primary;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ── Map background ─────────────────────────────────────────────
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(request.pickupLat, request.pickupLng),
              zoom: 14,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('pickup'),
                position: LatLng(request.pickupLat, request.pickupLng),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueGreen),
                infoWindow: const InfoWindow(title: 'Point de départ'),
              ),
            },
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
          ),

          // ── Overlay gradient ──────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    bg.withValues(alpha: 0.95),
                    bg,
                  ],
                  stops: const [0, 0.3, 0.6],
                ),
              ),
            ),
          ),

          // ── Bottom sheet ────────────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: SlideTransition(
              position: _slideAnim,
              child: Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 32,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Timer arc ─────────────────────────────────────
                        _TimerArc(
                          progress: progress,
                          remaining: _remaining,
                          color: urgentColor,
                          pulseCtrl: _pulseCtrl,
                        ),
                        const SizedBox(height: 16),

                        // ── Fare badge ────────────────────────────────────
                        if (request.estimatedPrice != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${request.estimatedPrice!.toStringAsFixed(0)} CDF',
                              style: GoogleFonts.inter(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),

                        const SizedBox(height: 14),

                        // ── Route info ─────────────────────────────────────
                        _RouteInfo(
                          request:  request,
                          isDark:   isDark,
                          textPri:  textPri,
                          textSec:  textSec,
                          border:   border,
                          surface:  isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                        ),

                        // ── Note ──────────────────────────────────────────
                        if (request.passengerNote?.isNotEmpty == true) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppColors.warning
                                      .withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.sticky_note_2_outlined,
                                    size: 14, color: AppColors.warning),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(request.passengerNote!,
                                      style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppColors.warning)),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // ── Accept / Decline buttons (Röder style) ─────────
                        Row(
                          children: [
                            // Decline
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _decline,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 56),
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(
                                      color: AppColors.error, width: 1.5),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16)),
                                ),
                                child: Text('Refuser',
                                    style: GoogleFonts.inter(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Accept
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () => _accept(request.rideId),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 56),
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 20),
                                    const SizedBox(width: 8),
                                    Text('Accepter',
                                        style: GoogleFonts.inter(
                                            fontSize: 16,
                                            fontWeight:
                                                FontWeight.w800)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Timer Arc ────────────────────────────────────────────────────────────────

class _TimerArc extends StatelessWidget {
  final double progress;
  final int remaining;
  final Color color;
  final AnimationController pulseCtrl;

  const _TimerArc({
    required this.progress,
    required this.remaining,
    required this.color,
    required this.pulseCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72, height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(72, 72),
            painter: _ArcPainter(progress: progress, color: color),
          ),
          AnimatedBuilder(
            animation: pulseCtrl,
            builder: (_, __) => Opacity(
              opacity: remaining <= 10
                  ? 0.7 + pulseCtrl.value * 0.3
                  : 1.0,
              child: Text(
                '$remaining',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double progress;
  final Color color;
  _ArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    // Background ring
    canvas.drawCircle(center, radius,
        Paint()
          ..color = color.withValues(alpha: 0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);

    // Progress arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

// ─── Route Info ───────────────────────────────────────────────────────────────

class _RouteInfo extends StatelessWidget {
  final DriverRideRequest request;
  final bool isDark;
  final Color textPri, textSec, border, surface;

  const _RouteInfo({
    required this.request, required this.isDark,
    required this.textPri, required this.textSec,
    required this.border, required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          // Pickup
          Row(
            children: [
              Container(
                width: 10, height: 10,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: AppColors.online),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Point de départ',
                        style: GoogleFonts.inter(
                            fontSize: 10, color: textSec)),
                    Text(request.pickupAddress,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPri),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (request.distanceKm != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${request.distanceKm!.toStringAsFixed(1)} km',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary),
                  ),
                ),
            ],
          ),

          // Connector
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Column(
              children: List.generate(3, (_) => Container(
                width: 2, height: 4,
                margin: const EdgeInsets.symmetric(vertical: 2),
                color: border,
              )),
            ),
          ),

          // Destination
          Row(
            children: [
              Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Destination',
                        style: GoogleFonts.inter(
                            fontSize: 10, color: textSec)),
                    Text(request.destinationAddress,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPri),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

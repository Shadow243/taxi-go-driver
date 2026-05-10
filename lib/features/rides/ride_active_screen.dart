import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../home/driver_provider.dart';
import 'ride_model.dart';

class RideActiveScreen extends ConsumerWidget {
  const RideActiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state  = ref.watch(driverProvider);
    final ride   = state.activeRide;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<DriverState>(driverProvider, (_, next) {
      if (next.activeRide == null && context.mounted) {
        context.go('/home');
      }
    });

    if (ride == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(
              color: AppColors.primary)));
    }

    final bg      = isDark ? AppColors.darkBackground : Colors.white;
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final surface = isDark ? AppColors.darkSurface : const Color(0xFFF5F5F5);
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    // Which button to show based on status
    final (btnLabel, btnIcon, btnColor, btnAction) = switch (ride.status) {
      'arriving'    => ('Arrivé au point de départ', Icons.location_on_rounded,
          AppColors.primary,
          () => ref.read(driverProvider.notifier).markArrived()),
      'arrived'     => ('Démarrer la course', Icons.play_arrow_rounded,
          AppColors.online,
          () => ref.read(driverProvider.notifier).startRide()),
      'in_progress' => ('Terminer la course', Icons.flag_rounded,
          AppColors.error,
          () => _completeDialog(context, ref, ride)),
      _             => ('...', Icons.hourglass_top, Colors.grey, () {}),
    };

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────────────
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(ride.pickupLat, ride.pickupLng), zoom: 14),
            markers: {
              Marker(
                markerId: const MarkerId('pickup'),
                position: LatLng(ride.pickupLat, ride.pickupLng),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueGreen),
              ),
              Marker(
                markerId: const MarkerId('dest'),
                position: LatLng(ride.destLat, ride.destLng),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueRed),
              ),
            },
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
          ),

          // ── Status banner ─────────────────────────────────────────────────
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16, right: 16,
            child: _StatusBanner(status: ride.status),
          ),

          // ── Bottom sheet ─────────────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 24, offset: const Offset(0, -4))
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Handle
                      Container(
                          width: 44, height: 4, margin:
                          const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                              color: border,
                              borderRadius: BorderRadius.circular(2))),

                      // Passenger info
                      _PassengerCard(
                        ride:     ride,
                        isDark:   isDark,
                        surface:  surface,
                        textPri:  textPri,
                        textSec:  textSec,
                        border:   border,
                      ),
                      const SizedBox(height: 12),

                      // Route
                      _RouteRow(
                          pickupAddress: ride.pickupAddress,
                          destAddress:   ride.destinationAddress,
                          textPri: textPri, textSec: textSec, border: border,
                          surface: surface),
                      const SizedBox(height: 16),

                      // Main action button
                      SizedBox(
                        width: double.infinity, height: 54,
                        child: ElevatedButton.icon(
                          onPressed: btnAction,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: btnColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: Icon(btnIcon, size: 20),
                          label: Text(btnLabel,
                              style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _completeDialog(
      BuildContext context, WidgetRef ref, DriverActiveRide ride) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Terminer la course ?',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        content: Text(
            'Confirmer que le passager est arrivé à destination.',
            style: GoogleFonts.inter()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(driverProvider.notifier)
                  .completeRide(actualPrice: ride.estimatedPrice);
              if (context.mounted) context.go('/home');
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }
}

// ─── Status Banner ────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final String status;
  const _StatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      'arriving'    => (AppColors.primary, '🚗 En route vers le passager'),
      'arrived'     => (AppColors.online,  '📍 Arrivé au point de départ'),
      'in_progress' => (const Color(0xFF7B2FBE), '✅ Course en cours'),
      _             => (Colors.orange, '⏳ En attente'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: Colors.white)),
        ],
      ),
    );
  }
}

// ─── Passenger Card ───────────────────────────────────────────────────────────

class _PassengerCard extends StatelessWidget {
  final DriverActiveRide ride;
  final bool isDark;
  final Color surface, textPri, textSec, border;

  const _PassengerCard({
    required this.ride, required this.isDark,
    required this.surface, required this.textPri,
    required this.textSec, required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.1)),
          child: const Icon(Icons.person_rounded,
              color: AppColors.primary, size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ride.passengerName ?? 'Passager',
                  style: GoogleFonts.inter(
                      fontSize: 16, fontWeight: FontWeight.w700,
                      color: textPri)),
              if (ride.code != null)
                Text(ride.code!,
                    style: GoogleFonts.inter(fontSize: 11, color: textSec)),
            ],
          ),
        ),
        // Call button
        if (ride.passengerPhone != null)
          GestureDetector(
            onTap: () async {
              final uri = Uri.parse('tel:${ride.passengerPhone}');
              if (await canLaunchUrl(uri)) launchUrl(uri);
            },
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.online,
                boxShadow: [
                  BoxShadow(
                      color: AppColors.online.withValues(alpha: 0.3),
                      blurRadius: 8)
                ],
              ),
              child: const Icon(Icons.phone_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        const SizedBox(width: 8),
        // Fare
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${ride.estimatedPrice.toStringAsFixed(0)} CDF',
            style: GoogleFonts.inter(
                fontSize: 13, fontWeight: FontWeight.w800,
                color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}

// ─── Route Row ────────────────────────────────────────────────────────────────

class _RouteRow extends StatelessWidget {
  final String pickupAddress, destAddress;
  final Color textPri, textSec, border, surface;

  const _RouteRow({
    required this.pickupAddress, required this.destAddress,
    required this.textPri, required this.textSec,
    required this.border, required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 8, height: 8,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: AppColors.online)),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(pickupAddress,
                      style: GoogleFonts.inter(
                          fontSize: 12, fontWeight: FontWeight.w500,
                          color: textPri),
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Column(
              children: List.generate(3, (_) => Container(
                  width: 2, height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 1.5),
                  color: border)),
            ),
          ),
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(destAddress,
                      style: GoogleFonts.inter(
                          fontSize: 12, fontWeight: FontWeight.w500,
                          color: textPri),
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ],
      ),
    );
  }
}

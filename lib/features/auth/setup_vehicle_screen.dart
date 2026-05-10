import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/api_constants.dart';

class SetupVehicleScreen extends ConsumerStatefulWidget {
  const SetupVehicleScreen({super.key});

  @override
  ConsumerState<SetupVehicleScreen> createState() =>
      _SetupVehicleScreenState();
}

class _SetupVehicleScreenState extends ConsumerState<SetupVehicleScreen> {
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  String _vehicleType = 'car';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _brandCtrl.dispose();
    _modelCtrl.dispose();
    _colorCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_plateCtrl.text.trim().isEmpty) {
      setState(() => _error = 'La plaque est obligatoire.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(dioProvider).post(ApiConstants.driverProfile, data: {
        'vehicle_type':  _vehicleType,
        'vehicle_brand': _brandCtrl.text.trim(),
        'vehicle_model': _modelCtrl.text.trim(),
        'vehicle_color': _colorCtrl.text.trim(),
        'plate_number':  _plateCtrl.text.trim().toUpperCase(),
      });
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Erreur lors de l\'enregistrement. Réessayez.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final bg      = isDark ? AppColors.darkBackground : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Text('Mon véhicule',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: textPri)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: textPri),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ces informations seront visibles par les passagers pendant la course.',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Vehicle type
            Text('Type de véhicule',
                style: GoogleFonts.inter(
                    fontSize: 13, fontWeight: FontWeight.w600, color: textPri)),
            const SizedBox(height: 10),
            Row(
              children: [
                _TypeChip(label: 'Voiture', icon: Icons.directions_car_rounded,
                    value: 'car', selected: _vehicleType,
                    onTap: () => setState(() => _vehicleType = 'car')),
                const SizedBox(width: 10),
                _TypeChip(label: 'Moto', icon: Icons.two_wheeler_rounded,
                    value: 'moto', selected: _vehicleType,
                    onTap: () => setState(() => _vehicleType = 'moto')),
                const SizedBox(width: 10),
                _TypeChip(label: 'Van', icon: Icons.airport_shuttle_rounded,
                    value: 'van', selected: _vehicleType,
                    onTap: () => setState(() => _vehicleType = 'van')),
              ],
            ),

            const SizedBox(height: 24),

            // Fields
            _Field(ctrl: _brandCtrl, label: 'Marque', hint: 'Ex: Toyota',
                isDark: isDark, textPri: textPri, textSec: textSec,
                border: border, surface: surface),
            const SizedBox(height: 14),
            _Field(ctrl: _modelCtrl, label: 'Modèle', hint: 'Ex: Corolla',
                isDark: isDark, textPri: textPri, textSec: textSec,
                border: border, surface: surface),
            const SizedBox(height: 14),
            _Field(ctrl: _colorCtrl, label: 'Couleur', hint: 'Ex: Blanc',
                isDark: isDark, textPri: textPri, textSec: textSec,
                border: border, surface: surface),
            const SizedBox(height: 14),
            _Field(
              ctrl: _plateCtrl,
              label: 'Plaque d\'immatriculation *',
              hint: 'Ex: KIN-1234-A',
              isDark: isDark, textPri: textPri, textSec: textSec,
              border: border, surface: surface,
              caps: true,
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.error)),
            ],

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity, height: 54,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                    : Text('Enregistrer et continuer',
                        style: GoogleFonts.inter(
                            fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),

            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => context.go('/home'),
                child: Text('Passer pour l\'instant',
                    style: GoogleFonts.inter(
                        fontSize: 13, color: textSec)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _TypeChip extends StatelessWidget {
  final String label, value, selected;
  final IconData icon;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label, required this.icon,
    required this.value, required this.selected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selected;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : const Color(0xFFE4E7EC),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 24,
                  color: isSelected ? AppColors.primary : Colors.grey),
              const SizedBox(height: 4),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? AppColors.primary : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label, hint;
  final bool isDark, caps;
  final Color textPri, textSec, border, surface;

  const _Field({
    required this.ctrl, required this.label, required this.hint,
    required this.isDark, required this.textPri, required this.textSec,
    required this.border, required this.surface, this.caps = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 13, fontWeight: FontWeight.w600, color: textPri)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          textCapitalization:
              caps ? TextCapitalization.characters : TextCapitalization.words,
          style: GoogleFonts.inter(fontSize: 14, color: textPri),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(fontSize: 14, color: textSec),
            filled: true,
            fillColor: surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: border)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: AppColors.primary, width: 1.5)),
          ),
        ),
      ],
    );
  }
}

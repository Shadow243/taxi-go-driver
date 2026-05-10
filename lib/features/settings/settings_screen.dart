import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_provider.dart';
import '../auth/auth_provider.dart';
import '../profile/profile_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileProvider);
    final themeMode    = ref.watch(themeProvider);
    final isDark       = Theme.of(context).brightness == Brightness.dark;

    final bg      = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final profile = profileState.profile;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Text('Paramètres',
            style: GoogleFonts.inter(
                fontWeight: FontWeight.w700, fontSize: 17, color: textPri)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: textPri),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (profileState.loading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                  child: SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(
                        color: AppColors.primary, strokeWidth: 2),
                  )),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Profile card ──────────────────────────────────────────────────
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  // Avatar
                  _Avatar(profile: profile, size: 58, isDark: isDark),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.name ?? 'Chauffeur',
                          style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: textPri),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile?.email ?? profile?.phone ?? '',
                          style: GoogleFonts.inter(
                              fontSize: 12, color: textSec),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (profile?.plateNumber != null) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              profile!.plateNumber!,
                              style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: 1),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: textSec),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Stats row ─────────────────────────────────────────────────────
          if (profile != null)
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Courses', value: '${profile.totalRides}',
                    icon: Icons.directions_car_rounded,
                    card: card, border: border, textPri: textPri, textSec: textSec,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Note',
                    value: '${profile.rating.toStringAsFixed(1)} ⭐',
                    icon: Icons.star_rounded,
                    card: card, border: border, textPri: textPri, textSec: textSec,
                    highlight: true,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 20),

          // ── Mon compte ────────────────────────────────────────────────────
          _SectionLabel(label: 'Mon compte', textSec: textSec),
          _SettingsCard(card: card, border: border, items: [
            _SettingsTile(
              icon: Icons.person_rounded,
              label: 'Mon profil',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () => context.push('/profile'),
            ),
            _SettingsTile(
              icon: Icons.directions_car_rounded,
              label: 'Mon véhicule',
              subtitle: profile != null && profile.vehicleDisplay.isNotEmpty
                  ? profile.vehicleDisplay
                  : null,
              textPri: textPri, textSec: textSec, border: border,
              onTap: () => context.push('/setup-vehicle'),
            ),
          ]),

          const SizedBox(height: 14),

          // ── Gains ─────────────────────────────────────────────────────────
          _SectionLabel(label: 'Gains', textSec: textSec),
          _SettingsCard(card: card, border: border, items: [
            _SettingsTile(
              icon: Icons.payments_rounded,
              label: 'Historique des gains',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.account_balance_rounded,
              label: 'Compte bancaire / Mobile money',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () {},
            ),
          ]),

          const SizedBox(height: 14),

          // ── Apparence ─────────────────────────────────────────────────────
          _SectionLabel(label: 'Apparence', textSec: textSec),
          _SettingsCard(card: card, border: border, items: [
            _ThemeTile(
              currentMode: themeMode,
              isDark: isDark,
              textPri: textPri,
              textSec: textSec,
              border: border,
              surface: surface,
              onChanged: (mode) =>
                  ref.read(themeProvider.notifier).set(mode),
            ),
          ]),

          const SizedBox(height: 14),

          // ── Application ───────────────────────────────────────────────────
          _SectionLabel(label: 'Application', textSec: textSec),
          _SettingsCard(card: card, border: border, items: [
            _SettingsTile(
              icon: Icons.notifications_rounded,
              label: 'Notifications',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.help_rounded,
              label: 'Aide & Support',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () {},
            ),
            _SettingsTile(
              icon: Icons.info_rounded,
              label: 'À propos de TaxiGo',
              textPri: textPri, textSec: textSec, border: border,
              onTap: () {},
              isLast: true,
            ),
          ]),

          const SizedBox(height: 24),

          // ── Logout ────────────────────────────────────────────────────────
          SizedBox(
            width: double.infinity, height: 52,
            child: OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text('Se déconnecter',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            ),
          ),

          SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
        ],
      ),
    );
  }
}

// ─── Profile Screen ────────────────────────────────────────────────────────────

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey  = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  XFile? _pickedImage;

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider).profile;
    _nameCtrl  = TextEditingController(text: p?.name  ?? '');
    _emailCtrl = TextEditingController(text: p?.email ?? '');
    _phoneCtrl = TextEditingController(text: p?.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: 400, maxHeight: 400, imageQuality: 85,
    );
    if (file == null) return;
    setState(() => _pickedImage = file);
    final ok = await ref.read(profileProvider.notifier).uploadAvatar(file);
    if (!ok && mounted) {
      setState(() => _pickedImage = null);
      _snack(ref.read(profileProvider).error ?? 'Erreur upload photo');
    } else if (mounted) {
      _snack('Photo mise à jour !', success: true);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await ref.read(profileProvider.notifier).update(
      name:  _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );
    if (mounted) {
      ok ? _snack('Profil mis à jour !', success: true)
         : _snack(ref.read(profileProvider).error ?? 'Erreur');
    }
  }

  void _snack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.inter()),
      backgroundColor: success ? AppColors.success : AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final profile      = profileState.profile;
    final isDark       = Theme.of(context).brightness == Brightness.dark;
    final isSaving     = profileState.saving;

    final bg      = isDark ? AppColors.darkBackground : const Color(0xFFF4F4F6);
    final card    = isDark ? AppColors.darkCard : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: bg,
      body: Form(
        key: _formKey,
        child: CustomScrollView(
          slivers: [
            // ── Collapsible AppBar with avatar ─────────────────────────────
            SliverAppBar(
              pinned: true,
              expandedHeight: 280,
              backgroundColor: card,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded,
                    size: 18, color: textPri),
                onPressed: () => context.pop(),
              ),
              title: Text('Mon profil',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: textPri)),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton(
                    onPressed: isSaving ? null : _save,
                    child: isSaving
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary))
                        : Text('Enregistrer',
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.primary)),
                  ),
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: _AvatarHero(
                  profile:      profile,
                  pickedImage:  _pickedImage,
                  isDark:       isDark,
                  textPri:      textPri,
                  textSec:      textSec,
                  onPickAvatar: _pickAvatar,
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Section label
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 12),
                    child: Text('INFORMATIONS PERSONNELLES',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w600,
                            letterSpacing: 1.0, color: textSec)),
                  ),

                  // Form card
                  Container(
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        _FormField(
                          controller: _nameCtrl,
                          label: 'Nom complet',
                          icon: Icons.person_outline_rounded,
                          isDark: isDark, border: border, isFirst: true,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Requis' : null,
                        ),
                        Divider(height: 1, color: border, indent: 52),
                        _FormField(
                          controller: _emailCtrl,
                          label: 'Adresse e-mail',
                          icon: Icons.email_outlined,
                          isDark: isDark, border: border,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Requis';
                            if (!v.contains('@')) return 'Email invalide';
                            return null;
                          },
                        ),
                        Divider(height: 1, color: border, indent: 52),
                        _FormField(
                          controller: _phoneCtrl,
                          label: 'Téléphone',
                          icon: Icons.phone_outlined,
                          isDark: isDark, border: border, isLast: true,
                          keyboardType: TextInputType.phone,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity, height: 54,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : _save,
                      child: isSaving
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2.5))
                          : Text('Enregistrer les modifications',
                              style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Avatar hero ──────────────────────────────────────────────────────────────

class _AvatarHero extends StatelessWidget {
  final DriverProfile? profile;
  final XFile? pickedImage;
  final bool isDark;
  final Color textPri, textSec;
  final VoidCallback onPickAvatar;

  const _AvatarHero({
    required this.profile, required this.pickedImage, required this.isDark,
    required this.textPri, required this.textSec, required this.onPickAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final card = isDark ? AppColors.darkCard : Colors.white;
    return Container(
      color: card,
      padding: const EdgeInsets.fromLTRB(24, 90, 24, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: onPickAvatar,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 96, height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: (pickedImage == null && profile?.avatar == null)
                        ? const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight)
                        : null,
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 20, offset: const Offset(0, 8))
                    ],
                    border: Border.all(
                        color: isDark ? AppColors.darkBackground : Colors.white,
                        width: 3),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: pickedImage != null
                      ? _ImagePreview(file: pickedImage!)
                      : profile?.avatar != null
                          ? Image.network(profile!.avatar!, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _Initials(text: profile!.initials))
                          : _Initials(text: profile?.initials ?? '?'),
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: isDark ? AppColors.darkCard : Colors.white,
                          width: 2.5),
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(profile?.name ?? '—',
              style: GoogleFonts.inter(
                  fontSize: 20, fontWeight: FontWeight.w700, color: textPri)),
          const SizedBox(height: 4),
          if (profile != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.online.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.workspace_premium_rounded,
                        size: 12, color: AppColors.online),
                    const SizedBox(width: 4),
                    Text('Chauffeur TaxiGo',
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w600,
                            color: AppColors.online)),
                  ]),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.star_rounded,
                    size: 13, color: Color(0xFFFFC107)),
                const SizedBox(width: 3),
                Text(profile!.rating.toStringAsFixed(1),
                    style: GoogleFonts.inter(fontSize: 12, color: textSec)),
              ],
            ),
        ],
      ),
    );
  }
}

// ─── Avatar widget ────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final DriverProfile? profile;
  final double size;
  final bool isDark;
  const _Avatar({required this.profile, required this.size, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: profile?.avatar == null
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft, end: Alignment.bottomRight)
            : null,
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: profile?.avatar != null
          ? Image.network(profile!.avatar!, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  _Initials(text: profile!.initials, fontSize: size * 0.3))
          : _Initials(text: profile?.initials ?? '?', fontSize: size * 0.3),
    );
  }
}

class _Initials extends StatelessWidget {
  final String text;
  final double fontSize;
  const _Initials({required this.text, this.fontSize = 28});

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text,
        style: GoogleFonts.inter(
            fontSize: fontSize, fontWeight: FontWeight.w700,
            color: Colors.white)),
  );
}

class _ImagePreview extends StatelessWidget {
  final XFile file;
  const _ImagePreview({required this.file});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: file.readAsBytes(),
      builder: (_, snap) => snap.hasData
          ? Image.memory(snap.data!, fit: BoxFit.cover)
          : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

// ─── Settings components ──────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final Color textSec;
  const _SectionLabel({required this.label, required this.textSec});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(label.toUpperCase(),
        style: GoogleFonts.inter(
            fontSize: 11, fontWeight: FontWeight.w700,
            color: textSec, letterSpacing: 0.8)),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> items;
  final Color card, border;
  const _SettingsCard({required this.items, required this.card, required this.border});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border)),
    child: Column(children: items),
  );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color textPri, textSec, border;
  final VoidCallback onTap;
  final bool isLast;

  const _SettingsTile({
    required this.icon, required this.label,
    required this.textPri, required this.textSec, required this.border,
    required this.onTap, this.subtitle, this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textPri)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!,
                            style: GoogleFonts.inter(
                                fontSize: 12, color: textSec)),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: textSec, size: 18),
              ],
            ),
          ),
        ),
        if (!isLast) Divider(height: 1, color: border, indent: 48),
      ],
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final ThemeMode currentMode;
  final bool isDark;
  final Color textPri, textSec, border, surface;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeTile({
    required this.currentMode, required this.isDark,
    required this.textPri, required this.textSec,
    required this.border, required this.surface,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.palette_rounded, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Text('Thème de l\'interface',
                  style: GoogleFonts.inter(
                      fontSize: 14, fontWeight: FontWeight.w500, color: textPri)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ThemeChip(
                label: 'Système', icon: Icons.settings_rounded,
                isSelected: currentMode == ThemeMode.system,
                surface: surface, textPri: textPri, textSec: textSec,
                onTap: () => onChanged(ThemeMode.system),
              ),
              const SizedBox(width: 8),
              _ThemeChip(
                label: 'Clair', icon: Icons.light_mode_rounded,
                isSelected: currentMode == ThemeMode.light,
                surface: surface, textPri: textPri, textSec: textSec,
                onTap: () => onChanged(ThemeMode.light),
              ),
              const SizedBox(width: 8),
              _ThemeChip(
                label: 'Sombre', icon: Icons.dark_mode_rounded,
                isSelected: currentMode == ThemeMode.dark,
                surface: surface, textPri: textPri, textSec: textSec,
                onTap: () => onChanged(ThemeMode.dark),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color surface, textPri, textSec;
  final VoidCallback onTap;

  const _ThemeChip({
    required this.label, required this.icon, required this.isSelected,
    required this.surface, required this.textPri, required this.textSec,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: isSelected ? AppColors.primary : Colors.transparent,
                width: 1.5),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18,
                  color: isSelected ? AppColors.primary : textSec),
              const SizedBox(height: 4),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isSelected ? AppColors.primary : textSec)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool highlight;
  final Color card, border, textPri, textSec;

  const _StatCard({
    required this.label, required this.value, required this.icon,
    required this.card, required this.border,
    required this.textPri, required this.textSec, this.highlight = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: highlight ? AppColors.primary.withValues(alpha: 0.08) : card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
          color: highlight
              ? AppColors.primary.withValues(alpha: 0.3)
              : border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18,
            color: highlight ? AppColors.primary : textSec),
        const SizedBox(height: 6),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 17, fontWeight: FontWeight.w900,
                color: highlight ? AppColors.primary : textPri)),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.inter(fontSize: 11, color: textSec)),
      ],
    ),
  );
}

// ─── Form field ───────────────────────────────────────────────────────────────

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final bool isDark, isFirst, isLast;
  final Color border;

  const _FormField({
    required this.controller, required this.label, required this.icon,
    required this.isDark, required this.border,
    this.keyboardType, this.validator,
    this.isFirst = false, this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final textSec = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return TextFormField(
      controller:   controller,
      keyboardType: keyboardType,
      validator:    validator,
      decoration: InputDecoration(
        labelText:  label,
        labelStyle: GoogleFonts.inter(fontSize: 14, color: textSec),
        prefixIcon: Icon(icon, size: 20, color: textSec),
        filled:     true,
        fillColor:  Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.vertical(
            top:    isFirst ? const Radius.circular(20) : Radius.zero,
            bottom: isLast  ? const Radius.circular(20) : Radius.zero,
          ),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.vertical(
            top:    isFirst ? const Radius.circular(20) : Radius.zero,
            bottom: isLast  ? const Radius.circular(20) : Radius.zero,
          ),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.vertical(
            top:    isFirst ? const Radius.circular(20) : Radius.zero,
            bottom: isLast  ? const Radius.circular(20) : Radius.zero,
          ),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

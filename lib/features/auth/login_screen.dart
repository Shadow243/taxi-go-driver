import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {

  // Mode: email (default) or phone/OTP
  bool _useEmail = true;

  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl    = TextEditingController();

  bool _obscurePassword = true;

  late final AnimationController _entryCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim  = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
            begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut));
    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_useEmail) {
      return _emailCtrl.text.trim().isNotEmpty &&
          _passwordCtrl.text.isNotEmpty;
    }
    return _phoneCtrl.text.length >= 9;
  }

  Future<void> _submit() async {
    final notifier = ref.read(authProvider.notifier);
    if (_useEmail) {
      await notifier.loginWithEmail(_emailCtrl.text, _passwordCtrl.text);
      // If auth success, router redirect handles navigation
    } else {
      await notifier.sendOtp(_phoneCtrl.text.trim());
      if (ref.read(authProvider).error == null && mounted) {
        context.push('/otp');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth    = ref.watch(authProvider);
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final bg      = isDark ? AppColors.darkBackground : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border  = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 48),

                    // ── Logo ─────────────────────────────────────────────
                    Row(
                      children: [
                        Container(
                          width: 48, height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.local_taxi_rounded,
                              color: Colors.white, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TaxiGo',
                                style: GoogleFonts.inter(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: textPri,
                                    letterSpacing: -0.5)),
                            Text('Espace Chauffeur',
                                style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 44),

                    Text('Connexion',
                        style: GoogleFonts.inter(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: textPri,
                            letterSpacing: -0.5)),
                    const SizedBox(height: 6),
                    Text('Accédez à votre espace chauffeur.',
                        style: GoogleFonts.inter(
                            fontSize: 14, color: textSec)),

                    const SizedBox(height: 28),

                    // ── Mode toggle ───────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          _ModeTab(
                            label: 'E-mail',
                            icon: Icons.email_rounded,
                            isSelected: _useEmail,
                            onTap: () => setState(() => _useEmail = true),
                          ),
                          _ModeTab(
                            label: 'Téléphone',
                            icon: Icons.phone_rounded,
                            isSelected: !_useEmail,
                            onTap: () => setState(() => _useEmail = false),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ── Fields ────────────────────────────────────────────
                    if (_useEmail) ...[
                      _Label(text: 'Adresse e-mail', textPri: textPri),
                      const SizedBox(height: 8),
                      _InputField(
                        ctrl:        _emailCtrl,
                        hint:        'driver@taxigo.cd',
                        icon:        Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        isDark:      isDark,
                        textPri:     textPri,
                        textSec:     textSec,
                        border:      border,
                        surface:     surface,
                        onChanged:   (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      _Label(text: 'Mot de passe', textPri: textPri),
                      const SizedBox(height: 8),
                      _InputField(
                        ctrl:          _passwordCtrl,
                        hint:          '••••••••',
                        icon:          Icons.lock_outline_rounded,
                        obscureText:   _obscurePassword,
                        isDark:        isDark,
                        textPri:       textPri,
                        textSec:       textSec,
                        border:        border,
                        surface:       surface,
                        onChanged:     (_) => setState(() {}),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 20, color: textSec,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                    ] else ...[
                      _Label(text: 'Numéro de téléphone', textPri: textPri),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 16),
                              decoration: BoxDecoration(
                                  border: Border(
                                      right: BorderSide(color: border))),
                              child: Row(
                                children: [
                                  const Text('🇨🇩',
                                      style: TextStyle(fontSize: 20)),
                                  const SizedBox(width: 6),
                                  Text('+243',
                                      style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: textPri)),
                                ],
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                style: GoogleFonts.inter(
                                    fontSize: 15, color: textPri),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: '812 345 678',
                                  hintStyle: GoogleFonts.inter(
                                      fontSize: 15, color: textSec),
                                  border: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // ── Error ─────────────────────────────────────────────
                    if (auth.error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppColors.error, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(auth.error!,
                                  style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppColors.error)),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // ── Submit ────────────────────────────────────────────
                    SizedBox(
                      width: double.infinity, height: 54,
                      child: ElevatedButton(
                        onPressed: _canSubmit && !auth.isLoading
                            ? _submit
                            : null,
                        child: auth.isLoading
                            ? const SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5))
                            : Text(
                                _useEmail
                                    ? 'Se connecter'
                                    : 'Recevoir le code',
                                style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Dev hint ──────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.developer_mode_rounded,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text('Compte de test',
                                style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary)),
                          ]),
                          const SizedBox(height: 6),
                          _DevLine(label: 'Email', value: 'driver@taxigo.cd'),
                          _DevLine(label: 'Mot de passe', value: 'password123'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label, required this.icon,
    required this.isSelected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16,
                  color: isSelected ? Colors.white : Colors.grey),
              const SizedBox(width: 6),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  final Color textPri;
  const _Label({required this.text, required this.textPri});

  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.inter(
          fontSize: 13, fontWeight: FontWeight.w600, color: textPri));
}

class _InputField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final bool isDark, obscureText;
  final TextInputType keyboardType;
  final Color textPri, textSec, border, surface;
  final ValueChanged<String> onChanged;
  final Widget? suffixIcon;

  const _InputField({
    required this.ctrl,
    required this.hint,
    required this.icon,
    required this.isDark,
    required this.textPri,
    required this.textSec,
    required this.border,
    required this.surface,
    required this.onChanged,
    this.obscureText  = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller:    ctrl,
      obscureText:   obscureText,
      keyboardType:  keyboardType,
      style:         GoogleFonts.inter(fontSize: 15, color: textPri),
      onChanged:     onChanged,
      decoration: InputDecoration(
        hintText:     hint,
        hintStyle:    GoogleFonts.inter(fontSize: 15, color: textSec),
        filled:       true,
        fillColor:    surface,
        prefixIcon:   Icon(icon, size: 18, color: textSec),
        suffixIcon:   suffixIcon,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5)),
      ),
    );
  }
}

class _DevLine extends StatelessWidget {
  final String label, value;
  const _DevLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Text('$label : ',
              style: GoogleFonts.inter(
                  fontSize: 11, color: Colors.grey.shade500)),
          Text(value,
              style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary)),
        ],
      ),
    );
  }
}

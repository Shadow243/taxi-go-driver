import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import 'auth_provider.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final List<TextEditingController> _ctrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());

  int _resendCountdown = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _nodes[0].requestFocus());
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    for (final n in _nodes) { n.dispose(); }
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        _timer?.cancel();
      }
    });
  }

  String get _otp => _ctrls.map((c) => c.text).join();

  void _onDigitInput(int index, String value) {
    if (value.isNotEmpty && index < 5) {
      _nodes[index + 1].requestFocus();
    }
    if (_otp.length == 6) _verify();
  }

  void _onBackspace(int index) {
    if (index > 0) {
      _ctrls[index - 1].clear();
      _nodes[index - 1].requestFocus();
    }
  }

  Future<void> _verify() async {
    final success = await ref.read(authProvider.notifier).verifyOtp(_otp);
    if (success && mounted) {
      context.go('/setup-vehicle');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final bg        = isDark ? AppColors.darkBackground : Colors.white;
    final textPri   = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSec   = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border    = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final surface   = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                size: 18, color: textPri),
            onPressed: () => context.pop(),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                Text('Vérification',
                    style: GoogleFonts.inter(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: textPri,
                        letterSpacing: -0.5)),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style:
                        GoogleFonts.inter(fontSize: 14, color: textSec),
                    children: [
                      const TextSpan(text: 'Code envoyé au '),
                      TextSpan(
                        text: authState.phone ?? '',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: textPri),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // ── OTP boxes ─────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) {
                    return _OtpBox(
                      ctrl:   _ctrls[i],
                      node:   _nodes[i],
                      isDark: isDark,
                      border: border,
                      surface: surface,
                      textPri: textPri,
                      onInput: (v) => _onDigitInput(i, v),
                      onBackspace: () => _onBackspace(i),
                    );
                  }),
                ),

                // ── Error ─────────────────────────────────────────────────
                if (authState.error != null) ...[
                  const SizedBox(height: 12),
                  Text(authState.error!,
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.error)),
                ],

                const SizedBox(height: 32),

                // ── Verify button ─────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _otp.length == 6 && !authState.isLoading
                        ? _verify
                        : null,
                    child: authState.isLoading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                        : Text('Confirmer le code',
                            style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Resend ────────────────────────────────────────────────
                Center(
                  child: _resendCountdown > 0
                      ? Text(
                          'Renvoyer le code dans ${_resendCountdown}s',
                          style:
                              GoogleFonts.inter(fontSize: 13, color: textSec),
                        )
                      : GestureDetector(
                          onTap: () {
                            setState(() => _resendCountdown = 60);
                            _startTimer();
                            ref.read(authProvider.notifier)
                                .sendOtp(authState.phone ?? '');
                          },
                          child: Text('Renvoyer le code',
                              style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary)),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── OTP Box ──────────────────────────────────────────────────────────────────

class _OtpBox extends StatelessWidget {
  final TextEditingController ctrl;
  final FocusNode node;
  final bool isDark;
  final Color border, surface, textPri;
  final ValueChanged<String> onInput;
  final VoidCallback onBackspace;

  const _OtpBox({
    required this.ctrl,
    required this.node,
    required this.isDark,
    required this.border,
    required this.surface,
    required this.textPri,
    required this.onInput,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46, height: 56,
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) {
          if (event.logicalKey == LogicalKeyboardKey.backspace &&
              ctrl.text.isEmpty) {
            onBackspace();
          }
        },
        child: TextField(
          controller: ctrl,
          focusNode: node,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(1),
          ],
          style: GoogleFonts.inter(
              fontSize: 22, fontWeight: FontWeight.w800, color: textPri),
          decoration: InputDecoration(
            filled: true,
            fillColor: node.hasFocus
                ? AppColors.primary.withValues(alpha: 0.08)
                : surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                  color: node.hasFocus ? AppColors.primary : border,
                  width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 2),
            ),
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: onInput,
        ),
      ),
    );
  }
}

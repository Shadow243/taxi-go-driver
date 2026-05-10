import 'package:flutter/material.dart';

/// Driver app uses a dark navy/teal palette — distinct from the passenger
/// app's red, but shares the same clean design language.
class AppColors {
  AppColors._();

  // Primary — deep teal (professional, trustworthy)
  static const Color primary     = Color(0xFF0F6CBD);
  static const Color primaryDark = Color(0xFF0A4F99);
  static const Color primaryLight = Color(0xFF3B8FD4);

  // Accent — green for "online / available"
  static const Color online  = Color(0xFF1DB954);
  static const Color offline = Color(0xFF9E9E9E);

  // Status
  static const Color success = Color(0xFF1DB954);
  static const Color warning = Color(0xFFFFA000);
  static const Color error   = Color(0xFFE53935);

  // Light theme
  static const Color lightBackground   = Color(0xFFF8F9FA);
  static const Color lightSurface      = Color(0xFFF0F2F5);
  static const Color lightCard         = Color(0xFFFFFFFF);
  static const Color lightBorder       = Color(0xFFE4E7EC);
  static const Color lightTextPrimary  = Color(0xFF101828);
  static const Color lightTextSecondary = Color(0xFF667085);

  // Dark theme
  static const Color darkBackground   = Color(0xFF0A0A0F);
  static const Color darkSurface      = Color(0xFF141420);
  static const Color darkCard         = Color(0xFF1C1C2A);
  static const Color darkBorder       = Color(0xFF2A2A3A);
  static const Color darkTextPrimary  = Color(0xFFF9FAFB);
  static const Color darkTextSecondary = Color(0xFF98A2B3);
}

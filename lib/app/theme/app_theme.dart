import 'package:flutter/material.dart';

/// Konfigurasi tema dan token warna aplikasi BangunTrack.
class AppTheme {
  const AppTheme._();

  static const Color seedColor = Color(0xFF174D3C);
  static const Color brandDark = Color(0xFF122B22);
  static const Color brandGridLine = Color(0xFF1C3B2F);
  static const Color brandBadgeFill = Color(0xFF1B382D);
  static const Color brandBadgeBorder = Color(0xFF2B4D3F);
  static const Color brandAccent = Color(0xFFA3E635);
  static const Color primaryGreen = Color(0xFF1C4535);
  static const Color pageBackground = Color(0xFFF7F8F5);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color borderNeutral = Color(0xFFE5EAE3);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color errorColor = Color(0xFFDC2626);
  static const Color successColor = Color(0xFF15803D);

  static const double radiusCard = 18;
  static const double radiusButton = 14;
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x0A102418),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static ThemeData get lightTheme {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        primary: primaryGreen,
        surface: cardBackground,
        error: errorColor,
      ),
      scaffoldBackgroundColor: pageBackground,
      useMaterial3: true,
    );
  }
}

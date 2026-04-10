import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFFE63946);
  static const Color primaryDark = Color(0xFFBD2D3A);
  static const Color accent = Color(0xFFFFC300);
  static const Color success = Color(0xFF2DC653);
  static const Color warning = Color(0xFFFF6B35);
  static const Color bg = Color(0xFF0F0F0F);
  static const Color surface = Color(0xFF1A1A1A);
  static const Color surfaceVariant = Color(0xFF252525);
  static const Color border = Color(0xFF333333);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color credit = Color(0xFFFF6B35);

  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        primaryColor: primary,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: accent,
          surface: surface,
          error: Color(0xFFCF6679),
        ),
        textTheme: GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme).copyWith(
          displayLarge: GoogleFonts.nunito(
              color: textPrimary, fontWeight: FontWeight.w800, fontSize: 32),
          headlineMedium: GoogleFonts.nunito(
              color: textPrimary, fontWeight: FontWeight.w700, fontSize: 22),
          titleLarge: GoogleFonts.nunito(
              color: textPrimary, fontWeight: FontWeight.w700, fontSize: 18),
          titleMedium: GoogleFonts.nunito(
              color: textPrimary, fontWeight: FontWeight.w600, fontSize: 16),
          bodyLarge: GoogleFonts.nunito(color: textPrimary, fontSize: 16),
          bodyMedium: GoogleFonts.nunito(color: textSecondary, fontSize: 14),
          labelLarge: GoogleFonts.nunito(
              color: textPrimary, fontWeight: FontWeight.w700, fontSize: 14),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: surface,
          elevation: 0,
          titleTextStyle: GoogleFonts.nunito(
            color: textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
          iconTheme: const IconThemeData(color: textPrimary),
        ),
        cardTheme: const CardThemeData (
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primary, width: 2),
          ),
          labelStyle: const TextStyle(color: textSecondary),
          hintStyle: const TextStyle(color: textSecondary),
        ),
        dividerColor: border,
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: surface,
          selectedItemColor: primary,
          unselectedItemColor: textSecondary,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
      );
}

String formatPeso(double amount) {
  return '₱${amount.toStringAsFixed(2).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  )}';
}

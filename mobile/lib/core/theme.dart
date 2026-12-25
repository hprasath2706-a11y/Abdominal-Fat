import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ClinicColors {
  static const Color background = Color(0xFFF1F7F5);
  static const Color primary = Color(0xFF147D73);
  static const Color primaryDark = Color(0xFF0F6159);
  static const Color buttonText = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF183C38); // Main title / text
  static const Color textMuted = Color(0xFF52716B); // Description
  static const Color secondaryBg = Color(0xFFDCECE8);
  static const Color border = Color(0xFFD5E4DF);
  static const Color accent = Color(0xFFE5A65A);

  // NICE NG246 Band Colours
  static const Color belowRange = Color(0xFF64748B);
  static const Color healthy = Color(0xFF15803D);
  static const Color increasedRisk = Color(0xFFD97706);
  static const Color highRisk = Color(0xFFDC2626);
}

class ClinicTheme {
  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: const ColorScheme.light(
        primary: ClinicColors.primary,
        secondary: ClinicColors.accent,
        surface: ClinicColors.card,
        onSurface: ClinicColors.text,
        onPrimary: ClinicColors.buttonText,
      ),
    );

    final interBody = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: ClinicColors.text,
      displayColor: ClinicColors.text,
    );

    return base.copyWith(
      textTheme: interBody.copyWith(
        headlineMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: ClinicColors.text,
        ),
        titleLarge: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: ClinicColors.text,
        ),
        titleMedium: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ClinicColors.text,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          height: 1.45,
          color: ClinicColors.textMuted,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 16,
          height: 1.4,
          color: ClinicColors.text,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ClinicColors.text,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        elevation: 0,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ClinicColors.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: ClinicColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ClinicColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: ClinicColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: ClinicColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ClinicColors.primary,
          foregroundColor: ClinicColors.buttonText,
          minimumSize: const Size(double.infinity, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ClinicColors.card,
        labelStyle: const TextStyle(color: ClinicColors.textMuted),
        hintStyle: const TextStyle(color: ClinicColors.textMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ClinicColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ClinicColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ClinicColors.primary, width: 2),
        ),
      ),
    );
  }
}

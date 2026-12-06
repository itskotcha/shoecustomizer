import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ==========================================
///  DESIGN TOKENS — โทนสีม่วงไล่เฉดพรีเมียม
/// ==========================================

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF7C5CFC); // ม่วงหลัก
  static const Color primaryDark = Color(0xFF5B3DEB); // ม่วงเข้ม (ใช้ทำ gradient)
  static const Color primarySoft = Color(0xFFEFE9FF); // ม่วงอ่อนมาก (พื้นหลังชิป/แท็ก)
  static const Color background = Color(0xFFF7F5FF); // พื้นหลังแอปโดยรวม
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xFF241C3D);
  static const Color textGray = Color(0xFF8B85A6);
  static const Color accentPink = Color(0xFFFF7AC6);
  static const Color success = Color(0xFF34C77B);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9A7BFF), primaryDark],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF8B6EFC), Color(0xFF5B3DEB)],
  );
}

/// ==========================================
///  THEME DATA
/// ==========================================

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      surface: AppColors.surface,
    ),
  );

  final textTheme = GoogleFonts.poppinsTextTheme(base.textTheme).apply(
    bodyColor: AppColors.textDark,
    displayColor: AppColors.textDark,
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: AppColors.textDark,
      centerTitle: false,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.textDark,
      ),
      iconTheme: const IconThemeData(color: AppColors.textDark),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: AppColors.textDark),
      secondaryLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white),
      shape: StadiumBorder(side: BorderSide(color: AppColors.primary.withOpacity(0.25))),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    ),
    dividerTheme: DividerThemeData(color: AppColors.textGray.withOpacity(0.15)),
    colorScheme: base.colorScheme.copyWith(
      surfaceVariant: AppColors.primarySoft,
      onSurfaceVariant: AppColors.textGray,
    ),
  );
}

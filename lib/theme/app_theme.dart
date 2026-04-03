import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color backgroundDark = Color(0xFF0D0D15);
  static const Color backgroundLight = Color(0xFF1A1A26);
  static const Color neonBlue = Color(0xFF00F0FF);
  static const Color neonPurple = Color(0xFFA500FF);
  static const Color neonCyan = Color(0xFF00FFFF);
  static const Color warningYellow = Color(0xFFFFD700);
  static const Color dangerRed = Color(0xFFFF003C);
  static const Color safeGreen = Color(0xFF00FF66);

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: backgroundDark,
    primaryColor: neonBlue,
    textTheme: GoogleFonts.orbitronTextTheme(
      ThemeData.dark().textTheme.apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundDark, // dark surface
        foregroundColor: neonBlue,
        side: const BorderSide(color: neonBlue, width: 1.5),
        shadowColor: neonBlue.withValues(alpha: 0.5),
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    iconTheme: const IconThemeData(
      color: neonBlue,
      size: 28,
    ),
  );

  static BoxDecoration glowDecoration({Color color = neonBlue, double radius = 16, bool isCircle = false}) {
    return BoxDecoration(
      color: backgroundLight,
      borderRadius: isCircle ? null : BorderRadius.circular(radius),
      shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.4),
          blurRadius: 15,
          spreadRadius: 2,
        ),
        BoxShadow(
          color: color.withValues(alpha: 0.2),
          blurRadius: 30,
          spreadRadius: 5,
        ),
      ],
      border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
    );
  }
}

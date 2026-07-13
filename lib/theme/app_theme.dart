import 'package:flutter/material.dart';

/// Colors and gradients shared across the game UI.
class AppColors {
  static const Color bgDeep = Color(0xFF0A0E27);
  static const Color bgMid = Color(0xFF141B3D);
  static const Color panel = Color(0xFF1B2350);
  static const Color panelBorder = Color(0xFF3E4CB1);

  static const Color neonCyan = Color(0xFF00E5FF);
  static const Color neonPink = Color(0xFFFF3DAE);
  static const Color neonPurple = Color(0xFF9B5CFF);
  static const Color textPrimary = Color(0xFFEAF0FF);
  static const Color textDim = Color(0xFF98A2D5);

  static const List<Color> gameBallColors = [
    Color(0xFF00E5FF), // cyan
    Color(0xFF3D8BFF), // blue
    Color(0xFFFF3DAE), // hot pink
    Color(0xFF3DFF7A), // green
    Color(0xFFFFD53D), // yellow
    Color(0xFFFF8A3D), // orange
    Color(0xFFFF4D4D), // red
    Color(0xFF9B5CFF), // purple
  ];

  static const LinearGradient neonHeader = LinearGradient(
    colors: [neonCyan, neonPurple, neonPink],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0A0E27), Color(0xFF141B3D), Color(0xFF0A0E27)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bgDeep,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.neonCyan,
          secondary: AppColors.neonPink,
          surface: AppColors.panel,
          onPrimary: Colors.black,
          onSurface: AppColors.textPrimary,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
          headlineMedium: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: TextStyle(color: AppColors.textPrimary),
          bodyMedium: TextStyle(color: AppColors.textDim),
          labelLarge: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      );
}

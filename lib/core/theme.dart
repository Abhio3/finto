import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF181D26);
  static const Color primaryActive = Color(0xFF0D1218);
  static const Color ink = Color(0xFF181D26);
  static const Color body = Color(0xFF333840);
  static const Color muted = Color(0xFF41454D);
  static const Color hairline = Color(0xFFDDDDDD);
  static const Color borderStrong = Color(0xFF9297A0);

  static const Color canvas = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF8FAFC);
  static const Color surfaceStrong = Color(0xFFE0E2E6);
  static const Color surfaceDark = Color(0xFF181D26);

  static const Color signatureCoral = Color(0xFFAA2D00);
  static const Color signatureForest = Color(0xFF0A2E0E);
  static const Color signatureCream = Color(0xFFF5E9D4);
  static const Color signaturePeach = Color(0xFFFCAB79);
  static const Color signatureMint = Color(0xFFA8D8C4);
  static const Color signatureYellow = Color(0xFFF4D35E);

  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color link = Color(0xFF1B61C9);
  static const Color infoBorder = Color(0xFF458FFF);
  static const Color success = Color(0xFF006400);
  static const Color successBorder = Color(0xFF39BF45);
}

class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppRadii {
  AppRadii._();

  static const double sm = 6;
  static const double md = 10;
  static const double lg = 12;
  static const double full = 9999;
}

class AppTypography {
  AppTypography._();

  static const TextStyle displayHero = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w400,
    height: 1.15,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle displayMd = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle titleLg = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0.12,
    color: AppColors.ink,
  );

  static const TextStyle titleSm = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.ink,
  );

  static const TextStyle labelMd = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: AppColors.ink,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.body,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.16,
    color: AppColors.muted,
  );

  static const TextStyle amountRow = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.canvas,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.signatureForest,
      onSecondary: AppColors.onPrimary,
      surface: AppColors.canvas,
      onSurface: AppColors.ink,
      error: AppColors.signatureCoral,
      onError: AppColors.onPrimary,
      outline: AppColors.hairline,
    ),
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppTypography.titleLg,
    ),
    cardTheme: CardThemeData(
      color: AppColors.canvas,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: const BorderSide(color: AppColors.hairline),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.hairline,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.infoBorder, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        borderSide: const BorderSide(color: AppColors.signatureCoral),
      ),
      labelStyle: AppTypography.bodyMd.copyWith(color: AppColors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        textStyle: AppTypography.labelMd.copyWith(color: AppColors.onPrimary),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: const BorderSide(color: AppColors.hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        textStyle: AppTypography.labelMd,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: AppColors.canvas,
      indicatorColor: AppColors.signatureCream,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return AppTypography.caption.copyWith(
          fontSize: 11,
          letterSpacing: 0.1,
          color: selected ? AppColors.ink : AppColors.muted,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.ink : AppColors.muted,
          size: 20,
        );
      }),
    ),
  );
}

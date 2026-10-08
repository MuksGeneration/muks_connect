import 'package:flutter/material.dart';

class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF005AB3); // Electric Blue
  static const Color primaryFixed = Color(0xFFD6E3FF);
  static const Color primaryFixedDim = Color(0xFFAAC7FF);
  static const Color onPrimaryFixed = Color(0xFF001B3E);
  static const Color onPrimaryFixedVariant = Color(0xFF00468D);

  static const Color secondary = Color(0xFF785900); // Gold/Yellow
  static const Color secondaryContainer = Color(0xFFFDC003);
  static const Color secondaryFixed = Color(0xFFFFDF9E);
  static const Color secondaryFixedDim = Color(0xFFFABD00);
  static const Color onSecondaryContainer = Color(0xFF6C5000);
  static const Color onSecondaryFixed = Color(0xFF261A00);
  static const Color onSecondaryFixedVariant = Color(0xFF5B4300);

  // Neutral Colors
  static const Color background = Color(0xFFF9F9FE);
  static const Color surface = Color(0xFFF9F9FE);
  static const Color surfaceBright = Color(0xFFF9F9FE);
  static const Color surfaceDim = Color(0xFFD9DADE);

  // Surface Containers (elevation tiers)
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF3F3F8);
  static const Color surfaceContainer = Color(0xFFEDEDF2);
  static const Color surfaceContainerHigh = Color(0xFFE8E8ED);
  static const Color surfaceContainerHighest = Color(0xFFE2E2E7);

  // Text/On Colors
  static const Color onBackground = Color(0xFF1A1C1F);
  static const Color onSurface = Color(0xFF1A1C1F);
  static const Color onSurfaceVariant = Color(0xFF414754);
  static const Color inverseSurface = Color(0xFF2E3034);
  static const Color inverseOnSurface = Color(0xFFF0F0F5);

  // Outline
  static const Color outline = Color(0xFF717786);
  static const Color outlineVariant = Color(0xFFC0C6D6);

  // Errors
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
}

class AppSpacing {
  static const double unit = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double containerPadding = 16.0;
  static const double stackGap = 12.0;
  static const double sectionGap = 24.0;
  static const double gutter = 16.0;
}

class AppRadius {
  static const double sm = 4.0;
  static const double defaultValue = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double full = 9999.0;
}

class AppTextStyles {
  // Display Large
  static const TextStyle displayLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 40.0,
    fontWeight: FontWeight.w700,
    height: 48.0 / 40.0,
    letterSpacing: -0.8,
  );

  // Display Medium (fallback for main.dart template usage)
  static const TextStyle displayMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 32.0,
    fontWeight: FontWeight.w700,
    height: 40.0 / 32.0,
    letterSpacing: -0.6,
  );

  // Headline Large
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 32.0,
    fontWeight: FontWeight.w700,
    height: 40.0 / 32.0,
    letterSpacing: -0.32,
  );

  // Headline Large Mobile
  static const TextStyle headlineLargeMobile = TextStyle(
    fontFamily: 'Inter',
    fontSize: 24.0,
    fontWeight: FontWeight.w700,
    height: 32.0 / 24.0,
  );

  // Title Large
  static const TextStyle titleLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 20.0,
    fontWeight: FontWeight.w600,
    height: 28.0 / 20.0,
  );

  // Body Large
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: 'Inter',
    fontSize: 16.0,
    fontWeight: FontWeight.w400,
    height: 24.0 / 16.0,
  );

  // Body Medium
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 20.0 / 14.0,
  );

  // Label Medium / Metadata
  static const TextStyle labelMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    height: 16.0 / 12.0,
    letterSpacing: 0.6, // 0.05em
  );
}

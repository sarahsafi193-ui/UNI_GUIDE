import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'status_colors.dart';

abstract final class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.container,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.link,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.container,
      onSecondaryContainer: AppColors.primaryDark,
      tertiary: AppColors.accent,
      onTertiary: AppColors.onAccent,
      tertiaryContainer: const Color(0xFFFDEBC8),
      onTertiaryContainer: const Color(0xFF5C3A00),
      error: const Color(0xFFB3261E),
      surface: AppColors.surface,
      onSurface: const Color(0xFF1A1C1E),
      onSurfaceVariant: const Color(0xFF4A5563),
      surfaceContainerLow: AppColors.background,
      surfaceContainer: const Color(0xFFEEF2F7),
      surfaceContainerHigh: const Color(0xFFE7EDF3),
      surfaceContainerHighest: const Color(0xFFE1E8EF),
      outline: const Color(0xFF74808C),
      outlineVariant: const Color(0xFFD3DCE6),
    );
    return _build(
      scheme,
      AppColors.background,
      AppStatusColors.light,
      const AppBrandColors(
        header: AppColors.primary,
        onHeader: Colors.white,
        accent: AppColors.accent,
        onAccent: AppColors.onAccent,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: Brightness.dark).copyWith(
      primary: const Color(0xFF9CCBF0),
      onPrimary: const Color(0xFF00304F),
      primaryContainer: AppColors.primary,
      onPrimaryContainer: const Color(0xFFCFE5FF),
      secondary: const Color(0xFF8EC1EA),
      secondaryContainer: AppColors.darkSurfaceHigh,
      tertiary: AppColors.accent,
      onTertiary: AppColors.onAccent,
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      surface: AppColors.darkSurface,
      onSurface: const Color(0xFFE3EAF2),
      onSurfaceVariant: const Color(0xFFA9B8C8),
      surfaceContainerLow: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceHigh,
      surfaceContainerHighest: const Color(0xFF1A3A55),
      outline: const Color(0xFF7D90A5),
      outlineVariant: const Color(0xFF23435F),
    );
    return _build(
      scheme,
      AppColors.darkBackground,
      AppStatusColors.dark,
      const AppBrandColors(
        header: AppColors.primaryDark,
        onHeader: Colors.white,
        accent: AppColors.accent,
        onAccent: AppColors.onAccent,
      ),
    );
  }

  static ThemeData _build(ColorScheme scheme, Color background, AppStatusColors status, AppBrandColors brand) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final body = GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme);
    final headings = GoogleFonts.cairoTextTheme(base.textTheme);
    final textTheme = body
        .copyWith(
          displaySmall: headings.displaySmall?.copyWith(fontWeight: FontWeight.w700),
          headlineMedium: headings.headlineMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 26),
          headlineSmall: headings.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 22),
          titleLarge: headings.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
          titleMedium: headings.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
          titleSmall: headings.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    final controlShape = RoundedRectangleBorder(borderRadius: AppRadius.controlBorder);

    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      extensions: [status, brand],
      appBarTheme: AppBarTheme(
        backgroundColor: brand.header,
        foregroundColor: brand.onHeader,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: brand.onHeader),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardBorder,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: controlShape,
          textStyle: textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlShape,
          textStyle: textTheme.titleSmall,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: AppRadius.controlBorder),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.controlBorder,
          borderSide: const BorderSide(color: AppColors.primaryLight, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: controlShape,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          textStyle: textTheme.titleSmall,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }
}

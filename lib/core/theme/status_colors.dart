import 'package:flutter/material.dart';

enum StatusTone { success, warning, error, info, neutral }

class StatusColorSet {
  const StatusColorSet(this.fg, this.container, this.onContainer);
  final Color fg;
  final Color container;
  final Color onContainer;
}

/// Semantic status colors (accepted/present, pending, rejected/absent, new).
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors(this.sets);

  final Map<StatusTone, StatusColorSet> sets;

  StatusColorSet of(StatusTone tone) => sets[tone]!;

  static const light = AppStatusColors({
    StatusTone.success: StatusColorSet(Color(0xFF1E7B45), Color(0xFFDDF3E4), Color(0xFF0E4A28)),
    StatusTone.warning: StatusColorSet(Color(0xFF8A5300), Color(0xFFFDEBCF), Color(0xFF4F2F00)),
    StatusTone.error: StatusColorSet(Color(0xFFB3261E), Color(0xFFFBE3E1), Color(0xFF5C1A16)),
    StatusTone.info: StatusColorSet(Color(0xFF005A9C), Color(0xFFDCEBF8), Color(0xFF00325A)),
    StatusTone.neutral: StatusColorSet(Color(0xFF5F6873), Color(0xFFE8ECF0), Color(0xFF2F363D)),
  });

  static const dark = AppStatusColors({
    StatusTone.success: StatusColorSet(Color(0xFF7DD9A0), Color(0xFF123D28), Color(0xFF7DD9A0)),
    StatusTone.warning: StatusColorSet(Color(0xFFF5C26B), Color(0xFF4A3300), Color(0xFFF5C26B)),
    StatusTone.error: StatusColorSet(Color(0xFFFFB4AB), Color(0xFF5C1A16), Color(0xFFFFB4AB)),
    StatusTone.info: StatusColorSet(Color(0xFF9CCBF0), Color(0xFF0B3557), Color(0xFF9CCBF0)),
    StatusTone.neutral: StatusColorSet(Color(0xFFA9B8C8), Color(0xFF1F3A52), Color(0xFFA9B8C8)),
  });

  @override
  AppStatusColors copyWith({Map<StatusTone, StatusColorSet>? sets}) => AppStatusColors(sets ?? this.sets);

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Brand surfaces that are not part of [ColorScheme].
class AppBrandColors extends ThemeExtension<AppBrandColors> {
  const AppBrandColors({required this.header, required this.onHeader, required this.accent, required this.onAccent});

  final Color header;
  final Color onHeader;
  final Color accent;
  final Color onAccent;

  @override
  AppBrandColors copyWith({Color? header, Color? onHeader, Color? accent, Color? onAccent}) => AppBrandColors(
    header: header ?? this.header,
    onHeader: onHeader ?? this.onHeader,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
  );

  @override
  AppBrandColors lerp(AppBrandColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppThemeX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  AppStatusColors get status => Theme.of(this).extension<AppStatusColors>()!;
  AppBrandColors get brand => Theme.of(this).extension<AppBrandColors>()!;
}

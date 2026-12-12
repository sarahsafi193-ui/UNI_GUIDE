import 'package:flutter/material.dart';

/// Raw brand colors. Only files inside `lib/core/theme/` may use this class;
/// screens read colors from `Theme.of(context)` or [AppStatusColors].
abstract final class AppColors {
  static const primary = Color(0xFF004470);
  static const primaryDark = Color(0xFF002B4A);
  static const primaryLight = Color(0xFF2F7DB8);
  static const link = Color(0xFF286C9E);
  static const accent = Color(0xFFF5A623);
  static const onAccent = Color(0xFF2B1B00);
  static const container = Color(0xFFDCE8F3);
  static const background = Color(0xFFF4F7FA);
  static const surface = Color(0xFFFFFFFF);

  static const darkBackground = Color(0xFF001526);
  static const darkSurface = Color(0xFF0A2236);
  static const darkSurfaceHigh = Color(0xFF123049);
}

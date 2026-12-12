import 'package:flutter/widgets.dart';

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const card = 16.0;
  static const control = 12.0;
  static const header = 24.0;

  static final cardBorder = BorderRadius.circular(card);
  static final controlBorder = BorderRadius.circular(control);
}

import 'package:flutter/material.dart';

/// Responsive Screen Utility for TRUE BUS
/// Designed around Figma reference canvas (360 x 800)
/// Ensures consistent UI, fonts, and layout across all device dimensions.
class ScreenUtil {
  static const double designWidth = 360.0;
  static const double designHeight = 800.0;

  static double _screenWidth = 360.0;
  static double _screenHeight = 800.0;
  static double _scaleW = 1.0;
  static double _scaleH = 1.0;
  static bool _initialized = false;

  /// Initialize with BuildContext in build()
  static void init(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    _screenWidth = size.width;
    _screenHeight = size.height;
    _scaleW = _screenWidth / designWidth;
    _scaleH = _screenHeight / designHeight;
    _initialized = true;
  }

  static double get screenWidth => _screenWidth;
  static double get screenHeight => _screenHeight;
  static bool get isInitialized => _initialized;

  /// Scale width proportionally
  static double w(double width) => width * _scaleW;

  /// Scale height proportionally
  static double h(double height) => height * _scaleH;

  /// Scale font size smoothly with clamp to avoid extremes
  static double sp(double fontSize) =>
      fontSize * _scaleW.clamp(0.85, 1.25);

  /// Radius scaling
  static double r(double radius) => radius * _scaleW.clamp(0.85, 1.25);
}

/// Concise extension getters for responsive numbers
extension ScreenUtilExtension on num {
  double get w => ScreenUtil.w(toDouble());
  double get h => ScreenUtil.h(toDouble());
  double get sp => ScreenUtil.sp(toDouble());
  double get r => ScreenUtil.r(toDouble());
}

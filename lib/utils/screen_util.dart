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
    _scaleW = (_screenWidth / designWidth).clamp(0.85, 1.35);
    _scaleH = (_screenHeight / designHeight).clamp(0.80, 1.28);
    _initialized = true;
  }

  static double get screenWidth => _screenWidth;
  static double get screenHeight => _screenHeight;
  static bool get isInitialized => _initialized;
  static bool get isTablet => _screenWidth >= 600.0;
  static bool get isLandscape => _screenWidth > _screenHeight;
  static double get maxContentWidth =>
      _screenWidth >= 720.0 ? 680.0 : _screenWidth;

  /// Scale width proportionally with safe landscape/tablet bounds
  static double w(double width) => width * _scaleW;

  /// Scale height proportionally with safe landscape/short-screen bounds
  static double h(double height) => height * _scaleH;

  /// Scale font size smoothly with clamp to avoid extremes
  static double sp(double fontSize) =>
      fontSize * (_screenWidth / designWidth).clamp(0.85, 1.25);

  /// Radius scaling
  static double r(double radius) =>
      radius * (_screenWidth / designWidth).clamp(0.85, 1.25);
}

/// Concise extension getters for responsive numbers
extension ScreenUtilExtension on num {
  double get w => ScreenUtil.w(toDouble());
  double get h => ScreenUtil.h(toDouble());
  double get sp => ScreenUtil.sp(toDouble());
  double get r => ScreenUtil.r(toDouble());
}

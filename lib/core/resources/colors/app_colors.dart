import 'dart:ui';

abstract final class AppColors {
  AppColors._();
  // Brand
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFF20C9A6);
  static const Color accent = Color(0xFF4EA5FF);

  // Background
  static const Color lightBackground = Color(0xFFF5F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color darkBackground = Color(0xFF0C1220);
  static const Color darkSurface = Color(0xFF171F30);
  static const Color darkElevated = Color(0xFF202B40);

  // Log severity
  static const Color trace = Color(0xFF9299AA);
  static const Color debug = Color(0xFF70A7F5);
  static const Color info = Color(0xFF4B9AFF);
  static const Color notice = Color(0xFF42BBA8);
  static const Color warning = Color(0xFFFFBD59);
  static const Color error = Color(0xFFFF6675);
  static const Color critical = Color(0xFFFF884D);
  static const Color fatal = Color(0xFFE5484D);

  // Status
  static const Color success = Color(0xFF25B886);
  static const Color offline = Color(0xFF9299AA);

  // Text
  static const Color lightText = Color(0xFF1C2638);
  static const Color darkText = Color(0xFFE8EDF7);
  static const Color mutedText = Color(0xFF8D98AB);
}

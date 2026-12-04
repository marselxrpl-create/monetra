import 'package:flutter/material.dart';

/// Monetra brand palette: Dark Navy + Emerald Green.
class AppColors {
  const AppColors._();

  static const Color navy = Color(0xFF101828);
  static const Color darkNavy = Color(0xFF0B1220);
  static const Color secondaryNavy = Color(0xFF172B4D);
  static const Color emerald = Color(0xFF10B981);
  static const Color lightEmerald = Color(0xFF6EE7B7);
  static const Color background = Color(0xFFF5F7FA);
  static const Color white = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF172033);
  static const Color textSecondary = Color(0xFF8490A5);
  static const Color danger = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // Dark mode surfaces.
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF16203A);
  static const Color darkSurfaceAlt = Color(0xFF1C2743);
  static const Color darkBorder = Color(0xFF26324C);
  static const Color darkText = Color(0xFFF2F5FA);
  static const Color darkTextSecondary = Color(0xFF98A4BA);

  // Light mode surfaces.
  static const Color lightBorder = Color(0xFFE5E9F0);

  static const LinearGradient balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondaryNavy, navy, darkNavy],
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emerald, lightEmerald],
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF87171), danger],
  );

  static const LinearGradient warningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFBBF24), warning],
  );
}

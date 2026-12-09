import 'package:material_ui/material_ui.dart';

import '../../data/models/application.dart';

/// JOBMATE AI colour system.
///
/// Light and dark palettes are defined side by side so every widget can
/// resolve colours from the active [ThemeData] instead of hardcoding them.
abstract final class AppColors {
  // ---- Brand ------------------------------------------------------------
  static const Color primaryLight = Color(0xFF4F46E5); // indigo 600
  static const Color primaryDark = Color(0xFF818CF8); // indigo 400
  static const Color primaryContainerLight = Color(0xFFE0E7FF);
  static const Color primaryContainerDark = Color(0xFF312E81);

  // ---- Semantic ---------------------------------------------------------
  static const Color success = Color(0xFF10B981); // emerald 500
  static const Color warning = Color(0xFFF59E0B); // amber 500
  static const Color danger = Color(0xFFEF4444); // red 500
  static const Color info = Color(0xFF0EA5E9); // sky 500

  // ---- Light theme ------------------------------------------------------
  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F2F7);
  static const Color lightOutline = Color(0xFFE5E7EB);
  static const Color lightText = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);

  // ---- Dark theme -------------------------------------------------------
  static const Color darkBackground = Color(0xFF0E1116);
  static const Color darkSurface = Color(0xFF171B22);
  static const Color darkSurfaceVariant = Color(0xFF1F242E);
  static const Color darkOutline = Color(0xFF2A2F3A);
  static const Color darkText = Color(0xFFF9FAFB);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);

  /// Match-score ring colours, by score band. The score is clamped to
  /// 0–100 first so an out-of-range value can never pick the wrong band.
  static Color matchColor(int score) {
    final clamped = score.clamp(0, 100);
    if (clamped >= 80) return success;
    if (clamped >= 60) return warning;
    return danger;
  }

  /// Application-status chip colours, keyed on the enum so every status
  /// — including Discovered and Matched — has a colour by construction.
  static Color statusColor(ApplicationStatus status) {
    return switch (status) {
      ApplicationStatus.discovered => info,
      ApplicationStatus.matched => const Color(0xFF8B5CF6),
      ApplicationStatus.offer => success,
      ApplicationStatus.interview || ApplicationStatus.assessment => info,
      ApplicationStatus.applied || ApplicationStatus.readyToApply =>
        primaryLight,
      ApplicationStatus.rejected || ApplicationStatus.withdrawn => danger,
    };
  }
}

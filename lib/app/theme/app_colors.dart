import 'package:material_ui/material_ui.dart';

/// Shared design-system color tokens from PRD Section 7.2.
///
/// Member 2 (UI/UX) may refine or extend these tokens while keeping existing
/// symbol names intact.
abstract final class AppColors {
  static const Color primary = Color(0xFF2563EB);
  static const Color darkText = Color(0xFF0F172A);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color darkBorder = Color(0xFF334155);
  static const Color lightSubtleSurface = Color(0xFFF1F5F9);
  static const Color darkSubtleSurface = Color(0xFF273549);
  static const Color darkSecondaryText = Color(0xFF94A3B8);

  /// Returns a soft background tint for badges and status banners.
  static Color softTint(Color color, {bool isDark = false}) {
    return color.withValues(alpha: isDark ? 0.18 : 0.10);
  }

  /// Parses `#RRGGBB` or `#AARRGGBB` safely, falling back to [primary].
  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return primary;
  }
}

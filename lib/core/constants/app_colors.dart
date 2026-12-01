import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Identitas Visual PayoCatet (Tema Kuning Emas & Charcoal Dark)
  static const Color goldenYellow = Color(0xFFF5B800);
  static const Color goldenYellowDeep = Color(0xFFE0A400);
  static const Color charcoalDark = Color(0xFF18181B);
  static const Color charcoalCard = Color(0xFF202024);
  static const Color softCream = Color(0xFFFEF3C7);
  static const Color warmBackground = Color(0xFFFAF8F5);
  static const Color darkBackground = Color(0xFF121215);
  static const Color darkSurface = Color(0xFF1E1E24);
  static const Color cardBorderLight = Color(0xFFECE7DD);
  static const Color mutedText = Color(0xFF71717A);

  // Warna Semantik Keuangan
  static const Color brandSeed = goldenYellow;
  static const Color income = Color(0xFF10B981);
  static const Color expense = Color(0xFFEF4444);
  static const Color budgetSafe = goldenYellow;
  static const Color budgetWarning = Color(0xFFF97316);
  static const Color budgetDanger = Color(0xFFEF4444);

  static const List<String> categoryPaletteHex = [
    '#EF4444', // Coral Red
    '#F97316', // Orange
    '#F5B800', // Golden Yellow
    '#84CC16', // Lime
    '#10B981', // Emerald
    '#14B8A6', // Teal
    '#0EA5E9', // Sky
    '#3B82F6', // Blue
    '#4F46E5', // Indigo
    '#8B5CF6', // Violet
    '#EC4899', // Pink
    '#64748B', // Slate
  ];

  static Color fromHex(String hex) {
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) {
        return Color(value);
      }
    }
    if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) {
        return Color(value);
      }
    }
    return const Color(0xFF64748B);
  }

  static Color budgetProgressColor(double ratio) {
    if (ratio >= 1.0) return budgetDanger;
    if (ratio >= 0.75) return budgetWarning;
    return budgetSafe;
  }
}

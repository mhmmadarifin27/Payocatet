import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  static const Color brandSeed = Color(0xFF0F766E); // Modern Emerald-Teal
  static const Color income = Color(0xFF10B981);
  static const Color expense = Color(0xFFEF4444);
  static const Color budgetSafe = Color(0xFF10B981);
  static const Color budgetWarning = Color(0xFFF59E0B);
  static const Color budgetDanger = Color(0xFFEF4444);

  static const List<String> categoryPaletteHex = [
    '#EF4444', // Coral Red
    '#F97316', // Orange
    '#F59E0B', // Amber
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

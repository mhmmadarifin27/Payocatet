import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Definisi palet warna tema PayoCatet (6 tema sesuai swatch referensi).
class AppThemePalette {
  const AppThemePalette({
    required this.id,
    required this.name,
    required this.hexLabel,
    required this.primary,
    required this.deep,
    required this.soft,
    required this.onPrimary,
    required this.darkAccent,
    required this.shades,
  });

  final String id;
  final String name;
  final String hexLabel;
  final Color primary;
  final Color deep;
  final Color soft;
  final Color onPrimary;
  final Color darkAccent;
  final List<Color> shades;

  static const AppThemePalette coralRed = AppThemePalette(
    id: 'coral',
    name: 'Merah Koral',
    hexLabel: 'E24543',
    primary: Color(0xFFE24543),
    deep: Color(0xFFB82B29),
    soft: Color(0xFFFDE8E8),
    onPrimary: Colors.white,
    darkAccent: Color(0xFFF37D7B),
    shades: [
      Color(0xFFE24543),
      Color(0xFFEC7270),
      Color(0xFFF39B9A),
      Color(0xFFF9C4C3),
      Color(0xFFFDE8E8),
    ],
  );

  static const AppThemePalette goldenYellow = AppThemePalette(
    id: 'gold',
    name: 'Kuning Emas',
    hexLabel: 'F8BB31',
    primary: Color(0xFFF8BB31),
    deep: Color(0xFFD6980A),
    soft: Color(0xFFFFF4CC),
    onPrimary: AppColors.charcoalDark,
    darkAccent: Color(0xFFF8BB31),
    shades: [
      Color(0xFFF8BB31),
      Color(0xFFFAD068),
      Color(0xFFFCE099),
      Color(0xFFFDEEC4),
      Color(0xFFFFF7E0),
    ],
  );

  static const AppThemePalette royalPurple = AppThemePalette(
    id: 'purple',
    name: 'Ungu Royal',
    hexLabel: '604F8C',
    primary: Color(0xFF604F8C),
    deep: Color(0xFF47376E),
    soft: Color(0xFFEEEBF7),
    onPrimary: Colors.white,
    darkAccent: Color(0xFFB4A3E5),
    shades: [
      Color(0xFF604F8C),
      Color(0xFF8172A8),
      Color(0xFFA396C3),
      Color(0xFFC5BCDB),
      Color(0xFFE9E5F3),
    ],
  );

  static const AppThemePalette sakuraPink = AppThemePalette(
    id: 'pink',
    name: 'Pink Sakura',
    hexLabel: 'FFA5BE',
    primary: Color(0xFFFFA5BE),
    deep: Color(0xFFD95B82),
    soft: Color(0xFFFFEDF2),
    onPrimary: AppColors.charcoalDark,
    darkAccent: Color(0xFFFFB5C9),
    shades: [
      Color(0xFFFFA5BE),
      Color(0xFFFFBDCE),
      Color(0xFFFFD3DF),
      Color(0xFFFFE6EE),
      Color(0xFFFFF4F7),
    ],
  );

  static const AppThemePalette emeraldGreen = AppThemePalette(
    id: 'green',
    name: 'Hijau Zamrud',
    hexLabel: '3E835A',
    primary: Color(0xFF3E835A),
    deep: Color(0xFF2A6140),
    soft: Color(0xFFE6F3EB),
    onPrimary: Colors.white,
    darkAccent: Color(0xFF6EC490),
    shades: [
      Color(0xFF3E835A),
      Color(0xFF629E7A),
      Color(0xFF89B99C),
      Color(0xFFB4D4C0),
      Color(0xFFE1EFE6),
    ],
  );

  static const AppThemePalette sageTeal = AppThemePalette(
    id: 'sage',
    name: 'Teal Sage',
    hexLabel: '86B1B1',
    primary: Color(0xFF86B1B1),
    deep: Color(0xFF4F7D7D),
    soft: Color(0xFFECF5F5),
    onPrimary: AppColors.charcoalDark,
    darkAccent: Color(0xFFA0CCCC),
    shades: [
      Color(0xFF86B1B1),
      Color(0xFFA0C3C3),
      Color(0xFFBAD5D5),
      Color(0xFFD4E6E6),
      Color(0xFFECF4F4),
    ],
  );

  static const List<AppThemePalette> all = [
    coralRed,
    goldenYellow,
    royalPurple,
    sakuraPink,
    emeraldGreen,
    sageTeal,
  ];

  static const AppThemePalette defaultPalette = goldenYellow;

  static AppThemePalette byId(String? id) {
    if (id == null) return defaultPalette;
    for (final palette in all) {
      if (palette.id == id) return palette;
    }
    return defaultPalette;
  }
}

/// ThemeExtension agar seluruh layar otomatis mengikuti palet warna aktif
/// dengan transisi mulus (`lerp`) saat pengguna mengganti warna tema.
class AppAccentTheme extends ThemeExtension<AppAccentTheme> {
  const AppAccentTheme({
    required this.primary,
    required this.deep,
    required this.soft,
    required this.onPrimary,
    required this.darkAccent,
  });

  factory AppAccentTheme.fromPalette(AppThemePalette palette) {
    return AppAccentTheme(
      primary: palette.primary,
      deep: palette.deep,
      soft: palette.soft,
      onPrimary: palette.onPrimary,
      darkAccent: palette.darkAccent,
    );
  }

  static final AppAccentTheme fallback =
      AppAccentTheme.fromPalette(AppThemePalette.defaultPalette);

  final Color primary;
  final Color deep;
  final Color soft;
  final Color onPrimary;
  final Color darkAccent;

  bool get isLightForeground => onPrimary.computeLuminance() > 0.5;

  Color get onPrimaryMuted => onPrimary.withValues(alpha: 0.78);

  Color get headerChipBg => isLightForeground
      ? Colors.black.withValues(alpha: 0.18)
      : AppColors.charcoalDark.withValues(alpha: 0.11);

  Color get headerActionBg => isLightForeground
      ? Colors.white.withValues(alpha: 0.16)
      : Colors.white.withValues(alpha: 0.22);

  Color get headerActionBorder => isLightForeground
      ? Colors.white.withValues(alpha: 0.72)
      : AppColors.charcoalDark.withValues(alpha: 0.8);

  /// Warna aksen yang kontras di Mode Gelap maupun Mode Terang.
  Color adaptiveAccent(bool isDark) => isDark ? darkAccent : deep;

  /// Warna aksen untuk latar/badge yang tetap jelas di Mode Gelap.
  Color adaptiveSolid(bool isDark) => isDark ? darkAccent : primary;

  /// Warna aksen untuk teks aktif di permukaan terang/gelap.
  Color adaptiveLabel(bool isDark) => isDark ? darkAccent : deep;

  /// Warna teks/ikon putih kontras di atas warna `deep` tema aktif.
  Color get onDeep => Colors.white;

  /// Warna tombol aktif (pill/toggle/chip) yang kontras di Mode Terang & Gelap.
  Color activePillBg(bool isDark) => isDark ? darkAccent : primary;

  /// Warna teks/ikon di atas `activePillBg`.
  Color activePillFg(bool isDark) =>
      isDark ? AppColors.charcoalDark : onPrimary;

  /// Warna teks/ikon terang yang ditaruh di atas latar gelap (`charcoalDark`).
  Color get onCharcoal => darkAccent;

  @override
  AppAccentTheme copyWith({
    Color? primary,
    Color? deep,
    Color? soft,
    Color? onPrimary,
    Color? darkAccent,
  }) {
    return AppAccentTheme(
      primary: primary ?? this.primary,
      deep: deep ?? this.deep,
      soft: soft ?? this.soft,
      onPrimary: onPrimary ?? this.onPrimary,
      darkAccent: darkAccent ?? this.darkAccent,
    );
  }

  @override
  AppAccentTheme lerp(ThemeExtension<AppAccentTheme>? other, double t) {
    if (other is! AppAccentTheme) return this;
    return AppAccentTheme(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      deep: Color.lerp(deep, other.deep, t) ?? deep,
      soft: Color.lerp(soft, other.soft, t) ?? soft,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      darkAccent: Color.lerp(darkAccent, other.darkAccent, t) ?? darkAccent,
    );
  }
}

extension AppAccentContext on BuildContext {
  AppAccentTheme get accent =>
      Theme.of(this).extension<AppAccentTheme>() ?? AppAccentTheme.fallback;
}

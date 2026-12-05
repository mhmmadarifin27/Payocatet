import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';

/// Logo maskot elang ber-Tanjak Palembang milik PayoCatet.
class PayoCatetLogo extends StatelessWidget {
  const PayoCatetLogo({
    super.key,
    this.size = 86,
    this.borderRadius = 22,
    this.showShadow = true,
  });

  final double size;
  final double borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: accent.primary,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: accent.primary.withValues(alpha: 0.38),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/payocatet_logo.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.edit_note_rounded,
          size: size * 0.58,
          color: accent.onPrimary,
        ),
      ),
    );
  }
}

/// Tipografi dua warna: "Payo" (Charcoal) + "Catet" (Golden Yellow).
class PayoCatetWordmark extends StatelessWidget {
  const PayoCatetWordmark({
    super.key,
    this.fontSize = 30,
  });

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;
    final payoColor = isDark ? Colors.white : AppColors.charcoalDark;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: 'Payo',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              color: payoColor,
            ),
          ),
          TextSpan(
            text: 'Catet',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              color: accent.adaptiveSolid(isDark),
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Pemilih bulan berbentuk pil (< Des 2026 >) yang mengikuti warna tema aktif.
class DarkMonthPill extends StatelessWidget {
  const DarkMonthPill({
    super.key,
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
    this.outlinedInDark = false,
    this.onColoredHeader = false,
  });

  final DateTime selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool outlinedInDark;
  final bool onColoredHeader;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;

    final Color bgColor;
    final Color fgColor;
    final Border? border;

    if (onColoredHeader) {
      bgColor = accent.isLightForeground
          ? Colors.black.withValues(alpha: 0.22)
          : Colors.white.withValues(alpha: 0.36);
      fgColor = accent.onPrimary;
      border = Border.all(color: accent.onPrimary.withValues(alpha: 0.26));
    } else if (isDark) {
      bgColor = Color.lerp(AppColors.darkSurface, accent.primary, 0.34)!;
      fgColor = Colors.white;
      border = Border.all(
        color: accent.darkAccent.withValues(alpha: outlinedInDark ? 0.45 : 0.30),
      );
    } else {
      bgColor = accent.primary;
      fgColor = accent.onPrimary;
      border = null;
    }

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPrevious,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: fgColor,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              Formatters.monthShortYearId(selectedMonth),
              style: TextStyle(
                color: fgColor,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onNext,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

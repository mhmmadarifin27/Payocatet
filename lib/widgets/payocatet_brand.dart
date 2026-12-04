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

/// Pemilih bulan berbentuk pil Charcoal Dark (< Des 2026 >) sesuai panduan UI.
class DarkMonthPill extends StatelessWidget {
  const DarkMonthPill({
    super.key,
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
    this.outlinedInDark = false,
  });

  final DateTime selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool outlinedInDark;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.charcoalDark,
        borderRadius: BorderRadius.circular(999),
        border: outlinedInDark && isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.14))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onPrevious,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              Formatters.monthShortYearId(selectedMonth),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onNext,
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

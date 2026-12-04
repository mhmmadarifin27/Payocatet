import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../core/constants/app_theme_palette.dart';

/// Badge ilustrasi kategori bergaya flat-line penuh warna dengan garis tepi
/// gelap (#18181B) yang serasi dengan maskot Burung Sriwijaya PayoCatet.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    required this.color,
    this.size = 48,
    this.borderRadius,
    this.isCircular = true,
    this.muted = false,
    this.showShadow = false,
  });

  final String iconKey;
  final Color color;
  final double size;
  final double? borderRadius;
  final bool isCircular;
  final bool muted;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emoji = AppIcons.extractEmoji(iconKey);
    final hasIllustration =
        emoji == null && _IllustratedCategoryPainter.supports(iconKey);

    // Latar pastel lembut agar garis tepi gelap (#18181B) selalu tajam di mode terang maupun gelap.
    final Color backdropColor;
    if (muted) {
      backdropColor = isDark
          ? const Color(0xFF2A2A32)
          : color.withValues(alpha: 0.10);
    } else if (isDark) {
      backdropColor = Color.alphaBlend(
        color.withValues(alpha: 0.18),
        const Color(0xFFF3EFE6),
      );
    } else {
      backdropColor = Color.alphaBlend(
        color.withValues(alpha: 0.13),
        Colors.white,
      );
    }

    final radius = borderRadius ?? (size * 0.34);

    return Opacity(
      opacity: muted ? 0.58 : 1.0,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backdropColor,
          shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isCircular ? null : BorderRadius.circular(radius),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.25 : 0.18),
            width: 1.0,
          ),
          boxShadow: showShadow
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.20),
                    blurRadius: size * 0.22,
                    offset: Offset(0, size * 0.08),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: emoji != null
            ? Text(
                emoji,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size * 0.54,
                  height: 1.05,
                ),
              )
            : hasIllustration
                ? RepaintBoundary(
                    child: SizedBox(
                      width: size * 0.84,
                      height: size * 0.84,
                      child: CustomPaint(
                        isComplex: true,
                        willChange: false,
                        painter: _IllustratedCategoryPainter(
                          iconKey: iconKey,
                          accentColor: color,
                        ),
                      ),
                    ),
                  )
                : _FallbackOutlinedIcon(
                    iconKey: iconKey,
                    color: color,
                    size: size * 0.52,
                  ),
      ),
    );
  }
}

/// Badge ilustrasi khusus tombol "Lihat Semua" (grid 4 kotak warna-warni bergaris tepi gelap).
class SeeAllCategoryBadge extends StatelessWidget {
  const SeeAllCategoryBadge({
    super.key,
    this.size = 48,
    this.isCircular = true,
    this.borderRadius,
  });

  final double size;
  final bool isCircular;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;
    final bgColor = isDark ? accent.soft.withValues(alpha: 0.92) : accent.soft;
    final radius = borderRadius ?? (size * 0.32);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircular ? null : BorderRadius.circular(radius),
        border: Border.all(
          color: accent.primary.withValues(alpha: 0.45),
          width: 1.1,
        ),
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 0.68,
        height: size * 0.68,
        child: CustomPaint(
          painter: _SeeAllIllustratedPainter(),
        ),
      ),
    );
  }
}

class _FallbackOutlinedIcon extends StatelessWidget {
  const _FallbackOutlinedIcon({
    required this.iconKey,
    required this.color,
    required this.size,
  });

  final String iconKey;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final iconData = AppIcons.resolve(iconKey);
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0.9, 1.0),
          child: Icon(
            iconData,
            size: size,
            color: AppColors.charcoalDark.withValues(alpha: 0.22),
          ),
        ),
        Icon(
          iconData,
          size: size,
          color: color,
        ),
      ],
    );
  }
}

class _SeeAllIllustratedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 32.0;
    final stroke = Paint()
      ..color = AppColors.charcoalDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65 * s
      ..strokeJoin = StrokeJoin.round;

    void drawTile(double x, double y, Color fill, {bool circle = false}) {
      final fillPaint = Paint()..color = fill;
      if (circle) {
        final c = Offset((x + 5.2) * s, (y + 5.2) * s);
        canvas.drawCircle(c, 5.2 * s, fillPaint);
        canvas.drawCircle(c, 5.2 * s, stroke);
      } else {
        final rr = RRect.fromRectAndRadius(
          Rect.fromLTWH(x * s, y * s, 10.4 * s, 10.4 * s),
          Radius.circular(3.0 * s),
        );
        canvas.drawRRect(rr, fillPaint);
        canvas.drawRRect(rr, stroke);
      }
    }

    drawTile(4.2, 4.2, const Color(0xFFFF6B6B)); // Coral Red
    drawTile(17.4, 4.2, const Color(0xFF38BDF8)); // Sky Blue
    drawTile(4.2, 17.4, const Color(0xFF34D399)); // Emerald
    drawTile(17.4, 17.4, const Color(0xFFFACC15), circle: true); // Golden Yellow
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Menggambar ilustrasi vektor warna-warni bergaris tepi gelap (#18181B)
/// di atas kanvas virtual 32x32 agar tetap tajam di semua ukuran layar.
class _IllustratedCategoryPainter extends CustomPainter {
  const _IllustratedCategoryPainter({
    required this.iconKey,
    required this.accentColor,
  });

  final String iconKey;
  final Color accentColor;

  static const Set<String> _supportedKeys = {
    'restaurant',
    'local_cafe',
    'directions_car',
    'shopping_bag',
    'receipt_long',
    'movie',
    'medical_services',
    'payments',
    'work',
    'card_giftcard',
    'savings',
    'more_horiz',
  };

  static bool supports(String key) => _supportedKeys.contains(key);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 32.0;
    canvas.save();
    canvas.translate(
      (size.width - 32.0 * s) / 2.0,
      (size.height - 32.0 * s) / 2.0,
    );

    final ink = Paint()
      ..color = AppColors.charcoalDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinInk = Paint()
      ..color = AppColors.charcoalDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (iconKey) {
      case 'restaurant':
        _paintFoodAndDrink(canvas, s, ink, thinInk);
      case 'local_cafe':
        _paintCoffeeAndSnack(canvas, s, ink, thinInk);
      case 'directions_car':
        _paintTransportCar(canvas, s, ink, thinInk);
      case 'shopping_bag':
        _paintShoppingGrocery(canvas, s, ink, thinInk);
      case 'receipt_long':
        _paintBillsAndReceipt(canvas, s, ink, thinInk);
      case 'movie':
        _paintEntertainment(canvas, s, ink, thinInk);
      case 'medical_services':
        _paintHealthMedical(canvas, s, ink, thinInk);
      case 'payments':
        _paintSalaryAndCoins(canvas, s, ink, thinInk);
      case 'work':
        _paintFreelanceBriefcase(canvas, s, ink, thinInk);
      case 'card_giftcard':
        _paintGiftBox(canvas, s, ink, thinInk);
      case 'savings':
        _paintSavingsJar(canvas, s, ink, thinInk);
      case 'more_horiz':
        _paintMoreShapes(canvas, s, ink);
    }

    canvas.restore();
  }

  Paint _fill(int hex) => Paint()
    ..color = Color(hex)
    ..style = PaintingStyle.fill;

  // 1. Makan & Minum: mangkuk mi oranye + sumpit + gelas minuman sedotan (gaya referensi 01)
  void _paintFoodAndDrink(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Sedotan bengkok merah pada gelas kanan
    final straw = Path()
      ..moveTo(22.8 * s, 9.6 * s)
      ..lineTo(24.0 * s, 5.2 * s)
      ..lineTo(26.8 * s, 4.4 * s);
    canvas.drawPath(
      straw,
      Paint()
        ..color = const Color(0xFFEF4444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Gelas minuman kanan (kuning amber & tutup putih)
    final cup = Path()
      ..moveTo(18.6 * s, 11.2 * s)
      ..lineTo(26.6 * s, 11.2 * s)
      ..lineTo(25.4 * s, 23.8 * s)
      ..lineTo(19.8 * s, 23.8 * s)
      ..close();
    canvas.drawPath(cup, _fill(0xFFFBBF24));
    canvas.drawPath(cup, ink);

    final cupBand = Path()
      ..moveTo(19.1 * s, 15.2 * s)
      ..lineTo(26.1 * s, 15.2 * s)
      ..lineTo(25.7 * s, 19.6 * s)
      ..lineTo(19.5 * s, 19.6 * s)
      ..close();
    canvas.drawPath(cupBand, _fill(0xFFFFFBEB));
    canvas.drawPath(cupBand, thinInk);

    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(17.8 * s, 9.4 * s, 9.6 * s, 2.2 * s),
      Radius.circular(1.1 * s),
    );
    canvas.drawRRect(lid, _fill(0xFFFFFFFF));
    canvas.drawRRect(lid, ink);

    // Sumpit kayu miring di atas mangkuk kiri
    final chopstickPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(11.4 * s, 14.5 * s), Offset(18.0 * s, 6.2 * s), chopstickPaint);
    canvas.drawLine(Offset(13.6 * s, 15.0 * s), Offset(20.0 * s, 8.2 * s), chopstickPaint);

    // Garis uap hangat kecil
    canvas.drawLine(Offset(7.2 * s, 8.4 * s), Offset(7.2 * s, 10.8 * s), thinInk);
    canvas.drawLine(Offset(9.8 * s, 7.6 * s), Offset(9.8 * s, 10.2 * s), thinInk);

    // Mi/nasi menggunung di atas mangkuk
    final mound = Rect.fromLTWH(5.8 * s, 12.6 * s, 12.4 * s, 7.2 * s);
    canvas.drawArc(mound, math.pi, math.pi, true, _fill(0xFFFEF08A));
    canvas.drawArc(mound, math.pi, math.pi, false, ink);

    // Hiasan sayur hijau kecil di atas mi
    canvas.drawCircle(Offset(10.0 * s, 14.6 * s), 1.3 * s, _fill(0xFF10B981));
    canvas.drawCircle(Offset(13.4 * s, 14.4 * s), 1.1 * s, _fill(0xFFEF4444));

    // Mangkuk oranye-merah utama di depan kiri
    final bowl = Path()
      ..moveTo(4.2 * s, 16.2 * s)
      ..lineTo(20.0 * s, 16.2 * s)
      ..cubicTo(19.6 * s, 23.0 * s, 16.2 * s, 25.4 * s, 12.1 * s, 25.4 * s)
      ..cubicTo(8.0 * s, 25.4 * s, 4.6 * s, 23.0 * s, 4.2 * s, 16.2 * s)
      ..close();
    canvas.drawPath(bowl, _fill(0xFFF97316));
    canvas.drawPath(bowl, ink);

    // Garis aksen kuning pada badan mangkuk
    canvas.drawLine(Offset(6.4 * s, 19.4 * s), Offset(17.8 * s, 19.4 * s), thinInk);

    // Kaki mangkuk
    final foot = RRect.fromRectAndRadius(
      Rect.fromLTWH(8.6 * s, 25.0 * s, 7.0 * s, 2.2 * s),
      Radius.circular(1.0 * s),
    );
    canvas.drawRRect(foot, _fill(0xFFEA580C));
    canvas.drawRRect(foot, ink);
  }

  // 2. Ngopi & Jajan: gelas kopi takeaway + donat pink manis
  void _paintCoffeeAndSnack(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Uap kopi halus
    final steam = Path()
      ..moveTo(10.8 * s, 7.4 * s)
      ..quadraticBezierTo(9.8 * s, 5.8 * s, 11.2 * s, 4.2 * s);
    final steam2 = Path()
      ..moveTo(14.4 * s, 7.4 * s)
      ..quadraticBezierTo(13.4 * s, 5.8 * s, 14.8 * s, 4.2 * s);
    canvas.drawPath(steam, thinInk);
    canvas.drawPath(steam2, thinInk);

    // Gelas kopi kiri
    final cup = Path()
      ..moveTo(6.6 * s, 11.8 * s)
      ..lineTo(18.6 * s, 11.8 * s)
      ..lineTo(17.0 * s, 26.2 * s)
      ..lineTo(8.2 * s, 26.2 * s)
      ..close();
    canvas.drawPath(cup, _fill(0xFFFFFBEB));
    canvas.drawPath(cup, ink);

    // Sleeve kopi warna cokelat-amber
    final sleeve = Path()
      ..moveTo(7.1 * s, 15.6 * s)
      ..lineTo(18.1 * s, 15.6 * s)
      ..lineTo(17.5 * s, 21.8 * s)
      ..lineTo(7.7 * s, 21.8 * s)
      ..close();
    canvas.drawPath(sleeve, _fill(0xFFF59E0B));
    canvas.drawPath(sleeve, ink);

    // Tutup kopi atas
    final lidBase = RRect.fromRectAndRadius(
      Rect.fromLTWH(5.6 * s, 10.0 * s, 14.0 * s, 2.3 * s),
      Radius.circular(1.1 * s),
    );
    canvas.drawRRect(lidBase, _fill(0xFF78350F));
    canvas.drawRRect(lidBase, ink);
    final lidTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(7.8 * s, 8.2 * s, 9.6 * s, 2.0 * s),
      Radius.circular(1.0 * s),
    );
    canvas.drawRRect(lidTop, _fill(0xFF92400E));
    canvas.drawRRect(lidTop, ink);

    // Emblem lingkaran kecil pada sleeve
    canvas.drawCircle(Offset(12.6 * s, 18.7 * s), 1.9 * s, _fill(0xFFFFFBEB));
    canvas.drawCircle(Offset(12.6 * s, 18.7 * s), 1.9 * s, thinInk);

    // Donat jajan manis di kanan bawah
    final donutCenter = Offset(22.2 * s, 21.8 * s);
    canvas.drawCircle(donutCenter, 5.4 * s, _fill(0xFFFBBF24));
    canvas.drawArc(
      Rect.fromCircle(center: donutCenter, radius: 5.2 * s),
      math.pi,
      math.pi * 1.15,
      true,
      _fill(0xFFF472B6),
    );
    canvas.drawCircle(donutCenter, 5.4 * s, ink);
    canvas.drawCircle(donutCenter, 1.9 * s, _fill(0xFFFFFBEB));
    canvas.drawCircle(donutCenter, 1.9 * s, thinInk);
  }

  // 3. Transportasi: mobil kota biru cerah + lampu emas + roda gelap
  void _paintTransportCar(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Garis jalan kecil di bawah
    canvas.drawLine(Offset(4.5 * s, 26.2 * s), Offset(27.5 * s, 26.2 * s), thinInk);

    // Roda kiri & kanan
    final wheelL = RRect.fromRectAndRadius(
      Rect.fromLTWH(6.0 * s, 20.6 * s, 4.6 * s, 5.0 * s),
      Radius.circular(1.8 * s),
    );
    final wheelR = RRect.fromRectAndRadius(
      Rect.fromLTWH(21.4 * s, 20.6 * s, 4.6 * s, 5.0 * s),
      Radius.circular(1.8 * s),
    );
    canvas.drawRRect(wheelL, _fill(0xFF3F3F46));
    canvas.drawRRect(wheelL, ink);
    canvas.drawRRect(wheelR, _fill(0xFF3F3F46));
    canvas.drawRRect(wheelR, ink);

    // Kabin atas mobil biru muda
    final cabin = Path()
      ..moveTo(7.4 * s, 14.8 * s)
      ..lineTo(9.8 * s, 8.2 * s)
      ..quadraticBezierTo(10.5 * s, 6.8 * s, 12.2 * s, 6.8 * s)
      ..lineTo(19.8 * s, 6.8 * s)
      ..quadraticBezierTo(21.5 * s, 6.8 * s, 22.2 * s, 8.2 * s)
      ..lineTo(24.6 * s, 14.8 * s)
      ..close();
    canvas.drawPath(cabin, _fill(0xFF3B82F6));
    canvas.drawPath(cabin, ink);

    // Kaca depan mobil berwarna biru langit cerah
    final glass = Path()
      ..moveTo(9.6 * s, 14.2 * s)
      ..lineTo(11.1 * s, 9.2 * s)
      ..lineTo(20.9 * s, 9.2 * s)
      ..lineTo(22.4 * s, 14.2 * s)
      ..close();
    canvas.drawPath(glass, _fill(0xFFBAE6FD));
    canvas.drawPath(glass, thinInk);

    // Badan mobil utama
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.4 * s, 14.2 * s, 23.2 * s, 8.4 * s),
      Radius.circular(3.6 * s),
    );
    canvas.drawRRect(body, _fill(0xFF60A5FA));
    canvas.drawRRect(body, ink);

    // Lampu depan kuning emas menyala
    canvas.drawCircle(Offset(8.6 * s, 18.4 * s), 2.1 * s, _fill(0xFFFACC15));
    canvas.drawCircle(Offset(8.6 * s, 18.4 * s), 2.1 * s, thinInk);
    canvas.drawCircle(Offset(23.4 * s, 18.4 * s), 2.1 * s, _fill(0xFFFACC15));
    canvas.drawCircle(Offset(23.4 * s, 18.4 * s), 2.1 * s, thinInk);

    // Grill depan
    final grill = RRect.fromRectAndRadius(
      Rect.fromLTWH(12.6 * s, 17.4 * s, 6.8 * s, 2.2 * s),
      Radius.circular(1.0 * s),
    );
    canvas.drawRRect(grill, _fill(0xFFE0F2FE));
    canvas.drawRRect(grill, thinInk);
  }

  // 4. Belanja: kantong belanja isi produk harian (terinspirasi referensi 06)
  void _paintShoppingGrocery(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Roti panjang / baguette di kiri belakang
    canvas.save();
    canvas.translate(10.5 * s, 11.2 * s);
    canvas.rotate(-0.28);
    final bread = RRect.fromRectAndRadius(
      Rect.fromLTWH(-2.4 * s, -6.2 * s, 4.8 * s, 10.0 * s),
      Radius.circular(2.4 * s),
    );
    canvas.drawRRect(bread, _fill(0xFFF59E0B));
    canvas.drawRRect(bread, ink);
    canvas.restore();

    // Sayur daun hijau di tengah belakang
    canvas.drawCircle(Offset(16.6 * s, 10.6 * s), 4.0 * s, _fill(0xFF22C55E));
    canvas.drawCircle(Offset(16.6 * s, 10.6 * s), 4.0 * s, ink);

    // Karton susu biru-putih di kanan belakang
    final milk = RRect.fromRectAndRadius(
      Rect.fromLTWH(19.6 * s, 7.6 * s, 5.4 * s, 7.6 * s),
      Radius.circular(1.2 * s),
    );
    canvas.drawRRect(milk, _fill(0xFF38BDF8));
    canvas.drawRRect(milk, ink);

    // Kantong belanja utama pink/coral hangat
    final bag = Path()
      ..moveTo(7.4 * s, 12.8 * s)
      ..lineTo(25.4 * s, 12.8 * s)
      ..lineTo(24.0 * s, 26.2 * s)
      ..quadraticBezierTo(23.8 * s, 27.4 * s, 22.4 * s, 27.4 * s)
      ..lineTo(10.4 * s, 27.4 * s)
      ..quadraticBezierTo(9.0 * s, 27.4 * s, 8.8 * s, 26.2 * s)
      ..close();
    canvas.drawPath(bag, _fill(0xFFF472B6));
    canvas.drawPath(bag, ink);

    // Lencana centang kuning emas di depan kantong
    canvas.drawCircle(Offset(16.4 * s, 20.2 * s), 4.0 * s, _fill(0xFFFDE047));
    canvas.drawCircle(Offset(16.4 * s, 20.2 * s), 4.0 * s, thinInk);
    final check = Path()
      ..moveTo(14.5 * s, 20.2 * s)
      ..lineTo(15.9 * s, 21.6 * s)
      ..lineTo(18.5 * s, 18.8 * s);
    canvas.drawPath(check, ink);

    // Botol kecil merah di kiri depan
    final bottle = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.8 * s, 19.6 * s, 4.0 * s, 7.8 * s),
      Radius.circular(1.4 * s),
    );
    canvas.drawRRect(bottle, _fill(0xFFEF4444));
    canvas.drawRRect(bottle, ink);
  }

  // 5. Tagihan & Pulsa: struk putih-ungu bergerigi + lencana petir emas
  void _paintBillsAndReceipt(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Struk tagihan utama bergerigi di bawah
    final receipt = Path()
      ..moveTo(6.2 * s, 6.2 * s)
      ..quadraticBezierTo(6.2 * s, 4.4 * s, 8.2 * s, 4.4 * s)
      ..lineTo(20.6 * s, 4.4 * s)
      ..quadraticBezierTo(22.6 * s, 4.4 * s, 22.6 * s, 6.2 * s)
      ..lineTo(22.6 * s, 26.2 * s)
      ..lineTo(20.0 * s, 24.4 * s)
      ..lineTo(17.4 * s, 26.2 * s)
      ..lineTo(14.6 * s, 24.4 * s)
      ..lineTo(11.8 * s, 26.2 * s)
      ..lineTo(9.0 * s, 24.4 * s)
      ..lineTo(6.2 * s, 26.2 * s)
      ..close();
    canvas.drawPath(receipt, _fill(0xFFFFFFFF));
    canvas.drawPath(receipt, ink);

    // Pita header ungu di atas struk
    final header = RRect.fromRectAndRadius(
      Rect.fromLTWH(8.6 * s, 7.2 * s, 11.6 * s, 3.2 * s),
      Radius.circular(1.2 * s),
    );
    canvas.drawRRect(header, _fill(0xFFA78BFA));
    canvas.drawRRect(header, thinInk);

    // Garis rincian tagihan
    canvas.drawLine(Offset(9.0 * s, 13.6 * s), Offset(19.4 * s, 13.6 * s), thinInk);
    canvas.drawLine(Offset(9.0 * s, 17.0 * s), Offset(17.2 * s, 17.0 * s), thinInk);
    canvas.drawLine(Offset(9.0 * s, 20.4 * s), Offset(14.8 * s, 20.4 * s), thinInk);

    // Lencana bulat kuning emas + ikon petir di kanan bawah
    final badgeCenter = Offset(22.4 * s, 21.4 * s);
    canvas.drawCircle(badgeCenter, 5.2 * s, _fill(0xFFFACC15));
    canvas.drawCircle(badgeCenter, 5.2 * s, ink);

    final bolt = Path()
      ..moveTo(23.1 * s, 17.9 * s)
      ..lineTo(20.2 * s, 21.6 * s)
      ..lineTo(22.2 * s, 21.6 * s)
      ..lineTo(21.5 * s, 24.9 * s)
      ..lineTo(24.6 * s, 21.0 * s)
      ..lineTo(22.6 * s, 21.0 * s)
      ..close();
    canvas.drawPath(bolt, _fill(0xFFFFFFFF));
    canvas.drawPath(bolt, thinInk);
  }

  // 6. Hiburan: papan film clapperboard hijau-charcoal + bintang emas
  void _paintEntertainment(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Tutup clapperboard atas
    canvas.save();
    canvas.translate(5.0 * s, 11.4 * s);
    canvas.rotate(-0.14);
    final topBar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, -4.4 * s, 21.4 * s, 4.4 * s),
      Radius.circular(1.6 * s),
    );
    canvas.drawRRect(topBar, _fill(0xFF34D399));
    canvas.drawRRect(topBar, ink);
    canvas.drawLine(Offset(6.4 * s, -4.2 * s), Offset(4.8 * s, -0.2 * s), thinInk);
    canvas.drawLine(Offset(13.2 * s, -4.2 * s), Offset(11.6 * s, -0.2 * s), thinInk);
    canvas.restore();

    // Badan clapperboard
    final slate = RRect.fromRectAndRadius(
      Rect.fromLTWH(5.0 * s, 12.2 * s, 22.0 * s, 14.2 * s),
      Radius.circular(3.0 * s),
    );
    canvas.drawRRect(slate, _fill(0xFF10B981));
    canvas.drawRRect(slate, ink);

    // Tombol play kuning emas di tengah
    final play = Path()
      ..moveTo(13.4 * s, 15.8 * s)
      ..lineTo(20.4 * s, 19.3 * s)
      ..lineTo(13.4 * s, 22.8 * s)
      ..close();
    canvas.drawPath(play, _fill(0xFFFDE047));
    canvas.drawPath(play, ink);
  }

  // 6b. Kesehatan: kotak medis putih-teal + palang merah + kapsul & daun segar
  void _paintHealthMedical(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Daun herbal hijau di belakang kanan atas
    final leaf = Path()
      ..moveTo(18.6 * s, 13.8 * s)
      ..quadraticBezierTo(20.0 * s, 6.2 * s, 26.8 * s, 6.2 * s)
      ..quadraticBezierTo(26.6 * s, 13.4 * s, 19.6 * s, 14.8 * s)
      ..close();
    canvas.drawPath(leaf, _fill(0xFF34D399));
    canvas.drawPath(leaf, ink);
    canvas.drawLine(Offset(20.2 * s, 13.2 * s), Offset(24.6 * s, 8.6 * s), thinInk);

    // Gagang tas medis
    final handle = Path()
      ..moveTo(10.8 * s, 11.4 * s)
      ..lineTo(10.8 * s, 8.8 * s)
      ..quadraticBezierTo(10.8 * s, 7.4 * s, 12.2 * s, 7.4 * s)
      ..lineTo(16.8 * s, 7.4 * s)
      ..quadraticBezierTo(18.2 * s, 7.4 * s, 18.2 * s, 8.8 * s)
      ..lineTo(18.2 * s, 11.4 * s);
    canvas.drawPath(handle, ink);

    // Badan kotak P3K / medis putih-mint
    final kit = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.6 * s, 11.2 * s, 19.8 * s, 14.8 * s),
      Radius.circular(3.4 * s),
    );
    canvas.drawRRect(kit, _fill(0xFFFFFFFF));
    canvas.drawRRect(kit, ink);

    // Pita teal tipis di bawah kotak medis
    final strip = RRect.fromRectAndRadius(
      Rect.fromLTWH(5.2 * s, 21.8 * s, 18.6 * s, 3.6 * s),
      Radius.circular(1.6 * s),
    );
    canvas.drawRRect(strip, _fill(0xFFCCFBF1));

    // Simbol palang medis merah cerah di tengah kotak
    final crossV = RRect.fromRectAndRadius(
      Rect.fromLTWH(12.6 * s, 14.0 * s, 3.8 * s, 9.2 * s),
      Radius.circular(1.0 * s),
    );
    final crossH = RRect.fromRectAndRadius(
      Rect.fromLTWH(9.9 * s, 16.7 * s, 9.2 * s, 3.8 * s),
      Radius.circular(1.0 * s),
    );
    canvas.drawRRect(crossV, _fill(0xFFEF4444));
    canvas.drawRRect(crossH, _fill(0xFFEF4444));
    final crossOutline = Path()
      ..moveTo(12.6 * s, 14.0 * s)
      ..lineTo(16.4 * s, 14.0 * s)
      ..lineTo(16.4 * s, 16.7 * s)
      ..lineTo(19.1 * s, 16.7 * s)
      ..lineTo(19.1 * s, 20.5 * s)
      ..lineTo(16.4 * s, 20.5 * s)
      ..lineTo(16.4 * s, 23.2 * s)
      ..lineTo(12.6 * s, 23.2 * s)
      ..lineTo(12.6 * s, 20.5 * s)
      ..lineTo(9.9 * s, 20.5 * s)
      ..lineTo(9.9 * s, 16.7 * s)
      ..lineTo(12.6 * s, 16.7 * s)
      ..close();
    canvas.drawPath(crossOutline, thinInk);

    // Kapsul vitamin kuning-oranye kecil di pojok kanan bawah
    canvas.save();
    canvas.translate(23.8 * s, 22.8 * s);
    canvas.rotate(-0.55);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(-4.6 * s, -2.5 * s, 9.2 * s, 5.0 * s),
      Radius.circular(2.5 * s),
    );
    canvas.drawRRect(pill, _fill(0xFFFACC15));
    canvas.save();
    canvas.clipRRect(pill);
    canvas.drawRect(Rect.fromLTWH(0, -3.0 * s, 5.2 * s, 6.0 * s), _fill(0xFF14B8A6));
    canvas.restore();
    canvas.drawRRect(pill, ink);
    canvas.drawLine(Offset(0, -2.3 * s), Offset(0, 2.3 * s), thinInk);
    canvas.restore();
  }

  // 7. Gaji / Uang Saku: lembar uang hijau + tumpukan koin emas
  void _paintSalaryAndCoins(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Lembar uang belakang
    final backBill = RRect.fromRectAndRadius(
      Rect.fromLTWH(6.6 * s, 6.2 * s, 19.6 * s, 13.0 * s),
      Radius.circular(2.8 * s),
    );
    canvas.drawRRect(backBill, _fill(0xFF34D399));
    canvas.drawRRect(backBill, ink);

    // Lembar uang depan
    final frontBill = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.0 * s, 10.6 * s, 20.0 * s, 13.4 * s),
      Radius.circular(2.8 * s),
    );
    canvas.drawRRect(frontBill, _fill(0xFF10B981));
    canvas.drawRRect(frontBill, ink);

    // Oval terang tengah uang
    canvas.drawCircle(Offset(14.0 * s, 17.3 * s), 3.6 * s, _fill(0xFFD1FAE5));
    canvas.drawCircle(Offset(14.0 * s, 17.3 * s), 3.6 * s, thinInk);

    // Koin emas di kanan bawah
    final coinCenter = Offset(23.2 * s, 22.4 * s);
    canvas.drawCircle(coinCenter, 4.8 * s, _fill(0xFFFACC15));
    canvas.drawCircle(coinCenter, 4.8 * s, ink);
    canvas.drawCircle(coinCenter, 2.7 * s, _fill(0xFFFEF08A));
    canvas.drawCircle(coinCenter, 2.7 * s, thinInk);
  }

  // 8. Freelance / Usaha: tas kerja biru + pengait emas
  void _paintFreelanceBriefcase(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    final handle = Path()
      ..moveTo(11.6 * s, 10.8 * s)
      ..lineTo(11.6 * s, 7.6 * s)
      ..quadraticBezierTo(11.6 * s, 6.0 * s, 13.4 * s, 6.0 * s)
      ..lineTo(18.6 * s, 6.0 * s)
      ..quadraticBezierTo(20.4 * s, 6.0 * s, 20.4 * s, 7.6 * s)
      ..lineTo(20.4 * s, 10.8 * s);
    canvas.drawPath(handle, ink);

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.4 * s, 10.6 * s, 23.2 * s, 15.6 * s),
      Radius.circular(3.4 * s),
    );
    canvas.drawRRect(body, _fill(0xFF0EA5E9));
    canvas.drawRRect(body, ink);

    final flap = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.4 * s, 10.6 * s, 23.2 * s, 8.2 * s),
      Radius.circular(3.4 * s),
    );
    canvas.drawRRect(flap, _fill(0xFF38BDF8));
    canvas.drawRRect(flap, ink);

    final clasp = RRect.fromRectAndRadius(
      Rect.fromLTWH(13.4 * s, 16.4 * s, 5.2 * s, 4.4 * s),
      Radius.circular(1.3 * s),
    );
    canvas.drawRRect(clasp, _fill(0xFFFACC15));
    canvas.drawRRect(clasp, thinInk);
  }

  // 9. Bonus / Hadiah: kotak kado ungu-pink dengan pita emas
  void _paintGiftBox(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Pita kupu-kupu emas di atas
    final leftBow = Rect.fromLTWH(8.4 * s, 4.8 * s, 7.4 * s, 5.4 * s);
    final rightBow = Rect.fromLTWH(16.2 * s, 4.8 * s, 7.4 * s, 5.4 * s);
    canvas.drawOval(leftBow, _fill(0xFFFACC15));
    canvas.drawOval(leftBow, ink);
    canvas.drawOval(rightBow, _fill(0xFFFACC15));
    canvas.drawOval(rightBow, ink);

    // Badan kotak kado
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(6.4 * s, 14.8 * s, 19.2 * s, 11.8 * s),
      Radius.circular(2.6 * s),
    );
    canvas.drawRRect(box, _fill(0xFFA78BFA));
    canvas.drawRRect(box, ink);

    // Tutup kotak kado
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(4.8 * s, 10.2 * s, 22.4 * s, 5.0 * s),
      Radius.circular(2.0 * s),
    );
    canvas.drawRRect(lid, _fill(0xFF8B5CF6));
    canvas.drawRRect(lid, ink);

    // Pita vertikal emas
    final ribbon = RRect.fromRectAndRadius(
      Rect.fromLTWH(14.0 * s, 10.2 * s, 4.0 * s, 16.4 * s),
      Radius.circular(0.8 * s),
    );
    canvas.drawRRect(ribbon, _fill(0xFFFACC15));
    canvas.drawRRect(ribbon, thinInk);
  }

  // 10. Tabungan / Pemasukan Lainnya: toples celengan + koin emas jatuh
  void _paintSavingsJar(
    Canvas canvas,
    double s,
    Paint ink,
    Paint thinInk,
  ) {
    // Koin emas melayang masuk dari atas
    canvas.drawCircle(Offset(16.0 * s, 7.0 * s), 3.6 * s, _fill(0xFFFACC15));
    canvas.drawCircle(Offset(16.0 * s, 7.0 * s), 3.6 * s, ink);

    // Tutup toples
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(10.0 * s, 11.8 * s, 12.0 * s, 3.0 * s),
      Radius.circular(1.4 * s),
    );
    canvas.drawRRect(cap, _fill(0xFF94A3B8));
    canvas.drawRRect(cap, ink);

    // Badan toples tabungan kaca biru-mint
    final jar = RRect.fromRectAndRadius(
      Rect.fromLTWH(6.4 * s, 14.6 * s, 19.2 * s, 12.2 * s),
      Radius.circular(5.4 * s),
    );
    canvas.drawRRect(jar, _fill(0xFF67E8F9));
    canvas.drawRRect(jar, ink);

    // Tumpukan koin emas di dalam toples
    final pile = RRect.fromRectAndRadius(
      Rect.fromLTWH(9.2 * s, 21.2 * s, 13.6 * s, 4.0 * s),
      Radius.circular(2.0 * s),
    );
    canvas.drawRRect(pile, _fill(0xFFFACC15));
    canvas.drawRRect(pile, thinInk);
  }

  // 11. Lainnya: tiga bentuk geometris warna-warni bergaris tepi gelap
  void _paintMoreShapes(Canvas canvas, double s, Paint ink) {
    canvas.drawCircle(Offset(8.2 * s, 16.0 * s), 3.6 * s, _fill(0xFFF97316));
    canvas.drawCircle(Offset(8.2 * s, 16.0 * s), 3.6 * s, ink);

    canvas.drawCircle(Offset(16.0 * s, 16.0 * s), 4.0 * s, _fill(0xFFFACC15));
    canvas.drawCircle(Offset(16.0 * s, 16.0 * s), 4.0 * s, ink);

    canvas.drawCircle(Offset(23.8 * s, 16.0 * s), 3.6 * s, _fill(0xFF38BDF8));
    canvas.drawCircle(Offset(23.8 * s, 16.0 * s), 3.6 * s, ink);
  }

  @override
  bool shouldRepaint(covariant _IllustratedCategoryPainter oldDelegate) {
    return oldDelegate.iconKey != iconKey ||
        oldDelegate.accentColor != accentColor;
  }
}

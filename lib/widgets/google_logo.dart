import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Logo "G" Google 4 warna berbasis vektor (tanpa aset gambar eksternal).
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - strokeWidth) / 2,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Merah (atas)
    canvas.drawArc(
      rect,
      -math.pi * 0.8,
      math.pi * 0.62,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    // Kuning (kiri)
    canvas.drawArc(
      rect,
      math.pi * 0.82,
      math.pi * 0.38,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    // Hijau (bawah)
    canvas.drawArc(
      rect,
      math.pi * 0.22,
      math.pi * 0.62,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    // Biru (kanan)
    canvas.drawArc(
      rect,
      -math.pi * 0.04,
      math.pi * 0.28,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    // Garis horizontal biru di tengah kanan
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5,
        size.height * 0.5 - strokeWidth * 0.48,
        size.width * 0.48,
        strokeWidth * 0.96,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

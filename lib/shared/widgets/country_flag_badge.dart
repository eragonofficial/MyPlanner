import 'package:flutter/material.dart';

/// Convenience alias matching `CountryFlagWidget`.
typedef CountryFlagWidget = CountryFlagBadge;

/// Custom-painted crisp vector country flag badge (`26x18` default) so real
/// colorful flags render consistently on Windows, Web CanvasKit/HTML, and
/// Android without relying on OS emoji fonts.
class CountryFlagBadge extends StatelessWidget {
  final String languageCode;
  final double width;
  final double height;

  const CountryFlagBadge({
    super.key,
    required this.languageCode,
    this.width = 26,
    this.height = 18,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.8);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(color: borderColor, width: 0.75),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3.5),
        child: CustomPaint(
          size: Size(width, height),
          painter: _CountryFlagPainter(languageCode),
        ),
      ),
    );
  }
}

class _CountryFlagPainter extends CustomPainter {
  final String languageCode;

  const _CountryFlagPainter(this.languageCode);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    switch (languageCode) {
      case 'uz-Latn':
      case 'uz-Cyrl':
        _paintUzbekistanFlag(canvas, size);
        break;
      case 'ru':
        _paintRussiaFlag(canvas, size);
        break;
      case 'ko':
        _paintSouthKoreaFlag(canvas, size);
        break;
      case 'en':
      default:
        _paintUkFlag(canvas, size);
        break;
    }

    canvas.restore();
  }

  void _paintUzbekistanFlag(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const skyBlue = Color(0xFF0099B5);
    const redStripe = Color(0xFFCE1126);
    const white = Color(0xFFFFFFFF);
    const green = Color(0xFF1EB53A);

    final bandH = h * 0.31;
    final stripeH = h * 0.035;

    canvas.drawRect(Rect.fromLTWH(0, 0, w, bandH), Paint()..color = skyBlue);
    canvas.drawRect(
      Rect.fromLTWH(0, bandH, w, stripeH),
      Paint()..color = redStripe,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, bandH + stripeH, w, h - 2 * (bandH + stripeH)),
      Paint()..color = white,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h - bandH - stripeH, w, stripeH),
      Paint()..color = redStripe,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h - bandH, w, bandH),
      Paint()..color = green,
    );

    // White crescent in the top-left canton
    final cRadius = bandH * 0.34;
    final cCenter = Offset(w * 0.145, bandH * 0.5);
    canvas.drawCircle(cCenter, cRadius, Paint()..color = white);
    canvas.drawCircle(
      Offset(cCenter.dx + cRadius * 0.4, cCenter.dy),
      cRadius * 0.82,
      Paint()..color = skyBlue,
    );

    // 12 white stars arranged in 3-4-5 rows beside the crescent
    final starPaint = Paint()..color = white;
    final starR = (bandH * 0.078).clamp(0.45, 1.3);
    void drawStarRow(int count, double startX, double yFraction) {
      for (int i = 0; i < count; i++) {
        canvas.drawCircle(
          Offset(w * (startX + i * 0.045), bandH * yFraction),
          starR,
          starPaint,
        );
      }
    }

    drawStarRow(3, 0.31, 0.24);
    drawStarRow(4, 0.265, 0.50);
    drawStarRow(5, 0.22, 0.76);
  }

  void _paintRussiaFlag(Canvas canvas, Size size) {
    final w = size.width;
    final bandH = size.height / 3.0;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, bandH),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, bandH, w, bandH),
      Paint()..color = const Color(0xFF0039A6),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, bandH * 2, w, size.height - bandH * 2),
      Paint()..color = const Color(0xFFD52B1E),
    );
  }

  void _paintUkFlag(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const navy = Color(0xFF012169);
    const white = Color(0xFFFFFFFF);
    const red = Color(0xFFC8102E);

    canvas.drawRect(Offset.zero & size, Paint()..color = navy);

    // White diagonal saltires
    final whiteDiag = Paint()
      ..color = white
      ..strokeWidth = h * 0.22
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(w, h), whiteDiag);
    canvas.drawLine(Offset(0, h), Offset(w, 0), whiteDiag);

    // Red diagonal saltires
    final redDiag = Paint()
      ..color = red
      ..strokeWidth = h * 0.10
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(w, h), redDiag);
    canvas.drawLine(Offset(0, h), Offset(w, 0), redDiag);

    // White fimbriated St. George's cross
    final whiteCrossW = w * 0.24;
    final whiteCrossH = h * 0.34;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: w,
        height: whiteCrossH,
      ),
      Paint()..color = white,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: whiteCrossW,
        height: h,
      ),
      Paint()..color = white,
    );

    // Red St. George's cross
    final redCrossW = w * 0.14;
    final redCrossH = h * 0.20;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: w,
        height: redCrossH,
      ),
      Paint()..color = red,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: redCrossW,
        height: h,
      ),
      Paint()..color = red,
    );
  }

  void _paintSouthKoreaFlag(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));

    // Four black corner trigrams
    final trigramPaint = Paint()
      ..color = const Color(0xFF111827)
      ..strokeWidth = (h * 0.08).clamp(0.8, 2.0)
      ..strokeCap = StrokeCap.butt;

    void drawTrigram(Offset origin, double angle) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(angle);
      final barLen = w * 0.15;
      final spacing = h * 0.11;
      for (int i = -1; i <= 1; i++) {
        canvas.drawLine(
          Offset(-barLen / 2, i * spacing),
          Offset(barLen / 2, i * spacing),
          trigramPaint,
        );
      }
      canvas.restore();
    }

    drawTrigram(Offset(w * 0.18, h * 0.24), -0.58);
    drawTrigram(Offset(w * 0.82, h * 0.24), 0.58);
    drawTrigram(Offset(w * 0.18, h * 0.76), 0.58);
    drawTrigram(Offset(w * 0.82, h * 0.76), -0.58);

    // Taegeuk red & blue interlocking symbol
    const taegeukRed = Color(0xFFCD2E3A);
    const taegeukBlue = Color(0xFF0047A0);
    final radius = h * 0.26;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      3.14159265,
      3.14159265,
      true,
      Paint()..color = taegeukRed,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      3.14159265,
      true,
      Paint()..color = taegeukBlue,
    );
    canvas.drawCircle(
      Offset(center.dx - radius / 2, center.dy),
      radius / 2,
      Paint()..color = taegeukRed,
    );
    canvas.drawCircle(
      Offset(center.dx + radius / 2, center.dy),
      radius / 2,
      Paint()..color = taegeukBlue,
    );
  }

  @override
  bool shouldRepaint(covariant _CountryFlagPainter oldDelegate) {
    return oldDelegate.languageCode != languageCode;
  }
}

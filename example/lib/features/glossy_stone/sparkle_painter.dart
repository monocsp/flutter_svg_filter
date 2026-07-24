import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One twinkle site, in fractional coordinates of the paint box (0..1).
class SparkleSpec {
  const SparkleSpec(this.fx, this.fy, {this.size = 1.0, this.phase = 0.0, this.rate = 1.0});
  final double fx;
  final double fy;
  final double size; // relative size multiplier
  final double phase; // twinkle phase offset
  final double rate; // twinkle speed multiplier
}

/// Paints a small cluster of twinkling 4-point stars — used for the celebratory
/// sparkle on the "찾았다!" spot. Repaints off the shared time listenable.
class SparklePainter extends CustomPainter {
  SparklePainter({
    required Listenable repaint,
    required this.time,
    required this.specs,
    this.baseSize = 9.0,
    this.color = const Color(0xFFFFFFFF),
    this.glow = const Color(0xFFFFE9A8),
  }) : super(repaint: repaint);

  final ValueListenable<double> time;
  final List<SparkleSpec> specs;
  final double baseSize;
  final Color color;
  final Color glow;

  static Path _starPath(double s) {
    final Path p = Path();
    const double innerRatio = 0.32;
    for (int i = 0; i < 8; i++) {
      final double r = i.isEven ? s : s * innerRatio;
      final double a = i * math.pi / 4 - math.pi / 2;
      final Offset pt = Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double t = time.value;
    for (final SparkleSpec s in specs) {
      // Sharp, staggered twinkle in 0..1.
      final double env =
          math.pow(0.5 + 0.5 * math.sin(t * (2.2 * s.rate) + s.phase), 3.0).toDouble();
      if (env < 0.02) continue;
      final Offset c = Offset(s.fx * size.width, s.fy * size.height);
      final double star = baseSize * s.size * (0.55 + 0.45 * env);

      // Soft warm glow halo.
      canvas.drawCircle(
        c,
        star * 1.6,
        Paint()
          ..color = glow.withValues(alpha: 0.35 * env)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      // 4-point star.
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.drawPath(
        _starPath(star),
        Paint()..color = color.withValues(alpha: env),
      );
      // Bright core.
      canvas.drawCircle(
        Offset.zero,
        star * 0.22,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: env),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant SparklePainter old) =>
      old.specs != specs ||
      old.baseSize != baseSize ||
      old.color != color ||
      old.glow != glow;
}

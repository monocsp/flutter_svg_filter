import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Computes the blob centres for a given animation phase, drag point and size.
///
/// Blob 0 is the draggable one (falls back to a default spot when the user
/// hasn't touched it). Blobs 1 and 2 sit [spacing] away and gently orbit when
/// [animate] is on, so dragging blob 0 towards them shows the gooey link form
/// and break.
List<Offset> gooeyBlobCenters({
  required Size size,
  required double t,
  required Offset? drag,
  required double spacing,
  required bool animate,
}) {
  final Offset c = Offset(size.width / 2, size.height / 2);
  final double phase = t * 2 * math.pi;
  final double osc = animate ? math.sin(phase) : 0.0;
  final double osc2 = animate ? math.cos(phase) : 0.0;

  final Offset blob0 = drag ?? Offset(c.dx - spacing * 0.6, c.dy);
  final Offset blob1 =
      Offset(c.dx + spacing * 0.6 + osc * 14, c.dy + osc * 12);
  final Offset blob2 =
      Offset(c.dx + osc2 * 12, c.dy + spacing * 0.6 + osc2 * 14);
  return <Offset>[blob0, blob1, blob2];
}

/// Paints the gooey blobs. Used twice: once as solid fills *inside* the
/// blur+alpha-contrast filter stack, and once as a thin outline *on top* (the
/// "show source" overlay) so the sharp originals can be compared to the merged
/// result.
class GooeyBlobPainter extends CustomPainter {
  GooeyBlobPainter({
    required Listenable repaint,
    required this.t,
    required this.drag,
    required this.radius,
    required this.spacing,
    required this.animate,
    required this.color,
    this.outlineOnly = false,
  }) : super(repaint: repaint);

  final ValueListenable<double> t;
  final ValueListenable<Offset?> drag;
  final double radius;
  final double spacing;
  final bool animate;
  final Color color;
  final bool outlineOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final List<Offset> centers = gooeyBlobCenters(
      size: size,
      t: t.value,
      drag: drag.value,
      spacing: spacing,
      animate: animate,
    );
    if (outlineOnly) {
      final Paint p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.85);
      for (final Offset c in centers) {
        canvas.drawCircle(c, radius, p);
      }
    } else {
      // Solid fills at full alpha; the surrounding ImageFiltered blur softens
      // the edges and ColorFiltered snaps the alpha back into merged blobs.
      final Paint p = Paint()
        ..color = color
        ..isAntiAlias = true;
      for (final Offset c in centers) {
        canvas.drawCircle(c, radius, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GooeyBlobPainter old) =>
      old.radius != radius ||
      old.spacing != spacing ||
      old.animate != animate ||
      old.color != color ||
      old.outlineOnly != outlineOnly;
}

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Draws the stone [image] through the gloss fragment [shader], which adds a
/// gliding specular highlight and randomly-twinkling sparkles.
///
/// Uniform indices mirror `gloss.frag` exactly (floats in declaration order,
/// sampler separate from 0).
class GlossPainter extends CustomPainter {
  GlossPainter({
    required Listenable repaint,
    required this.shader,
    required this.image,
    required this.timeSeconds,
    required this.intensity,
    required this.sparkle,
  }) : super(repaint: repaint);

  final ui.FragmentShader shader;
  final ui.Image image;
  final ValueListenable<double> timeSeconds;
  final double intensity;
  final double sparkle;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, timeSeconds.value)
      ..setFloat(3, intensity)
      ..setFloat(4, sparkle)
      ..setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant GlossPainter old) =>
      old.shader != shader ||
      old.image != image ||
      old.intensity != intensity ||
      old.sparkle != sparkle;
}

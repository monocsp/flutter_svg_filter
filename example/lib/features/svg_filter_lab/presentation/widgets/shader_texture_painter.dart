import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../state/svg_filter_lab_state.dart';

/// Draws a rectangle filled by a fragment shader that samples [image].
///
/// This is the `Paint..shader = FragmentShader` path, which works on **both**
/// Skia and Impeller (unlike `ImageFilter.shader`, which needs Impeller). The
/// shader draws fresh pixels; the input image is supplied explicitly via
/// `setImageSampler`.
///
/// Uniform indices below mirror the GLSL declaration order exactly (floats are
/// numbered ignoring samplers; a vec2 takes two indices; the sampler is
/// numbered separately from 0).
class ShaderTexturePainter extends CustomPainter {
  ShaderTexturePainter({
    required Listenable repaint,
    required this.shader,
    required this.image,
    required this.effect,
    required this.timeSeconds,
    required this.speed,
    required this.noiseScale,
    required this.displacementScale,
    required this.touchInfluence,
    required this.grain,
    required this.touch,
  }) : super(repaint: repaint);

  final ui.FragmentShader shader;
  final ui.Image image;
  final ShaderEffect effect;
  final ValueListenable<double> timeSeconds;
  final double speed;
  final double noiseScale;
  final double displacementScale;
  final double touchInfluence;
  final double grain;
  final ValueListenable<Offset> touch;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = timeSeconds.value * speed;
    final Offset p = touch.value;

    switch (effect) {
      case ShaderEffect.grain:
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, t)
          ..setFloat(3, grain)
          ..setImageSampler(0, image);
      case ShaderEffect.displacement:
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, t)
          ..setFloat(3, displacementScale)
          ..setFloat(4, noiseScale)
          ..setFloat(5, p.dx)
          ..setFloat(6, p.dy)
          ..setFloat(7, touchInfluence)
          ..setImageSampler(0, image);
    }

    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant ShaderTexturePainter old) =>
      old.shader != shader ||
      old.image != image ||
      old.effect != effect ||
      old.speed != speed ||
      old.noiseScale != noiseScale ||
      old.displacementScale != displacementScale ||
      old.touchInfluence != touchInfluence ||
      old.grain != grain;
}

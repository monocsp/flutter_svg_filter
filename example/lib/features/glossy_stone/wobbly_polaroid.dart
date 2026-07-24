import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../svg_filter_lab/lab_assets.dart';
import 'sparkle_painter.dart';

/// Sparkle sites over the "찾았다!" / red-X area, in fractional coordinates of
/// the polaroid box (which includes the drop-shadow margin).
const List<SparkleSpec> _kFoundSparkles = <SparkleSpec>[
  SparkleSpec(0.30, 0.685, size: 1.15, phase: 0.0, rate: 1.0),
  SparkleSpec(0.41, 0.720, size: 0.8, phase: 1.7, rate: 1.35),
  SparkleSpec(0.49, 0.660, size: 1.0, phase: 3.1, rate: 0.9),
  SparkleSpec(0.57, 0.705, size: 0.9, phase: 4.6, rate: 1.15),
  SparkleSpec(0.63, 0.700, size: 0.7, phase: 2.2, rate: 1.45),
  SparkleSpec(0.45, 0.745, size: 0.85, phase: 5.3, rate: 1.05),
];

/// The taped "땅속 지도" polaroid, gently swaying as if hanging from its tape,
/// with a celebratory sparkle on the "찾았다!" spot.
///
/// The whole photo + tape image rotates by a tiny compound sine around the tape
/// point (top), so it reads as a light, natural wobble rather than a spin. The
/// sparkle lives inside the rotated child, so it rides along with the photo.
class WobblyPolaroid extends StatefulWidget {
  const WobblyPolaroid({super.key});

  @override
  State<WobblyPolaroid> createState() => _WobblyPolaroidState();
}

class _WobblyPolaroidState extends State<WobblyPolaroid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _seconds;

  // Pivot at the tape (top of the photo), so it swings from the wall.
  static const Alignment _tapePivot = Alignment(0.11, -0.80);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 120))
      ..repeat();
    _seconds = _c.drive(Tween<double>(begin: 0, end: 120));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (BuildContext context, Widget? child) {
          final double t = _seconds.value;
          // Subtle compound sway (~1.5° peak).
          final double angle =
              0.020 * math.sin(t * 1.7) + 0.008 * math.sin(t * 2.9 + 1.0);
          return Transform.rotate(
            angle: angle,
            alignment: _tapePivot,
            child: child,
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(LabAssets.polaroid, fit: BoxFit.fill),
            CustomPaint(
              painter: SparklePainter(
                repaint: _c,
                time: _seconds,
                specs: _kFoundSparkles,
                baseSize: 7.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

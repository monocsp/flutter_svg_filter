import 'dart:math' show pi;

import 'package:flutter_test/flutter_test.dart';
import 'package:svg_filter_lab_example/features/glossy_stone/wobble_kick.dart';

void main() {
  group('WobbleKick.fromTap — form varies with touch position', () {
    test('bottom-right corner swings right (large +rotation, little bounce)', () {
      final WobbleKick k = WobbleKick.fromTap(0.95, 0.95);
      expect(k.ampR, greaterThan(0.10)); // strong swing toward the finger
      expect(k.ampB, lessThan(0.6)); // barely any vertical bounce
    });

    test('bottom-left corner swings left (large −rotation)', () {
      final WobbleKick k = WobbleKick.fromTap(0.12, 0.95);
      expect(k.ampR, lessThan(-0.10));
    });

    test('left/right taps are mirror images', () {
      final WobbleKick r = WobbleKick.fromTap(0.90, 0.90);
      final WobbleKick l = WobbleKick.fromTap(0.21, 0.90); // mirrored about 0.555
      expect(r.ampR, closeTo(-l.ampR, 1e-9));
    });

    test('bottom-centre bounces instead of swinging', () {
      final WobbleKick k = WobbleKick.fromTap(0.555, 0.95);
      expect(k.ampR.abs(), lessThan(0.01)); // no side swing
      expect(k.ampB, greaterThan(1.5)); // clear vertical bounce
      expect(k.ampS, greaterThan(0)); // + a tiny scale pop
    });

    test('tap near the tape barely moves it', () {
      final WobbleKick k = WobbleKick.fromTap(0.555, 0.12);
      expect(k.ampR.abs(), lessThan(0.01));
      expect(k.ampB, lessThan(0.3));
    });

    test('rotation never exceeds ~9 degrees', () {
      for (double fx = 0; fx <= 1.0001; fx += 0.1) {
        for (double fy = 0; fy <= 1.0001; fy += 0.1) {
          final WobbleKick k = WobbleKick.fromTap(fx, fy);
          expect(k.ampR.abs(), lessThanOrEqualTo(9 * pi / 180 + 1e-9),
              reason: 'fx=$fx fy=$fy');
        }
      }
    });

    test('lower taps linger longer (smaller decay) than near-tape taps', () {
      final WobbleKick corner = WobbleKick.fromTap(0.95, 0.95);
      final WobbleKick nearTape = WobbleKick.fromTap(0.95, 0.15);
      expect(corner.decayR, lessThan(nearTape.decayR));
    });
  });
}

import 'package:flutter_svg_filter/flutter_svg_filter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Applies a 4x5 colour matrix to a normalised RGBA colour (each 0..1),
/// mirroring how `ColorFilter.matrix` evaluates it: multiplicative part on
/// 0..1 components, offset column divided by 255.
List<double> _apply(ColorMatrix m, List<double> rgba) {
  final List<double> out = List<double>.filled(4, 0);
  for (int i = 0; i < 4; i++) {
    out[i] = m[i * 5 + 0] * rgba[0] +
        m[i * 5 + 1] * rgba[1] +
        m[i * 5 + 2] * rgba[2] +
        m[i * 5 + 3] * rgba[3] +
        m[i * 5 + 4] / kColorMatrixOffsetScale;
  }
  return out;
}

void main() {
  group('identity', () {
    test('has 20 elements and is a no-op', () {
      final ColorMatrix id = ColorMatrixUtils.identity();
      expect(id, hasLength(20));
      final List<double> c = _apply(id, <double>[0.2, 0.4, 0.6, 1.0]);
      expect(c[0], closeTo(0.2, 1e-9));
      expect(c[1], closeTo(0.4, 1e-9));
      expect(c[2], closeTo(0.6, 1e-9));
      expect(c[3], closeTo(1.0, 1e-9));
    });
  });

  group('brightness', () {
    test('value 1 is identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.brightness(1),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('scales rgb but not alpha', () {
      final List<double> c =
          _apply(ColorMatrixUtils.brightness(0.5), <double>[0.4, 0.4, 0.4, 1]);
      expect(c[0], closeTo(0.2, 1e-9));
      expect(c[3], closeTo(1.0, 1e-9)); // alpha untouched
    });
  });

  group('contrast', () {
    test('value 1 is identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.contrast(1),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('mid-grey (0.5) is a fixed point for any contrast', () {
      for (final double v in <double>[0.5, 1.5, 2.0, 3.0]) {
        final List<double> c =
            _apply(ColorMatrixUtils.contrast(v), <double>[0.5, 0.5, 0.5, 1]);
        expect(c[0], closeTo(0.5, 1e-9), reason: 'contrast $v');
      }
    });

    test('increases spread around mid-grey', () {
      final List<double> dark =
          _apply(ColorMatrixUtils.contrast(2), <double>[0.25, 0.25, 0.25, 1]);
      // 2*(0.25-0.5)+0.5 = 0.0
      expect(dark[0], closeTo(0.0, 1e-9));
    });
  });

  group('saturation', () {
    test('value 1 is identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.saturation(1),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('value 0 collapses each channel to luminance', () {
      final ColorMatrix g = ColorMatrixUtils.grayscale();
      final List<double> c = _apply(g, <double>[1.0, 0.0, 0.0, 1.0]);
      // Pure red -> its luma weight, equal across R,G,B.
      expect(c[0], closeTo(0.2126, 1e-6));
      expect(c[0], closeTo(c[1], 1e-9));
      expect(c[1], closeTo(c[2], 1e-9));
    });

    test('grayscale rows each sum to 1 over rgb (energy preserving on grey)',
        () {
      final ColorMatrix g = ColorMatrixUtils.saturation(0);
      for (int row = 0; row < 3; row++) {
        final double sum =
            g[row * 5] + g[row * 5 + 1] + g[row * 5 + 2];
        expect(sum, closeTo(1.0, 1e-9));
      }
    });
  });

  group('sepia', () {
    test('amount 0 is identity, amount 1 is full sepia', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.sepia(0),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
      final ColorMatrix full = ColorMatrixUtils.sepia(1);
      expect(full[0], closeTo(0.393, 1e-9));
    });

    test('amount 0.5 is halfway between identity and full', () {
      final ColorMatrix half = ColorMatrixUtils.sepia(0.5);
      final ColorMatrix expected = ColorMatrixUtils.lerp(
        ColorMatrixUtils.identity(),
        ColorMatrixUtils.sepia(1),
        0.5,
      );
      expect(ColorMatrixUtils.approxEquals(half, expected), isTrue);
    });
  });

  group('warmth', () {
    test('0 is identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.warmth(0),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('positive warms (more red, less blue)', () {
      final List<double> c =
          _apply(ColorMatrixUtils.warmth(25.5), <double>[0.5, 0.5, 0.5, 1]);
      expect(c[0], greaterThan(0.5)); // red up
      expect(c[2], lessThan(0.5)); // blue down
    });
  });

  group('gooeyAlpha', () {
    test('leaves rgb untouched', () {
      final ColorMatrix m =
          ColorMatrixUtils.gooeyAlpha(gain: 18, offset: -1785);
      final List<double> c = _apply(m, <double>[0.3, 0.6, 0.9, 1.0]);
      expect(c[0], closeTo(0.3, 1e-9));
      expect(c[1], closeTo(0.6, 1e-9));
      expect(c[2], closeTo(0.9, 1e-9));
    });

    test('implements alpha*gain + offset/255 (SVG -7 threshold)', () {
      // Matches SVG feColorMatrix "0 0 0 18 -7": alpha' = 18*alpha - 7.
      final ColorMatrix m =
          ColorMatrixUtils.gooeyAlpha(gain: 18, offset: -7 * 255);
      // alpha below threshold -> negative (clamps to 0 on screen).
      final double lowA = _apply(m, <double>[0, 0, 0, 0.3])[3];
      expect(lowA, closeTo(18 * 0.3 - 7, 1e-6));
      expect(lowA, lessThan(0));
      // alpha above threshold -> saturates well past 1 (clamps to 1 on screen).
      final double highA = _apply(m, <double>[0, 0, 0, 0.5])[3];
      expect(highA, closeTo(18 * 0.5 - 7, 1e-6));
      expect(highA, greaterThan(1));
    });
  });

  group('multiply / combine ordering', () {
    test('multiply is not commutative (order matters)', () {
      final ColorMatrix a = ColorMatrixUtils.channelOffset(r: 10);
      final ColorMatrix b = ColorMatrixUtils.brightness(2);
      final ColorMatrix ab = ColorMatrixUtils.multiply(b, a); // a first, b after
      final ColorMatrix ba = ColorMatrixUtils.multiply(a, b); // b first, a after
      expect(ColorMatrixUtils.approxEquals(ab, ba), isFalse);
    });

    test('combine applies the first element first', () {
      // Add 10/255 to R, then double everything.
      final ColorMatrix m = ColorMatrixUtils.combine(<ColorMatrix>[
        ColorMatrixUtils.channelOffset(r: 10),
        ColorMatrixUtils.brightness(2),
      ]);
      final List<double> c = _apply(m, <double>[0.1, 0, 0, 1]);
      // 2 * (0.1 + 10/255) = 0.2 + 20/255
      expect(c[0], closeTo(0.2 + 20 / 255, 1e-9));
    });

    test('combine of empty pipeline is identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.combine(<ColorMatrix>[]),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });
  });

  group('hueRotate', () {
    test('0 degrees is (approximately) identity', () {
      expect(
        ColorMatrixUtils.approxEquals(
          ColorMatrixUtils.hueRotate(0),
          ColorMatrixUtils.identity(),
          eps: 1e-6,
        ),
        isTrue,
      );
    });
  });
}

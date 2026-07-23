import 'package:flutter_svg_filter/flutter_svg_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilterMatrixBuilder', () {
    test('fresh builder / all-default values return identity (Reset)', () {
      expect(
        ColorMatrixUtils.approxEquals(
          FilterMatrixBuilder().build(),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
      expect(
        ColorMatrixUtils.approxEquals(
          FilterMatrixBuilder.fromValues(),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('skips identity-valued stages', () {
      final FilterMatrixBuilder b = FilterMatrixBuilder()
          .brightness(1) // identity, skipped
          .contrast(1) // identity, skipped
          .saturation(1.5); // real, kept
      expect(b.stageCount, 1);
    });

    test('composes brightness then contrast in the documented order', () {
      final ColorMatrix built = FilterMatrixBuilder.fromValues(
        brightness: 1.2,
        contrast: 1.3,
      );
      final ColorMatrix manual = ColorMatrixUtils.combine(<ColorMatrix>[
        ColorMatrixUtils.brightness(1.2),
        ColorMatrixUtils.contrast(1.3),
      ]);
      expect(ColorMatrixUtils.approxEquals(built, manual), isTrue);
    });

    test('full pipeline still yields a valid 20-element matrix', () {
      final ColorMatrix m = FilterMatrixBuilder.fromValues(
        brightness: 1.1,
        contrast: 1.2,
        saturation: 0.8,
        warmth: 15,
        fade: 0.3,
        sepia: 0.2,
        grayscale: false,
        rOffset: 5,
        gOffset: -5,
        bOffset: 10,
      );
      expect(ColorMatrixUtils.isValid(m), isTrue);
      expect(m.every((double v) => v.isFinite), isTrue);
    });
  });

  group('PhotoFilterPreset', () {
    test('exposes at least the 5 required presets in order', () {
      final List<String> labels =
          PhotoFilterPreset.all.map((PhotoFilterPreset p) => p.label).toList();
      expect(
        labels,
        containsAllInOrder(<String>[
          'Original',
          'Warm Film',
          'Cool Fade',
          'High Contrast',
          'Black & White',
        ]),
      );
    });

    test('Original preset is the identity matrix', () {
      expect(
        ColorMatrixUtils.approxEquals(
          PhotoFilterPreset.original.toMatrix(),
          ColorMatrixUtils.identity(),
        ),
        isTrue,
      );
    });

    test('Black & White preset fully desaturates', () {
      final ColorMatrix m = PhotoFilterPreset.blackAndWhite.toMatrix();
      // With grayscale applied, a pure-red and pure-green input should map to
      // (near) equal RGB outputs.
      double luma(List<double> rgba) =>
          m[0] * rgba[0] + m[1] * rgba[1] + m[2] * rgba[2];
      final double red = luma(<double>[1, 0, 0, 1]);
      final double green = luma(<double>[0, 1, 0, 1]);
      // R output channel differs by luma weights, but greyscale means the
      // *spread* between channels for a single pixel is zero. Check that the
      // matrix's R,G,B rows are identical (defining property of greyscale).
      for (int c = 0; c < 3; c++) {
        expect(m[0 * 5 + c], closeTo(m[1 * 5 + c], 1e-9));
        expect(m[1 * 5 + c], closeTo(m[2 * 5 + c], 1e-9));
      }
      expect(red, isNot(equals(green))); // sanity: weights differ per channel
    });

    test('every preset produces a finite, valid matrix', () {
      for (final PhotoFilterPreset p in PhotoFilterPreset.all) {
        final ColorMatrix m = p.toMatrix();
        expect(ColorMatrixUtils.isValid(m), isTrue, reason: p.label);
        expect(m.every((double v) => v.isFinite), isTrue, reason: p.label);
      }
    });
  });
}

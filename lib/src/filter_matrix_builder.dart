import 'color_matrix_utils.dart';

/// Builds a single [ColorMatrix] from an ordered pipeline of photo adjustments.
///
/// The order in which adjustments are applied changes the result (colour matrix
/// multiplication is not commutative), so the pipeline order is fixed and
/// documented here rather than left to the order slider callbacks happen to
/// fire. The chosen order mirrors a conventional photo pipeline:
///
/// 1. brightness (exposure)
/// 2. contrast
/// 3. saturation
/// 4. warmth (temperature)
/// 5. fade (lifted shadows)
/// 6. sepia
/// 7. greyscale
/// 8. per-channel RGB offsets
///
/// Each adjustment that equals its identity value is skipped, both for
/// performance and so that `build()` on a fresh builder returns exactly
/// [ColorMatrixUtils.identity].
class FilterMatrixBuilder {
  final List<ColorMatrix> _pipeline = <ColorMatrix>[];

  FilterMatrixBuilder brightness(double value) {
    if (value != 1) _pipeline.add(ColorMatrixUtils.brightness(value));
    return this;
  }

  FilterMatrixBuilder contrast(double value) {
    if (value != 1) _pipeline.add(ColorMatrixUtils.contrast(value));
    return this;
  }

  FilterMatrixBuilder saturation(double value) {
    if (value != 1) _pipeline.add(ColorMatrixUtils.saturation(value));
    return this;
  }

  FilterMatrixBuilder warmth(double amount) {
    if (amount != 0) _pipeline.add(ColorMatrixUtils.warmth(amount));
    return this;
  }

  FilterMatrixBuilder fade(double amount) {
    if (amount != 0) _pipeline.add(ColorMatrixUtils.fade(amount));
    return this;
  }

  FilterMatrixBuilder sepia(double amount) {
    if (amount != 0) _pipeline.add(ColorMatrixUtils.sepia(amount));
    return this;
  }

  FilterMatrixBuilder grayscale(bool enabled) {
    if (enabled) _pipeline.add(ColorMatrixUtils.grayscale());
    return this;
  }

  FilterMatrixBuilder channelOffset({double r = 0, double g = 0, double b = 0}) {
    if (r != 0 || g != 0 || b != 0) {
      _pipeline.add(ColorMatrixUtils.channelOffset(r: r, g: g, b: b));
    }
    return this;
  }

  /// Appends an already-built matrix (escape hatch for custom stages).
  FilterMatrixBuilder push(ColorMatrix matrix) {
    _pipeline.add(matrix);
    return this;
  }

  /// The number of non-identity stages queued so far (handy for tests / UI).
  int get stageCount => _pipeline.length;

  /// Folds the pipeline into a single 20-element colour matrix.
  ColorMatrix build() => ColorMatrixUtils.combine(_pipeline);

  /// One-shot convenience used by the demo screen and its tests.
  static ColorMatrix fromValues({
    double brightness = 1,
    double contrast = 1,
    double saturation = 1,
    double warmth = 0,
    double fade = 0,
    double sepia = 0,
    bool grayscale = false,
    double rOffset = 0,
    double gOffset = 0,
    double bOffset = 0,
  }) {
    return FilterMatrixBuilder()
        .brightness(brightness)
        .contrast(contrast)
        .saturation(saturation)
        .warmth(warmth)
        .fade(fade)
        .sepia(sepia)
        .grayscale(grayscale)
        .channelOffset(r: rOffset, g: gOffset, b: bOffset)
        .build();
  }
}

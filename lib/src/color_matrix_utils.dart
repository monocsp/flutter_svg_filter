import 'dart:math' as math;

/// A 4x5 colour matrix as consumed by `ColorFilter.matrix`, stored row-major as
/// a flat 20-element list: 4 output rows (R, G, B, A) each with 5 columns
/// (R, G, B, A, offset).
///
/// ### Units — read this before touching offsets
///
/// `ColorFilter.matrix` (dart:ui) applies the **multiplicative** part to colour
/// components in the normalised `0..1` range, while the **offset column**
/// (indices 4, 9, 14, 19) is expressed in **unnormalised `0..255`** space and is
/// divided by 255 internally. So "add 0.5 to a channel" is `+127.5` in the
/// offset column, and the SVG gooey trick `alpha' = alpha*18 - 7` (where `-7`
/// is in SVG's 0..1 space) becomes an offset of `-7 * 255 = -1785`.
///
/// Every helper here keeps that invariant: multipliers are unit-less, offsets
/// are in 0..255.
typedef ColorMatrix = List<double>;

/// The scale of the offset column in a [ColorMatrix]. Kept as a named constant
/// so the "offsets are in 0..255" rule is stated exactly once.
const double kColorMatrixOffsetScale = 255.0;

/// Rec. 709 luma coefficients, used for luminance-preserving saturation.
const double _lumR = 0.2126;
const double _lumG = 0.7152;
const double _lumB = 0.0722;

/// Pure, dependency-free helpers for building and composing [ColorMatrix]es.
///
/// All builders return a fresh 20-element list and never mutate their inputs,
/// which keeps them trivial to unit test.
abstract final class ColorMatrixUtils {
  /// The 4x5 identity matrix (a no-op colour transform).
  static ColorMatrix identity() => <double>[
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, 1, 0, //
      ];

  /// Returns `true` when [m] is a valid 20-element colour matrix.
  static bool isValid(ColorMatrix m) => m.length == 20;

  /// Composes two colour matrices so that [second] is applied **first** and
  /// [first] **after** it (mathematically `first ∘ second`).
  ///
  /// Each matrix is treated as an affine transform of the homogeneous vector
  /// `[R, G, B, A, 1]`; composition therefore multiplies the 4x5 matrices with
  /// an implicit `[0, 0, 0, 0, 1]` bottom row and adds the outer matrix's own
  /// translation. Composition order is significant — see [FilterMatrixBuilder].
  static ColorMatrix multiply(ColorMatrix first, ColorMatrix second) {
    assert(isValid(first) && isValid(second), 'matrices must have 20 elements');
    final ColorMatrix out = List<double>.filled(20, 0);
    for (int i = 0; i < 4; i++) {
      for (int l = 0; l < 5; l++) {
        double sum = 0;
        for (int j = 0; j < 4; j++) {
          sum += first[i * 5 + j] * second[j * 5 + l];
        }
        out[i * 5 + l] = sum;
      }
      // Add the outer matrix's translation (the implicit x[4] = 1 term).
      out[i * 5 + 4] += first[i * 5 + 4];
    }
    return out;
  }

  /// Composes an ordered [pipeline] of matrices. The **first** element is
  /// applied first to the source pixels, the last is applied last.
  ///
  /// Returns [identity] for an empty pipeline.
  static ColorMatrix combine(List<ColorMatrix> pipeline) {
    ColorMatrix acc = identity();
    for (final ColorMatrix m in pipeline) {
      // `m` runs after everything accumulated so far, so it is the outer matrix.
      acc = multiply(m, acc);
    }
    return acc;
  }

  /// Multiplies the R, G and B channels by [value] (`1` is identity, `0` is
  /// black). This is a *scale* style brightness with no offset, so it never
  /// touches the 0..255 offset column.
  static ColorMatrix brightness(double value) => <double>[
        value, 0, 0, 0, 0, //
        0, value, 0, 0, 0, //
        0, 0, value, 0, 0, //
        0, 0, 0, 1, 0, //
      ];

  /// Contrast around mid-grey. `1` is identity, `>1` increases contrast, `0`
  /// collapses to flat grey.
  ///
  /// In normalised space `c' = value * (c - 0.5) + 0.5`, so the offset is
  /// `0.5 * (1 - value)` which is `127.5 * (1 - value)` in 0..255 space.
  static ColorMatrix contrast(double value) {
    final double t = 0.5 * kColorMatrixOffsetScale * (1 - value);
    return <double>[
      value, 0, 0, 0, t, //
      0, value, 0, 0, t, //
      0, 0, value, 0, t, //
      0, 0, 0, 1, 0, //
    ];
  }

  /// Luminance-preserving saturation. `1` is identity, `0` is greyscale, `>1`
  /// over-saturates. Uses Rec. 709 luma weights.
  static ColorMatrix saturation(double value) {
    final double sr = (1 - value) * _lumR;
    final double sg = (1 - value) * _lumG;
    final double sb = (1 - value) * _lumB;
    return <double>[
      sr + value, sg, sb, 0, 0, //
      sr, sg + value, sb, 0, 0, //
      sr, sg, sb + value, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }

  /// Fully desaturates to luminance (equivalent to `saturation(0)`).
  static ColorMatrix grayscale() => saturation(0);

  /// Blends towards a classic sepia tone by [amount] in `0..1`
  /// (`0` is identity, `1` is full sepia).
  static ColorMatrix sepia(double amount) {
    final double a = amount.clamp(0.0, 1.0);
    // Canonical sepia matrix (multiplicative, no offset).
    const ColorMatrix full = <double>[
      0.393, 0.769, 0.189, 0, 0, //
      0.349, 0.686, 0.168, 0, 0, //
      0.272, 0.534, 0.131, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
    if (a == 0) return identity();
    if (a == 1) return List<double>.of(full);
    return lerp(identity(), full, a);
  }

  /// Warmth / temperature. Positive [amount] pushes towards orange (more red,
  /// less blue); negative pushes towards blue. [amount] is an additive offset in
  /// 0..255 space, so `0` is identity.
  static ColorMatrix warmth(double amount) => <double>[
        1, 0, 0, 0, amount, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, -amount, //
        0, 0, 0, 1, 0, //
      ];

  /// Faded-film look: lifts shadows and slightly lowers contrast. [amount] in
  /// `0..1` (`0` is identity).
  static ColorMatrix fade(double amount) {
    final double f = amount.clamp(0.0, 1.0);
    final double scale = 1 - 0.5 * f; // gentle contrast reduction
    final double lift = 0.18 * f * kColorMatrixOffsetScale; // raise the blacks
    return <double>[
      scale, 0, 0, 0, lift, //
      0, scale, 0, 0, lift, //
      0, 0, scale, 0, lift, //
      0, 0, 0, 1, 0, //
    ];
  }

  /// Independent additive offsets per channel, each in 0..255 space.
  static ColorMatrix channelOffset({
    double r = 0,
    double g = 0,
    double b = 0,
  }) =>
      <double>[
        1, 0, 0, 0, r, //
        0, 1, 0, 0, g, //
        0, 0, 1, 0, b, //
        0, 0, 0, 1, 0, //
      ];

  /// Rotates hue by [degrees] about the luma axis (bonus utility, exact HSL
  /// rotation matrix).
  static ColorMatrix hueRotate(double degrees) {
    final double rad = degrees * math.pi / 180.0;
    final double c = math.cos(rad);
    final double s = math.sin(rad);
    return <double>[
      _lumR + c * (1 - _lumR) + s * (-_lumR),
      _lumG + c * (-_lumG) + s * (-_lumG),
      _lumB + c * (-_lumB) + s * (1 - _lumB),
      0, 0, //
      _lumR + c * (-_lumR) + s * (0.143),
      _lumG + c * (1 - _lumG) + s * (0.140),
      _lumB + c * (-_lumB) + s * (-0.283),
      0, 0, //
      _lumR + c * (-_lumR) + s * (-(1 - _lumR)),
      _lumG + c * (-_lumG) + s * (_lumG),
      _lumB + c * (1 - _lumB) + s * (_lumB),
      0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }

  /// The alpha-contrast matrix behind the Gooey / Metaball effect.
  ///
  /// Keeps R, G, B untouched and remaps alpha as
  /// `alpha' = alpha * gain + offset/255`, which — for a large [gain] and a
  /// negative [offset] — turns a soft blurred edge into a crisp threshold, so
  /// nearby blobs visually merge. [offset] is in 0..255 space, matching the
  /// SVG-to-Flutter unit note above.
  static ColorMatrix gooeyAlpha({
    required double gain,
    required double offset,
  }) =>
      <double>[
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0, //
        0, 0, 1, 0, 0, //
        0, 0, 0, gain, offset, //
      ];

  /// Linearly interpolates two colour matrices element-wise.
  static ColorMatrix lerp(ColorMatrix a, ColorMatrix b, double t) {
    assert(isValid(a) && isValid(b));
    return List<double>.generate(20, (int i) => a[i] + (b[i] - a[i]) * t);
  }

  /// Compares two matrices for approximate equality (useful in tests).
  static bool approxEquals(ColorMatrix a, ColorMatrix b, {double eps = 1e-6}) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > eps) return false;
    }
    return true;
  }
}

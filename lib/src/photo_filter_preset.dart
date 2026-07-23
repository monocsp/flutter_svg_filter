import 'color_matrix_utils.dart';
import 'filter_matrix_builder.dart';

/// An Instagram-style colour-correction preset: a named bundle of adjustment
/// values that both drive the sliders (when selected) and produce a final
/// [ColorMatrix].
///
/// Presets are plain immutable data so they can be `const` and diffed cheaply.
class PhotoFilterPreset {
  const PhotoFilterPreset({
    required this.label,
    this.brightness = 1,
    this.contrast = 1,
    this.saturation = 1,
    this.warmth = 0,
    this.fade = 0,
    this.sepia = 0,
    this.grayscale = false,
    this.rOffset = 0,
    this.gOffset = 0,
    this.bOffset = 0,
  });

  final String label;
  final double brightness;
  final double contrast;
  final double saturation;
  final double warmth;
  final double fade;
  final double sepia;
  final bool grayscale;
  final double rOffset;
  final double gOffset;
  final double bOffset;

  /// The composed colour matrix for this preset.
  ColorMatrix toMatrix() => FilterMatrixBuilder.fromValues(
        brightness: brightness,
        contrast: contrast,
        saturation: saturation,
        warmth: warmth,
        fade: fade,
        sepia: sepia,
        grayscale: grayscale,
        rOffset: rOffset,
        gOffset: gOffset,
        bOffset: bOffset,
      );

  /// The identity preset (no correction).
  static const PhotoFilterPreset original = PhotoFilterPreset(label: 'Original');

  /// Warm, slightly faded film look.
  static const PhotoFilterPreset warmFilm = PhotoFilterPreset(
    label: 'Warm Film',
    brightness: 1.05,
    contrast: 1.1,
    saturation: 1.15,
    warmth: 22,
    fade: 0.12,
  );

  /// Cool, low-contrast fade.
  static const PhotoFilterPreset coolFade = PhotoFilterPreset(
    label: 'Cool Fade',
    contrast: 0.9,
    saturation: 0.85,
    warmth: -18,
    fade: 0.22,
    bOffset: 10,
  );

  /// Punchy high-contrast look.
  static const PhotoFilterPreset highContrast = PhotoFilterPreset(
    label: 'High Contrast',
    contrast: 1.45,
    saturation: 1.2,
  );

  /// Neutral black & white.
  static const PhotoFilterPreset blackAndWhite = PhotoFilterPreset(
    label: 'Black & White',
    contrast: 1.1,
    grayscale: true,
  );

  /// All presets, in display order. `Original` is first so it can be the
  /// default selection.
  static const List<PhotoFilterPreset> all = <PhotoFilterPreset>[
    original,
    warmFilm,
    coolFade,
    highContrast,
    blackAndWhite,
  ];
}

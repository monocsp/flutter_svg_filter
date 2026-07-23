/// Reusable, framework-light building blocks for the **SVG Filter Lab** PoC.
///
/// This package intentionally contains only the pieces that are worth reusing
/// and are cheap to unit test in isolation:
///
/// * [ColorMatrixUtils] — pure 4x5 colour-matrix math (brightness, contrast,
///   saturation, sepia, gooey alpha, matrix composition …).
/// * [FilterMatrixBuilder] — composes an ordered pipeline of adjustments into a
///   single [ColorFilter]-ready matrix.
/// * [PhotoFilterPreset] — a handful of Instagram-style presets.
/// * [SvgRasterizer] — rasterises an SVG asset to a `dart:ui` [Image] with
///   caching + lifecycle safety.
///
/// The interactive demo screen, its Cubit and its assets live in the
/// `example/` app (see `example/lib/features/svg_filter_lab`), because routing,
/// state management and demo assets belong to the host app rather than to a
/// reusable library.
library;

export 'src/color_matrix_utils.dart';
export 'src/filter_matrix_builder.dart';
export 'src/photo_filter_preset.dart';
export 'src/svg_rasterizer.dart';

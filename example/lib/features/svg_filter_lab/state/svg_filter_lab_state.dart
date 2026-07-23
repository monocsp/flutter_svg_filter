import 'dart:ui' show Offset, TileMode;

import 'package:equatable/equatable.dart';

/// Which fragment-shader effect the Shader Distortion section is showing.
enum ShaderEffect { displacement, grain }

/// How the Glass section applies its blur, so the two can be compared.
enum GlassFilterMode { backdropFilter, imageFiltered }

/// The source the Color Filter section is correcting.
enum ColorSource { photo, svg }

/// Immutable UI state for the whole SVG Filter Lab.
///
/// This is deliberately a hand-written [Equatable] value object with a
/// [copyWith] rather than a `freezed` class: the host project had no codegen
/// set up and this PoC should not be the thing that introduces `build_runner`.
///
/// The Cubit only ever holds *settings* and *on/off* flags. Time-based
/// animation (gooey auto-move, shader time) is driven by [AnimationController]s
/// in the widgets, never by emitting new states at 60fps.
class SvgFilterLabState extends Equatable {
  const SvgFilterLabState({
    // --- Native blur ---
    this.sigmaX = 0,
    this.sigmaY = 0,
    this.blurTileMode = TileMode.clamp,
    this.blurShowOriginal = false,
    this.blurEnabled = true,
    // --- Gooey ---
    this.gooeyBlur = 10,
    this.alphaGain = 18,
    this.alphaThreshold = -7,
    this.blobRadius = 34,
    this.blobSpacing = 46,
    this.gooeyShowSource = false,
    this.gooeyAutoAnimate = false,
    // --- Color filter ---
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
    this.presetIndex = 0,
    this.colorSource = ColorSource.photo,
    // --- Glass ---
    this.glassBlur = 12,
    this.glassOpacity = 0.15,
    this.glassSaturation = 1.2,
    this.glassBorderOpacity = 0.4,
    this.glassBorderRadius = 24,
    this.glassShadowBlur = 24,
    this.glassHighlight = 0.35,
    this.glassMode = GlassFilterMode.backdropFilter,
    // --- Shader ---
    this.shaderEnabled = false,
    this.shaderEffect = ShaderEffect.displacement,
    this.intensity = 12,
    this.speed = 1,
    this.noiseScale = 6,
    this.displacementScale = 18,
    this.touchInfluence = 24,
    this.grain = 0.08,
    this.shaderAutoAnimate = true,
    this.touchPosition = Offset.zero,
  });

  // Native blur.
  final double sigmaX;
  final double sigmaY;
  final TileMode blurTileMode;
  final bool blurShowOriginal;
  final bool blurEnabled;

  // Gooey / metaball.
  final double gooeyBlur;
  final double alphaGain;

  /// Additive alpha offset in **normalised SVG units** (like the `-7` in the
  /// SVG gooey `feColorMatrix`). The colour-matrix offset column fed to
  /// `ColorFilter.matrix` is `alphaThreshold * 255`.
  final double alphaThreshold;
  final double blobRadius;
  final double blobSpacing;
  final bool gooeyShowSource;
  final bool gooeyAutoAnimate;

  // Color filter.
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
  final int presetIndex;
  final ColorSource colorSource;

  // Glass.
  final double glassBlur;
  final double glassOpacity;
  final double glassSaturation;
  final double glassBorderOpacity;
  final double glassBorderRadius;
  final double glassShadowBlur;
  final double glassHighlight;
  final GlassFilterMode glassMode;

  // Shader.
  final bool shaderEnabled;
  final ShaderEffect shaderEffect;
  final double intensity;
  final double speed;
  final double noiseScale;
  final double displacementScale;
  final double touchInfluence;
  final double grain;
  final bool shaderAutoAnimate;
  final Offset touchPosition;

  SvgFilterLabState copyWith({
    double? sigmaX,
    double? sigmaY,
    TileMode? blurTileMode,
    bool? blurShowOriginal,
    bool? blurEnabled,
    double? gooeyBlur,
    double? alphaGain,
    double? alphaThreshold,
    double? blobRadius,
    double? blobSpacing,
    bool? gooeyShowSource,
    bool? gooeyAutoAnimate,
    double? brightness,
    double? contrast,
    double? saturation,
    double? warmth,
    double? fade,
    double? sepia,
    bool? grayscale,
    double? rOffset,
    double? gOffset,
    double? bOffset,
    int? presetIndex,
    ColorSource? colorSource,
    double? glassBlur,
    double? glassOpacity,
    double? glassSaturation,
    double? glassBorderOpacity,
    double? glassBorderRadius,
    double? glassShadowBlur,
    double? glassHighlight,
    GlassFilterMode? glassMode,
    bool? shaderEnabled,
    ShaderEffect? shaderEffect,
    double? intensity,
    double? speed,
    double? noiseScale,
    double? displacementScale,
    double? touchInfluence,
    double? grain,
    bool? shaderAutoAnimate,
    Offset? touchPosition,
  }) {
    return SvgFilterLabState(
      sigmaX: sigmaX ?? this.sigmaX,
      sigmaY: sigmaY ?? this.sigmaY,
      blurTileMode: blurTileMode ?? this.blurTileMode,
      blurShowOriginal: blurShowOriginal ?? this.blurShowOriginal,
      blurEnabled: blurEnabled ?? this.blurEnabled,
      gooeyBlur: gooeyBlur ?? this.gooeyBlur,
      alphaGain: alphaGain ?? this.alphaGain,
      alphaThreshold: alphaThreshold ?? this.alphaThreshold,
      blobRadius: blobRadius ?? this.blobRadius,
      blobSpacing: blobSpacing ?? this.blobSpacing,
      gooeyShowSource: gooeyShowSource ?? this.gooeyShowSource,
      gooeyAutoAnimate: gooeyAutoAnimate ?? this.gooeyAutoAnimate,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      warmth: warmth ?? this.warmth,
      fade: fade ?? this.fade,
      sepia: sepia ?? this.sepia,
      grayscale: grayscale ?? this.grayscale,
      rOffset: rOffset ?? this.rOffset,
      gOffset: gOffset ?? this.gOffset,
      bOffset: bOffset ?? this.bOffset,
      presetIndex: presetIndex ?? this.presetIndex,
      colorSource: colorSource ?? this.colorSource,
      glassBlur: glassBlur ?? this.glassBlur,
      glassOpacity: glassOpacity ?? this.glassOpacity,
      glassSaturation: glassSaturation ?? this.glassSaturation,
      glassBorderOpacity: glassBorderOpacity ?? this.glassBorderOpacity,
      glassBorderRadius: glassBorderRadius ?? this.glassBorderRadius,
      glassShadowBlur: glassShadowBlur ?? this.glassShadowBlur,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassMode: glassMode ?? this.glassMode,
      shaderEnabled: shaderEnabled ?? this.shaderEnabled,
      shaderEffect: shaderEffect ?? this.shaderEffect,
      intensity: intensity ?? this.intensity,
      speed: speed ?? this.speed,
      noiseScale: noiseScale ?? this.noiseScale,
      displacementScale: displacementScale ?? this.displacementScale,
      touchInfluence: touchInfluence ?? this.touchInfluence,
      grain: grain ?? this.grain,
      shaderAutoAnimate: shaderAutoAnimate ?? this.shaderAutoAnimate,
      touchPosition: touchPosition ?? this.touchPosition,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sigmaX,
        sigmaY,
        blurTileMode,
        blurShowOriginal,
        blurEnabled,
        gooeyBlur,
        alphaGain,
        alphaThreshold,
        blobRadius,
        blobSpacing,
        gooeyShowSource,
        gooeyAutoAnimate,
        brightness,
        contrast,
        saturation,
        warmth,
        fade,
        sepia,
        grayscale,
        rOffset,
        gOffset,
        bOffset,
        presetIndex,
        colorSource,
        glassBlur,
        glassOpacity,
        glassSaturation,
        glassBorderOpacity,
        glassBorderRadius,
        glassShadowBlur,
        glassHighlight,
        glassMode,
        shaderEnabled,
        shaderEffect,
        intensity,
        speed,
        noiseScale,
        displacementScale,
        touchInfluence,
        grain,
        shaderAutoAnimate,
        touchPosition,
      ];
}

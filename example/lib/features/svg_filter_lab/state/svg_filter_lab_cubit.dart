import 'dart:ui' show Offset, TileMode;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg_filter/flutter_svg_filter.dart';

import 'svg_filter_lab_state.dart';

/// Holds the user's filter settings for the whole lab.
///
/// Every setter clamps its input via [clampSlider] so a stray value from a
/// gesture or a test can never push a filter parameter out of range. No
/// animation frames are emitted here — see [SvgFilterLabState] for why.
class SvgFilterLabCubit extends Cubit<SvgFilterLabState> {
  SvgFilterLabCubit() : super(const SvgFilterLabState());

  /// Clamps a raw slider value into `[min, max]`, mapping NaN to [min].
  /// Exposed and pure so it can be unit tested directly.
  static double clampSlider(double value, double min, double max) {
    if (value.isNaN) return min;
    return value.clamp(min, max).toDouble();
  }

  // --- Native blur ---
  void setSigmaX(double v) => emit(state.copyWith(sigmaX: clampSlider(v, 0, 30)));
  void setSigmaY(double v) => emit(state.copyWith(sigmaY: clampSlider(v, 0, 30)));
  void setBlurTileMode(TileMode mode) => emit(state.copyWith(blurTileMode: mode));
  void setBlurShowOriginal(bool v) => emit(state.copyWith(blurShowOriginal: v));
  void setBlurEnabled(bool v) => emit(state.copyWith(blurEnabled: v));

  // --- Gooey ---
  void setGooeyBlur(double v) => emit(state.copyWith(gooeyBlur: clampSlider(v, 0, 30)));
  void setAlphaGain(double v) => emit(state.copyWith(alphaGain: clampSlider(v, 1, 30)));
  void setAlphaThreshold(double v) =>
      emit(state.copyWith(alphaThreshold: clampSlider(v, -12, 0)));
  void setBlobRadius(double v) => emit(state.copyWith(blobRadius: clampSlider(v, 12, 70)));
  void setBlobSpacing(double v) =>
      emit(state.copyWith(blobSpacing: clampSlider(v, 0, 140)));
  void setGooeyShowSource(bool v) => emit(state.copyWith(gooeyShowSource: v));
  void setGooeyAutoAnimate(bool v) => emit(state.copyWith(gooeyAutoAnimate: v));

  // --- Color filter ---
  void setBrightness(double v) =>
      emit(state.copyWith(brightness: clampSlider(v, 0, 2), presetIndex: 0));
  void setContrast(double v) =>
      emit(state.copyWith(contrast: clampSlider(v, 0, 2), presetIndex: 0));
  void setSaturation(double v) =>
      emit(state.copyWith(saturation: clampSlider(v, 0, 2), presetIndex: 0));
  void setWarmth(double v) =>
      emit(state.copyWith(warmth: clampSlider(v, -60, 60), presetIndex: 0));
  void setFade(double v) => emit(state.copyWith(fade: clampSlider(v, 0, 1), presetIndex: 0));
  void setSepia(double v) => emit(state.copyWith(sepia: clampSlider(v, 0, 1), presetIndex: 0));
  void setGrayscale(bool v) => emit(state.copyWith(grayscale: v, presetIndex: 0));
  void setROffset(double v) =>
      emit(state.copyWith(rOffset: clampSlider(v, -80, 80), presetIndex: 0));
  void setGOffset(double v) =>
      emit(state.copyWith(gOffset: clampSlider(v, -80, 80), presetIndex: 0));
  void setBOffset(double v) =>
      emit(state.copyWith(bOffset: clampSlider(v, -80, 80), presetIndex: 0));
  void setColorSource(ColorSource source) => emit(state.copyWith(colorSource: source));

  /// Applies preset [index] from [PhotoFilterPreset.all], populating every
  /// colour slider so the UI reflects the preset.
  void applyPreset(int index) {
    if (index < 0 || index >= PhotoFilterPreset.all.length) return;
    final PhotoFilterPreset p = PhotoFilterPreset.all[index];
    emit(state.copyWith(
      presetIndex: index,
      brightness: p.brightness,
      contrast: p.contrast,
      saturation: p.saturation,
      warmth: p.warmth,
      fade: p.fade,
      sepia: p.sepia,
      grayscale: p.grayscale,
      rOffset: p.rOffset,
      gOffset: p.gOffset,
      bOffset: p.bOffset,
    ));
  }

  /// Resets every colour-correction control back to identity.
  void resetColorFilter() {
    const SvgFilterLabState d = SvgFilterLabState();
    emit(state.copyWith(
      presetIndex: 0,
      brightness: d.brightness,
      contrast: d.contrast,
      saturation: d.saturation,
      warmth: d.warmth,
      fade: d.fade,
      sepia: d.sepia,
      grayscale: d.grayscale,
      rOffset: d.rOffset,
      gOffset: d.gOffset,
      bOffset: d.bOffset,
    ));
  }

  // --- Glass ---
  void setGlassBlur(double v) => emit(state.copyWith(glassBlur: clampSlider(v, 0, 30)));
  void setGlassOpacity(double v) => emit(state.copyWith(glassOpacity: clampSlider(v, 0, 1)));
  void setGlassSaturation(double v) =>
      emit(state.copyWith(glassSaturation: clampSlider(v, 0, 2)));
  void setGlassBorderOpacity(double v) =>
      emit(state.copyWith(glassBorderOpacity: clampSlider(v, 0, 1)));
  void setGlassBorderRadius(double v) =>
      emit(state.copyWith(glassBorderRadius: clampSlider(v, 0, 60)));
  void setGlassShadowBlur(double v) =>
      emit(state.copyWith(glassShadowBlur: clampSlider(v, 0, 60)));
  void setGlassHighlight(double v) => emit(state.copyWith(glassHighlight: clampSlider(v, 0, 1)));
  void setGlassMode(GlassFilterMode mode) => emit(state.copyWith(glassMode: mode));

  // --- Shader ---
  void setShaderEnabled(bool v) => emit(state.copyWith(shaderEnabled: v));
  void setShaderEffect(ShaderEffect effect) => emit(state.copyWith(shaderEffect: effect));
  void setIntensity(double v) => emit(state.copyWith(intensity: clampSlider(v, 0, 40)));
  void setSpeed(double v) => emit(state.copyWith(speed: clampSlider(v, 0, 4)));
  void setNoiseScale(double v) => emit(state.copyWith(noiseScale: clampSlider(v, 1, 20)));
  void setDisplacementScale(double v) =>
      emit(state.copyWith(displacementScale: clampSlider(v, 0, 60)));
  void setTouchInfluence(double v) => emit(state.copyWith(touchInfluence: clampSlider(v, 0, 80)));
  void setGrain(double v) => emit(state.copyWith(grain: clampSlider(v, 0, 0.5)));
  void setShaderAutoAnimate(bool v) => emit(state.copyWith(shaderAutoAnimate: v));

  /// Updates the touch point used by the shader/gooey drag. Not clamped here —
  /// the widget passes local coordinates already bounded to its box.
  void setTouchPosition(Offset p) => emit(state.copyWith(touchPosition: p));
}

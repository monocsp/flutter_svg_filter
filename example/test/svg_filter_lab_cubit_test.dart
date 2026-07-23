import 'package:flutter_test/flutter_test.dart';
import 'package:svg_filter_lab_example/features/svg_filter_lab/state/svg_filter_lab_cubit.dart';
import 'package:svg_filter_lab_example/features/svg_filter_lab/state/svg_filter_lab_state.dart';

void main() {
  group('clampSlider', () {
    test('clamps below min and above max', () {
      expect(SvgFilterLabCubit.clampSlider(-5, 0, 30), 0);
      expect(SvgFilterLabCubit.clampSlider(100, 0, 30), 30);
      expect(SvgFilterLabCubit.clampSlider(12, 0, 30), 12);
    });

    test('maps NaN to min', () {
      expect(SvgFilterLabCubit.clampSlider(double.nan, 1, 5), 1);
    });
  });

  group('SvgFilterLabCubit', () {
    late SvgFilterLabCubit cubit;
    setUp(() => cubit = SvgFilterLabCubit());
    tearDown(() => cubit.close());

    test('starts at documented defaults', () {
      const SvgFilterLabState s = SvgFilterLabState();
      expect(s.sigmaX, 0);
      expect(s.brightness, 1);
      expect(s.contrast, 1);
      expect(s.saturation, 1);
      expect(s.gooeyBlur, 10);
      expect(s.alphaGain, 18);
      expect(s.alphaThreshold, -7);
      expect(s.shaderEnabled, false);
    });

    test('setSigmaX clamps to 0..30', () {
      cubit.setSigmaX(999);
      expect(cubit.state.sigmaX, 30);
      cubit.setSigmaX(-10);
      expect(cubit.state.sigmaX, 0);
    });

    test('adjusting a colour slider drops the preset selection to Original', () {
      cubit.applyPreset(3); // High Contrast
      expect(cubit.state.presetIndex, 3);
      cubit.setBrightness(1.2);
      expect(cubit.state.presetIndex, 0);
      expect(cubit.state.brightness, 1.2);
    });

    test('applyPreset populates every colour field', () {
      cubit.applyPreset(1); // Warm Film
      expect(cubit.state.presetIndex, 1);
      expect(cubit.state.warmth, isNot(0));
      expect(cubit.state.contrast, isNot(1));
    });

    test('applyPreset ignores out-of-range indices', () {
      final SvgFilterLabState before = cubit.state;
      cubit.applyPreset(99);
      expect(cubit.state, before);
    });

    test('resetColorFilter returns colour fields to identity defaults', () {
      cubit.applyPreset(4); // Black & White
      cubit.setWarmth(40);
      cubit.resetColorFilter();
      expect(cubit.state.brightness, 1);
      expect(cubit.state.contrast, 1);
      expect(cubit.state.saturation, 1);
      expect(cubit.state.warmth, 0);
      expect(cubit.state.grayscale, false);
      expect(cubit.state.presetIndex, 0);
    });

    test('setTouchPosition stores the offset unchanged', () {
      cubit.setTouchPosition(const Offset(120, 40));
      expect(cubit.state.touchPosition, const Offset(120, 40));
    });

    test('setAlphaThreshold clamps to -12..0', () {
      cubit.setAlphaThreshold(5);
      expect(cubit.state.alphaThreshold, 0);
      cubit.setAlphaThreshold(-99);
      expect(cubit.state.alphaThreshold, -12);
    });
  });
}

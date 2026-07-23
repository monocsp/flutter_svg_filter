import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg_filter/flutter_svg_filter.dart';

import '../../state/svg_filter_lab_cubit.dart';
import '../../state/svg_filter_lab_state.dart';
import 'filter_control_slider.dart';
import 'filter_section_card.dart';

/// Section 6 — Glassmorphism. Compares `BackdropFilter` (filters what is
/// *behind* the card) with `ImageFiltered` (filters the card's *own* child).
/// A `ClipRRect` keeps the blur inside the card instead of leaking to the edges.
class GlassEffectDemo extends StatelessWidget {
  const GlassEffectDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final SvgFilterLabCubit cubit = context.read<SvgFilterLabCubit>();
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        FilterSectionCard(
          title: 'Glassmorphism',
          description: 'BackdropFilter는 카드 "뒤" 배경을 필터링하고, ImageFiltered는 카드 '
              '자신의 자식을 필터링합니다. 모드를 바꿔 차이를 확인하세요. 채도는 '
              'ColorFilter를 ImageFilter로 합성(compose)해 배경에 함께 적용합니다.',
          child: BlocBuilder<SvgFilterLabCubit, SvgFilterLabState>(
            buildWhen: _glassChanged,
            builder: (BuildContext context, SvgFilterLabState s) {
              return Column(
                children: <Widget>[
                  SizedBox(
                    height: 260,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          const _ColorfulBackground(),
                          Center(child: _GlassCard(state: s)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ModeHint(mode: s.glassMode),
                ],
              );
            },
          ),
        ),
        _GlassModeToggle(cubit: cubit),
        _GlassControls(cubit: cubit),
      ],
    );
  }

  static bool _glassChanged(SvgFilterLabState a, SvgFilterLabState b) =>
      a.glassBlur != b.glassBlur ||
      a.glassOpacity != b.glassOpacity ||
      a.glassSaturation != b.glassSaturation ||
      a.glassBorderOpacity != b.glassBorderOpacity ||
      a.glassBorderRadius != b.glassBorderRadius ||
      a.glassShadowBlur != b.glassShadowBlur ||
      a.glassHighlight != b.glassHighlight ||
      a.glassMode != b.glassMode;
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.state});
  final SvgFilterLabState state;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(state.glassBorderRadius);
    // Blur + saturation composed into one ImageFilter (ColorFilter implements
    // ImageFilter, so it can be the outer stage of a compose).
    final ui.ImageFilter filter = ui.ImageFilter.compose(
      outer: ui.ColorFilter.matrix(
        ColorMatrixUtils.saturation(state.glassSaturation),
      ),
      inner: ui.ImageFilter.blur(
        sigmaX: state.glassBlur,
        sigmaY: state.glassBlur,
        tileMode: ui.TileMode.clamp,
      ),
    );

    final BoxDecoration tint = BoxDecoration(
      color: Colors.white.withValues(alpha: state.glassOpacity),
      borderRadius: radius,
      border: Border.all(
        color: Colors.white.withValues(alpha: state.glassBorderOpacity),
        width: 1.5,
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Colors.white.withValues(alpha: state.glassHighlight),
          Colors.white.withValues(alpha: 0),
        ],
      ),
    );

    const double w = 190;
    const double h = 130;

    final Widget clippedFilter = ClipRRect(
      borderRadius: radius,
      child: state.glassMode == GlassFilterMode.backdropFilter
          // Filters the BACKGROUND behind the card.
          ? BackdropFilter(
              filter: filter,
              child: Container(
                width: w,
                height: h,
                decoration: tint,
                alignment: Alignment.center,
                child: const _GlassLabel('BackdropFilter'),
              ),
            )
          // Filters the card's OWN child (a colourful pattern), not the bg.
          : ImageFiltered(
              imageFilter: filter,
              child: const SizedBox(
                width: w,
                height: h,
                child: _ColorfulBackground(compact: true),
              ),
            ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: state.glassShadowBlur,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: state.glassMode == GlassFilterMode.imageFiltered
          ? Stack(
              alignment: Alignment.center,
              children: <Widget>[
                clippedFilter,
                Container(
                  width: w,
                  height: h,
                  decoration: tint,
                  alignment: Alignment.center,
                  child: const _GlassLabel('ImageFiltered'),
                ),
              ],
            )
          : clippedFilter,
    );
  }
}

class _GlassLabel extends StatelessWidget {
  const _GlassLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        shadows: <Shadow>[Shadow(blurRadius: 6, color: Colors.black54)],
      ),
    );
  }
}

/// A colourful gradient + blobs backdrop, so the blur is clearly visible.
class _ColorfulBackground extends StatelessWidget {
  const _ColorfulBackground({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final double s = compact ? 0.6 : 1.0;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF2A2A72), Color(0xFF009FFD), Color(0xFFFF6A88)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 20 * s,
            top: 24 * s,
            child: _blob(70 * s, const Color(0xFFFFD54F)),
          ),
          Positioned(
            right: 24 * s,
            top: 40 * s,
            child: _blob(56 * s, const Color(0xFF69F0AE)),
          ),
          Positioned(
            left: 60 * s,
            bottom: 20 * s,
            child: _blob(90 * s, const Color(0xFFFF80AB)),
          ),
        ],
      ),
    );
  }

  Widget _blob(double d, Color c) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );
}

class _ModeHint extends StatelessWidget {
  const _ModeHint({required this.mode});
  final GlassFilterMode mode;

  @override
  Widget build(BuildContext context) {
    final String text = mode == GlassFilterMode.backdropFilter
        ? 'BackdropFilter: 카드 뒤 배경(블롭)이 흐려집니다. 카드 내용은 선명합니다.'
        : 'ImageFiltered: 카드 자신의 패턴이 흐려지고, 배경은 선명하게 유지됩니다.';
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _GlassModeToggle extends StatelessWidget {
  const _GlassModeToggle({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '모드',
      child: BlocSelector<SvgFilterLabCubit, SvgFilterLabState, GlassFilterMode>(
        selector: (SvgFilterLabState s) => s.glassMode,
        builder: (_, GlassFilterMode mode) =>
            SegmentedButton<GlassFilterMode>(
          segments: const <ButtonSegment<GlassFilterMode>>[
            ButtonSegment<GlassFilterMode>(
                value: GlassFilterMode.backdropFilter,
                label: Text('BackdropFilter')),
            ButtonSegment<GlassFilterMode>(
                value: GlassFilterMode.imageFiltered,
                label: Text('ImageFiltered')),
          ],
          selected: <GlassFilterMode>{mode},
          onSelectionChanged: (Set<GlassFilterMode> s) =>
              cubit.setGlassMode(s.first),
        ),
      ),
    );
  }
}

class _GlassControls extends StatelessWidget {
  const _GlassControls({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '컨트롤',
      child: Column(
        children: <Widget>[
          _s(context, 'Background blur', (SvgFilterLabState s) => s.glassBlur, 0,
              30, cubit.setGlassBlur),
          _s(context, 'Card opacity', (SvgFilterLabState s) => s.glassOpacity, 0,
              1, cubit.setGlassOpacity),
          _s(context, 'Saturation', (SvgFilterLabState s) => s.glassSaturation, 0,
              2, cubit.setGlassSaturation),
          _s(context, 'Border opacity',
              (SvgFilterLabState s) => s.glassBorderOpacity, 0, 1,
              cubit.setGlassBorderOpacity),
          _s(context, 'Border radius',
              (SvgFilterLabState s) => s.glassBorderRadius, 0, 60,
              cubit.setGlassBorderRadius),
          _s(context, 'Shadow blur', (SvgFilterLabState s) => s.glassShadowBlur, 0,
              60, cubit.setGlassShadowBlur),
          _s(context, 'Highlight', (SvgFilterLabState s) => s.glassHighlight, 0, 1,
              cubit.setGlassHighlight),
        ],
      ),
    );
  }

  Widget _s(
    BuildContext context,
    String label,
    double Function(SvgFilterLabState) sel,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return BlocSelector<SvgFilterLabCubit, SvgFilterLabState, double>(
      selector: sel,
      builder: (_, double v) => FilterControlSlider(
        label: label,
        value: v,
        min: min,
        max: max,
        onChanged: onChanged,
      ),
    );
  }
}

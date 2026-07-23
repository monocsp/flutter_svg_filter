import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../lab_assets.dart';
import '../../state/svg_filter_lab_cubit.dart';
import '../../state/svg_filter_lab_state.dart';
import 'filter_control_slider.dart';
import 'filter_section_card.dart';

/// Section 3 — replaces SVG `feGaussianBlur` with Flutter's native
/// `ImageFilter.blur`. The SVG is parsed exactly once (held as a field); only
/// the `ImageFilter` changes as the sliders move, wrapped in a
/// `RepaintBoundary` so nothing outside the preview repaints.
class NativeBlurDemo extends StatefulWidget {
  const NativeBlurDemo({super.key});

  @override
  State<NativeBlurDemo> createState() => _NativeBlurDemoState();
}

class _NativeBlurDemoState extends State<NativeBlurDemo> {
  // Built once, reused across every rebuild -> no per-frame re-parse.
  late final Widget _svg = SvgPicture.asset(
    LabAssets.basicShapes,
    width: 220,
    height: 220,
  );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        FilterSectionCard(
          title: 'Native Gaussian Blur',
          description: 'ImageFiltered + dart:ui ImageFilter.blur. 슬라이더는 SVG를 다시 '
              '파싱하지 않고 필터 값만 갱신합니다. TileMode는 3.41에서 nullable이라 '
              '명시적으로 전달합니다.',
          child: Center(
            child: BlocSelector<SvgFilterLabCubit, SvgFilterLabState,
                (double, double, ui.TileMode, bool, bool)>(
              selector: (SvgFilterLabState s) =>
                  (s.sigmaX, s.sigmaY, s.blurTileMode, s.blurShowOriginal, s.blurEnabled),
              builder: (BuildContext context, (double, double, ui.TileMode, bool, bool) v) {
                final (double sx, double sy, ui.TileMode tile, bool showOriginal, bool enabled) = v;
                final Widget filtered = RepaintBoundary(
                  child: ImageFiltered(
                    enabled: enabled && (sx > 0 || sy > 0),
                    imageFilter:
                        ui.ImageFilter.blur(sigmaX: sx, sigmaY: sy, tileMode: tile),
                    child: _svg,
                  ),
                );
                if (!showOriginal) {
                  return _framed(filtered);
                }
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _labeled('원본', _framed(_svg)),
                    const SizedBox(width: 12),
                    _labeled('블러', _framed(filtered)),
                  ],
                );
              },
            ),
          ),
        ),
        _BlurControls(),
      ],
    );
  }

  Widget _framed(Widget child) => ColoredBox(
        color: const Color(0xFF12141C),
        child: Padding(padding: const EdgeInsets.all(6), child: child),
      );

  Widget _labeled(String label, Widget child) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[Text(label), const SizedBox(height: 4), child],
      );
}

class _BlurControls extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final SvgFilterLabCubit cubit = context.read<SvgFilterLabCubit>();
    return FilterSectionCard(
      title: '컨트롤',
      child: Column(
        children: <Widget>[
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, double>(
            selector: (SvgFilterLabState s) => s.sigmaX,
            builder: (_, double v) => FilterControlSlider(
              label: 'sigmaX',
              value: v,
              min: 0,
              max: 30,
              onChanged: cubit.setSigmaX,
            ),
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, double>(
            selector: (SvgFilterLabState s) => s.sigmaY,
            builder: (_, double v) => FilterControlSlider(
              label: 'sigmaY',
              value: v,
              min: 0,
              max: 30,
              onChanged: cubit.setSigmaY,
            ),
          ),
          const SizedBox(height: 8),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, ui.TileMode>(
            selector: (SvgFilterLabState s) => s.blurTileMode,
            builder: (_, ui.TileMode mode) => Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                children: <Widget>[
                  for (final ui.TileMode m in ui.TileMode.values)
                    ChoiceChip(
                      label: Text(m.name),
                      selected: m == mode,
                      onSelected: (_) => cubit.setBlurTileMode(m),
                    ),
                ],
              ),
            ),
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.blurEnabled,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('필터 적용'),
              value: v,
              onChanged: cubit.setBlurEnabled,
            ),
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.blurShowOriginal,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('원본 비교 표시'),
              value: v,
              onChanged: cubit.setBlurShowOriginal,
            ),
          ),
        ],
      ),
    );
  }
}

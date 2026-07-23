import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_svg_filter/flutter_svg_filter.dart';

import '../../lab_assets.dart';
import '../../state/svg_filter_lab_cubit.dart';
import '../../state/svg_filter_lab_state.dart';
import 'filter_control_slider.dart';
import 'filter_section_card.dart';

/// Section 5 — real-time colour correction via `ColorFilter.matrix`, applied to
/// either the test photo or the SVG illustration. The matrix is composed by the
/// package's [FilterMatrixBuilder] (pipeline order fixed + unit tested).
class ColorFilterDemo extends StatefulWidget {
  const ColorFilterDemo({super.key});

  @override
  State<ColorFilterDemo> createState() => _ColorFilterDemoState();
}

class _ColorFilterDemoState extends State<ColorFilterDemo> {
  // Cached sources so recomputing the matrix never re-decodes / re-parses.
  late final Widget _photo = Image.asset(
    LabAssets.testPhoto,
    width: 300,
    height: 200,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const SizedBox(
      width: 300,
      height: 200,
      child: Center(child: Text('test_photo.jpg 없음')),
    ),
  );
  late final Widget _svg = SvgPicture.asset(
    LabAssets.basicShapes,
    width: 220,
    height: 220,
  );

  @override
  Widget build(BuildContext context) {
    final SvgFilterLabCubit cubit = context.read<SvgFilterLabCubit>();
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        FilterSectionCard(
          title: '색보정 · Instagram 필터',
          description: 'ColorFilter.matrix는 곱셈부는 0..1, 오프셋 열은 0..255 단위입니다. '
              '여러 조정은 정해진 순서로 행렬 곱셈되어 하나의 행렬로 합쳐집니다.',
          trailing: TextButton.icon(
            onPressed: cubit.resetColorFilter,
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Reset'),
          ),
          child: Column(
            children: <Widget>[
              _SourceToggle(cubit: cubit),
              const SizedBox(height: 10),
              Center(
                child: BlocBuilder<SvgFilterLabCubit, SvgFilterLabState>(
                  buildWhen: _colorChanged,
                  builder: (BuildContext context, SvgFilterLabState s) {
                    final ui.ColorFilter filter = ui.ColorFilter.matrix(
                      FilterMatrixBuilder.fromValues(
                        brightness: s.brightness,
                        contrast: s.contrast,
                        saturation: s.saturation,
                        warmth: s.warmth,
                        fade: s.fade,
                        sepia: s.sepia,
                        grayscale: s.grayscale,
                        rOffset: s.rOffset,
                        gOffset: s.gOffset,
                        bOffset: s.bOffset,
                      ),
                    );
                    return RepaintBoundary(
                      child: ColoredBox(
                        color: const Color(0xFF12141C),
                        child: ColorFiltered(
                          colorFilter: filter,
                          child: s.colorSource == ColorSource.photo ? _photo : _svg,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        _PresetRow(cubit: cubit),
        _ColorControls(cubit: cubit),
      ],
    );
  }

  static bool _colorChanged(SvgFilterLabState a, SvgFilterLabState b) =>
      a.brightness != b.brightness ||
      a.contrast != b.contrast ||
      a.saturation != b.saturation ||
      a.warmth != b.warmth ||
      a.fade != b.fade ||
      a.sepia != b.sepia ||
      a.grayscale != b.grayscale ||
      a.rOffset != b.rOffset ||
      a.gOffset != b.gOffset ||
      a.bOffset != b.bOffset ||
      a.colorSource != b.colorSource;
}

class _SourceToggle extends StatelessWidget {
  const _SourceToggle({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SvgFilterLabCubit, SvgFilterLabState, ColorSource>(
      selector: (SvgFilterLabState s) => s.colorSource,
      builder: (_, ColorSource source) => SegmentedButton<ColorSource>(
        segments: const <ButtonSegment<ColorSource>>[
          ButtonSegment<ColorSource>(
              value: ColorSource.photo, label: Text('사진'), icon: Icon(Icons.photo)),
          ButtonSegment<ColorSource>(
              value: ColorSource.svg, label: Text('SVG'), icon: Icon(Icons.image)),
        ],
        selected: <ColorSource>{source},
        onSelectionChanged: (Set<ColorSource> sel) => cubit.setColorSource(sel.first),
      ),
    );
  }
}

class _PresetRow extends StatelessWidget {
  const _PresetRow({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '프리셋',
      child: BlocSelector<SvgFilterLabCubit, SvgFilterLabState, int>(
        selector: (SvgFilterLabState s) => s.presetIndex,
        builder: (_, int selected) => Wrap(
          spacing: 8,
          children: <Widget>[
            for (int i = 0; i < PhotoFilterPreset.all.length; i++)
              ChoiceChip(
                label: Text(PhotoFilterPreset.all[i].label),
                selected: i == selected,
                onSelected: (_) => cubit.applyPreset(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _ColorControls extends StatelessWidget {
  const _ColorControls({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '컨트롤',
      child: Column(
        children: <Widget>[
          _s(context, 'Brightness', (SvgFilterLabState s) => s.brightness, 0, 2,
              cubit.setBrightness),
          _s(context, 'Contrast', (SvgFilterLabState s) => s.contrast, 0, 2,
              cubit.setContrast),
          _s(context, 'Saturation', (SvgFilterLabState s) => s.saturation, 0, 2,
              cubit.setSaturation),
          _s(context, 'Warmth', (SvgFilterLabState s) => s.warmth, -60, 60,
              cubit.setWarmth),
          _s(context, 'Fade', (SvgFilterLabState s) => s.fade, 0, 1, cubit.setFade),
          _s(context, 'Sepia', (SvgFilterLabState s) => s.sepia, 0, 1, cubit.setSepia),
          _s(context, 'R offset', (SvgFilterLabState s) => s.rOffset, -80, 80,
              cubit.setROffset),
          _s(context, 'G offset', (SvgFilterLabState s) => s.gOffset, -80, 80,
              cubit.setGOffset),
          _s(context, 'B offset', (SvgFilterLabState s) => s.bOffset, -80, 80,
              cubit.setBOffset),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.grayscale,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Grayscale'),
              value: v,
              onChanged: cubit.setGrayscale,
            ),
          ),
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

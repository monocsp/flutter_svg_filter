import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg_filter/flutter_svg_filter.dart';

import '../../state/svg_filter_lab_cubit.dart';
import '../../state/svg_filter_lab_state.dart';
import 'filter_control_slider.dart';
import 'filter_section_card.dart';
import 'gooey_blob_painter.dart';

const double _kStage = 300;
const Color _kBlob = Color(0xFF38E1B0);

/// Section 4 — a real Flutter gooey/metaball effect: blobs → Gaussian blur →
/// alpha contrast. One blob follows the finger; drag it near the others to see
/// the sticky link form and break. No SVG filter involved.
class GooeyEffectDemo extends StatefulWidget {
  const GooeyEffectDemo({super.key});

  @override
  State<GooeyEffectDemo> createState() => _GooeyEffectDemoState();
}

class _GooeyEffectDemoState extends State<GooeyEffectDemo>
    with SingleTickerProviderStateMixin {
  // Constructed eagerly in initState so the Ticker is created in a valid
  // element context and dispose() never lazily builds it during teardown.
  late final AnimationController _controller;
  final ValueNotifier<Offset?> _drag = ValueNotifier<Offset?>(null);
  late final Listenable _repaint;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _repaint = Listenable.merge(<Listenable>[_controller, _drag]);
    if (context.read<SvgFilterLabCubit>().state.gooeyAutoAnimate) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _drag.dispose();
    super.dispose();
  }

  void _setAnimate(bool on) {
    if (on) {
      _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  void _onDrag(Offset local) {
    _drag.value = Offset(
      local.dx.clamp(0.0, _kStage),
      local.dy.clamp(0.0, _kStage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SvgFilterLabCubit cubit = context.read<SvgFilterLabCubit>();
    return BlocListener<SvgFilterLabCubit, SvgFilterLabState>(
      listenWhen: (SvgFilterLabState a, SvgFilterLabState b) =>
          a.gooeyAutoAnimate != b.gooeyAutoAnimate,
      listener: (_, SvgFilterLabState s) => _setAnimate(s.gooeyAutoAnimate),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: <Widget>[
          FilterSectionCard(
            title: 'Gooey / Metaball',
            description: 'ColorFiltered(알파 대비) → ImageFiltered(블러) → Blob 레이어. '
                '블러가 먼저, 알파 대비가 나중입니다. 초록 Blob 하나를 드래그해 보세요.',
            child: Center(
              child: BlocSelector<SvgFilterLabCubit, SvgFilterLabState,
                  (double, double, double, double, double, bool, bool)>(
                selector: (SvgFilterLabState s) => (
                  s.gooeyBlur,
                  s.alphaGain,
                  s.alphaThreshold,
                  s.blobRadius,
                  s.blobSpacing,
                  s.gooeyShowSource,
                  s.gooeyAutoAnimate,
                ),
                builder: (BuildContext context, (double, double, double, double, double, bool, bool) v) {
                  final (double blur, double gain, double threshold, double radius,
                      double spacing, bool showSource, bool animate) = v;
                  // Offset column is 0..255, so the SVG-style -7 threshold is *255.
                  final ui.ColorFilter gooey = ui.ColorFilter.matrix(
                    ColorMatrixUtils.gooeyAlpha(
                      gain: gain,
                      offset: threshold * kColorMatrixOffsetScale,
                    ),
                  );
                  return GestureDetector(
                    onPanStart: (DragStartDetails d) => _onDrag(d.localPosition),
                    onPanUpdate: (DragUpdateDetails d) => _onDrag(d.localPosition),
                    child: ClipRect(
                      child: SizedBox(
                        width: _kStage,
                        height: _kStage,
                        child: ColoredBox(
                          color: const Color(0xFF0E1016),
                          child: Stack(
                            children: <Widget>[
                              ColorFiltered(
                                colorFilter: gooey,
                                child: ImageFiltered(
                                  imageFilter: ui.ImageFilter.blur(
                                    sigmaX: blur,
                                    sigmaY: blur,
                                    tileMode: ui.TileMode.decal,
                                  ),
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      size: const Size.square(_kStage),
                                      painter: GooeyBlobPainter(
                                        repaint: _repaint,
                                        t: _controller,
                                        drag: _drag,
                                        radius: radius,
                                        spacing: spacing,
                                        animate: animate,
                                        color: _kBlob,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (showSource)
                                RepaintBoundary(
                                  child: CustomPaint(
                                    size: const Size.square(_kStage),
                                    painter: GooeyBlobPainter(
                                      repaint: _repaint,
                                      t: _controller,
                                      drag: _drag,
                                      radius: radius,
                                      spacing: spacing,
                                      animate: animate,
                                      color: _kBlob,
                                      outlineOnly: true,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          _GooeyControls(cubit: cubit, onResetDrag: () => _drag.value = null),
        ],
      ),
    );
  }
}

class _GooeyControls extends StatelessWidget {
  const _GooeyControls({required this.cubit, required this.onResetDrag});

  final SvgFilterLabCubit cubit;
  final VoidCallback onResetDrag;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '컨트롤',
      trailing: TextButton.icon(
        onPressed: onResetDrag,
        icon: const Icon(Icons.restart_alt, size: 18),
        label: const Text('드래그 초기화'),
      ),
      child: Column(
        children: <Widget>[
          _slider(context, 'Blur', (SvgFilterLabState s) => s.gooeyBlur, 0, 30,
              cubit.setGooeyBlur),
          _slider(context, 'Alpha gain', (SvgFilterLabState s) => s.alphaGain, 1,
              30, cubit.setAlphaGain),
          _slider(context, 'Alpha threshold (SVG 단위)',
              (SvgFilterLabState s) => s.alphaThreshold, -12, 0, cubit.setAlphaThreshold),
          _slider(context, 'Blob 크기', (SvgFilterLabState s) => s.blobRadius, 12,
              70, cubit.setBlobRadius),
          _slider(context, 'Blob 간 거리', (SvgFilterLabState s) => s.blobSpacing, 0,
              140, cubit.setBlobSpacing),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.gooeyShowSource,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('원본(소스) 레이어 표시'),
              value: v,
              onChanged: cubit.setGooeyShowSource,
            ),
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.gooeyAutoAnimate,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('자동 애니메이션'),
              value: v,
              onChanged: cubit.setGooeyAutoAnimate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _slider(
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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/svg_filter_lab_cubit.dart';
import '../../state/svg_filter_lab_state.dart';
import 'filter_section_card.dart';
import 'shader_runtime.dart';
import 'status_chip.dart';

/// Section 8 — a lightweight performance read-out. Registers a single
/// [TimingsCallback] (stored in a field and removed with the same reference in
/// [dispose], as the framework asserts) and shows rolling build/raster times.
class PerformanceInfoPanel extends StatefulWidget {
  const PerformanceInfoPanel({super.key});

  @override
  State<PerformanceInfoPanel> createState() => _PerformanceInfoPanelState();
}

class _PerformanceInfoPanelState extends State<PerformanceInfoPanel> {
  late final TimingsCallback _cb;
  final List<double> _build = <double>[];
  final List<double> _raster = <double>[];
  int _jank = 0;
  static const int _window = 90;
  // Throttle UI updates: keep accumulating every frame, but only rebuild ~2x/s.
  // Otherwise setState() inside the timings callback would schedule a frame,
  // whose timings re-enter this callback — a self-sustaining 60fps rebuild loop
  // that both wastes power and inflates the numbers this panel reports.
  DateTime _lastUi = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _cb = _onTimings;
    WidgetsBinding.instance.addTimingsCallback(_cb);
  }

  @override
  void dispose() {
    // Remove the SAME reference exactly once.
    WidgetsBinding.instance.removeTimingsCallback(_cb);
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final FrameTiming t in timings) {
      final double b = t.buildDuration.inMicroseconds / 1000.0;
      final double r = t.rasterDuration.inMicroseconds / 1000.0;
      _build.add(b);
      _raster.add(r);
      if (b > 16 || r > 16) _jank++;
    }
    while (_build.length > _window) {
      _build.removeAt(0);
    }
    while (_raster.length > _window) {
      _raster.removeAt(0);
    }
    final DateTime now = DateTime.now();
    if (mounted && now.difference(_lastUi) >= const Duration(milliseconds: 500)) {
      _lastUi = now;
      setState(() {});
    }
  }

  double _avg(List<double> xs) =>
      xs.isEmpty ? 0 : xs.reduce((double a, double b) => a + b) / xs.length;

  double _max(List<double> xs) =>
      xs.isEmpty ? 0 : xs.reduce((double a, double b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final bool impeller = ShaderRuntime.isImageFilterShaderSupported;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        FilterSectionCard(
          title: '환경',
          child: Column(
            children: <Widget>[
              _row('플랫폼', defaultTargetPlatform.name),
              _row('빌드 모드', kReleaseMode
                  ? 'release'
                  : kProfileMode
                      ? 'profile'
                      : 'debug (타이밍 값 과장됨)'),
              _chipRow(
                'Impeller (ImageFilter.shader)',
                impeller,
                impeller ? '켜짐(추정)' : '꺼짐/미지원',
              ),
              _row('Fragment Shader', 'Flutter 3.41 지원'),
              _row('SVG viewBox', 'basic_shapes.svg = 320 × 320'),
              _row('Shader 텍스처 해상도', '512 × 512 px (SvgRasterizer)'),
            ],
          ),
        ),
        FilterSectionCard(
          title: '활성 효과',
          child: BlocSelector<SvgFilterLabCubit, SvgFilterLabState,
              (bool, bool, bool)>(
            selector: (SvgFilterLabState s) =>
                (s.shaderEnabled, s.gooeyAutoAnimate, s.shaderAutoAnimate),
            builder: (_, (bool, bool, bool) v) {
              final (bool shader, bool gooeyAnim, bool shaderAnim) = v;
              return Column(
                children: <Widget>[
                  _chipRow('Shader 적용', shader, shader ? 'ON' : 'OFF'),
                  _chipRow('Gooey 애니메이션', gooeyAnim, gooeyAnim ? 'ON' : 'OFF'),
                  _chipRow('Shader 애니메이션', shaderAnim, shaderAnim ? 'ON' : 'OFF'),
                ],
              );
            },
          ),
        ),
        FilterSectionCard(
          title: 'Frame timing (SchedulerBinding)',
          description: '최근 $_window 프레임 평균입니다. 60Hz 기준 프레임 예산은 약 16.7ms이며, '
              'build 또는 raster가 이를 넘으면 jank로 집계합니다.',
          child: Column(
            children: <Widget>[
              _row('평균 build', '${_avg(_build).toStringAsFixed(2)} ms'),
              _row('평균 raster', '${_avg(_raster).toStringAsFixed(2)} ms'),
              _row('최대 build', '${_max(_build).toStringAsFixed(2)} ms'),
              _row('최대 raster', '${_max(_raster).toStringAsFixed(2)} ms'),
              _row('Jank 프레임 누계', '$_jank'),
            ],
          ),
        ),
        const FilterSectionCard(
          title: '정밀 측정 방법',
          child: Text(
            '정확한 수치는 다음으로 측정하세요:\n'
            '  flutter run --profile\n'
            '그 후 DevTools > Performance 에서 각 프레임의 UI(build)/Raster 구간과 '
            'shader compilation jank(첫 프레임 스파이크)를 확인합니다. '
            '디버그 빌드의 위 수치는 참고용입니다.',
            style: TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(k)),
            Text(v,
                style: const TextStyle(
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _chipRow(String k, bool ok, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(k)),
            StatusChip(
              status: ok ? RenderStatus.ok : RenderStatus.unsupported,
              text: text,
            ),
          ],
        ),
      );
}

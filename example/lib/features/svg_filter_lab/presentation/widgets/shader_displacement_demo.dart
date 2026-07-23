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
import 'shader_runtime.dart';
import 'shader_texture_painter.dart';
import 'status_chip.dart';

const double _kStage = 300;
const int _kTexturePx = 512;

/// Section 7 — fragment-shader distortion (turbulence displacement + film
/// grain), sampling a rasterised copy of the SVG. Every failure mode (Impeller
/// off, compile error, missing asset, raster failure, dispose-after-await) is
/// caught and degrades to a blur fallback instead of crashing.
class ShaderDisplacementDemo extends StatefulWidget {
  const ShaderDisplacementDemo({super.key});

  @override
  State<ShaderDisplacementDemo> createState() => _ShaderDisplacementDemoState();
}

class _ShaderDisplacementDemoState extends State<ShaderDisplacementDemo>
    with SingleTickerProviderStateMixin {
  final SvgRasterizer _rasterizer = SvgRasterizer(maxDimension: 1024);
  // Constructed eagerly in initState (not as a lazy `late final` initializer) so
  // the Ticker is created in a valid element context and dispose() never lazily
  // builds it during teardown.
  late final AnimationController _time;
  // 0..100 seconds; continuous so displacement flow does not snap on wrap.
  late final Animation<double> _seconds;
  final ValueNotifier<Offset> _touch =
      ValueNotifier<Offset>(const Offset(_kStage / 2, _kStage / 2));
  late final Listenable _repaint;

  ui.FragmentShader? _grainShader;
  ui.FragmentShader? _dispShader;
  ui.Image? _texture;
  String? _shaderError;
  String? _rasterError;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _time = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 100),
    );
    _seconds = _time.drive(Tween<double>(begin: 0, end: 100));
    _repaint = Listenable.merge(<Listenable>[_time, _touch]);
    _init();
    // Only run the ticker when the shader is both enabled AND animating —
    // otherwise the Ticker spins every frame while nothing subscribes to it.
    final SvgFilterLabState s = context.read<SvgFilterLabCubit>().state;
    if (s.shaderEnabled && s.shaderAutoAnimate) {
      _time.repeat();
    }
  }

  Future<void> _init() async {
    // Load shaders (never throws — returns an error string on failure).
    final ShaderLoadResult grain = await ShaderRuntime.load(LabAssets.grainShader);
    final ShaderLoadResult disp =
        await ShaderRuntime.load(LabAssets.displacementShader);
    if (!mounted) return;
    _grainShader = grain.program?.fragmentShader();
    _dispShader = disp.program?.fragmentShader();
    _shaderError = grain.error ?? disp.error;

    // Rasterise the SVG to feed the shader sampler.
    try {
      final ui.Image img = await _rasterizer.rasterize(
        assetName: LabAssets.basicShapes,
        width: _kTexturePx,
        height: _kTexturePx,
      );
      if (!mounted) return; // rasterizer.dispose() will free img
      _texture = img;
    } catch (e) {
      _rasterError = '$e';
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _time.dispose();
    _touch.dispose();
    _grainShader?.dispose();
    _dispShader?.dispose();
    _rasterizer.dispose(); // frees the cached texture image
    super.dispose();
  }

  void _setAnimate(bool on) => on ? _time.repeat() : _time.stop();

  void _onTouch(Offset local) {
    _touch.value = Offset(
      local.dx.clamp(0.0, _kStage),
      local.dy.clamp(0.0, _kStage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SvgFilterLabCubit cubit = context.read<SvgFilterLabCubit>();
    return BlocListener<SvgFilterLabCubit, SvgFilterLabState>(
      listenWhen: (SvgFilterLabState a, SvgFilterLabState b) =>
          a.shaderAutoAnimate != b.shaderAutoAnimate ||
          a.shaderEnabled != b.shaderEnabled,
      listener: (_, SvgFilterLabState s) =>
          _setAnimate(s.shaderEnabled && s.shaderAutoAnimate),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: <Widget>[
          FilterSectionCard(
            title: 'Shader Distortion',
            description: 'CustomPainter + Paint.shader 방식(Skia·Impeller 모두 동작)으로 '
                'SVG를 래스터화한 텍스처를 샘플링합니다. 미리보기를 드래그하면 uTouch가 '
                '갱신됩니다.',
            trailing: _SupportChip(
              shaderError: _shaderError,
              hasGrain: _grainShader != null,
              hasDisp: _dispShader != null,
            ),
            child: Center(child: _preview()),
          ),
          _ShaderControls(cubit: cubit),
        ],
      ),
    );
  }

  Widget _preview() {
    if (!_ready) {
      return const SizedBox(
        width: _kStage,
        height: _kStage,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return BlocSelector<SvgFilterLabCubit, SvgFilterLabState,
        (bool, ShaderEffect, double, double, double, double, double)>(
      selector: (SvgFilterLabState s) => (
        s.shaderEnabled,
        s.shaderEffect,
        s.speed,
        s.noiseScale,
        s.displacementScale,
        s.touchInfluence,
        s.grain,
      ),
      builder: (BuildContext context,
          (bool, ShaderEffect, double, double, double, double, double) v) {
        final (bool enabled, ShaderEffect effect, double speed, double noise,
            double disp, double touchInf, double grain) = v;

        if (!enabled) {
          return _stage(
            child: SvgPicture.asset(LabAssets.basicShapes,
                width: _kStage, height: _kStage),
            note: 'Shader 꺼짐 · 원본 SVG',
          );
        }

        final ui.FragmentShader? shader =
            effect == ShaderEffect.grain ? _grainShader : _dispShader;
        final ui.Image? tex = _texture;

        // Fallback path: no shader (Impeller off / compile fail) or no texture.
        if (shader == null || tex == null) {
          return _fallback(tex);
        }

        return GestureDetector(
          onPanStart: (DragStartDetails d) => _onTouch(d.localPosition),
          onPanUpdate: (DragUpdateDetails d) => _onTouch(d.localPosition),
          onTapDown: (TapDownDetails d) => _onTouch(d.localPosition),
          child: _stage(
            child: RepaintBoundary(
              child: CustomPaint(
                size: const Size.square(_kStage),
                painter: ShaderTexturePainter(
                  repaint: _repaint,
                  shader: shader,
                  image: tex,
                  effect: effect,
                  timeSeconds: _seconds,
                  speed: speed,
                  noiseScale: noise,
                  displacementScale: disp,
                  touchInfluence: touchInf,
                  grain: grain,
                  touch: _touch,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Shown when shaders can't run — a plain blur over the texture (or SVG).
  Widget _fallback(ui.Image? tex) {
    final Widget base = tex != null
        ? RawImage(image: tex, width: _kStage, height: _kStage)
        : SvgPicture.asset(LabAssets.basicShapes, width: _kStage, height: _kStage);
    return _stage(
      note: 'Shader 미지원/실패 → ImageFilter.blur 대체'
          '${_shaderError != null ? ' (${_shaderError!.split('\n').first})' : ''}'
          '${_rasterError != null ? ' · 래스터 실패' : ''}',
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
            sigmaX: 6, sigmaY: 6, tileMode: ui.TileMode.decal),
        child: base,
      ),
    );
  }

  Widget _stage({required Widget child, String? note}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: _kStage,
            height: _kStage,
            child: ColoredBox(color: const Color(0xFF0E1016), child: child),
          ),
        ),
        if (note != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(note, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _SupportChip extends StatelessWidget {
  const _SupportChip({
    required this.shaderError,
    required this.hasGrain,
    required this.hasDisp,
  });

  final String? shaderError;
  final bool hasGrain;
  final bool hasDisp;

  @override
  Widget build(BuildContext context) {
    if (hasGrain && hasDisp) {
      return const StatusChip(status: RenderStatus.ok, text: 'Shader 지원됨');
    }
    if (shaderError != null) {
      return const StatusChip(status: RenderStatus.unsupported, text: 'Fallback');
    }
    return const StatusChip(status: RenderStatus.info, text: '로딩');
  }
}

class _ShaderControls extends StatelessWidget {
  const _ShaderControls({required this.cubit});
  final SvgFilterLabCubit cubit;

  @override
  Widget build(BuildContext context) {
    return FilterSectionCard(
      title: '컨트롤',
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              const Text('ImageFilter.shader (Impeller) API: '),
              StatusChip(
                status: ShaderRuntime.isImageFilterShaderSupported
                    ? RenderStatus.ok
                    : RenderStatus.unsupported,
                text: ShaderRuntime.isImageFilterShaderSupported ? '지원' : '미지원',
              ),
            ],
          ),
          const SizedBox(height: 6),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.shaderEnabled,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Shader 적용'),
              value: v,
              onChanged: cubit.setShaderEnabled,
            ),
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, ShaderEffect>(
            selector: (SvgFilterLabState s) => s.shaderEffect,
            builder: (_, ShaderEffect e) => SegmentedButton<ShaderEffect>(
              segments: const <ButtonSegment<ShaderEffect>>[
                ButtonSegment<ShaderEffect>(
                    value: ShaderEffect.displacement,
                    label: Text('Displacement')),
                ButtonSegment<ShaderEffect>(
                    value: ShaderEffect.grain, label: Text('Grain')),
              ],
              selected: <ShaderEffect>{e},
              onSelectionChanged: (Set<ShaderEffect> s) =>
                  cubit.setShaderEffect(s.first),
            ),
          ),
          const SizedBox(height: 8),
          _s(context, 'Speed', (SvgFilterLabState s) => s.speed, 0, 4, cubit.setSpeed),
          // Effect-specific sliders.
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, ShaderEffect>(
            selector: (SvgFilterLabState s) => s.shaderEffect,
            builder: (BuildContext context, ShaderEffect e) {
              if (e == ShaderEffect.grain) {
                return _s(context, 'Intensity (grain)',
                    (SvgFilterLabState s) => s.grain, 0, 0.5, cubit.setGrain);
              }
              return Column(
                children: <Widget>[
                  _s(context, 'Displacement scale',
                      (SvgFilterLabState s) => s.displacementScale, 0, 60,
                      cubit.setDisplacementScale),
                  _s(context, 'Noise scale',
                      (SvgFilterLabState s) => s.noiseScale, 1, 20,
                      cubit.setNoiseScale),
                  _s(context, 'Touch influence',
                      (SvgFilterLabState s) => s.touchInfluence, 0, 80,
                      cubit.setTouchInfluence),
                ],
              );
            },
          ),
          BlocSelector<SvgFilterLabCubit, SvgFilterLabState, bool>(
            selector: (SvgFilterLabState s) => s.shaderAutoAnimate,
            builder: (_, bool v) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('애니메이션'),
              value: v,
              onChanged: cubit.setShaderAutoAnimate,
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
        valueFormatter: (double x) => x.toStringAsFixed(2),
      ),
    );
  }
}

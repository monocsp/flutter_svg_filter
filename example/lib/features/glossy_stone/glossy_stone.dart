import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../svg_filter_lab/lab_assets.dart';
import '../svg_filter_lab/presentation/widgets/shader_runtime.dart';
import 'gloss_painter.dart';

/// The rainbow-heart stone with a live glossy/sparkle effect.
///
/// Pipeline: the stone SVG (face removed) is pre-rasterised to a transparent
/// PNG, loaded as a [ui.Image] and run through `gloss.frag` (specular sweep +
/// random twinkles). The **face** is a separate PNG laid on top, unaffected by
/// the effect — exactly as requested: glossy applies to the stone only.
///
/// Fails soft: if the shader can't load/compile (e.g. Impeller off), it shows
/// the plain stone image instead of crashing.
class GlossyStone extends StatefulWidget {
  const GlossyStone({
    super.key,
    this.intensity = 0.6,
    this.sparkle = 0.95,
  });

  /// Specular-sweep strength.
  final double intensity;

  /// Sparkle strength.
  final double sparkle;

  @override
  State<GlossyStone> createState() => _GlossyStoneState();
}

class _GlossyStoneState extends State<GlossyStone>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time;
  late final Animation<double> _seconds;
  ui.FragmentShader? _shader;
  ui.Image? _stone;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Continuous, long-period time so the sweep/sparkles never snap on wrap.
    _time = AnimationController(vsync: this, duration: const Duration(seconds: 120))
      ..repeat();
    _seconds = _time.drive(Tween<double>(begin: 0, end: 120));
    _load();
  }

  Future<void> _load() async {
    final ShaderLoadResult res = await ShaderRuntime.load(LabAssets.glossShader);
    _shader = res.program?.fragmentShader();
    try {
      _stone = await _loadImage(LabAssets.stonePng);
    } catch (_) {
      // leave _stone null -> fallback path
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<ui.Image> _loadImage(String assetKey) async {
    final ByteData data = await rootBundle.load(assetKey);
    final ui.Codec codec =
        await ui.instantiateImageCodec(data.buffer.asUint8List());
    final ui.FrameInfo frame = await codec.getNextFrame();
    return frame.image;
  }

  @override
  void dispose() {
    _time.dispose();
    _shader?.dispose();
    _stone?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool glossy = _ready && _shader != null && _stone != null;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (glossy)
          RepaintBoundary(
            child: CustomPaint(
              painter: GlossPainter(
                repaint: _time,
                shader: _shader!,
                image: _stone!,
                timeSeconds: _seconds,
                intensity: widget.intensity,
                sparkle: widget.sparkle,
              ),
            ),
          )
        else
          // Fallback: plain stone (no gloss) while loading or if shader failed.
          Image.asset(LabAssets.stonePng, fit: BoxFit.fill),
        // Face overlay — always on top, never glossy. Same source canvas as the
        // stone, drawn with the same fill, so it aligns pixel-for-pixel.
        Image.asset(LabAssets.stoneFacePng, fit: BoxFit.fill),
      ],
    );
  }
}

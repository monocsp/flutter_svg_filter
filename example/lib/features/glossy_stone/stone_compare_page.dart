import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:full_svg_flutter/full_svg_flutter.dart';
import 'package:re_svg/re_svg.dart';

import '../svg_filter_lab/lab_assets.dart';
import 'glossy_stone.dart';
import 'webview_gem.dart';

/// Side-by-side comparison of the four ways to render the "stone":
/// 1. plain SVG (no gloss),
/// 2. WebView (real, animated SVG `<filter>` via the browser engine),
/// 3. re_svg (resvg / Rust — real but STATIC `feSpecularLighting`),
/// 4. Flutter native (a `gloss.frag` fragment shader).
class StoneComparePage extends StatelessWidget {
  const StoneComparePage({super.key});

  static const String routeName = '/debug/stone-compare';

  static const List<(String, String, Widget)> _tiles = <(String, String, Widget)>[
    (
      '① Plain SVG',
      '필터 없음 (원본)',
      FSvgPicture.asset(LabAssets.gemPlain, fit: BoxFit.contain),
    ),
    (
      '② WebView',
      '진짜 SVG filter + 애니',
      WebViewGem(),
    ),
    (
      '③ re_svg (resvg)',
      '진짜 specular · 조명 실시간 스윕',
      _AnimatedReSvgGem(),
    ),
    (
      '④ Flutter native',
      'gloss.frag 셰이더',
      GlossyStone(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('돌 렌더링 4종 비교')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.82,
        children: <Widget>[
          for (final (String title, String sub, Widget stone) in _tiles)
            _CompareTile(title: title, subtitle: sub, stone: stone),
        ],
      ),
    );
  }
}

/// Tile ③ — the stone rendered by **re_svg** (Rust `resvg` via FFI). Unlike
/// flutter_svg it honours real SVG `<filter>` primitives (incl.
/// `feSpecularLighting`), the same 3D specular gloss the browser runs.
///
/// resvg renders a single *static* frame — it ignores SMIL/CSS animation — so a
/// plain [SvgView] would look frozen and you couldn't tell the filter is even
/// running. To *prove* the specular is a live per-pixel computation (not a baked
/// highlight), we drive the animation from **Flutter**: every tick we rewrite
/// the light's `azimuth` (and the sparkles' opacity) in the SVG string and hand
/// the new string to [SvgView]. re_svg re-parses and re-renders through the real
/// resvg filter engine, so the glossy highlight visibly sweeps across the facets.
class _AnimatedReSvgGem extends StatefulWidget {
  const _AnimatedReSvgGem();

  @override
  State<_AnimatedReSvgGem> createState() => _AnimatedReSvgGemState();
}

class _AnimatedReSvgGemState extends State<_AnimatedReSvgGem> {
  String? _template; // gem_resvg.svg loaded once
  String? _data; // current frame's SVG string
  Timer? _timer;
  double _t = 0; // phase 0..1

  @override
  void initState() {
    super.initState();
    rootBundle.loadString(LabAssets.gemResvg).then((String svg) {
      if (!mounted) return;
      setState(() {
        _template = svg;
        _data = _frame(svg, 0);
      });
      // ~14 fps: enough to read the sweep, cheap enough for a live re-raster.
      _timer = Timer.periodic(const Duration(milliseconds: 70), _tick);
    });
  }

  void _tick(Timer timer) {
    _t = (_t + 0.02) % 1.0; // full loop ~3.5s
    final String next = _frame(_template!, _t);
    // Quantised, so identical frames don't trigger a needless re-raster.
    if (next != _data) setState(() => _data = next);
  }

  /// Rewrites the static SVG for phase [t]: sweeps the distant-light azimuth
  /// (200°→320°→200°) and pulses the sparkle group's opacity (twinkle).
  String _frame(String template, double t) {
    // Sweep the distant-light azimuth wide (60°→300°) so the real
    // feSpecularLighting highlight visibly travels across the facets — the proof
    // that resvg is recomputing the lighting filter live, not showing a still.
    // specularConstant/surfaceScale are nudged up from the asset's tasteful
    // baseline so the moving highlight reads clearly without blowing out to white.
    final double sweep = 60 + 240 * (0.5 - 0.5 * math.cos(2 * math.pi * t)); // 60..300
    final int az = (sweep / 3).round() * 3; // quantise to 3°
    final double tw = 0.2 + 0.8 * (0.5 - 0.5 * math.cos(2 * math.pi * (t * 2 % 1)));
    final double twq = (tw * 20).round() / 20; // quantise to 0.05
    return template
        .replaceAll('specularConstant=".6"', 'specularConstant="1.25"')
        .replaceAll('surfaceScale="3.2"', 'surfaceScale="5"')
        .replaceAll('azimuth="235"', 'azimuth="$az"')
        .replaceAll('opacity=".92"', 'opacity="$twq"');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return SvgView(data: data);
  }
}

class _CompareTile extends StatelessWidget {
  const _CompareTile({
    required this.title,
    required this.subtitle,
    required this.stone,
  });

  final String title;
  final String subtitle;
  final Widget stone;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                // Stamp-blue backdrop like the design, so the stone reads in
                // its "mailbox stamp" context.
                child: AspectRatio(
                  aspectRatio: 90 / 82,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6ECFB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: stone,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

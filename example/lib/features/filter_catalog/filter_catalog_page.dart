import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:re_svg/re_svg.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../glossy_stone/glossy_stone.dart';
import '../svg_filter_lab/lab_assets.dart';
import '../svg_filter_lab/presentation/widgets/shader_runtime.dart';

/// Scrollable, category-by-category comparison of **SVG `<filter>` effects**
/// rendered three ways, so you can judge — per effect — whether the same result
/// is reachable with a browser SVG filter, with re_svg (native SVG), and with
/// plain Flutter:
///
///  * **① SVG filter (WebView)** — the reference: a real browser filter stack.
///  * **② re_svg** — resvg (Rust) rendering the *same* SVG filter natively.
///  * **③ Flutter native** — the closest built-in (ImageFilter/ColorFilter/…)
///    or, where there is none, a fragment shader.
///
/// The point the screen answers: "how many app effects can I get from a handful
/// of SVG filters, and can Flutter/​re_svg reproduce each?"
class FilterCatalogPage extends StatelessWidget {
  const FilterCatalogPage({super.key});

  static const String routeName = '/debug/filter-catalog';

  @override
  Widget build(BuildContext context) {
    final List<FilterCategory> cats = buildCategories();
    return Scaffold(
      appBar: AppBar(title: const Text('SVG 필터 카테고리 비교')),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: cats.length,
        itemBuilder: (BuildContext context, int i) => _CategoryCard(cats[i]),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

/// How well an engine reproduces a category.
enum Support {
  /// Built-in / first-class (a real SVG filter, or a Flutter built-in).
  builtin,

  /// Reachable, but only via a fragment shader (no built-in widget).
  shader,

  /// Reachable but with caveats (e.g. static only — no animation).
  partial,

  /// Not reachable.
  none,
}

/// One SVG-filter capability shown across the three engines.
class FilterCategory {
  const FilterCategory({
    required this.title,
    required this.what,
    required this.native,
    required this.resvg,
    required this.nativeSupport,
    required this.nativeNote,
    this.svg,
    this.svgAsset,
    this.htmlAsset,
    this.primitives = '',
    this.resvgNote,
  }) : assert(svg != null || svgAsset != null);

  /// e.g. "가우시안 블러".
  final String title;

  /// One line: what the SVG filter does.
  final String what;

  /// The SVG primitives involved, e.g. "feGaussianBlur".
  final String primitives;

  /// A full, self-contained inline SVG (its own dark background + subject +
  /// filter). Used verbatim by BOTH the WebView cell (wrapped in an HTML shell)
  /// and the re_svg cell — unless [svgAsset]/[htmlAsset] are given.
  final String? svg;

  /// Asset path to an SVG file (used instead of [svg]) — for large SVGs.
  final String? svgAsset;

  /// Asset path to a full HTML file for the WebView cell (e.g. an animated
  /// gem). Overrides the wrapped-SVG path for WebView only.
  final String? htmlAsset;

  /// The Flutter-native reproduction of the same effect.
  final Widget native;

  final Support resvg;
  final Support nativeSupport;

  /// e.g. "ImageFilter.blur (내장)".
  final String nativeNote;

  /// Optional caption under the re_svg cell (defaults to "resvg 네이티브").
  final String? resvgNote;

  /// The HTML the WebView cell should load.
  Future<String> resolveHtml() async {
    if (htmlAsset != null) return rootBundle.loadString(htmlAsset!);
    return _htmlWrap(await resolveSvg());
  }

  /// The SVG string the re_svg cell should render.
  Future<String> resolveSvg() async {
    if (svgAsset != null) return rootBundle.loadString(svgAsset!);
    return svg!;
  }
}

const Color _dark = Color(0xFF12141C);

// ---------------------------------------------------------------------------
// Category data
// ---------------------------------------------------------------------------

List<FilterCategory> buildCategories() => <FilterCategory>[
      // ── 1. Gaussian blur ────────────────────────────────────────────────
      FilterCategory(
        title: '가우시안 블러',
        what: '이미지/도형을 부드럽게 흐리기',
        primitives: 'feGaussianBlur',
        svg: _svg(
          filter: '<filter id="f" x="-20%" y="-20%" width="140%" height="140%">'
              '<feGaussianBlur stdDeviation="8"/></filter>',
          body: '<g filter="url(#f)">'
              '<circle cx="100" cy="80" r="50" fill="#4F8CFF"/>'
              '<rect x="55" y="120" width="90" height="46" rx="10" fill="#FF6B6B"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: 'ImageFilter.blur (내장)',
        native: _NativeCanvas(
          shapes: <_Shape>[
            _Circle(100, 80, 50, Color(0xFF4F8CFF)),
            _RRect(55, 120, 90, 46, 10, Color(0xFFFF6B6B)),
          ],
          filter: _BlurFilter(8),
        ),
      ),

      // ── 2. Color matrix ─────────────────────────────────────────────────
      FilterCategory(
        title: '컬러 매트릭스',
        what: '채널 혼합(채도·색조·세피아 등). 여기선 G·B를 절반으로',
        primitives: 'feColorMatrix',
        svg: _svg(
          // color-interpolation-filters="sRGB" so the matrix runs in the same
          // (device) colour space Flutter's ColorFilter.matrix uses. Without it
          // SVG defaults to linearRGB and the result looks paler than Flutter.
          filter: '<filter id="f" color-interpolation-filters="sRGB">'
              '<feColorMatrix type="matrix" values="'
              '1 0 0 0 0  0 0.5 0 0 0  0 0 0.5 0 0  0 0 0 1 0"/></filter>',
          body: '<g filter="url(#f)">'
              '<circle cx="100" cy="100" r="66" fill="#E8E8E8"/>'
              '<rect x="60" y="60" width="80" height="80" rx="8" fill="#7AC6FF"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: 'ColorFilter.matrix (내장·같은 행렬, sRGB)',
        native: _NativeCanvas(
          shapes: <_Shape>[
            _Circle(100, 100, 66, Color(0xFFE8E8E8)),
            _RRect(60, 60, 80, 80, 8, Color(0xFF7AC6FF)),
          ],
          colorFilter: ColorFilter.matrix(<double>[
            1, 0, 0, 0, 0, //
            0, 0.5, 0, 0, 0, //
            0, 0, 0.5, 0, 0, //
            0, 0, 0, 1, 0, //
          ]),
        ),
      ),

      // ── 3. Morphology (dilate) ──────────────────────────────────────────
      FilterCategory(
        title: '모폴로지 (dilate)',
        what: '획을 두껍게(dilate)/얇게(erode) — 볼드 스트로크·아웃라인',
        primitives: 'feMorphology',
        svg: _svg(
          filter: '<filter id="f"><feMorphology operator="dilate" radius="3"/></filter>',
          body: '<g filter="url(#f)" fill="#5BE1C0">'
              '<rect x="46" y="60" width="8" height="80"/>'
              '<rect x="46" y="60" width="70" height="8"/>'
              '<rect x="46" y="96" width="54" height="8"/>'
              '<rect x="46" y="132" width="70" height="8"/>'
              '<circle cx="140" cy="150" r="6"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: 'ImageFilter.dilate (내장·같은 프리미티브)',
        native: _NativeCanvas(
          shapes: const <_Shape>[
            _RRect(46, 60, 8, 80, 0, Color(0xFF5BE1C0)),
            _RRect(46, 60, 70, 8, 0, Color(0xFF5BE1C0)),
            _RRect(46, 96, 54, 8, 0, Color(0xFF5BE1C0)),
            _RRect(46, 132, 70, 8, 0, Color(0xFF5BE1C0)),
            _Circle(140, 150, 6, Color(0xFF5BE1C0)),
          ],
          filter: _DilateFilter(3),
        ),
      ),

      // ── 4. Gooey / metaball ─────────────────────────────────────────────
      FilterCategory(
        title: '구이 (metaball)',
        what: '블러 + 알파 대비 → 방울들이 하나로 융합',
        primitives: 'feGaussianBlur + feColorMatrix',
        svg: _svg(
          filter: '<filter id="f">'
              '<feGaussianBlur in="SourceGraphic" stdDeviation="10" result="b"/>'
              '<feColorMatrix in="b" type="matrix" values="'
              '1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 18 -7"/></filter>',
          body: '<g filter="url(#f)" fill="#38E1B0">'
              '<circle cx="78" cy="100" r="30"/>'
              '<circle cx="122" cy="100" r="30"/>'
              '<circle cx="100" cy="132" r="26"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: 'blur + ColorFilter.matrix (내장 조합·같은 연산)',
        native: _NativeCanvas(
          shapes: const <_Shape>[
            _Circle(78, 100, 30, Color(0xFF38E1B0)),
            _Circle(122, 100, 30, Color(0xFF38E1B0)),
            _Circle(100, 132, 26, Color(0xFF38E1B0)),
          ],
          filter: _BlurFilter(10),
          // SVG alpha ramp "…18 -7" (alpha in 0..1). Flutter's alpha bias is
          // ×255, so -7 → -7*255 = -1785.
          colorFilter: ColorFilter.matrix(<double>[
            1, 0, 0, 0, 0, //
            0, 1, 0, 0, 0, //
            0, 0, 1, 0, 0, //
            0, 0, 0, 18, -1785, //
          ]),
        ),
      ),

      // ── 5. Drop shadow ──────────────────────────────────────────────────
      FilterCategory(
        title: '드롭 섀도우',
        what: '오프셋 + 블러 + 색 → 그림자',
        primitives: 'feDropShadow',
        svg: _svg(
          filter: '<filter id="f" x="-40%" y="-40%" width="180%" height="180%">'
              '<feDropShadow dx="6" dy="9" stdDeviation="4" '
              'flood-color="#000000" flood-opacity="0.55"/></filter>',
          body: '<g filter="url(#f)">'
              '<rect x="58" y="66" width="84" height="70" rx="14" fill="#F4B740"/>'
              '<circle cx="100" cy="101" r="20" fill="#EF5DA8"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: '그림자 사본(blur+srcIn) 스택 (내장 조합)',
        native: _DropShadowNative(
          shapes: const <_Shape>[
            _RRect(58, 66, 84, 70, 14, Color(0xFFF4B740)),
            _Circle(100, 101, 20, Color(0xFFEF5DA8)),
          ],
          dx: 6,
          dy: 9,
          blur: 4,
          shadow: Color(0x8C000000),
        ),
      ),

      // ── 6. Glow / bloom ─────────────────────────────────────────────────
      FilterCategory(
        title: '글로우 / 블룸',
        what: '블러 사본을 뒤에 더해 발광 후광',
        primitives: 'feGaussianBlur + feMerge',
        svg: _svg(
          filter: '<filter id="f" x="-60%" y="-60%" width="220%" height="220%">'
              '<feGaussianBlur stdDeviation="7" result="b"/>'
              '<feMerge><feMergeNode in="b"/><feMergeNode in="b"/>'
              '<feMergeNode in="SourceGraphic"/></feMerge></filter>',
          body: '<g filter="url(#f)" fill="#59F0FF">'
              '<circle cx="100" cy="86" r="26"/>'
              '<rect x="66" y="124" width="68" height="20" rx="10"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.builtin,
        nativeNote: '블러 사본 뒤에 스택 (내장 조합)',
        native: _GlowNative(
          shapes: const <_Shape>[
            _Circle(100, 86, 26, Color(0xFF59F0FF)),
            _RRect(66, 124, 68, 20, 10, Color(0xFF59F0FF)),
          ],
          blur: 7,
        ),
      ),

      // ── 7. Specular lighting (gloss) ────────────────────────────────────
      const FilterCategory(
        title: '스페큘러 조명 (광택)',
        what: '알파 높이맵 기반 3D 반사광 → 진짜 광택/글로스',
        primitives: 'feSpecularLighting + feDistantLight',
        htmlAsset: LabAssets.gemHtml, // browser: animated light sweep
        svgAsset: LabAssets.gemResvg, // resvg: real specular, static
        resvg: Support.partial,
        resvgNote: 'resvg 네이티브 (정적·애니 X)',
        nativeSupport: Support.shader,
        nativeNote: 'gloss.frag 셰이더 (내장 없음)',
        native: GlossyStone(intensity: 0.7, sparkle: 0.95),
      ),

      // ── 8. Turbulence (procedural noise) ────────────────────────────────
      FilterCategory(
        title: '터뷸런스 (노이즈)',
        what: '프로시저럴 구름/노이즈 생성 (네이티브 셀은 사진에 노이즈)',
        primitives: 'feTurbulence',
        svg: _svg(
          filter: '<filter id="f"><feTurbulence type="fractalNoise" '
              'baseFrequency="0.03" numOctaves="3" seed="7"/></filter>',
          body: '<rect x="8" y="8" width="184" height="184" rx="12" '
              'filter="url(#f)"/>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.shader,
        nativeNote: 'grain.frag 셰이더 (내장 없음)',
        native: const _ShaderCell(
            shaderAsset: LabAssets.grainShader, fx: _ShFx.grain),
      ),

      // ── 9. Displacement (ripple / warp) ─────────────────────────────────
      FilterCategory(
        title: '디스플레이스먼트 (왜곡)',
        what: '노이즈 맵으로 픽셀을 밀어 물결/굴절 (네이티브 셀은 사진)',
        primitives: 'feTurbulence + feDisplacementMap',
        svg: _svg(
          filter: '<filter id="f"><feTurbulence type="fractalNoise" '
              'baseFrequency="0.02" numOctaves="2" result="n"/>'
              '<feDisplacementMap in="SourceGraphic" in2="n" scale="22" '
              'xChannelSelector="R" yChannelSelector="G"/></filter>',
          body: '<g filter="url(#f)">'
              '<rect x="20" y="34" width="160" height="22" fill="#4F8CFF"/>'
              '<rect x="20" y="72" width="160" height="22" fill="#38E1B0"/>'
              '<rect x="20" y="110" width="160" height="22" fill="#F4B740"/>'
              '<rect x="20" y="148" width="160" height="22" fill="#EF5DA8"/>'
              '</g>',
        ),
        resvg: Support.partial,
        resvgNote: 'resvg 네이티브 (변위 부정확)',
        nativeSupport: Support.shader,
        nativeNote: 'displacement.frag 셰이더 (내장 없음)',
        native: const _ShaderCell(
            shaderAsset: LabAssets.displacementShader,
            fx: _ShFx.displacement),
      ),

      // ── 10. Convolution (emboss / sharpen) ──────────────────────────────
      FilterCategory(
        title: '컨볼루션 (엠보스)',
        what: '3×3 커널 — 엠보스·샤픈·엣지 검출 (네이티브 셀은 사진)',
        primitives: 'feConvolveMatrix',
        svg: _svg(
          filter: '<filter id="f" color-interpolation-filters="sRGB">'
              '<feConvolveMatrix order="3" preserveAlpha="true" divisor="1" '
              'bias="0.5" kernelMatrix="-1 -1 0 -1 0 1 0 1 1"/></filter>',
          body: '<g filter="url(#f)">'
              '<circle cx="68" cy="78" r="34" fill="#4F8CFF"/>'
              '<rect x="92" y="92" width="76" height="76" rx="10" fill="#F4B740"/>'
              '<circle cx="140" cy="66" r="22" fill="#EF5DA8"/>'
              '</g>',
        ),
        resvg: Support.builtin,
        nativeSupport: Support.shader,
        nativeNote: 'convolve.frag 셰이더 (내장 없음)',
        native: const _ShaderCell(
            shaderAsset: LabAssets.convolveShader, fx: _ShFx.convolve),
      ),
    ];

/// Wraps [body] + a [filter] def into a full 200×200 SVG on the shared dark bg.
String _svg({required String filter, required String body}) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" '
    'width="200" height="200"><defs>$filter</defs>'
    '<rect width="200" height="200" fill="#12141C"/>$body</svg>';

// ---------------------------------------------------------------------------
// Card + 3 cells
// ---------------------------------------------------------------------------

class _CategoryCard extends StatelessWidget {
  const _CategoryCard(this.cat);

  final FilterCategory cat;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(cat.title, style: t.titleMedium),
            const SizedBox(height: 2),
            Text(cat.what, style: t.bodySmall),
            if (cat.primitives.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('<${cat.primitives}>',
                    style: t.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: t.bodySmall?.color?.withValues(alpha: .7))),
              ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _Cell(
                  label: '① SVG filter',
                  sub: 'WebView',
                  support: Support.builtin,
                  child: _SvgWebViewCell(html: cat.resolveHtml()),
                ),
                const SizedBox(width: 8),
                _Cell(
                  label: '② re_svg',
                  sub: cat.resvgNote ?? 'resvg 네이티브',
                  support: cat.resvg,
                  child: _ReSvgCell(svg: cat.resolveSvg()),
                ),
                const SizedBox(width: 8),
                _Cell(
                  label: '③ Flutter',
                  sub: cat.nativeNote,
                  support: cat.nativeSupport,
                  child: cat.native,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.sub,
    required this.support,
    required this.child,
  });

  final String label;
  final String sub;
  final Support support;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _dot(support),
              const SizedBox(width: 4),
              Expanded(child: Text(label, style: t.labelMedium)),
            ],
          ),
          const SizedBox(height: 4),
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ColoredBox(color: _dark, child: child),
            ),
          ),
          const SizedBox(height: 3),
          Text(sub,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(fontSize: 10, height: 1.1)),
        ],
      ),
    );
  }

  Widget _dot(Support s) {
    final Color c = switch (s) {
      Support.builtin => const Color(0xFF3DDC84),
      Support.shader => const Color(0xFFFFC24B),
      Support.partial => const Color(0xFF8AB4F8),
      Support.none => const Color(0xFFFF6B6B),
    };
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
  }
}

/// Wraps an SVG string in a minimal transparent HTML shell for the WebView.
String _htmlWrap(String svg) =>
    '<!doctype html><html><head><meta charset="utf-8">'
    '<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">'
    '<style>html,body{margin:0;padding:0;width:100%;height:100%;background:transparent;overflow:hidden}'
    'svg{display:block;width:100%;height:100%}</style></head><body>$svg</body></html>';

class _SvgWebViewCell extends StatefulWidget {
  const _SvgWebViewCell({required this.html});

  final Future<String> html;

  @override
  State<_SvgWebViewCell> createState() => _SvgWebViewCellState();
}

class _SvgWebViewCellState extends State<_SvgWebViewCell> {
  final WebViewController _c = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0x00000000));

  @override
  void initState() {
    super.initState();
    widget.html.then((String h) {
      if (mounted) _c.loadHtmlString(h);
    });
  }

  @override
  Widget build(BuildContext context) =>
      IgnorePointer(child: WebViewWidget(controller: _c));
}

class _ReSvgCell extends StatelessWidget {
  const _ReSvgCell({required this.svg});

  final Future<String> svg;

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: svg,
        builder: (BuildContext context, AsyncSnapshot<String> snap) {
          if (!snap.hasData) return const SizedBox.shrink();
          return SvgView(data: snap.data!);
        },
      );
}

// ---------------------------------------------------------------------------
// Native subject drawing + built-in filters
// ---------------------------------------------------------------------------

/// A shape drawn on the 200×200 native canvas so it matches the SVG subject.
sealed class _Shape {
  const _Shape(this.color);
  final Color color;
}

class _Circle extends _Shape {
  const _Circle(this.cx, this.cy, this.r, super.color);
  final double cx, cy, r;
}

class _RRect extends _Shape {
  const _RRect(this.x, this.y, this.w, this.h, this.r, super.color);
  final double x, y, w, h, r;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.shapes);

  final List<_Shape> shapes;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 200.0;
    canvas.scale(s, s);
    for (final _Shape shape in shapes) {
      final Paint p = Paint()..color = shape.color;
      switch (shape) {
        case _Circle():
          canvas.drawCircle(Offset(shape.cx, shape.cy), shape.r, p);
        case _RRect():
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(shape.x, shape.y, shape.w, shape.h),
              Radius.circular(shape.r),
            ),
            p,
          );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter old) => old.shapes != shapes;
}

/// The 200×200 subject, scaled to fill the (square) cell.
Widget _subject(List<_Shape> shapes) => FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: 200,
        height: 200,
        child: CustomPaint(painter: _ShapePainter(shapes)),
      ),
    );

/// Marker types so the const category list can describe a built-in filter
/// without constructing the (non-const) [ui.ImageFilter] eagerly.
sealed class _NativeFilter {
  const _NativeFilter();
  ui.ImageFilter build();
}

class _BlurFilter extends _NativeFilter {
  const _BlurFilter(this.sigma);
  final double sigma;
  @override
  ui.ImageFilter build() => ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
}

class _DilateFilter extends _NativeFilter {
  const _DilateFilter(this.radius);
  final double radius;
  @override
  ui.ImageFilter build() => ui.ImageFilter.dilate(radiusX: radius, radiusY: radius);
}

/// Draws [shapes] with an optional built-in [filter] (blur/dilate) and/or
/// [colorFilter], over the shared dark background.
class _NativeCanvas extends StatelessWidget {
  const _NativeCanvas({required this.shapes, this.filter, this.colorFilter});

  final List<_Shape> shapes;
  final _NativeFilter? filter;
  final ColorFilter? colorFilter;

  @override
  Widget build(BuildContext context) {
    Widget subject = _subject(shapes);
    if (filter != null) {
      subject = ImageFiltered(imageFilter: filter!.build(), child: subject);
    }
    if (colorFilter != null) {
      subject = ColorFiltered(colorFilter: colorFilter!, child: subject);
    }
    // Filtered subject over an unfiltered dark bg (matches SVG: bg is separate).
    return Stack(fit: StackFit.expand, children: <Widget>[subject]);
  }
}

class _DropShadowNative extends StatelessWidget {
  const _DropShadowNative({
    required this.shapes,
    required this.dx,
    required this.dy,
    required this.blur,
    required this.shadow,
  });

  final List<_Shape> shapes;
  final double dx, dy, blur;
  final Color shadow;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Shadow: the subject silhouette, tinted, blurred, offset.
        Transform.translate(
          offset: Offset(dx, dy),
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(shadow, BlendMode.srcIn),
              child: _subject(shapes),
            ),
          ),
        ),
        _subject(shapes),
      ],
    );
  }
}

class _GlowNative extends StatelessWidget {
  const _GlowNative({required this.shapes, required this.blur});

  final List<_Shape> shapes;
  final double blur;

  @override
  Widget build(BuildContext context) {
    // A blurred bright copy behind the sharp one reads as a glow halo on dark.
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: _subject(shapes),
        ),
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: blur * .4, sigmaY: blur * .4),
          child: _subject(shapes),
        ),
        _subject(shapes),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Fragment-shader native cells (for effects with no Flutter built-in)
// ---------------------------------------------------------------------------

/// Effects whose Flutter reproduction is a fragment shader over the demo photo.
enum _ShFx { grain, displacement, convolve }

/// Loads the demo photo + a fragment program and draws it through the shader,
/// animating on a ticker. Fails soft to the plain photo if the shader can't
/// compile (e.g. a backend without shader support).
class _ShaderCell extends StatefulWidget {
  const _ShaderCell({required this.shaderAsset, required this.fx});

  final String shaderAsset;
  final _ShFx fx;

  @override
  State<_ShaderCell> createState() => _ShaderCellState();
}

class _ShaderCellState extends State<_ShaderCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t =
      AnimationController(vsync: this, duration: const Duration(seconds: 60))
        ..repeat();
  ui.FragmentShader? _shader;
  ui.Image? _img;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ShaderLoadResult res = await ShaderRuntime.load(widget.shaderAsset);
    _shader = res.program?.fragmentShader();
    try {
      final ByteData data = await rootBundle.load(LabAssets.testPhoto);
      final ui.Codec codec =
          await ui.instantiateImageCodec(data.buffer.asUint8List());
      _img = (await codec.getNextFrame()).image;
    } catch (_) {
      // leave _img null -> fallback
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _t.dispose();
    _shader?.dispose();
    _img?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _shader == null || _img == null) {
      return Image.asset(LabAssets.testPhoto, fit: BoxFit.cover);
    }
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ShaderCellPainter(
          repaint: _t,
          shader: _shader!,
          image: _img!,
          fx: widget.fx,
          time: _t,
        ),
      ),
    );
  }
}

class _ShaderCellPainter extends CustomPainter {
  _ShaderCellPainter({
    required Listenable repaint,
    required this.shader,
    required this.image,
    required this.fx,
    required this.time,
  }) : super(repaint: repaint);

  final ui.FragmentShader shader;
  final ui.Image image;
  final _ShFx fx;
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final double t = time.value * 60.0; // controller is 0..1 over 60s
    switch (fx) {
      case _ShFx.grain:
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, t)
          ..setFloat(3, 0.5) // intensity
          ..setImageSampler(0, image);
      case _ShFx.displacement:
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, t)
          ..setFloat(3, size.width * 0.12) // displacement scale (px)
          ..setFloat(4, 3.5) // noise scale
          ..setFloat(5, size.width * 0.5) // touch x (centre, idle)
          ..setFloat(6, size.height * 0.5) // touch y
          ..setFloat(7, 0.0) // no touch ripple
          ..setImageSampler(0, image);
      case _ShFx.convolve:
        shader
          ..setFloat(0, size.width)
          ..setFloat(1, size.height)
          ..setFloat(2, 1.0) // full emboss
          ..setImageSampler(0, image);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _ShaderCellPainter old) =>
      old.shader != shader || old.image != image || old.fx != fx;
}

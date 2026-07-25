/// Central registry of every asset, shader and inline SVG the lab uses, so the
/// bundle-prefix / path is written exactly once.
class LabAssets {
  const LabAssets._();

  static const String _svgDir = 'assets/svg_filter_lab';
  static const String _shaderDir = 'shaders/svg_filter_lab';

  static const String basicShapes = '$_svgDir/basic_shapes.svg';
  static const String testPhoto = '$_svgDir/test_photo.jpg';

  // Figma glossy-stone screen (from node 3374-58588 / 3374-58592).
  static const String diaryContent = '$_svgDir/diary_content.png';
  // Same frame but with the polaroid ("땅속 지도") erased, so the animated,
  // wobbling polaroid can be overlaid without the static one showing through.
  static const String diaryContentClean = '$_svgDir/diary_content_clean.png';
  static const String polaroid = '$_svgDir/polaroid.png'; // taped photo + shadow
  static const String stonePng = '$_svgDir/stone.png'; // rainbow heart, NO face
  static const String stoneFacePng = '$_svgDir/stone_face.png'; // face overlay
  // Rainbow gem authored with REAL SVG <filter> effects (feSpecularLighting,
  // feTurbulence/feDisplacementMap, animated sheen + sparkles), rendered
  // natively by full_svg_flutter. Includes its own face.
  static const String gem = '$_svgDir/gem.svg';
  // Same gem authored for a browser engine (real feSpecularLighting gloss etc.),
  // shown via a tiny transparent WebView overlay.
  static const String gemHtml = '$_svgDir/gem.html';
  // Comparison variants: plain (no filter) + a static real-specular filter for
  // re_svg (resvg renders SVG filters natively but not SMIL/CSS animation).
  static const String gemPlain = '$_svgDir/gem_plain.svg';
  static const String gemResvg = '$_svgDir/gem_resvg.svg';
  // Chrome-rendered reference of gem_resvg.svg. NOTE: re_svg turned out to link
  // and render fine on the iOS **simulator** too (once the resvg Pod is cleanly
  // installed), so the comparison screen renders re_svg live and this PNG is
  // kept only as an offline reference.
  static const String resvgRef = '$_svgDir/resvg_ref.png';
  static const String glossShader = '$_shaderDir/gloss.frag';

  static const String svgGaussianBlur = '$_svgDir/svg_gaussian_blur.svg';
  static const String svgColorMatrix = '$_svgDir/svg_color_matrix.svg';
  static const String svgGooey = '$_svgDir/svg_gooey_filter.svg';
  static const String svgTurbulence = '$_svgDir/svg_turbulence.svg';
  static const String svgDisplacement = '$_svgDir/svg_displacement.svg';

  static const String grainShader = '$_shaderDir/grain.frag';
  static const String displacementShader = '$_shaderDir/displacement.frag';
  static const String convolveShader = '$_shaderDir/convolve.frag';
}

/// A single SVG capability rendered in the "SVG basic rendering" section.
///
/// Each entry is a *self-contained* inline SVG (rendered via `SvgPicture.string`
/// so no extra asset files are needed) that isolates one feature.
class SvgFeatureSample {
  const SvgFeatureSample({
    required this.title,
    required this.svg,
    required this.expected,
  });

  final String title;
  final String svg;

  /// What a spec-compliant renderer should show — used as the human-readable
  /// "expected" note next to the actual rendering.
  final String expected;
}

/// The inline per-feature samples for the basic-rendering grid.
const List<SvgFeatureSample> kSvgFeatureSamples = <SvgFeatureSample>[
  SvgFeatureSample(
    title: '<circle> + fill',
    expected: 'A solid blue circle.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<circle cx="50" cy="50" r="40" fill="#4F8CFF"/></svg>',
  ),
  SvgFeatureSample(
    title: '<rect> + stroke',
    expected: 'A rounded rect with a thick white outline.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<rect x="18" y="18" width="64" height="64" rx="12" fill="#EF5DA8" '
        'stroke="#FFFFFF" stroke-width="6"/></svg>',
  ),
  SvgFeatureSample(
    title: '<path>',
    expected: 'A green wavy bezier stroke.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<path d="M10 60 C 30 20, 55 90, 90 40" fill="none" stroke="#38E1B0" '
        'stroke-width="6" stroke-linecap="round"/></svg>',
  ),
  SvgFeatureSample(
    title: '<g> transform',
    expected: 'Two squares rotated as a group.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<g transform="translate(50 50) rotate(20)">'
        '<rect x="-30" y="-20" width="34" height="34" fill="#F4B740"/>'
        '<rect x="-6" y="-4" width="34" height="34" fill="#9B5CFF"/></g></svg>',
  ),
  SvgFeatureSample(
    title: 'linearGradient',
    expected: 'A diagonal blue→purple gradient.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0" stop-color="#4F8CFF"/>'
        '<stop offset="1" stop-color="#9B5CFF"/></linearGradient></defs>'
        '<rect x="12" y="12" width="76" height="76" rx="10" fill="url(#g)"/></svg>',
  ),
  SvgFeatureSample(
    title: 'radialGradient',
    expected: 'A yellow→red radial glow.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<defs><radialGradient id="r" cx="0.5" cy="0.45" r="0.55">'
        '<stop offset="0" stop-color="#FFE08A"/>'
        '<stop offset="1" stop-color="#FF6B6B"/></radialGradient></defs>'
        '<circle cx="50" cy="50" r="40" fill="url(#r)"/></svg>',
  ),
  SvgFeatureSample(
    title: 'clipPath',
    expected: 'A rect clipped into a circle window.',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<defs><clipPath id="c"><circle cx="50" cy="50" r="36"/></clipPath></defs>'
        '<g clip-path="url(#c)">'
        '<rect x="10" y="10" width="80" height="45" fill="#4F8CFF"/>'
        '<rect x="10" y="55" width="80" height="45" fill="#38E1B0"/></g></svg>',
  ),
  SvgFeatureSample(
    title: 'mask',
    expected: 'A fill faded by a gradient luminance mask '
        '(flutter_svg support is partial).',
    svg: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
        '<defs><linearGradient id="mg" x1="0" y1="0" x2="1" y2="0">'
        '<stop offset="0" stop-color="#000000"/>'
        '<stop offset="1" stop-color="#FFFFFF"/></linearGradient>'
        '<mask id="m"><rect x="12" y="12" width="76" height="76" fill="url(#mg)"/></mask>'
        '</defs>'
        '<rect x="12" y="12" width="76" height="76" fill="#EF5DA8" mask="url(#m)"/></svg>',
  ),
];

/// Short XML excerpts shown alongside each SVG-filter test (section 6).
class FilterSvgSource {
  const FilterSvgSource._();

  static const String gaussianBlur = '<filter id="blur">\n'
      '  <feGaussianBlur stdDeviation="8" />\n'
      '</filter>';

  static const String colorMatrix = '<filter id="colorMatrix">\n'
      '  <feColorMatrix type="matrix" values="\n'
      '    1 0 0 0 0\n'
      '    0 0.5 0 0 0\n'
      '    0 0 0.5 0 0\n'
      '    0 0 0 1 0" />\n'
      '</filter>';

  static const String gooey = '<filter id="goo">\n'
      '  <feGaussianBlur in="SourceGraphic" stdDeviation="10" result="blur"/>\n'
      '  <feColorMatrix in="blur" type="matrix" values="\n'
      '    1 0 0 0 0  0 1 0 0 0\n'
      '    0 0 1 0 0  0 0 0 18 -7"/>\n'
      '</filter>';

  static const String turbulence = '<filter id="noise">\n'
      '  <feTurbulence type="fractalNoise"\n'
      '    baseFrequency="0.03" numOctaves="3" seed="7"/>\n'
      '</filter>';

  static const String displacement = '<filter id="displacement">\n'
      '  <feTurbulence type="fractalNoise" baseFrequency="0.02"\n'
      '    numOctaves="2" result="noise"/>\n'
      '  <feDisplacementMap in="SourceGraphic" in2="noise"\n'
      '    scale="25" xChannelSelector="R" yChannelSelector="G"/>\n'
      '</filter>';
}

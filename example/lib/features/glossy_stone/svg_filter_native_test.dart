import 'package:flutter/material.dart';
import 'package:full_svg_flutter/full_svg_flutter.dart';

/// Throwaway validation screen: renders real SVG `<filter>` effects via
/// full_svg_flutter to confirm the filters actually execute natively (unlike
/// flutter_svg, which ignores them).
class SvgFilterNativeTest extends StatelessWidget {
  const SvgFilterNativeTest({super.key});

  static const String routeName = '/debug/svg-filter-native-test';

  static const String _blur = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
  <defs><filter id="b" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur stdDeviation="6"/></filter></defs>
  <rect x="30" y="30" width="60" height="60" rx="8" fill="#4F8CFF" filter="url(#b)"/>
</svg>''';

  static const String _gooey = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 120">
  <defs><filter id="goo">
    <feGaussianBlur in="SourceGraphic" stdDeviation="8" result="blur"/>
    <feColorMatrix in="blur" type="matrix"
      values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 18 -7"/>
  </filter></defs>
  <g filter="url(#goo)" fill="#38E1B0">
    <circle cx="64" cy="60" r="22"/><circle cx="100" cy="60" r="22"/>
  </g>
</svg>''';

  static const String _disp = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
  <defs><filter id="disp">
    <feTurbulence type="fractalNoise" baseFrequency="0.02" numOctaves="2" result="n">
      <animate attributeName="baseFrequency" dur="4s"
        values="0.02;0.05;0.02" repeatCount="indefinite"/>
    </feTurbulence>
    <feDisplacementMap in="SourceGraphic" in2="n" scale="22"/>
  </filter></defs>
  <g filter="url(#disp)">
    <rect x="10" y="28" width="100" height="12" fill="#EF5DA8"/>
    <rect x="10" y="54" width="100" height="12" fill="#4F8CFF"/>
    <rect x="10" y="80" width="100" height="12" fill="#F4B740"/>
  </g>
</svg>''';

  static const String _gloss = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
  <defs><filter id="gloss">
    <feGaussianBlur in="SourceAlpha" stdDeviation="4" result="blur"/>
    <feSpecularLighting in="blur" surfaceScale="5" specularConstant="1"
      specularExponent="20" lighting-color="#ffffff" result="spec">
      <fePointLight x="30" y="30" z="60">
        <animate attributeName="x" dur="3s" values="15;105;15" repeatCount="indefinite"/>
      </fePointLight>
    </feSpecularLighting>
    <feComposite in="spec" in2="SourceAlpha" operator="in" result="specClip"/>
    <feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="specClip"/></feMerge>
  </filter></defs>
  <circle cx="60" cy="60" r="40" fill="#9B5CFF" filter="url(#gloss)"/>
</svg>''';

  /// Same shape/colours but the gloss uses only blur + composite + blend
  /// (no feSpecularLighting) — isolates whether specular lighting is the bug.
  static const String _noSpec = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
  <defs><filter id="ns" filterUnits="userSpaceOnUse" x="-10" y="-10" width="140" height="140">
    <feGaussianBlur in="SourceAlpha" stdDeviation="4" result="b"/>
    <feFlood flood-color="#ffffff" flood-opacity=".85" result="w"/>
    <feComposite in="w" in2="b" operator="in" result="glow"/>
    <feComposite in="glow" in2="SourceAlpha" operator="in" result="glowCut"/>
    <feBlend in="SourceGraphic" in2="glowCut" mode="screen"/>
  </filter></defs>
  <circle cx="60" cy="60" r="40" fill="#9B5CFF" filter="url(#ns)"/>
</svg>''';

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> cases = <(String, String)>[
      ('① feSpecularLighting → 보라 원에 광택 (흰색으로 날아가면 버그)', _gloss),
      ('② feSpecularLighting 없이 blur+composite만 → 정상 색이어야', _noSpec),
      ('feGaussianBlur → 흐려져야 함', _blur),
      ('gooey (blur+colorMatrix) → 두 원이 융합', _gooey),
      ('feTurbulence+feDisplacementMap (애니메이션) → 줄무늬가 물결', _disp),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Native SVG <filter> Test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('보석 (feSpecular+feTurbulence+sheen+sparkle, 애니메이션)'),
                  const SizedBox(height: 8),
                  Center(
                    child: ColoredBox(
                      color: const Color(0xFFE8EEF6),
                      child: SizedBox(
                        width: 280,
                        height: 260,
                        child: FSvgPicture.asset(
                          'assets/svg_filter_lab/gem.svg',
                          errorBuilder: (_, _, _) =>
                              const Center(child: Text('렌더 실패')),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final (String label, String svg) in cases)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(label),
                    const SizedBox(height: 8),
                    Center(
                      child: ColoredBox(
                        color: const Color(0xFFEDEDF2),
                        child: SizedBox(
                          width: 220,
                          height: 180,
                          child: FSvgPicture.string(
                            svg,
                            errorBuilder: (_, _, _) =>
                                const Center(child: Text('렌더 실패')),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

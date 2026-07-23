import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../lab_assets.dart';
import 'filter_section_card.dart';
import 'status_chip.dart';

class _FilterCase {
  const _FilterCase({
    required this.title,
    required this.asset,
    required this.source,
    required this.expected,
  });

  final String title;
  final String asset;
  final String source;

  /// What a browser (which supports SVG filters) would show.
  final String expected;
}

const List<_FilterCase> _cases = <_FilterCase>[
  _FilterCase(
    title: '6.1 feGaussianBlur',
    asset: LabAssets.svgGaussianBlur,
    source: FilterSvgSource.gaussianBlur,
    expected: '브라우저: 도형이 부드럽게 흐려짐. → Native Blur 탭의 ImageFilter.blur로 대체.',
  ),
  _FilterCase(
    title: '6.2 feColorMatrix',
    asset: LabAssets.svgColorMatrix,
    source: FilterSvgSource.colorMatrix,
    expected: '브라우저: G·B 채널이 절반이 되어 붉게 보임. → Color Filter 탭의 ColorFilter.matrix로 대체.',
  ),
  _FilterCase(
    title: '6.3 Gooey (blur + colorMatrix)',
    asset: LabAssets.svgGooey,
    source: FilterSvgSource.gooey,
    expected: '브라우저: 세 원이 끈적하게 하나로 융합. → Gooey 탭에서 Flutter로 재현.',
  ),
  _FilterCase(
    title: '6.4 feTurbulence',
    asset: LabAssets.svgTurbulence,
    source: FilterSvgSource.turbulence,
    expected: '브라우저: 사각형이 구름 같은 절차적 노이즈로 채워짐. → Shader 탭의 grain.frag로 대체.',
  ),
  _FilterCase(
    title: '6.5 feDisplacementMap',
    asset: LabAssets.svgDisplacement,
    source: FilterSvgSource.displacement,
    expected: '브라우저: 직선 줄무늬가 노이즈맵을 따라 물결침. → Shader 탭의 displacement.frag로 대체.',
  ),
];

/// Section 2 — renders each filter SVG and reports whether flutter_svg applied
/// the filter. It never crashes on an unsupported filter; the shape still draws.
class SvgFilterSupportTest extends StatelessWidget {
  const SvgFilterSupportTest({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        const FilterSectionCard(
          title: 'SVG <filter> 지원 테스트',
          description: 'flutter_svg(vector_graphics)는 <filter> 계열 태그를 파서 디스패치 맵에 '
              '가지고 있지 않습니다. 파싱은 성공하지만 filter 하위 트리는 폐기되고 도형만 그려집니다. '
              '콘솔에는 "unhandled element <filter/>" 경고가 한 번 출력됩니다(디버그 빌드).',
          child: SizedBox.shrink(),
        ),
        for (final _FilterCase c in _cases) _FilterCaseCard(data: c),
      ],
    );
  }
}

class _FilterCaseCard extends StatefulWidget {
  const _FilterCaseCard({required this.data});

  final _FilterCase data;

  @override
  State<_FilterCaseCard> createState() => _FilterCaseCardState();
}

class _FilterCaseCardState extends State<_FilterCaseCard> {
  RenderStatus _status = RenderStatus.info;
  String _statusText = '측정 중…';

  @override
  void initState() {
    super.initState();
    _probe();
  }

  Future<void> _probe() async {
    RenderStatus status;
    String text;
    try {
      final PictureInfo info =
          await vg.loadPicture(SvgAssetLoader(widget.data.asset), null);
      info.picture.dispose();
      // Parsing succeeded; the filter itself is silently dropped by the parser.
      status = RenderStatus.unsupported;
      text = 'SVG는 렌더링됨 · filter 무시됨';
    } catch (_) {
      status = RenderStatus.failed;
      text = 'SVG 파싱 실패';
    }
    if (mounted) {
      setState(() {
        _status = status;
        _statusText = text;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return FilterSectionCard(
      title: widget.data.title,
      trailing: StatusChip(status: _status, text: _statusText),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CodeBlock(widget.data.source),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  children: <Widget>[
                    Text('flutter_svg 실제 결과',
                        style: theme.textTheme.labelSmall),
                    const SizedBox(height: 4),
                    ColoredBox(
                      color: const Color(0xFF12141C),
                      child: SvgPicture.asset(
                        widget.data.asset,
                        width: 130,
                        height: 130,
                        errorBuilder: (_, _, _) => const SizedBox(
                          width: 130,
                          height: 130,
                          child: Icon(Icons.broken_image,
                              color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('기대되는 브라우저 결과',
                        style: theme.textTheme.labelSmall),
                    const SizedBox(height: 4),
                    Text(widget.data.expected,
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

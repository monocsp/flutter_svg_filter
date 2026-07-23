import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../lab_assets.dart';
import 'filter_section_card.dart';
import 'status_chip.dart';

/// Section 1 — renders each SVG capability in isolation and reports a *real*
/// parse result (obtained by actually asking the vector_graphics parser to load
/// the string), then shows the rendering next to the "expected" description so
/// a human can confirm visual fidelity.
class SvgRenderTestSection extends StatelessWidget {
  const SvgRenderTestSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        FilterSectionCard(
          title: 'SVG 기본 렌더링',
          description: 'flutter_svg가 각 SVG 기능을 어떻게 렌더링하는지 확인합니다. '
              '상태는 실제 파서 결과에서 계산되며, 시각적 일치는 오른쪽 설명과 비교해 판단하세요.',
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final int columns = c.maxWidth > 560 ? 2 : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.9,
                children: <Widget>[
                  for (final SvgFeatureSample s in kSvgFeatureSamples)
                    _SvgFeatureTile(sample: s),
                ],
              );
            },
          ),
        ),
        FilterSectionCard(
          title: '합성 예제 (basic_shapes.svg)',
          description: '위의 모든 기능을 하나의 에셋에 담은 그림입니다. '
              '이후 Native Blur 등 다른 섹션의 소스로도 재사용됩니다.',
          child: Center(
            child: ColoredBox(
              color: const Color(0xFF12141C),
              child: SvgPicture.asset(
                LabAssets.basicShapes,
                width: 260,
                height: 260,
                placeholderBuilder: (_) => const SizedBox(
                  width: 260,
                  height: 260,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SvgFeatureTile extends StatefulWidget {
  const _SvgFeatureTile({required this.sample});

  final SvgFeatureSample sample;

  @override
  State<_SvgFeatureTile> createState() => _SvgFeatureTileState();
}

class _SvgFeatureTileState extends State<_SvgFeatureTile> {
  RenderStatus _status = RenderStatus.info;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  /// Asks the real parser to load the string; success/failure drives the chip.
  Future<void> _probe() async {
    RenderStatus result;
    try {
      final PictureInfo info =
          await vg.loadPicture(SvgStringLoader(widget.sample.svg), null);
      info.picture.dispose();
      // `mask` parses but flutter_svg treats it as a symbol, so its result can
      // differ from a browser — flag it as partial with a note.
      result = widget.sample.title == 'mask'
          ? RenderStatus.partial
          : RenderStatus.ok;
    } catch (_) {
      result = RenderStatus.failed;
    }
    if (mounted) setState(() => _status = result);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(8),
      child: Row(
        children: <Widget>[
          ColoredBox(
            color: const Color(0xFF12141C),
            child: SizedBox(
              width: 64,
              height: 64,
              child: SvgPicture.string(
                widget.sample.svg,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(widget.sample.title,
                    style: theme.textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  widget.sample.expected,
                  style: theme.textTheme.bodySmall,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                StatusChip(status: _status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

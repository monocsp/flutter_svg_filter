import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'features/glossy_stone/glossy_stone_page.dart';
import 'features/svg_filter_lab/presentation/pages/svg_filter_lab_page.dart';

/// Minimal launcher. The lab is a developer/QA tool, so its entry point is
/// hidden in release builds (`kReleaseMode`) and only shown in debug/profile.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final bool devVisible = !kReleaseMode;
    return Scaffold(
      appBar: AppBar(title: const Text('SVG Filter Lab — Host')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.science_outlined, size: 64),
              const SizedBox(height: 16),
              Text(
                'SVG 그래픽 필터 검증용 PoC',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (devVisible) ...<Widget>[
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(SvgFilterLabPage.routeName),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open SVG Filter Lab'),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(GlossyStonePage.routeName),
                  icon: const Icon(Icons.diamond_outlined),
                  label: const Text('Glossy Stone (Figma)'),
                ),
              ] else
                const Text(
                  '이 테스트 화면은 debug/profile 빌드에서만 열립니다.',
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

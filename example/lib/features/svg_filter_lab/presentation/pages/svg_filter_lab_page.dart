import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../state/svg_filter_lab_cubit.dart';
import '../widgets/color_filter_demo.dart';
import '../widgets/glass_effect_demo.dart';
import '../widgets/gooey_effect_demo.dart';
import '../widgets/native_blur_demo.dart';
import '../widgets/performance_info_panel.dart';
import '../widgets/shader_displacement_demo.dart';
import '../widgets/svg_filter_support_test.dart';
import '../widgets/svg_render_test_section.dart';

/// The SVG Filter Lab screen: eight tabbed sections, each a self-contained
/// experiment. A single [SvgFilterLabCubit] holds every control value.
class SvgFilterLabPage extends StatelessWidget {
  const SvgFilterLabPage({super.key});

  /// Route name used by the debug-only entry (see the example app router).
  static const String routeName = '/debug/svg-filter-lab';

  static const List<_LabTab> _tabs = <_LabTab>[
    _LabTab('기본 SVG', Icon(Icons.shape_line), SvgRenderTestSection()),
    _LabTab('Filter 태그', Icon(Icons.filter_b_and_w), SvgFilterSupportTest()),
    _LabTab('Native Blur', Icon(Icons.blur_on), NativeBlurDemo()),
    _LabTab('Gooey', Icon(Icons.bubble_chart), GooeyEffectDemo()),
    _LabTab('Color', Icon(Icons.palette), ColorFilterDemo()),
    _LabTab('Glass', Icon(Icons.layers), GlassEffectDemo()),
    _LabTab('Shader', Icon(Icons.auto_awesome), ShaderDisplacementDemo()),
    _LabTab('성능', Icon(Icons.speed), PerformanceInfoPanel()),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SvgFilterLabCubit>(
      create: (_) => SvgFilterLabCubit(),
      child: DefaultTabController(
        length: _tabs.length,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('SVG Filter Lab'),
            bottom: TabBar(
              isScrollable: true,
              tabs: <Widget>[
                for (final _LabTab t in _tabs)
                  Tab(text: t.label, icon: t.icon),
              ],
            ),
          ),
          body: TabBarView(
            // Each tab keeps its widgets around so animation controllers and
            // rasterized textures are not rebuilt on every tab switch.
            children: <Widget>[
              for (final _LabTab t in _tabs) t.child,
            ],
          ),
        ),
      ),
    );
  }
}

class _LabTab {
  const _LabTab(this.label, this.icon, this.child);
  final String label;
  final Widget icon;
  final Widget child;
}

import 'package:flutter/material.dart';

import 'features/filter_catalog/filter_catalog_page.dart';
import 'features/glossy_stone/glossy_stone_page.dart';
import 'features/glossy_stone/stone_compare_page.dart';
import 'features/glossy_stone/svg_filter_native_test.dart';
import 'features/svg_filter_lab/presentation/pages/svg_filter_lab_page.dart';
import 'home_page.dart';

/// Root of the example host app. Material 3, with a named route for the lab so
/// it can be deep-linked, but reachable in the UI only from a debug-gated entry.
class SvgFilterLabApp extends StatelessWidget {
  const SvgFilterLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4F8CFF),
      brightness: Brightness.dark,
    );
    return MaterialApp(
      title: 'SVG Filter Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: scheme),
      // Dev affordance: `--dart-define=GLOSS_HOME=true` boots straight into the
      // glossy-stone screen (default stays the normal home).
      initialRoute: const bool.fromEnvironment('FILTER_CATALOG')
          ? FilterCatalogPage.routeName
          : const bool.fromEnvironment('STONE_COMPARE')
          ? StoneComparePage.routeName
          : const bool.fromEnvironment('SVG_TEST')
          ? SvgFilterNativeTest.routeName
          : const bool.fromEnvironment('GLOSS_HOME')
          ? GlossyStonePage.routeName
          : '/',
      routes: <String, WidgetBuilder>{
        '/': (_) => const HomePage(),
        SvgFilterLabPage.routeName: (_) => const SvgFilterLabPage(),
        GlossyStonePage.routeName: (_) => const GlossyStonePage(),
        SvgFilterNativeTest.routeName: (_) => const SvgFilterNativeTest(),
        StoneComparePage.routeName: (_) => const StoneComparePage(),
        FilterCatalogPage.routeName: (_) => const FilterCatalogPage(),
      },
    );
  }
}

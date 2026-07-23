import 'package:flutter/material.dart';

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
      initialRoute: '/',
      routes: <String, WidgetBuilder>{
        '/': (_) => const HomePage(),
        SvgFilterLabPage.routeName: (_) => const SvgFilterLabPage(),
      },
    );
  }
}

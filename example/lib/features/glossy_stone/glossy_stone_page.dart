import 'package:flutter/material.dart';

import '../svg_filter_lab/lab_assets.dart';
import 'webview_gem.dart';
import 'wobbly_polaroid.dart';

/// Figma frame `3374-58588` reproduced. Per the request, text/fonts are not
/// rebuilt — the design frame is shown as-is (the exported PNG) and the **stone**
/// (node `3374-58592`) is replaced in place by a live, glossy, sparkling version.
///
/// The design frame is 375×817; the stone sits at (48.9, 120.5) sized 90×81.7
/// (measured from the Figma node bbox), so the animated [GlossyStone] overlays
/// the static one exactly.
class GlossyStonePage extends StatelessWidget {
  const GlossyStonePage({super.key});

  static const String routeName = '/debug/glossy-stone';

  // Design-space constants (frame 375×817).
  static const double _frameW = 375;
  static const double _frameH = 817;
  static const double _stoneLeft = 48.9;
  static const double _stoneTop = 120.5;
  static const double _stoneW = 90;
  static const double _stoneH = 81.7;

  // Polaroid render bounds (incl. drop shadow) in design space.
  static const double _polLeft = 107.2;
  static const double _polTop = 137.0;
  static const double _polW = 253.2;
  static const double _polH = 293.1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black54,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: SizedBox(
            width: _frameW,
            height: _frameH,
            child: Stack(
              children: <Widget>[
                // The design frame with the polaroid erased (so the animated
                // one below can wobble without the static one showing through).
                Positioned.fill(
                  child: Image.asset(LabAssets.diaryContentClean, fit: BoxFit.fill),
                ),
                // The taped "땅속 지도" polaroid, gently swaying, with a sparkle
                // on the "찾았다!" spot.
                const Positioned(
                  left: _polLeft,
                  top: _polTop,
                  width: _polW,
                  height: _polH,
                  child: WobblyPolaroid(),
                ),
                // The special stone — a tiny TRANSPARENT WebView over just this
                // region runs the full browser SVG <filter> stack (real
                // feSpecularLighting gloss), overlaying the static one in the
                // stamp seamlessly.
                const Positioned(
                  left: _stoneLeft,
                  top: _stoneTop,
                  width: _stoneW,
                  height: _stoneH,
                  child: WebViewGem(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

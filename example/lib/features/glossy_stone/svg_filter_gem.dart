import 'package:flutter/widgets.dart';
import 'package:full_svg_flutter/full_svg_flutter.dart';

import '../svg_filter_lab/lab_assets.dart';

/// The special rainbow "stone", now built with **real SVG `<filter>` effects**
/// (feSpecularLighting gloss, feTurbulence + feDisplacementMap refraction,
/// luminanceToAlpha shimmer, an animated SMIL sheen sweep and CSS-animated
/// sparkles) rendered natively by full_svg_flutter — no shaders, no WebView.
///
/// The gem SVG is self-contained (facets + gloss/sparkle filters + face), so
/// this widget is just the renderer.
class SvgFilterGem extends StatelessWidget {
  const SvgFilterGem({super.key});

  @override
  Widget build(BuildContext context) {
    return FSvgPicture.asset(
      LabAssets.gem,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}

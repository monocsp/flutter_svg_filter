# Glossy Stone screen (Figma → live glossy gem)

Reproduces Figma frame `3374-58588` (a diary entry) and turns its rainbow
low-poly heart **stone** (node `3374-58592`) into a live, glossy, sparkling gem.

Entry: home → **Glossy Stone (Figma)**, route `/debug/glossy-stone`
(or boot straight in with `flutter run --dart-define=GLOSS_HOME=true`).

## Update — the stone now uses REAL SVG `<filter>` effects

The stone's gloss/sparkle was first done with a Flutter **fragment shader**
(`gloss.frag`, still in the repo as the "native" alternative). It has since been
**re-authored as genuine SVG `<filter>`** and is rendered natively — the current
`SvgFilterGem` widget renders `assets/svg_filter_lab/gem.svg` with
**`full_svg_flutter`** (added for this — a 2026 package that executes the full
SVG filter stack *and* SMIL/CSS animation entirely inside Flutter's painter, **no
WebView, no shaders**; verified working here where `flutter_svg` ignores filters).

`gem.svg` is a rainbow low-poly heart whose shine and shimmer are pure SVG
filters: `feSpecularLighting` (animated `feDistantLight` azimuth) for the 3-D
gloss, `feTurbulence` + `feDisplacementMap` for refraction, `feColorMatrix
luminanceToAlpha` + `feComponentTransfer` for pearly shimmer, a `feColorMatrix
saturate` + `feComponentTransfer` pastel grade, a `feGaussianBlur`/`feFlood`
colour halo, an **SMIL-animated sheen sweep**, and **CSS-`@keyframes` sparkles**.
The gem was tuned with Codex (crispness + pastel grade). The face is drawn on top
(unfiltered) and the wobble/touch stays Flutter (interaction, not a filter).

## How it was built

1. **Fetch** — pulled the frame + stone from Figma with the `figma-sync` skill
   (`extract_doc`) and the REST images API. Design reference lives in
   `docs/designs/18_result/`.
2. **Split the stone from the face** — exported node `dol-rare` as SVG with
   `svg_include_id=true`, then split it into:
   - `example/assets/svg_filter_lab/stone.svg` — the faceted rainbow heart, **face removed**
   - `example/assets/svg_filter_lab/stone_face.svg` — the **face** (eyes + mouth) only
   Both share the same 90×82 viewBox so the face overlays the stone exactly.
3. **Pre-rasterise** — `flutter_svg` mishandles the SVG's `<mask>` (heart clip)
   and `<filter>`, so the SVGs are pre-rendered to transparent PNGs with Chrome
   (`stone.png`, `stone_face.png`) for pixel-perfect fidelity. The stone PNG is
   the shader texture; the face PNG is the overlay.
4. **Glossy shader** — `example/shaders/svg_filter_lab/gloss.frag` samples the
   stone texture and adds, per the request (glossy · sparkly · dimensional ·
   random-repeating), applied to the **stone only**, with the face on top:
   - pseudo-normal from the luminance gradient → per-facet light/shadow (3D) + facet specular,
   - a gliding narrow specular streak + a fast travelling glint (screen-blended, hue-tinted so the rainbow is preserved),
   - a silhouette rim light,
   - randomly-twinkling, rotated 4-point star sparkles (bloom + sharp core),
   - a gentle breathing glow.
   Fails soft to the plain stone image if the shader can't load.
5. **Composition** — `GlossyStonePage` shows the exported design frame as-is
   (text/fonts not rebuilt, per the request) and overlays the animated
   `GlossyStone` at the stone's exact bbox `(48.9, 120.5) 90×81.7` in the 375×817 frame.
6. **Wobbling polaroid + "찾았다" sparkle** — the taped "땅속 지도" polaroid
   (node `rare`) is exported to a transparent PNG (`polaroid.png`, incl. its drop
   shadow via `absoluteRenderBounds`) and erased from the frame background
   (`diary_content_clean.png`, transparent where the polaroid was) so it can be
   overlaid live. `WobblyPolaroid` gently sways it (~1.5° compound sine) around
   the **tape** pivot, and `SparklePainter` twinkles a small cluster of 4-point
   gold/white stars on the **"찾았다!" / red-X** spot (riding along with the
   photo). Both are subtle and loop.
7. **Touch interaction** — tapping the photo adds a damped "kick" whose *form
   depends on where you touched* (`WobbleKick.fromTap`, worked out with Codex):
   side/corner taps swing it toward the finger (bigger + lingering the lower you
   press), central taps give a vertical bounce + tiny scale pop instead, and
   taps near the tape barely move it. The mapping is a pure, unit-tested function
   (`test/wobble_kick_test.dart`).

## Verified with Codex

The glossy look was reviewed with the `codex` CLI over three rounds (live-frame
screenshots attached). Codex feedback drove: facet-normal shading, the fast
glint, rim light, hue-preserving screen-blend + luminance headroom (relaxed for
the inherently-bright pastel palette), and denser staggered sparkles. Final
verdict: glossy/special/dimensional with the rainbow preserved — good to ship.

## Files

- `example/lib/features/glossy_stone/{glossy_stone_page,glossy_stone,gloss_painter}.dart`
- `example/shaders/svg_filter_lab/gloss.frag`
- `example/assets/svg_filter_lab/{stone,stone_face}.{svg,png}`, `diary_content.png`

# flutter_svg_filter

Reusable, framework-light building blocks used by the **SVG Filter Lab** PoC —
a proof-of-concept that validates how to apply real-time filters and shaders to
SVG-based graphics in Flutter.

> **TL;DR** — `flutter_svg` is for *drawing* SVG paths/shapes/gradients/clipPaths.
> It does **not** run SVG `<filter>` effects. Recreate blur / colour-matrix /
> gooey / glass with Flutter's `ImageFilter` / `ColorFilter` / `BackdropFilter`,
> and do turbulence / displacement / grain with **Fragment Shaders**. See
> [`docs/svg_filter_lab.md`](docs/svg_filter_lab.md) for the full write-up.

## What's in the package (`lib/`)

| API | Purpose |
|---|---|
| `ColorMatrixUtils` | Pure 4×5 colour-matrix math — brightness, contrast, saturation, sepia, warmth, fade, gooey alpha, hue, and composition. Multiply on `0..1`, offset column on `0..255`. |
| `FilterMatrixBuilder` | Composes an ordered adjustment pipeline into one `ColorFilter.matrix`-ready matrix (order fixed & unit tested). |
| `PhotoFilterPreset` | Instagram-style presets (Original / Warm Film / Cool Fade / High Contrast / B&W). |
| `SvgRasterizer` | SVG → `dart:ui.Image` with a size-keyed cache, in-flight de-duplication, an output-resolution cap, and disposal safety. |

These are unit tested in `test/`.

## The runnable demo (`example/`)

The interactive 8-section lab screen, its Cubit, assets and shaders live in the
`example/` host app under `example/lib/features/svg_filter_lab/`.

```bash
flutter pub get
cd example && flutter run          # opens a debug-gated "Open SVG Filter Lab" entry
```

Route: `/debug/svg-filter-lab` (visible in debug/profile builds only).

## Verify

```bash
flutter analyze          # package + example
flutter test             # package unit tests
cd example && flutter test
```

Built & verified with Flutter 3.41.9 / Dart 3.11.5. No `build_runner`/codegen.

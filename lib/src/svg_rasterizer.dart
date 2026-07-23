import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

/// Rasterises SVG assets to `dart:ui` [ui.Image]s, with a size-keyed cache,
/// in-flight de-duplication, an output-resolution cap and disposal safety.
///
/// ### Why a dedicated object
///
/// * **Lifecycle** — the rasterizer *owns* every [ui.Image] it produces and
///   disposes them in [dispose]. Callers must not dispose the returned images;
///   they simply stop using them before disposing the rasterizer. This avoids
///   the "use of a disposed image" and "double dispose" traps.
/// * **No duplicate work** — identical `(asset, size)` requests share a single
///   in-flight [Future] and, once complete, a cached image.
/// * **Bounded memory** — the target size is clamped to [maxDimension] so a bad
///   slider value cannot ask the engine for a 20k×20k buffer.
///
/// `PictureInfo.picture` is disposed in a `finally` immediately after
/// rasterisation (flutter_svg's `vg.loadPicture` explicitly hands ownership to
/// the caller), so pictures never leak even if `toImage` throws.
class SvgRasterizer {
  SvgRasterizer({this.maxDimension = 2048});

  /// Hard cap on either output dimension, in physical pixels.
  final int maxDimension;

  final Map<String, ui.Image> _cache = <String, ui.Image>{};
  final Map<String, Future<ui.Image>> _inFlight = <String, Future<ui.Image>>{};
  bool _disposed = false;

  /// Number of images currently held in the cache (for the perf panel).
  int get cachedCount => _cache.length;

  /// Whether [dispose] has been called.
  bool get isDisposed => _disposed;

  String _key(String asset, String? pkg, int w, int h) => '$pkg::$asset::${w}x$h';

  /// Rasterises [assetName] at the given pixel [width]×[height].
  ///
  /// The result is cached; repeated calls with the same key return the same
  /// image instance. The size is clamped to `1..maxDimension`.
  Future<ui.Image> rasterize({
    required String assetName,
    String? packageName,
    required int width,
    required int height,
  }) {
    if (_disposed) {
      return Future<ui.Image>.error(
        StateError('SvgRasterizer used after dispose'),
      );
    }
    final int w = math.max(1, math.min(maxDimension, width));
    final int h = math.max(1, math.min(maxDimension, height));
    final String key = _key(assetName, packageName, w, h);

    final ui.Image? cached = _cache[key];
    if (cached != null) return Future<ui.Image>.value(cached);

    final Future<ui.Image>? pending = _inFlight[key];
    if (pending != null) return pending;

    final Future<ui.Image> future = _rasterize(assetName, packageName, w, h, key);
    _inFlight[key] = future;
    return future;
  }

  Future<ui.Image> _rasterize(
    String assetName,
    String? packageName,
    int w,
    int h,
    String key,
  ) async {
    // Always clear the in-flight slot — on success AND on any failure — so a
    // transient error (asset unavailable, decode glitch) does not poison the
    // key with a permanently error-completed Future that blocks all retries.
    try {
      final SvgAssetLoader loader =
          SvgAssetLoader(assetName, packageName: packageName);
      // 2nd positional arg is a nullable BuildContext; null is valid for
      // off-screen rasterisation (falls back to rootBundle).
      final PictureInfo info = await vg.loadPicture(loader, null);

      late final ui.Image image;
      try {
        // `Picture.toImage` clips rather than scales, so re-record the vector
        // art onto a scaled canvas to hit the exact requested pixel size.
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        final ui.Canvas canvas = ui.Canvas(recorder);
        final ui.Size size = info.size;
        if (size.width > 0 && size.height > 0) {
          canvas.scale(w / size.width, h / size.height);
        }
        canvas.drawPicture(info.picture);
        final ui.Picture scaled = recorder.endRecording();
        try {
          image = await scaled.toImage(w, h);
        } finally {
          scaled.dispose();
        }
      } finally {
        // Ownership was handed to us by loadPicture — always dispose.
        info.picture.dispose();
      }

      if (_disposed) {
        // Disposed while we were rasterising: don't leak the fresh image.
        image.dispose();
        throw StateError('SvgRasterizer disposed during rasterization');
      }
      _cache[key] = image;
      return image;
    } finally {
      _inFlight.remove(key);
    }
  }

  /// Disposes cached images without invalidating the rasterizer itself.
  void evict() {
    for (final ui.Image image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
  }

  /// Disposes every cached image and blocks further rasterisation. Any request
  /// still in flight disposes its result on completion instead of caching it.
  void dispose() {
    _disposed = true;
    evict();
    _inFlight.clear();
  }
}

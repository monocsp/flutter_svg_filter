import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The outcome of trying to load a fragment program.
class ShaderLoadResult {
  const ShaderLoadResult({this.program, this.error});

  final ui.FragmentProgram? program;
  final String? error;

  bool get isLoaded => program != null;
}

/// Loads and caches [ui.FragmentProgram]s, converting the many failure modes
/// (asset missing, GLSL compile error, backend without shader support) into a
/// single nullable result instead of a crash.
class ShaderRuntime {
  ShaderRuntime._();

  static final Map<String, ui.FragmentProgram> _cache =
      <String, ui.FragmentProgram>{};

  /// Whether the current backend can run [ui.ImageFilter.shader] at all. This
  /// is `true` only under Impeller, so it doubles as an Impeller-on signal.
  ///
  /// Note: `CustomPainter` + `Paint..shader = FragmentShader` (what this lab
  /// actually uses) works on *both* Skia and Impeller, so shaders can still run
  /// even when this is `false`; this flag specifically gates the
  /// `ImageFilter.shader` API path.
  static bool get isImageFilterShaderSupported =>
      ui.ImageFilter.isShaderFilterSupported;

  /// Loads [assetKey], returning a cached program on repeat calls. Never throws:
  /// on any failure it returns a [ShaderLoadResult] carrying an [error] string.
  static Future<ShaderLoadResult> load(String assetKey) async {
    final ui.FragmentProgram? cached = _cache[assetKey];
    if (cached != null) return ShaderLoadResult(program: cached);
    try {
      final ui.FragmentProgram program =
          await ui.FragmentProgram.fromAsset(assetKey);
      _cache[assetKey] = program;
      return ShaderLoadResult(program: program);
    } catch (e, st) {
      // Compilation / load errors land here (e.g. Impeller off + incompatible
      // shader, or a missing asset). Log for debugging, degrade gracefully.
      debugPrint('ShaderRuntime: failed to load "$assetKey": $e\n$st');
      return ShaderLoadResult(error: '$e');
    }
  }
}

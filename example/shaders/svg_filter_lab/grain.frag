#version 460 core
#include <flutter/runtime_effect.glsl>

// Film-grain / noise shader.
//
// Uniform layout (floats are indexed in declaration order, ignoring samplers;
// the sampler is indexed separately from 0). The Dart side mirrors this in
// `ShaderUniforms`:
//   uSize      -> setFloat(0), setFloat(1)   (first uniform is a vec2)
//   uTime      -> setFloat(2)
//   uIntensity -> setFloat(3)
//   uTexture   -> setImageSampler(0)
uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;
uniform sampler2D uTexture;

out vec4 fragColor;

// Cheap hash noise.
float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / uSize;
  vec4 src = texture(uTexture, uv);

  // Animated grain: reseed with time so it shimmers frame to frame.
  float g = hash(fragCoord + vec2(uTime * 57.0, uTime * 31.0));
  g = (g - 0.5) * 2.0; // remap to [-1, 1]

  // Add grain only where the source is opaque so transparent areas stay clean.
  vec3 col = src.rgb + g * uIntensity * src.a;
  fragColor = vec4(col, src.a);
}

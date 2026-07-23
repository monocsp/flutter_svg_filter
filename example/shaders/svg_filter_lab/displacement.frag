#version 460 core
#include <flutter/runtime_effect.glsl>

// Turbulence + touch displacement ("liquid glass"-ish refraction).
//
// Uniform layout (floats indexed in declaration order, sampler separate):
//   uSize           -> setFloat(0), setFloat(1)  (first uniform is a vec2)
//   uTime           -> setFloat(2)
//   uIntensity      -> setFloat(3)   displacement scale, in pixels
//   uNoiseScale     -> setFloat(4)   spatial frequency of the turbulence
//   uTouch          -> setFloat(5), setFloat(6)  touch point, in pixels
//   uTouchInfluence -> setFloat(7)   ripple strength, in pixels
//   uTexture        -> setImageSampler(0)
uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;
uniform float uNoiseScale;
uniform vec2 uTouch;
uniform float uTouchInfluence;
uniform sampler2D uTexture;

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

// Smooth value noise.
float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;

  // Flowing turbulence field in [-0.5, 0.5].
  float t = uTime;
  vec2 flow = vec2(
    noise(uv * uNoiseScale + vec2(t, 0.0)),
    noise(uv * uNoiseScale + vec2(0.0, t))
  ) - 0.5;

  // Touch ripple that decays with distance from the touch point.
  vec2 touchUv = uTouch / uSize;
  vec2 toTouch = uv - touchUv;
  float dist = length(toTouch) + 1e-4;
  float ripple = sin(dist * 42.0 - t * 6.0) * exp(-dist * 7.0);

  // Combine, converting pixel-space magnitudes to uv-space via uSize.
  vec2 disp = flow * (uIntensity / uSize)
            + (toTouch / dist) * ripple * (uTouchInfluence / uSize);

  fragColor = texture(uTexture, uv + disp);
}

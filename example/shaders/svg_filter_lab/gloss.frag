#version 460 core
#include <flutter/runtime_effect.glsl>

// Glossy gem shader (v2) for the rainbow low-poly heart stone.
//
// Turns a flat rainbow-facet texture into a shiny, dimensional crystal:
//   * a pseudo-normal estimated from the texture's luminance gradient gives
//     each facet a light-facing and shadow side (3D) + crisp facet specular,
//   * a narrow gliding specular streak + a fast bright travelling glint,
//   * a Fresnel-ish rim light on the silhouette,
//   * denser, staggered, rotated star sparkles with a soft bloom + sharp core,
//   * a saturation/contrast grade for a premium feel.
// Derivatives (dFdx) are avoided — normals come from texture taps so it stays
// portable on Impeller.
//
// Uniforms (floats in declaration order, sampler separate from 0):
//   uSize      -> setFloat(0), setFloat(1)   (first uniform is vec2)
//   uTime      -> setFloat(2)
//   uIntensity -> setFloat(3)   specular / highlight strength
//   uSparkle   -> setFloat(4)   sparkle strength
//   uTexture   -> setImageSampler(0)   the stone (rainbow heart, NO face)
uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;
uniform float uSparkle;
uniform sampler2D uTexture;

out vec4 fragColor;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

float hash21(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

vec4 tap(vec2 uv) {
  return texture(uTexture, clamp(uv, 0.0, 1.0));
}

// Energy-limited "screen" blend — brightens without ever clipping past white,
// so highlights keep the underlying facet hue instead of washing out.
vec3 screenBlend(vec3 base, vec3 hi) {
  return 1.0 - (1.0 - base) * (1.0 - clamp(hi, 0.0, 1.0));
}

float lumAt(vec2 uv) {
  vec4 t = tap(uv);
  return t.a > 0.001 ? dot(t.rgb / t.a, LUMA) : 0.0;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec4 texel = tap(uv);
  float a = texel.a;
  if (a < 0.004) {
    fragColor = vec4(0.0);
    return;
  }
  vec3 col = texel.rgb / a; // straight colour
  float t = uTime;
  vec2 e = vec2(0.006);

  // --- Pseudo-normal from the luminance gradient (facet-aware) ---
  float lx = lumAt(uv + vec2(e.x, 0.0)) - lumAt(uv - vec2(e.x, 0.0));
  float ly = lumAt(uv + vec2(0.0, e.y)) - lumAt(uv - vec2(0.0, e.y));
  vec3 n = normalize(vec3(-lx * 2.6, -ly * 2.6, 1.0));

  vec3 lightDir = normalize(vec3(-0.45, -0.55, 0.72));
  vec3 halfDir = normalize(lightDir + vec3(0.0, 0.0, 1.0));
  float diff = max(dot(n, lightDir), 0.0);
  float facetSpec = pow(max(dot(n, halfDir), 0.0), 48.0);

  // Light-facing vs shadow side -> dimensionality.
  col *= 0.82 + 0.34 * diff;
  // Saturation lift for a richer, premium gem.
  float lum0 = dot(col, LUMA);
  col = mix(vec3(lum0), col, 1.18);

  // Highlights below are damped only on the very brightest facets, so already
  // near-white facets don't blow out — but the pastel gem still reads glossy.
  // (Never fully kills highlights: the pastel palette is inherently light.)
  float headroom = 1.0 - 0.6 * smoothstep(0.82, 1.02, dot(col, LUMA));
  // A hue tint pulled from the current facet colour keeps highlights coloured.
  vec3 hueTint = mix(vec3(1.0), normalize(col + 0.08), 0.55);

  // Crisp facet highlights — screen-blended and hue-tinted (not additive white).
  float fspec = min(facetSpec, 0.7) * headroom * uIntensity;
  col = screenBlend(col, hueTint * fspec);

  // --- Gliding narrow specular streak (+ faint shoulder), colour-preserving ---
  vec2 dir = normalize(vec2(0.72, -0.70));
  float proj = dot(uv - 0.5, dir);
  float sweep = mod(t * 0.35, 2.2) - 1.1;
  float streak = pow(exp(-pow((proj - sweep) / 0.033, 2.0)), 1.5); // slim core only
  float shoulder = exp(-pow((proj - sweep) / 0.16, 2.0)) * 0.22;
  vec3 irid = 0.5 + 0.5 * cos(6.2831 * (proj * 2.5 + t * 0.1 + vec3(0.0, 0.33, 0.67)));
  float streakAmt = min(streak * (0.5 + 0.5 * diff) + shoulder, 0.9) * headroom * uIntensity;
  col = screenBlend(col, hueTint * (0.72 + 0.28 * irid) * streakAmt);

  // --- Fast travelling glint: coloured bloom + a tiny white core ---
  vec2 perp = vec2(dir.y, -dir.x);
  float along = dot(uv - 0.5, perp);
  float glintPos = mod(t * 0.9, 2.4) - 1.2;
  float glint = exp(-pow((proj - glintPos) / 0.03, 2.0)) * exp(-pow(along / 0.18, 2.0));
  float glintAmt = glint * pow(0.5 + 0.5 * sin(t * 3.0), 8.0) * uIntensity;
  col += col * glintAmt * 0.45;                 // coloured bloom (keeps hue)
  col = mix(col, vec3(1.0), clamp(glintAmt, 0.0, 1.0) * 0.20); // small white core

  // --- Rim light from the alpha (silhouette) gradient ---
  float ax = tap(uv + vec2(e.x, 0.0)).a - tap(uv - vec2(e.x, 0.0)).a;
  float ay = tap(uv + vec2(0.0, e.y)).a - tap(uv - vec2(0.0, e.y)).a;
  float edge = clamp(length(vec2(ax, ay)) * 1.6, 0.0, 1.0);
  float bias = 0.6 + 0.4 * abs(dot(normalize(vec2(ax, ay) + 1e-5),
                                   normalize(vec2(-1.0, -1.0))));
  col = screenBlend(col, edge * bias * vec3(0.75, 0.9, 1.0) * 0.5);

  // --- Sparkles: staggered, rotated 4-point stars with bloom + sharp core ---
  float sparkle = 0.0;
  const float GRID = 7.0;
  vec2 gi = floor(uv * GRID);
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 cell = gi + vec2(float(i), float(j));
      float present = step(0.42, hash21(cell + 11.7));
      vec2 center = (cell + hash22(cell + 3.3)) / GRID;
      float rnd = hash21(cell + 5.1);
      float rate = 1.2 + rnd * 2.5;
      float tw = pow(0.5 + 0.5 * sin(t * rate + rnd * 6.2831), 7.0);
      vec2 d = (uv - center) * vec2(uSize.x / uSize.y, 1.0);
      float ang = rnd * 6.2831;
      mat2 rot = mat2(cos(ang), -sin(ang), sin(ang), cos(ang));
      vec2 dr = rot * d;
      float armlen = mix(0.08, 0.15, hash21(cell + 9.9));
      float len = length(dr);
      float core = smoothstep(0.03, 0.0, len);
      float bloom = exp(-pow(len / 0.045, 2.0)) * 0.45;
      float rayx = smoothstep(0.004, 0.0, abs(dr.y)) * smoothstep(armlen, 0.0, abs(dr.x));
      float rayy = smoothstep(0.004, 0.0, abs(dr.x)) * smoothstep(armlen, 0.0, abs(dr.y));
      sparkle += present * tw * (core * 1.2 + (rayx + rayy) * 0.8 + bloom);
    }
  }
  // Sparkles punch additively so their white star cores read brilliantly even
  // on the light pastel gem (they are tiny points — no wide-area wash risk).
  col += clamp(sparkle, 0.0, 2.0) * uSparkle;

  // Gentle breathing.
  col *= 1.0 + 0.04 * sin(t * 1.1);

  col = clamp(col, 0.0, 1.0);
  fragColor = vec4(col * a, a);
}

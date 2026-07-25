#version 460 core
#include <flutter/runtime_effect.glsl>

// 3×3 convolution (emboss), the native counterpart of SVG's feConvolveMatrix.
//
// Zero-sum emboss kernel (flat areas → mid-gray, edges → relief):
//   -1 -1  0
//   -1  0  1
//    0  1  1
//
// Uniform layout (floats indexed in declaration order, sampler separate):
//   uSize   -> setFloat(0), setFloat(1)  (vec2)
//   uAmount -> setFloat(2)   0 = original, 1 = full emboss
//   uTexture-> setImageSampler(0)
uniform vec2 uSize;
uniform float uAmount;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 px = 1.0 / uSize;

  vec3 tl = texture(uTexture, uv + px * vec2(-1.0, -1.0)).rgb;
  vec3 t  = texture(uTexture, uv + px * vec2( 0.0, -1.0)).rgb;
  vec3 l  = texture(uTexture, uv + px * vec2(-1.0,  0.0)).rgb;
  vec4 c  = texture(uTexture, uv);
  vec3 r  = texture(uTexture, uv + px * vec2( 1.0,  0.0)).rgb;
  vec3 b  = texture(uTexture, uv + px * vec2( 0.0,  1.0)).rgb;
  vec3 br = texture(uTexture, uv + px * vec2( 1.0,  1.0)).rgb;

  vec3 emboss = (-tl - t - l + r + b + br) + 0.5;
  fragColor = vec4(mix(c.rgb, emboss, uAmount), c.a);
}

#version 460 core
// Two soft spots of light over a plain colour. The differences between
// neighbouring shades are smaller than one step of an 8-bit screen, so the
// colour is counted exactly and noise of one step is added (dithering):
// without it the gradient falls into visible bands.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec3 uBase;
uniform vec4 uFirst;
uniform vec4 uSecond;
// Center (a fraction of the size) and radius (in pixels).
uniform vec3 uFirstAt;
uniform vec3 uSecondAt;

out vec4 fragColor;

float noise(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

vec3 spot(vec3 under, vec2 at, vec4 color, vec3 place) {
  float part = clamp(1.0 - distance(at, place.xy * uSize) / max(place.z, 1.0), 0.0, 1.0);
  return mix(under, color.rgb, color.a * part);
}

void main() {
  vec2 at = FlutterFragCoord().xy;
  vec3 c = spot(spot(uBase, at, uFirst, uFirstAt), at, uSecond, uSecondAt);
  // The sum of two noises: evenly grainy whatever the shade.
  vec2 p = at * 7.0;
  float n = noise(p) + noise(p + 71.0) - 1.0;
  fragColor = vec4(clamp(c + n / 255.0, 0.0, 1.0), 1.0);
}

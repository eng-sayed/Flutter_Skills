#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

// Filled in by the engine for an ImageFilter.shader: the size of the content
// behind the glass and that content itself.
uniform vec2 uSize;
uniform sampler2D uBackdrop;

// Set by the widget, in physical pixels.
uniform vec4 uRect;       // left, top, width, height of the glass
uniform float uRadius;
uniform float uBezel;     // width of the curved edge
uniform float uRefraction; // how far the edge bends what is behind it
uniform float uSaturation;
uniform vec4 uTint;

out vec4 fragColor;

float roundedBox(vec2 p, vec2 halfSize, float r) {
  vec2 q = abs(p) - halfSize + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

vec3 backdrop(vec2 pixel) {
  vec2 uv = clamp(pixel / uSize, vec2(0.001), vec2(0.999));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv).rgb;
}

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  vec2 halfSize = uRect.zw * 0.5;
  vec2 p = pixel - uRect.xy - halfSize;
  float d = roundedBox(p, halfSize, uRadius);

  vec2 step = vec2(1.0, 0.0);
  vec2 normal = vec2(
    roundedBox(p + step.xy, halfSize, uRadius) - roundedBox(p - step.xy, halfSize, uRadius),
    roundedBox(p + step.yx, halfSize, uRadius) - roundedBox(p - step.yx, halfSize, uRadius)
  );
  float len = length(normal);
  normal = len > 0.0001 ? normal / len : vec2(0.0);

  // A quarter-circle bezel: flat in the middle, bending hard at the rim.
  float t = clamp(1.0 + d / uBezel, 0.0, 1.0);
  float bend = 1.0 - sqrt(max(1.0 - t * t, 0.0));
  vec2 shift = -normal * bend * uRefraction;

  // The rim splits the light a little, as thick glass does.
  vec3 color = vec3(
    backdrop(pixel + shift * 1.06).r,
    backdrop(pixel + shift).g,
    backdrop(pixel + shift * 0.94).b
  );

  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = mix(vec3(luma), color, uSaturation);
  color = mix(color, uTint.rgb, uTint.a);
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}

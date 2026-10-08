#version 460 core
#include <flutter/runtime_effect.glsl>

// Slow, domain-warped "aurora" field used as the living background of hero
// surfaces. Dark graphite base, champagne bloom and a whisper of acid accent.
uniform vec2 uSize;
uniform float uTime;
uniform vec2 uPointer; // 0..1 (touch / gyro driven)

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(17.0, 9.0);
    a *= 0.5;
  }
  return v;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float aspect = uSize.x / uSize.y;
  vec2 p = (uv - 0.5) * vec2(aspect, 1.0) * 2.0;

  float t = uTime * 0.05;
  vec2 q = vec2(fbm(p + vec2(0.0, t)), fbm(p + vec2(5.2, 1.3) - t));
  float f = fbm(p + 2.6 * q + vec2(1.7, 9.2) + 0.4 * t);

  vec2 pp = (uPointer - 0.5) * vec2(aspect, 1.0) * 2.0;
  float glow = exp(-dot(p - pp, p - pp) * 2.2);

  vec3 base = vec3(0.039, 0.039, 0.042);
  vec3 graphite = vec3(0.115, 0.108, 0.100);
  vec3 champagne = vec3(0.78, 0.69, 0.55);
  vec3 acid = vec3(0.82, 1.0, 0.30);

  vec3 col = mix(base, graphite, smoothstep(0.25, 0.85, f));
  col = mix(col, champagne * 0.32, smoothstep(0.58, 1.0, q.x) * 0.5);
  col += acid * 0.13 * smoothstep(0.55, 0.95, q.y * f * 2.2);
  col += acid * 0.08 * glow;

  float vig = smoothstep(1.7, 0.15, length(uv - 0.5) * 1.7);
  col *= mix(0.5, 1.0, vig);

  fragColor = vec4(col, 1.0);
}


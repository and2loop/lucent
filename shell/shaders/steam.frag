#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float night;
    vec2 sizePx;
};
layout(binding = 1) uniform sampler2D crisp;
layout(binding = 2) uniform sampler2D blurry;

float az(float x) { return fract(sin(x * 127.1) * 43758.545); }
float ns(vec2 q) {
    vec2 i = floor(q), f = fract(q);
    f = f * f * (3.0 - 2.0 * f);
    vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)),
                            dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.545);
    return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
float fb(vec2 q) { return ns(q) * 0.53 + ns(q * 2.03 + 5.0) * 0.27 + ns(q * 4.1 + 11.0) * 0.13 + ns(q * 8.3 + 3.0) * 0.07; }
vec3 screenBlend(vec3 c, vec3 l) { return 1.0 - (1.0 - c) * (1.0 - clamp(l, 0.0, 1.0)); }

void main() {

    float boxHeight = 800.0 * sizePx.y / sizePx.x;
    vec2 q = qt_TexCoord0 * vec2(800.0, boxHeight);
    vec2 r = (q - vec2(400.0, boxHeight * 0.516)) / vec2(430.0, boxHeight * 0.596);
    float cx = length(r);
    float f1 = fb(q * 0.011 + 7.0), f2 = ns(q * 0.05) * 0.6 + ns(q * 0.13) * 0.4;
    float su = smoothstep(0.0, 0.62, progress * 2.6 - (1.35 - cx) * 0.62 - f1 * 0.85);
    float li = smoothstep(0.0, 0.62, (progress - 0.36) * 1.95 - cx * 1.22 - f1 * 0.62 + 0.36);
    float g = su * (1.0 - li * 0.985);
    vec3 W = texture(crisp, qt_TexCoord0).rgb, F = texture(blurry, qt_TexCoord0).rgb;
    vec3 hz = night > 0.5 ? vec3(0.56, 0.73, 0.90) : vec3(0.97, 0.985, 1.0);
    vec3 v = mix(F, hz, night > 0.5 ? 0.36 + 0.12 * f1 : 0.56) * (0.975 + 0.05 * f2);
    vec3 c = mix(W, v, g * 0.94);
    vec2 ce = floor(q / 5.5);
    vec2 o = (ce + 0.5 + 0.7 * (vec2(az(dot(ce, vec2(1.3, 7.7))), az(dot(ce, vec2(5.1, 2.9)))) - 0.5)) * 5.5;
    float ra = 0.35 + 1.25 * pow(az(dot(ce, vec2(3.7, 9.1))), 3.0);
    vec2 w = q - o;
    float go = smoothstep(0.5, -0.4, length(w) - ra) * smoothstep(0.25, 0.75, g);
    vec3 gg = mix(W, F, 0.3) * (night > 0.5 ? 1.10 : 0.86);
    gg += exp(-length(w + ra * 0.35) / (ra * 0.5)) * 0.35;
    c = mix(c, min(gg, vec3(1.0)), go * 0.55);
    float bd = g * (1.0 - g) * 4.0;
    c = screenBlend(c, hz * bd * (night > 0.5 ? 0.05 : 0.02));
    fragColor = vec4(c, 1.0) * qt_Opacity;
}

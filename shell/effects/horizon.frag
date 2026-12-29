#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float dawns;
};
layout(binding = 1) uniform sampler2D day;
layout(binding = 2) uniform sampler2D night;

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
    vec2 q = qt_TexCoord0 * vec2(800.0, 450.0);
    float e = dawns > 0.5 ? progress : 1.0 - progress;
    float hy = mix(302.0, 286.0, e);
    float dy = q.y - hy;
    float s = dy < 0.0 ? -dy / hy : dy / (450.0 - hy) * 0.82;
    float on = fb(vec2(q.x * 0.006, q.y * 0.014) + 3.0) - 0.5;
    float sx = pow(abs(q.x - 430.0) / 430.0, 1.6) * 0.16;
    float k = smoothstep(0.0, 0.62, e * 1.86 - (s + sx) * 1.10 - on * 0.34 - 0.02);

    k = mix(k, 1.0, smoothstep(0.93, 1.0, e)) * smoothstep(0.0, 0.05, e);
    vec3 di = texture(day, qt_TexCoord0).rgb;
    vec3 no = texture(night, qt_TexCoord0).rgb;
    vec3 ca = mix(vec3(1.0, 0.60, 0.42), vec3(1.0, 0.83, 0.62), smoothstep(0.0, 0.8, e));
    vec3 ro = vec3(0.86, 0.55, 0.66);
    vec3 c = mix(no, di, k);
    float bf = k * (1.0 - k) * 4.0;
    c = screenBlend(c, mix(ro, ca, smoothstep(0.0, 0.6, 1.0 - s)) * bf * 0.30);
    float ar = sin(3.1416 * progress);
    float so = exp(-pow(dy / mix(16.0, 52.0, e), 2.0)) * exp(-pow((q.x - 430.0) / mix(190.0, 420.0, e), 2.0));
    c = screenBlend(c, ca * so * ar * 0.72);
    float re = step(0.0, dy) * exp(-pow((q.x - 430.0) / 70.0, 2.0)) * exp(-dy / 80.0) * (0.6 + 0.4 * sin(q.y * 1.9 + ns(q * vec2(0.05, 0.4)) * 6.0));
    c = screenBlend(c, ca * re * ar * 0.22);
    fragColor = vec4(c, 1.0) * qt_Opacity;
}

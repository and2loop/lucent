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
    vec2 origin;
    vec2 field;
};
layout(binding = 1) uniform sampler2D wallpaper;

vec3 screenBlend(vec3 c, vec3 l) { return 1.0 - (1.0 - c) * (1.0 - clamp(l, 0.0, 1.0)); }
float box(vec2 q, vec2 h, float r) { vec2 d = abs(q) - h + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float gt(vec2 z, vec2 h, float be) {
    float r = min(h.x, h.y);
    float d = box(z, h, r);
    float u = clamp(abs(z.x) / max(h.x, 1.0), 0.0, 1.0);
    be *= smoothstep(1.3, 2.8, h.x / max(h.y, 0.1));
    float e = u * u * (3.0 - 2.0 * u);
    return d - r * be * (e * 1.05 - 0.42);
}

void main() {
    float k = sizePx.x / 800.0;
    vec2 q = qt_TexCoord0 * sizePx / k;
    vec2 O = origin / k;
    vec2 middle = vec2(800.0, 800.0 * sizePx.y / sizePx.x);
    bool n = night > 0.5;
    float T = progress * 800.0;
    float w = clamp((T - 230.0) / 570.0, 0.0, 1.0);
    vec2 k0 = (q - O) * vec2(1.0, 1.08);
    float R0 = length(k0);
    vec2 nn = k0 / max(R0, 1.0);
    float f = -26.0 + 700.0 * (1.0 - pow(1.0 - w, 1.7));
    float x = R0 - f;
    float am = smoothstep(0.0, 0.05, w) * pow(1.0 - w, 1.2);
    float an = 15.0 + 0.040 * max(f, 0.0);
    float pa = exp(-pow(x / an, 2.0));
    float se = 0.42 * exp(-pow((x + an * 3.1) / (an * 1.2), 2.0));
    float ds = (-x / an) * pa * 1.6 + (-(x + an * 3.1) / (an * 1.2)) * se * 1.6;
    vec3 c = texture(wallpaper, (q + nn * ds * 6.5 * am) / middle).rgb;
    float den = w > 0.0 ? smoothstep(an * 0.5, -an * 1.1, x) : 0.0;
    den = max(den, smoothstep(0.90, 1.0, progress));
    float lu = ds * dot(nn, normalize(vec2(-0.5, -0.86))) * am;
    vec3 glow = vec3(0.82, 0.95, 1.0) * max(lu, 0.0) * (n ? 0.22 : 0.40)
             + vec3(0.80, 0.95, 1.0) * exp(-pow((x - an * 0.35) / 1.5, 2.0)) * am * (n ? 0.20 : 0.32);
    float alpha = clamp(1.0 - den + max(-lu, 0.0) * (n ? 0.20 : 0.10), 0.0, 1.0);
    vec3 col = c * (1.0 - den) + glow;

    if (T < 260.0) {
        float a = clamp(T / 180.0, 0.0, 1.0);
        a = a * a * (3.0 - 2.0 * a);
        float ca2 = smoothstep(180.0, 255.0, T);
        float be = 0.34 * sin(3.1416 * a);
        vec2 h = mix(field / k, vec2(10.4), a) * (1.0 - ca2 * 0.90);
        float te = sin(clamp((T - 105.0) / 125.0, 0.0, 1.0) * 6.28) * (1.0 - ca2);
        h *= vec2(1.0 - 0.10 * te, 1.0 + 0.16 * te);
        vec2 z0 = q - O;
        float d = gt(z0, h, be);
        float rr = min(h.x, h.y) * (1.0 + be * 0.6);
        vec2 nd = vec2(gt(z0 + vec2(0.2, 0.0), h, be) - d, gt(z0 + vec2(0.0, 0.2), h, be) - d);
        nd /= max(length(nd), 0.0001);
        float bo = 1.0 - clamp(-d / max(rr, 0.01), 0.0, 1.0);
        float al = sqrt(max(1.0 - bo * bo, 0.0));
        vec3 N = normalize(vec3(nd * bo, al + 0.001));
        float gy = dot(N.xy, vec2(0.34, 0.94));
        float aa = 0.6;
        vec3 cl = n ? vec3(0.66, 0.88, 1.0) : vec3(0.94, 0.985, 1.0);
        vec3 b = texture(wallpaper, (q - nd * pow(bo, 1.6) * (10.0 + 16.0 * a)) / middle).rgb;
        b = n ? b * 1.10 + vec3(0.015, 0.04, 0.07) : b * vec3(0.93, 0.985, 1.02) + 0.03;
        b *= 1.0 - (n ? 0.30 : 0.26) * smoothstep(0.05, -0.95, gy);
        b = screenBlend(b, cl * pow(max(gy, 0.0), 1.7) * (n ? 0.50 : 0.62));
        b = screenBlend(b, cl * pow(bo, 5.0) * (0.20 + 0.34 * max(-gy, 0.0)));
        vec3 H1 = normalize(vec3(-0.40, -0.86, 1.62));
        float sp = max(dot(N, H1), 0.0);
        float la = mix(smoothstep(58.0, 20.0, abs(z0.x + 12.0)), 1.0, a);
        b = screenBlend(b, vec3(1.0) * (pow(sp, 150.0) * 0.95 * a + pow(sp, 18.0) * 0.15 * la
            + exp(-pow(length((z0 + h * vec2(0.52, 0.50)) / vec2(h.x * 0.27, h.y * 0.17)), 2.0)) * 0.72 * (1.0 - a) * (1.0 - a)));
        vec3 H2 = normalize(vec3(0.46, 0.80, 1.50));
        b = screenBlend(b, cl * pow(max(dot(N, H2), 0.0), 120.0) * 0.45 * a);
        b = mix(b, cl, exp(-pow((d + 1.1) / 0.55, 2.0)) * (0.26 + 0.30 * abs(gy)));
        b *= 1.0 - 0.26 * exp(-pow((d + 0.15) / 0.38, 2.0));
        float covers = smoothstep(aa, -aa, d) * step(0.6, min(h.x, h.y));
        col = mix(col, b, covers);
        alpha = mix(alpha, 1.0, covers);
    }
    fragColor = vec4(col, alpha) * qt_Opacity;
}

// SPDX-License-Identifier: GPL-3.0-or-later


#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 sizePx;
    vec4 box;
    float cornerRadius;
    float spread;
    vec4 shadowTint;
    vec4 glow;
    float edgeCurve;
    float pasted;
    float soft;
};

float boxRounded(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float distSec(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}
vec2 dotEdge(float t) {
    float u = 1.0 - t;
    return vec2(18.0 * t * t, 33.0 + u * u * (13.0 + 2.0 * t));
}
float dEdge(vec2 p, float boxWidth) {
    float sx = max(0.0, min(p.x, boxWidth - p.x));
    if (sx > 48.0)
        return p.y - 33.0;
    vec2 q = vec2(sx, p.y);
    float d = length(vec2(max(18.0 - sx, 0.0), p.y - 33.0));
    vec2 a = vec2(0.0, 46.0);
    for (int i = 1; i <= 16; i++) {
        vec2 b = dotEdge(float(i) / 16.0);
        d = min(d, distSec(q, a, b));
        a = b;
    }
    float yb = 33.0;
    if (sx < 18.0) {
        float t = sqrt(sx / 18.0);
        float u = 1.0 - t;
        yb = 33.0 + u * u * (13.0 + 2.0 * t);
    }
    return p.y < yb ? -d : d;
}

float gaussBorder(float x) {
    float ax = abs(x);
    float t = 1.0 / (1.0 + 0.3275911 * ax);
    float y = 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-ax * ax);
    float erfVal = x >= 0.0 ? y : -y;
    return 0.5 * (1.0 - erfVal);
}

float distShape(vec2 p, vec2 center, vec2 middle, float r) {
    if (edgeCurve > 0.5)
        return dEdge(p - box.xy, box.z);
    if (pasted > 0.5)
        return p.y - (box.y + box.w);
    return boxRounded(p - center, middle, r);
}

void main() {
    vec2 p = qt_TexCoord0 * sizePx;
    vec2 middle = 0.5 * box.zw;
    vec2 center = box.xy + middle;
    float r = min(cornerRadius, min(middle.x, middle.y));

    if (soft > 0.5) {
        float d0 = distShape(p, center, middle, r);
        float outside = clamp(d0 + 0.5, 0.0, 1.0);
        float ds = distShape(p - vec2(0.0, 3.0), center, middle, r);

        float as = shadowTint.a * gaussBorder(ds * 0.157135) * (1.0 - smoothstep(11.0, 17.0, ds));
        fragColor = vec4(shadowTint.rgb * as, as) * outside * qt_Opacity;
        return;
    }

    float ds = boxRounded(p - center - vec2(0.0, 9.0 * spread), middle, r);
    float as = shadowTint.a * exp(-max(ds, 0.0) / (12.0 * spread)) * (1.0 - smoothstep(20.0 * spread, 38.0 * spread, ds));
    float dl = boxRounded(p - center - vec2(0.0, 13.0 * spread), middle, r) + 9.0 * spread;
    float al = glow.a * exp(-max(dl, 0.0) / (5.0 * spread));
    vec4 col = vec4(shadowTint.rgb * as, as);
    col = vec4(glow.rgb * al, al) + col * (1.0 - al);

    float outside = clamp(boxRounded(p - center, middle, r) + 0.5, 0.0, 1.0);
    fragColor = col * outside * qt_Opacity;
}

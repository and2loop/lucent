// SPDX-License-Identifier: GPL-3.0-or-later


#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 sizePx;
    float cornerRadius;
    float pasted;
    float night;
    float mx;
    float isActive;
    float rippleProgress;
    vec2 rippleCenter;
    float lensStrength;
    float opaque;
    vec4 topColor;
    vec4 middleColor;
    vec4 bottomColor;
    vec4 cAccent;
    vec4 cText;
    float density;
    float edgeCurve;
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

vec4 over(vec4 dst, vec3 rgb, float a) {
    a = clamp(a, 0.0, 1.0);
    return vec4(rgb * a, a) + dst * (1.0 - a);
}

float gs(float x, float s) { return exp(-x * x / (s * s)); }

void main() {
    vec2 tam = sizePx;
    vec2 p = qt_TexCoord0 * sizePx;
    vec2 c = 0.5 * tam;
    bool bar = pasted > 0.5;
    bool isEdge = edgeCurve > 0.5;
    float r = min(cornerRadius, min(c.x, c.y));
    float n = clamp(night, 0.0, 1.0);

    float d = isEdge ? dEdge(p, tam.x) : (bar ? p.y - tam.y : boxRounded(p - c, c, r));
    float inside = clamp(0.5 - d, 0.0, 1.0);
    if (inside <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec2 g = vec2(0.0, 1.0);
    if (isEdge) {
        if (min(p.x, tam.x - p.x) <= 32.0) {
            const float h = 0.75;
            g = vec2(dEdge(p + vec2(h, 0.0), tam.x) - dEdge(p - vec2(h, 0.0), tam.x),
                     dEdge(p + vec2(0.0, h), tam.x) - dEdge(p - vec2(0.0, h), tam.x));
            g /= max(length(g), 0.001);
        }
    } else if (!bar) {
        const float h = 0.75;
        g = vec2(boxRounded(p - c + vec2(h, 0.0), c, r) - boxRounded(p - c - vec2(h, 0.0), c, r),
                 boxRounded(p - c + vec2(0.0, h), c, r) - boxRounded(p - c - vec2(0.0, h), c, r));
        g /= max(length(g), 0.001);
    }
    float pf = max(-d, 0.0);
    float heightBase = isEdge ? 33.0 : max(tam.y, 1.0);
    float v = clamp(p.y / heightBase, 0.0, 1.0);
    float arr = bar ? 0.0 : max(dot(g, vec2(-0.22, -0.975)), 0.0);
    float aba = bar ? (isEdge ? max(dot(g, vec2(0.30, 0.954)), 0.0) : 0.954) : max(dot(g, vec2(0.30, 0.954)), 0.0);
    vec3 cB = bottomColor.rgb, cK = cAccent.rgb;

    float cut = mix(0.46, 0.50, n);
    vec3 C = v < cut
        ? mix(topColor.rgb, middleColor.rgb, v / cut)
        : mix(middleColor.rgb, cB, (v - cut) / max(1.0 - cut, 0.01));
    float gr = smoothstep(0.0, 1.5, pf);
    float a = mix(mix(density * 0.88, density, gr), 1.0, opaque);
    vec4 col = vec4(C * a, a);

    vec3 brightness = mix(vec3(1.0), mix(vec3(1.0), cK, 0.34), n);
    float relX = (p.x - c.x) / max(c.x, 1.0);
    float curveMeniscus = (bar ? 0.32 : 0.18) + (bar ? 0.04 : 0.045) * cos(relX * 1.4);
    float sheen = smoothstep(curveMeniscus + 0.03, curveMeniscus - 0.03, v) * max(1.0 - v * (bar ? 1.4 : 1.9), 0.0);
    col = over(col, mix(mix(vec3(1.0), cK, 0.04), mix(vec3(1.0), cK, 0.18), n),
                sheen * mix(0.13, 0.08, n) * (bar ? 0.7 : 1.0) * lensStrength);

    float anc = bar ? 4.0 : min(mix(5.0, 7.0, smoothstep(70.0, 400.0, tam.y)), tam.y * 0.12);
    float botGlow = bar ? pow(aba, 1.3) * exp(-pf / anc)
                          : smoothstep(0.78, 1.0, v) * smoothstep(anc * 2.0, 0.0, pf);
    col = over(col, cK, botGlow * mix(0.14, 0.18, n) * lensStrength);

    float refr = exp(-max(pf - 1.0, 0.0) / 1.6) * smoothstep(0.45, 1.2, pf);
    vec3 tintRefr = mix(cK, mix(cK, mix(vec3(1.0), cK, 0.30), 0.25), arr);
    float maskRefr = bar ? pow(aba, 1.4) : (0.16 + 0.52 * pow(aba, 1.5) + 0.30 * pow(arr, 1.5));
    col = over(col, tintRefr, refr * maskRefr * mix(0.26, 0.24, n) * lensStrength);

    float sig = exp(-abs(p.x - mx) / 170.0) * isActive * 0.75;
    float edge1px = smoothstep(0.25, 0.85, pf) * (1.0 - smoothstep(1.10, 2.0, pf));
    float glowUp = bar ? 0.0 : clamp(0.28 + 0.72 * arr + sig, 0.0, 1.0);
    float glowDown = 0.22 + 0.58 * aba;
    float strengthEdge = bar ? (0.48 * aba) : max(glowUp, glowDown * 0.78);
    col = over(col, brightness, edge1px * strengthEdge * mix(0.88, 0.68, n));
    float outer = 1.0 - smoothstep(0.15, 0.95, pf);
    vec3 outerCol = mix(mix(cText.rgb, cK, 0.45), vec3(0.01, 0.06, 0.12), n);
    col = over(col, outerCol, outer * mix(0.22, 0.50, n));

    if (rippleProgress >= 0.0 && rippleProgress < 1.0) {
        vec2 dv = p - rippleCenter;
        float dist = length(dv) + 0.01;
        float x = (dist - rippleProgress * 330.0) / 15.0;
        vec2 w = dv / dist * sin(x * 2.2) * exp(-x * x) * (1.0 - rippleProgress) * (1.0 - rippleProgress);
        float l = dot(w, vec2(-0.4, -0.9));
        col = over(col, l > 0.0 ? vec3(1.0) : cB * mix(0.75, 0.4, n), abs(l) * mix(0.60, 0.40, n));
    }

    fragColor = col * inside * qt_Opacity;
}

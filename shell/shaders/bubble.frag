#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float p;
    float night;
    vec2 sizePx;
    vec2 origin;
};
layout(binding = 1) uniform sampler2D photo;

const vec2 cardItem = vec2(172.0, 156.0);
const vec2 cross = vec2(157.0, 14.0);

float box(vec2 q, vec2 h, float r) {
    vec2 d = abs(q) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
float random(float x) { return fract(sin(x * 127.1) * 43758.545); }
vec4 over(vec3 color, float alpha, vec4 below) { return vec4(color, 1.0) * alpha + below * (1.0 - alpha); }

void main() {
    vec2 q = origin + qt_TexCoord0 * sizePx;
    float mo = 1.0 - pow(1.0 - smoothstep(0.0, 0.44, p), 2.2);
    vec2 middle = cardItem * 0.5;
    vec2 center = middle + vec2(0.0, -9.0 * mo);
    vec2 hh = mix(middle, vec2(80.0), mo) * (1.0 + 0.035 * sin(p * 17.0) * mo * (1.0 - p));
    float rr = mix(14.0, 79.0, pow(mo, 0.7));
    vec2 v = q - center;
    float a = atan(v.y, v.x);
    float d = box(v, hh, rr) + sin(a * 3.0 + p * 13.0) * 1.6 * mo + sin(a * 2.0 - p * 9.0) * 1.3 * mo;
    vec2 nn = v / max(length(v), 0.01);
    float r = clamp(1.0 + d / 80.0, 0.0, 1.0);

    float gap = p < 0.56 ? -9.0 : pow((p - 0.56) / 0.44, 0.8) * 215.0;
    float di = length(q - cross) + 3.0 * sin(a * 9.0 + 4.0) * step(0.56, p);
    float stays = smoothstep(gap - 1.0, gap + 1.5, di);

    float shadowTint = 0.16 * exp(-max(d, 0.0) / 13.0) * step(0.0, d) * mo * stays * (1.0 - smoothstep(0.5, 0.8, p));
    vec4 s = vec4(0.0, 0.0, 0.0, shadowTint);

    float inside = smoothstep(0.8, -0.8, d) * stays;
    if (inside > 0.0) {

        vec2 u = middle + v / hh * middle * (1.0 - 0.16 * mo * (1.0 - r * r));
        vec4 w = all(greaterThanEqual(u, vec2(0.0))) && all(lessThanEqual(u, cardItem)) ? texture(photo, u / cardItem) : vec4(0.0);
        vec4 z = w * (1.0 - smoothstep(0.06, 0.40, p));

        float th = r * r * 1.25 + v.y * 0.0065 + 0.12 * sin(v.x * 0.035 + p * 6.0) + 0.10 * sin(v.y * 0.05 - p * 5.0);
        vec3 ir = 0.5 + 0.5 * cos(6.2831 * (th * vec3(1.0, 1.13, 1.32) + vec3(0.02, 0.36, 0.66)));
        ir = mix(vec3(dot(ir, vec3(0.33))), ir, night > 0.5 ? 0.50 : 0.55);
        ir = mix(ir, vec3(0.45, 0.86, 1.0), night > 0.5 ? 0.38 : 0.30);
        float fu = (0.05 + 0.62 * pow(r, 3.2)) * mo;
        if (night > 0.5) {
            vec3 glow = ir * fu * 0.85;
            float al = dot(glow, vec3(0.3333));
            z = vec4(glow, al) + z * (1.0 - al);
        } else {
            z = over(ir * mix(vec3(1.0), ir, 0.75), min(fu * 0.85, 1.0), z);
        }

        vec2 l = (v - vec2(-31.0, -37.0)) * mat2(0.76, 0.65, -0.65, 0.76);
        float lu = exp(-pow(length(l / vec2(19.0, 8.5)), 3.0));
        float cr = smoothstep(0.80, 0.88, r) * smoothstep(0.985, 0.93, r) * smoothstep(0.55, 0.95, dot(nn, normalize(vec2(0.62, 0.78))));
        z = over(vec3(1.0), min((lu * 0.80 + cr * 0.55) * mo, 1.0), z);
        z = over(night > 0.5 ? vec3(0.86, 0.97, 1.0) : vec3(0.30, 0.60, 0.80),
                  exp(-abs(d + 1.1) / 0.9) * (night > 0.5 ? 0.62 : 0.55) * mo, z);
        z = over(vec3(0.9, 0.97, 1.0), exp(-abs(di - gap) / 1.8) * step(0.56, p) * 0.75, z);
        s = z * inside + s * (1.0 - inside);
    }

    if (p > 0.56) {
        for (int i = 0; i < 30; i++) {
            float f = float(i);
            float g = f / 30.0 * 6.2831 + random(f) * 0.2;
            vec2 dn = vec2(cos(g), sin(g));
            vec2 o = center + dn * (80.0 * mix(1.0, 0.72, random(f + 7.0)));
            float born = 0.56 + pow(length(o - cross) / 215.0, 1.25) * 0.44;
            float life = (p - born) / 0.30;
            if (life > 0.0 && life < 1.0) {
                vec2 po = o + dn * (5.0 + 11.0 * random(f + 3.0)) * (1.0 - pow(1.0 - life, 2.0)) + vec2(0.0, 9.0 * life * life);
                float ra = (0.8 + 2.1 * random(f + 11.0)) * (1.0 - life * 0.6);
                float ma = smoothstep(0.6, -0.5, length(q - po) - ra) * (1.0 - life * life);
                vec3 drop = night > 0.5 ? vec3(0.82, 0.95, 1.0) : vec3(0.42, 0.62, 0.76);
                drop += exp(-length(q - po + ra * 0.35) / (ra * 0.45)) * 0.8;
                s = over(min(drop, vec3(1.0)), ma * 0.85, s);
            }
        }
    }
    fragColor = s * qt_Opacity;
}

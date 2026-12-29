#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float level;
    float sway;
    float curl;
    float wavePhase;
    float cornerRadius;
    float night;
    vec2 sizePx;
    vec4 coral;
};

float shape(vec2 q, vec2 h, float r) {
    vec2 d = abs(q) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
vec4 over(vec3 color, float alpha, vec4 below) { return vec4(color, 1.0) * alpha + below * (1.0 - alpha); }

void main() {
    vec2 sx = qt_TexCoord0 * sizePx;
    float d = shape(sx - sizePx * 0.5, sizePx * 0.5, cornerRadius);
    float u = sx.x / sizePx.x * 2.0 - 1.0;
    float swell = sway * u * 17.0 + curl * cos(3.1416 * (u + 1.0)) * 6.0
              + (abs(sway) + abs(curl)) * 1.1 * sin(sx.x * 0.075 + wavePhase * 9.0);
    float ys = (sizePx.y + 6.0) * (1.0 - level) + swell;
    float behind = ys - 3.5 - sway * u * 9.0 + curl * sin(u * 4.0) * 3.0;
    float w2 = smoothstep(-0.8, 0.8, sx.y - behind);
    float w = smoothstep(-0.7, 0.7, sx.y - ys);
    float deep = clamp((sx.y - ys) / 70.0, 0.0, 1.0);
    vec3 liquor = night > 0.5 ? mix(vec3(0.84, 0.28, 0.35), vec3(0.68, 0.14, 0.22), deep)
                             : mix(vec3(1.0, 0.64, 0.68), vec3(0.95, 0.46, 0.53), deep);
    vec4 s = vec4(0.0);
    s = over(liquor, (night > 0.5 ? 0.35 : 0.38) * w2 * (1.0 - w), s);
    s = over(liquor, (night > 0.5 ? 0.76 : 0.72) * w, s);

    float free = smoothstep(126.0, 190.0, sx.x) * (1.0 - smoothstep(sizePx.x - 66.0, sizePx.x - 34.0, sx.x));
    float highlight = night > 0.5 ? free : 1.0;

    s = over(vec3(1.0, 0.82, 0.84), exp(-abs(sx.y - ys - 0.6) / 0.9) * (night > 0.5 ? 0.66 : 0.9) * step(0.01, level) * highlight, s);
    s = over(vec3(1.0, 0.72, 0.76), exp(-max(sx.y - ys, 0.0) / 7.0) * w * 0.20 * highlight, s);
    float brightness = exp(-pow((u + 0.62 - 0.10 * sway) / 0.10, 2.0)) + 0.5 * exp(-pow((u - 0.70 - 0.08 * sway) / 0.05, 2.0));
    s = over(vec3(1.0), brightness * w * (night > 0.5 ? 0.07 * free : 0.14), s);
    s = over(coral.rgb, exp(d / 3.0) * (night > 0.5 ? 0.12 : 0.08), s);
    fragColor = s * smoothstep(0.6, -0.6, d) * qt_Opacity;
}

#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float kindName;
    vec2 sizePx;
    vec2 origin;
};
layout(binding = 1) uniform sampler2D photo;

vec3 en(vec2 q) { return texture(photo, clamp(q / sizePx, 0.0, 1.0)).rgb; }

void main() {
    vec2 q = qt_TexCoord0 * sizePx;
    vec2 v = q - origin;
    float r = length(v);
    vec2 n = v / max(r, 1.0);
    if (kindName < 0.5) {

        float d = r - progress * length(sizePx) * 1.1
                  - 9.0 * sin(atan(v.y, v.x + 0.001) * 7.0 + progress * 10.0) * (1.0 - progress);
        float front = exp(-abs(d) / 30.0);
        float outside = smoothstep(-2.0, 2.0, d);
        vec3 glow = vec3(0.75, 0.93, 1.0) * (exp(-abs(d) / 5.0) * 0.55 + front * 0.12) * (1.0 - progress * 0.7);
        fragColor = vec4(en(q + n * front * 20.0) * outside + glow, outside) * qt_Opacity;
    } else {

        float p = 1.0 - pow(1.0 - progress, 1.6);
        float x = r - p * length(sizePx) * 1.05;
        float band = exp(-abs(x) / 58.0) * (1.0 - p);
        float ripple = sin(x / 17.0) * band;
        float alpha = smoothstep(0.02, 0.30, band);
        vec3 color = en(q + n * ripple * 17.0) + max(ripple, 0.0) * 0.20 * vec3(0.8, 0.95, 1.0);
        fragColor = vec4(color * alpha, alpha) * qt_Opacity;
    }
}

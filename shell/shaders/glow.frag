#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float cornerRadius;
    float center;
    float intensity;
    float night;
    vec2 sizePx;
    vec4 box;
    vec4 tone;
};

float shape(vec2 q, vec2 h, float r) {
    vec2 d = abs(q) - h + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

vec4 over(vec4 isHovered, vec4 below) { return isHovered + below * (1.0 - isHovered.a); }

void main() {
    vec2 q = qt_TexCoord0 * sizePx;
    vec2 middle = box.zw * 0.5;
    float d = shape(q - (box.xy + middle), middle, cornerRadius);
    float inside = smoothstep(0.5, -0.8, d);
    float outside = step(0.0, d) * exp(-max(d, 0.0) / 11.0);
    float dx = q.x - center;
    float downward = box.y + box.w;
    vec3 k = tone.rgb;
    float wide = exp(-dx * dx / 3000.0 - pow((q.y - downward - 4.0) / 42.0, 2.0));
    float core = exp(-dx * dx / 760.0 - pow((q.y - downward - 1.0) / 13.0, 2.0));
    float rim = exp(-abs(d + 1.0)) * exp(-dx * dx / 5200.0) * 0.95;
    float halo = outside * exp(-dx * dx / 3600.0);
    vec4 s;
    if (night > 0.5) {

        vec3 glow = 1.0 - (1.0 - min(k * wide * 0.95, 1.0)) * (1.0 - mix(k, vec3(1.0), 0.6) * core * 0.75);
        glow = glow * inside + k * halo * 0.55;
        s = vec4(glow, dot(glow, vec3(0.3333)));
        s = over(vec4(mix(k, vec3(1.0), 0.5), 1.0) * rim * inside, s);
    } else {
        float a = min(wide * 1.15, 1.0) * inside;

        vec3 pane = mix(vec3(0.95, 0.97, 0.98), vec3(0.67, 0.83, 0.92), clamp((q.y - box.y) / box.w, 0.0, 1.0));
        s = vec4(mix(vec3(1.0), k, 0.92) * pane, 1.0) * a;
        s = over(vec4(mix(k, vec3(1.0), 0.72), 1.0) * core * 0.75 * inside, s);
        s = over(vec4(mix(k, vec3(1.0), 0.18), 1.0) * rim * inside, s);
        s = over(vec4(k, 1.0) * halo * 0.30, s);
    }
    fragColor = s * intensity * qt_Opacity;
}

#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

// Glass marble used by the start orb: deep edges, light pooling at the bottom
// and a soft dome reflection, in whatever tone it is given.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float night;
    float pixel;
    vec4 tone;
};

float ellipse(vec2 p, vec2 centre, vec2 radii) { return length((p - centre) / radii); }

void main() {
    vec2 p = qt_TexCoord0 * 2.0 - 1.0;
    float r = length(p);
    float covers = 1.0 - smoothstep(1.0 - pixel * 1.4, 1.0, r);

    // Saturated shade of the same hue, so the rim never turns into a navy outline.
    vec3 deep = tone.rgb * mix(vec3(1.0), tone.rgb, 0.55) * (night > 0.5 ? 0.72 : 0.80);
    vec3 pale = mix(tone.rgb, vec3(1.0), 0.55);

    vec3 col = mix(mix(tone.rgb, vec3(1.0), 0.14), tone.rgb, smoothstep(-0.8, 0.3, p.y));
    float depth = smoothstep(0.30, 1.0, length(p - vec2(0.0, 0.16)));
    col = mix(col, deep, depth * depth * 0.95);

    float pool = exp(-pow(ellipse(p, vec2(0.0, 0.62), vec2(0.66, 0.36)), 2.0) * 1.4);
    col = mix(col, pale, pool * 0.82);

    // Fresnel light grazing the lower edge.
    float rim = smoothstep(0.76, 0.93, r) * (1.0 - smoothstep(0.93, 1.0, r));
    col = mix(col, pale, rim * smoothstep(0.1, 0.9, p.y) * 0.55);

    float dome = 1.0 - smoothstep(1.0 - pixel * 2.2, 1.0 + pixel * 0.6, ellipse(p, vec2(0.0, -0.53), vec2(0.60, 0.36)));
    float fall = 1.0 - smoothstep(-0.89, -0.17, p.y);
    col = mix(col, vec3(1.0), dome * mix(0.08, 0.90, fall));

    float spark = exp(-pow(ellipse(p, vec2(-0.30, -0.66), vec2(0.16, 0.11)), 2.0));
    col = mix(col, vec3(1.0), spark * 0.7);

    fragColor = vec4(col, 1.0) * covers * qt_Opacity;
}

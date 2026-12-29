#version 440
// SPDX-License-Identifier: GPL-3.0-or-later

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
};
layout(binding = 1) uniform sampler2D photo;

void main() {
    vec3 c = texture(photo, qt_TexCoord0).rgb;
    float glow = dot(c, vec3(0.2126, 0.7152, 0.0722));
    fragColor = vec4(mix(c, vec3(glow), progress) * (1.0 - 0.2 * progress), 1.0) * qt_Opacity;
}

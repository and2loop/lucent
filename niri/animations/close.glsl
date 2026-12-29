// SPDX-License-Identifier: GPL-3.0-or-later

vec4 close_color(vec3 coords_geo, vec3 size_geo) {
    float p = 1.0 - niri_clamped_progress;
    float s = mix(0.965, 1.0, p);
    vec2 uv = (coords_geo.xy - 0.5) / s + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0)
        return vec4(0.0);
    return texture2D(niri_tex, (niri_geo_to_tex * vec3(uv, 1.0)).st) * p;
}

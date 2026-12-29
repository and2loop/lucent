// SPDX-License-Identifier: GPL-3.0-or-later
vec4 open_color(vec3 coords_geo, vec3 size_geo) {
    return texture2D(niri_tex, (niri_geo_to_tex * coords_geo).st) * niri_clamped_progress;
}

# Assets

Lucent starts with `day.jpg` by day and `valencia-night.jpg` by night; the other two bundled wallpapers are offered in Settings → Appearance.

| Asset | Origin | Status |
|---|---|---|
| `assets/wallpapers/day.jpg` (default by day) | [Frutiger Aero (2).jpg](https://commons.wikimedia.org/wiki/File:Frutiger_Aero_(2).jpg) by leeviaho12, 5 June 2023 ([original on Flickr](https://www.flickr.com/photos/198459367@N05/52952444357/)). Re-encoded at its native 1920×1080 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), licence label checked by FlickreviewR |
| `assets/wallpapers/night.jpg` | [Panorama Milky way in Štikada lake.jpg](https://commons.wikimedia.org/wiki/File:Panorama_Milky_way_in_%C5%A0tikada_lake.jpg) by otrow_photography (Šime Barešić), 31 December 2019 ([original on Flickr](https://www.flickr.com/photos/183939796@N07/49304490832/)). Centre-cropped to 16:9 and scaled to 2560×1440 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), licence label checked by FlickreviewR |
| `assets/wallpapers/valencia-day.jpg` | [City of Arts and Sciences (34200761612).jpg](https://commons.wikimedia.org/wiki/File:City_of_Arts_and_Sciences_(34200761612).jpg): “City of Arts and Sciences” by [kuhnmi](https://www.flickr.com/people/31176607@N05), 21 April 2017 ([original on Flickr](https://www.flickr.com/photos/31176607@N05/34200761612/)). Scaled and centre-cropped to 2560×1440 | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/), licence label checked by FlickreviewR |
| `assets/wallpapers/valencia-night.jpg` (default by night) | [Ciudad de las artes y las ciencias (28896060193).jpg](https://commons.wikimedia.org/wiki/File:Ciudad_de_las_artes_y_las_ciencias_(28896060193).jpg): “Ciudad de las artes y las ciencias” by [Nan Palmero](https://www.flickr.com/people/97402086@N00) from San Antonio, TX, USA, 27 August 2016 ([original on Flickr](https://www.flickr.com/photos/nanpalmero/28896060193/)). Scaled and centre-cropped to 2560×1440 | [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/), licence label checked by FlickreviewR |
| `icons/png/*.png` (24 icons, 4 sizes) | Original procedural 3D work by and2loop, rendered with Blender. Sources in [`assets/icons/src/`](assets/icons/src/) | `GPL-3.0-or-later` |
| `assets/icons/src/data/earth.png` | Coastlines from [Natural Earth](https://www.naturalearthdata.com/) 110m, used by the network icon | Public Domain |
| Weather forecast and city search (fetched at run time) | [Open-Meteo](https://open-meteo.com) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `assets/emojis.json` | Built by `tools/emojis.py` from the Unicode emoji list and the English and Spanish CLDR annotations | [Unicode License v3](assets/emojis-LICENSE.txt), © 1991-2026 Unicode, Inc. |
| `shell/DefaultAvatar.qml` | Drawn in QML | Own work |
| `shell/shaders/*.frag`, `shell/effects/*`, `niri/animations/*` | Written for this project | Own work |
| `wlogout/icons/*.svg`, the themes written by `kvantum/generate_kvantum.py` | Written for this project | Own work |
| `tools/sounds.py` | Synthesises the interface sounds at build time | Own work |
| `patches/wf-recorder-pace.patch` | Local patch against wf-recorder (MIT) | `MIT`, like the project it patches |

Not bundled, taken from the distribution: Source Sans 3, JetBrains Mono, Bibata cursors, Adwaita, Breeze icons.

The wallpaper list in Settings also offers pictures already installed on the system (`backgrounds` and `wallpapers` in the data directories) and the user's own; none of those are part of Lucent.

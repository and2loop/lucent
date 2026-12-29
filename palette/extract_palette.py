#!/usr/bin/env -S python3 -IB
# SPDX-License-Identifier: GPL-3.0-or-later
"""Derives the Lucent colour roles from a wallpaper.

    extract_palette.py <image> <day|night> [--json]

Pillow is used when installed; otherwise PNG and JPEG (baseline or progressive)
are decoded with the standard library.
"""
import argparse
import json
import math
import struct
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from lucent_color import (BLACK, MODES, TOKENS, WHITE, contrast, hex_color, ink_on,  # noqa: E402
                          linear, mix, reach)

SCHEMA = 1
MAX_PIXELS = 100_000_000
SAMPLES = 20_000
CLUSTERS = 6
# Below this OKLab chroma a picture counts as grey and takes the fallback hue.
GREY_CHROMA = 0.035
FALLBACK_HUE = 4.35  # radians: the azure of clear-sky


# ---------------------------------------------------------------- decoding

def check_size(width, height):
    if width < 1 or height < 1 or width * height > MAX_PIXELS:
        raise ValueError(f"unsupported image size {width}x{height}")


def thin(width, height):
    """Row and column step that keeps about SAMPLES pixels."""
    return max(1, int(math.sqrt(width * height / SAMPLES)))


def decode_png(data):
    position, idat, header, palette = 8, [], None, b""
    while position + 8 <= len(data):
        length, kind = struct.unpack(">I4s", data[position:position + 8])
        body = data[position + 8:position + 8 + length]
        position += 12 + length
        if kind == b"IHDR":
            header = struct.unpack(">IIBBBBB", body)
        elif kind == b"PLTE":
            palette = body
        elif kind == b"IDAT":
            idat.append(body)
        elif kind == b"IEND":
            break
    width, height, depth, kind, _, _, interlace = header
    check_size(width, height)
    if interlace:
        raise ValueError("interlaced PNG needs Pillow")
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[kind]
    stride = (width * channels * depth + 7) // 8
    step_bytes = max(1, channels * depth // 8)
    size = (stride + 1) * height
    raw = zlib.decompressobj().decompress(b"".join(idat), size)
    if len(raw) < size:
        raise ValueError("truncated PNG")
    step, previous, pixels = thin(width, height), bytearray(stride), []
    for y in range(height):
        start = y * (stride + 1)
        method, row = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        if method == 1:
            for i in range(step_bytes, stride):
                row[i] = (row[i] + row[i - step_bytes]) & 255
        elif method == 2:
            row = bytearray((a + b) & 255 for a, b in zip(row, previous))
        elif method in (3, 4):
            for i in range(stride):
                left = row[i - step_bytes] if i >= step_bytes else 0
                up = previous[i]
                if method == 3:
                    predicted = (left + up) // 2
                else:
                    corner = previous[i - step_bytes] if i >= step_bytes else 0
                    p = left + up - corner
                    pa, pb, pc = abs(p - left), abs(p - up), abs(p - corner)
                    predicted = left if pa <= pb and pa <= pc else up if pb <= pc else corner
                row[i] = (row[i] + predicted) & 255
        previous = row
        if y % step:
            continue
        for x in range(0, width, step):
            if depth < 8:
                bit = x * depth
                value = (row[bit // 8] >> (8 - depth - bit % 8)) & ((1 << depth) - 1)
                sample = [value if kind == 3 else value * 255 // ((1 << depth) - 1)]
            else:
                width_bytes = depth // 8
                sample = [row[(x * channels + c) * width_bytes] for c in range(channels)]
            if kind == 3:
                pixels.append(tuple(palette[sample[0] * 3:sample[0] * 3 + 3]))
            elif kind in (0, 4):
                pixels.append((sample[0],) * 3)
            else:
                pixels.append(tuple(sample[:3]))
    return pixels


def huffman_table(counts, symbols):
    """Lookup over the next 16 bits: (code length, symbol)."""
    table, code, index = [(0, 0)] * 65536, 0, 0
    for length in range(1, 17):
        for _ in range(counts[length - 1]):
            first = code << (16 - length)
            table[first:first + (1 << (16 - length))] = [(length, symbols[index])] * (1 << (16 - length))
            code += 1
            index += 1
        code <<= 1
    return table


class Bits:
    def __init__(self, data):
        self.data, self.position, self.buffer, self.count = data, 0, 0, 0

    def peek(self):
        while self.count < 16:
            byte = self.data[self.position] if self.position < len(self.data) else 0
            self.position += 1
            self.buffer = ((self.buffer << 8) | byte) & 0xFFFFFFFF
            self.count += 8
        return (self.buffer >> (self.count - 16)) & 0xFFFF

    def symbol(self, table):
        length, value = table[self.peek()]
        if not length:
            raise ValueError("corrupt JPEG data")
        self.count -= length
        return value

    def take(self, size):
        if not size:
            return 0
        value = self.peek() >> (16 - size)
        self.count -= size
        return value


def entropy_segments(data, position):
    """Splits the scan at restart markers and removes byte stuffing."""
    segments, start = [], position
    while True:
        position = data.find(b"\xff", position)
        if position < 0 or position + 1 >= len(data):
            segments.append(data[start:])
            break
        marker = data[position + 1]
        if marker == 0x00 or marker == 0xFF:
            position += 2 if marker == 0x00 else 1
            continue
        segments.append(data[start:position])
        if not 0xD0 <= marker <= 0xD7:
            break
        position += 2
        start = position
    return [s.replace(b"\xff\x00", b"\xff") for s in segments]


def decode_jpeg(data):
    """Reads only the DC coefficients: an eighth-scale image, plenty for colour."""
    position, quant, tables, restart, frame = 2, {}, {}, 0, None
    while position + 4 <= len(data):
        if data[position] != 0xFF:
            raise ValueError("corrupt JPEG marker")
        marker = data[position + 1]
        if marker == 0xFF:
            position += 1
            continue
        length = struct.unpack(">H", data[position + 2:position + 4])[0]
        body = data[position + 4:position + 2 + length]
        position += 2 + length
        if marker == 0xDB:
            i = 0
            while i < len(body):
                wide, key = body[i] >> 4, body[i] & 15
                quant[key] = (body[i + 1] << 8 | body[i + 2]) if wide else body[i + 1]
                i += 129 if wide else 65
        elif marker == 0xC4:
            i = 0
            while i < len(body):
                counts = body[i + 1:i + 17]
                total = sum(counts)
                tables[body[i]] = huffman_table(counts, body[i + 17:i + 17 + total])
                i += 17 + total
        elif marker == 0xDD:
            restart = struct.unpack(">H", body[:2])[0]
        elif marker in (0xC0, 0xC1, 0xC2):
            height, width = struct.unpack(">HH", body[1:5])
            check_size(width, height)
            parts = {body[6 + 3 * k]: (body[7 + 3 * k] >> 4, body[7 + 3 * k] & 15, body[8 + 3 * k])
                     for k in range(body[5])}
            if len(parts) not in (1, 3):
                raise ValueError("only grey or YCbCr JPEG without Pillow")
            frame = (width, height, parts, marker == 0xC2)
        elif marker == 0xDA:
            break
    else:
        raise ValueError("JPEG without image data")
    width, height, parts, progressive = frame
    scan = [(body[1 + 2 * k], body[2 + 2 * k] >> 4, body[2 + 2 * k] & 15) for k in range(body[0])]
    if len(scan) != len(parts):
        raise ValueError("non-interleaved JPEG needs Pillow")
    shift = body[-1] & 15 if progressive else 0
    single = len(parts) == 1
    hmax = 1 if single else max(h for h, _, _ in parts.values())
    vmax = 1 if single else max(v for _, v, _ in parts.values())
    columns = (width + 8 * hmax - 1) // (8 * hmax)
    rows = (height + 8 * vmax - 1) // (8 * vmax)
    plan = []
    for key, dc, ac in scan:
        h, v = (1, 1) if single else parts[key][:2]
        plane = [bytearray(columns * h) for _ in range(rows * v)]
        plan.append((key, h, v, tables[dc], tables.get(0x10 | ac), quant[parts[key][2]], plane))
    segments = entropy_segments(data, position)
    bits, previous = Bits(segments[0]), [0] * len(plan)
    for unit in range(columns * rows):
        if restart and unit and not unit % restart:
            bits, previous = Bits(segments[unit // restart]), [0] * len(plan)
        my, mx = divmod(unit, columns)
        for n, (_, h, v, dc, ac, scale, plane) in enumerate(plan):
            for j in range(v):
                for i in range(h):
                    size = bits.symbol(dc)
                    value = bits.take(size)
                    if size and value < 1 << (size - 1):
                        value -= (1 << size) - 1
                    previous[n] += value
                    level = 128 + ((previous[n] << shift) * scale) // 8
                    plane[my * v + j][mx * h + i] = 0 if level < 0 else 255 if level > 255 else level
                    if progressive:
                        continue
                    k = 1
                    while k < 64:
                        code = bits.symbol(ac)
                        run, size = code >> 4, code & 15
                        if size:
                            bits.take(size)
                        elif run != 15:
                            break
                        k += run + 1
    luma = plan[0]
    out_width, out_height = (width + 7) // 8, (height + 7) // 8
    step, pixels = thin(out_width, out_height), []
    for y in range(0, out_height, step):
        for x in range(0, out_width, step):
            values = [plane[y * v // vmax][x * h // hmax] for _, h, v, _, _, _, plane in plan]
            if single:
                pixels.append((luma[6][y][x],) * 3)
                continue
            lightness, cb, cr = values[0], values[1] - 128, values[2] - 128
            pixels.append(tuple(min(255, max(0, round(c))) for c in (
                lightness + 1.402 * cr, lightness - 0.344136 * cb - 0.714136 * cr,
                lightness + 1.772 * cb)))
    return pixels


def read_pixels(path):
    """Returns (sampled RGB pixels, backend name)."""
    try:
        from PIL import Image
    except ImportError:
        Image = None
    if Image is not None:
        with Image.open(path) as image:
            check_size(*image.size)
            image = image.convert("RGB")
            image.thumbnail((160, 160))
            data = image.tobytes()
        return [tuple(data[i:i + 3]) for i in range(0, len(data), 3)], "pillow"
    with open(path, "rb") as handle:
        data = handle.read()
    try:
        if data.startswith(b"\x89PNG\r\n\x1a\n"):
            return decode_png(data), "stdlib"
        if data.startswith(b"\xff\xd8"):
            return decode_jpeg(data), "stdlib"
    except (IndexError, KeyError, TypeError, struct.error, zlib.error) as error:
        raise ValueError(f"corrupt or unsupported image: {error!r}") from error
    raise ValueError("without Pillow only PNG and JPEG are supported")


# ---------------------------------------------------------------- colour

def to_oklab(color):
    r, g, b = (linear(c) for c in color)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def oklab_channels(lightness, a, b):
    l = (lightness + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (lightness - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (lightness - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


def oklch(lightness, chroma, hue):
    """OKLCH to hex, lowering chroma until the colour fits in sRGB."""
    for step in range(21):
        c = chroma * (20 - step) / 20
        channels = oklab_channels(lightness, c * math.cos(hue), c * math.sin(hue))
        if all(-0.001 <= x <= 1.001 for x in channels):
            break
    channels = (min(1, max(0, x)) for x in channels)
    return hex_color(255 * (12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055)
                     for x in channels)


def clusters(pixels):
    """Deterministic k-means in OKLab. Returns [(weight share, (L, a, b))]."""
    buckets = {}
    for pixel in pixels:
        bucket = buckets.setdefault((pixel[0] >> 3, pixel[1] >> 3, pixel[2] >> 3), [0, 0, 0, 0])
        bucket[0] += 1
        for i in range(3):
            bucket[i + 1] += pixel[i]
    points = [(b[0], to_oklab([b[i] / b[0] for i in (1, 2, 3)])) for _, b in sorted(buckets.items())]

    def distance(p, q):
        return (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 + (p[2] - q[2]) ** 2

    centres = [max(points)[1]]
    while len(centres) < CLUSTERS:
        weight, far = max((w * min(distance(p, c) for c in centres), p) for w, p in points)
        if weight <= 0:
            break
        centres.append(far)
    for _ in range(12):
        sums = [[0, 0.0, 0.0, 0.0] for _ in centres]
        for weight, point in points:
            nearest = min(range(len(centres)), key=lambda i: distance(point, centres[i]))
            sums[nearest][0] += weight
            for i in range(3):
                sums[nearest][i + 1] += weight * point[i]
        centres = [tuple(s[i] / s[0] for i in (1, 2, 3)) if s[0] else c for s, c in zip(sums, centres)]
    total = sum(w for w, _ in points)
    return sorted(((s[0] / total, c) for s, c in zip(sums, centres) if s[0]), reverse=True)


def analyse(pixels):
    """Dominant colour, vibrant accents and the two hues that drive the roles."""
    found = clusters(pixels)
    vivid = sorted(((w, c) for w, c in found
                    if w >= 0.01 and math.hypot(c[1], c[2]) >= GREY_CHROMA and 0.2 < c[0] < 0.97),
                   key=lambda item: -math.hypot(*item[1][1:]) * math.sqrt(item[0]))
    dominant = found[0][1]
    if vivid:
        best = vivid[0][1]
        hue, chroma = math.atan2(best[2], best[1]), math.hypot(best[1], best[2])
    else:
        hue, chroma = FALLBACK_HUE, 0.14
    tone = math.atan2(dominant[2], dominant[1]) if math.hypot(*dominant[1:]) >= GREY_CHROMA else hue

    def shown(c):
        return oklch(c[0], math.hypot(c[1], c[2]), math.atan2(c[2], c[1]))

    return {"dominant": shown(dominant), "accents": [shown(c) for _, c in vivid[:3]],
            "monochrome": not vivid}, hue, chroma, tone


# ---------------------------------------------------------------- roles

def base_tokens(mode, hue, chroma, tone):
    if mode == "day":
        values = (oklch(0.99, 0.008, tone), oklch(0.95, 0.025, tone), oklch(0.88, 0.060, tone),
                  oklch(0.65, min(0.19, max(0.10, chroma)), hue), oklch(0.23, 0.045, tone))
    else:
        values = (oklch(0.25, 0.045, tone), oklch(0.19, 0.035, tone), oklch(0.17, 0.032, tone),
                  oklch(0.80, min(0.17, max(0.09, chroma)), hue), oklch(0.97, 0.012, tone))
    return dict(zip(TOKENS, values))


def roles(mode, tokens, hue, chroma):
    """Every role, clamped to its WCAG ratio."""
    night = mode == "night"
    end = WHITE if night else BLACK
    surface = tokens["middle"]
    water = [tokens["up"], tokens["middle"], tokens["down"]]
    text = reach(mix(tokens["ink"], end, 0.94 if night else 0.70), end, water, 7.0)
    muted = reach(mix(text, surface, 0.28), end, water, 4.6)
    # Dark enough for the water, yet light enough for black lettering on it.
    primary = reach(tokens["accent"], end, water, 3.05)
    # A night switch carries a knob with a dark rim, which must stand out on it.
    knob_border = mix(tokens["down"], BLACK, 0.5) if night else mix(primary, BLACK, 0.35)
    toggle = reach(primary, end, [surface], 3.05)
    if night:
        toggle = reach(toggle, WHITE, [knob_border], 4.05)
    focus = reach(mix(tokens["accent"], text, 0.16 if night else 0.12), end, water, 3.05)
    border = reach(mix(tokens["accent"], text, 0.35 if night else 0.44), end, water, 3.05)
    # White lettering on the accent: darken until it reads.
    gtk = reach(tokens["accent"], BLACK, [WHITE], 4.55)
    orb_chroma = min(0.19, max(0.11, chroma))
    orb = reach(oklch(0.78 if night else 0.66, orb_chroma, hue), end, [surface], 3.05)
    return {
        "primary": primary, "onPrimary": ink_on(primary),
        "toggleOn": toggle, "knobBorder": knob_border,
        "secondaryGel": primary, "selection": primary, "onSelection": ink_on(primary),
        "focusRing": focus, "text": text, "textMuted": muted, "surface": surface,
        "glassTint": surface, "border": border,
        "orbStops": [orb, oklch(0.88 if night else 0.80, orb_chroma, hue + 0.45)],
        "niriBorder": focus, "gtkAccent": gtk, "onGtkAccent": WHITE,
    }


def build(pixels, mode):
    source, hue, chroma, tone = analyse(pixels)
    tokens = base_tokens(mode, hue, chroma, tone)
    return {"schema": SCHEMA, "mode": mode, "source": source,
            **roles(mode, tokens, hue, chroma), "kvantum": tokens}


def extract(path, mode):
    pixels, backend = read_pixels(path)
    result = build(pixels, mode)
    result["source"]["backend"] = backend
    return result


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lucent colour roles from a wallpaper.")
    parser.add_argument("image")
    parser.add_argument("mode", choices=MODES)
    parser.add_argument("--json", action="store_true", help="print JSON instead of a readable list")
    args = parser.parse_args(argv)
    try:
        result = extract(args.image, args.mode)
    except (OSError, ValueError) as error:
        print(f"extract_palette: {error}", file=sys.stderr)
        return 1
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        for key, value in result.items():
            if key not in ("source", "kvantum", "schema", "mode"):
                print(f"{key:14} {' '.join(value) if isinstance(value, list) else value}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

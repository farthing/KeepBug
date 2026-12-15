"""Draws KeepBug's icon into !KeepBug\\Media as 128x128 TGA pictures (64x64 until 0.3.1).

    python tools\\make_art.py                       (any Python 3 does)
    python tools\\make_art.py --preview <folder>
    python tools\\make_art.py --logo                media\\logo.png, 400x400, for a project page

  Icon.blp        the addon: the addon list, the minimap button, the addon menu. A spider on
                  its thread, in the colours of Keepnet's and Keepbag's icons (the three are a
                  set): the dark water behind, the spider in their blue, a gold mark on its back.
  IconCaught.blp  the same with the blue turned red: shown on the minimap while KeepBug has
                  caught something this session (the owner, 2026-12-15: "the blue should be
                  replaced with red if something is caught").

--preview writes both as PNG, at 256 and at the minimap's 18 dots, to look at outside the game.

Plain Python, no libraries: every dot is sampled 4x4 times for smooth edges. The colours and
the way of drawing are Keepbag's tools\\make_art.py (same author, MIT); the spider is KeepBug's
own drawing, taken from nowhere.
"""
import math
import pathlib
import struct
import sys
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
MEDIA = ROOT / "!KeepBug" / "Media"
SAMPLES = 4

# Keepnet's icon colours (Keepnet\tools\make_art.py), as Keepbag's icon has them
WATER_TOP, WATER_BOTTOM = (0x1D, 0x38, 0x50), (0x0A, 0x11, 0x18)
CYAN = (0x4F, 0xC3, 0xF7)
RIM = (0xD8, 0xF1, 0xFD)
DEEP = (0x0C, 0x1A, 0x26)
GOLD = (0xFF, 0xD1, 0x00)
# Caught: the blue's place taken by a red of the same strength
RED = (0xF7, 0x4F, 0x4F)

# The spider, in a square 0..1 (y down). Legs of the right side, hip - knee - foot; the left
# side is their mirror image.
THREAD = ((0.5, -0.05), (0.5, 0.30))
HEAD = (0.5, 0.385, 0.115, 0.105)       # centre x, y, half width, half height
ABDOMEN = (0.5, 0.635, 0.185, 0.215)
LEGS = [
    ((0.565, 0.345), (0.690, 0.205), (0.770, 0.075)),
    ((0.590, 0.385), (0.790, 0.300), (0.925, 0.385)),
    ((0.590, 0.425), (0.805, 0.500), (0.930, 0.660)),
    ((0.565, 0.460), (0.745, 0.690), (0.815, 0.905)),
]
LEG_HALF = 0.030     # half the thickness of a leg
THREAD_HALF = 0.014
EDGE = 0.032         # the dark edge round everything
MARK = [(0.5, 0.535), (0.575, 0.640), (0.5, 0.745), (0.425, 0.640)]  # the gold mark on its back


def segment_distance(x, y, a, b):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = 0 if length == 0 else max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / length))
    return math.hypot(x - (ax + t * dx), y - (ay + t * dy))


def in_ellipse(x, y, shape, grow=0.0):
    cx, cy, rx, ry = shape
    return ((x - cx) / (rx + grow)) ** 2 + ((y - cy) / (ry + grow)) ** 2 <= 1


def inside_polygon(x, y, points):
    hit = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def grow(points, amount):
    cx = sum(p[0] for p in points) / len(points)
    cy = sum(p[1] for p in points) / len(points)
    out = []
    for x, y in points:
        dx, dy = x - cx, y - cy
        length = math.hypot(dx, dy) or 1
        out.append((x + dx / length * amount, y + dy / length * amount))
    return out


def leg_distance(x, y):
    """How far the point is from the nearest leg's middle line (either side)."""
    mx = 1 - x if x < 0.5 else x
    best = 9.0
    for hip, knee, foot in LEGS:
        best = min(best, segment_distance(mx, y, hip, knee), segment_distance(mx, y, knee, foot))
    return best


def icon(caught=False):
    """shade(x, y) -> (r, g, b) in 0..255 for a point of the square."""
    body = RED if caught else CYAN
    glow = RED if caught else CYAN
    mark_edge = grow(MARK, 0.022)

    def shade(x, y):
        if inside_polygon(x, y, MARK):
            return GOLD
        if inside_polygon(x, y, mark_edge):
            return DEEP
        if in_ellipse(x, y, ABDOMEN) or in_ellipse(x, y, HEAD):
            # a little lighter at the top left, as if lit from there (as Keepbag's pouch)
            light = max(0, 0.18 - 0.35 * math.hypot(x - 0.40, y - 0.50))
            return tuple(min(255, c + light * 255) for c in body)
        legs = leg_distance(x, y)
        if legs <= LEG_HALF:
            return body
        if in_ellipse(x, y, ABDOMEN, EDGE) or in_ellipse(x, y, HEAD, EDGE) or legs <= LEG_HALF + EDGE:
            return DEEP
        thread = segment_distance(x, y, *THREAD)
        if thread <= THREAD_HALF:
            return RIM
        if thread <= THREAD_HALF + EDGE * 0.6:
            return DEEP
        depth = min(1, max(0, y))
        back = [WATER_TOP[i] + (WATER_BOTTOM[i] - WATER_TOP[i]) * depth for i in range(3)]
        near = 0.22 * max(0, 1 - math.hypot(x - 0.5, y - 0.42) / 0.6)
        return tuple(back[i] + (glow[i] - back[i]) * near for i in range(3))
    return shade


def render(shade, size):
    """Rows of (r, g, b) in 0..255, top row first."""
    rows = []
    for py in range(size):
        row = []
        for px in range(size):
            total = [0.0, 0.0, 0.0]
            for sy in range(SAMPLES):
                for sx in range(SAMPLES):
                    colour = shade((px + (sx + 0.5) / SAMPLES) / size, (py + (sy + 0.5) / SAMPLES) / size)
                    for i in range(3):
                        total[i] += colour[i]
            row.append(tuple(round(value / (SAMPLES * SAMPLES)) for value in total))
        rows.append(row)
    return rows


def write_tga(path, rows):
    """32-bit TGA, not compressed, top row first: every version of the game reads it."""
    size = len(rows)
    data = bytearray(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, size, size, 32, 0x28))
    for row in rows:
        for r, g, b in row:
            data += bytes((b, g, r, 255))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(bytes(data))


def write_png(path, rows):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff)
    size = len(rows)
    raw = bytearray()
    for row in rows:
        raw.append(0)
        for r, g, b in row:
            raw += bytes((r, g, b))
    head = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head)
                     + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


# ------------------------------------------------------------------------------- the icon file
# The icon is a BLP, the game's own picture format, since 0.3.1, because a BLP carries
# smaller copies of itself (128, 64, 32 ... 1 dots across) and the game draws from the copy
# nearest the size on screen. A TGA has only the one size, and the game makes it smaller by
# picking dots, not averaging them: slanted lines come out in stair-steps, the more so the
# larger the file. Every copy here is averaged down from one large drawing (ICON_MASTER), so
# each is as smooth as its size allows. (Found by drawing the icon at 64 to 768 dots and
# modelling the game's drawing of each; the owner picked the averaged one: "that looks the
# best".) The layout is the plain one other addons' pictures use: "BLP2", type 1, colour kind 3
# (blue, green, red, alpha bytes, nothing packed), 8 bits of alpha, the copies one after
# another from byte 1172. The same code in Keepnet, Keepbag and KeepBug: same author.
ICON_MASTER = 512  # the drawing every copy is averaged from
ICON_BASE = 128    # the largest copy in the file


def shrink(rows, size):
    """`rows` of (red, green, blue, alpha) in 0..255, averaged down to `size` dots across."""
    step = len(rows) // size
    out = []
    for top in range(0, size * step, step):
        line = []
        for left in range(0, size * step, step):
            red = green = blue = alpha = 0.0
            for y in range(top, top + step):
                row = rows[y]
                for x in range(left, left + step):
                    r, g, b, a = row[x]
                    red += r * a
                    green += g * a
                    blue += b * a
                    alpha += a
            if alpha > 0:
                red, green, blue = red / alpha, green / alpha, blue / alpha
            line.append((round(red), round(green), round(blue), round(alpha / (step * step))))
        out.append(line)
    return out


def write_blp(path, rows, base=ICON_BASE):
    """Writes `rows` (red, green, blue, alpha in 0..255, top row first, a power of two across)
    as a BLP whose largest copy is `base` dots across, with every smaller copy down to 1."""
    copies = []
    size = base
    while size >= 1:
        body = bytearray()
        for row in shrink(rows, size):
            for red, green, blue, alpha in row:
                body += bytes((blue, green, red, alpha))
        copies.append(bytes(body))
        size //= 2
    offsets, sizes, place = [0] * 16, [0] * 16, 1172
    for index, body in enumerate(copies):
        offsets[index], sizes[index] = place, len(body)
        place += len(body)
    header = b"BLP2" + struct.pack("<I4BII", 1, 3, 8, 8, 1, base, base)
    header += struct.pack("<16I", *offsets) + struct.pack("<16I", *sizes) + bytes(1024)
    path.write_bytes(header + b"".join(copies))
    print("wrote", path, base, "x", base, "and", len(copies) - 1, "smaller copies,", place, "bytes")


def main():
    if "--logo" in sys.argv:
        write_png(ROOT / "media" / "logo.png", render(icon(False), 400))
        print("wrote", ROOT / "media" / "logo.png")
        return
    if "--preview" in sys.argv:
        out = pathlib.Path(sys.argv[sys.argv.index("--preview") + 1])
        for name, caught in (("Icon", False), ("IconCaught", True)):
            for size in (256, 18):
                write_png(out / f"{name}-{size}.png", render(icon(caught), size))
                print("wrote", out / f"{name}-{size}.png")
        return
    for name, caught in (("Icon", False), ("IconCaught", True)):
        master = [[tuple(pixel[:3]) + (pixel[3] if len(pixel) > 3 else 255,) for pixel in row]
                  for row in render(icon(caught), ICON_MASTER)]
        write_blp(MEDIA / f"{name}.blp", master)


if __name__ == "__main__":
    main()

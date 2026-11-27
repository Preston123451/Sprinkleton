#!/usr/bin/env python3
"""Generate Sprinkleton's logo (logo.png) and app icon (icon.png) as pixel art.

Uses the game's own 5x8 bitmap font from scripts/art.gd. Run from the project root:
    python3 tools/make_logo.py
"""
import math
import random
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent


def load_font():
    src = (ROOT / "scripts" / "art.gd").read_text()
    block = src[src.index("const FONT := {"):]
    block = block[:block.index("\n}")]
    font = {}
    for ch, rows in re.findall(r'^\s*"(.)": "([.#|]+)"', block, re.M):
        font[ch] = rows.split("|")
    return font


FONT = load_font()


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


DARK = hexc("1d1424")
WHITE = hexc("fffaf0")
CANDY = ["ff5fa2", "ffb030", "ffe066", "8ef04a", "4dd9c0", "4aa8ff", "b36bc2", "ff5f7a", "ff9ad0", "7fd8ff", "ffd030"]
SPRINKLES = ["ff5fa2", "7fd8ff", "ffe066", "8ef04a", "ffffff", "ff8f6a", "b36bc2"]


class Canvas:
    def __init__(self, w, h, bg=(0, 0, 0, 0)):
        self.img = Image.new("RGBA", (w, h), bg)
        self.px = self.img.load()
        self.w, self.h = w, h

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[x, y]
        return (0, 0, 0, 0)

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def disc(self, cx, cy, r, c):
        for yy in range(int(cy - r - 1), int(cy + r + 2)):
            for xx in range(int(cx - r - 1), int(cx + r + 2)):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                    self.set(xx, yy, c)

    def outline(self, c, only_on=None):
        """Draw a 1px outline around every non-transparent pixel."""
        pts = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[x, y][3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        if self.get(x + dx, y + dy)[3] > 0:
                            pts.append((x, y))
                            break
        for x, y in pts:
            self.px[x, y] = c

    def paste(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[x, y]
                if c[3] > 0:
                    self.set(ox + x, oy + y, c)

    def scaled(self, s):
        return self.img.resize((self.w * s, self.h * s), Image.NEAREST)


def big_letters(text, cell=3, gap=1):
    """Render text with each font pixel as a cell x cell block, one candy color per letter."""
    w = len(text) * (5 * cell + gap * cell) + 4
    h = 8 * cell + 4
    cv = Canvas(w, h)
    x = 2
    for i, ch in enumerate(text):
        rows = FONT.get(ch, FONT["?"])
        base = hexc(CANDY[i % len(CANDY)])
        light = tuple(min(255, v + 45) for v in base[:3]) + (255,)
        shade = tuple(int(v * 0.8) for v in base[:3]) + (255,)
        # little bounce so the word looks playful
        bob = int(round(math.sin(i * 1.1) * 1.5))
        for ry, row in enumerate(rows):
            for rx, bit in enumerate(row):
                if bit != "#":
                    continue
                for yy in range(cell):
                    for xx in range(cell):
                        c = base
                        if yy == 0 and ry == 0:
                            c = light      # highlight on top edges
                        elif yy == cell - 1 and (ry == len(rows) - 1 or rows[ry + 1][rx] != "#") and ry >= 5:
                            c = shade      # shade on bottom edges
                        cv.set(x + rx * cell + xx, 2 + ry * cell + yy + bob, c)
        # shiny sparkle pixel on each letter
        cv.set(x + 1, 3 + bob, WHITE)
        x += 5 * cell + gap * cell
    return cv


def lollipop(cv, cx, cy, r, colors, stick_len):
    cv.rect(cx - 1, cy + r - 1, 3, stick_len, WHITE)
    cv.rect(cx + 1, cy + r - 1, 1, stick_len, hexc("d8d0c8"))
    cv.disc(cx, cy, r + 1, DARK)
    for yy in range(cy - r, cy + r + 1):
        for xx in range(cx - r, cx + r + 1):
            d = math.hypot(xx - cx, yy - cy)
            if d <= r:
                ang = math.atan2(yy - cy, xx - cx) + d * 0.55
                k = int((ang / (2 * math.pi)) * 6) % len(colors)
                cv.set(xx, yy, hexc(colors[k]))
    cv.set(cx - r // 2, cy - r // 2, WHITE)
    cv.set(cx - r // 2 + 1, cy - r // 2, WHITE)


def make_logo():
    rnd = random.Random(7)
    W, H = 262, 84
    cv = Canvas(W, H)
    # frosting cloud backdrop: overlapping pink discs, outlined
    back = Canvas(W, H)
    for i in range(17):
        cx = 30 + i * 13
        cy = 40 + int(math.sin(i * 1.7) * 4)
        back.disc(cx, cy, 15 + (i % 3) * 2, hexc("ffc8dc"))
    back.rect(28, 36, W - 56, 26, hexc("ffc8dc"))
    # frosting drips along the bottom
    for i in range(23):
        x = 32 + i * 9 + rnd.randint(-2, 2)
        ln = rnd.randint(4, 11)
        back.rect(x, 58, 4, ln, hexc("ffc8dc"))
        back.disc(x + 1.5, 58 + ln, 2, hexc("ffc8dc"))
    back.outline(DARK)
    lollipop(cv, 15, 26, 11, ["ff5fa2", "fff0f6"], 40)
    lollipop(cv, W - 16, 28, 11, ["4aa8ff", "fff0f6", "8ef04a", "fff0f6"], 38)
    cv.paste(back, 0, 0)
    # sprinkles on the frosting
    for _ in range(400):
        x, y = rnd.randint(10, W - 10), rnd.randint(14, 64)
        if cv.get(x, y) == hexc("ffc8dc") and cv.get(x + 2, y + 2) == hexc("ffc8dc"):
            c = hexc(rnd.choice(SPRINKLES))
            if rnd.random() < 0.5:
                cv.rect(x, y, 2, 1, c)
            else:
                cv.rect(x, y, 1, 2, c)
    # title
    title = big_letters("SPRINKLETON", cell=3, gap=1)
    title.outline(DARK)
    tw = title.w
    # thicker outline: outline twice
    t2 = Canvas(title.w + 2, title.h + 2)
    t2.paste(title, 1, 1)
    t2.outline(DARK)
    # drop shadow
    shadow = Canvas(t2.w, t2.h)
    for y in range(t2.h):
        for x in range(t2.w):
            if t2.px[x, y][3] > 0:
                shadow.px[x, y] = hexc("b86a8a")
    ox = (W - t2.w) // 2
    oy = 21
    cv.paste(shadow, ox + 2, oy + 2)
    cv.paste(t2, ox, oy)
    # subtitle ribbon
    sub = "THE CANDY RUMBLE"
    sw = len(sub) * 6 * 1 - 1
    rx = (W - sw) // 2 - 6
    cv.rect(rx - 1, 59, sw + 14, 13, DARK)
    cv.rect(rx, 60, sw + 12, 11, hexc("e8364f"))
    cv.rect(rx, 60, sw + 12, 1, hexc("ff7a8a"))
    x = rx + 6
    for ch in sub:
        rows = FONT.get(ch, FONT["?"])
        for ry, row in enumerate(rows):
            for rxx, bit in enumerate(row):
                if bit == "#":
                    cv.set(x + rxx, 62 + ry, WHITE)
        x += 6
    # little stars
    for sx, sy in ((50, 8), (214, 10), (131, 5), (80, 77), (186, 78)):
        c = hexc("ffe066")
        cv.set(sx, sy, c)
        for d in (1, 2):
            cv.set(sx + d, sy, c); cv.set(sx - d, sy, c); cv.set(sx, sy + d, c); cv.set(sx, sy - d, c)
    return cv


def make_icon():
    S = 64
    cv = Canvas(S, S)
    # rounded dark-purple tile
    bg = hexc("2a1830")
    for y in range(S):
        for x in range(S):
            dx = max(0, abs(x - 31.5) - 24)
            dy = max(0, abs(y - 31.5) - 24)
            if dx * dx + dy * dy <= 7.5 * 7.5:
                cv.set(x, y, bg)
    # pink frosted donut with sprinkles
    cx, cy = 31.5, 33.5
    rnd = random.Random(3)
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if 8.5 < d <= 25:
                c = hexc("d8955a")                       # dough
                if d <= 23 and (y < cy + 5 or d < 18):  # frosting with a wavy edge
                    wave = math.sin(math.atan2(y - cy, x - cx) * 7) * 2.2
                    if d <= 21.5 + wave:
                        c = hexc("ff8fc0")
                if d > 24:
                    c = hexc("a8683a")
                if d < 10:
                    c = hexc("c07a46")
                cv.set(x, y, c)
    # outline
    pts = []
    for y in range(S):
        for x in range(S):
            if cv.get(x, y) == bg or cv.get(x, y)[3] == 0:
                for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = cv.get(x + ddx, y + ddy)
                    if n[3] > 0 and n != bg and n != DARK:
                        pts.append((x, y))
                        break
    for x, y in pts:
        cv.set(x, y, DARK)
    # frosting shine
    for a in range(200, 250, 3):
        r = 17
        cv.set(int(cx + math.cos(math.radians(a)) * r), int(cy + math.sin(math.radians(a)) * r), hexc("ffd0e4"))
    # sprinkles
    n = 0
    while n < 26:
        x, y = rnd.randint(8, 56), rnd.randint(8, 56)
        if cv.get(x, y) == hexc("ff8fc0") and cv.get(x + 1, y + 1) == hexc("ff8fc0"):
            c = hexc(rnd.choice(["7fd8ff", "ffe066", "8ef04a", "ffffff", "b36bc2", "ff5f5f"]))
            if rnd.random() < 0.5:
                cv.rect(x, y, 2, 1, c)
            else:
                cv.rect(x, y, 1, 2, c)
            n += 1
    # sparkle
    for sx, sy in ((51, 11), (12, 50)):
        c = hexc("ffe066")
        cv.set(sx, sy, c)
        for d in (1, 2):
            cv.set(sx + d, sy, c); cv.set(sx - d, sy, c); cv.set(sx, sy + d, c); cv.set(sx, sy - d, c)
    return cv


if __name__ == "__main__":
    logo = make_logo()
    logo.scaled(5).save(ROOT / "logo.png")
    icon = make_icon()
    icon.scaled(4).save(ROOT / "icon.png")        # 256x256 app icon
    print("wrote logo.png", logo.w * 5, "x", logo.h * 5, "and icon.png 256x256")

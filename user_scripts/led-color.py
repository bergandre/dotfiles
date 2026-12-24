#!/usr/bin/python3
"""Pick the color the lights and PC LEDs take from a wallpaper: led-color.py <image> <matugen #hex>

Prints #rrggbb. matugen's source color on a portrait is often the skin, a pale peach that
comes out salmon on LEDs, so:
  1. matugen's color, if it is vivid and not skin (lights stay in step with the desktop)
  2. else the most vivid of the picture's main colors, weighted by how much it covers
  3. else, or for a black and white picture, #ffffff: lights.sh and rgb-sync.sh turn grey into white
The winner gets at least 70 % saturation and full brightness: pale colors look dull on LEDs.
"""

import colorsys
import math
import sys

from PIL import Image, ImageStat

COLORS = 12  # main colors the picture is reduced to
MIN_SHARE = 0.02  # a color must cover at least this much of the picture
MIN_SAT = 0.3  # below: grey
MIN_VAL = 0.35  # below: a shadow, too dark to tell the hue
MONOCHROME = 0.08  # mean saturation below: black and white, same cut as random-wallpaper.sh
LED_SAT = 0.7


def hsv(rgb):
    return colorsys.rgb_to_hsv(*(c / 255 for c in rgb))


def usable(rgb):
    h, s, v = hsv(rgb)
    # skin sits at orange hues with modest saturation; red hair (below 10 degrees) is kept
    skin = 10 <= h * 360 <= 45 and s < 0.65
    return s >= MIN_SAT and v >= MIN_VAL and not skin


def picture_color(path):
    img = Image.open(path).convert("RGB")
    img.thumbnail((300, 300))
    pal = img.quantize(COLORS, method=Image.Quantize.MEDIANCUT)
    palette = pal.getpalette() or []
    total = img.width * img.height
    best, best_score = None, 0.0
    for count, i in pal.getcolors() or []:
        rgb = tuple(palette[int(i) * 3 : int(i) * 3 + 3])
        if count / total < MIN_SHARE or not usable(rgb):
            continue
        _, s, v = hsv(rgb)
        # vividness first, area second: a small neon accent beats a big dull wall
        score = s * v * math.sqrt(count / total)
        if score > best_score:
            best, best_score = rgb, score
    return best


def monochrome(path):
    img = Image.open(path).convert("HSV")
    img.thumbnail((300, 300))
    return ImageStat.Stat(img.getchannel("S")).mean[0] / 255 < MONOCHROME


matugen = tuple(int(sys.argv[2].lstrip("#")[i : i + 2], 16) for i in (0, 2, 4))
# matugen answers a black and white picture with google blue, its default
if monochrome(sys.argv[1]):
    rgb = None
elif usable(matugen):
    rgb = matugen
else:
    rgb = picture_color(sys.argv[1])
if not rgb:
    print("#ffffff")
    sys.exit()
h, s, _ = hsv(rgb)
r, g, b = colorsys.hsv_to_rgb(h, max(s, LED_SAT), 1)
print("#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255)))

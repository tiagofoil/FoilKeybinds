"""Draws the white shape textures in FoilKeybinds/Media (tinted in game with SetVertexColor).

Run from the repo root: python tools/make_media.py
Every pixel is white; only alpha changes, so filtering never adds dark fringes.
All shapes are symmetric top to bottom, so TGA row order cannot flip them.
"""
from PIL import Image, ImageDraw

OUT = "FoilKeybinds/Media/"
SS = 8  # supersampling for smooth edges


def save(mask, name):
    img = Image.new("RGBA", mask.size, (255, 255, 255, 0))
    img.putalpha(mask)
    img.save(OUT + name, compression=None)  # uncompressed 32-bit TGA


def shape(w, h, draw):
    big = Image.new("L", (w * SS, h * SS), 0)
    draw(ImageDraw.Draw(big), SS)
    return big.resize((w, h), Image.LANCZOS)


# Rounded box, 32x32, corner radius 8: sliced with 8 px margins in game.
save(shape(32, 32, lambda d, s: d.rounded_rectangle([0, 0, 32 * s - 1, 32 * s - 1], 8 * s, fill=255)), "Round.tga")

# Circle for the modifier dots.
save(shape(16, 16, lambda d, s: d.ellipse([s, s, 15 * s - 1, 15 * s - 1], fill=255)), "Dot.tga")

# Pill for the switch track, 32x16, stretched to the switch size.
save(shape(32, 16, lambda d, s: d.rounded_rectangle([0, 0, 32 * s - 1, 16 * s - 1], 8 * s, fill=255)), "Pill.tga")


# Dashed rounded outline, 32x32, 2 px line, radius 8. Edges are tiled in game (slice mode Tiled),
# so the 16 px between the corners hold exactly two dashes of 4 px on, 4 px off.
def dash(d, s):
    w = 32 * s
    d.rounded_rectangle([0, 0, w - 1, w - 1], 8 * s, outline=255, width=2 * s)
    for a in (10, 18):  # gaps along each edge, inside the 8..24 edge span
        g = [a * s, (a + 4) * s]
        d.rectangle([g[0], 0, g[1] - 1, 2 * s], fill=0)
        d.rectangle([g[0], w - 2 * s, g[1] - 1, w], fill=0)
        d.rectangle([0, g[0], 2 * s, g[1] - 1], fill=0)
        d.rectangle([w - 2 * s, g[0], w, g[1] - 1], fill=0)


save(shape(32, 32, dash), "Dash.tga")
print("ok")


# Mouse body (PNG, so top and bottom cannot flip): narrow round front, wide round palm, one smooth
# outline. Half width by height: an ellipse arc that widens to the widest point at 50%, then a
# superellipse curve to the bottom. Stretched to 195x318 in game.
def mouse_body(d, s):
    W, H = 128 * s, 256 * s
    left, right = [], []
    for i in range(201):
        t = i / 200
        if t < 0.5:
            a = (0.5 - t) / 0.5
            hw = (0.86 + 0.14 * (1 - a)) * (1 - a ** 2.6) ** (1 / 2.6)
        else:
            b = (t - 0.5) / 0.5
            hw = (1 - b ** 3) ** (1 / 3)
        y = t * (H - 1)
        left.append((W / 2 - hw * (W / 2 - 1), y)); right.append((W / 2 + hw * (W / 2 - 1), y))
    d.polygon(left + right[::-1], fill=255)
img = Image.new("RGBA", (128, 256), (255, 255, 255, 0))
img.putalpha(shape(128, 256, mouse_body))
img.save(OUT + "MouseBody.png")

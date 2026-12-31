from PIL import Image, ImageDraw, ImageFilter
import random
import os

O = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../adornments")) + "/"


def make_layer(cor, alfa, blur, f):
    m = Image.new("L", (1024, 1024), 0)
    f(ImageDraw.Draw(m))
    m = m.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * alfa))
    c = Image.new("RGBA", (1024, 1024), cor + (0,))
    c.putalpha(m)
    return c


def compose(n, *cs):
    o = Image.new("RGBA", (1024, 1024), (128, 90, 80, 0))
    for c in cs:
        o = Image.alpha_composite(o, c)
    o.save(O + f"makeup_{n}.png")


lips = lambda d: d.polygon(
    [
        (464, 413),
        (480, 404),
        (496, 398),
        (511, 402),
        (527, 398),
        (542, 404),
        (556, 413),
        (545, 427),
        (527, 438),
        (511, 441),
        (495, 438),
        (477, 427),
    ],
    fill=255,
)


def eyeshadow(d):
    for x, s in ((440, 1), (585, -1)):
        d.polygon(
            [
                (x - 31 * s, 290),
                (x - 26 * s, 274),
                (x - 8 * s, 264),
                (x + 14 * s, 266),
                (x + 28 * s, 280),
                (x + 24 * s, 290),
                (x + 8 * s, 278),
                (x - 12 * s, 278),
            ],
            fill=255,
        )


def eyeliner(d):
    for x, s in ((440, 1), (585, -1)):
        d.arc((x - 26, 277, x + 26, 308), 180, 360, fill=255, width=5)
        d.line([(x - 24 * s, 290), (x - 38 * s, 281)], fill=255, width=5)


def blush(d):
    for x in (392, 632):
        d.ellipse((x - 42, 345, x + 42, 398), fill=255)


compose(
    "natural",
    make_layer((214, 96, 96), 0.55, 3, lips),
    make_layer((150, 96, 80), 0.45, 6, eyeshadow),
    make_layer((226, 110, 100), 0.35, 18, blush),
    make_layer((35, 22, 20), 0.6, 1.2, eyeliner),
)
compose(
    "party",
    make_layer((190, 12, 30), 0.9, 2, lips),
    make_layer((52, 34, 66), 0.8, 5, eyeshadow),
    make_layer((215, 80, 85), 0.4, 18, blush),
    make_layer((10, 8, 10), 0.95, 1, eyeliner),
)
compose(
    "pink",
    make_layer((240, 60, 140), 0.85, 2, lips),
    make_layer((235, 110, 190), 0.75, 6, eyeshadow),
    make_layer((245, 100, 150), 0.5, 18, blush),
    make_layer((40, 20, 40), 0.8, 1.2, eyeliner),
)
stripes = lambda y: (
    lambda d: [
        d.rounded_rectangle((x - 38, y, x + 38, y + 17), 7, fill=255)
        for x in (392, 632)
    ]
)
compose(
    "fan",
    make_layer((0, 140, 60), 0.95, 1.5, stripes(338)),
    make_layer((255, 214, 0), 0.97, 1.5, stripes(357)),
    make_layer((10, 60, 170), 0.95, 1.5, stripes(376)),
)


def whiskers(d):
    for s in (1, -1):
        for k in (-1, 0, 1):
            d.line(
                [(511 + s * 62, 385 + k * 9), (511 + s * 140, 378 + k * 24)],
                fill=255,
                width=5,
            )
    d.polygon([(490, 350), (533, 350), (520, 374), (503, 374)], fill=255)


compose(
    "kitten",
    make_layer((20, 16, 18), 0.92, 1.2, whiskers),
    make_layer((10, 8, 10), 0.95, 1, eyeliner),
    make_layer((240, 130, 140), 0.45, 16, blush),
)
# asa de fada: encostada na rim esquerda
W = 512
im = Image.new("RGBA", (W, W))
px = im.load()
random.seed(3)
m = Image.new("L", (W * 2, W * 2), 0)
d = ImageDraw.Draw(m)
d.polygon(
    [
        (10, 600),
        (120, 330),
        (330, 110),
        (620, 20),
        (880, 30),
        (985, 140),
        (960, 330),
        (800, 500),
        (520, 610),
        (200, 640),
    ],
    fill=255,
)
d.polygon(
    [
        (10, 610),
        (240, 640),
        (520, 670),
        (690, 770),
        (700, 900),
        (590, 985),
        (430, 970),
        (250, 850),
        (90, 700),
    ],
    fill=255,
)
m = (
    m.filter(ImageFilter.GaussianBlur(26))
    .point(lambda v: 255 if v > 127 else 0)
    .resize((W, W), Image.LANCZOS)
)
rim = Image.frombytes(
    "L",
    (W, W),
    bytes(
        max(0, a - b)
        for a, b in zip(m.tobytes(), m.filter(ImageFilter.MinFilter(9)).tobytes())
    ),
)
veins = Image.new("L", (W, W), 0)
d = ImageDraw.Draw(veins)
for x, y in [
    (440, 20),
    (490, 80),
    (480, 160),
    (400, 250),
    (260, 40),
    (340, 380),
    (300, 480),
    (220, 480),
]:
    d.line(
        [
            (5, 302),
            ((5 + x) / 2 + (y - 300) * 0.06, (302 + y) / 2 - (x) * 0.05),
            (x, y),
        ],
        fill=255,
        width=4,
        joint="curve",
    )
veins = veins.filter(ImageFilter.GaussianBlur(1))
M = m.load()
B = rim.load()
V = veins.load()
for y in range(W):
    for x in range(W):
        t = x / W
        u = y / W
        c = (int(150 + 105 * t), int(215 - 60 * t + 20 * u), 255)
        g = max(B[x, y], V[x, y] if M[x, y] else 0) / 255
        a = M[x, y] / 255 * (0.42 + 0.25 * t)
        px[x, y] = tuple(int(k + (255 - k) * g) for k in c) + (
            int(255 * max(a, g * 0.9 * M[x, y] / 255 if V[x, y] else max(a, g * 0.9))),
        )
im.save(O + "wing.png")

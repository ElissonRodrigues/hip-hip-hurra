"""Asas da borboleta: adornments/butterfly_wing.png, encostada na borda esquerda como wing.png."""

import os

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "../../adornments/butterfly_wing.png"
)
SIZE = 2048  # desenha grande e reduz, para a borda sair lisa
ROOT = (20, 1190)
UPPER = [(20, 1170), (160, 760), (520, 300), (1080, 70), (1640, 50), (1930, 190)]
UPPER += [(1900, 520), (1700, 860), (1380, 1100), (900, 1230), (300, 1230)]
LOWER = [(20, 1200), (420, 1230), (960, 1290), (1330, 1470), (1420, 1730)]
LOWER += [(1240, 1950), (900, 1990), (560, 1820), (240, 1500)]


def curve(points):
    """Contorno fechado que passa por todos os pontos (Catmull-Rom)."""
    line = []
    n = len(points)
    for i in range(n):
        a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        for s in range(24):
            t = s / 24
            line.append(
                tuple(
                    0.5
                    * (
                        2 * q
                        + (r - p) * t
                        + (2 * p - 5 * q + 4 * r - u) * t * t
                        + (3 * q - p - 3 * r + u) * t**3
                    )
                    for p, q, r, u in zip(a, b, c, d, strict=True)
                )
            )
    return line


def toward(point, share):
    return tuple(r + (p - r) * share for r, p in zip(ROOT, point, strict=True))


wing = Image.new("RGBA", (SIZE, SIZE), (15, 10, 14, 0))
for outline, inner, outer in (
    (UPPER, (255, 190, 40), (240, 85, 15)),
    (LOWER, (255, 205, 70), (245, 110, 25)),
):
    edge = curve(outline)
    shape = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(shape).polygon(edge, fill=255)
    core = shape.filter(ImageFilter.GaussianBlur(60)).point(
        lambda v: 255 if v > 225 else 0
    )
    ramp = Image.linear_gradient("L").rotate(90).resize((SIZE, SIZE))
    color = Image.composite(
        Image.new("RGB", (SIZE, SIZE), outer),
        Image.new("RGB", (SIZE, SIZE), inner),
        ramp,
    )
    draw = ImageDraw.Draw(color)
    for i in range(0, len(edge), 28):
        draw.line([ROOT, edge[i]], fill=(15, 10, 14), width=22)
    painted = Image.composite(color, Image.new("RGB", (SIZE, SIZE), (15, 10, 14)), core)
    draw = ImageDraw.Draw(painted)
    for i in range(0, len(edge), 9):  # pintas brancas na barra preta
        x, y = toward(edge[i], 0.945)
        if x > 420:
            draw.ellipse((x - 20, y - 20, x + 20, y + 20), fill=(255, 250, 240))
    painted.putalpha(shape)
    wing = Image.composite(painted, wing, shape)
wing.resize((512, 512), Image.LANCZOS).save(OUT, optimize=True)

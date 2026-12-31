import glob, os, shutil, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

J = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../character"))
N = 1024


def read_image(f, m="RGB"):
    return (
        np.asarray(
            Image.open(f).convert(m).resize((N, N), Image.LANCZOS), dtype=np.float32
        )
        / 255
    )


def mask(fig, blur):
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    fig(d)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), dtype=np.float32) / 255


ramp = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1)
luminance = lambda c: c @ np.array([0.3, 0.59, 0.11], dtype=np.float32)
# miolo do rosto: testa ate o queixo
face_mask = mask(
    lambda d: d.polygon(
        [
            (405, 215),
            (455, 185),
            (570, 185),
            (620, 215),
            (665, 290),
            (680, 380),
            (650, 455),
            (580, 500),
            (512, 512),
            (445, 500),
            (375, 455),
            (345, 380),
            (360, 290),
        ],
        fill=255,
    ),
    20,
)
# pele que nunca e cabelo: rosto e frente do pescoco
skin_mask = mask(
    lambda d: d.polygon(
        [
            (420, 205),
            (605, 205),
            (660, 300),
            (690, 440),
            (760, 560),
            (780, 640),
            (700, 800),
            (512, 880),
            (320, 800),
            (245, 640),
            (265, 560),
            (335, 440),
            (365, 300),
        ],
        fill=255,
    ),
    14,
)
mouth_eye_mask = mask(
    lambda d: (
        d.polygon(
            [
                (0, 625),
                (95, 630),
                (110, 700),
                (135, 760),
                (190, 850),
                (195, 1024),
                (0, 1024),
            ],
            fill=255,
        ),
        d.ellipse((205, 875, 335, 1024), fill=255),
    ),
    3,
)
neck_area = (slice(570, 640), slice(400, 620))
base = {
    g: read_image(f"{J}/{g}/hairstyles/original/head.png") for g in ("male", "female")
}
info = {}


def save_head(g, n, cor, cab):
    d = f"{J}/{g}/hairstyles/{n}"
    os.makedirs(d, exist_ok=True)
    Image.fromarray(
        (np.dstack([cor, np.maximum(cab, 8.5 / 255)]) * 255)
        .clip(0, 255)
        .astype(np.uint8),
        "RGBA",
    ).save(d + "/head.png")
    info.setdefault(g, {})[n] = round(
        float((luminance(cor) * (cab > 0.8)).sum() / max((cab > 0.8).sum(), 1)), 3
    )


cabb = {}
for g in base:
    c = base[g]
    if g == "male":
        cab = 1 - ramp(0.36, 0.52, luminance(c))
    else:
        amarelo = (c[..., 1] - c[..., 2]) - (c[..., 0] - c[..., 1]) * 0.75
        cab = np.maximum(ramp(0.02, 0.07, amarelo), 1 - ramp(0.3, 0.42, luminance(c)))
        solta = mask(
            lambda d: d.polygon(
                [
                    (495, 1024),
                    (500, 880),
                    (640, 790),
                    (720, 770),
                    (850, 700),
                    (950, 630),
                    (1024, 620),
                    (1024, 1024),
                ],
                fill=255,
            ),
            3,
        )
        acima = mask(
            lambda d: d.polygon(
                [
                    (0, 0),
                    (1024, 0),
                    (1024, 400),
                    (850, 330),
                    (790, 300),
                    (735, 330),
                    (700, 250),
                    (640, 165),
                    (512, 120),
                    (400, 160),
                    (330, 250),
                    (300, 330),
                    (240, 300),
                    (180, 330),
                    (0, 400),
                ],
                fill=255,
            ),
            10,
        )
        cab = (
            np.asarray(
                Image.fromarray((cab * 255).astype(np.uint8))
                .filter(ImageFilter.MaxFilter(21))
                .filter(ImageFilter.MinFilter(21)),
                dtype=np.float32,
            )
            / 255
        )
        miolo = (
            np.asarray(
                Image.fromarray((acima * 255).astype(np.uint8))
                .filter(ImageFilter.MinFilter(61))
                .filter(ImageFilter.GaussianBlur(12)),
                dtype=np.float32,
            )
            / 255
        )
        cab = np.maximum(np.maximum(cab * acima, miolo), solta)
    cab = (
        np.asarray(
            Image.fromarray((cab * 255).astype(np.uint8)).filter(
                ImageFilter.GaussianBlur(2)
            ),
            dtype=np.float32,
        )
        / 255
        * (1 - skin_mask)
        * (1 - mouth_eye_mask)
    )
    if g == "male":
        cab[600:] = 0
    save_head(g, "original", c, cab)
    cabb[g] = (
        np.asarray(
            Image.fromarray((cab * 255).astype(np.uint8))
            .filter(ImageFilter.MaxFilter(15))
            .filter(ImageFilter.GaussianBlur(5)),
            dtype=np.float32,
        )
        / 255
    )

for l in open("hair_avatars.txt"):
    g, n, a = l.split()
    s = "cab/" + a
    bo = mouth_eye_mask.copy()
    if n in ("coily", "dreads"):
        bo[:870] = 0  # ha mechas sobre a area da boca
    dono = read_image(glob.glob(s + "/*_head_color.tga")[0])
    L = luminance(dono)
    pl = np.median(L[neck_area])
    r = np.median(base[g][neck_area].reshape(-1, 3), 0) / np.median(
        dono[neck_area].reshape(-1, 3), 0
    )
    if n == "curly":  # loiro parecido com a pele: separa pela area
        cab = 1 - mask(
            lambda d: d.polygon(
                [
                    (395, 95),
                    (640, 95),
                    (700, 180),
                    (745, 300),
                    (830, 380),
                    (1024, 500),
                    (1024, 700),
                    (700, 790),
                    (512, 860),
                    (300, 770),
                    (0, 640),
                    (0, 540),
                    (150, 500),
                    (235, 400),
                    (265, 250),
                    (330, 130),
                ],
                fill=255,
            ),
            7,
        )
    else:
        cab = 1 - ramp(pl * 0.5, pl * 0.72, L)
    if n in (
        "wavy",
        "dreads",
        "bob",
        "long",
        "coily",
        "afro",
    ):  # fecha os furos dos fios claros
        im = (
            Image.fromarray((cab * 255).astype(np.uint8))
            .filter(ImageFilter.MaxFilter(25))
            .filter(ImageFilter.MinFilter(25))
            .filter(ImageFilter.GaussianBlur(2))
        )
        cab = np.asarray(im, dtype=np.float32) / 255
    fx = skin_mask.copy()
    if n in ("long", "wavy"):
        fx[640:] = 0  # aqui as mechas chegam ate o decote
    cab = cab * (1 - fx) * (1 - bo)
    if n == "shaved":
        cab *= 0
    vazio = L < 0.012
    pele = np.clip(dono * r, 0, 1)
    nossa = (1 - cabb[g])[..., None] * (luminance(base[g]) > 0.05)[..., None]
    if g == "female":
        nossa = (
            nossa
            * (
                1
                - mask(
                    lambda d: d.polygon(
                        [
                            (495, 1024),
                            (500, 900),
                            (545, 850),
                            (650, 775),
                            (720, 700),
                            (1024, 600),
                            (1024, 1024),
                        ],
                        fill=255,
                    ),
                    3,
                )
            )[..., None]
        )
    pele = pele * (1 - nossa) + base[g] * nossa
    out = pele * (1 - cab[..., None]) + dono * cab[..., None]
    # a franja do doador que invade a testa continua por cima do face_mask
    k = face_mask * (1 - cab)
    out = out * (1 - k[..., None]) + base[g] * k[..., None]
    out = out * (1 - bo[..., None]) + base[g] * bo[..., None]
    save_head(g, n, out, np.where(vazio, 0, cab))
    d = f"{J}/{g}/hairstyles/{n}"
    shutil.copy(f"{s}/{a}.fbx", d + "/head.fbx")
    Image.open(glob.glob(s + "/*_head_normal.tga")[0]).convert("RGB").resize(
        (N, N), Image.LANCZOS
    ).save(d + "/normal.png")
    for f in glob.glob(s + "/*_opacity_color.tga")[:1]:
        Image.open(f).convert("RGBA").resize((N, N), Image.LANCZOS).save(
            d + "/strands.png"
        )
json.dump(info, open("lum.json", "w"))
print(info)
ims = []
for g in ("female", "male"):
    for d in sorted(glob.glob(f"{J}/{g}/hairstyles/*")):
        im = Image.open(d + "/head.png")
        a = im.split()[3]
        ims.append((im.convert("RGB").resize((320, 320)), a.resize((320, 320))))
o = Image.new("RGB", (320 * 6, 320 * 4))
for i, (c, a) in enumerate(ims):
    o.paste(c, (i % 6 * 320, i // 6 * 640))
    o.paste(a.convert("RGB"), (i % 6 * 320, i // 6 * 640 + 320))
o.save("cabt.png")

"""Alpha v0.6.0 — decals PBR-lite: manchas, charcos, vetas de mugre, sangre seca y papeles."""
import os, random
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures"))
rng = np.random.default_rng(407)
N = 512


def noise(scale, seed):
    r = np.random.default_rng(seed).random((N, N)).astype(np.float32)
    im = Image.fromarray((r * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(scale))
    a = np.asarray(im).astype(np.float32) / 255.0
    return (a - a.min()) / (a.max() - a.min() + 1e-6)


def blob_mask(seed, soft=0.35):
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
    d = np.sqrt(((xx - N / 2) / (N / 2)) ** 2 + ((yy - N / 2) / (N / 2)) ** 2)
    n = noise(14, seed) * 0.55 + noise(34, seed + 1) * 0.45
    m = np.clip(1.0 - d + (n - 0.5) * 0.9, 0, 1)
    return np.clip((m - 0.15) / soft, 0, 1) ** 1.2


def save(name, rgb, a):
    arr = np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)])
    Image.fromarray((arr * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))


# Mancha de humedad / óxido
m = blob_mask(1)
col = np.dstack([0.10 + 0.08 * noise(6, 5), 0.085 + 0.05 * noise(6, 6), 0.06 + 0.03 * noise(6, 7)])
save("decal_stain.png", col, m * 0.78)

# Charco: azul oscuro casi negro, borde marcado
m = blob_mask(11, 0.22)
col = np.dstack([0.02 + 0 * m, 0.03 + 0 * m, 0.035 + 0 * m])
save("decal_puddle.png", col, np.clip(m * 1.25, 0, 1) * 0.92)

# Vetas verticales de mugre (para paredes bajo tuberías/ventanas)
streak = np.zeros((N, N), np.float32)
for i in range(26):
    x = rng.integers(20, N - 20)
    w = rng.integers(2, 9)
    l = rng.integers(180, N)
    a = rng.random() * 0.8 + 0.2
    streak[0:l, max(0, x - w):x + w] = np.maximum(streak[0:l, max(0, x - w):x + w], a * np.linspace(1, 0.0, l)[:, None])
streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255
streak *= (0.4 + 0.6 * noise(10, 21))
col = np.dstack([0.07 + 0 * streak, 0.065 + 0 * streak, 0.045 + 0 * streak])
save("decal_streaks.png", col, streak * 0.75)

# Sangre seca / arrastre
m = blob_mask(31, 0.3)
drag = np.zeros((N, N), np.float32)
drag[:, 160:230] = np.linspace(0.0, 1.0, N)[:, None] * 0.0 + 1.0
drag = np.asarray(Image.fromarray((drag * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14))).astype(np.float32) / 255
comb = np.clip(np.maximum(m * 0.9, drag * noise(8, 41) * 1.2), 0, 1)
col = np.dstack([0.20 + 0.1 * noise(6, 51), 0.015 + 0 * comb, 0.012 + 0 * comb])
save("decal_blood.png", col, comb * 0.85)

# Papel viejo con líneas de texto
img = Image.new("RGBA", (256, 340), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.polygon([(8, 6), (246, 2), (250, 330), (4, 336)], fill=(196, 188, 164, 255))
for i in range(18):
    y = 40 + i * 16
    d.line([(24, y), (24 + random.Random(i).randint(120, 205), y + random.Random(i + 9).randint(-1, 1))], fill=(70, 62, 52, 255), width=2)
d.line([(24, 22), (130, 22)], fill=(120, 30, 24, 255), width=3)
img.save(os.path.join(OUT, "decal_paper.png"))

# Cinta de señalización de suelo / cartel
img = Image.new("RGBA", (256, 64), (200, 170, 40, 255))
d = ImageDraw.Draw(img)
for i in range(-64, 320, 40):
    d.polygon([(i, 0), (i + 20, 0), (i + 4, 64), (i - 16, 64)], fill=(20, 20, 20, 255))
img.save(os.path.join(OUT, "decal_hazard.png"))
print("decals ok")

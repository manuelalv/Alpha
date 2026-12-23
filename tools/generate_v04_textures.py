"""
Alpha v0.4.0 — Generador de mapas de altura (Height Maps para Parallax Occlusion / Ray-Marching)
e iconos tácticos estilo Resident Evil 4 para el maletín del inventario.
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
TEX_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "textures"))
ICON_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "icons", "items"))
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(ICON_DIR, exist_ok=True)


def tileable_noise(size, scale, seed):
    rng = np.random.default_rng(seed)
    grid = rng.random((scale, scale), dtype=np.float32)
    y = np.linspace(0, scale, size, endpoint=False)
    x = np.linspace(0, scale, size, endpoint=False)
    x0 = np.floor(x).astype(int) % scale
    y0 = np.floor(y).astype(int) % scale
    x1 = (x0 + 1) % scale
    y1 = (y0 + 1) % scale
    fx = (x - np.floor(x))[None, :]
    fy = (y - np.floor(y))[:, None]
    fx = fx * fx * (3.0 - 2.0 * fx)
    fy = fy * fy * (3.0 - 2.0 * fy)
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y0, x1)]
    v01 = grid[np.ix_(y1, x0)]
    v11 = grid[np.ix_(y1, x1)]
    return (v00 * (1.0 - fx) + v10 * fx) * (1.0 - fy) + (v01 * (1.0 - fx) + v11 * fx) * fy


def fbm(size, octaves=(4, 8, 16, 32, 64), seed=42):
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    total = 0.0
    for idx, sc in enumerate(octaves):
        acc += tileable_noise(size, sc, seed + idx * 17) * amp
        total += amp
        amp *= 0.5
    return acc / total


def save_gray(arr, name):
    path = os.path.join(TEX_DIR, name)
    Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="L").save(path, optimize=True)
    print(f"[Alpha HeightMap] {path}")


def generate_height_maps():
    # 1. Wall hospital height (512px for crisp fast POM ray-marching)
    size = 512
    n_big = fbm(size, (4, 8, 16, 32), seed=11)
    n_fine = fbm(size, (16, 32, 64, 128), seed=23)
    split = int(size * 0.54)
    h = np.zeros((size, size), dtype=np.float32)
    peel = np.clip((n_big - 0.60) * 6.5, 0.0, 1.0)
    h[:split] = 0.78 - peel[:split] * 0.42 + n_fine[:split] * 0.14
    step = 32
    grout = np.zeros((size, size), dtype=np.float32)
    for k in range(2):
        grout[k::step, :] = 1.0
        grout[:, k::step] = 1.0
    h[split:] = 0.85 - grout[split:] * 0.62 + n_fine[split:] * 0.06
    h[split - 5 : split + 5] = 0.98
    save_gray(h, "wall_hospital_height.png")

    # 2. Floor tile height (puddles smooth, tiles & deep grout recessed)
    n_big = fbm(size, (4, 8, 16, 32), seed=41)
    n_fine = fbm(size, (16, 32, 64, 128), seed=43)
    step = 64
    grout = np.zeros((size, size), dtype=np.float32)
    for k in range(3):
        grout[k::step, :] = 1.0
        grout[:, k::step] = 1.0
    puddle = np.clip((n_big - 0.53) * 4.5, 0.0, 1.0)
    hf = (0.82 - grout * 0.62 + n_fine * 0.12) * (1.0 - puddle * 0.8) + 0.76 * (puddle * 0.8)
    save_gray(hf, "floor_tile_height.png")

    # 3. Otherworld grating deep height (dramatic 3D depth under flashlight!)
    n_fine = fbm(size, (16, 32, 64), seed=91)
    step = 32
    bar = np.zeros((size, size), dtype=np.float32)
    for k in range(5):
        bar[k::step, :] = 1.0
        bar[:, k::step] = 1.0
    ho = 0.08 + bar * 0.82 + n_fine * 0.10
    save_gray(ho, "otherworld_rust_height.png")


def generate_item_icons():
    """Genera iconos nítidos estilo Resident Evil 4 para el maletín del inventario."""
    def new_canvas(w=192, h=192):
        return Image.new("RGBA", (w, h), (0, 0, 0, 0))

    # 1. Linterna táctica (2x1 ancho)
    im = new_canvas(256, 128)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([24, 44, 166, 84], radius=10, fill=(48, 52, 50, 255), outline=(145, 140, 125, 255), width=3)
    d.polygon([(164, 40), (218, 28), (218, 100), (164, 88)], fill=(66, 70, 66, 255), outline=(168, 162, 144, 255))
    d.rectangle([214, 32, 228, 96], fill=(245, 232, 185, 235))
    d.rounded_rectangle([78, 38, 106, 52], radius=4, fill=(170, 62, 46, 255))
    for x in range(40, 145, 16):
        d.line([(x, 48), (x, 80)], fill=(28, 30, 28, 255), width=3)
    im.save(os.path.join(ICON_DIR, "item_flashlight.png"))

    # 2. Radio portátil 88.7 (1x2 alto)
    im = new_canvas(128, 256)
    d = ImageDraw.Draw(im)
    d.line([(92, 92), (108, 18)], fill=(190, 185, 175, 255), width=5)
    d.ellipse([103, 13, 113, 23], fill=(215, 210, 195, 255))
    d.rounded_rectangle([22, 86, 106, 234], radius=10, fill=(68, 62, 50, 255), outline=(165, 152, 128, 255), width=3)
    d.rectangle([32, 100, 96, 134], fill=(215, 162, 72, 255), outline=(40, 35, 28, 255), width=2)
    d.line([(62, 102), (62, 132)], fill=(190, 38, 32, 255), width=3)
    for y in range(152, 218, 11):
        d.line([(34, y), (94, y)], fill=(26, 24, 22, 255), width=5)
    im.save(os.path.join(ICON_DIR, "item_radio.png"))

    # 3. Talón / Expediente #407 (1x1)
    im = new_canvas(160, 160)
    d = ImageDraw.Draw(im)
    d.rectangle([28, 20, 132, 140], fill=(212, 200, 174, 255), outline=(120, 108, 86, 255), width=3)
    d.rectangle([42, 34, 118, 50], fill=(158, 42, 36, 225))
    for y in range(64, 124, 14):
        d.line([(42, y), (116, y)], fill=(72, 66, 56, 220), width=4)
    im.save(os.path.join(ICON_DIR, "item_slip407.png"))

    # 4. Plano del Pabellón Alpha (1x1)
    im = new_canvas(160, 160)
    d = ImageDraw.Draw(im)
    d.polygon([(20, 32), (64, 22), (104, 34), (140, 24), (140, 128), (104, 138), (64, 126), (20, 136)],
              fill=(196, 186, 158, 255), outline=(92, 84, 68, 255))
    d.line([(64, 24), (64, 126)], fill=(120, 112, 92, 200), width=2)
    d.line([(104, 34), (104, 138)], fill=(120, 112, 92, 200), width=2)
    d.rectangle([68, 46, 98, 114], outline=(48, 52, 48, 255), width=3)
    d.rectangle([34, 66, 66, 96], outline=(48, 52, 48, 255), width=3)
    d.rectangle([100, 56, 130, 88], outline=(165, 42, 36, 255), width=3)
    d.ellipse([76, 40, 90, 54], outline=(188, 36, 32, 255), width=3)
    im.save(os.path.join(ICON_DIR, "item_map.png"))

    # 5. Llave de Archivos (latón viejo)
    im = new_canvas(160, 160)
    d = ImageDraw.Draw(im)
    d.ellipse([26, 54, 78, 106], outline=(215, 174, 86, 255), width=10)
    d.rectangle([72, 74, 138, 86], fill=(215, 174, 86, 255))
    d.rectangle([108, 86, 118, 104], fill=(215, 174, 86, 255))
    d.rectangle([124, 86, 134, 108], fill=(215, 174, 86, 255))
    d.rounded_rectangle([18, 28, 60, 50], radius=4, fill=(182, 170, 142, 255), outline=(88, 78, 60, 255), width=2)
    im.save(os.path.join(ICON_DIR, "item_key_archives.png"))

    # 6. Llave de Aislamiento (hierro oxidado carmesí)
    im = new_canvas(160, 160)
    d = ImageDraw.Draw(im)
    d.ellipse([26, 54, 78, 106], outline=(186, 86, 56, 255), width=10)
    d.rectangle([72, 74, 138, 86], fill=(186, 86, 56, 255))
    d.rectangle([104, 86, 114, 108], fill=(186, 86, 56, 255))
    d.rectangle([122, 86, 134, 104], fill=(186, 86, 56, 255))
    d.rounded_rectangle([18, 28, 60, 50], radius=4, fill=(148, 42, 34, 255), outline=(72, 24, 20, 255), width=2)
    im.save(os.path.join(ICON_DIR, "item_key_isolation.png"))
    print(f"[Alpha Icons] Iconos RE4 exportados en {ICON_DIR}")


if __name__ == "__main__":
    generate_height_maps()
    generate_item_icons()

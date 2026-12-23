"""
Alpha v0.2.0 — Generador procedural de texturas PBR estilo Silent Hill (Albedo + Normal Maps).
Crea texturas tileables de 512x512 para paredes de hospital, pisos agrietados, techo húmedo,
rejilla Otherworld oxidada y metal corroído.
"""
import os
import numpy as np
from PIL import Image

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "assets", "textures"))
os.makedirs(OUT_DIR, exist_ok=True)


def tileable_noise(size, scale, seed):
    rng = np.random.default_rng(seed)
    grid = rng.random((scale, scale), dtype=np.float32)
    # Bilinear periodic upsample
    y = np.linspace(0, scale, size, endpoint=False)
    x = np.linspace(0, scale, size, endpoint=False)
    x0 = np.floor(x).astype(int) % scale
    y0 = np.floor(y).astype(int) % scale
    x1 = (x0 + 1) % scale
    y1 = (y0 + 1) % scale
    fx = (x - np.floor(x))[None, :]
    fy = (y - np.floor(y))[:, None]
    # Smoothstep
    fx = fx * fx * (3.0 - 2.0 * fx)
    fy = fy * fy * (3.0 - 2.0 * fy)
    v00 = grid[np.ix_(y0, x0)]
    v10 = grid[np.ix_(y0, x1)]
    v01 = grid[np.ix_(y1, x0)]
    v11 = grid[np.ix_(y1, x1)]
    top = v00 * (1.0 - fx) + v10 * fx
    bot = v01 * (1.0 - fx) + v11 * fx
    return top * (1.0 - fy) + bot * fy


def fbm(size, octaves=(4, 8, 16, 32, 64), seed=42):
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    total = 0.0
    for idx, sc in enumerate(octaves):
        acc += tileable_noise(size, sc, seed + idx * 17) * amp
        total += amp
        amp *= 0.5
    return acc / total


def height_to_normal(height, strength=3.5):
    dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    r = ((nx / length) * 0.5 + 0.5) * 255.0
    g = ((ny / length) * 0.5 + 0.5) * 255.0
    b = ((nz / length) * 0.5 + 0.5) * 255.0
    rgb = np.stack([r, g, b], axis=-1).clip(0, 255).astype(np.uint8)
    return Image.fromarray(rgb, mode="RGB")


def save_rgb(arr, name):
    path = os.path.join(OUT_DIR, name)
    img = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="RGB")
    img.save(path, optimize=True)
    print(f"[Alpha Textures] Exportado: {path}")


def save_normal(height, name, strength=3.5):
    path = os.path.join(OUT_DIR, name)
    height_to_normal(height, strength=strength).save(path, optimize=True)
    print(f"[Alpha Textures] Normal: {path}")


def make_hospital_wall(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=11)
    n_fine = fbm(size, (16, 32, 64, 128), seed=23)
    # Vertical moisture drip streaks
    streak_x = tileable_noise(size, 24, seed=31)[0:1, :]
    y_grad = np.linspace(0.0, 1.0, size)[:, None]
    drips = np.clip((streak_x * 1.4 - 0.55) * (0.4 + 0.6 * n_big), 0.0, 1.0)

    # Top half: peeling pale green-grey plaster; bottom half: dirty ceramic tiles
    split = int(size * 0.54)
    albedo = np.zeros((size, size, 3), dtype=np.float32)
    height = np.zeros((size, size), dtype=np.float32)

    # Upper plaster
    plaster_base = np.array([0.33, 0.36, 0.31], dtype=np.float32)
    peel_mask = (n_big > 0.62).astype(np.float32)
    concrete_under = np.array([0.21, 0.21, 0.20], dtype=np.float32)
    upper = plaster_base[None, None, :] * (0.82 + 0.30 * n_fine[:, :, None])
    upper = upper * (1.0 - peel_mask[:, :, None]) + concrete_under[None, None, :] * peel_mask[:, :, None]
    upper_h = 0.72 - peel_mask * 0.28 + n_fine * 0.14

    # Lower ceramic tiles (8x4 grid in bottom half)
    tile_base = np.array([0.36, 0.38, 0.35], dtype=np.float32)
    grout = np.zeros((size, size), dtype=np.float32)
    step = 32
    grout[::step, :] = 1.0
    grout[1::step, :] = 1.0
    grout[:, ::step] = 1.0
    grout[:, 1::step] = 1.0
    tile_var = tileable_noise(size, size // step, seed=77)
    lower = tile_base[None, None, :] * (0.84 + 0.22 * tile_var[:, :, None] + 0.10 * n_fine[:, :, None])
    lower = lower * (1.0 - grout[:, :, None] * 0.62)
    lower_h = 0.78 - grout * 0.42 + n_fine * 0.06

    # Combine with trim rail at split
    albedo[:split] = upper[:split]
    albedo[split:] = lower[split:]
    height[:split] = upper_h[:split]
    height[split:] = lower_h[split:]

    # Molding rail
    albedo[split - 6 : split + 6] = np.array([0.16, 0.16, 0.14], dtype=np.float32)
    height[split - 6 : split + 6] = 0.95

    # Floor grime & ceiling dampness + vertical rust/mold drips
    bottom_grime = np.clip((y_grad - 0.76) / 0.24, 0.0, 1.0) ** 1.5
    top_grime = np.clip((0.18 - y_grad) / 0.18, 0.0, 1.0) ** 1.6
    stain_col = np.array([0.10, 0.09, 0.07], dtype=np.float32)
    rust_col = np.array([0.24, 0.12, 0.07], dtype=np.float32)

    albedo = albedo * (1.0 - 0.58 * bottom_grime[:, :, None]) + stain_col * (0.58 * bottom_grime[:, :, None])
    albedo = albedo * (1.0 - 0.42 * top_grime[:, :, None]) + stain_col * (0.42 * top_grime[:, :, None])
    albedo = albedo * (1.0 - 0.35 * drips[:, :, None]) + rust_col * (0.35 * drips[:, :, None])

    save_rgb(albedo, "wall_hospital_albedo.png")
    save_normal(height, "wall_hospital_normal.png", strength=4.2)


def make_floor_tile(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=41)
    n_fine = fbm(size, (16, 32, 64, 128), seed=43)

    step = 64
    grout = np.zeros((size, size), dtype=np.float32)
    grout[::step, :] = 1.0
    grout[1::step, :] = 1.0
    grout[2::step, :] = 0.5
    grout[:, ::step] = 1.0
    grout[:, 1::step] = 1.0
    grout[:, 2::step] = 0.5

    # Subtle checkerboard hospital linoleum
    yy, xx = np.mgrid[0:size, 0:size]
    checker = (((xx // step) + (yy // step)) % 2).astype(np.float32)
    col_a = np.array([0.21, 0.22, 0.20], dtype=np.float32)
    col_b = np.array([0.16, 0.17, 0.16], dtype=np.float32)
    albedo = col_a[None, None, :] * (1.0 - checker[:, :, None]) + col_b[None, None, :] * checker[:, :, None]

    # Dirt, scuffs and damp dark patches
    damp = np.clip((n_big - 0.46) * 2.2, 0.0, 1.0)
    albedo = albedo * (0.85 + 0.25 * n_fine[:, :, None])
    albedo = albedo * (1.0 - damp[:, :, None] * 0.48)
    albedo = albedo * (1.0 - grout[:, :, None] * 0.65)

    height = 0.72 - grout * 0.45 + n_fine * 0.12 - damp * 0.08
    save_rgb(albedo, "floor_tile_albedo.png")
    save_normal(height, "floor_tile_normal.png", strength=3.8)


def make_ceiling_concrete(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=55)
    n_fine = fbm(size, (16, 32, 64, 128), seed=59)

    step = 128
    seam = np.zeros((size, size), dtype=np.float32)
    seam[::step, :] = 1.0
    seam[1::step, :] = 1.0
    seam[:, ::step] = 1.0
    seam[:, 1::step] = 1.0

    base = np.array([0.17, 0.18, 0.17], dtype=np.float32)
    water_stain = np.clip((n_big - 0.55) * 2.6, 0.0, 1.0)
    stain_col = np.array([0.09, 0.08, 0.06], dtype=np.float32)
    albedo = base[None, None, :] * (0.85 + 0.26 * n_fine[:, :, None])
    albedo = albedo * (1.0 - water_stain[:, :, None] * 0.55) + stain_col * (water_stain[:, :, None] * 0.55)
    albedo = albedo * (1.0 - seam[:, :, None] * 0.55)

    height = 0.7 - seam * 0.35 + n_fine * 0.15
    save_rgb(albedo, "ceiling_concrete_albedo.png")
    save_normal(height, "ceiling_concrete_normal.png", strength=3.0)


def make_otherworld_rust(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=88)
    n_fine = fbm(size, (16, 32, 64, 128), seed=91)

    # Industrial metal grating + deep flaking rust
    step = 32
    bar = np.zeros((size, size), dtype=np.float32)
    for k in range(5):
        bar[k::step, :] = 1.0
        bar[:, k::step] = 1.0

    dark_void = np.array([0.05, 0.03, 0.03], dtype=np.float32)
    rust_dark = np.array([0.23, 0.09, 0.06], dtype=np.float32)
    rust_bright = np.array([0.42, 0.17, 0.08], dtype=np.float32)

    metal_col = rust_dark[None, None, :] * (1.0 - n_big[:, :, None]) + rust_bright[None, None, :] * n_big[:, :, None]
    metal_col = metal_col * (0.75 + 0.45 * n_fine[:, :, None])
    albedo = dark_void[None, None, :] * (1.0 - bar[:, :, None] * 0.85) + metal_col * (bar[:, :, None] * 0.85 + 0.15 * n_big[:, :, None])

    height = 0.2 + bar * 0.65 + n_fine * 0.15
    save_rgb(albedo, "otherworld_rust_albedo.png")
    save_normal(height, "otherworld_rust_normal.png", strength=5.0)


def make_rusted_metal(size=512):
    """Textura metálica oxidada para modelos de Blender (casilleros, barriles, camillas)."""
    n_big = fbm(size, (4, 8, 16, 32), seed=107)
    n_fine = fbm(size, (16, 32, 64, 128), seed=113)
    paint = np.array([0.24, 0.27, 0.24], dtype=np.float32)
    rust = np.array([0.36, 0.15, 0.07], dtype=np.float32)
    rust_mask = np.clip((n_big - 0.42) * 3.0, 0.0, 1.0)
    albedo = paint[None, None, :] * (1.0 - rust_mask[:, :, None]) + rust[None, None, :] * rust_mask[:, :, None]
    albedo = albedo * (0.78 + 0.36 * n_fine[:, :, None])
    height = 0.65 - rust_mask * 0.22 + n_fine * 0.18
    save_rgb(albedo, "rusted_metal_albedo.png")
    save_normal(height, "rusted_metal_normal.png", strength=3.4)


if __name__ == "__main__":
    make_hospital_wall()
    make_floor_tile()
    make_ceiling_concrete()
    make_otherworld_rust()
    make_rusted_metal()
    print("[Alpha Textures] Todas las texturas PBR generadas con éxito.")

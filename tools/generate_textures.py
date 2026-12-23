"""
Alpha v0.3.0 — Generador PBR de alta definición (PC-grade: Albedo + Normal + Roughness + AO).
Incluye charcos húmedos reflectantes en el suelo, azulejos hospitalarios con relieve y suciedad,
hormigón húmedo, rejilla Otherworld, papel tapiz/madera del dormitorio y nube suave de niebla.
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


def height_to_normal(height, strength=4.2):
    dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    r = ((nx / length) * 0.5 + 0.5) * 255.0
    g = ((ny / length) * 0.5 + 0.5) * 255.0
    b = ((nz / length) * 0.5 + 0.5) * 255.0
    return Image.fromarray(np.stack([r, g, b], axis=-1).clip(0, 255).astype(np.uint8), mode="RGB")


def save_rgb(arr, name):
    path = os.path.join(OUT_DIR, name)
    Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="RGB").save(path, optimize=True)


def save_gray(arr, name):
    path = os.path.join(OUT_DIR, name)
    Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="L").save(path, optimize=True)


def save_normal(height, name, strength=4.2):
    path = os.path.join(OUT_DIR, name)
    height_to_normal(height, strength=strength).save(path, optimize=True)


def make_hospital_wall(size=1024):
    n_big = fbm(size, (4, 8, 16, 32, 64), seed=11)
    n_fine = fbm(size, (16, 32, 64, 128), seed=23)
    streak_x = tileable_noise(size, 36, seed=31)[0:1, :]
    y_grad = np.linspace(0.0, 1.0, size)[:, None]
    drips = np.clip((streak_x * 1.45 - 0.58) * (0.35 + 0.65 * n_big), 0.0, 1.0)

    split = int(size * 0.54)
    albedo = np.zeros((size, size, 3), dtype=np.float32)
    height = np.zeros((size, size), dtype=np.float32)
    rough = np.full((size, size), 0.90, dtype=np.float32)

    # Upper plaster with peeling patches
    plaster_base = np.array([0.34, 0.37, 0.32], dtype=np.float32)
    peel_mask = np.clip((n_big - 0.60) * 6.5, 0.0, 1.0)
    concrete_under = np.array([0.19, 0.19, 0.18], dtype=np.float32)
    upper = plaster_base[None, None, :] * (0.82 + 0.30 * n_fine[:, :, None])
    upper = upper * (1.0 - peel_mask[:, :, None]) + concrete_under[None, None, :] * peel_mask[:, :, None]
    upper_h = 0.75 - peel_mask * 0.30 + n_fine * 0.14
    upper_r = 0.88 + peel_mask * 0.10 - drips * 0.25

    # Lower ceramic tiles (semi-glossy damp glaze with recessed dark grout)
    step = 64
    grout = np.zeros((size, size), dtype=np.float32)
    for k in range(3):
        grout[k::step, :] = 1.0
        grout[:, k::step] = 1.0
    tile_var = tileable_noise(size, size // step, seed=77)
    tile_base = np.array([0.37, 0.39, 0.36], dtype=np.float32)
    lower = tile_base[None, None, :] * (0.85 + 0.22 * tile_var[:, :, None] + 0.10 * n_fine[:, :, None])
    lower = lower * (1.0 - grout[:, :, None] * 0.68)
    lower_h = 0.80 - grout * 0.45 + n_fine * 0.05
    lower_r = 0.38 + grout * 0.55 + n_big * 0.22

    albedo[:split] = upper[:split]
    albedo[split:] = lower[split:]
    height[:split] = upper_h[:split]
    height[split:] = lower_h[split:]
    rough[:split] = upper_r[:split]
    rough[split:] = lower_r[split:]

    # Trim rail
    albedo[split - 10 : split + 10] = np.array([0.15, 0.15, 0.13], dtype=np.float32)
    height[split - 10 : split + 10] = 0.96
    rough[split - 10 : split + 10] = 0.55

    # Floor & ceiling contact AO / grime + vertical rust stains
    bottom_grime = np.clip((y_grad - 0.78) / 0.22, 0.0, 1.0) ** 1.6
    top_grime = np.clip((0.16 - y_grad) / 0.16, 0.0, 1.0) ** 1.6
    stain_col = np.array([0.09, 0.08, 0.06], dtype=np.float32)
    rust_col = np.array([0.24, 0.11, 0.06], dtype=np.float32)

    albedo = albedo * (1.0 - 0.62 * bottom_grime[:, :, None]) + stain_col * (0.62 * bottom_grime[:, :, None])
    albedo = albedo * (1.0 - 0.48 * top_grime[:, :, None]) + stain_col * (0.48 * top_grime[:, :, None])
    albedo = albedo * (1.0 - 0.36 * drips[:, :, None]) + rust_col * (0.36 * drips[:, :, None])

    ao = np.clip(1.0 - grout * 0.55 - bottom_grime * 0.52 - top_grime * 0.42 - peel_mask * 0.18, 0.25, 1.0)
    save_rgb(albedo, "wall_hospital_albedo.png")
    save_normal(height, "wall_hospital_normal.png", strength=4.8)
    save_gray(rough, "wall_hospital_roughness.png")
    save_gray(ao, "wall_hospital_ao.png")


def make_floor_tile(size=1024):
    """Baldosas de hospital con charcos húmedos reflectantes (roughness bajo en charcos)."""
    n_big = fbm(size, (4, 8, 16, 32), seed=41)
    n_fine = fbm(size, (16, 32, 64, 128), seed=43)

    step = 128
    grout = np.zeros((size, size), dtype=np.float32)
    for k in range(4):
        grout[k::step, :] = 1.0
        grout[:, k::step] = 1.0

    yy, xx = np.mgrid[0:size, 0:size]
    checker = (((xx // step) + (yy // step)) % 2).astype(np.float32)
    col_a = np.array([0.23, 0.24, 0.22], dtype=np.float32)
    col_b = np.array([0.17, 0.18, 0.17], dtype=np.float32)
    albedo = col_a[None, None, :] * (1.0 - checker[:, :, None]) + col_b[None, None, :] * checker[:, :, None]

    # Charcos húmedos realistas: más oscuros y con roughness ~0.12 para reflejar linterna y neones
    puddle = np.clip((n_big - 0.53) * 4.5, 0.0, 1.0)
    albedo = albedo * (0.84 + 0.26 * n_fine[:, :, None])
    albedo = albedo * (1.0 - puddle[:, :, None] * 0.42)
    albedo = albedo * (1.0 - grout[:, :, None] * 0.70)

    # En charcos la superficie se alisa (menos normal bump, muy brillante)
    height = (0.74 - grout * 0.48 + n_fine * 0.14) * (1.0 - puddle * 0.85) + 0.72 * (puddle * 0.85)
    rough = (0.68 + n_fine * 0.22 + grout * 0.25) * (1.0 - puddle) + 0.11 * puddle
    ao = np.clip(1.0 - grout * 0.62 - puddle * 0.20, 0.30, 1.0)

    save_rgb(albedo, "floor_tile_albedo.png")
    save_normal(height, "floor_tile_normal.png", strength=4.2)
    save_gray(rough, "floor_tile_roughness.png")
    save_gray(ao, "floor_tile_ao.png")


def make_ceiling_concrete(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=55)
    n_fine = fbm(size, (16, 32, 64, 128), seed=59)

    step = 128
    seam = np.zeros((size, size), dtype=np.float32)
    for k in range(3):
        seam[k::step, :] = 1.0
        seam[:, k::step] = 1.0

    base = np.array([0.18, 0.19, 0.18], dtype=np.float32)
    water = np.clip((n_big - 0.54) * 2.8, 0.0, 1.0)
    stain = np.array([0.08, 0.075, 0.06], dtype=np.float32)
    albedo = base[None, None, :] * (0.85 + 0.26 * n_fine[:, :, None])
    albedo = albedo * (1.0 - water[:, :, None] * 0.58) + stain * (water[:, :, None] * 0.58)
    albedo = albedo * (1.0 - seam[:, :, None] * 0.60)

    height = 0.7 - seam * 0.38 + n_fine * 0.16
    rough = 0.94 - water * 0.24
    ao = np.clip(1.0 - seam * 0.55 - water * 0.25, 0.35, 1.0)
    save_rgb(albedo, "ceiling_concrete_albedo.png")
    save_normal(height, "ceiling_concrete_normal.png", strength=3.4)
    save_gray(rough, "ceiling_concrete_roughness.png")
    save_gray(ao, "ceiling_concrete_ao.png")


def make_otherworld_rust(size=1024):
    n_big = fbm(size, (4, 8, 16, 32), seed=88)
    n_fine = fbm(size, (16, 32, 64, 128), seed=91)

    step = 64
    bar = np.zeros((size, size), dtype=np.float32)
    for k in range(9):
        bar[k::step, :] = 1.0
        bar[:, k::step] = 1.0

    dark_void = np.array([0.04, 0.025, 0.025], dtype=np.float32)
    rust_dark = np.array([0.22, 0.085, 0.055], dtype=np.float32)
    rust_bright = np.array([0.44, 0.17, 0.08], dtype=np.float32)

    metal_col = rust_dark[None, None, :] * (1.0 - n_big[:, :, None]) + rust_bright[None, None, :] * n_big[:, :, None]
    metal_col = metal_col * (0.75 + 0.45 * n_fine[:, :, None])
    albedo = dark_void[None, None, :] * (1.0 - bar[:, :, None] * 0.86) + metal_col * (bar[:, :, None] * 0.86 + 0.14 * n_big[:, :, None])

    height = 0.18 + bar * 0.68 + n_fine * 0.14
    rough = 0.48 + (1.0 - bar) * 0.45 + n_fine * 0.18
    ao = np.clip(0.30 + bar * 0.70, 0.25, 1.0)
    save_rgb(albedo, "otherworld_rust_albedo.png")
    save_normal(height, "otherworld_rust_normal.png", strength=5.4)
    save_gray(rough, "otherworld_rust_roughness.png")
    save_gray(ao, "otherworld_rust_ao.png")


def make_rusted_metal(size=512):
    n_big = fbm(size, (4, 8, 16, 32), seed=107)
    n_fine = fbm(size, (16, 32, 64, 128), seed=113)
    paint = np.array([0.24, 0.27, 0.24], dtype=np.float32)
    rust = np.array([0.38, 0.15, 0.07], dtype=np.float32)
    rust_mask = np.clip((n_big - 0.42) * 3.0, 0.0, 1.0)
    albedo = paint[None, None, :] * (1.0 - rust_mask[:, :, None]) + rust[None, None, :] * rust_mask[:, :, None]
    albedo = albedo * (0.78 + 0.36 * n_fine[:, :, None])
    height = 0.65 - rust_mask * 0.22 + n_fine * 0.18
    save_rgb(albedo, "rusted_metal_albedo.png")
    save_normal(height, "rusted_metal_normal.png", strength=3.8)


def make_bedroom_textures(size=512):
    # Papel tapiz nostálgico melancólico (Silent Hill 2 apartment style)
    n_big = fbm(size, (4, 8, 16, 32), seed=131)
    n_fine = fbm(size, (16, 32, 64, 128), seed=137)
    xx = np.linspace(0, 16 * np.pi, size)[None, :]
    stripes = (0.5 + 0.5 * np.sin(xx)) * 0.12
    base = np.array([0.32, 0.30, 0.25], dtype=np.float32)
    albedo = base[None, None, :] * (0.84 + stripes[:, :, None] + 0.16 * n_fine[:, :, None])
    damp = np.clip((n_big - 0.56) * 2.4, 0.0, 1.0)
    albedo = albedo * (1.0 - damp[:, :, None] * 0.45)
    save_rgb(albedo, "bedroom_wall_albedo.png")
    save_normal(0.7 + stripes * 0.3 + n_fine * 0.15, "bedroom_wall_normal.png", strength=2.6)

    # Piso de madera envejecida
    n_grain = tileable_noise(size, 64, seed=149)
    plank_y = np.zeros((size, size), dtype=np.float32)
    plank_y[::64, :] = 1.0
    plank_y[1::64, :] = 1.0
    wood_base = np.array([0.23, 0.16, 0.11], dtype=np.float32)
    wood = wood_base[None, None, :] * (0.78 + 0.32 * n_grain[:, :, None]) * (1.0 - plank_y[:, :, None] * 0.65)
    save_rgb(wood, "bedroom_wood_albedo.png")
    save_normal(0.72 - plank_y * 0.42 + n_grain * 0.12, "bedroom_wood_normal.png", strength=3.4)
    save_gray(0.56 + plank_y * 0.35 + n_grain * 0.18, "bedroom_wood_roughness.png")


def make_fog_wisp(size=256):
    """Textura RGBA suave para planos de niebla flotante (pseudo-volumetric fog cards)."""
    yy, xx = np.mgrid[0:size, 0:size]
    nx = (xx / (size - 1.0)) * 2.0 - 1.0
    ny = (yy / (size - 1.0)) * 2.0 - 1.0
    radial = np.clip(1.0 - np.sqrt(nx * nx + ny * ny), 0.0, 1.0) ** 2.2
    cloud = fbm(size, (4, 8, 16), seed=211)
    alpha = np.clip(radial * (0.45 + 0.85 * cloud), 0.0, 1.0)
    rgba = np.zeros((size, size, 4), dtype=np.uint8)
    rgba[:, :, 0] = 205
    rgba[:, :, 1] = 212
    rgba[:, :, 2] = 206
    rgba[:, :, 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(rgba, mode="RGBA").save(os.path.join(OUT_DIR, "fog_wisp.png"), optimize=True)


if __name__ == "__main__":
    make_hospital_wall()
    make_floor_tile()
    make_ceiling_concrete()
    make_otherworld_rust()
    make_rusted_metal()
    make_bedroom_textures()
    make_fog_wisp()
    print("[Alpha Textures v0.3.0] Todas las texturas PBR (Albedo+Normal+Roughness+AO) generadas.")

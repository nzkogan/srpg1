"""
painterly_textures.py

Synthesizes tileable, gouache/oil-style handpainted textures in memory via numpy
and packs them into Blender images so glTF (.glb) embeds them cleanly for both
Blender EEVEE and Godot 4.

Palette targets Chrono Cross-inspired twilight stonework: cool marine-teal and
indigo shadows, warm ochre/moss highlights, visible brushstroke dabs, and soft
weathered crevices rather than flat plastic colors.
"""

import numpy as np
import bpy


def _value_noise(shape: tuple[int, int], grid: int, rng: np.random.Generator) -> np.ndarray:
    """Smooth tileable 2D value noise via bilinear interpolation."""
    h, w = shape
    coarse = rng.random((grid, grid), dtype=np.float32)
    y = np.linspace(0, grid, h, endpoint=False, dtype=np.float32)
    x = np.linspace(0, grid, w, endpoint=False, dtype=np.float32)
    y0 = np.floor(y).astype(np.int32) % grid
    x0 = np.floor(x).astype(np.int32) % grid
    y1 = (y0 + 1) % grid
    x1 = (x0 + 1) % grid
    wy = (y - np.floor(y))[:, None]
    wx = (x - np.floor(x))[None, :]
    # Smoothstep weights
    wy = wy * wy * (3.0 - 2.0 * wy)
    wx = wx * wx * (3.0 - 2.0 * wx)

    c00 = coarse[y0[:, None], x0[None, :]]
    c10 = coarse[y0[:, None], x1[None, :]]
    c01 = coarse[y1[:, None], x0[None, :]]
    c11 = coarse[y1[:, None], x1[None, :]]
    top = c00 * (1.0 - wx) + c10 * wx
    bot = c01 * (1.0 - wx) + c11 * wx
    return top * (1.0 - wy) + bot * wy


def _fbm(size: int, octaves: tuple[tuple[int, float], ...], seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    norm = 0.0
    for grid, weight in octaves:
        acc += _value_noise((size, size), grid, rng) * weight
        norm += weight
    return acc / max(1e-6, norm)


def _brush_dabs(field: np.ndarray, size: int, count: int, rx: int, ry: int, seed: int) -> np.ndarray:
    """Stamps soft elliptical brushstroke dabs onto a scalar field for painterly texture."""
    rng = np.random.default_rng(seed)
    out = field.copy()
    yy, xx = np.mgrid[-ry : ry + 1, -rx : rx + 1]
    kernel = np.clip(1.0 - ((xx / max(1, rx)) ** 2 + (yy / max(1, ry)) ** 2), 0.0, 1.0) ** 1.6
    kh, kw = kernel.shape
    for _ in range(count):
        cy = int(rng.integers(0, size))
        cx = int(rng.integers(0, size))
        delta = float(rng.uniform(-0.18, 0.18))
        # Wrap-around stamp so texture stays tileable
        ys = (np.arange(cy - ry, cy + ry + 1) % size)[:, None]
        xs = (np.arange(cx - rx, cx + rx + 1) % size)[None, :]
        out[ys, xs] = np.clip(out[ys, xs] + delta * kernel, 0.0, 1.0)
    return out


def _mix_palette(t: np.ndarray, shadow: tuple, mid: tuple, highlight: tuple) -> np.ndarray:
    t = np.clip(t, 0.0, 1.0)[..., None]
    s = np.array(shadow, dtype=np.float32)[None, None, :]
    m = np.array(mid, dtype=np.float32)[None, None, :]
    h = np.array(highlight, dtype=np.float32)[None, None, :]
    low = s * (1.0 - t * 2.0) + m * (t * 2.0)
    high = m * (1.0 - (t - 0.5) * 2.0) + h * ((t - 0.5) * 2.0)
    return np.where(t < 0.5, low, high)


def _add_stone_courses(
    size: int,
    rows: int,
    cols: int,
    seed: int,
    mortar_width: float = 0.045,
) -> tuple[np.ndarray, np.ndarray]:
    """Returns (per_block_tint, mortar_mask) for handpainted ashlar masonry."""
    rng = np.random.default_rng(seed)
    y = np.linspace(0, rows, size, endpoint=False, dtype=np.float32)[:, None]
    x = np.linspace(0, cols, size, endpoint=False, dtype=np.float32)[None, :]

    # Slight painterly wobble on mortar lines
    wobble_y = (_fbm(size, ((8, 1.0), (24, 0.4)), seed + 11) - 0.5) * 0.18
    wobble_x = (_fbm(size, ((8, 1.0), (24, 0.4)), seed + 23) - 0.5) * 0.18

    row_f = y + wobble_y
    row_idx = np.floor(row_f).astype(np.int32) % rows
    stagger = (row_idx % 2) * 0.5
    col_f = x + stagger + wobble_x
    col_idx = np.floor(col_f).astype(np.int32) % cols

    block_rand = rng.uniform(-0.14, 0.14, size=(rows, cols)).astype(np.float32)
    per_block = block_rand[row_idx, col_idx]

    fy = row_f - np.floor(row_f)
    fx = col_f - np.floor(col_f)
    edge_y = np.minimum(fy, 1.0 - fy)
    edge_x = np.minimum(fx, 1.0 - fx)
    edge = np.minimum(edge_y * (cols / max(1, rows)), edge_x)
    mortar = np.clip(1.0 - edge / mortar_width, 0.0, 1.0) ** 1.4
    return per_block, mortar


def _pack_rgba_image(name: str, rgb: np.ndarray) -> bpy.types.Image:
    h, w, _ = rgb.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :3] = np.clip(rgb, 0.0, 1.0)
    img = bpy.data.images.new(name, width=w, height=h, alpha=True)
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def generate_painterly_images(size: int = 512) -> dict[str, bpy.types.Image]:
    """Creates and packs the suite of Chrono Cross-style handpainted textures."""
    images: dict[str, bpy.types.Image] = {}

    # 1. Courtyard & Promenade Flagstones (warm limestone + cool teal shadow crevices + moss)
    base = _fbm(size, ((6, 0.45), (14, 0.35), (32, 0.20)), seed=101)
    dabs = _brush_dabs(base, size, count=420, rx=16, ry=7, seed=102)
    blocks, mortar = _add_stone_courses(size, rows=4, cols=4, seed=103, mortar_width=0.055)
    moss = np.clip((_fbm(size, ((5, 0.6), (16, 0.4)), seed=104) - 0.56) * 2.6, 0.0, 1.0)
    rgb = _mix_palette(
        dabs + blocks,
        shadow=(0.14, 0.18, 0.22),    # cool twilight slate-teal shadow
        mid=(0.33, 0.31, 0.26),       # weathered warm limestone
        highlight=(0.50, 0.45, 0.35), # warm ochre brush highlight
    )
    rgb = rgb * (1.0 - 0.55 * mortar[..., None]) + np.array([0.07, 0.09, 0.12])[None, None, :] * (0.55 * mortar[..., None])
    moss_col = np.array([0.13, 0.26, 0.16], dtype=np.float32)[None, None, :]
    rgb = rgb * (1.0 - 0.48 * moss[..., None]) + moss_col * (0.48 * moss[..., None])
    images["flagstone"] = _pack_rgba_image("tex_flagstone", rgb)

    # 2. Retaining Wall Masonry (deep slate-umber with rain streaks & moss bleed)
    base = _fbm(size, ((5, 0.40), (16, 0.35), (36, 0.25)), seed=201)
    # Vertical rain-wash streaks
    streak = _fbm(size, ((18, 0.7), (48, 0.3)), seed=202)
    streak = np.mean(streak, axis=0, keepdims=True) * 0.45 + streak * 0.55
    dabs = _brush_dabs(base * 0.75 + streak * 0.25, size, count=380, rx=8, ry=18, seed=203)
    blocks, mortar = _add_stone_courses(size, rows=6, cols=4, seed=204, mortar_width=0.045)
    moss = np.clip((_fbm(size, ((6, 0.6), (18, 0.4)), seed=205) - 0.52) * 2.4, 0.0, 1.0)
    rgb = _mix_palette(
        dabs + blocks,
        shadow=(0.08, 0.11, 0.15),
        mid=(0.20, 0.20, 0.20),
        highlight=(0.34, 0.31, 0.26),
    )
    rgb = rgb * (1.0 - 0.62 * mortar[..., None]) + np.array([0.05, 0.07, 0.10])[None, None, :] * (0.62 * mortar[..., None])
    rgb = rgb * (1.0 - 0.55 * moss[..., None]) + np.array([0.11, 0.24, 0.15])[None, None, :] * (0.55 * moss[..., None])
    images["retaining"] = _pack_rgba_image("tex_retaining", rgb)

    # 3. Terracotta River Wall (hand-painted sienna/ochre sun-baked brick)
    base = _fbm(size, ((6, 0.45), (16, 0.35), (32, 0.20)), seed=301)
    dabs = _brush_dabs(base, size, count=450, rx=18, ry=8, seed=302)
    blocks, mortar = _add_stone_courses(size, rows=5, cols=3, seed=303, mortar_width=0.05)
    rgb = _mix_palette(
        dabs + blocks,
        shadow=(0.24, 0.13, 0.11),
        mid=(0.48, 0.26, 0.17),
        highlight=(0.66, 0.40, 0.25),
    )
    rgb = rgb * (1.0 - 0.60 * mortar[..., None]) + np.array([0.14, 0.09, 0.09])[None, None, :] * (0.60 * mortar[..., None])
    images["terracotta"] = _pack_rgba_image("tex_terracotta", rgb)

    # 4. High Temple Sandstone & Marble Trim (twilight gold-veined stone)
    base = _fbm(size, ((5, 0.5), (14, 0.3), (36, 0.2)), seed=401)
    dabs = _brush_dabs(base, size, count=360, rx=14, ry=10, seed=402)
    blocks, mortar = _add_stone_courses(size, rows=3, cols=3, seed=403, mortar_width=0.04)
    rgb = _mix_palette(
        dabs + blocks * 0.7,
        shadow=(0.16, 0.18, 0.24),
        mid=(0.36, 0.33, 0.28),
        highlight=(0.56, 0.50, 0.40),
    )
    rgb = rgb * (1.0 - 0.50 * mortar[..., None]) + np.array([0.09, 0.11, 0.16])[None, None, :] * (0.50 * mortar[..., None])
    images["temple"] = _pack_rgba_image("tex_temple", rgb)

    # 5. Garden Turf & Soil (painterly emerald, deep teal moss, and warm earth dabs)
    base = _fbm(size, ((6, 0.4), (16, 0.35), (40, 0.25)), seed=501)
    dabs = _brush_dabs(base, size, count=650, rx=10, ry=10, seed=502)
    rgb = _mix_palette(
        dabs,
        shadow=(0.06, 0.14, 0.11),
        mid=(0.14, 0.28, 0.15),
        highlight=(0.27, 0.43, 0.19),
    )
    images["turf"] = _pack_rgba_image("tex_turf", rgb)

    # 6. Lush Canopy & Vine Foliage (rich painted leaf clusters + subtle night-blossom flecks)
    base = _fbm(size, ((8, 0.4), (20, 0.35), (48, 0.25)), seed=601)
    dabs = _brush_dabs(base, size, count=850, rx=9, ry=6, seed=602)
    rgb = _mix_palette(
        dabs,
        shadow=(0.04, 0.13, 0.11),    # Chrono Cross deep teal-shadow leaves
        mid=(0.12, 0.31, 0.16),       # rich emerald foliage
        highlight=(0.29, 0.50, 0.22), # sunlit/moonlit chartreuse leaf tips
    )
    # Subtle pale-gold & lavender night-garden blossoms
    rng = np.random.default_rng(603)
    for _ in range(95):
        cy = int(rng.integers(0, size))
        cx = int(rng.integers(0, size))
        col = np.array([0.78, 0.70, 0.38]) if rng.random() < 0.65 else np.array([0.55, 0.52, 0.78])
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if dx * dx + dy * dy <= 4:
                    rgb[(cy + dy) % size, (cx + dx) % size] = col
    images["foliage"] = _pack_rgba_image("tex_foliage", rgb)

    # 7. Carved Basalt / Weathered Bronze Idol (dark mineral stone with teal-violet patina & bronze warmth)
    base = _fbm(size, ((6, 0.4), (18, 0.35), (44, 0.25)), seed=701)
    dabs = _brush_dabs(base, size, count=360, rx=7, ry=16, seed=702)
    rgb = _mix_palette(
        dabs,
        shadow=(0.04, 0.06, 0.08),
        mid=(0.13, 0.11, 0.10),
        highlight=(0.24, 0.20, 0.16),
    )
    images["idol"] = _pack_rgba_image("tex_idol", rgb)

    # 8. Lapis-Lazuli Glazed Babylonian Brickwork (Ishtar-Gate cobalt & ultramarine)
    base = _fbm(size, ((6, 0.45), (16, 0.35), (36, 0.20)), seed=801)
    dabs = _brush_dabs(base, size, count=420, rx=16, ry=7, seed=802)
    blocks, mortar = _add_stone_courses(size, rows=6, cols=4, seed=803, mortar_width=0.045)
    rgb = _mix_palette(
        dabs + blocks * 0.85,
        shadow=(0.04, 0.09, 0.24),    # deep midnight cobalt
        mid=(0.09, 0.20, 0.46),       # rich glazed lapis blue
        highlight=(0.19, 0.36, 0.66), # wet cerulean glaze highlight
    )
    rgb = rgb * (1.0 - 0.58 * mortar[..., None]) + np.array([0.04, 0.06, 0.14])[None, None, :] * (0.58 * mortar[..., None])
    images["lapis"] = _pack_rgba_image("tex_lapis", rgb)

    return images

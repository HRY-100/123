#!/usr/bin/env python3
"""Textures procédurales PBR de CITÉ (couleur, relief, rugosité), répétables sans raccord.

Écrit res://textures/<matériau>/albedo.jpg, normal.jpg, rough.jpg : les dossiers que le jeu lit
déjà (bench_scene.gd _tex()). Aucune photo ni téléchargement : tout est calculé ici.
Usage : python3 outils/gen_textures.py [taille]   (1024 par défaut)
Dépendances : numpy, Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image

S = int(sys.argv[1]) if len(sys.argv) > 1 else 1024
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")


# --- Bruits répétables ----------------------------------------------------------------

def value_noise(size, cells, seed):
    """Bruit de valeur périodique (cells × cells mailles sur la texture), lissé en quintique."""
    rng = np.random.default_rng(seed)
    lat = rng.random((cells, cells))
    coords = np.arange(size) * cells / size
    i0 = np.floor(coords).astype(int)
    f = coords - i0
    f = f * f * f * (f * (f * 6 - 15) + 10)
    i1 = (i0 + 1) % cells
    a = lat[np.ix_(i0, i0)]
    b = lat[np.ix_(i0, i1)]
    c = lat[np.ix_(i1, i0)]
    d = lat[np.ix_(i1, i1)]
    fx = f[None, :]
    fy = f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(size, cells, octaves, seed, gain=0.5):
    out = np.zeros((size, size))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = cells * (2 ** o)
        if c > size // 2:
            break
        out += value_noise(size, c, seed + o * 101) * amp
        tot += amp
        amp *= gain
    return out / tot


def ridged(size, cells, octaves, seed):
    """Lignes fines (fissures, veines) : creux du bruit."""
    n = fbm(size, cells, octaves, seed)
    return 1.0 - np.abs(n * 2.0 - 1.0)


def blur(a, r=1):
    out = a.copy()
    for _ in range(r):
        out = (out + np.roll(out, 1, 0) + np.roll(out, -1, 0) + np.roll(out, 1, 1) + np.roll(out, -1, 1)) / 5.0
    return out


def norm01(a):
    lo, hi = a.min(), a.max()
    return (a - lo) / (hi - lo + 1e-9)


def cells_id(size, nx, ny, offset_rows=0.0):
    """Indices de briques/dalles : (colonne, rangée, u local, v local) avec décalage d'une rangée sur deux."""
    y = (np.arange(size) + 0.5) / size * ny
    row = np.floor(y).astype(int)
    v = y - row
    x = (np.arange(size) + 0.5) / size * nx
    X = np.broadcast_to(x[None, :], (size, size)).copy()
    X += (row[:, None] % 2) * offset_rows
    col = np.floor(X).astype(int) % nx
    u = X - np.floor(X)
    return col, np.broadcast_to(row[:, None], (size, size)), u, np.broadcast_to(v[:, None], (size, size))


def hash2(a, b, seed):
    h = (a * 374761393 + b * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    return (h & 0xFFFF) / 65535.0


# --- Sorties ---------------------------------------------------------------------------

def normal_from_height(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength * S / 1024.0 * 8.0
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength * S / 1024.0 * 8.0
    n = np.stack([-dx, dy, np.ones_like(h)], -1)   # convention OpenGL (Y+), celle de Godot
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def save(folder, albedo, height, rough, strength=1.0):
    d = os.path.join(ROOT, folder)
    os.makedirs(d, exist_ok=True)
    a = np.clip(albedo, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8), "RGB").save(os.path.join(d, "albedo.jpg"), quality=92)
    n = normal_from_height(height, strength)
    Image.fromarray((np.clip(n, 0, 1) * 255).astype(np.uint8), "RGB").save(os.path.join(d, "normal.jpg"), quality=95)
    r = np.clip(np.broadcast_to(rough, height.shape), 0, 1)
    Image.fromarray((r * 255).astype(np.uint8), "L").save(os.path.join(d, "rough.jpg"), quality=92)
    print("  ", folder)


def mix(c1, c2, t):
    t = t[..., None]
    return np.array(c1)[None, None, :] * (1 - t) + np.array(c2)[None, None, :] * t


# --- Matériaux -------------------------------------------------------------------------

def facade():
    """Enduit lisse de façade, joints de dilatation, patine discrète (couvre 3 m)."""
    g = fbm(S, 8, 6, 11)
    fine = fbm(S, 64, 3, 12)
    stain = blur(fbm(S, 4, 4, 13), 3)
    h = g * 0.3 + fine * 0.25
    col = mix([0.80, 0.78, 0.74], [0.90, 0.88, 0.84], g)
    col *= (0.92 + 0.1 * fine)[..., None]
    col *= (1.0 - 0.12 * np.clip(stain - 0.55, 0, 1) * 3)[..., None]
    # Joints de panneaux tous les 1,5 m (2 par texture), creusés.
    x = np.arange(S) / S * 2.0
    jx = np.abs(x - np.round(x)) < 0.004
    joint = np.zeros((S, S), bool)
    joint[:, jx] = True
    joint[jx, :] = True
    h[joint] -= 0.6
    col[joint] *= 0.72
    rough = 0.82 + 0.1 * fine
    save("facade", col, h, rough, 1.2)


def bricks():
    """Briques 16 × 48 rangs (≈ 25 × 8 cm), joints creusés, teintes et éclats par brique."""
    nx, ny = 16, 48
    col_i, row_i, u, v = cells_id(S, nx, ny, 0.5)
    rnd = hash2(col_i + 3, row_i, 7)
    rnd2 = hash2(col_i, row_i + 11, 9)
    mort_u = 0.035 * nx / 16 * 4
    mort_v = 0.09
    edge = np.minimum(np.minimum(u, 1 - u) / mort_u, np.minimum(v, 1 - v) / mort_v)
    brick = np.clip(edge, 0, 1)
    bevel = np.clip(edge * 1.5, 0, 1) ** 0.5
    fine = fbm(S, 128, 3, 21)
    pits = (fbm(S, 96, 2, 22) > 0.72).astype(float)
    base = np.stack([0.55 + 0.18 * rnd, 0.27 + 0.08 * rnd, 0.18 + 0.05 * rnd2], -1)
    burnt = (rnd2 > 0.82)[..., None]
    base = np.where(burnt, base * 0.62, base)
    base *= (0.88 + 0.2 * fine)[..., None]
    base *= (1 - 0.25 * pits)[..., None]
    mortar = mix([0.62, 0.6, 0.56], [0.72, 0.7, 0.66], fine)
    col = mortar * (1 - brick[..., None]) + base * brick[..., None]
    soot = blur(fbm(S, 3, 4, 23), 4)
    col *= (1.0 - 0.18 * soot)[..., None]
    h = bevel * 0.8 + fine * 0.12 - pits * 0.15
    rough = 0.9 - 0.05 * brick + 0.05 * fine
    save("facade_brick", col, h, rough, 2.0)


def plaster():
    """Crépi taloché : grain, coups de truelle, auréoles."""
    grain = fbm(S, 160, 2, 31)
    trowel = fbm(S, 12, 5, 32)
    swirl = ridged(S, 6, 4, 33)
    h = grain * 0.5 + trowel * 0.35 + swirl * 0.15
    col = mix([0.86, 0.82, 0.74], [0.95, 0.92, 0.85], trowel)
    col *= (0.9 + 0.12 * grain)[..., None]
    damp = blur(fbm(S, 3, 4, 34), 4)
    col *= (1 - 0.1 * np.clip(damp - 0.5, 0, 1) * 3)[..., None]
    rough = 0.9 + 0.08 * grain
    save("facade_plaster", col, h, rough, 1.6)


def roof_tiles():
    """Tuiles canal en terre cuite (10 rangs × 8), mousse et salissures (couvre 2,5 m)."""
    nx, ny = 8, 10
    col_i, row_i, u, v = cells_id(S, nx, ny, 0.5)
    rnd = hash2(col_i, row_i, 41)
    curve = np.sin(u * np.pi) ** 0.7
    overlap = np.clip(1.0 - v * 1.15, 0, 1)       # chaque tuile recouvre la suivante
    shadow = np.clip((v - 0.82) / 0.18, 0, 1)
    h = curve * 0.7 + overlap * 0.5 - shadow * 0.6
    fine = fbm(S, 128, 3, 42)
    base = np.stack([0.62 + 0.12 * rnd, 0.30 + 0.07 * rnd, 0.20 + 0.04 * rnd], -1)
    base *= (0.85 + 0.15 * curve)[..., None] * (0.9 + 0.15 * fine)[..., None]
    base *= (1 - 0.45 * shadow)[..., None]
    moss = np.clip((blur(fbm(S, 5, 4, 43), 2) - 0.62) * 4, 0, 1) * (1 - curve * 0.5)
    base = base * (1 - moss[..., None] * 0.7) + np.array([0.28, 0.33, 0.16]) * moss[..., None] * 0.7
    dirt = blur(fbm(S, 3, 3, 44), 3)
    base *= (1 - 0.2 * dirt)[..., None]
    rough = 0.75 + 0.15 * fine + 0.1 * moss
    save("roof_tile", base, h, rough, 2.2)


def asphalt():
    """Enrobé : granulats, usure, fissures, rapiéçages (couvre 20 m)."""
    agg = fbm(S, 256, 2, 51)
    stones = (fbm(S, 200, 2, 52) > 0.66).astype(float)
    wear = blur(fbm(S, 4, 5, 53), 2)
    cracks = (ridged(S, 5, 5, 54) > 0.992).astype(float) * (fbm(S, 3, 3, 55) > 0.5)
    patch_mask = (blur(fbm(S, 3, 3, 56), 3) > 0.66).astype(float)
    v = 0.15 + 0.07 * agg + 0.08 * stones + 0.05 * wear
    v = v * (1 - 0.35 * patch_mask) + 0.03 * patch_mask
    v *= (1 - 0.55 * cracks)
    col = np.stack([v, v * 1.0, v * 1.03], -1)
    h = agg * 0.4 + stones * 0.4 - cracks * 0.8
    rough = 0.82 + 0.1 * agg - 0.15 * wear * (1 - patch_mask)
    save("road", col, h, rough, 1.4)


def sidewalk():
    """Dalles de béton de 50 cm (4 × 4), joints, éclats, taches (couvre 2 m)."""
    n = 4
    col_i, row_i, u, v = cells_id(S, n, n, 0.0)
    rnd = hash2(col_i, row_i, 61)
    edge = np.clip(np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)) / 0.012, 0, 1)
    bevel = np.clip(edge * 2, 0, 1) ** 0.5
    fine = fbm(S, 160, 3, 62)
    spots = (fbm(S, 40, 3, 63) > 0.7).astype(float)
    g = 0.58 + 0.07 * rnd + 0.08 * fine - 0.08 * spots
    col = np.stack([g, g * 0.985, g * 0.95], -1)
    col *= (0.6 + 0.4 * bevel)[..., None]
    gum = (fbm(S, 220, 1, 64) > 0.93).astype(float)
    col *= (1 - 0.25 * gum)[..., None]
    h = bevel * 0.7 + fine * 0.2
    rough = 0.88 + 0.08 * fine
    save("sidewalk", col, h, rough, 1.6)


def grass():
    blades = fbm(S, 256, 2, 71)
    clumps = fbm(S, 16, 5, 72)
    dry = blur(fbm(S, 4, 4, 73), 2)
    col = mix([0.16, 0.26, 0.09], [0.32, 0.44, 0.16], clumps * 0.6 + blades * 0.4)
    col = col * (1 - dry[..., None] * 0.35) + np.array([0.48, 0.44, 0.24]) * dry[..., None] * 0.35
    soil = (fbm(S, 64, 3, 74) > 0.74).astype(float)
    col = col * (1 - soil[..., None] * 0.6) + np.array([0.26, 0.2, 0.13]) * soil[..., None] * 0.6
    h = blades * 0.6 + clumps * 0.4 - soil * 0.3
    save("terrain/grass", col, h, 0.9 + 0.08 * blades, 1.4)


def rock():
    strata_n = fbm(S, 4, 4, 81)
    y = np.arange(S)[:, None] / S
    strata = 0.5 + 0.5 * np.sin((y * 5 + strata_n * 1.2) * 2 * np.pi)
    blocks = fbm(S, 6, 2, 85)
    facets = np.floor(blocks * 7) / 7.0          # pans de roche cassée
    cracks = (ridged(S, 6, 5, 82) > 0.988).astype(float)
    grain = fbm(S, 128, 3, 83)
    lich = (blur(fbm(S, 12, 4, 84), 1) > 0.7).astype(float)
    v = 0.36 + 0.04 * strata + 0.1 * grain + 0.1 * facets
    col = np.stack([v * 1.02, v, v * 0.95], -1)
    col = col * (1 - lich[..., None] * 0.4) + np.array([0.55, 0.55, 0.42]) * lich[..., None] * 0.4
    col *= (1 - 0.5 * cracks)[..., None]
    h = strata * 0.15 + facets * 0.6 + grain * 0.35 - cracks * 0.9
    save("terrain/rock", col, h, 0.85 + 0.1 * grain, 1.6)


def sand():
    grains = fbm(S, 300, 1, 91)
    x = np.arange(S)[None, :] / S
    rip_n = fbm(S, 6, 4, 92)
    ripples = 0.5 + 0.5 * np.sin((x * 22 + rip_n * 3) * 2 * np.pi)
    col = mix([0.62, 0.55, 0.40], [0.78, 0.71, 0.54], grains * 0.5 + ripples * 0.3 + rip_n * 0.2)
    shells = (fbm(S, 180, 1, 93) > 0.85).astype(float)
    col = col * (1 - shells[..., None] * 0.3) + 0.92 * shells[..., None] * 0.3
    h = ripples * 0.5 + grains * 0.4
    save("terrain/sand", col, h, 0.92 + 0.05 * grains, 1.2)


def snow():
    soft = fbm(S, 8, 5, 101)
    sparkle = fbm(S, 256, 1, 102)
    col = mix([0.78, 0.83, 0.92], [0.97, 0.98, 1.0], soft * 0.8 + sparkle * 0.2)
    h = soft
    save("terrain/snow", col, h, 0.55 + 0.25 * soft - 0.2 * (sparkle > 0.8), 0.8)


def dirt():
    base = fbm(S, 24, 5, 111)
    pebbles = (fbm(S, 120, 2, 112) > 0.7).astype(float)
    col = mix([0.27, 0.21, 0.14], [0.42, 0.34, 0.24], base)
    col = col * (1 - pebbles[..., None] * 0.5) + np.array([0.55, 0.52, 0.48]) * pebbles[..., None] * 0.5
    h = base * 0.5 + pebbles * 0.6
    save("terrain/dirt", col, h, 0.93, 1.8)


def slate():
    """Ardoises rectangulaires (12 rangs × 6), bords éclatés, teintes bleu-gris (couvre 2,5 m)."""
    nx, ny = 6, 12
    col_i, row_i, u, v = cells_id(S, nx, ny, 0.5)
    rnd = hash2(col_i, row_i, 121)
    chip = fbm(S, 64, 3, 122)
    edge_u = np.minimum(u, 1 - u) / 0.03
    over = np.clip(1.0 - v * 1.1, 0, 1)
    gap = np.clip(np.minimum(edge_u, (1 - v) / 0.06 + chip * 0.5), 0, 1)
    h = over * 0.6 + gap * 0.4 + chip * 0.1
    g = 0.2 + 0.07 * rnd + 0.05 * chip
    col = np.stack([g * 0.95, g * 1.0, g * 1.12], -1)
    col *= (0.55 + 0.45 * gap)[..., None]
    lich = (blur(fbm(S, 8, 4, 123), 1) > 0.72).astype(float)
    col = col * (1 - lich[..., None] * 0.35) + np.array([0.5, 0.52, 0.4]) * lich[..., None] * 0.35
    rough = 0.55 + 0.2 * chip + 0.2 * lich
    save("roof_slate", col, h, rough, 2.0)


def concrete():
    """Béton brut de décoffrage : banches, trous de tiges, nids de cailloux (couvre 3 m)."""
    g = fbm(S, 10, 6, 131)
    pores = (fbm(S, 220, 1, 132) > 0.8).astype(float)
    y = np.arange(S)[:, None] / S
    x = np.arange(S)[None, :] / S
    seams = ((np.abs(y * 4 - np.round(y * 4)) < 0.003) | (np.abs(x * 2 - np.round(x * 2)) < 0.002)).astype(float)
    holes = np.zeros((S, S))
    for cx in (0.125, 0.375, 0.625, 0.875):
        for cy in (0.125, 0.375, 0.625, 0.875):
            yy, xx = np.ogrid[:S, :S]
            holes += ((xx / S - cx) ** 2 + (yy / S - cy) ** 2 < (0.006) ** 2)
    v = 0.55 + 0.12 * g - 0.08 * pores
    col = np.stack([v, v * 0.99, v * 0.96], -1)
    col *= (1 - 0.25 * seams - 0.4 * holes)[..., None]
    streak = blur(fbm(S, 3, 3, 133), 3) * (0.6 + 0.4 * fbm(S, 40, 2, 134))
    col *= (1 - 0.12 * streak)[..., None]
    h = g * 0.4 - pores * 0.3 - seams * 0.5 - holes * 0.8
    save("concrete", col, h, 0.85 + 0.1 * g, 1.4)


def stone():
    """Pierre de taille calcaire en assises réglées (6 × 8), joints fins (couvre 3 m)."""
    nx, ny = 4, 8
    col_i, row_i, u, v = cells_id(S, nx, ny, 0.5)
    rnd = hash2(col_i, row_i, 141)
    edge = np.clip(np.minimum(np.minimum(u, 1 - u) / 0.02, np.minimum(v, 1 - v) / 0.04), 0, 1)
    fine = fbm(S, 96, 4, 142)
    fossils = (fbm(S, 160, 1, 143) > 0.82).astype(float)
    g = 0.72 + 0.06 * rnd + 0.07 * fine
    col = np.stack([g, g * 0.95, g * 0.84], -1)
    col *= (0.65 + 0.35 * edge)[..., None]
    col *= (1 - 0.08 * fossils)[..., None]
    soot = blur(fbm(S, 3, 3, 144), 3)
    col *= (1 - 0.15 * soot)[..., None]
    h = edge ** 0.4 * 0.7 + fine * 0.25
    save("stone", col, h, 0.88 + 0.06 * fine, 1.6)


def paving():
    """Pavés de granit en rangées (10 × 20), joints sableux (couvre 2 m)."""
    nx, ny = 10, 20
    col_i, row_i, u, v = cells_id(S, nx, ny, 0.5)
    rnd = hash2(col_i, row_i, 151)
    rnd2 = hash2(col_i + 5, row_i, 152)
    dome = np.clip(np.minimum(np.minimum(u, 1 - u) / 0.12, np.minimum(v, 1 - v) / 0.2), 0, 1)
    grain = fbm(S, 300, 1, 153)
    g = 0.42 + 0.14 * rnd + 0.06 * grain
    col = np.stack([g * (1.0 + 0.05 * rnd2), g, g * (0.95 + 0.06 * rnd2)], -1)
    joint = mix([0.45, 0.42, 0.36], [0.5, 0.47, 0.4], grain)
    m = (dome > 0.15)[..., None]
    col = np.where(m, col * (0.75 + 0.25 * dome[..., None]), joint * 0.8)
    h = dome ** 0.5 * 0.8 + grain * 0.1
    save("paving", col, h, np.where(dome > 0.15, 0.7, 0.95), 2.0)


def wood():
    """Planches de bois patiné (6 lames), veinage, nœuds (couvre 2 m)."""
    n = 6
    y = (np.arange(S) + 0.5) / S * n
    row = np.floor(y).astype(int)
    v = y - row
    rnd = np.array([hash2(r, 0, 161) for r in range(n)])[row][:, None]
    x = np.arange(S)[None, :] / S
    warp = fbm(S, 8, 4, 162)
    grain = 0.5 + 0.5 * np.sin((x * 3 + warp * 2.0 + rnd * 10) * 2 * np.pi * 12 * 0 + (v[:, None] * 30 + warp * 6) * np.pi)
    gap = (np.minimum(v, 1 - v) < 0.03)[:, None] * np.ones((1, S))
    col = mix([0.36, 0.22, 0.12], [0.55, 0.37, 0.22], grain * 0.6 + rnd * 0.4)
    col *= (1 - 0.7 * gap)[..., None]
    weather = fbm(S, 20, 3, 163)
    col = col * (1 - weather[..., None] * 0.25) + np.array([0.5, 0.48, 0.44]) * weather[..., None] * 0.25
    h = grain * 0.3 - gap * 0.8 + weather * 0.1
    save("wood", col, h, 0.75 + 0.15 * weather, 1.4)


def roof_flat():
    """Toit-terrasse : gravillons, flaques séchées, relevés d'étanchéité (couvre 6 m)."""
    grav = fbm(S, 320, 1, 171)
    big = fbm(S, 6, 4, 172)
    puddle = (blur(fbm(S, 5, 4, 173), 2) > 0.66).astype(float)
    v = 0.4 + 0.12 * grav + 0.06 * big - 0.08 * puddle
    col = np.stack([v, v * 0.98, v * 0.94], -1)
    h = grav * 0.6 + big * 0.2 - puddle * 0.3
    save("roof_flat", col, h, 0.92 - 0.35 * puddle, 1.2)


if __name__ == "__main__":
    print("Textures %d × %d dans %s" % (S, S, os.path.normpath(ROOT)))
    for f in (facade, bricks, plaster, roof_tiles, asphalt, sidewalk, grass, rock, sand, snow, dirt, slate, concrete, stone, paving, wood, roof_flat):
        f()

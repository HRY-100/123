"""Images des planètes et des lunes du système solaire pour bench/planete/planete.gd.

    python textures_planetes.py dossier_npy dossier_celestia dossier_sortie [nom …]

dossier_npy : sortie de cartes_usgs.py (USGS / NASA, domaine public).
dossier_celestia : jupiter.jpg, saturne.jpg (CC BY 3.0), neptune.jpg, titan_brume.jpg (CC BY 4.0),
prises dans CelestiaProject/CelestiaContent ; crédits dans textures/planete/CREDITS.md.
Vénus (nuages), Uranus et les anneaux de Saturne sont calculés ici.
<nom>.jpg : couleurs ; <nom>_relief.jpg : pentes du vrai relief, accentuées (est, nord).
"""
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

npy, cel, sortie = sys.argv[1:4]
voulus = sys.argv[4:]
L, H = 4096, 2048
lat = (0.5 - (np.arange(H) + 0.5) / H) * np.pi
rng = np.random.default_rng(12)
veut = lambda n: not voulus or n in voulus


def lire(n):
    return np.load(f"{npy}/{n}.npy")


def flou(a, s):
    return gaussian_filter(a, (s, s) + (0,) * (a.ndim - 2), mode=("nearest", "wrap") + ("nearest",) * (a.ndim - 2))


def boucher(a, s=24):
    """Trous : moyenne des voisins, puis moyenne de la carte."""
    ok = np.isfinite(a[..., :1]).astype(np.float32)
    v = np.nan_to_num(a) * ok
    moy = v.sum((0, 1)) / ok.sum()
    w = flou(ok, s)
    f = (flou(v, s) + moy * 0.02) / (w + 0.02)
    return v * ok + f * (1 - ok)


def niveaux(a, b, h, g=1.0):
    return np.clip((a - b) / (h - b), 0, 1) ** g


def ecrire(nom, v, taille=(L, H), q=90):
    im = Image.fromarray((np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8))
    im = im if im.size == taille else im.resize(taille, Image.LANCZOS)
    im.save(f"{sortie}/{nom}.jpg", quality=q, subsampling=0)
    print(nom, im.size, "moyenne", np.asarray(im).mean((0, 1)).round())


def relief(nom, rayon, force):
    z = boucher(lire(nom + "_relief"), 40)[..., 0]
    z = gaussian_filter(z, 0.7, mode=("nearest", "wrap"))
    pas = np.pi * rayon / H
    dx = (np.roll(z, -1, 1) - np.roll(z, 1, 1)) / (2 * pas * np.maximum(np.cos(lat), 0.08)[:, None])
    dy = -np.gradient(z, axis=0) / pas
    n = np.stack([-dx * force, -dy * force, np.ones_like(z)], -1)
    pole = np.clip((np.abs(lat) - 1.45) / 0.1, 0, 1)[:, None]
    n[..., :2] *= (1 - pole)[..., None]
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(f"{sortie}/{nom}_relief.jpg", quality=93, subsampling=0)
    print(nom + "_relief, pente moyenne", np.hypot(n[..., 0], n[..., 1]).mean().round(3))


def bruit(h, l, sy, sx):
    b = gaussian_filter(rng.standard_normal((h, l)), (sy, sx), mode=("nearest", "wrap"))
    return b / b.std()


teinte = lambda g, sombre, clair: np.array(sombre) * (1 - g[..., None]) + np.array(clair) * g[..., None]

# Lune : gris, mers légèrement brunes.
if veut("lune"):
    a = boucher(lire("lune"))[..., 0]
    p = np.percentile(a[300:1748], [0.5, 99.7])
    ecrire("lune", teinte(niveaux(a, p[0], p[1], 0.85), (0.20, 0.195, 0.19), (0.86, 0.85, 0.84)))
    relief("lune", 1737400, 1.6)

# Mars : la mosaïque Viking est sombre.
if veut("mars"):
    a = lire("mars") / 255.0
    g = a.mean(-1, keepdims=True)
    c = np.clip(a * np.array([1.50, 1.42, 1.25]), 0, 1) ** np.array([0.88, 1.08, 1.18])
    glace = niveaux(g, 0.45, 0.7)
    ecrire("mars", c * (1 - glace) + glace * np.array([0.93, 0.90, 0.87]))
    relief("mars", 3396190, 8.0)

# Mercure : clartés de la carte en couleurs accentuées, teinte gris-bleu.
if veut("mercure"):
    e = boucher(lire("mercure_couleur")) / 255.0
    m = flou(boucher(lire("mercure")), 1.0)[..., 0] / 255.0
    lum = 0.65 * e.mean(-1) + 0.35 * niveaux(m, 0.1, 0.75)
    c = teinte(niveaux(lum, 0.14, 0.88, 1.25), (0.17, 0.17, 0.23), (0.93, 0.92, 0.95))
    c *= 1 + 0.10 * (e - e.mean(-1, keepdims=True))
    ecrire("mercure", c)
    relief("mercure", 2439400, 4.0)

# Pluton : gris de New Horizons, couleurs approchées ; sud jamais photographié (inventé).
if veut("pluton"):
    a = boucher(lire("pluton"), 60)[..., 0]
    trou = flou((~np.isfinite(lire("pluton"))).astype(np.float32), 30)[..., 0]
    a = a + trou * (bruit(H, L, 14, 22) * 9 + bruit(H, L, 60, 90) * 12)
    ecrire("pluton", teinte(niveaux(a, 0, 215, 0.8), (0.24, 0.13, 0.09), (0.96, 0.90, 0.82)))
    relief("pluton", 1188300, 1.8)

# Lunes : mosaïques en couleurs, ou grises et teintées.
if veut("io"):
    a = boucher(lire("io")) / 255.0
    ecrire("io", np.clip(a * 1.05, 0, 1))
if veut("europe"):
    a = boucher(lire("europe"))[..., 0]
    p = np.percentile(a, [0.5, 99.5])
    ecrire("europe", teinte(niveaux(a, *p, 0.75), (0.45, 0.31, 0.22), (0.95, 0.93, 0.89)))
if veut("ganymede"):
    a = boucher(lire("ganymede")) / 255.0
    a = 0.35 * a + 0.65 * a.mean(-1, keepdims=True) * np.array([1.03, 1.0, 0.95])
    ecrire("ganymede", np.clip(a * 1.15, 0, 1))
if veut("callisto"):
    a = boucher(lire("callisto"))[..., 0]
    p = np.percentile(a, [0.5, 99.7])
    ecrire("callisto", teinte(niveaux(a, *p, 0.7), (0.20, 0.17, 0.15), (0.86, 0.80, 0.72)))
if veut("triton"):
    a = np.nanmax(lire("triton"), -1, keepdims=True)
    a = boucher(np.where(a < 25, np.nan, a), 50)[..., 0]
    ecrire("triton", teinte(niveaux(a, 40, 250), (0.42, 0.36, 0.35), (0.97, 0.91, 0.87)))
# Titan : la brume cache presque le sol ; le sol infrarouge de Cassini reste un peu visible.
if veut("titan"):
    b = np.asarray(Image.open(f"{cel}/titan_brume.jpg").convert("RGB").resize((L, H)), np.float32) / 255.0
    a = flou(boucher(lire("titan")), 7.0)[..., 0] / 255.0
    ecrire("titan", b * np.array([1.12, 0.98, 0.72]) * (0.86 + 0.20 * a)[..., None], (2048, 1024))

# Géantes.
for n, t in (("jupiter", (L, H)), ("saturne", (2048, 1024)), ("neptune", (2048, 1024))):
    if not veut(n):
        continue
    a = np.asarray(Image.open(f"{cel}/{n}.jpg").convert("RGB"), np.float32) / 255.0
    if n == "jupiter":
        a = np.clip(a, 0, 1) ** np.array([1.35, 1.6, 1.9])      # bandes plus marquées
    if n == "saturne":
        a = a ** np.array([1.15, 1.35, 1.6])
    if n == "neptune":
        a = a ** np.array([1.9, 1.25, 0.85])
    ecrire(n, a, t, 93)
h, l = 1024, 2048
if veut("uranus"):
    y = np.linspace(1, -1, h)[:, None]
    pole = np.clip((np.sin(y * np.pi / 2) - 0.45) / 0.45, 0, 1)
    a = 0.5 + 0.03 * bruit(h, l, 9, 400) + 0.32 * pole
    ecrire("uranus", teinte(np.clip(a, 0, 1), (0.42, 0.66, 0.74), (0.80, 0.93, 0.94)), (l, h), 95)

# Nuages de Vénus : filets étirés d'est en ouest, courbés en V couché comme en ultraviolet.
if veut("venus"):
    yy, xx = np.mgrid[0:h, 0:l].astype(np.float32)
    f = 0.8 * bruit(h, l, 26, 150) + 0.55 * bruit(h, l, 9, 70) + 0.35 * bruit(h, l, 4, 36) + 0.16 * bruit(h, l, 2, 14)
    d1, d2 = bruit(h, l, 45, 90), bruit(h, l, 14, 40)
    lat1 = np.abs(yy / h - 0.5) * 2
    f = map_coordinates(f, [yy + 16 * d1 + 5 * d2, xx + 420 * lat1 ** 1.6 + 26 * d2], order=1, mode="grid-wrap")
    bande = np.exp(-((yy / h - 0.42) / 0.17) ** 2)
    v = 0.60 + 0.11 * f - 0.38 * bande
    v = np.clip(v + (0.75 - v) * np.clip((lat1 - 0.72) / 0.2, 0, 1), 0, 1)
    ecrire("venus", teinte(v, (0.66, 0.36, 0.10), (0.95, 0.87, 0.74)), (l, h), 95)

# Anneaux de Saturne : profil d'opacité entre 74 500 et 136 800 km (rayons réels des bords).
if veut("anneaux"):
    r = np.linspace(74500, 136800, 2048)
    g1 = gaussian_filter(rng.standard_normal(2048), 1.5)
    g2 = gaussian_filter(rng.standard_normal(2048), 12)
    g1, g2 = g1 / g1.std(), g2 / g2.std()
    o = np.zeros(2048)
    for r0, r1, op, dv in ((74500, 92000, 0.16, 0.05), (92000, 117580, 0.88, 0.09), (117580, 122170, 0.10, 0.04), (122170, 136775, 0.62, 0.04)):
        k = (r >= r0) & (r < r1)
        o[k] = (op + dv * (0.6 * g1 + 0.8 * g2))[k]
    o[(r > 92000) & (r < 99000)] *= 0.8
    o[np.abs(r - 133589) < 160] = 0.02                             # division d'Encke
    o = np.clip(gaussian_filter(o, 0.8), 0, 1)
    cl = np.clip(0.55 + 0.45 * o + 0.05 * g2, 0, 1)
    im = np.concatenate([cl[:, None] * np.array([0.93, 0.85, 0.71]), o[:, None]], 1)
    Image.fromarray((np.repeat(im[None], 4, 0) * 255).astype(np.uint8), "RGBA").save(f"{sortie}/saturne_anneaux.png")

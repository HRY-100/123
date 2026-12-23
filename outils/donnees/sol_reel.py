"""Sol réel des corps du système solaire : bench/planete/sol/<nom>.bin.

    python sol_reel.py dossier_npy dossier_tuiles textures/planete bench/planete/sol [nom …]

dossier_npy : sorties de cartes_usgs.py (reliefs et couleurs USGS / NASA, domaine public).
dossier_tuiles : Terre, « Terrain Tiles » niveau 4 (format terrarium), 4_<x>_<y>.png, de
https://s3.amazonaws.com/elevation-tiles-prod/ (voir textures/planete/CREDITS.md).
Sortie (zlib) : 4 entiers 32 bits [a un relief, altitude max m, luminance médiane 0-255, 0],
puis, s'il y a un relief, altitudes 2048 x 1024 (int16, m du jeu) et rugosité 2048 x 1024 (0-255),
puis couleurs 1024 x 512 (sRGB). Nord en haut, longitude 0 au centre.
"""
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, uniform_filter

npy, tuiles, tex, dest = sys.argv[1:5]
W, H = 2048, 1024
BORDS = ("nearest", "wrap")
# Échelle verticale : petites planètes, relief réduit pour rester jouable [PI].
# nom : (graine relative, mètres du jeu par unité du fichier)
RELIEF = {"terre": 0.40, "lune": 0.045, "mars": 0.10, "mercure": 0.15, "venus": 0.20, "pluton": 0.12}
NOMS = ["terre", "mercure", "venus", "lune", "mars", "io", "europe", "ganymede", "callisto", "titan", "triton", "pluton"]


def boucher(a):
    """Cases sans donnée : valeur la plus proche, adoucie loin des données."""
    v = np.isnan(a)
    if not v.any():
        return a
    d, (j, i) = distance_transform_edt(v, return_indices=True)
    r = a[j, i]
    f = gaussian_filter(r, 25, mode=BORDS)
    k = np.clip(d / 40, 0, 1)
    return np.where(v, r * (1 - k) + f * k, a)


def terre():
    """Mosaïque Mercator des tuiles, reprojetée en longitude / latitude."""
    m = np.zeros((4096, 4096), np.float32)
    for x in range(16):
        for y in range(16):
            t = np.asarray(Image.open(f"{tuiles}/4_{x}_{y}.png").convert("RGB"), np.float32)
            m[y * 256:y * 256 + 256, x * 256:x * 256 + 256] = t[..., 0] * 256 + t[..., 1] + t[..., 2] / 256 - 32768
    lat = np.radians(90 - (np.arange(2 * H) + 0.5) / (2 * H) * 180)
    y = (1 - np.arcsinh(np.tan(np.clip(lat, -1.4844, 1.4844))) / np.pi) / 2 * 4096 - 0.5
    x = np.arange(4096, dtype=np.float32)
    return map_coordinates(m, np.meshgrid(y, x, indexing="ij"), order=1, mode="nearest")


def moitie(a):
    return a.reshape(H, 2, W, 2).mean((1, 3))


def faire(nom):
    sortie = b""
    maxi = 0
    if nom in RELIEF:
        a = terre() if nom == "terre" else boucher(np.load(f"{npy}/{nom}_relief.npy")[..., 0])
        a = gaussian_filter(moitie(a.astype(np.float64)), 0.6, mode=BORDS)
        h = np.maximum(a, 0) if nom == "terre" else a
        moy = uniform_filter(h, 5, mode=BORDS)
        r = np.sqrt(np.maximum(uniform_filter(h * h, 5, mode=BORDS) - moy * moy, 0))
        if nom == "terre":
            r = np.clip((r - 50) / 450, 0, 1)            # écart-type en mètres réels
        else:
            q = np.quantile(r[H // 6:-H // 6], [0.45, 0.97])
            r = np.clip((r - q[0]) / (q[1] - q[0]), 0, 1)
            a = a - a.min()
        r = gaussian_filter(r, 1.0, mode=BORDS)
        a = a * RELIEF[nom] + (0 if nom == "terre" else 12)
        maxi = int(a.max()) + 1
        sortie = np.round(a).astype("<i2").tobytes() + np.round(r * 255).astype(np.uint8).tobytes()
    if nom == "venus":
        c = np.load(f"{npy}/venus_sol.npy")
        c = np.nan_to_num(c, nan=float(np.nanmean(c))) * np.array([0.92, 0.92, 0.92])
    elif nom == "titan":
        g = boucher(np.load(f"{npy}/titan.npy")[..., 0])
        lo, hi = np.quantile(g, [0.02, 0.98])
        g = np.clip((g - lo) / (hi - lo), 0, 1)[..., None]
        c = (1 - g) * np.array([84, 56, 26]) + g * np.array([196, 142, 70])   # sable sombre -> glace claire
    else:
        c = np.asarray(Image.open(f"{tex}/{'terre_jour' if nom == 'terre' else nom}.jpg").convert("RGB"), np.float32)
    if nom == "terre":                                    # mer : couleur de la terre la plus proche
        eau = np.asarray(Image.open(f"{tex}/terre_masques.png").convert("RGB").resize((c.shape[1], c.shape[0])))[..., 2] > 40
        j, i = distance_transform_edt(eau, return_distances=False, return_indices=True)
        c = c[j, i]
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((1024, 512), Image.BOX)
    c = np.asarray(im)
    lum = int(np.median((c[64:-64] * np.array([0.2126, 0.7152, 0.0722])).sum(-1)))
    tete = np.array([1 if nom in RELIEF else 0, maxi, lum, 0], "<i4").tobytes()
    d = zlib.compress(tete + sortie + c.tobytes(), 9)
    open(f"{dest}/{nom}.bin", "wb").write(d)
    return f"{nom} : {len(d) / 1e6:.1f} Mo, altitude max {maxi} m, luminance {lum}"


if __name__ == "__main__":
    with ProcessPoolExecutor(3) as ex:
        for t in ex.map(faire, sys.argv[5:] or NOMS):
            print(t, flush=True)

"""Prépare les images de la Terre vue de l'espace (textures/planete/).

Sources (images de la NASA, domaine public) :
- jour : « Blue Marble Next Generation » (NASA Earth Observatory) ;
- nuit : « Earth's City Lights / Black Marble » (NASA Earth Observatory) ;
- nuages : « Blue Marble : Clouds » (NASA), opacité lisse de three.js, examples/textures/planets/earth_clouds_2048.png (r160) ;
- eau : masque terre-mer dérivé de la même série.
Copies utilisées : paquet npm three-globe 2.45.7 (example/img) et dépôt GitHub
turban/webgl-earth (images), en 4096 x 2048.

    python3 textures_terre.py jour.jpg nuit.jpg nuages.png eau.png ne_10m_populated_places_simple.geojson dossier_sortie

Sorties : terre_jour.jpg ; terre_masques.png (R : lumières des villes, V : nuages, B : eau).
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

jour, nuit, nuages, eau, villes, sortie = sys.argv[1:7]
T = (4096, 2048)
Image.open(jour).convert("RGB").resize(T).save(sortie + "/terre_jour.jpg", quality=92)
n = np.asarray(Image.open(nuit).convert("RGB").resize(T), np.float32)
# Le fond de l'image de nuit est bleuté (rouge < 0,2 x bleu), les villes sont chaudes.
chaud = np.clip(n[..., 0] - 0.2 * n[..., 2] - 3.0, 0, None)
v = np.clip(chaud / 90.0, 0, 1) ** 0.65
# Seulement près d'une vraie ville (7 342 lieux habités, Natural Earth, domaine public) :
# retire torchères, feux et bruit des déserts.
import json
pres = np.zeros((T[1], T[0]), bool)
la = 90.0 - (np.arange(T[1]) + 0.5) / T[1] * 180.0
lo = (np.arange(T[0]) + 0.5) / T[0] * 360.0 - 180.0
for f in json.load(open(villes, encoding="utf-8"))["features"]:
    q = f["properties"]
    r = 0.35 + 0.35 * max(0.0, np.log10(max(q["pop_max"], 1)) - 4.5)      # degrés
    j = np.nonzero(np.abs(la - q["latitude"]) < r)[0]
    co = max(np.cos(np.radians(q["latitude"])), 0.05)
    i = np.nonzero(np.abs(lo - q["longitude"]) * co < r)[0]
    if len(j) and len(i):
        pres[np.ix_(j, i)] |= (la[j][:, None] - q["latitude"]) ** 2 + ((lo[i] - q["longitude"]) * co)[None] ** 2 < r * r
flou = np.asarray(Image.fromarray((pres * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(4)), np.float32) / 255.0
v = v * flou
im = Image.open(nuages).convert("RGBA").resize(T, Image.BICUBIC)
c = np.asarray(im, np.float32)
# Fond retiré, seuil doux : ni voile gris ni bord net (l'image précédente avait des aplats
# découpés, qui passaient pour de faux continents quand les nuages glissaient).
c = np.clip((c[..., 3] / 255.0 - 0.10) / 0.72, 0, 1)
c = c * c * (1.6 - 0.6 * c)
# Hautes latitudes : la neige y passe pour des nuages, on n'en garde que le détail ; pôles effacés.
lat = np.abs(90.0 - (np.arange(T[1]) + 0.5) / T[1] * 180.0)[:, None]
from scipy.ndimage import gaussian_filter
large = gaussian_filter(c, (60, 120), mode=("nearest", "wrap"))
c = np.clip(c - 0.85 * large * np.clip((lat - 52.0) / 14.0, 0, 1), 0, 1)
c = c * np.clip((82.0 - lat) / 12.0, 0, 1)
# Raccord à 180° : l'écart entre les deux bords est réparti sur 40 colonnes de chaque côté.
ec = gaussian_filter((c[:, 0] - c[:, -1]) / 2, 2)[:, None] * (1 - np.arange(40) / 40.0)[None]
c[:, :40] -= ec
c[:, -40:] += ec[:, ::-1]
c = np.clip(c, 0, 1)
e = np.asarray(Image.open(eau).convert("L").resize(T), np.float32) / 255.0
if e[1024, 1706] < 0.5:      # Atlantique (0°, 30° O) : doit valoir 1
    e = 1.0 - e
m = np.stack([v, c, e], -1)
Image.fromarray((m * 255 + 0.5).astype(np.uint8)).save(sortie + "/terre_masques.png", optimize=True)
print("lumières : %.2f %% de la surface, nuages : %.0f %%, eau : %.0f %%" % (100 * (v > 0.1).mean(), 100 * c.mean(), 100 * e.mean()))

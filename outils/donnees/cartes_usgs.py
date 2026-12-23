"""Cartes réelles des planètes et des lunes, réduites à 4096 × 2048 (longitude 0 au centre, nord en haut).

    python cartes_usgs.py dossier_cache [nom …]

Source : USGS Astrogeology Science Center, mosaïques des sondes de la NASA (domaine public),
seau public asc-pds-services. Les fichiers font de 7 Mo à 8 Go : on ne lit que les lignes utiles.
Écrit <nom>.npy (float32, NaN sans donnée). Demande numpy et rasterio.
"""
import os
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio
from rasterio.windows import Window

B = "/vsicurl/https://asc-pds-services.s3.us-west-2.amazonaws.com/mosaic/"
L, H = 4096, 2048
CARTES = {
    "lune": "Lunar_Clementine_UVVIS_750nm_Global_Mosaic_118m_v2.tif",
    "lune_relief": "Lunar_LRO_LOLA_Global_LDEM_118m_Mar2014.tif",
    "mars": "Mars_Viking_ClrMosaic_global_925m.tif",
    "mars_relief": "Mars_MGS_MOLA_DEM_mosaic_global_463m.tif",
    "mercure": "Mercury_MESSENGER_mosaic_global_250m_2013.tif",
    "mercure_couleur": "Mercury_MESSENGER_MDIS_Basemap_EnhancedColor_Mosaic_Global_665m.tif",
    "mercure_relief": "Mercury_Messenger_USGS_DEM_Global_665m_v2.tif",
    "venus_sol": "Venus_Magellan_C3-MDIR_Colorized_Global_Mosaic_4641m.tif",
    "venus_relief": "Venus_Magellan_Topography_Global_4641m_v02.tif",
    "pluton": "Pluto_NewHorizons_Global_Mosaic_300m_Jul2017_8bit.tif",
    "pluton_relief": "Pluto_NewHorizons_Global_DEM_300m_Jul2017_16bit.tif",
    "titan": "Titan_ISS_P19658_Mosaic_Global_4km.tif",
    "triton": "Triton_Voyager2_ClrMosaic_GlobalFill_600m.tif",
    "io": "Io_GalileoSSI-Voyager_Global_Mosaic_ClrMerge_1km.tif",
    "europe": "Europa_Voyager_GalileoSSI_global_mosaic_500m.tif",
    "ganymede": "Ganymede_Voyager_GalileoSSI_Global_ClrMosaic_1435m.tif",
    "callisto": "Callisto_Voyager_GalileoSSI_global_mosaic_1km.tif",
}


def bande(nom: str, j0: int, j1: int) -> np.ndarray:
    with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR", GDAL_HTTP_MAX_RETRY=4, GDAL_HTTP_RETRY_DELAY=1), rasterio.open(B + CARTES[nom]) as d:
        w, h, nod = d.width, d.height, d.nodata
        r = np.empty((j1 - j0, L, d.count), np.float32)
        bords = np.linspace(0, w, L + 1).astype(int)
        bords[1:] = np.maximum(bords[1:], bords[:-1] + 1)
        bords = np.minimum(bords, w)
        for j in range(j0, j1):
            a, b = int(j * h / H), max(int((j + 1) * h / H), int(j * h / H) + 1)
            n = min(b - a, 4)                        # au plus 4 lignes par ligne de sortie
            x = d.read(window=Window(0, (a + b - n) // 2, w, n)).astype(np.float64)
            ok = (x != nod) if x.shape[0] == 1 else np.broadcast_to((x != nod).any(0), x.shape)
            som = np.add.reduceat(np.where(ok, x, 0).sum(1), np.minimum(bords[:-1], w - 1), axis=1)
            nb = np.add.reduceat(ok.sum(1).astype(np.float64), np.minimum(bords[:-1], w - 1), axis=1)
            r[j - j0] = np.where(nb > 0, som / np.maximum(nb, 1), np.nan).T
        if (d.crs.to_dict().get("lon_0") or 0) == 180:   # carte centrée sur 180° : on la recentre sur 0°
            r = np.roll(r, L // 2, axis=1)
    return r


if __name__ == "__main__":
    cache = sys.argv[1]
    noms = [n for n in (sys.argv[2:] or CARTES) if not os.path.exists(f"{cache}/{n}.npy")]
    pas = 64
    with ThreadPoolExecutor(24) as ex:
        t = {n: [ex.submit(bande, n, j, j + pas) for j in range(0, H, pas)] for n in noms}
        for n in noms:
            a = np.concatenate([f.result() for f in t[n]])
            np.save(f"{cache}/{n}.npy", a)
            print(n, a.shape, float(np.nanmin(a)), float(np.nanmax(a)), "vide %.1f %%" % (np.isnan(a[..., 0]).mean() * 100), flush=True)

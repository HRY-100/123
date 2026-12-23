# Textures procédurales de CITÉ (aucune image externe) : couleur de base et carte de normales,
# raccordables (tileables), calculées avec numpy et enregistrées en PNG.
#
# Chaque motif rend une hauteur h (0..1) et une variation de teinte v (autour de 1) ; la couleur
# finale est la couleur du matériau × v, et la carte de normales est tirée du gradient de h.
# Les tableaux sont rangés « bas en haut » (ligne 0 = bas de l'image), comme bpy.types.Image.

import math
import os

import numpy as np

N = 512   # côté des images en pixels


def _rng(graine):
    return np.random.default_rng(graine)


def bruit(graine: int, echelle: float, n: int | None = None, etirement: float = 1.0) -> np.ndarray:
    """Bruit lisse raccordable (bruit blanc filtré en fréquence), 0..1 ; « echelle » ≈ taille des
    motifs en pixels (2 : grain fin, 40 : taches, 400 : grandes nuances)."""
    n = n or N
    echelle = echelle * n / 512.0          # mêmes motifs, en mètres, quelle que soit la définition
    blanc = _rng(graine).standard_normal((n, n))
    f = np.fft.fftfreq(n)
    fx, fy = np.meshgrid(f, f)
    # etirement > 1 : motifs allongés verticalement (coulures).
    r = np.sqrt(fx * fx + (fy * etirement) ** 2)
    filtre = np.exp(-(r * echelle) ** 2)
    b = np.real(np.fft.ifft2(np.fft.fft2(blanc) * filtre))
    b -= b.min()
    return b / max(1e-9, b.max())


def fbm(graine: int, n: int | None = None) -> np.ndarray:
    """Somme de bruits à plusieurs échelles (aspect « matière »), 0..1."""
    s = 0.5 * bruit(graine, 40.0, n) + 0.3 * bruit(graine + 1, 120.0, n) + 0.2 * bruit(graine + 2, 400.0, n)
    s -= s.min()
    return s / max(1e-9, s.max())


def _grille(n: int | None = None):
    n = n or N
    c = (np.arange(n) + 0.5) / n
    return np.meshgrid(c, c)   # u (colonnes), v (lignes, de bas en haut)


def _joints(u, v, nx: int, ny: int, decal: float, joint: float):
    """Appareil de briques/pavés : renvoie (masque des joints, identifiant de chaque élément)."""
    rv = v * ny
    rang = np.floor(rv)
    ru = u * nx + (rang % 2) * decal
    col = np.floor(ru)
    fu = ru - col
    fv = rv - rang
    ju = joint * nx
    jv = joint * ny
    bord = np.minimum(np.minimum(fu, 1 - fu) / max(ju, 1e-6), np.minimum(fv, 1 - fv) / max(jv, 1e-6))
    masque = np.clip(bord, 0, 1)
    ident = (rang * 131 + (col % nx) * 17) % 997
    return masque, ident


def _par_element(ident, graine, amplitude):
    table = 1.0 + amplitude * (_rng(graine).random(1000) * 2 - 1)
    return table[ident.astype(int)]


# --- Motifs : chacun renvoie (hauteur, variation de teinte, rugosité relative) -------------

def brique(g):
    u, v = _grille()
    # Un pavé de 2 m de côté : briques de 0,22 × 0,065 m (9 × 30 rangs).
    masque, ident = _joints(u, v, 9, 30, 0.5, 0.005)
    teinte = _par_element(ident, g, 0.13) * (0.9 + 0.2 * fbm(g + 5))
    mortier = np.clip(1.0 - masque * 1.6, 0, 1) * (0.9 + 0.1 * fbm(g + 9))   # mortier gris clair
    h = 0.6 * np.clip(masque * 3, 0, 1) + 0.15 * fbm(g + 3)
    return h, teinte, (mortier, (0.55, 0.53, 0.50))


def enduit(g):
    b = fbm(g)
    fin = bruit(g + 7, 3.0)
    taches = bruit(g + 8, 25.0)
    h = 0.4 * b + 0.6 * fin
    t = 0.92 + 0.12 * b - 0.08 * np.clip(taches - 0.6, 0, 1) * 2.5
    return h * 0.5, t


def beton(g):
    u, v = _grille()
    # Banches de 1,5 × 0,75 m (pavé de 3 m) et trous de banche.
    masque, ident = _joints(u, v, 2, 4, 0.0, 0.004)
    b = fbm(g)
    t = (0.9 + 0.15 * b) * _par_element(ident, g, 0.04)
    t = np.where(masque < 0.999, t * 0.8, t)
    h = 0.3 * b + 0.7 * np.clip(masque * 2, 0, 1)
    fu, fv = (u * 2) % 1.0, (v * 4) % 1.0
    trous = ((fu - 0.15) ** 2 + (fv - 0.5) ** 2 < 0.0006) | ((fu - 0.85) ** 2 + (fv - 0.5) ** 2 < 0.0006)
    h = np.where(trous, h - 0.4, h)
    t = np.where(trous, t * 0.7, t)
    return h, t


def panneaux(g):
    """Parement de pierre ou de panneaux (bureaux) : grands éléments, joints fins."""
    u, v = _grille()
    masque, ident = _joints(u, v, 2, 4, 0.0, 0.003)
    t = _par_element(ident, g, 0.05) * (0.94 + 0.1 * fbm(g))
    t = np.where(masque < 0.999, t * 0.6, t)
    h = np.clip(masque * 2, 0, 1) * 0.8 + 0.1 * fbm(g + 2)
    return h, t


def tuile(g):
    u, v = _grille()
    # Tuiles canal : 10 rangées d'ondes par 2 m, recouvrement tous les 0,2 m.
    rangs = 10
    rv = v * rangs
    fv = rv - np.floor(rv)
    decal = (np.floor(rv) % 2) * 0.5
    onde = 0.5 + 0.5 * np.cos(2 * math.pi * (u * 10 + decal))
    h = 0.55 * onde * (0.4 + 0.6 * fv) + 0.45 * fv
    ident = (np.floor(rv) * 37 + np.floor(u * 10 + decal)) % 997
    t = _par_element(ident, g, 0.15) * (0.75 + 0.3 * (0.4 + 0.6 * fv)) * (0.92 + 0.12 * fbm(g + 4))
    return h, t


def ardoise(g):
    u, v = _grille()
    masque, ident = _joints(u, v, 7, 14, 0.5, 0.006)
    rv = v * 14
    fv = rv - np.floor(rv)
    h = 0.6 * fv + 0.3 * np.clip(masque * 3, 0, 1) + 0.1 * fbm(g)
    t = _par_element(ident, g, 0.12) * (0.85 + 0.2 * fv)
    return h, t


def bardage(g):
    u, v = _grille()
    # Tôle nervurée : une nervure trapézoïdale tous les 0,25 m (8 par pavé de 2 m), verticale.
    p = (u * 8) % 1.0
    h = np.clip(np.abs(p - 0.5) * 4 - 0.6, 0, 1)
    t = 0.95 + 0.08 * h + 0.06 * fbm(g) - 0.1 * np.clip(bruit(g + 3, 30.0) - 0.7, 0, 1)
    return h, t


def bois(g):
    u, v = _grille()
    # Lames horizontales de 0,2 m (10 par pavé de 2 m) avec veines.
    rv = v * 10
    lame = np.floor(rv)
    fv = rv - lame
    veines = bruit(g, 8.0)
    stries = 0.5 + 0.5 * np.sin((u * 40 + veines * 6 + lame * 0.37) * 2 * math.pi)
    ident = (lame * 13) % 997
    t = _par_element(ident, g, 0.12) * (0.85 + 0.2 * stries)
    joint = np.minimum(fv, 1 - fv) < 0.04
    t = np.where(joint, t * 0.55, t)
    h = np.where(joint, 0.0, 0.7 + 0.2 * stries)
    return h, t


def herbe(g):
    b = fbm(g)
    fin = bruit(g + 1, 2.0)
    brins = _rng(g + 2).random((N, N))
    h = 0.4 * fin + 0.3 * brins + 0.3 * b
    t = 0.75 + 0.35 * b + 0.15 * (brins - 0.5)
    return h, t


def terre(g):
    u, v = _grille()
    # Sillons tous les 0,75 m (8 par pavé de 6 m).
    sillons = 0.5 + 0.5 * np.cos(2 * math.pi * v * 8)
    b = fbm(g)
    mottes = bruit(g + 4, 4.0)
    h = 0.6 * sillons + 0.25 * mottes + 0.15 * b
    t = 0.8 + 0.25 * sillons + 0.1 * (mottes - 0.5)
    return h, t


def paves(g):
    u, v = _grille()
    masque, ident = _joints(u, v, 8, 16, 0.5, 0.01)
    t = _par_element(ident, g, 0.08) * (0.9 + 0.15 * fbm(g))
    t = np.where(masque < 0.999, t * 0.7, t)
    h = np.clip(masque * 4, 0, 1) * 0.8 + 0.1 * fbm(g + 1)
    return h, t


def bitume(g):
    """Toit-terrasse ou chaussée : gravillons et bitume."""
    grains = _rng(g).random((N, N))
    b = fbm(g + 1)
    h = 0.6 * bruit(g + 2, 2.0) + 0.4 * grains
    t = 0.85 + 0.2 * b + 0.25 * (grains > 0.93)
    return h * 0.6, t


def piste(g):
    grains = _rng(g).random((N, N))
    return 0.4 * grains, 0.92 + 0.1 * fbm(g) + 0.06 * (grains - 0.5)


def feuillage(g):
    b = bruit(g, 4.0)
    taches = bruit(g + 1, 40.0)
    h = b
    t = 0.65 + 0.5 * b + 0.25 * (taches - 0.5)
    return h, t


def metal(g):
    u, v = _grille()
    brosse = bruit(g, 3.0)   # rayures fines horizontales
    stries = 0.5 + 0.5 * np.sin(2 * math.pi * (v * 300 + brosse * 20))
    return 0.15 * stries, 0.93 + 0.07 * stries + 0.06 * fbm(g + 1)


def rayures(g):
    """Toile de store : bandes verticales de 0,25 m, une sur deux écrue."""
    u, v = _grille()
    bande = ((u * 8) % 1.0) < 0.5
    trame = 0.94 + 0.06 * bruit(g, 2.0)
    pli = 0.5 + 0.5 * np.cos(2 * math.pi * v * 2)
    return 0.3 * pli + 0.2 * trame, trame, (bande * 1.0, (0.85, 0.83, 0.76))


def pierre_taille(g):
    """Pierre de taille (immeuble ancien) : assises de 0,5 m, blocs de 1 à 1,5 m, joints fins."""
    u, v = _grille()
    masque, ident = _joints(u, v, 2, 6, 0.5, 0.003)
    t = _par_element(ident, g, 0.06) * (0.9 + 0.14 * fbm(g))
    t = np.where(masque < 0.999, t * 0.78, t)
    h = np.clip(masque * 3, 0, 1) * 0.7 + 0.3 * bruit(g + 3, 2.0)
    return h, t


def zinc(g):
    """Zinc à joints debout : un joint tous les 0,5 m (pavé de 2 m), patine irrégulière."""
    u, v = _grille()
    p = (u * 4) % 1.0
    joint = np.exp(-((p - 0.5) / 0.012) ** 2)
    patine = bruit(g, 60.0, etirement=0.2)
    return 0.8 * joint + 0.1 * patine, 0.9 + 0.15 * patine + 0.1 * joint


def solaire(g):
    """Panneau photovoltaïque : cellules de 0,16 m, fins conducteurs, cadre."""
    u, v = _grille()
    masque, _ident = _joints(u, v, 6, 10, 0.0, 0.004)
    bus_ = (np.abs(((u * 6) % 1.0) - 0.33) < 0.006) | (np.abs(((u * 6) % 1.0) - 0.66) < 0.006)
    t = 0.9 + 0.1 * bruit(g, 3.0)
    lignes = (masque < 0.999) * 1.0
    return 0.3 * np.clip(masque * 2, 0, 1), t, (np.clip(lignes + bus_ * 0.7, 0, 1), (0.55, 0.57, 0.6))


MOTIFS = {
    "brique": brique, "enduit": enduit, "beton": beton, "panneaux": panneaux, "tuile": tuile,
    "ardoise": ardoise, "bardage": bardage, "bois": bois, "herbe": herbe, "terre": terre,
    "paves": paves, "bitume": bitume, "piste": piste, "feuillage": feuillage, "metal": metal,
    "rayures": rayures, "pierre_taille": pierre_taille, "zinc": zinc, "solaire": solaire,
}

# Relief de la carte de normales par motif (pente maximale du gradient).
RELIEF = {"brique": 3.0, "enduit": 1.5, "beton": 2.0, "panneaux": 1.5, "tuile": 5.0, "ardoise": 3.0,
          "bardage": 6.0, "bois": 2.5, "herbe": 2.5, "terre": 4.0, "paves": 3.0, "bitume": 1.5,
          "piste": 1.0, "feuillage": 3.0, "metal": 0.6,
          "rayures": 0.8, "pierre_taille": 2.0, "zinc": 4.0, "solaire": 0.8}


# Matière et usure par motif. rugosité : (base, amplitude de variation) ; usure : liste parmi
# « coulures » (traînées verticales sombres sous les appuis et corniches), « salissure » (voile
# irrégulier), « mousse » (taches vertes sur les toits), « rouille » (taches orangées).
MATIERE = {
    "brique": ((0.85, 0.10), ["coulures", "salissure"]),
    "enduit": ((0.88, 0.08), ["coulures", "salissure"]),
    "beton": ((0.86, 0.10), ["coulures", "salissure"]),
    "panneaux": ((0.55, 0.12), ["coulures"]),
    "pierre_taille": ((0.80, 0.10), ["coulures", "salissure"]),
    "tuile": ((0.75, 0.12), ["mousse", "salissure"]),
    "ardoise": ((0.55, 0.15), ["mousse"]),
    "zinc": ((0.40, 0.15), ["salissure"]),
    "bardage": ((0.45, 0.15), ["rouille", "coulures"]),
    "bois": ((0.70, 0.12), ["salissure"]),
    "herbe": ((0.95, 0.05), []),
    "terre": ((0.95, 0.05), []),
    "paves": ((0.80, 0.12), ["salissure"]),
    "bitume": ((0.92, 0.06), ["salissure"]),
    "piste": ((0.90, 0.05), []),
    "feuillage": ((0.80, 0.10), []),
    "metal": ((0.35, 0.15), ["rouille"]),
    "rayures": ((0.85, 0.05), ["salissure"]),
    "solaire": ((0.15, 0.08), []),
}


def _flou(h, rayon_px):
    """Flou gaussien raccordable (FFT)."""
    f = np.fft.fftfreq(h.shape[0])
    fx, fy = np.meshgrid(f, f)
    filtre = np.exp(-((fx * fx + fy * fy) * (2 * math.pi * rayon_px) ** 2) * 0.5)
    return np.real(np.fft.ifft2(np.fft.fft2(h) * filtre))


def _usure(col, rug, motif, g):
    """Applique l'usure en place sur la couleur (linéaire) et la rugosité."""
    for genre in MATIERE.get(motif, ((0.8, 0.1), []))[1]:
        if genre == "coulures":
            tr = bruit(g + 101, 6.0, etirement=0.08)                 # traînées fines et longues
            fond = bruit(g + 102, 80.0)
            m = np.clip((tr - 0.55) * 4.0, 0, 1) * np.clip((fond - 0.3) * 2.0, 0, 1)
            col *= (1.0 - 0.28 * m)[..., None]
            rug -= 0.15 * m                                           # traces lissées par l'eau
        elif genre == "salissure":
            m = np.clip((bruit(g + 103, 40.0) - 0.45) * 2.0, 0, 1)
            col *= (1.0 - 0.12 * m)[..., None]
            col[..., 2] *= (1.0 - 0.04 * m)                           # voile un peu jaunâtre
        elif genre == "mousse":
            m = np.clip((bruit(g + 104, 25.0) - 0.62) * 5.0, 0, 1) * (0.6 + 0.4 * bruit(g + 105, 2.0))
            vert = np.array((0.10, 0.16, 0.05))
            col[..., :3] = col[..., :3] * (1 - 0.55 * m[..., None]) + vert * (0.55 * m[..., None])
            rug += 0.1 * m
        elif genre == "rouille":
            m = np.clip((bruit(g + 106, 18.0) - 0.68) * 5.0, 0, 1) * (0.5 + 0.5 * bruit(g + 107, 2.0))
            rouille = np.array((0.30, 0.11, 0.04))
            col[..., :3] = col[..., :3] * (1 - 0.6 * m[..., None]) + rouille * (0.6 * m[..., None])
            rug += 0.3 * m


def _srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def calculer(motif: str, couleur, graine: int = 11, metal: float = 0.0):
    """Renvoie trois tableaux (N, N, 4) float : couleur (sRGB), normales, et ORM (R occlusion,
    V rugosité, B métal : la disposition glTF, une seule image pour les trois)."""
    r = MOTIFS[motif](graine)
    h, t = r[0].astype(np.float64), r[1]
    col = np.empty((N, N, 4))
    for k in range(3):
        col[..., k] = couleur[k] * t
    if len(r) > 2:   # second matériau mêlé (mortier…) : (masque 0..1, couleur)
        masque, autre = r[2]
        for k in range(3):
            col[..., k] = col[..., k] * (1 - masque) + autre[k] * masque
    (rb, ra) = MATIERE.get(motif, ((0.8, 0.1), []))[0]
    # Rugosité : les creux (joints, sillons) plus rugueux, plus une variation lente.
    hn = (h - h.min()) / max(1e-9, h.max() - h.min())
    rug = rb + ra * (0.6 * (0.5 - hn) + 0.8 * (bruit(graine + 50, 30.0) - 0.5))
    _usure(col[..., :3], rug, motif, graine)
    for k in range(3):
        col[..., k] = _srgb(col[..., k])
    col[..., 3] = 1.0
    # Occlusion : les creux, plus sombres que leur entourage.
    ao = np.clip(1.0 - 2.2 * np.clip(_flou(hn, 4.0 * N / 512.0) - hn, 0, 1), 0.35, 1.0)
    orm = np.empty((N, N, 4))
    orm[..., 0] = ao
    orm[..., 1] = np.clip(rug, 0.04, 1.0)
    orm[..., 2] = metal
    orm[..., 3] = 1.0
    nor = _normales(h, RELIEF.get(motif, 2.0))
    return col.astype(np.float32), nor.astype(np.float32), orm.astype(np.float32)


def _normales(h, k):
    """Carte de normales tirée d'une hauteur : gradient raccordable (différences centrées avec
    repli), convention OpenGL (+Y vers le haut), pente par mètre la même en 512 et en 1024."""
    n = h.shape[0]
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5 * n / 64.0 * k
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5 * n / 64.0 * k
    nz = 1.0 / np.sqrt(dx * dx + dy * dy + 1.0)
    nor = np.empty((n, n, 4))
    nor[..., 0] = (-dx * nz) * 0.5 + 0.5
    nor[..., 1] = (-dy * nz) * 0.5 + 0.5
    nor[..., 2] = nz * 0.5 + 0.5
    nor[..., 3] = 1.0
    return nor


def _lineaire(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.04045, c / 12.92, np.power((c + 0.055) / 1.055, 2.4))


# --- Textures externes (photos téléchargées) ---------------------------------------------------
#
# --textures-externes DOSSIER : un sous-dossier par matériau (brique, enduit, tuiles…), avec les
# images d'une texture telles qu'on les télécharge (Poly Haven, ShareTextures, cgbookcase…).
# Les fichiers sont reconnus à leur nom : couleur (diff, albedo, color, basecolor), normales
# (nor_gl, normal ; une carte « DX » est retournée), rugosité (rough), occlusion (ao), métal
# (metal), relief (disp, height). Il suffit de la couleur : ce qui manque est tiré du relief, ou
# à défaut de la couleur. Un fichier « taille.txt » peut donner la taille réelle de l'image en
# mètres (sinon : valeur par défaut du tableau TAILLES_EXTERNES).

# Nom du sous-dossier → matériaux du jeu servis par cette photo (le premier garde les couleurs de
# la photo ; les suivants sont recolorés dans le rapport de leurs couleurs à celles du premier).
ALIAS_EXTERNES = {
    "brique": ["facade_brique"], "briques": ["facade_brique"],
    "enduit": ["facade", "facade_claire"], "platre": ["facade", "facade_claire"],
    "plaster": ["facade", "facade_claire"],
    "pierre_taille": ["pierre_taille"], "pierre": ["pierre_taille"],
    "tuile": ["tuile", "terre_cuite"], "tuiles": ["tuile", "terre_cuite"],
    "ardoise": ["ardoise"], "beton": ["beton", "beton_sombre"],
    "bitume": ["toit"], "asphalte": ["toit"], "toit_terrasse": ["toit"], "gravier": ["toit"],
    "paves": ["sol"], "sol": ["sol"], "bois": ["bois", "volet"],
    "bardage": ["bardage", "bardage_rouge"], "tole": ["bardage", "bardage_rouge"],
    "zinc": ["zinc"], "metal": ["metal"], "herbe": ["herbe"], "terre": ["terre"],
    "ecorce": ["ecorce"], "feuillage": ["feuillage", "feuillage_fonce", "feuillage_clair"],
    "panneaux": ["facade_bureau"], "parement": ["facade_bureau"],
}

# Taille réelle par défaut (en mètres) du côté d'une photo, quand aucun taille.txt n'est donné.
TAILLES_EXTERNES = {"brique": 1.5, "briques": 1.5, "tuile": 4.0, "tuiles": 4.0, "ardoise": 2.0,
                    "pierre_taille": 4.0, "pierre": 4.0,
                    "paves": 1.2, "sol": 1.2, "bois": 2.0, "bardage": 5.0, "tole": 5.0,
                    "enduit": 4.0, "platre": 4.0, "plaster": 4.0}
TAILLE_EXTERNE_DEFAUT = 3.0

_CLES = {
    "couleur": ("basecolor", "base_color", "albedo", "diffuse", "diff", "color", "col"),
    "normale": ("nor_gl", "normal_gl", "normalgl", "nor_dx", "normal_dx", "normaldx", "normal", "nor"),
    "rugosite": ("roughness", "rough"),
    "occlusion": ("ambientocclusion", "occlusion", "_ao", "ao_"),
    "metal": ("metalness", "metallic", "metal"),
    "relief": ("displacement", "height", "disp", "bump"),
}
_EXTENSIONS = (".png", ".jpg", ".jpeg", ".webp", ".tga", ".tif", ".tiff", ".bmp", ".exr")

EXTERNES = {}       # matériau du jeu → {"fichiers": {...}, "taille": m, "dossier": nom, "rang": i}
SANS_USURE = False  # True : la photo est gardée telle quelle (pas de coulures, mousse…)


def _classer(nom_fichier):
    b = nom_fichier.lower()
    for cle in ("normale", "rugosite", "metal", "relief", "occlusion", "couleur"):
        for mot in _CLES[cle]:
            if mot in b:
                if cle == "metal" and "metallic_roughness" in b:
                    continue
                return cle
    return None


def charger_externes(dossier):
    """Lit le dossier des textures externes et remplit EXTERNES. Renvoie un compte rendu
    (lignes de texte) : matériaux trouvés, fichiers reconnus, sous-dossiers ignorés."""
    EXTERNES.clear()
    lignes = ["Textures externes : %s" % dossier]
    if not os.path.isdir(dossier):
        lignes.append("  ERREUR : dossier introuvable ; textures calculées partout.")
        return lignes
    gd = os.path.join(dossier, ".gdignore")   # dans le projet : Godot n'importe pas les photos
    if not os.path.exists(gd):
        try:
            open(gd, "w").close()
        except OSError:
            pass
    for sous in sorted(os.listdir(dossier)):
        chemin = os.path.join(dossier, sous)
        if not os.path.isdir(chemin):
            continue
        cle, raison = _reconnaitre(sous)
        if cle is None:
            lignes.append("  ignoré : « %s » (%s)" % (sous, raison))
            continue
        cibles = ALIAS_EXTERNES.get(cle) or [cle]
        fichiers = {}
        # Les images peuvent être rangées plus bas (paquet Poly Haven « .blend » : textures/).
        for racine, _ds, fs in sorted(os.walk(chemin)):
            for f in sorted(fs):
                if not f.lower().endswith(_EXTENSIONS):
                    continue
                genre = _classer(f)
                if genre is None:
                    continue
                # Préférer la normale « GL » à la « DX » quand les deux sont là.
                if genre == "normale" and "normale" in fichiers and "dx" in f.lower():
                    continue
                # Préférer une image ordinaire (JPG, PNG) à un EXR pour la même carte.
                if genre in fichiers and f.lower().endswith(".exr") and not fichiers[genre].lower().endswith(".exr"):
                    continue
                fichiers[genre] = os.path.join(racine, f)
        if "couleur" not in fichiers:
            lignes.append("  ignoré : « %s » (aucune image de couleur : diff, albedo, color…)" % sous)
            continue
        taille = TAILLES_EXTERNES.get(cle, TAILLE_EXTERNE_DEFAUT)
        ft = os.path.join(chemin, "taille.txt")
        if os.path.isfile(ft):
            try:
                taille = float(open(ft, encoding="utf-8").read().strip().replace(",", "."))
            except ValueError:
                lignes.append("  attention : taille.txt de « %s » illisible, %.1f m gardé" % (sous, taille))
        deja = [m for m in cibles if m in EXTERNES]
        if deja:   # deux sous-dossiers pour le même matériau : le premier (ordre alphabétique) garde
            lignes.append("  ignoré : « %s » (%s déjà servi par « %s » ; retirer l'un des deux)"
                          % (sous, ", ".join(deja), EXTERNES[deja[0]]["dossier"]))
            continue
        for rang, mat in enumerate(cibles):
            EXTERNES[mat] = {"fichiers": fichiers, "taille": taille, "dossier": sous, "rang": rang,
                             "principal": cibles[0]}
        manque = [g for g in ("normale", "rugosite", "occlusion") if g not in fichiers]
        lignes.append("  %s → %s ; %.2f m ; fichiers : %s%s" % (
            sous, ", ".join(cibles), taille,
            ", ".join("%s=%s" % (g, os.path.basename(p)) for g, p in sorted(fichiers.items())),
            (" ; calculés : " + ", ".join(manque)) if manque else ""))
    if not EXTERNES:
        lignes.append("  aucun matériau trouvé ; textures calculées partout.")
    return lignes


# Noms des textures téléchargées (Poly Haven et autres) → sous-dossier équivalent. Le nom est
# d'abord nettoyé : minuscules, sans « .blend », sans définition (_1k, _2k, _4k…) ni numéro final.
MOTS_EXTERNES = [
    (("roof_slate", "slate_roof", "roof_slates"), "ardoise"),
    (("roof_tile", "rooftile", "clay_roof"), "tuiles"),
    (("brick",), "brique"),
    (("plaster", "stucco", "render"), "enduit"),
    (("stone_tile_wall", "stone_wall", "limestone", "sandstone", "ashlar", "stone_block"), "pierre_taille"),
    (("asphalt", "tarmac", "bitumen"), "asphalte"),
    (("gravel",), "gravier"),
    (("cobble", "paving", "pavement", "sett"), "paves"),
    (("concrete",), "beton"),
    (("plank", "wood"), "bois"),
    (("corrugated", "sheet_metal", "metal_sheet"), "tole"),
    (("zinc",), "zinc"),
    (("grass", "lawn"), "herbe"),
    (("bark",), "ecorce"),
    (("dirt", "soil", "mud"), "terre"),
    (("leaves", "foliage", "leaf"), "feuillage"),
    (("metal", "steel", "aluminium", "aluminum"), "metal"),
]
# Textures reconnues mais qui ne conviennent à aucun matériau du jeu (raison donnée au compte rendu).
ECARTEES = [(("slate_floor", "floor_slate"), "dallage de sol en ardoise : pas une ardoise de toit ; "
             "chercher « roof slates »")]


def _nettoyer(nom):
    import re
    c = nom.lower().strip()
    for ext in (".blend", ".zip"):
        if c.endswith(ext):
            c = c[: -len(ext)]
    c = re.sub(r"[ \-]+", "_", c)
    c = re.sub(r"_(\d+k)$", "", c)
    c = re.sub(r"_\d+$", "", c)
    return c


def _reconnaitre(sous):
    """Nom d'un sous-dossier → (clé d'ALIAS_EXTERNES ou nom de matériau, None), ou (None, raison)."""
    c = _nettoyer(sous)
    if c in ALIAS_EXTERNES or c in _materiaux_textures():
        return c, None
    for mots, raison in ECARTEES:
        if any(m in c for m in mots):
            return None, raison
    for mots, cle in MOTS_EXTERNES:
        if any(m in c for m in mots):
            return cle, None
    return None, "nom inconnu ; renommer le dossier en l'un de : %s" % ", ".join(sorted(ALIAS_EXTERNES))


def _materiaux_textures():
    try:
        import commun
        return set(commun.TEXTURES)
    except ImportError:
        return set()


def pave(nom_mat, defaut):
    """Taille en mètres d'une répétition de texture : celle de la photo si elle est externe."""
    e = EXTERNES.get(nom_mat)
    return e["taille"] if e else defaut


def _lire(chemin, gris=False):
    """Image → tableau (N, N, 4) « bas en haut », valeurs telles qu'enregistrées (sRGB pour une
    couleur), redimensionnée à N × N."""
    import bpy

    im = bpy.data.images.load(chemin, check_existing=False)
    try:
        im.colorspace_settings.name = "Non-Color"   # lire les valeurs du fichier sans conversion
        if im.size[0] != N or im.size[1] != N:
            im.scale(N, N)
        a = np.empty(N * N * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
    finally:
        bpy.data.images.remove(im)
    a = a.reshape(N, N, 4).astype(np.float64)
    if gris:
        return a[..., :3].mean(axis=2)
    return a


def calculer_externe(nom_mat, couleur, motif, graine, metal):
    """Comme calculer(), mais à partir des photos du matériau : couleur, normales, ORM."""
    e = EXTERNES[nom_mat]
    f = e["fichiers"]
    col = _lire(f["couleur"])
    col_lin = _lineaire(col[..., :3])
    if e["rang"] > 0:   # variante : recolorée dans le rapport de sa couleur à celle du principal
        import commun
        ref = np.array(commun.MATERIAUX[e["principal"]][0])
        col_lin = np.clip(col_lin * (np.array(couleur) / np.maximum(ref, 1e-3)), 0, 1)
    if "relief" in f:
        h = _lire(f["relief"], gris=True)
    else:   # sans relief : la luminance de la couleur, adoucie, en tient lieu
        h = _flou(col_lin.mean(axis=2), 1.0 * N / 512.0)
    hn = (h - h.min()) / max(1e-9, h.max() - h.min())
    (rb, ra) = MATIERE.get(motif, ((0.8, 0.1), []))[0]
    if "rugosite" in f:
        rug = _lire(f["rugosite"], gris=True)
    else:
        rug = rb + ra * (0.6 * (0.5 - hn) + 0.8 * (bruit(graine + 50, 30.0) - 0.5))
    if not SANS_USURE:
        _usure(col_lin, rug, motif, graine)
    out = np.empty((N, N, 4))
    out[..., :3] = _srgb(col_lin)
    out[..., 3] = 1.0
    if "occlusion" in f:
        ao = _lire(f["occlusion"], gris=True)
    else:
        ao = np.clip(1.0 - 2.2 * np.clip(_flou(hn, 4.0 * N / 512.0) - hn, 0, 1), 0.35, 1.0)
    orm = np.empty((N, N, 4))
    orm[..., 0] = ao
    orm[..., 1] = np.clip(rug, 0.04, 1.0)
    orm[..., 2] = _lire(f["metal"], gris=True) if "metal" in f else metal
    orm[..., 3] = 1.0
    if "normale" in f:
        nor = _lire(f["normale"])
        if "dx" in os.path.basename(f["normale"]).lower():
            nor[..., 1] = 1.0 - nor[..., 1]   # convention DirectX → OpenGL
        nor[..., 3] = 1.0
    else:
        # Relief de la photo : ramené à la taille réelle (pente par mètre comme les motifs calculés).
        nor = _normales(hn, RELIEF.get(motif, 2.0) * 1.0 / max(0.5, e["taille"]))
    return out.astype(np.float32), nor.astype(np.float32), orm.astype(np.float32)


# --- Intérieurs derrière les vitres ------------------------------------------------------------

CASES = 4   # l'atlas compte 4 × 4 pièces différentes


def interieurs(graine: int = 3, n: int = 1024) -> np.ndarray:
    """Atlas de 16 « pièces » vues à travers une fenêtre (couleur sRGB, RVBA float) : mur du fond,
    sol, plafond et plafonnier, rideaux ou store, silhouette de meuble, profondeur suggérée par
    un assombrissement des bords, puis le verre : reflet du ciel et reflet oblique."""
    rng = _rng(graine)
    c = n // CASES
    y, x = np.meshgrid((np.arange(c) + 0.5) / c, (np.arange(c) + 0.5) / c, indexing="ij")   # y : bas → haut
    out = np.zeros((n, n, 4))
    murs = [(0.75, 0.70, 0.60), (0.70, 0.72, 0.70), (0.80, 0.76, 0.70), (0.55, 0.60, 0.65), (0.78, 0.66, 0.55)]
    tissus = [(0.55, 0.12, 0.10), (0.85, 0.82, 0.72), (0.20, 0.30, 0.45), (0.35, 0.45, 0.30), (0.80, 0.72, 0.45),
              (0.92, 0.92, 0.90)]
    for k in range(CASES * CASES):
        mur = np.array(murs[rng.integers(len(murs))]) * rng.uniform(0.75, 1.0)
        img = np.ones((c, c, 3)) * mur
        sol = 0.18 + rng.uniform(-0.04, 0.06)
        plaf = 0.86 + rng.uniform(-0.04, 0.04)
        img[y < sol] = np.array((0.35, 0.25, 0.17)) * rng.uniform(0.6, 1.0)          # parquet
        img[y > plaf] = mur * 1.1
        # Profondeur : bords et coins assombris (murs latéraux, plafond).
        bord = np.minimum(np.minimum(x, 1 - x) / 0.18, 1.0) * np.minimum((1 - y) / 0.2, 1.0)
        img *= (0.55 + 0.45 * np.clip(bord, 0, 1))[..., None]
        if rng.random() < 0.6:   # plafonnier
            d = (x - 0.5) ** 2 + ((y - plaf) * 2.0) ** 2
            img += (np.exp(-d / 0.004) * 0.6)[..., None]
        if rng.random() < 0.7:   # meuble (canapé, buffet, bureau)
            mx0, mx1 = sorted(rng.uniform(0.1, 0.9, 2))
            mh = rng.uniform(0.25, 0.45)
            img[(x > mx0) & (x < mx1) & (y > sol - 0.02) & (y < mh)] *= 0.35
        style = rng.integers(3)
        tissu = np.array(tissus[rng.integers(len(tissus))])
        plis = 0.8 + 0.2 * np.sin(x * c * 0.35)
        if style == 0:           # rideaux tirés sur les côtés
            lg = rng.uniform(0.12, 0.35)
            masque = (x < lg) | (x > 1 - lg * rng.uniform(0.6, 1.2))
            img[masque] = (tissu * plis[..., None])[masque]
        elif style == 1:         # store à lamelles à moitié baissé
            haut = rng.uniform(0.35, 0.95)
            lam = (0.85 + 0.15 * ((y * 60) % 1.0 > 0.5))
            masque = y > haut
            img[masque] = (np.array((0.85, 0.84, 0.80)) * lam[..., None])[masque]
        else:                    # voilage clair sur toute la fenêtre
            img = img * 0.5 + np.array((0.9, 0.9, 0.88)) * plis[..., None] * 0.45
        img *= rng.uniform(0.35, 0.6)                                                 # intérieur moins éclairé que dehors
        # Verre : reflet du ciel (plus fort en haut) et reflet oblique.
        ciel = np.array((0.55, 0.65, 0.78))
        refl = 0.08 + 0.14 * y + 0.16 * np.exp(-(((x + y * 0.6) - rng.uniform(0.5, 1.1)) / 0.12) ** 2)
        img = img * (1 - refl[..., None]) + ciel * refl[..., None]
        i, j = divmod(k, CASES)
        out[i * c:(i + 1) * c, j * c:(j + 1) * c, :3] = _srgb(np.clip(img, 0, 1))
    out[..., 3] = 1.0
    return out.astype(np.float32)


_DOSSIER = None


def dossier_textures(chemin: str | None = None) -> str | None:
    """Fixe (ou lit) le dossier où les PNG sont écrits."""
    global _DOSSIER
    if chemin is not None:
        _DOSSIER = chemin
    return _DOSSIER


def _enregistrer(nom: str, tab: np.ndarray, donnees: bool):
    import bpy

    im = bpy.data.images.get(nom)
    if im is not None:
        return im
    n = tab.shape[0]
    im = bpy.data.images.new(nom, n, n, alpha=False)
    if donnees:
        im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(tab.ravel())
    d = _DOSSIER or bpy.app.tempdir
    os.makedirs(d, exist_ok=True)
    im.filepath_raw = os.path.join(d, nom + ".png")
    im.file_format = "PNG"
    im.save()
    return im


def images(nom_mat: str, motif: str, couleur, graine: int, metal: float = 0.0):
    """Crée (une fois) les trois images Blender d'un matériau (couleur, normales, ORM) et les
    enregistre en PNG."""
    import bpy

    noms = ("tex_%s" % nom_mat, "tex_%s_normal" % nom_mat, "tex_%s_orm" % nom_mat)
    deja = [bpy.data.images.get(x) for x in noms]
    if all(im is not None for im in deja):
        return tuple(deja)
    if nom_mat in EXTERNES:
        col, nor, orm = calculer_externe(nom_mat, couleur, motif, graine, metal)
    else:
        col, nor, orm = calculer(motif, couleur, graine, metal)
    return (_enregistrer(noms[0], col, False), _enregistrer(noms[1], nor, True), _enregistrer(noms[2], orm, True))


def image_interieurs():
    return _enregistrer("tex_interieurs", interieurs(), False)

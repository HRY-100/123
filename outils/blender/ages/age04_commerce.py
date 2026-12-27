# Âge IV, Moyen Âge : la zone commerciale. Deux boutiques de 10 m sur 10, où le marchand vend au rez-de-chaussée et vit
# au-dessus : le drapier, sa large devanture sous des toiles rayées ; le boulanger, son étage porté par des poteaux
# au-dessus de l'étal et son four derrière. Les Techniques de construction leur ajoutent un étage (« _ETAGE »). Et ce
# que la foire dresse autour de la Grande Halle : trois étals et un mât à fanions. Façade vers -Y, sur la route.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _ballot, _coffre, _sac
from age04_ville import _baies, _cheminee, _corbeaux, _maison, _pans, _pignon, _rives, _tonneau, _travees, _volets
from commun import cotes


def _raies(m, x0, x1, y0, z0, y1, z1, toile, n=8, lambrequin=0.22):
    """Toile rayée tendue de (y0, z0), au mur, à (y1, z1), sur la rue ; bord festonné."""
    e = (x1 - x0) / n
    for k in range(n):
        a, b = x0 + e * k, x0 + e * (k + 1)
        mat = toile if k % 2 == 0 else "lin"
        ym, zm = (y0 + y1) * 0.5, (z0 + z1) * 0.5 - 0.07
        for (ya, za, yb, zb) in ((y0, z0, ym, zm), (ym, zm, y1, z1)):
            m.face([(a, yb, zb), (b, yb, zb), (b, ya, za), (a, ya, za)], mat, (0, 0, 1))
            m.face([(a, yb, zb - 0.02), (b, yb, zb - 0.02), (b, ya, za - 0.02), (a, ya, za - 0.02)], mat, (0, 0, -1))
        for (q, s) in ((y1 - 0.005, -1), (y1 + 0.005, 1)):
            m.face([(a, q, z1), (b, q, z1), (b, q, z1 - lambrequin * 0.7), ((a + b) * 0.5, q, z1 - lambrequin), (a, q, z1 - lambrequin * 0.7)], mat, (0, s, 0))


def _devanture(m, c, t, l, toile, z=0.85, h=1.25, avance=0.95):
    """Une grande baie ouverte sur la rue : le comptoir de bois, le fond sombre et la toile rayée sur ses perches."""
    p.huis(m, c, t, l, h, "ombre", "bois_sombre", 0.16, z=z, bord=0.12)
    (mx, my, _l, _axe, _nx, ny) = c
    m.boite((mx + t, my + ny * 0.24, z - 0.04), (l + 0.16, 0.52, 0.09), "bois_taille", 0.015)
    for s in (-1, 1):
        m.barre((mx + t + s * l * 0.42, my + ny * 0.04, z - 0.5), (mx + t + s * l * 0.42, my + ny * 0.42, z - 0.1), 0.04, "bois_sombre", 4)
    L = l * 0.5 + 0.18
    _raies(m, mx + t - L, mx + t + L, my + ny * 0.03, z + h + 0.55, my + ny * avance, z + h + 0.12, toile, max(4, int(l / 0.3)))
    for s in (-1, 1):
        m.barre((mx + t + s * (L - 0.05), my + ny * 0.05, z + h - 0.15), (mx + t + s * (L - 0.05), my + ny * avance, z + h + 0.12), 0.028, "bois_taille", 4)
    return (mx + t, my + ny * 0.24, z)


def _enseigne(m, x, y, z, quoi):
    """Panneau peint pendu à sa potence : un écheveau, un pain."""
    m.barre((x, y, z), (x, y - 0.95, z), 0.032, "fer_forge", 5)
    m.barre((x, y, z - 0.4), (x, y - 0.42, z), 0.02, "fer_forge", 4)
    for s in (-0.22, 0.22):
        m.barre((x, y - 0.6 + s, z), (x, y - 0.6 + s, z - 0.14), 0.012, "fer_forge", 4)
    m.boite((x, y - 0.6, z - 0.42), (0.06, 0.66, 0.58), "bois_sombre", 0.02)
    m.boite((x, y - 0.6, z - 0.42), (0.075, 0.56, 0.48), "lin", 0.02)
    if quoi == "draps":
        for k in range(3):
            m.barre((x - 0.05, y - 0.6, z - 0.56 + 0.13 * k), (x + 0.05, y - 0.6, z - 0.56 + 0.13 * k), 0.13 - 0.02 * k, ("camp", "enduit_ocre", "guede")[k], 8)
    else:
        m.boule((x, y - 0.6, z - 0.42), 0.17, "enduit_ocre", 1, (0.45, 1.0, 0.7))


def _draps(m, x, y, z, n, l=0.42):
    """Pièces de drap empilées sur un comptoir."""
    teintes = ("camp", "lin", "guede", "enduit_ocre", "enduit_rouge")
    for k in range(n):
        for j in range(2 + (k % 2)):
            m.barre((x + (k - (n - 1) * 0.5) * 0.34, y - l * 0.5, z + 0.09 + 0.16 * j), (x + (k - (n - 1) * 0.5) * 0.34, y + l * 0.5, z + 0.09 + 0.16 * j), 0.085, teintes[(k * 2 + j) % 5], 8)


def _pains(m, r, x, y, z, n):
    for k in range(n):
        q = x + (k - (n - 1) * 0.5) * 0.3
        if k % 3 == 2:
            p.panier(m, q, y, 0.15, 0.15, "chaume", z=z)
            continue
        for j in range(2):
            m.boule((q + r.uniform(-0.02, 0.02), y - 0.1 + 0.2 * j, z + 0.07), 0.12, "enduit_ocre", 1, (1.0, 0.8, 0.6), 0.05, r)


def _etage(m, x, y, W, D, z, h, i0=0, remplit="enduit_chaux", volets=True):
    """Un niveau à pans de bois : fenêtres et volets sur la rue, une fenêtre de chaque côté."""
    _pans(m, x, y, W, D, z, h, 0.95, remplit=remplit)
    E = cotes(x, y, W, D)
    for (i, t) in enumerate(_baies(W, 0.95)):
        p.fen(m, E[0], t, z + 0.72, 0.62, 1.05, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=(i * 3 + i0) % 16)
        if volets:
            _volets(m, E[0], t, z + 0.72, 0.5, 1.05)
        p.fen(m, E[1], t, z + 0.8, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=(i * 5 + i0 + 2) % 16)
    for t in _baies(D, 0.95, (1, _travees(D, 0.95) - 2)):
        for k in (2, 3):
            p.fen(m, E[k], t, z + 0.8, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=(k * 5 + i0 + int(t * 4)) % 16)


def drapier(m, d, r, etages=1):
    """Large maison à deux devantures, le toit parallèle à la rue, son grand pignon-lucarne ; derrière, le dépôt."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, y, W, D, h1 = 0.0, -2.0, 9.7, 5.3, 2.75
    m.boite((x, y, h1 * 0.5), (W, D, h1), "moellons", 0.03)
    for a in (-1, 1):
        for b in (-1, 1):
            for k in range(6):
                l = 0.5 if k % 2 else 0.34
                m.boite((x + a * (W * 0.5 - l * 0.5 + 0.03), y + b * (D * 0.5 - 0.1), 0.24 + 0.42 * k), (l, 0.3, 0.34), "pierre_taille", 0.02)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], 0.0, 1.05, 2.1, "bois_taille", "pierre_taille", 0.2, z=0.06, bord=0.16)
    for k in range(3):
        commun._piece_sur_cote(m, C[0], 0.0, 0.45 + 0.65 * k, 0.9, 0.06, 0.09, 0.05, "fer_forge")
    for (s, n) in ((-1, 8), (1, 8)):
        (bx, by, bz) = _devanture(m, C[0], s * 2.8, 3.0, "camp" if s < 0 else "guede")
        _draps(m, bx, by, bz, n)
    p.huis(m, C[1], 1.2, 1.3, 2.0, "bois_taille", "bois_sombre", 0.16, z=0.06, bord=0.12)      # la porte du dépôt, sur la cour
    y2, D2, W2, z = y - 0.2, D + 0.4, W + 0.2, h1
    _corbeaux(m, x, y - D * 0.5, W, h1, 0.4, 11)
    for e in range(etages):
        if e:
            _corbeaux(m, x, y2 - D2 * 0.5, W2, z, 0.28, 11)
            y2, D2 = y2 - 0.12, D2 + 0.24
        _etage(m, x, y2, W2, D2, z, 2.2 if e == 0 else 2.05, 4 + 5 * e, "enduit_ocre")
        z += 2.2 if e == 0 else 2.05
    ht = 3.0
    for s in (-1, 1):                                                              # pignons sur les côtés
        q = x + s * W2 * 0.5
        m.loft([[(q - s * e, yy, zz) for (yy, zz) in ((y2 - D2 * 0.5, z), (y2 + D2 * 0.5, z), (y2, z + ht))] for e in (0.0, 0.14)], "enduit_ocre")
        for (a, b) in (((-1, 0), (0, 1)), ((1, 0), (0, 1)), ((0, 0), (0, 1)), ((-0.55, 0.45), (0.55, 0.45))):
            m.barre((q + s * 0.03, y2 + a[0] * D2 * 0.5, z + a[1] * ht), (q + s * 0.03, y2 + b[0] * D2 * 0.5, z + b[1] * ht), 0.075, "bois_sombre", 4)
    p.toit(m, x, y2, W2, D2, z, ht, "tuile_ocre", 0.32, 0.17, "X")
    # La lucarne du grenier, sa poulie et son ballot : c'est par là que montent les draps.
    ly = y2 - D2 * 0.5 + 0.62
    m.boite((0.0, ly + 0.55, z + 0.75), (1.7, 2.3, 1.7), "enduit_ocre")
    L = cotes(0.0, ly + 0.55, 1.7, 2.3)
    p.huis(m, L[0], 0.0, 0.85, 1.15, "bois_taille", "bois_sombre", 0.14, z=z + 0.25, bord=0.12)
    _pignon(m, 0.0, ly - 0.6, 1.7, z + 1.6, 1.05, -1, mat="enduit_ocre")
    p.toit(m, 0.0, ly + 0.75, 1.7, 2.7, z + 1.6, 1.05, "tuile_ocre", 0.2, 0.13, "Y")
    m.barre((0.0, ly - 0.3, z + 2.15), (0.0, ly - 1.45, z + 2.15), 0.07, "bois_sombre", 6)
    m.cylindre((0.0, ly - 1.32, z + 1.98), 0.1, 0.07, "fer_forge", 9)
    m.barre((0.0, ly - 1.32, z + 1.98), (0.0, ly - 1.32, z + 0.72), 0.014, "corde", 4)
    _ballot(m, 0.0, ly - 1.32, z + 0.58, 0.75, "enduit_rouge")
    for s in (-1, 1):
        _cheminee(m, x + s * 3.9, y2 + 0.8, z + 1.2, z + 3.95)
    _enseigne(m, 0.95, y2 - D2 * 0.5 + 0.1, h1 + 1.9, "draps")
    # La cour : coffres, ballots, sacs, et la claie où sèche une pièce de drap.
    for (a, b, q) in ((-3.0, 2.6, 0.0), (-3.0, 3.25, 0.1), (-2.1, 2.75, 0.2)):
        _coffre(m, a, b, q)
    for (a, b, c, t) in ((-0.9, 2.7, 0.2, "camp"), (-0.55, 2.75, 0.2, "lin"), (-0.72, 2.72, 0.44, "guede")):
        _ballot(m, a, b, c, 0.9, t, math.pi * 0.5)
    for (a, b) in ((-3.2, 4.1), (-2.65, 4.2)):
        _sac(m, r, a, b)
    for a in (1.1, 3.9):
        m.barre((a, 3.6, 0.0), (a, 3.6, 2.0), 0.05, "bois_brut", 5)
    m.barre((1.0, 3.6, 1.95), (4.0, 3.6, 1.95), 0.04, "bois_brut", 5)
    for (q, n) in ((3.58, -1), (3.62, 1)):
        m.face([(1.3, q, 0.5), (3.7, q, 0.5), (3.7, q, 1.97), (1.3, q, 1.97)], "guede", (0, n, 0))
    _tonneau(m, 4.2, 2.3)


def boulanger(m, d, r, etages=1):
    """Pignon sur la rue, l'étage avancé sur des poteaux : l'étal de pains est à l'abri dessous. La maison du mitron
    à côté, le four derrière."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, y, W, D, h1 = -1.75, -1.4, 6.2, 5.5, 2.65
    m.boite((x, y, 0.25), (W + 0.08, D + 0.08, 0.5), "moellons", 0.03)
    _pans(m, x, y, W, D, 0.5, h1 - 0.5, 1.0)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], 2.05, 1.05, 2.0, "bois_taille", "bois_sombre", 0.18, z=0.06, bord=0.13)
    p.huis(m, C[0], -0.85, 3.3, 1.3, "ombre", "bois_sombre", 0.16, z=0.88, bord=0.12)
    f = y - D * 0.5
    m.boite((x - 0.85, f - 0.3, 0.84), (3.5, 0.62, 0.09), "bois_taille", 0.015)
    for s in (-1, 1):
        m.boite((x - 0.85 + s * 1.55, f - 0.42, 0.42), (0.12, 0.12, 0.8), "bois_sombre", 0.02)
    _pains(m, r, x - 0.85, f - 0.3, 0.9, 11)
    p.huis(m, C[1], -1.2, 0.95, 1.95, "bois_taille", "bois_sombre", 0.16, z=0.06, bord=0.12)
    # L'étage avancé, sur trois poteaux de bois et leurs aisseliers.
    saillie = 1.0
    y2, D2, W2, z = y - saillie * 0.5, D + saillie, W + 0.16, h1
    bord = y2 - D2 * 0.5 + 0.12
    for a in (-W * 0.5 + 0.1, -0.85, 1.25, W * 0.5 - 0.1):
        m.boite((x + a, bord, 0.16), (0.36, 0.36, 0.32), "pierre_taille", 0.03)
        m.boite((x + a, bord, 0.32 + (h1 - 0.42) * 0.5), (0.2, 0.2, h1 - 0.42), "bois_sombre", 0.02)
        for s in (-1, 1):
            if abs(a + s * 0.6) < W * 0.5:
                m.barre((x + a, bord, h1 - 0.75), (x + a + s * 0.6, bord, h1 - 0.1), 0.06, "bois_sombre", 4)
    m.boite((x, bord, h1 - 0.03), (W2, 0.22, 0.2), "bois_sombre", 0.02)
    for i in range(7):
        q = x - W * 0.5 + 0.15 + (W - 0.3) * i / 6
        m.boite((q, y2 - D2 * 0.5 + saillie * 0.5, h1 - 0.02), (0.13, saillie, 0.13), "bois_sombre", 0.01)
    for e in range(etages):
        if e:
            _corbeaux(m, x, y2 - D2 * 0.5, W2, z, 0.26, 6)
            y2, D2 = y2 - 0.11, D2 + 0.22
        _etage(m, x, y2, W2, D2, z, 2.2 if e == 0 else 2.05, 2 + 6 * e, volets=False)
        z += 2.2 if e == 0 else 2.05
    ht = 3.95
    for s in (-1, 1):
        _pignon(m, x, y2 + s * D2 * 0.5, W2, z, ht, s)
    E = cotes(x, y2, W2, D2)
    p.fen(m, E[0], 0.0, z + ht * 0.14, 0.6, 0.8, "bois_sombre", ep=0.16, bord=0.08, croix=(1, 1), piece=9)
    p.toit(m, x, y2, W2, D2, z, ht, "tuile_ocre", 0.32, 0.17, "Y")
    _rives(m, x, y2, W2, D2, z, ht, 0.32)
    _enseigne(m, 1.5, bord + 0.05, h1 + 1.7, "pain")
    _maison(m, 3.16, -1.85, 3.44, 5.3, h1, 2.1, 2.7, 0.35, 0.95, -0.65, True, "lin", etages=etages, etal=1.35)
    # Le four, sa voûte, sa cheminée et son bois.
    m.boite((-1.5, 3.05, 0.5), (2.3, 1.9, 1.0), "moellons", 0.04)
    m.revolution([(1.0, 0.0), (0.98, 0.3), (0.78, 0.72), (0.42, 0.98), (0.0, 1.05)], (-1.5, 3.1, 0.98), "torchis", 16)
    m.boite((-0.42, 3.1, 1.35), (0.16, 0.72, 0.62), "brique_rouge", 0.03)
    m.boite((-0.33, 3.1, 1.3), (0.04, 0.48, 0.42), "ombre")
    _cheminee(m, -2.15, 3.35, 1.4, 3.7, 0.5)
    p.tas_bois(m, r, 1.3, 3.7, 1.7, True, 90)
    m.barre((0.35, 2.35, 0.1), (0.05, 2.5, 2.0), 0.028, "bois_taille", 5)                    # la pelle à pain
    m.boite((0.02, 2.52, 2.12), (0.3, 0.04, 0.34), "bois_taille", 0.01)
    # Les sacs de farine sous un appentis, et la charrette à bras.
    for (a, b, c) in ((3.0, 3.2, 0.05), (3.55, 3.35, 0.05), (3.2, 3.8, 0.05), (3.25, 3.45, 0.5)):
        _sac(m, r, a, b, c, 0.31)
    for (a, b) in ((2.4, 2.5), (4.5, 2.5), (2.4, 4.5), (4.5, 4.5)):
        m.boite((a, b, 1.05), (0.13, 0.13, 2.1), "bois_sombre", 0.02)
    m.loft([[(q, 2.15, 1.98), (q, 4.75, 2.42), (q, 4.75, 2.54), (q, 2.15, 2.1)] for q in (2.1, 4.8)], "tuile_ocre")
    for (a, b) in ((4.35, 1.45), (3.7, 1.35)):
        _tonneau(m, a, b)
    p.panier(m, 2.5, 1.4, 0.3, 0.34, "chaume")


def drapier_etage(m, d, r):
    drapier(m, d, r, 2)


def boulanger_etage(m, d, r):
    boulanger(m, d, r, 2)


# --- La foire ---------------------------------------------------------------------------------------------------------

def _etal(m, r, toile, quoi):
    """Étal de foire : quatre perches, un toit de toile à deux pans, le comptoir et les réserves derrière."""
    for a in (-1.15, 1.15):
        for b in (-0.75, 0.75):
            m.barre((a, b, 0.0), (a, b, 2.05), 0.045, "bois_taille", 5)
        m.barre((a, 0.0, 2.72), (a, 0.75, 2.05), 0.032, "bois_taille", 4)
        m.barre((a, 0.0, 2.72), (a, -0.75, 2.05), 0.032, "bois_taille", 4)
    m.barre((-1.3, 0.0, 2.72), (1.3, 0.0, 2.72), 0.04, "bois_taille", 5)
    _raies(m, -1.3, 1.3, 0.0, 2.76, -0.98, 1.98, toile, 8)
    e = 2.6 / 8
    for k in range(8):                                                              # l'autre pan
        a, b, mat = -1.3 + e * k, -1.3 + e * (k + 1), toile if k % 2 == 0 else "lin"
        m.face([(b, 0.98, 1.98), (a, 0.98, 1.98), (a, 0.0, 2.76), (b, 0.0, 2.76)], mat, (0, 0, 1))
        m.face([(b, 0.98, 1.96), (a, 0.98, 1.96), (a, 0.0, 2.74), (b, 0.0, 2.74)], mat, (0, 0, -1))
    m.boite((0, -0.5, 0.82), (2.4, 0.7, 0.07), "bois_taille", 0.015)
    for (q, s) in ((-0.852, -1), (-0.848, 1)):
        m.face([(-1.18, q, 0.12), (1.18, q, 0.12), (1.18, q, 0.8), (-1.18, q, 0.8)], toile, (0, s, 0))
    if quoi == "draps":
        _draps(m, 0.0, -0.5, 0.855, 6, 0.5)
        for (a, t) in ((-0.8, "guede"), (0.0, "enduit_rouge"), (0.8, "lin")):          # pièces déployées sur la barre du fond
            m.barre((a - 0.36, 0.72, 1.72), (a + 0.36, 0.72, 1.72), 0.03, "bois_taille", 4)
            for (q, s) in ((0.71, -1), (0.73, 1)):
                m.face([(a - 0.33, q, 0.7), (a + 0.33, q, 0.7), (a + 0.33, q, 1.72), (a - 0.33, q, 1.72)], t, (0, s, 0))
    elif quoi == "vivres":
        for (k, c) in enumerate(("baie", "chaume", "feuillage_clair", "enduit_ocre", "tuile_ocre")):
            p.panier(m, -0.92 + 0.46 * k, -0.5, 0.2, 0.2, c, z=0.855)
        for (a, b) in ((-0.8, 0.35), (-0.25, 0.45)):
            _sac(m, r, a, b, 0.0)
        _tonneau(m, 0.7, 0.4, z=0.0)
    else:                                                                            # pots, cuivres
        for k in range(7):
            q, h = -0.96 + 0.32 * k, (0.42, 0.3, 0.5)[k % 3]
            m.revolution([(h * 0.18, 0), (h * 0.36, h * 0.4), (h * 0.3, h * 0.75), (h * 0.14, h * 0.86), (h * 0.2, h)], (q, -0.5 + 0.12 * (k % 2), 0.855), ("argile", "cuivre", "bronze")[k % 3], 10)
        _coffre(m, -0.6, 0.4, 0.0, 0.9, 0.0)
        _coffre(m, 0.55, 0.4, 0.0, 0.9, 0.0)


def etal(m, d, r):
    _etal(m, r, "camp", "draps")


def etal_b(m, d, r):
    _etal(m, r, "guede", "vivres")


def etal_c(m, d, r):
    _etal(m, r, "enduit_rouge", "pots")


def mat_foire(m, d, r):
    """Le mât de la foire : sa bannière, et des fanions tendus vers huit piquets."""
    m.boite((0, 0, 0.14), (0.9, 0.9, 0.28), "pierre_taille", 0.04)
    m.barre((0, 0, 0.2), (0, 0, 7.4), 0.1, "bois_taille", 8, 0.05)
    m.sphere((0, 0, 7.45), 0.12, "bronze", 8, 6)
    p.banniere(m, 0.42, 0.0, 7.1, 0.8, 1.7, (0, -1))
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        q = (math.cos(a) * 4.2, math.sin(a) * 4.2)
        m.barre((q[0], q[1], 0.0), (q[0], q[1], 2.9), 0.04, "bois_taille", 5)
        p.fanions(m, (0, 0, 6.6), (q[0], q[1], 2.85), 9, 0.3, ("camp", "lin", "guede", "enduit_ocre")[k % 4])

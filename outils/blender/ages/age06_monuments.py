# Âge VI, Révolution industrielle : les trois monuments qui prennent la place de ceux de l'Âge V, sur le même terrain. La
# Préfecture (l'hôtel de ville), la Halle aux grains (la Ferme royale), le Grand magasin (la Bourse). Façade vers -Y.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age03_zones import _ble
from age04_batir import _sac
from age04_commerce import _raies
from age05_industrie import _roue
from age05_ville import _buis, _cadran
from age06_ville import (BLANC, BRIQUE, FER, PEINT, PIERRE, _balcon, _comble, _cordon, _corniche, _corps, _devanture, _fenetre, _grille, _lanterne,
                         _mansarde, _marquise, _porte_charretiere, _reverbere, _souche, _sur)
from commun import cotes


def _colonne(m, x, y, z, h, r=0.17):
    m.boite((x, y, z + 0.1), (r * 2.9, r * 2.9, 0.2), PIERRE, 0.02)
    m.cylindre((x, y, z + 0.2 + (h - 0.45) * 0.5), r, h - 0.45, PIERRE, 12, r * 0.85)
    m.revolution([(r * 0.86, 0.0), (r * 1.3, 0.16), (r * 1.3, 0.2)], (x, y, z + h - 0.25), PIERRE, 12)
    m.boite((x, y, z + h - 0.03), (r * 2.9, r * 2.9, 0.1), PIERRE, 0.01)


def _dome_carre(m, x, y, z, l, prof, h, mat="zinc", n=8):
    """Dôme à quatre pans bombés, comme sur les pavillons du Second Empire ; une terrasse de fer au sommet."""
    s = []
    for i in range(n + 1):
        t = i / n
        k = 1.0 - 0.52 * (1.0 - math.cos(t * math.pi * 0.5)) - 0.1 * t
        (a, b) = (l * 0.5 * k, prof * 0.5 * k)
        s.append([(x - a, y - b, z + h * t), (x + a, y - b, z + h * t), (x + a, y + b, z + h * t), (x - a, y + b, z + h * t)])
    m.loft(s, mat)
    for j in range(4):                                                               # les arêtes
        for i in range(n):
            m.barre(s[i][j], s[i + 1][j], 0.07, PIERRE if mat == "ardoise" else mat, 4)
    (a, b) = (s[-1][1][0] - x, s[-1][2][1] - y)
    m.boite((x, y, z + h + 0.05), (a * 2 + 0.2, b * 2 + 0.2, 0.12), PIERRE, 0.02)
    for (q, w) in (((-a, -b), (a, -b)), ((a, -b), (a, b)), ((a, b), (-a, b)), ((-a, b), (-a, -b))):
        _crete(m, (x + q[0], y + q[1]), (x + w[0], y + w[1]), z + h + 0.1)
    return (a, b)


def _crete(m, a, b, z, h=0.42):
    """Crête de fonte, au sommet d'un toit."""
    L = math.dist(a, b)
    n = max(2, int(L / 0.24))
    P = lambda t, q: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, q)
    for q in (z + 0.05, z + h * 0.62):
        m.barre(P(0, q), P(1, q), 0.018, FER, 4)
    for i in range(n + 1):
        m.barre(P(i / n, z), P(i / n, z + h), 0.018, FER, 4, 0.004)


def _drapeau(m, x, y, z, h=2.0, l=1.1):
    m.barre((x, y, z), (x, y, z + h), 0.04, FER, 6, 0.025)
    m.sphere((x, y, z + h), 0.08, "bronze", 7, 5)
    for s in (-1, 1):
        m.face([(x, y + 0.006 * s, z + h - 0.12), (x + l * 0.5, y + 0.1 + 0.006 * s, z + h - 0.18), (x + l * 0.5, y + 0.1 + 0.006 * s, z + h - 0.84), (x, y + 0.006 * s, z + h - 0.78)], "camp", (0, s, 0))
        m.face([(x + l * 0.5, y + 0.1 + 0.006 * s, z + h - 0.18), (x + l, y - 0.02 + 0.006 * s, z + h - 0.12), (x + l, y - 0.02 + 0.006 * s, z + h - 0.78), (x + l * 0.5, y + 0.1 + 0.006 * s, z + h - 0.84)], "camp", (0, s, 0))


# --- La Préfecture ----------------------------------------------------------------------------------------------

def prefecture(m, d, r):
    """La ville se dirige d'ici : un corps de brique et de pierre, trois pavillons aux dômes de zinc, l'horloge, la grille
    dorée sur la place. Le feu et le mât restent où ils étaient."""
    p.sol(m, r, 8.8, 8.4, "sol", irreg=0.05)
    _dallage(m, r, 8.3, 8.0)
    x, y, W, D = 0.0, 4.55, 16.6, 5.6
    f = y - D * 0.5
    z0, h1, h2 = 0.45, 3.5, 3.4
    m.boite((x, y, z0 * 0.5), (W + 0.3, D + 0.5, z0), PIERRE, 0.04)
    _corps(m, x, y, W, D, z0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for k in range(6):
        _sur(m, C[0], 0.0, z0 + 0.5 + 0.5 * k, W, 0.022, 0.02, 0.03, "ombre")
    z1 = z0 + h1
    _corps(m, x, y, W, D, z1, h2)
    _cordon(m, x, y, W, D, z1 + 0.05, 0.12, 0.24)
    travees = (-4.85, -3.35, 3.35, 4.85)
    for (k, t) in enumerate(travees):
        p.fen(m, C[0], t, z0 + 0.95, 0.95, 1.85, BLANC, ep=0.08, bord=0.08, croix=(1, 2), piece=3 * k + 1, appui=PIERRE)
        _sur(m, C[0], t, z0 + 3.0, 0.26, 0.42, 0.12, 0.13, PIERRE)
        _fenetre(m, C[0], t, z1 + 0.7, 1.0, 1.95, 4 * k + 2, True)
    for t in (-5.6, -4.1, -2.6, 2.6, 4.1, 5.6):
        _sur(m, C[0], t, z1 + h2 * 0.5, 0.36, h2, 0.1, 0.12, PIERRE)
        _sur(m, C[0], t, z1 + h2 - 0.5, 0.48, 0.2, 0.15, 0.16, PIERRE)
    for i in range(8):
        t = -7.2 + 14.4 * i / 7
        p.fen(m, C[1], t, z0 + 0.95, 0.95, 1.75, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=i + 3, appui=PIERRE)
        _fenetre(m, C[1], t, z1 + 0.7, 0.95, 1.85, 2 * i + 1)
    z2 = z1 + h2
    _corniche(m, x, y, W, D, z2 + 0.08, 30, 0.24)
    zt = _comble(m, x, y, W - 4.4, D, z2 + 0.16, 2.1, 0.6)
    _crete(m, (-W * 0.5 + 2.4, y), (W * 0.5 - 2.4, y), zt + 0.62, 0.4)
    for (i, t) in enumerate(travees):
        _mansarde(m, t, f + 0.12, z2 + 0.22, 0.75, 1.15, 5 * i + 2, True)
    for i in range(5):
        _mansarde_arriere(m, -5.6 + 2.8 * i, y + D * 0.5, z2 + 0.22, i)
    for (t, q) in ((-2.75, 0.9), (2.75, 0.9), (-5.4, 0.9), (5.4, 0.9)):
        _souche(m, x + t, y + q, zt - 0.2, zt + 1.7, 1.5, 4, 0.6)
    # Les deux pavillons des bouts, en avant, plus hauts, sous leur dôme carré.
    for s in (-1, 1):
        px, py, l, dp = x + s * 7.05, y - 0.25, 3.4, 6.3
        m.boite((px, py, z0 * 0.5), (l + 0.24, dp + 0.24, z0), PIERRE, 0.04)
        _corps(m, px, py, l, dp, z0, h1, PIERRE)
        _corps(m, px, py, l, dp, z1, h2 + 0.5)
        P = cotes(px, py, l, dp)
        _cordon(m, px, py, l, dp, z1 + 0.05, 0.14, 0.26)
        for t in (-1.55, 1.55):
            _sur(m, P[0], t, z1 + (h2 + 0.5) * 0.5, 0.34, h2 + 0.5, 0.08, 0.1, PIERRE)
        p.fen(m, P[0], 0.0, z0 + 0.85, 1.35, 2.0, BLANC, ep=0.08, bord=0.09, croix=(1, 2), piece=6 + s, appui=PIERRE)
        _sur(m, P[0], 0.0, z0 + 3.02, 0.3, 0.44, 0.13, 0.14, PIERRE)
        p.fen(m, P[0], 0.0, z1 + 0.4, 1.35, 2.35, BLANC, ep=0.08, bord=0.09, croix=(1, 2), piece=11 + s)
        _balcon(m, P[0], 0.0, z1 + 0.28, 2.2, 0.5, 2)
        g = [(-1.05, z1 + 3.0), (1.05, z1 + 3.0), (0.0, z1 + 3.55)]
        m.loft([[commun._P(P[0], a, b, e) for (a, b) in g] for e in (0.0, 0.16)], PIERRE)
        for t in (-1.9, 0.0, 1.9):
            c = P[2 if s < 0 else 3]
            p.fen(m, c, t, z0 + 0.95, 0.9, 1.75, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=int(t) + 8, appui=PIERRE)
            _fenetre(m, c, t, z1 + 0.75, 0.95, 1.95, int(t) + 4)
        zp = z1 + h2 + 0.5
        _corniche(m, px, py, l, dp, zp + 0.08, 6, 0.24)
        _dome_carre(m, px, py, zp + 0.16, l + 0.1, dp + 0.1, 3.1)
        _mansarde(m, px, py - dp * 0.5 + 0.02, zp + 0.24, 0.85, 1.3, 7, True, prof=1.3)
    # Le pavillon du milieu : le perron, les colonnes, le balcon des discours, l'horloge.
    lx, dx = 4.9, 6.7
    cy = y - 0.35
    fc = cy - dx * 0.5
    m.boite((x, cy, z0 * 0.5), (lx + 0.24, dx + 0.24, z0), PIERRE, 0.04)
    _corps(m, x, cy, lx, dx, z0, h1, PIERRE)
    _corps(m, x, cy, lx, dx, z1, h2 + 0.9, PIERRE)
    M = cotes(x, cy, lx, dx)
    for k in range(3):
        m.boite((x, fc - 1.05 - 0.34 * k, z0 - 0.08 - 0.14 * k), (lx + 0.3 + 0.5 * k, 0.4, 0.14), PIERRE, 0.02)
    m.boite((x, fc - 0.5, z0 * 0.5), (lx + 0.1, 1.0, z0), PIERRE, 0.02)
    for (k, t) in enumerate((-1.5, 0.0, 1.5)):                                       # trois portes vitrées
        _sur(m, M[0], t, z0 + 1.45, 1.0, 2.9, 0.04, 0.05, "ombre")
        for e in (-1, 1):
            _sur(m, M[0], t + e * 0.24, z0 + 0.45, 0.42, 0.85, 0.07, 0.04, "bois_sombre")
            commun.vitre_sur_cote(m, M[0], t + e * 0.24, z0 + 1.55, 0.4, 1.3, 0.06, "vitre_fenetre", 2 * k + 5)
        commun.vitre_sur_cote(m, M[0], t, z0 + 2.55, 0.9, 0.55, 0.06, "vitre_fenetre", 3 * k + 1)
        commun.cadre(m, M[0], t, z0 + 1.45, 1.0, 2.9, 0.14, 0.0, 0.1, PIERRE)
        p.fen(m, M[0], t, z1 + 0.35, 0.95, 2.4, BLANC, ep=0.08, bord=0.09, croix=(1, 2), piece=4 * k + 9)
        _sur(m, M[0], t, z1 + 3.0, 1.3, 0.24, 0.12, 0.13, PIERRE)
    for t in (-2.2, -0.75, 0.75, 2.2):
        _colonne(m, x + t, fc - 0.7, z0, h1 - 0.12, 0.17)
        _sur(m, M[0], t, z1 + (h2 + 0.9) * 0.5, 0.3, h2 + 0.9, 0.12, 0.14, PIERRE)
    m.boite((x, fc - 0.5, z1 + 0.02), (lx + 0.2, 1.05, 0.3), PIERRE, 0.03)
    for (a, b) in (((-lx * 0.5, fc - 0.94), (lx * 0.5, fc - 0.94)), ((-lx * 0.5, fc), (-lx * 0.5, fc - 0.94)), ((lx * 0.5, fc), (lx * 0.5, fc - 0.94))):
        _garde(m, a, b, z1 + 0.16)
    for s in (-1, 1):
        p.banniere(m, x + s * 1.48, fc - 1.02, z1 + 0.12, 0.7, 1.7)
    zc = z1 + h2 + 0.9
    _corniche(m, x, cy, lx, dx, zc + 0.08, 9, 0.28)
    m.boite((x, fc + 0.3, zc + 1.05), (2.9, 0.9, 1.9), PIERRE, 0.03)                   # l'horloge, devant le dôme
    H = cotes(x, fc + 0.3, 2.9, 0.9)
    _cadran(m, H[0], 0.0, zc + 1.05, 0.72)
    for s in (-1, 1):
        _sur(m, H[0], s * 1.22, zc + 1.05, 0.3, 1.9, 0.1, 0.12, PIERRE)
        m.revolution([(0.2, 0.0), (0.12, 0.1), (0.24, 0.32), (0.26, 0.5), (0.1, 0.62), (0.0, 0.8)], (x + s * 2.1, fc + 0.3, zc + 0.16), PIERRE, 9)
    g = [(-1.62 + 3.24 * i / 10, zc + 2.0 + 0.62 * math.sin(math.pi * i / 10)) for i in range(11)]
    m.loft([[commun._P(H[0], a, b, e) for (a, b) in g] for e in (-0.5, 0.18)], PIERRE)
    (a, b) = _dome_carre(m, x, cy + 0.2, zc + 0.16, lx - 0.1, dx - 0.6, 4.0)
    m.boite((x, cy + 0.2, zc + 4.55), (1.2, 1.2, 0.7), PIERRE, 0.03)                  # le lanternon et la cloche
    for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.cylindre((x + i * 0.45, cy + 0.2 + j * 0.45, zc + 5.5), 0.07, 1.25, PIERRE, 7)
    m.revolution([(0.32, 0.0), (0.26, 0.14), (0.2, 0.36), (0.13, 0.5), (0.0, 0.54)], (x, cy + 0.2, zc + 5.35), "bronze", 11)
    m.revolution([(0.78, 0.0), (0.78, 0.12), (0.6, 0.4), (0.24, 0.72), (0.1, 0.9), (0.0, 1.0)], (x, cy + 0.2, zc + 6.1), "zinc", 12)
    _drapeau(m, x, cy + 0.2, zc + 7.0, 2.1, 1.2)
    # Devant : le foyer au même endroit, dans une vasque de fonte ; le mât du joueur ; la fontaine, les réverbères, la grille.
    m.revolution([(1.2, 0.0), (1.2, 0.12), (1.0, 0.18), (1.0, 0.26)], (0, -4.3, 0.05), PIERRE, 20)
    m.revolution([(0.6, 0.0), (0.7, 0.05), (1.0, 0.3), (1.12, 0.36), (1.12, 0.42), (0.92, 0.42), (0.84, 0.2)], (0, -4.3, 0.12), FER, 20)
    m.cylindre((0, -4.3, 0.2), 0.9, 0.08, "cendre", 16)
    for i in range(5):
        a, b = p.pol(0, -4.3, 0.62, 72 * i + 20)
        m.barre((a, b, 0.28), (0, -4.3, 0.76), 0.06, "bois_taille", 5)
    m.boite((4.6, -4.0, 0.2), (1.4, 1.4, 0.4), PIERRE, 0.05)
    m.boite((4.6, -4.0, 0.62), (0.9, 0.9, 0.5), PIERRE, 0.05)
    m.barre((4.6, -4.0, 0.8), (4.6, -4.0, 6.6), 0.09, FER, 9, 0.05)
    m.sphere((4.6, -4.0, 6.7), 0.14, "bronze", 10, 7)
    m.barre((4.6, -4.0, 6.0), (6.0, -4.0, 6.0), 0.045, FER, 6)
    m.barre((4.6, -4.0, 5.4), (5.3, -4.0, 5.95), 0.035, FER, 5)
    p.banniere(m, 5.35, -4.0, 5.96, 1.2, 2.4)
    fx, fy = -5.2, -3.9                                                              # la fontaine de fonte
    m.revolution([(1.6, 0.0), (1.65, 0.1), (1.5, 0.2), (1.55, 0.5), (1.65, 0.58), (1.38, 0.6), (1.32, 0.2)], (fx, fy, 0.05), PIERRE, 20)
    m.cylindre((fx, fy, 0.48), 1.36, 0.03, "eau", 20)
    m.revolution([(0.4, 0.0), (0.26, 0.2), (0.14, 0.5), (0.2, 0.9), (0.12, 1.1), (0.75, 1.4), (0.85, 1.5), (0.7, 1.5), (0.1, 1.34), (0.1, 1.9), (0.4, 2.1), (0.46, 2.16), (0.08, 2.12), (0.0, 2.6)], (fx, fy, 0.2), FER, 16)
    m.cylindre((fx, fy, 1.68), 0.72, 0.02, "eau", 14)
    for (a, b) in ((-2.7, -6.9), (2.7, -6.9), (-7.9, -1.3), (7.9, -1.3)):
        _reverbere(m, a, b)
    for s in (-1, 1):
        _grille(m, (s * 2.6, -8.2), (s * 8.55, -8.2), 1.75, 0.22, 0.42)
        m.boite((s * 2.6, -8.2, 1.0), (0.5, 0.5, 2.0), PIERRE, 0.03)
        m.revolution([(0.2, 0.0), (0.12, 0.08), (0.24, 0.3), (0.2, 0.46), (0.0, 0.62)], (s * 2.6, -8.2, 2.0), PIERRE, 9)
        m.boite((s * 8.55, -8.2, 0.9), (0.4, 0.4, 1.8), PIERRE, 0.03)
        for k in range(3):                                                           # les vantaux, ouverts sur la place
            for q in range(3):
                m.barre((s * 2.35, -8.0 + 0.2 * (3 * k + q), 0.15), (s * 2.35, -8.0 + 0.2 * (3 * k + q), 1.7 + 0.04 * (3 * k + q)), 0.016, FER, 4)
        for h in (0.3, 1.5):
            m.barre((s * 2.35, -8.1, h), (s * 2.35, -6.35, h), 0.024, FER, 4)
        for b in (-7.2, -5.9):
            _buis(m, r, s * 7.9, b, 0.45)
        m.boite((s * 2.5, -5.6, 0.5), (1.6, 0.46, 0.08), "bois_taille", 0.02, s * 0.9)
        for e in (-1, 1):
            m.boite((s * 2.5 + e * 0.55 * math.cos(0.9), -5.6 + s * e * 0.55 * math.sin(0.9), 0.24), (0.1, 0.4, 0.44), FER, 0.02, s * 0.9)


def _garde(m, a, b, z, h=0.95, pas=0.17):
    """Garde-corps de fonte."""
    L = math.dist(a, b)
    n = max(2, int(L / pas))
    P = lambda t, q: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, q)
    for q in (z + 0.08, z + h):
        m.barre(P(0, q), P(1, q), 0.03, FER, 4)
    for i in range(n + 1):
        m.barre(P(i / n, z), P(i / n, z + h), 0.014, FER, 4)


def _mansarde_arriere(m, x, g, z, k):
    m.boite((x, g - 0.4, z + 0.75), (1.1, 0.8, 1.5), "zinc", 0.01)
    p.fen(m, cotes(x, g - 0.4, 1.1, 0.8)[1], 0.0, z + 0.2, 0.7, 1.05, BLANC, ep=0.06, bord=0.06, croix=(1, 1), piece=3 * k + 1)


# --- La Halle aux grains ----------------------------------------------------------------------------------------

def halle_aux_grains(m, d, r):
    """La réserve de la zone agricole : la grande halle de brique, ses arches ouvertes sur la rue, sa verrière de fer, et la
    tour de l'élévateur qui monte le grain."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D, h = -1.35, 7.25, 6.6, 4.3
    y = -4.8 + D * 0.5
    f = y - D * 0.5
    _corps(m, x, y + 0.2, W, D - 0.4, 0.0, h)
    m.boite((x, y, 0.2), (W, D + 0.06, 0.4), PIERRE, 0.03)
    C = cotes(x, y + 0.2, W, D - 0.4)
    n, w = 3, W / 3
    for i in range(n):                                                               # les arches : on voit le grain
        t = -W * 0.5 + w * (i + 0.5)
        (l, zi) = (w - 0.55, 2.35)
        g = [(-l * 0.5, 0.4)] + [(-l * 0.5 * math.cos(math.pi * k / 10), zi + l * 0.42 * math.sin(math.pi * k / 10)) for k in range(11)] + [(l * 0.5, 0.4)]
        m.face([commun._P(C[0], t + a, b, 0.03) for (a, b) in g], "ombre", (0, -1, 0))
        for (a, b) in zip(g[1:], g[2:-1]):
            m.barre(commun._P(C[0], t + a[0], a[1], 0.06), commun._P(C[0], t + b[0], b[1], 0.06), 0.13, PIERRE, 4)
        _sur(m, C[0], t, zi + l * 0.42 + 0.06, 0.28, 0.46, 0.22, 0.22, PIERRE)
        for k in range(1, 6):                                                        # l'éventail de fer et de verre
            a = math.pi * k / 6
            m.barre(commun._P(C[0], t, zi, 0.06), commun._P(C[0], t - l * 0.5 * math.cos(a), zi + l * 0.42 * math.sin(a), 0.06), 0.022, FER, 4)
        _sur(m, C[0], t, zi, l, 0.08, 0.1, 0.07, FER)
        if i != 1:
            m.revolution([(l * 0.42, 0.0), (l * 0.3, 0.42), (l * 0.12, 0.8), (0.0, 0.92)], (x + t, f + 0.42, 0.4), "chaume", 12)   # le tas de grain
        else:
            for (a, b, c) in ((-0.55, 0.0, 0.4), (0.02, 0.0, 0.4), (0.58, 0.0, 0.4), (-0.28, 0.0, 0.88), (0.3, 0.0, 0.88), (0.0, 0.0, 1.34)):
                _sac(m, r, x + t + a, f + 0.12 + b, c, 0.32)
    for i in range(n + 1):
        t = min(W * 0.5 - 0.22, max(0.22 - W * 0.5, -W * 0.5 + w * i))
        _sur(m, C[0], t, h * 0.5, 0.44, h, 0.18, 0.2, BRIQUE)
        _sur(m, C[0], t, 0.35, 0.54, 0.7, 0.24, 0.26, PIERRE)
        _sur(m, C[0], t, h - 0.3, 0.54, 0.18, 0.24, 0.26, PIERRE)
    for i in range(4):
        t = -W * 0.5 + W * (i + 0.5) / 4
        p.fen(m, C[1], t, 1.1, 1.15, 2.1, "metal_sombre", "vitre", ep=0.07, bord=0.07, croix=(2, 3), piece=3 * i + 2, appui=PIERRE)
    for i in range(3):
        p.fen(m, C[2], -1.9 + 1.9 * i, 1.1, 1.1, 2.1, "metal_sombre", "vitre", ep=0.07, bord=0.07, croix=(2, 3), piece=5 * i + 1, appui=PIERRE)
    _corniche(m, x, y + 0.1, W - 0.02, D - 0.2, h + 0.06, 13, 0.16)
    # Le toit de zinc, et la verrière qui court au-dessus.
    b = D * 0.5 - 0.1
    zl = h + 1.25
    q0, q1 = x - W * 0.5 + 0.02, x + W * 0.5 - 0.02
    for s in (-1, 1):
        m.loft([[(q, y + s * b, h + 0.12), (q, y + s * 1.15, zl), (q, y + s * 1.15, zl + 0.1), (q, y + s * b, h + 0.22)] for q in (q0, q1)], "zinc")
        for i in range(7):
            t = q0 + 0.2 + (q1 - q0 - 0.4) * (i + 0.5) / 7
            V = (t, y + s * 1.15, 1.0, "X", 0.0, float(s))
            commun.vitre_sur_cote(m, V, 0.0, zl + 0.5, (q1 - q0 - 0.4) / 7 - 0.05, 0.75, 0.02, "vitre")
        for i in range(8):
            t = q0 + 0.2 + (q1 - q0 - 0.4) * i / 7
            m.boite((t, y + s * 1.15, zl + 0.5), (0.07, 0.08, 0.9), FER)
        m.boite((x, y + s * 1.15, zl + 0.93), (W - 0.3, 0.12, 0.1), FER)
        m.loft([[(q, y + s * 1.3, zl + 0.95), (q, y, zl + 1.6), (q, y, zl + 1.68), (q, y + s * 1.3, zl + 1.03)] for q in (q0 + 0.1, q1 - 0.1)], "zinc")
    for s in (-1, 1):                                                                # les pignons de brique
        q = x + s * (W * 0.5 - 0.12)
        m.loft([[(q + a, yy, zz) for (yy, zz) in ((y - b, h), (y + b, h), (y + 1.2, zl + 0.95), (y, zl + 1.62), (y - 1.2, zl + 0.95))] for a in (-0.12, 0.12)], BRIQUE)
        for e in (-1, 1):
            m.barre((q, y + e * (b + 0.05), h + 0.2), (q, y + e * 1.25, zl + 0.98), 0.12, PIERRE, 4)
            m.barre((q, y + e * 1.3, zl + 0.98), (q, y, zl + 1.75), 0.12, PIERRE, 4)
    m.boite((x, y, zl + 1.72), (W - 0.4, 0.12, 0.1), "zinc")
    # La tour de l'élévateur, contre la halle.
    tx, ty, l, ht = 3.62, -3.45, 2.68, 8.3
    _corps(m, tx, ty, l, l, 0.0, ht)
    m.boite((tx, ty, 0.25), (l + 0.02, l + 0.06, 0.5), PIERRE, 0.03)
    T = cotes(tx, ty, l, l)
    _porte_charretiere(m, T[0], 0.0, 1.35, 2.1)
    for z in (2.75, 5.3):
        _cordon(m, tx, ty, l - 0.02, l, z, 0.07, 0.16)
    for (k, c) in ((0, T[0]), (1, T[1]), (2, T[3])):
        for z in (3.45, 6.0):
            p.fen(m, c, 0.0, z, 0.95, 1.3, "metal_sombre", "vitre", ep=0.07, bord=0.07, croix=(1, 2), piece=3 * k + int(z), appui=PIERRE)
    for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.boite((tx + i * (l * 0.5 - 0.17), ty + j * (l * 0.5 - 0.15), ht * 0.5), (0.36, 0.36, ht), BRIQUE)
    _corniche(m, tx, ty, l, l, ht + 0.06, 6, 0.18)
    g = [(tx + i * (l * 0.5 + 0.1), ty + j * (l * 0.5 + 0.1), ht + 0.14) for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    s = (tx, ty, ht + 1.75)
    for i in range(4):
        (a, c) = (g[i], g[(i + 1) % 4])
        m.face([a, c, s], "zinc", ((a[0] + c[0]) * 0.5 - tx, (a[1] + c[1]) * 0.5 - ty, 0.8))
        m.barre(a, s, 0.05, "zinc", 4)
    m.face(g, "zinc", (0, 0, -1))
    m.barre((tx, ty, ht + 1.6), (tx, ty, ht + 2.5), 0.03, FER, 5)
    for (e, q) in ((-0.005, -1), (0.005, 1)):
        m.face([(tx, ty + e, ht + 2.45), (tx + 0.7, ty + e, ht + 2.25), (tx, ty + e, ht + 2.0)], "camp", (0, q, 0))
    m.boite((tx, ty - l * 0.5 - 0.45, 7.75), (0.2, 0.9, 0.2), FER)                     # la potence, le sac qui monte
    m.barre((tx, ty - l * 0.5 - 0.75, 7.65), (tx, ty - l * 0.5 - 0.75, 5.3), 0.014, "corde", 4)
    _sac(m, r, tx, ty - l * 0.5 - 0.75, 4.75, 0.3)
    m.barre((tx - 0.6, ty + l * 0.5 - 0.3, ht - 0.15), (x + 1.9, y - 0.1, zl + 1.6), 0.16, "zinc", 7)   # la goulotte, vers la halle
    p.banniere(m, x, f - 0.06, h - 0.1, 0.75, 1.15)
    _lanterne(m, C[0], -W * 0.5 + 0.25, 3.1, 0.7)
    # La cour : la bascule, la charrette de sacs, les gerbes.
    m.boite((3.4, 0.1, 0.12), (2.3, 1.7, 0.16), "metal_sombre", 0.02)
    m.boite((4.5, 0.1, 0.85), (0.3, 0.5, 1.5), FER, 0.03)
    m.cylindre((4.33, 0.1, 1.5), 0.24, 0.06, "lin", 14, axe="X")
    for (a, b, c) in ((3.0, -0.2, 0.2), (3.55, -0.15, 0.2), (3.25, -0.18, 0.66)):
        _sac(m, r, a, b, c, 0.32)
    m.boite((-0.6, 3.55, 0.85), (2.4, 1.2, 0.1), "bois_taille", 0.01)
    for e in (-1, 1):
        m.boite((-0.6, 3.55 + e * 0.58, 1.07), (2.4, 0.05, 0.36), PEINT)
        for q in (-1.35, 0.15):
            _roue(m, q, 3.55 + e * 0.74, 0.56, 0.5)
    for (a, b, c) in ((-1.4, 3.3, 0.9), (-0.8, 3.3, 0.9), (-0.2, 3.3, 0.9), (-1.35, 3.8, 0.9), (-0.75, 3.8, 0.9), (-0.15, 3.8, 0.9), (-1.05, 3.55, 1.35), (-0.45, 3.55, 1.35)):
        _sac(m, r, a, b, c, 0.3)
    for (a, b) in ((2.4, 3.9), (2.9, 4.1), (3.4, 3.9), (3.9, 4.1), (-3.9, 3.0), (-4.3, 3.6), (-3.8, 4.1)):
        _ble(m, a, b, 1.0)


# --- Le Grand magasin -------------------------------------------------------------------------------------------

def _verriere(m, x, y, z, a, b, h, n=10, rangs=3):
    """Grande verrière bombée : ses fers, son faîte."""
    P = lambda t, q: (x - a + 2 * a * t, y - b * math.cos(q), z + h * math.sin(q))
    K = 2 * rangs + 2
    for i in range(n):
        for k in range(K):
            (q0, q1) = (math.pi * k / K, math.pi * (k + 1) / K)
            v = (q0 + q1) * 0.5
            m.face([P(i / n, q0), P((i + 1) / n, q0), P((i + 1) / n, q1), P(i / n, q1)], "vitre", (0, -math.cos(v), math.sin(v)))
    for i in range(n + 1):
        for k in range(K):
            m.barre(P(i / n, math.pi * k / K), P(i / n, math.pi * (k + 1) / K), 0.045 if i % 5 == 0 else 0.028, FER, 4)
    for k in range(K + 1):
        m.barre(P(0, math.pi * k / K), P(1, math.pi * k / K), 0.03, FER, 4)
    for (t, s) in ((0.0, -1), (1.0, 1)):                                             # les deux bouts, vitrés
        g = [P(t, math.pi * k / 12) for k in range(13)]
        m.face(g, "vitre", (s, 0, 0))
        for k in range(1, 6):
            q = P(t, math.pi * k / 6)
            m.barre((q[0], y, z), q, 0.028, FER, 4)


def grand_magasin(m, d, r):
    """Le monument du commerce : trois niveaux de fonte et de verre d'un bord à l'autre de l'îlot, deux tourelles, l'entrée
    sous sa marquise, et la verrière qui éclaire les galeries."""
    p.sol(m, r, 6.9, 6.9, "sol", irreg=0.02)
    _dallage(m, r, 6.6, 6.6, 1.3)
    x, y, W, D = 0.0, 0.1, 13.9, 13.4
    f = y - D * 0.5
    h1, h2, h3 = 3.9, 3.2, 2.7
    Z = (0.0, h1, h1 + h2, h1 + h2 + h3)
    _corps(m, x, y, W, D, 0.0, Z[3])
    C = cotes(x, y, W, D)
    m.boite((x, y, 0.2), (W, D + 0.1, 0.4), PIERRE, 0.03)
    baies = (-4.05, 4.05)
    for (k, t) in enumerate(baies):
        _devanture(m, x + t, f - 0.02, 3.5, 2.95, 4, 2 + 5 * k, "bois_sombre", 0.45)
        _raies(m, x + t - 1.8, x + t + 1.8, f - 0.24, 3.05, f - 1.2, 2.5, "camp", 12)
        for (e, (z, h)) in enumerate(((Z[1], h2), (Z[2], h3))):                      # les étages : de verre, entre des fers
            p.fen(m, C[0], t, z + 0.4, 3.35, h - 0.85, "metal_sombre", "vitre", ep=0.12, bord=0.1, croix=(3, 1), piece=3 * k + 6 * e + 1)
            _sur(m, C[0], t, z + 0.24, 3.7, 0.14, 0.18, 0.18, PIERRE)
            for i in range(5):
                m.barre(commun._P(C[0], t - 1.68 + 0.84 * i, z + 0.4, 0.14), commun._P(C[0], t - 1.68 + 0.84 * i, z + h - 0.45, 0.14), 0.045, FER, 6)
    for (e, z) in enumerate(Z[1:3]):
        _cordon(m, x, y, W - 0.02, D, z + 0.04, 0.14, 0.28)
    for t in (-5.98, -2.12, 2.12, 5.98):                                             # les piles de pierre
        _sur(m, C[0], t, Z[3] * 0.5, 0.42, Z[3], 0.2, 0.22, PIERRE)
        for z in Z[1:]:
            _sur(m, C[0], t, z - 0.28, 0.56, 0.22, 0.27, 0.28, PIERRE)
    # L'entrée : une grande arche sur deux étages, la marquise, les noms en lettres de bronze.
    R, zi = 1.55, Z[1] + 1.55
    g = [(-R, 0.1)] + [(-R * math.cos(math.pi * k / 14), zi + R * math.sin(math.pi * k / 14)) for k in range(15)] + [(R, 0.1)]
    _sur(m, C[0], 0.0, Z[2] * 0.5 + 0.1, 3.8, Z[2] + 0.2, 0.12, 0.14, PIERRE)
    m.face([commun._P(C[0], a, b, 0.15) for (a, b) in g], "ombre", (0, -1, 0))
    for (a, b) in zip(g, g[1:]):
        m.barre(commun._P(C[0], a[0], a[1], 0.16), commun._P(C[0], b[0], b[1], 0.16), 0.15, PIERRE, 5)
    for i in range(4):
        t = -1.12 + 0.75 * i
        commun.vitre_sur_cote(m, C[0], t, 1.4, 0.66, 2.3, 0.2, "vitre_fenetre", 3 * i + 2)
        _sur(m, C[0], t, 0.32, 0.66, 0.3, 0.23, 0.04, "bois_sombre")
        commun.vitre_sur_cote(m, C[0], t, 3.95, 0.66, 1.9, 0.2, "vitre_fenetre", 2 * i + 7)
    for i in range(5):
        _sur(m, C[0], -1.5 + 0.75 * i, 2.6, 0.07, 5.0, 0.25, 0.07, FER)
    for k in range(1, 8):
        a = math.pi * k / 8
        m.barre(commun._P(C[0], 0, zi, 0.2), commun._P(C[0], -R * math.cos(a), zi + R * math.sin(a), 0.2), 0.026, FER, 4)
        if k % 2:
            m.sphere(commun._P(C[0], -R * 0.62 * math.cos(a), zi + R * 0.62 * math.sin(a), 0.2), 0.06, "bronze", 6, 4)
    for z in (2.62, 2.98, 5.0):
        _sur(m, C[0], 0.0, z, 3.1, 0.09, 0.26, 0.09, FER)
    _marquise(m, x, f - 0.14, 2.75, 3.9, 1.3)
    _sur(m, C[0], 0.0, Z[2] + 1.35, 3.5, 1.7, 0.16, 0.18, PIERRE)
    for (z, n) in ((Z[2] + 1.65, 9), (Z[2] + 1.05, 13)):
        for i in range(n):
            _sur(m, C[0], (i - (n - 1) * 0.5) * 0.24, z, 0.15, 0.3 if n == 9 else 0.2, 0.2, 0.04, "bronze")
    for s in (-1, 1):
        p.banniere(m, x + s * 2.12, f - 0.38, Z[3] - 0.6, 0.62, 3.0)
        _lanterne(m, C[0], s * 2.12, 3.3, 0.9)
    # Les trois autres côtés, plus simples.
    for k in (1, 2, 3):
        n = 5
        w = (C[k][2] - 0.8) / n
        for i in range(n):
            t = -C[k][2] * 0.5 + 0.4 + w * (i + 0.5)
            for (e, (z, h)) in enumerate(((0.0, h1), (Z[1], h2), (Z[2], h3))):
                if k != 1 and e == 0:
                    continue                                                         # contre le voisin
                p.fen(m, C[k], t, z + (1.1 if e == 0 else 0.55), w - 0.95, h - (1.9 if e == 0 else 1.2), "metal_sombre", "vitre", ep=0.08, bord=0.08, croix=(2, 1), piece=2 * i + 5 * e + k, appui=PIERRE)
    z = Z[3]
    _corniche(m, x, y, W, D, z + 0.08, 24, 0.2)
    m.boite((x, y, z + 0.2), (W - 0.2, D - 0.2, 0.1), "zinc")
    # Le comble de zinc en façade, entre deux tourelles d'angle ; la verrière derrière.
    zt = _comble(m, x, f + 1.5, W - 3.2, 2.9, z + 0.16, 1.9, 0.4, recul=0.45)
    for (i, t) in enumerate((-4.0, -2.4, 2.4, 4.0)):
        _mansarde(m, t, f + 0.12, z + 0.22, 0.8, 1.05, 4 * i + 3, True)
    m.boite((x, f + 0.75, z + 1.6), (3.6, 1.5, 2.9), PIERRE, 0.03)                    # l'horloge
    H = cotes(x, f + 0.75, 3.6, 1.5)
    _cadran(m, H[0], 0.0, z + 1.65, 0.85)
    for s in (-1, 1):
        _sur(m, H[0], s * 1.55, z + 1.6, 0.36, 2.9, 0.12, 0.14, PIERRE)
    g = [(-1.95 + 3.9 * i / 12, z + 3.05 + 0.85 * math.sin(math.pi * i / 12)) for i in range(13)]
    m.loft([[commun._P(H[0], a, b, e) for (a, b) in g] for e in (-1.3, 0.2)], PIERRE)
    _drapeau(m, x, f + 0.75, z + 3.8, 2.0, 1.2)
    for s in (-1, 1):                                                                # les tourelles
        tx, ty = x + s * (W * 0.5 - 1.15), f + 1.15
        m.boite((tx, ty, z + 1.0), (2.3, 2.3, 1.9), PIERRE, 0.03)
        T = cotes(tx, ty, 2.3, 2.3)
        for k in range(4):
            p.fen(m, T[k], 0.0, z + 0.4, 1.0, 1.15, BLANC, ep=0.08, bord=0.08, croix=(1, 1), piece=3 * k + 5)
        _cordon(m, tx, ty, 2.3, 2.3, z + 1.98, 0.14, 0.18)
        _dome_carre(m, tx, ty, z + 2.06, 2.36, 2.36, 2.0)
        m.barre((tx, ty, z + 4.1), (tx, ty, z + 5.2), 0.035, FER, 5)
        m.sphere((tx, ty, z + 5.2), 0.09, "bronze", 7, 5)
    vy = y + 1.75
    m.boite((x, vy, z + 0.7), (10.4, 7.6, 1.0), BRIQUE)
    m.boite((x, vy, z + 1.22), (10.6, 7.8, 0.12), PIERRE, 0.02)
    _verriere(m, x, vy, z + 1.26, 5.0, 3.6, 2.3, 10)
    for s in (-1, 1):
        for q in (-0.5, 4.6):
            _souche(m, x + s * 6.3, y + q, z + 0.2, z + 2.3, 1.4, 4, 0.55)
    for (a, b) in ((-1.95, -6.85), (1.95, -6.85)):
        m.boite((a, b + 0.22, 0.3), (0.5, 0.4, 0.55), PIERRE, 0.03)
        m.boule((a, b + 0.22, 0.86), 0.34, "feuillage_fonce", 1, (1, 0.7, 1.1), 0.05, r)

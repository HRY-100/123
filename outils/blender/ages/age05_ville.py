# Âge V, Renaissance : l'hôtel de ville, la Bourse, la ferme royale, et ce qui se refait rue par rue. Pierre claire ou
# enduit à chaînes de pierre, étages d'aplomb sur la rue, baies en plein cintre, fenêtres à croisée, lucarnes de pierre,
# ardoise en ville et tuile aux champs. Mêmes terrains qu'à l'Âge IV, d'un voisin à l'autre. Façade vers -Y, sur la
# route. Les Techniques de construction ajoutent un étage aux maisons (« _ETAGE »).

import math

import commun
import pieces as p
from age03_cite import _dallage
from age03_zones import _ble, _bois
from age04_batir import _ballot, _coffre, _sac
from age04_commerce import _draps, _enseigne, _raies
from age04_ville import _choux, _tonneau
from commun import cotes

PIERRE, CHAUX, BRIQUE = "pierre_taille", "enduit_chaux", "brique_rouge"


# --- Vocabulaire ------------------------------------------------------------------------------------------------

def _corps(m, x, y, W, D, z, h, mat=PIERRE, harpes=True, derriere=False):
    """Un niveau de mur, et ses chaînes d'angle quand il n'est pas en pierre."""
    m.boite((x, y, z + h * 0.5), (W, D, h), mat, 0.02)
    if not harpes or mat == PIERRE:
        return
    for a in (-1, 1):
        for b in (-1, 1) if derriere else (-1,):
            for k in range(int((h - 0.1) / 0.4)):
                l = 0.52 if k % 2 else 0.34
                m.boite((x + a * (W * 0.5 - l * 0.5 + 0.03), y + b * (D * 0.5 - 0.1), z + 0.24 + 0.4 * k), (l, 0.28, 0.34), PIERRE, 0.02)


def _bandeau(m, x, y, W, D, z, s=0.07, e=0.16):
    m.boite((x, y, z), (W + 2 * s, D + 2 * s, e), PIERRE, 0.02)


def _corniche(m, x, y, W, D, z, s=0.2):
    """Deux ressauts et une rangée de modillons sur la rue."""
    _bandeau(m, x, y, W, D, z - 0.17, s * 0.4, 0.14)
    _bandeau(m, x, y, W, D, z - 0.03, s, 0.14)
    n = max(3, int(W / 0.55))
    for i in range(n):
        m.boite((x - W * 0.5 + W * (i + 0.5) / n, y - D * 0.5 - s * 0.55, z - 0.17), (0.12, s * 0.8, 0.12), PIERRE)


def _fronton(m, c, t, z, l, h, mat=PIERRE, rond=False, ep=0.16):
    """Au-dessus d'une porte ou d'une fenêtre : un triangle, ou un arc."""
    if rond:
        g = [(t - l * 0.5 + l * i / 8, z + h * math.sin(math.pi * i / 8)) for i in range(9)]
    else:
        g = [(t - l * 0.5, z), (t + l * 0.5, z), (t, z + h)]
    m.loft([[commun._P(c, a, b, e) for (a, b) in g] for e in (0.0, ep * 0.7)], mat)
    for (a, b) in zip(g, g[1:]) if rond else ((g[0], g[2]), (g[2], g[1])):
        m.barre(commun._P(c, a[0], a[1], ep * 0.6), commun._P(c, b[0], b[1], ep * 0.6), 0.05, mat, 4)
    commun._piece_sur_cote(m, c, t, z - 0.03, l + 0.12, 0.09, ep + 0.04, ep + 0.04, mat)


def _croisee(m, c, t, z, l=0.8, h=1.35, piece=0, dessus=""):
    """Fenêtre à croisée : meneau et traverse de pierre, appui saillant, un fronton parfois."""
    p.fen(m, c, t, z, l, h, PIERRE, ep=0.12, bord=0.13, croix=(1, 1), piece=piece % 16)
    commun._piece_sur_cote(m, c, t, z - 0.17, l + 0.4, 0.09, 0.18, 0.18, PIERRE)
    if dessus:
        _fronton(m, c, t, z + h + 0.2, l + 0.36, 0.3, rond=dessus == "rond")


def _rang(m, c, z, n, l=0.8, h=1.35, piece=0, frontons=False, marge=0.0):
    """Des croisées régulières sur un côté ; un fronton rond, un pointu."""
    L = c[2] - 2 * marge
    for i in range(n):
        _croisee(m, c, -L * 0.5 + L * (i + 0.5) / n, z, l, h, piece + i * 3, ("" if not frontons else "rond" if i % 2 else "pointu"))


def _cintre(m, c, t, l, h, z=0.05, fond="ombre", ep=0.13):
    """Baie en plein cintre plaquée sur un mur : le fond, les claveaux, les impostes et la clef."""
    R = l * 0.5
    zi = z + h - R
    g = [(-R, z)] + [(-R * math.cos(math.pi * i / 10), zi + R * math.sin(math.pi * i / 10)) for i in range(11)] + [(R, z)]
    m.face([commun._P(c, t + a, b, 0.015) for (a, b) in g], fond, (c[4], c[5], 0))
    for (a, b) in zip(g, g[1:]):
        m.barre(commun._P(c, t + a[0], a[1], 0.02), commun._P(c, t + b[0], b[1], 0.02), ep * 0.75, PIERRE, 4)
    for s in (-1, 1):
        commun._piece_sur_cote(m, c, t + s * R, zi, 0.3, 0.13, ep + 0.06, ep + 0.06, PIERRE)
    commun._piece_sur_cote(m, c, t, z + h + 0.04, 0.24, 0.4, ep + 0.07, ep + 0.07, PIERRE)


def _porte(m, c, t, l=1.0, h=2.2, z=0.06, fronton=True):
    """Porte à panneaux sous une imposte cintrée, entre deux pilastres."""
    _cintre(m, c, t, l + 0.1, h + 0.45, z, "ombre", 0.1)
    commun._piece_sur_cote(m, c, t, z + h * 0.44, l, h * 0.88, 0.06, 0.05, "bois_taille")
    for (i, j) in ((-1, 0), (1, 0), (-1, 1), (1, 1)):
        commun._piece_sur_cote(m, c, t + i * l * 0.24, z + 0.45 + j * 0.9, l * 0.34, 0.66, 0.09, 0.04, "bois_sombre")
    if fronton:
        for s in (-1, 1):
            commun._piece_sur_cote(m, c, t + s * (l * 0.5 + 0.28), z + (h + 0.6) * 0.5, 0.2, h + 0.6, 0.1, 0.12, PIERRE)
        commun._piece_sur_cote(m, c, t, z + h + 0.72, l + 1.0, 0.2, 0.16, 0.16, PIERRE)
        _fronton(m, c, t, z + h + 0.86, l + 0.9, 0.42)


def _lucarne(m, x, y, z, l=0.85, h=1.15, toit="ardoise", prof=1.7, rond=False, piece=11):
    """Lucarne de pierre, d'aplomb sur la façade (plan y) : fenêtre, ailerons, fronton et sa boule."""
    L = l + 0.44
    m.boite((x, y + prof * 0.5, z + (h + 0.4) * 0.5), (L, prof, h + 0.4), PIERRE, 0.02)
    c = cotes(x, y + prof * 0.5, L, prof)[0]
    p.fen(m, c, 0.0, z + 0.22, l, h, PIERRE, ep=0.08, bord=0.09, croix=(1, 1), piece=piece % 16)
    zt = z + h + 0.44
    _fronton(m, c, 0.0, zt, L + 0.16, 0.5, rond=rond)
    p.toit(m, x, y + prof * 0.55, L, prof * 1.1, zt, 0.46, toit, 0.05, 0.07, "Y")
    m.sphere((x, y - 0.05, zt + 0.66), 0.09, PIERRE, 7, 5)
    for s in (-1, 1):
        m.loft([[(x + s * (L * 0.5 + a), y + e, z + b) for (a, b) in ((0.0, 0.0), (0.36, 0.0), (0.3, 0.2), (0.1, 0.36), (0.0, 0.8))] for e in (0.02, 0.16)], PIERRE)


def _souche(m, x, y, z0, z1, l=0.55, prof=1.0, corps=BRIQUE):
    m.boite((x, y, (z0 + z1) * 0.5), (l, prof, z1 - z0), corps, 0.02)
    for (z, s, e) in ((z1 - 0.42, 0.06, 0.1), (z1, 0.1, 0.16)):
        m.boite((x, y, z), (l + 2 * s, prof + 2 * s, e), PIERRE, 0.02)
    for s in (-1, 1):
        m.cylindre((x, y + s * prof * 0.25, z1 + 0.22), 0.13, 0.32, "argile", 8, 0.1)


def _pignons(m, x, y, W, D, z, ht, mat, rampant=PIERRE):
    """Les deux murs de côté sous un toit parallèle à la rue, et leurs rampants."""
    for s in (-1, 1):
        q = x + s * W * 0.5
        m.loft([[(q - s * e, yy, zz) for (yy, zz) in ((y - D * 0.5, z), (y + D * 0.5, z), (y, z + ht))] for e in (0.0, 0.2)], mat)
        for b in (-1, 1):
            m.barre((q - s * 0.1, y + b * (D * 0.5 + 0.05), z + 0.12), (q - s * 0.1, y, z + ht + 0.2), 0.11, rampant, 4)


def _epi(m, x, y, z, h=0.9):
    """Épi de faîtage, en plomb."""
    m.revolution([(0.12, 0.0), (0.05, h * 0.25), (0.11, h * 0.4), (0.04, h * 0.55), (0.0, h)], (x, y, z), "zinc", 7)


def _loggia(m, a, b, z, h, n, ep=0.36, rayon=0.17):
    """Arcades ouvertes de a à b : colonnes, chapiteaux, arcs en plein cintre et mur plein jusqu'à z + h."""
    L = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
    P = lambda t, zz, e: (a[0] + ux * t - uy * e, a[1] + uy * t + ux * e, zz)
    pas = L / n
    R = pas * 0.5 - 0.2
    zi = z + h - R - 0.42
    for i in range(n + 1):
        (x, y, _z) = P(pas * i, 0, 0)
        m.boite((x, y, z + 0.13), (0.5, 0.5, 0.26), PIERRE, 0.03)
        m.cylindre((x, y, (z + 0.26 + zi - 0.2) * 0.5), rayon, zi - 0.2 - z - 0.26, PIERRE, 10, rayon * 0.86)
        m.boite((x, y, zi - 0.1), (0.46, 0.46, 0.2), PIERRE, 0.03)
    for i in range(n):
        t0 = pas * i
        g = [(t0, zi)] + [(t0 + pas * 0.5 - R * math.cos(math.pi * k / 10), zi + R * math.sin(math.pi * k / 10)) for k in range(11)] + [(t0 + pas, zi)]
        for (q, w) in zip(g, g[1:]):
            if w[0] - q[0] > 0.005:
                m.loft([[P(q[0], q[1], e), P(w[0], w[1], e), P(w[0], z + h, e), P(q[0], z + h, e)] for e in (-ep * 0.5, ep * 0.5)], PIERRE)
        m.boite(P(t0 + pas * 0.5, zi + R + 0.12, 0.0), (0.24 * abs(ux) + (ep + 0.12) * abs(uy), 0.24 * abs(uy) + (ep + 0.12) * abs(ux), 0.36), PIERRE, 0.02)


def _balustrade(m, a, b, z, h=0.75):
    L = math.dist(a, b)
    n = max(2, int(L / 0.32))
    P = lambda t, zz: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, zz)
    for (zz, e) in ((z + 0.06, 0.09), (z + h, 0.1)):
        m.barre(P(0, zz), P(1, zz), e, PIERRE, 4)
    for i in range(n + 1):
        m.revolution([(0.05, 0.0), (0.09, 0.2), (0.045, 0.42), (0.06, h - 0.12)], P(i / n, z + 0.1), PIERRE, 6)


def _cadran(m, c, t, z, R=0.5):
    """L'horloge : disque clair, cercle de bronze, douze heures et deux aiguilles."""
    g = [(t + R * math.cos(math.radians(a)), z + R * math.sin(math.radians(a))) for a in range(0, 360, 20)]
    m.face([commun._P(c, a, b, 0.05) for (a, b) in g], "lin", (c[4], c[5], 0))
    for (a, b) in zip(g, g[1:] + g[:1]):
        m.barre(commun._P(c, *a, 0.05), commun._P(c, *b, 0.05), 0.05, "bronze", 4)
    for k in range(12):
        a = math.radians(30 * k)
        m.barre(commun._P(c, t + R * 0.74 * math.cos(a), z + R * 0.74 * math.sin(a), 0.07), commun._P(c, t + R * 0.9 * math.cos(a), z + R * 0.9 * math.sin(a), 0.07), 0.022, "bois_sombre", 4)
    for (a, l) in ((52, 0.52), (150, 0.72)):
        m.barre(commun._P(c, t, z, 0.09), commun._P(c, t + R * l * math.cos(math.radians(a)), z + R * l * math.sin(math.radians(a)), 0.09), 0.03, "fer_forge", 4)


def _campanile(m, x, y, z, l, h, horloge=None):
    """Lanternon de bois et de plomb : la cloche entre ses poteaux, un dôme, une girouette à la couleur du joueur."""
    m.boite((x, y, z + 0.45), (l, l, 0.9), PIERRE, 0.03)
    if horloge:
        _cadran(m, cotes(x, y, l, l)[0], 0.0, z + 0.42, horloge)
    z1 = z + 0.9
    _bandeau(m, x, y, l, l, z1 + 0.05, 0.14, 0.14)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        m.boite((x + a * (l * 0.5 - 0.14), y + b * (l * 0.5 - 0.14), z1 + h * 0.5), (0.24, 0.24, h), PIERRE, 0.02)
    m.revolution([(0.48, 0.0), (0.38, 0.18), (0.3, 0.46), (0.22, 0.64), (0.0, 0.7)], (x, y, z1 + h * 0.3), "bronze", 12)
    m.barre((x - l * 0.45, y, z1 + h * 0.3 + 0.74), (x + l * 0.45, y, z1 + h * 0.3 + 0.74), 0.07, "bois_sombre", 5)
    z2 = z1 + h
    _bandeau(m, x, y, l, l, z2 + 0.06, 0.16, 0.18)
    k = l * 0.72
    m.revolution([(k, 0.0), (k * 0.96, 0.3), (k * 0.72, 0.78), (k * 0.34, 1.12), (k * 0.2, 1.3), (k * 0.2, 1.7), (k * 0.26, 1.76), (0.05, 2.35), (0.0, 2.4)], (x, y, z2 + 0.12), "zinc", 14)
    zt = z2 + 2.45
    m.barre((x, y, zt - 0.1), (x, y, zt + 1.15), 0.035, "fer_forge", 5)
    m.sphere((x, y, zt + 0.16), 0.13, "bronze", 8, 6)
    for (q, s) in ((-0.01, -1), (0.01, 1)):
        m.face([(x, y + q, zt + 1.12), (x + 0.85, y + q, zt + 0.92), (x, y + q, zt + 0.62)], "camp", (0, s, 0))


def _buis(m, r, x, y, R=0.42):
    m.boite((x, y, 0.24), (R * 1.9, R * 1.9, 0.38), PIERRE, 0.04)
    m.boule((x, y, 0.42 + R * 0.8), R, "feuillage_fonce", 1, (1, 1, 1), 0.05, r)


def _parterre(m, x, y, W, D, n=2):
    """Broderie de buis bas autour de carrés de fleurs."""
    for i in range(n):
        q = x - W * 0.5 + W * (i + 0.5) / n
        w = W / n - 0.35
        m.boite((q, y, 0.1), (w - 0.2, D - 0.55, 0.12), "labour", 0.02)
        for (a, b, l, e) in ((q, y - D * 0.5 + 0.17, w, 0.18), (q, y + D * 0.5 - 0.17, w, 0.18), (q - w * 0.5, y, 0.18, D - 0.3), (q + w * 0.5, y, 0.18, D - 0.3)):
            m.boite((a, b, 0.2), (l, e, 0.34), "feuillage_fonce", 0.05)
        for k in range(12):
            a = q + (k % 4 - 1.5) * (w - 0.5) / 4
            b = y + (k // 4 - 1) * (D - 0.8) / 3
            m.boule((a, b, 0.26), 0.1, ("baie", "enduit_ocre", "lin")[(k + i) % 3], 0)
    m.boule((x, y, 0.62), 0.34, "feuillage_fonce", 1, (1, 1, 1.35))


# --- Les maisons ------------------------------------------------------------------------------------------------

def _maison(m, x, W, D, etages, mat, h1=2.95, h2=2.45, h3=2.25, porte=0.0, baie=None, toit="ardoise", ht=2.9, frontons=False, lucarnes=(0.0,), piece=0, y0=-4.86, n=2):
    """Une maison d'aplomb sur la rue, le toit parallèle à elle ; baie : une boutique en plein cintre. Rend le haut du mur."""
    y = y0 + D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    m.boite((x, y, 0.22), (W + 0.02, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    _porte(m, C[0], porte, 0.95, 2.0, fronton=False)
    if baie is not None:
        (t, l) = baie
        _cintre(m, C[0], t, l, 2.3, 0.3)
        (mx, my, _l, _axe, _nx, ny) = C[0]
        m.boite((mx + t, my + ny * 0.14, 0.86), (l + 0.1, 0.42, 0.09), "bois_taille", 0.015)
    for t in (-W * 0.24, W * 0.24):
        p.fen(m, C[1], t, 1.05, 0.7, 1.1, PIERRE, ep=0.1, bord=0.1, croix=(1, 1), piece=(piece + int(t * 3)) % 16)
    z = h1
    for e in range(etages):
        h = h2 if e == 0 else h3
        _corps(m, x, y, W, D, z, h, mat, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02)
        E = cotes(x, y, W, D)
        _rang(m, E[0], z + 0.62, n, 0.8, h - 1.2, piece + e * 5, frontons and e == 0)
        _rang(m, E[1], z + 0.66, n, 0.7, h - 1.25, piece + 7 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    _pignons(m, x, y, W, D, z, ht, mat)
    p.toit(m, x, y, W - 0.44, D, z + 0.1, ht, toit, 0.16, 0.14, "X")
    for (i, t) in enumerate(lucarnes):
        _lucarne(m, x + t, y - D * 0.5 + 0.12, z + 0.1, 0.72, 1.0, toit, 1.7, bool(i % 2), piece + i * 4)
    return z


def logis(m, d, r, etages=1):
    """Deux maisons mitoyennes : l'une de pierre, l'autre d'enduit à chaînes de pierre ; derrière, la cour et son puits."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    za = _maison(m, -2.49, 4.98, 6.2, etages, PIERRE, porte=-1.45, baie=(0.75, 2.1), frontons=True, ht=3.1, piece=2)
    zb = _maison(m, 2.49, 4.98, 5.7, etages, CHAUX, 2.8, 2.3, 2.15, porte=1.45, baie=(-0.75, 2.1), lucarnes=(-1.0, 1.0), ht=2.7, piece=8)
    _souche(m, -0.12, -1.6, za - 0.5, za + 4.0)
    _souche(m, 4.55, -1.9, zb + 0.4, zb + 3.6, 0.5, 0.9)
    _souche(m, -4.55, -1.6, za + 0.4, za + 4.0, 0.5, 0.9)
    m.barre((0.0, -4.86, 4.1), (0.0, -5.85, 4.1), 0.035, "fer_forge", 5)
    p.banniere(m, 0.0, -5.45, 4.08, 0.55, 0.95, (1, 0))
    m.revolution([(0.68, 0.0), (0.7, 0.12), (0.58, 0.18), (0.6, 0.74), (0.7, 0.8), (0.5, 0.82), (0.46, 0.4)], (-1.6, 3.5, 0.05), PIERRE, 14)   # puits
    m.cylindre((-1.6, 3.5, 0.46), 0.48, 0.03, "eau", 12)
    for a in (0, 120, 240):                                                        # sa potence de fer forgé
        q = p.pol(-1.6, 3.5, 0.62, a + 30)
        m.barre((*q, 0.8), (*p.pol(-1.6, 3.5, 0.45, a + 30), 1.9), 0.03, "fer_forge", 5)
        m.barre((*p.pol(-1.6, 3.5, 0.45, a + 30), 1.9), (-1.6, 3.5, 2.35), 0.03, "fer_forge", 5)
    m.barre((-1.6, 3.5, 2.3), (-1.6, 3.5, 1.0), 0.016, "corde", 4)
    p.tas_bois(m, r, 1.3, 3.0, 1.6, True, 90)
    _tonneau(m, 2.9, 2.6)
    _buis(m, r, 3.9, 3.6)
    _buis(m, r, -3.9, 3.6)


def logis_b(m, d, r, etages=1):
    """Un hôtel particulier : brique et pierre, haute toiture à croupes, tourelle d'escalier ; jardin de buis derrière."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    x, W, D = 0.0, 9.96, 5.6
    y = -4.86 + D * 0.5
    h1, z = 2.95, 2.95
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    _porte(m, C[0], 0.0, 1.15, 2.1)
    for (k, t) in enumerate((-3.55, -1.95, 1.95, 3.55)):
        _croisee(m, C[0], t, 0.98, 0.8, 1.35, 3 * k)
    _rang(m, C[1], 1.0, 4, 0.75, 1.25, 5)
    for e in range(etages):
        h = 2.5 if e == 0 else 2.25
        _corps(m, x, y, W, D, z, h, BRIQUE, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02)
        for t in (-2.75, -1.1, 1.1, 2.75):                                         # chaînes entre les fenêtres
            commun._piece_sur_cote(m, C[0], t, z + h * 0.5, 0.26, h, 0.05, 0.08, PIERRE)
        _rang(m, C[0], z + 0.66, 5, 0.85, h - 1.2, 1 + 4 * e, e == 0)
        _rang(m, C[1], z + 0.7, 4, 0.75, h - 1.25, 9 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 3.7, "ardoise", 0.14, 0.14, "X", 2.0)
    for s in (-1, 1):
        _epi(m, x + s * ((W - 0.3) * 0.5 - 2.0), y, z + 3.9)
    m.boite((x, y, z + 3.95), (W - 4.6, 0.13, 0.16), "zinc")
    for (i, t) in enumerate((-2.6, 0.0, 2.6)):
        _lucarne(m, x + t, y - D * 0.5 + 0.12, z + 0.1, 0.75, 1.05, "ardoise", 1.8, i == 1, 4 * i)
    for s in (-1, 1):
        _souche(m, x + s * 4.0, y + 1.1, z + 0.8, z + 4.1, 0.6, 1.0)
    tx, ty, haut = 3.1, 1.35, z + 0.9                                               # tourelle d'escalier, sur la cour
    m.cylindre((tx, ty, haut * 0.5), 0.98, haut, BRIQUE, 14)
    for q in (0.25, h1, haut):
        m.cylindre((tx, ty, q), 1.06, 0.2, PIERRE, 14)
    for (k, q) in enumerate((1.3, 2.4, 3.9, 5.1, 6.6, 7.8)):
        if q < haut - 0.5:
            (a, b) = p.pol(tx, ty, 0.97, 62 + 28 * (k % 2))
            m.boite((a, b, q), (0.3, 0.3, 0.62), "ombre", 0.02, math.radians(62 + 28 * (k % 2)))
    m.revolution([(1.16, 0.0), (0.9, 0.3), (0.42, 1.6), (0.0, 2.7)], (tx, ty, haut + 0.08), "ardoise", 14)
    _epi(m, tx, ty, haut + 2.7, 0.7)
    _parterre(m, -1.6, 3.2, 5.4, 2.6, 2)
    _buis(m, r, 1.95, 4.1, 0.36)
    _buis(m, r, 4.2, 4.1, 0.36)
    for s in (-1, 1):
        p.banniere(m, s * 1.12, -4.99, h1 + 2.2, 0.5, 1.7)


def maison(m, d, r, etages=1):
    """La maison que l'on bâtit soi-même : cinq travées de pierre claire, une galerie à colonnes sur la cour."""
    p.sol(m, r, 4.7, 4.6, "sol", irreg=0.05)
    _dallage(m, r, 4.2, 4.2, 1.2)
    x, W, D = 0.0, 9.9, 5.3
    y = -4.86 + D * 0.5
    h1, z = 2.9, 2.9
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    _porte(m, C[0], 0.0, 1.05, 2.05)
    for (k, t) in enumerate((-3.7, -1.95, 1.95, 3.7)):
        _croisee(m, C[0], t, 0.95, 0.8, 1.3, 2 * k + 1)
    for (k, t) in enumerate((-3.6, 0.0, 3.6)):
        p.huis(m, C[1], t, 0.95, 2.0, "bois_taille", PIERRE, 0.12, z=0.08, bord=0.14)
    for e in range(etages):
        h = 2.4 if e == 0 else 2.2
        _corps(m, x, y, W, D, z, h, CHAUX, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02)
        _rang(m, C[0], z + 0.62, 5, 0.82, h - 1.15, 3 + 6 * e, False)
        _rang(m, C[1], z + 0.66, 5, 0.72, h - 1.2, 8 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    _pignons(m, x, y, W, D, z, 3.1, CHAUX)
    p.toit(m, x, y, W - 0.44, D, z + 0.1, 3.1, "ardoise", 0.16, 0.14, "X")
    for (i, t) in enumerate((-1.95, 1.95)):
        _lucarne(m, x + t, y - D * 0.5 + 0.12, z + 0.1, 0.78, 1.05, "ardoise", 1.7, bool(i), 5 * i + 2)
    for s in (-1, 1):
        _souche(m, x + s * 4.5, y, z + 0.8, z + 4.2, 0.55, 1.1)
    f = y + D * 0.5
    _loggia(m, (-4.6, f + 1.5), (4.6, f + 1.5), 0.05, 2.35, 5, 0.26, 0.12)             # la galerie, sur la cour
    m.loft([[(q, f, 3.15), (q, f + 1.75, 2.45), (q, f + 1.75, 2.58), (q, f, 3.28)] for q in (-4.85, 4.85)], "ardoise")
    m.barre((0.95, -4.86, 4.3), (0.95, -5.9, 4.3), 0.035, "fer_forge", 5)
    p.banniere(m, 0.95, -5.5, 4.27, 0.6, 1.0, (1, 0))
    p.tas_bois(m, r, -2.6, 3.7, 1.7, True, 0)
    _tonneau(m, 0.2, 3.7)
    _tonneau(m, 0.85, 3.6, 0.27, 0.7)
    _choux(m, r, 3.2, 3.5, 5, 3, 0.4)


# --- Les boutiques ----------------------------------------------------------------------------------------------

def _bocaux(m, x, y, z, n, l):
    for k in range(n):
        q = x + (k - (n - 1) * 0.5) * l / n
        h = (0.3, 0.38, 0.26)[k % 3]
        m.revolution([(0.07, 0.0), (0.11, h * 0.3), (0.11, h * 0.7), (0.06, h * 0.85), (0.09, h), (0.0, h + 0.03)], (q, y, z), ("lin", "guede", "argile")[k % 3], 9)


def _arcade_de_boutique(m, c, t, l, toile, marchandise, r):
    """Une baie cintrée ouverte sur la rue : le comptoir, ce que l'on y vend, la toile rayée."""
    _cintre(m, c, t, l, 2.55, 0.06)
    (mx, my, _l, _axe, _nx, ny) = c
    (x, y) = (mx + t, my + ny * 0.2)
    m.boite((x, y, 0.45), (l - 0.12, 0.46, 0.8), "bois_taille", 0.02)
    m.boite((x, y, 0.88), (l + 0.02, 0.58, 0.08), "bois_taille", 0.015)
    if marchandise == "draps":
        _draps(m, x, y, 0.92, 6, 0.42)
    else:
        _bocaux(m, x, y - 0.08, 0.92, 7, l - 0.2)
        _bocaux(m, x, y + 0.14, 0.92, 6, l - 0.3)
    _raies(m, x - l * 0.5 - 0.1, x + l * 0.5 + 0.1, my + ny * 0.03, 2.72, my + ny * 0.98, 2.3, toile, 8)


def _marchand(m, r, etages, mat, quoi, toiles, decor):
    x, W, D, h1 = 0.0, 9.96, 5.5, 3.15
    y = -4.72 + D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for s in (-1, 1):
        _arcade_de_boutique(m, C[0], s * 3.05, 2.6, toiles[s > 0], quoi, r)
    _porte(m, C[0], 0.0, 1.1, 2.15)
    p.huis(m, C[1], 1.4, 1.3, 2.1, "bois_taille", PIERRE, 0.12, z=0.06, bord=0.14)
    p.fen(m, C[1], -2.4, 1.0, 1.0, 1.2, PIERRE, ep=0.1, bord=0.12, croix=(1, 1), piece=6)
    z = h1
    for e in range(etages):
        h = 2.5 if e == 0 else 2.25
        _corps(m, x, y, W, D, z, h, mat, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.1, 0.2)
        if decor:                                                                  # pilastres entre les fenêtres
            for t in (-2.95, -1.0, 1.0, 2.95):
                commun._piece_sur_cote(m, C[0], t, z + h * 0.5, 0.24, h, 0.07, 0.1, PIERRE)
        _rang(m, C[0], z + 0.68, 5, 0.85, h - 1.2, 2 + 5 * e, e == 0 and decor)
        _rang(m, C[1], z + 0.7, 4, 0.75, h - 1.25, 7 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    return (x, y, W, D, z)


def drapier(m, d, r, etages=1):
    """Le drapier : deux arcades sous leurs toiles, des pilastres, et la grande lucarne par où montent les ballots."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    (x, y, W, D, z) = _marchand(m, r, etages, PIERRE, "draps", ("camp", "guede"), True)
    _pignons(m, x, y, W, D, z, 3.2, PIERRE)
    p.toit(m, x, y, W - 0.44, D, z + 0.1, 3.2, "ardoise", 0.16, 0.14, "X")
    f = y - D * 0.5
    m.boite((0.0, f + 1.1, z + 1.0), (1.8, 2.2, 1.9), PIERRE, 0.02)                    # la lucarne du grenier
    L = cotes(0.0, f + 1.1, 1.8, 2.2)
    _cintre(m, L[0], 0.0, 1.0, 1.45, z + 0.22, "ombre", 0.1)
    _fronton(m, L[0], 0.0, z + 1.98, 2.0, 0.65)
    p.toit(m, 0.0, f + 1.3, 1.8, 2.6, z + 1.96, 0.62, "ardoise", 0.06, 0.08, "Y")
    m.barre((0.0, f + 0.1, z + 1.85), (0.0, f - 1.0, z + 1.85), 0.07, "bois_sombre", 6)
    m.cylindre((0.0, f - 0.9, z + 1.7), 0.1, 0.07, "fer_forge", 9)
    m.barre((0.0, f - 0.9, z + 1.7), (0.0, f - 0.9, z + 0.62), 0.014, "corde", 4)
    _ballot(m, 0.0, f - 0.9, z + 0.48, 0.75, "enduit_rouge")
    for (i, s) in enumerate((-1, 1)):
        _lucarne(m, s * 3.1, f + 0.12, z + 0.1, 0.72, 1.0, "ardoise", 1.7, True, 3 + 6 * i)
        _souche(m, x + s * 4.5, y + 0.2, z + 0.8, z + 4.2, 0.55, 1.1)
    _enseigne(m, 1.0, f + 0.02, 5.05, "draps")
    for (a, b, q) in ((-3.0, 2.6, 0.0), (-3.0, 3.25, 0.1), (-2.1, 2.75, 0.2)):
        _coffre(m, a, b, q)
    for (a, b, c, t) in ((-0.9, 2.9, 0.2, "camp"), (-0.55, 2.95, 0.2, "lin"), (-0.72, 2.92, 0.44, "guede")):
        _ballot(m, a, b, c, 0.9, t, math.pi * 0.5)
    for a in (1.3, 4.0):
        m.barre((a, 3.7, 0.0), (a, 3.7, 2.0), 0.05, "bois_brut", 5)
    m.barre((1.2, 3.7, 1.95), (4.1, 3.7, 1.95), 0.04, "bois_brut", 5)
    for (q, n) in ((3.68, -1), (3.72, 1)):
        m.face([(1.5, q, 0.5), (3.8, q, 0.5), (3.8, q, 1.97), (1.5, q, 1.97)], "guede", (0, n, 0))


def apothicaire(m, d, r, etages=1):
    """L'apothicaire : brique et pierre, haute toiture, ses pots de faïence au comptoir, son jardin de simples derrière."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    (x, y, W, D, z) = _marchand(m, r, etages, BRIQUE, "pots", ("guede", "camp"), False)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 3.8, "ardoise", 0.14, 0.14, "X", 2.1)
    f = y - D * 0.5
    for s in (-1, 1):
        _epi(m, x + s * ((W - 0.3) * 0.5 - 2.1), y, z + 4.0)
        _souche(m, x + s * 3.9, y + 1.2, z + 0.7, z + 4.2, 0.6, 1.0)
    for (i, t) in enumerate((-2.05, 2.05)):
        _lucarne(m, t, f + 0.12, z + 0.1, 0.8, 1.1, "ardoise", 1.8, bool(i), 4 + 5 * i)
    m.barre((1.0, f, 4.95), (1.0, f - 0.95, 4.95), 0.032, "fer_forge", 5)              # son enseigne : un mortier et son pilon
    for q in (-0.35, -0.85):
        m.barre((1.0, f + q, 4.95), (1.0, f + q, 4.78), 0.012, "fer_forge", 4)
    m.revolution([(0.12, 0.0), (0.16, 0.06), (0.1, 0.12), (0.2, 0.3), (0.26, 0.46), (0.2, 0.46), (0.1, 0.2)], (1.0, f - 0.6, 4.32), "bronze", 11)
    m.barre((1.0, f - 0.56, 4.5), (1.0, f - 0.3, 5.0), 0.035, "bois_taille", 5, 0.05)
    _parterre(m, -1.9, 3.25, 5.2, 2.6, 2)                                              # les simples
    for (a, b) in ((1.7, 3.2), (2.5, 3.2)):
        _choux(m, r, a, b, 2, 6, 0.34)
    m.revolution([(0.5, 0.0), (0.55, 0.35), (0.42, 0.55), (0.3, 0.6), (0.24, 0.95), (0.12, 1.15), (0.0, 1.18)], (3.9, 2.6, 0.45), "cuivre", 12)   # l'alambic
    m.boite((3.9, 2.6, 0.24), (1.2, 1.2, 0.42), BRIQUE, 0.03)
    m.barre((3.9, 2.6, 1.55), (4.45, 3.3, 1.35), 0.05, "cuivre", 6, 0.035)
    m.barre((4.45, 3.3, 1.35), (4.45, 3.6, 0.8), 0.035, "cuivre", 6)
    _tonneau(m, 4.4, 3.8, 0.28, 0.72)


# --- Les fermes ------------------------------------------------------------------------------------------------

def fermette(m, d, r):
    """La ferme le long de la route : moellons et chaînes de pierre, porche cintré des charrettes, toit de tuiles."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = 0.0, -0.2, 9.96, 5.0, 2.75
    _corps(m, x, y, W, D, 0.0, h, "moellons", True, True)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], -0.9, 1.0, 2.0, "bois_taille", PIERRE, 0.16, z=0.06, bord=0.18)
    for (k, t) in enumerate((-3.4, 0.9)):
        _croisee(m, C[0], t, 1.0, 0.75, 1.05, 3 + 5 * k)
    _cintre(m, C[0], 3.35, 2.1, 2.35, 0.03)                                             # le porche
    for s in (-1, 1):
        commun._piece_sur_cote(m, C[0], 3.35 + s * 1.02, 1.0, 0.09, 1.9, 0.5, 0.06, "bois_taille")
    for t in (-2.6, 0.0, 2.6):
        p.fen(m, C[1], t, 1.05, 0.6, 0.8, PIERRE, ep=0.1, bord=0.1, croix=(1, 1), piece=int(t) + 6)
    _bandeau(m, x, y, W - 0.04, D, h - 0.06, 0.08, 0.14)
    _pignons(m, x, y, W, D, h, 2.5, "moellons")
    p.toit(m, x, y, W - 0.44, D, h, 2.5, "tuile_ocre", 0.22, 0.16, "X")
    for (i, t) in enumerate((-2.2, 1.4)):
        _lucarne(m, t, y - D * 0.5 + 0.12, h + 0.02, 0.6, 0.72, "tuile_ocre", 1.5, bool(i), 9 + i)
    _souche(m, -4.5, y, h + 0.6, h + 3.3, 0.5, 0.95)
    _souche(m, 0.35, y + 0.3, h + 1.5, h + 3.4, 0.5, 0.8)
    _bois(m, -2.6, 2.62, 0.9)
    for (a, b) in ((2.2, 2.62), (2.7, 2.66), (3.2, 2.6)):
        _ble(m, a, b, 0.75)
    _tonneau(m, -4.3, 2.6, 0.25, 0.66)


def fermette_b(m, d, r):
    """La ferme au pigeonnier : le logis sous ses tuiles, la tour carrée des pigeons, et l'appentis des outils."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = 1.72, -0.2, 6.52, 5.0, 2.7
    _corps(m, x, y, W, D, 0.0, h, CHAUX, True, True)
    m.boite((x, y, 0.3), (W + 0.04, D + 0.06, 0.6), "moellons", 0.02)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], 0.0, 1.0, 2.0, "bois_taille", PIERRE, 0.16, z=0.06, bord=0.18)
    for s in (-1, 1):
        _croisee(m, C[0], s * 1.95, 1.0, 0.8, 1.1, 5 + s)
    p.fen(m, C[1], 0.0, 1.05, 0.7, 0.9, PIERRE, ep=0.1, bord=0.1, croix=(1, 1), piece=2)
    _bandeau(m, x, y, W, D, h - 0.06, 0.06, 0.14)
    _pignons(m, x, y, W, D, h, 2.4, CHAUX)
    p.toit(m, x, y, W - 0.44, D, h, 2.4, "tuile_ocre", 0.22, 0.16, "X")
    _lucarne(m, x, y - D * 0.5 + 0.12, h + 0.02, 0.6, 0.72, "tuile_ocre", 1.5, True, 12)
    _souche(m, x + 2.8, y + 0.2, h + 0.6, h + 3.2, 0.5, 0.9)
    tx, ty, l, ht = -3.26, -0.98, 3.44, 5.3                                              # le pigeonnier
    _corps(m, tx, ty, l, l, 0.0, ht, "moellons", True, True)
    T = cotes(tx, ty, l, l)
    p.huis(m, T[0], 0.0, 0.85, 1.85, "bois_taille", PIERRE, 0.14, z=0.06, bord=0.16)
    _bandeau(m, tx, ty, l, l, 3.1, 0.1, 0.16)                                           # l'anneau qui arrête les rats
    for k in (0, 2, 3):
        for i in range(3):
            for j in range(2):
                commun.vitre_sur_cote(m, T[k], (i - 1) * 0.62, 3.95 + 0.55 * j, 0.24, 0.3, 0.02, "ombre", 0)
                commun._piece_sur_cote(m, T[k], (i - 1) * 0.62, 3.75 + 0.55 * j, 0.36, 0.06, 0.16, 0.16, PIERRE)
    _bandeau(m, tx, ty, l, l, ht, 0.12, 0.18)
    b = [(tx + i * (l * 0.5 + 0.22), ty + j * (l * 0.5 + 0.22), ht + 0.08) for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    q = (tx, ty, ht + 2.3)
    for i in range(4):
        n = ((b[i][0] + b[(i + 1) % 4][0]) * 0.5 - tx, (b[i][1] + b[(i + 1) % 4][1]) * 0.5 - ty, 0.8)
        m.face([b[i], b[(i + 1) % 4], q], "tuile_ocre", n)
        m.barre(b[i], q, 0.06, "tuile_ocre", 4)
    m.face(b, "bois_sombre", (0, 0, -1))
    _epi(m, tx, ty, ht + 2.25, 0.6)
    for (a, c) in ((-0.4, -0.75), (0.35, -0.2)):                                        # deux pigeons sur le bandeau
        m.boule((tx + a, ty - l * 0.5 - 0.06, 3.26), 0.09, "lin", 1, (1.5, 0.9, 0.9))
    m.loft([[(e, 0.75, 2.45), (e, 2.75, 1.95), (e, 2.75, 2.09), (e, 0.75, 2.59)] for e in (-4.85, -1.45)], "tuile_ocre")   # l'appentis
    for e in (-4.7, -3.15, -1.6):
        m.boite((e, 2.62, 0.98), (0.15, 0.15, 1.96), "bois_sombre", 0.02)
    _bois(m, -3.9, 2.0, 1.0)
    _sac(m, r, -2.3, 1.9)
    _tonneau(m, 4.45, 2.6, 0.25, 0.66)


# --- Les monuments ----------------------------------------------------------------------------------------------

def ferme_royale(m, d, r):
    """Le grenier et le moulin de la zone agricole : la grande halle aux grains, son porche, le pigeonnier rond, et la
    meule que tourne un manège sous son toit."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, y, W, D, h = 0.9, -1.65, 8.1, 6.3, 4.3
    _corps(m, x, y, W, D, 0.0, h, CHAUX, True, True)
    m.boite((x, y, 0.35), (W + 0.06, D + 0.08, 0.7), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    f = y - D * 0.5
    m.boite((x, f + 0.1, 2.35), (3.1, 0.5, 4.7), PIERRE, 0.03)                          # le porche, en avant du mur
    A = (x, f - 0.15, 3.1, "X", 0.0, -1.0)
    _cintre(m, A, 0.0, 2.1, 3.1, 0.04)
    for s in (-1, 1):
        commun._piece_sur_cote(m, A, s * 1.32, 2.2, 0.22, 4.3, 0.1, 0.14, PIERRE)
        commun._piece_sur_cote(m, A, s * 0.98, 1.1, 0.12, 2.1, 0.55, 0.06, "bois_taille")
    _fronton(m, A, 0.0, 4.75, 3.4, 0.95, ep=0.2)
    m.cylindre((x, f - 0.3, 5.08), 0.24, 0.08, "bronze", 14)
    p.banniere(m, x, f - 0.34, 4.35, 0.75, 1.1)
    for s in (-1, 1):
        for (k, z) in enumerate((1.05, 2.75)):
            _croisee(m, C[0], s * 2.85, z, 0.75, 1.05, 4 * k + s + 2)
    for k in (1, 2, 3):
        for t in (-1.9, 1.9):
            _croisee(m, C[k], t, 2.6, 0.7, 1.0, k * 3)
            _croisee(m, C[k], t, 0.95, 0.7, 1.0, k * 5)
    _corniche(m, x, y, W, D, h + 0.08)
    _pignons(m, x, y, W, D, h, 3.9, CHAUX)
    p.toit(m, x, y, W - 0.44, D, h + 0.1, 3.9, "tuile_ocre", 0.18, 0.18, "X")
    for (i, s) in enumerate((-1, 1)):
        _lucarne(m, x + s * 2.75, f + 0.12, h + 0.1, 0.72, 0.95, "tuile_ocre", 1.7, True, 5 * i)
        _epi(m, x + s * 3.7, y, h + 4.1, 0.8)
    tx, ty, R, ht = -3.62, 0.6, 1.3, 5.6                                                # le pigeonnier rond
    m.cylindre((tx, ty, ht * 0.5), R, ht, "moellons", 18)
    for z in (0.3, 3.4, ht):
        m.cylindre((tx, ty, z), R + 0.1, 0.2, PIERRE, 18)
    for k in range(8):
        for j in range(2):
            a = 180 + 32 * k
            (q, w) = p.pol(tx, ty, R - 0.02, a)
            m.boite((q, w, 4.05 + 0.62 * j), (0.22, 0.22, 0.28), "ombre", 0.0, math.radians(a))
    m.revolution([(R + 0.24, 0.0), (R * 0.62, 0.95), (0.42, 1.55), (0.36, 1.6), (0.36, 1.95), (0.46, 2.0), (0.0, 2.75)], (tx, ty, ht + 0.1), "tuile_ocre", 18)
    _epi(m, tx, ty, ht + 2.8, 0.6)
    p.huis(m, (tx, ty - R + 0.05, 1.0, "X", 0.0, -1.0), 0.0, 0.75, 1.8, "bois_taille", PIERRE, 0.14, z=0.06, bord=0.14)
    # Le manège : la meule debout tourne dans son auge.
    m.cylindre((-0.9, 3.2, 0.3), 1.25, 0.5, PIERRE, 18)
    m.cylindre((-0.9, 3.2, 0.56), 1.05, 0.04, "chaume", 18)
    m.barre((-0.9, 3.2, 0.5), (-0.9, 3.2, 2.35), 0.1, "bois_sombre", 7)
    m.barre((-1.0 + 0.72, 3.2, 1.12), (-1.0 + 0.98, 3.2, 1.12), 0.58, PIERRE, 16)
    m.barre((-0.9, 3.2, 1.12), (1.35, 3.2, 1.12), 0.06, "bois_taille", 6)
    for (a, b) in ((-2.4, 2.0), (0.7, 2.0), (-2.4, 4.5), (0.7, 4.5)):
        m.boite((a, b, 1.15), (0.18, 0.18, 2.3), "bois_sombre", 0.02)
    p.toit(m, -0.85, 3.25, 3.3, 2.7, 2.3, 1.15, "tuile_ocre", 0.18, 0.12, "X")
    for (a, b, c) in ((2.3, 2.3, 0.05), (2.85, 2.4, 0.05), (3.4, 2.3, 0.05), (2.55, 2.35, 0.5), (3.1, 2.35, 0.5)):
        _sac(m, r, a, b, c, 0.32)
    for (a, b) in ((2.4, 3.9), (2.9, 4.1), (3.4, 3.9), (3.9, 4.1)):
        _ble(m, a, b, 1.0)
    _tonneau(m, 4.4, 2.6)


def bourse(m, d, r):
    """Le monument du commerce : la salle des changes sur ses arcades ouvertes, l'étage aux fenêtres à frontons, la
    balustrade, l'horloge et la cloche qui ouvre les marchés."""
    p.sol(m, r, 6.9, 6.9, "sol", irreg=0.02)
    _dallage(m, r, 6.6, 6.6, 1.3)
    x, y, W, D = 0.0, 0.6, 12.4, 11.0
    m.boite((x, y, 0.12), (W + 1.2, D + 1.2, 0.24), PIERRE, 0.04)
    m.boite((x, y, 0.3), (W + 0.6, D + 0.6, 0.2), PIERRE, 0.04)
    z, h1 = 0.4, 3.7
    a, b = W * 0.5 - 0.25, D * 0.5 - 0.25
    for (q, w, n) in (((-a, y - b), (a, y - b), 5), ((a, y - b), (a, y + b), 4), ((a, y + b), (-a, y + b), 5), ((-a, y + b), (-a, y - b), 4)):
        _loggia(m, q, w, z, h1, n, 0.4, 0.2)
    wi, di = W - 4.2, D - 4.2                                                           # la salle, derrière les arcades
    m.boite((x, y, z + h1 * 0.5), (wi, di, h1), CHAUX, 0.02)
    I = cotes(x, y, wi, di)
    for k in range(4):
        _porte(m, I[k], 0.0, 1.4, 2.3, z, False)
        for s in (-1, 1):
            p.fen(m, I[k], s * 2.6, z + 1.0, 0.95, 1.5, PIERRE, ep=0.12, bord=0.14, croix=(1, 1), piece=k * 4 + s + 2)
    m.boite((x, y, z + h1 - 0.06), (W, D, 0.14), "bois_sombre")                          # le plafond des galeries
    z2 = z + h1
    _bandeau(m, x, y, W, D, z2 + 0.08, 0.16, 0.26)
    h2 = 3.1
    _corps(m, x, y, W, D, z2, h2, PIERRE)
    E = cotes(x, y, W, D)
    for k in range(4):
        n = 5 if k < 2 else 4
        _rang(m, E[k], z2 + 0.85, n, 1.0, 1.55, k * 4 + 1, True, 0.25)
        L = E[k][2] - 0.5
        for i in range(n + 1):                                                          # pilastres au-dessus des colonnes
            t = -L * 0.5 + L * i / n
            commun._piece_sur_cote(m, E[k], t, z2 + h2 * 0.5, 0.34, h2, 0.1, 0.12, PIERRE)
            commun._piece_sur_cote(m, E[k], t, z2 + h2 - 0.32, 0.46, 0.22, 0.14, 0.14, PIERRE)
    z3 = z2 + h2
    _corniche(m, x, y, W, D, z3 + 0.08, 0.26)
    u, v = W * 0.5 - 0.12, D * 0.5 - 0.12
    coins = [(-u, y - v), (u, y - v), (u, y + v), (-u, y + v)]
    for i in range(4):
        _balustrade(m, coins[i], coins[(i + 1) % 4], z3 + 0.1)
        m.boite((*coins[i], z3 + 0.55), (0.42, 0.42, 1.0), PIERRE, 0.03)
        m.sphere((*coins[i], z3 + 1.22), 0.2, PIERRE, 9, 7)
    p.toit(m, x, y, W - 1.4, D - 1.4, z3 + 0.12, 3.2, "ardoise", 0.02, 0.14, "X", 4.2)
    _campanile(m, x, y, z3 + 3.05, 1.8, 1.45, 0.5)
    f = y - D * 0.5
    m.boite((x, f + 0.2, z3 + 0.85), (3.0, 0.5, 1.5), PIERRE, 0.03)                       # l'attique : la balance et les armes
    F = (x, f - 0.05, 3.0, "X", 0.0, -1.0)
    _fronton(m, F, 0.0, z3 + 1.62, 3.3, 0.85, ep=0.2)
    p.banniere(m, x, f - 0.09, z3 + 1.45, 1.0, 1.25)
    for s in (-1, 1):
        m.barre((x + s * 1.05, f - 0.09, z3 + 0.35), (x + s * 1.05, f - 0.09, z3 + 1.3), 0.03, "bronze", 5)
        m.barre((x + s * 1.05 - 0.28, f - 0.09, z3 + 1.25), (x + s * 1.05 + 0.28, f - 0.09, z3 + 1.25), 0.025, "bronze", 5)
        for e in (-1, 1):
            m.revolution([(0.02, 0.0), (0.12, 0.06), (0.13, 0.08)], (x + s * 1.05 + e * 0.26, f - 0.12, z3 + 0.92), "bronze", 8)
            m.barre((x + s * 1.05 + e * 0.26, f - 0.12, z3 + 1.0), (x + s * 1.05 + e * 0.26, f - 0.12, z3 + 1.24), 0.01, "bronze", 3)
        p.banniere(m, x + s * 3.6, f - 0.28, z2 - 0.15, 0.7, 1.5)
        _buis(m, r, x + s * 6.35, -6.3, 0.4)
    for (a, b, q) in ((-3.7, -3.4, 0.0), (3.7, -3.5, 0.2)):                              # sous les arcades : tables et coffres
        m.boite((a, b - 0.1, z + 0.78), (1.5, 0.7, 0.08), "bois_taille", 0.01)
        for s in (-1, 1):
            m.boite((a + s * 0.6, b - 0.1, z + 0.38), (0.12, 0.6, 0.74), "bois_sombre", 0.01)
        for k in range(4):
            m.cylindre((a - 0.5 + 0.2 * k, b - 0.2, z + 0.86), 0.07, 0.06 + 0.03 * (k % 3), "bronze", 8)


def hotel_de_ville(m, d, r):
    """La ville se dirige d'ici : cinq arcades, la grande salle et ses croisées à frontons, deux pavillons aux toits
    d'ardoise, l'horloge et sa cloche. Le feu et le mât restent où ils étaient."""
    p.sol(m, r, 8.8, 8.4, "sol", irreg=0.07)
    _dallage(m, r, 8.3, 8.0)
    x, y, W, D = 0.0, 4.35, 10.4, 5.9
    f = y - D * 0.5
    m.boite((x, f + 2.2, 0.14), (15.6, 6.2, 0.28), PIERRE, 0.04)
    for k in range(3):                                                                  # les marches
        m.boite((x, f - 1.05 - 0.32 * k, 0.24 - 0.08 * k), (9.6 + 0.5 * k, 0.36, 0.12), PIERRE, 0.02)
    z, h1 = 0.28, 3.7
    _loggia(m, (-W * 0.5 + 0.2, f), (W * 0.5 - 0.2, f), z, h1, 5, 0.42, 0.2)
    m.boite((x, y + 0.9, z + h1 * 0.5), (W, D - 1.8, h1), CHAUX, 0.02)
    G = cotes(x, y + 0.9, W, D - 1.8)
    _porte(m, G[0], 0.0, 1.5, 2.5, z, False)
    for t in (-3.9, -2.0, 2.0, 3.9):
        p.fen(m, G[0], t, z + 1.0, 0.95, 1.5, PIERRE, ep=0.1, bord=0.14, croix=(1, 1), piece=int(t * 2) % 16)
    _rang(m, G[1], z + 1.0, 5, 0.9, 1.5, 3)
    m.boite((x, y, z + h1 - 0.06), (W, D, 0.14), "bois_sombre")
    z2, h2 = z + h1, 3.1
    _corps(m, x, y, W, D, z2, h2, CHAUX)
    _bandeau(m, x, y, W, D, z2 + 0.08, 0.14, 0.26)
    E = cotes(x, y, W, D)
    _rang(m, E[0], z2 + 0.85, 5, 1.05, 1.6, 2, True, 0.2)
    _rang(m, E[1], z2 + 0.85, 5, 0.95, 1.5, 8)
    for i in range(6):
        t = (W - 0.4) * (i / 5 - 0.5)
        commun._piece_sur_cote(m, E[0], t, z2 + h2 * 0.5, 0.32, h2, 0.1, 0.12, PIERRE)
        commun._piece_sur_cote(m, E[0], t, z2 + h2 - 0.32, 0.44, 0.22, 0.14, 0.14, PIERRE)
    z3 = z2 + h2
    _corniche(m, x, y, W, D, z3 + 0.08, 0.24)
    p.toit(m, x, y, W + 0.4, D, z3 + 0.12, 4.0, "ardoise", 0.14, 0.16, "X")
    m.boite((x, y, z3 + 4.3), (W, 0.14, 0.2), "zinc")
    for (i, t) in enumerate((-3.6, 3.6)):
        _lucarne(m, x + t, f + 0.12, z3 + 0.12, 0.95, 1.25, "ardoise", 2.0, bool(i), 6 * i + 1)
    # Les deux pavillons, plus hauts, un étage de plus.
    for s in (-1, 1):
        px, py, l, dp = x + s * 6.55, f + 2.6, 3.5, 5.6
        zp = z
        for (k, h) in enumerate((h1, h2, 2.5)):
            _corps(m, px, py, l, dp, zp, h, PIERRE if k == 0 else CHAUX, True, True)
            P = cotes(px, py, l, dp)
            _bandeau(m, px, py, l, dp, zp + 0.08, 0.12, 0.24)
            hf = (1.75, 1.6, 1.25)[k]
            for q in (0, 1):
                _croisee(m, P[q], 0.0, zp + (1.05, 0.85, 0.7)[k], 1.15, hf, 5 * k + q + s, ("rond", "pointu", "")[k])
            for t in (-1.5, 1.5):
                _croisee(m, P[2 if s < 0 else 3], t, zp + (1.05, 0.85, 0.7)[k], 0.9, hf, 4 * k + 2)
            zp += h
        _corniche(m, px, py, l, dp, zp + 0.08, 0.24)
        p.toit(m, px, py, l, dp, zp + 0.12, 3.9, "ardoise", 0.16, 0.14, "Y", 1.3)
        for b in (-1, 1):
            _epi(m, px, py + b * (dp * 0.5 - 1.3), zp + 4.1, 0.95)
        _lucarne(m, px, py - dp * 0.5 + 0.12, zp + 0.12, 0.8, 1.05, "ardoise", 1.6, True, 7)
        _souche(m, px - s * 1.35, py + 1.6, zp + 0.6, zp + 3.9, 0.6, 1.1)
        p.banniere(m, px, py - dp * 0.5 - 0.22, z2 - 0.1, 0.8, 1.7)
    # Au milieu : le corps de l'horloge et son campanile.
    m.boite((x, f + 0.75, z3 + 1.55), (3.0, 1.9, 3.1), PIERRE, 0.03)
    H = cotes(x, f + 0.75, 3.0, 1.9)
    _cadran(m, H[0], 0.0, z3 + 1.75, 0.8)
    for s in (-1, 1):
        commun._piece_sur_cote(m, H[0], s * 1.3, z3 + 1.5, 0.26, 2.9, 0.1, 0.12, PIERRE)
        m.loft([[(x + s * (1.5 + a), f + 0.75 + e, z3 + b) for (a, b) in ((0.0, 0.1), (1.0, 0.1), (0.85, 0.6), (0.3, 1.0), (0.0, 2.0))] for e in (-0.9, -0.6)], PIERRE)
    _bandeau(m, x, f + 0.75, 3.0, 1.9, z3 + 3.1, 0.16, 0.2)
    _fronton(m, H[0], 0.0, z3 + 3.22, 3.2, 0.85, ep=0.2)
    p.toit(m, x, f + 1.3, 3.0, 3.0, z3 + 3.15, 0.8, "ardoise", 0.04, 0.1, "Y")
    _campanile(m, x, f + 1.5, z3 + 3.3, 1.5, 1.5)
    # Devant : le foyer, au même endroit, dans une vasque de pierre ; le mât du joueur ; la fontaine et les buis.
    m.revolution([(1.0, 0.0), (1.22, 0.08), (1.02, 0.2), (1.2, 0.42), (1.2, 0.5), (0.95, 0.5), (0.86, 0.2)], (0, -4.3, 0.05), PIERRE, 20)
    m.cylindre((0, -4.3, 0.2), 0.9, 0.08, "cendre", 16)
    for i in range(5):
        a, b = p.pol(0, -4.3, 0.62, 72 * i + 20)
        m.barre((a, b, 0.28), (0, -4.3, 0.76), 0.06, "bois_taille", 5)
    m.boite((4.6, -4.0, 0.2), (1.4, 1.4, 0.4), PIERRE, 0.05)
    m.boite((4.6, -4.0, 0.62), (0.9, 0.9, 0.5), PIERRE, 0.05)
    m.barre((4.6, -4.0, 0.8), (4.6, -4.0, 6.6), 0.1, "bois_sombre", 9, 0.06)
    m.sphere((4.6, -4.0, 6.7), 0.14, "bronze", 10, 7)
    m.barre((4.6, -4.0, 6.0), (6.0, -4.0, 6.0), 0.045, "fer_forge", 6)
    m.barre((4.6, -4.0, 5.4), (5.3, -4.0, 5.95), 0.035, "fer_forge", 5)
    p.banniere(m, 5.35, -4.0, 5.96, 1.2, 2.4)
    fx, fy = -5.2, -3.9                                                                 # la fontaine : deux vasques
    m.revolution([(1.55, 0.0), (1.6, 0.1), (1.45, 0.18), (1.5, 0.6), (1.62, 0.68), (1.36, 0.7), (1.3, 0.2)], (fx, fy, 0.05), PIERRE, 8)
    m.cylindre((fx, fy, 0.56), 1.34, 0.03, "eau", 16)
    m.revolution([(0.34, 0.0), (0.2, 0.3), (0.22, 0.9), (0.14, 1.05), (0.72, 1.35), (0.78, 1.45), (0.66, 1.46), (0.1, 1.3), (0.12, 1.9), (0.0, 2.1)], (fx, fy, 0.2), PIERRE, 14)
    m.cylindre((fx, fy, 1.62), 0.68, 0.02, "eau", 14)
    m.sphere((fx, fy, 2.36), 0.15, "bronze", 9, 7)
    for (a, b) in ((-7.9, -7.6), (-3.0, -7.6), (3.0, -7.6), (7.9, -7.6), (7.9, -1.0), (-7.9, -1.0)):
        _buis(m, r, a, b, 0.45)
    for s in (-1, 1):
        m.boite((s * 2.5, -5.6, 0.5), (1.6, 0.46, 0.12), PIERRE, 0.02, s * 0.9)
        for e in (-1, 1):
            m.boite((s * 2.5 + e * 0.55 * math.cos(0.9), -5.6 + s * e * 0.55 * math.sin(0.9), 0.24), (0.16, 0.36, 0.42), PIERRE, 0.02, s * 0.9)


def logis_etage(m, d, r):
    logis(m, d, r, 2)


def logis_b_etage(m, d, r):
    logis_b(m, d, r, 2)


def maison_etage(m, d, r):
    maison(m, d, r, 2)


def drapier_etage(m, d, r):
    drapier(m, d, r, 2)


def apothicaire_etage(m, d, r):
    apothicaire(m, d, r, 2)

# Âge V, Renaissance : ce que la ville du royaume ajoute. La fonderie royale et son haut fourneau, la manufacture royale,
# la manufacture de tissus et ses draps au vent, le Grand arsenal naval et sa cale couverte, l'intendance, la banque ;
# les immeubles de brique, d'un étage de plus ; le galion et ses voiles ; le minerai de fer et le charbon de terre. Mêmes
# pièces que age05_ville.py. Façade vers -Y, sur la route ; l'arsenal, lui, a ses cales vers l'eau, comme le chantier naval.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _ballot, _bordage, _coffre, _membrure, _planches, _sac
from age04_ville import _tonneau
from age05_ville import (BRIQUE, CHAUX, PIERRE, _arcade_de_boutique, _bandeau, _buis, _cadran, _campanile, _cintre, _corniche, _corps, _croisee, _epi,
                         _fronton, _loggia, _lucarne, _maison, _parterre, _pignons, _porte, _rang, _souche)
from commun import cotes


def _vitrail(m, c, t, l, h, z, ep=0.12, piece=0):
    """Baie en plein cintre vitrée : une pièce éclairée derrière le verre."""
    _cintre(m, c, t, l, h, z, "ombre", ep)
    R = l * 0.5
    zi = z + h - R
    g = [(-R, z)] + [(-R * math.cos(math.pi * i / 10), zi + R * math.sin(math.pi * i / 10)) for i in range(11)] + [(R, z)]
    (a, _b, k, _d) = commun.uv_piece(piece)
    e = k[0] - a[0]
    m.face([commun._P(c, t + u, v, 0.03) for (u, v) in g], "vitre_fenetre", commun._N(c), [(a[0] + e * (u + R) / l, a[1] + e * (v - z) / h) for (u, v) in g])


def _medaillon(m, x, y, z, R):
    """Disque de bronze bombé, face à la rue."""
    m.revolution([(0.0, -0.09), (R * 0.45, -0.07), (R * 0.5, -0.03), (R * 0.85, -0.04), (R, 0.0), (R, 0.05)], (x, y, z), "bronze", 16, "Y")


def _boulets(m, x, y, n, r):
    """Pyramide de boulets de fonte."""
    for k in range(n):
        for i in range(n - k):
            for j in range(n - k):
                m.sphere((x + (i - (n - k - 1) * 0.5) * 2 * r, y + (j - (n - k - 1) * 0.5) * 2 * r, 0.05 + r + k * r * 1.42), r, "fer_forge", 7, 5)


# --- La fonderie royale -----------------------------------------------------------------------------------------

def _gueuse(m, x, y, z=0.1, l=0.9, a=0.0, mat="fer_forge"):
    m.boite((x, y, z), (l, 0.2, 0.14), mat, 0.03, a)


def fonderie(m, d, r):
    """La halle de coulée sur la rue, ses trois arches ; derrière, le haut fourneau cerclé de fer, son pont de chargement,
    les soufflets, la coulée encore rouge et les barres de fer empilées."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    x, W, D, h = 0.0, 9.96, 4.7, 4.1
    y = -4.9 + D * 0.5
    _corps(m, x, y, W, D, 0.0, h, "moellons", True, True)
    m.boite((x, y, 0.3), (W, D + 0.08, 0.6), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-3.1, 0.0, 3.1)):
        _cintre(m, C[0], t, 2.2, 3.2, 0.05, "ombre", 0.16)
        commun._piece_sur_cote(m, C[0], t, 0.85, 1.5, 0.75, 0.03, 0.03, "braise" if k == 1 else "ombre")       # la fonte, au fond
        _cintre(m, C[1], t, 1.9, 2.9, 0.05, "ombre", 0.13)
    p.banniere(m, -1.55, y - D * 0.5 - 0.08, 3.75, 0.7, 1.5)
    p.banniere(m, 1.55, y - D * 0.5 - 0.08, 3.75, 0.7, 1.5)
    _corniche(m, x, y, W - 0.1, D, h + 0.08)
    _pignons(m, x, y, W, D, h, 2.7, "moellons")
    p.toit(m, x, y, W - 0.44, D, h + 0.1, 2.7, "ardoise", 0.16, 0.15, "X")
    zf = h + 2.7
    m.boite((x - 1.0, y, zf + 0.35), (4.6, 1.0, 0.8), "bois_sombre", 0.03)                    # le lanterneau : la fumée sort là
    for i in range(10):
        for s in (-1, 1):
            m.boite((x - 3.05 + 0.455 * i, y + s * 0.52, zf + 0.36), (0.28, 0.05, 0.5), "ombre")
    p.toit(m, x - 1.0, y, 4.6, 1.0, zf + 0.72, 0.5, "ardoise", 0.16, 0.1, "X")
    # Le haut fourneau, derrière : une tour qui se resserre, cerclée, le gueulard rouge.
    fx, fy = 2.75, 2.15
    Q = ((-1.75, -1.75), (1.75, -1.75), (1.75, 1.75), (-1.75, 1.75))
    m.loft([[(fx + a * k, fy + b * k, z) for (a, b) in Q] for (k, z) in ((1.0, 0.0), (0.96, 1.6), (0.74, 5.0), (0.62, 7.4))], "moellons")
    for (k, z) in ((1.0, 0.2), (0.965, 1.7)):
        m.boite((fx, fy, z), (3.5 * k + 0.12, 3.5 * k + 0.12, 0.26), PIERRE, 0.03)
    for (k, z) in ((0.89, 2.8), (0.8, 4.1), (0.72, 5.4)):                                      # cercles et clavettes de fer
        for s in (-1, 1):
            m.boite((fx, fy + s * 1.75 * k, z), (3.5 * k + 0.14, 0.09, 0.14), "fer_forge")
            m.boite((fx + s * 1.75 * k, fy, z), (0.09, 3.5 * k + 0.14, 0.14), "fer_forge")
    m.boite((fx, fy, 7.45), (2.5, 2.5, 0.24), PIERRE, 0.03)
    m.boite((fx, fy, 7.95), (1.7, 1.7, 0.9), BRIQUE, 0.03)
    m.boite((fx, fy, 8.42), (1.86, 1.86, 0.14), PIERRE, 0.02)
    m.boite((fx, fy, 8.5), (1.2, 1.2, 0.05), "braise")
    G = cotes(fx, fy, 3.5, 3.5)
    _cintre(m, G[2], 0.0, 1.5, 1.7, 0.05, "braise", 0.18)               # le creuset, vers la cour
    _cintre(m, G[1], 0.0, 1.3, 1.6, 0.05, "ombre", 0.18)                                        # la tuyère
    # Le pont de chargement : du tas de charbon au gueulard.
    m.loft([[(q, 4.7, 0.05), (q, 4.05, 0.05), (q, 4.05, 3.2), (q, 4.7, 3.2)] for q in (-4.7, -2.2)], "moellons")
    m.loft([[(-2.2, q, 3.05), (fx - 0.9, q, 7.3), (fx - 0.9, q, 7.42), (-2.2, q, 3.2)] for q in (3.35, 4.45)], "bois_taille")
    for q in (3.4, 4.4):
        m.barre((-2.2, q, 4.0), (fx - 0.9, q, 8.2), 0.045, "bois_sombre", 5)
        for i in range(6):
            t = i / 5
            m.barre((-2.2 + (fx + 1.3) * t, q, 3.15 + 4.22 * t), (-2.2 + (fx + 1.3) * t, q, 4.0 + 4.2 * t), 0.04, "bois_sombre", 5)
    for (a, h2) in ((-1.0, 4.2), (0.35, 5.6)):
        for q in (3.45, 4.35):
            m.barre((a, q, 0.0), (a, q, h2), 0.1, "bois_sombre", 6)
        m.barre((a, 3.45, 0.6), (a, 4.35, h2 - 0.4), 0.05, "bois_sombre", 5)
    for i in range(16):                                                                        # le charbon, sur sa plate-forme
        (a, b) = p.pol(-3.6, 4.36, r.uniform(0.0, 0.75), r.uniform(0, 360))
        p.rocher(m, r, (a, min(4.75, max(4.0, b)), 3.27 + 0.14 * r.random()), r.uniform(0.14, 0.24), "charbon", detail=False)
    # Les soufflets, de bois et de cuir.
    for q in (0.9, 1.75):
        m.loft([[(-1.0, q - 0.32, 0.5 + z), (-1.0, q + 0.32, 0.5 + z), (0.75, q + 0.07, 0.72 + z * 0.3), (0.75, q - 0.07, 0.72 + z * 0.3)] for z in (0.0, 0.62)], "labour")
        for z in (0.0, 0.62):
            m.loft([[(-1.08, q - 0.36, 0.48 + z + e), (-1.08, q + 0.36, 0.48 + z + e), (0.6, q + 0.1, 0.7 + z * 0.35 + e), (0.6, q - 0.1, 0.7 + z * 0.35 + e)] for e in (0.0, 0.06)], "bois_taille")
        m.boite((-0.8, q, 0.24), (0.3, 0.5, 0.48), "bois_sombre", 0.02)
        m.barre((0.7, q, 0.8), (1.15, q, 0.9), 0.06, "fer_forge", 6)
    # La coulée : le lit de sable, les gueuses, les dernières encore rouges.
    m.boite((-2.7, 1.75, 0.09), (3.0, 2.3, 0.12), "chaume", 0.02)
    m.boite((-1.35, 1.75, 0.17), (0.16, 2.1, 0.05), "braise")
    for k in range(6):
        _gueuse(m, -2.1, 0.85 + 0.36 * k, 0.19, 1.2, 0.0, "braise" if k > 3 else "fer_forge")
        _gueuse(m, -3.5, 0.85 + 0.36 * k, 0.19, 1.1)
    for z in range(4):                                                                         # les barres prêtes à partir
        for k in range(4 - z):
            m.barre((-4.75, 3.05 + 0.24 * k + 0.12 * z, 0.18 + 0.2 * z), (-2.9, 3.05 + 0.24 * k + 0.12 * z, 0.18 + 0.2 * z), 0.09, "fer_forge", 5)
    for (a, b) in ((4.35, 4.4), (3.75, 4.55)):
        _tonneau(m, a, b)


# --- La manufacture royale --------------------------------------------------------------------------------------

def manufacture(m, d, r):
    """Trois niveaux de grandes fenêtres, brique et pierre ; au milieu, le portail aux armes, le fronton et la cloche qui
    règle la journée ; derrière, la cour, ses caisses et son treuil."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    x, W, D = 0.0, 9.96, 6.3
    y = -4.72 + D * 0.5
    z, h1 = 3.4, 3.4
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-3.9, -2.35, 2.35, 3.9)):
        _vitrail(m, C[0], t, 1.15, 2.35, 0.55, 0.12, 3 * k + 1)
        for a in (-0.19, 0.19):
            commun._piece_sur_cote(m, C[0], t + a, 1.65, 0.06, 2.1, 0.07, 0.05, "bois_sombre")
        for b in (1.2, 1.85, 2.4):
            commun._piece_sur_cote(m, C[0], t, b, 1.1, 0.06, 0.07, 0.05, "bois_sombre")
    for (k, t) in enumerate((-3.4, 3.4)):
        _cintre(m, C[1], t, 1.7, 2.5, 0.05, "ombre", 0.13)
    _porte(m, C[1], 0.0, 1.2, 2.2, fronton=False)
    for e in range(2):
        h = (2.75, 2.45)[e]
        _corps(m, x, y, W, D, z, h, BRIQUE, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.09, 0.2)
        for k in (0, 1):
            L = W - 0.7
            for i in range(8):
                t = -L * 0.5 + L * (i + 0.5) / 8
                if k == 0 and abs(t) < 1.3:
                    continue
                p.fen(m, C[k], t, z + 0.55, 0.78, h - 0.95, PIERRE, ep=0.12, bord=0.1, croix=(1, 3), piece=(3 * i + e) % 16)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 2.9, "ardoise", 0.14, 0.14, "X", 2.2)
    # L'avant-corps : le portail des charrettes, les armes, le fronton.
    f = y - D * 0.5
    m.boite((x, f + 0.06, z * 0.5 + 0.15), (3.0, 0.42, z + 0.3), PIERRE, 0.03)
    A = (x, f - 0.15, 3.0, "X", 0.0, -1.0)
    _cintre(m, A, 0.0, 2.0, 2.9, 0.04, "ombre", 0.09)
    for s in (-1, 1):
        commun._piece_sur_cote(m, A, s * 0.93, 1.05, 0.12, 2.0, 0.09, 0.05, "bois_taille")
        commun._piece_sur_cote(m, A, s * 1.32, z * 0.5 + 0.2, 0.24, z + 0.1, 0.06, 0.08, PIERRE)
    for (e, zz, h) in ((0, 4.0, 1.7), (1, 6.65, 1.5)):
        p.fen(m, A, 0.0, zz, 1.2, h, PIERRE, ep=0.06, bord=0.12, croix=(2, 2), piece=6 + e)
    _medaillon(m, x, f - 0.18, 3.5, 0.27)
    _fronton(m, A, 0.0, z + 0.42, 3.3, 1.0, ep=0.09)
    _cadran(m, (x, f - 0.16, 3.0, "X", 0.0, -1.0), 0.0, z + 0.78, 0.26)
    p.toit(m, x, f + 1.2, 3.0, 2.6, z + 0.36, 1.0, "ardoise", 0.02, 0.1, "Y")
    _campanile(m, x, y, z + 2.75, 1.25, 1.05)
    for s in (-1, 1):
        for t in (2.7, 4.0):
            _lucarne(m, x + s * t, f + 0.12, z + 0.1, 0.6, 0.85, "ardoise", 1.6, bool(t > 3), int(4 * t))
        _souche(m, x + s * 4.2, y + 1.4, z + 0.5, z + 3.6, 0.6, 1.0)
        p.banniere(m, x + s * 1.62, f - 0.1, 5.9, 0.6, 1.8)
    # La cour.
    g = y + D * 0.5
    m.barre((2.0, g, 6.3), (2.0, g + 1.3, 6.3), 0.08, "bois_sombre", 6)                           # le treuil
    m.cylindre((2.0, g + 1.15, 6.12), 0.12, 0.08, "fer_forge", 9)
    m.barre((2.0, g + 1.15, 6.1), (2.0, g + 1.15, 1.55), 0.016, "corde", 4)
    _ballot(m, 2.0, g + 1.15, 1.35, 0.9, "lin")
    for (a, b, q) in ((-3.9, 2.4, 0.0), (-3.0, 2.6, 0.12), (-3.6, 3.35, -0.1), (-0.6, 3.9, 0.3), (0.4, 3.7, 0.05)):
        _coffre(m, a, b, q)
    _coffre(m, -3.5, 2.5, 0.05, z=0.55)
    for (a, b) in ((3.9, 2.5), (4.3, 3.1), (3.7, 3.2), (4.2, 3.9)):
        _tonneau(m, a, b)
    p.tas_bois(m, r, -3.0, 4.25, 1.8, True, 0)


# --- La manufacture de tissus -----------------------------------------------------------------------------------

def _tendoir(m, x, y0, y1, toiles, h=2.5, bas=0.55):
    """Une perche haute et les draps teints qui sèchent, pendus en travers."""
    n = len(toiles)
    for i in range(n + 1):
        q = y0 + (y1 - y0) * i / n
        m.barre((x, q, 0.0), (x, q, h + 0.12), 0.06, "bois_brut", 5)
    m.barre((x, y0 - 0.12, h), (x, y1 + 0.12, h), 0.05, "bois_brut", 5)
    for (i, t) in enumerate(toiles):
        a, b = y0 + (y1 - y0) * i / n + 0.09, y0 + (y1 - y0) * (i + 1) / n - 0.09
        onde = [0.0, 0.09, -0.06, 0.12]
        zs = [h + 0.05 - (h + 0.05 - bas) * k / 3 for k in range(4)]
        for s in (-1, 1):
            for k in range(3):
                m.face([(x + onde[k] + s * 0.012, a, zs[k]), (x + onde[k] + s * 0.012, b, zs[k]), (x + onde[k + 1] + s * 0.012, b, zs[k + 1]), (x + onde[k + 1] + s * 0.012, a, zs[k + 1])], t, (s, 0, 0))


def _cuve(m, x, y, teinture, R=0.72):
    m.revolution([(R + 0.14, 0.0), (R + 0.16, 0.12), (R + 0.04, 0.2), (R + 0.06, 0.72), (R + 0.14, 0.8), (R - 0.04, 0.82), (R - 0.06, 0.4)], (x, y, 0.04), BRIQUE, 14)
    m.cylindre((x, y, 0.72), R - 0.02, 0.03, teinture, 14)


def manufacture_tissus(m, d, r):
    """Le long corps des métiers sur la rue, ses hautes fenêtres ; deux ailes ; et la cour, les cuves de teinture et les
    draps de couleur qui sèchent."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.3)
    x, W, D = 0.0, 13.96, 5.2
    y = -6.75 + D * 0.5
    f = y - D * 0.5
    z = 0.0
    C = cotes(x, y, W, D)
    for (e, h) in enumerate((3.3, 3.0)):
        _corps(m, x, y, W, D, z, h, CHAUX, True, True)
        if e:
            _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.09, 0.2)
        for k in (0, 1):
            L = W - 0.8
            for i in range(9):
                t = -L * 0.5 + L * (i + 0.5) / 9
                if e == 0 and i == 4 or (k == 1 and abs(t) > 4.0):
                    continue
                p.fen(m, C[k], t, z + 0.7, 0.92, h - 1.15, PIERRE, ep=0.13, bord=0.12, croix=(1, 3), piece=(3 * i + 5 * e + k) % 16)
        z += h
    m.boite((x, y, 0.25), (W, D + 0.1, 0.5), PIERRE, 0.03)
    _porte(m, C[0], 0.0, 1.5, 2.2)
    _porte(m, C[1], 0.0, 1.3, 2.2, fronton=False)
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 2.9, "ardoise", 0.14, 0.14, "X", 2.0)
    for (i, t) in enumerate((-4.8, -2.4, 2.4, 4.8)):
        _lucarne(m, t, f + 0.12, z + 0.1, 0.72, 0.95, "ardoise", 1.7, bool(i % 2), 5 * i)
    m.boite((x, f + 1.1, z + 0.95), (2.3, 2.2, 1.9), PIERRE, 0.03)                              # le fronton, sa navette et ses draps
    A = cotes(x, f + 1.1, 2.3, 2.2)[0]
    p.fen(m, A, 0.0, z + 0.45, 0.95, 1.1, PIERRE, ep=0.1, bord=0.12, croix=(1, 1), piece=9)
    _fronton(m, A, 0.0, z + 1.95, 2.5, 0.75)
    p.toit(m, x, f + 1.4, 2.3, 2.8, z + 1.92, 0.7, "ardoise", 0.05, 0.08, "Y")
    for s in (-1, 1):
        _epi(m, x + s * 4.82, y, z + 3.1)
        _souche(m, x + s * 6.2, y + 0.9, z + 0.5, z + 3.6, 0.55, 1.0)
        p.banniere(m, x + s * 1.35, f - 0.12, 5.6, 0.65, 1.9)
    # Les ailes : la filature à gauche, le magasin à droite.
    g = y + D * 0.5
    for s in (-1, 1):
        ax, la, da = s * 5.38, 3.2, 8.0
        ay = g + da * 0.5 - 0.02
        _corps(m, ax, ay, la, da, 0.0, 3.3, "moellons", True, True)
        P = cotes(ax, ay, la, da)
        k = 3 if s < 0 else 2                                                                  # le côté de la cour
        for i in range(4):
            t = -da * 0.5 + da * (i + 0.5) / 4
            if i == 1:
                p.huis(m, P[k], t, 1.3, 2.2, "bois_taille", PIERRE, 0.12, z=0.06, bord=0.14)
            else:
                p.fen(m, P[k], t, 0.95, 1.0, 1.5, PIERRE, ep=0.1, bord=0.12, croix=(1, 2), piece=(3 * i + s) % 16)
        _bandeau(m, ax, ay, la - 0.06, da - 0.06, 3.28, 0.08, 0.16)
        p.toit(m, ax, ay - 0.1, la - 0.4, da - 0.2, 3.36, 1.7, "tuile_ocre", 0.18, 0.14, "Y", 1.3)
    # La cour : les tendoirs, les cuves, les rinçures, les ballots prêts à partir.
    _tendoir(m, -2.55, 1.6, 6.3, ("camp", "guede", "enduit_ocre"))
    _tendoir(m, -1.2, 1.6, 6.3, ("guede", "lin", "camp"))
    _tendoir(m, 0.15, 1.6, 6.3, ("enduit_ocre", "camp", "guede"))
    for (a, b, t) in ((1.55, 0.0, "guede"), (2.95, 1.0, "baie"), (1.75, 2.0, "enduit_ocre"), (2.95, 3.0, "guede")):
        _cuve(m, a, b, t)
        m.barre((a - 0.5, b - 0.3, 0.75), (a + 0.35, b + 0.35, 1.7), 0.035, "bois_taille", 5)
    m.barre((2.95, 3.0, 0.8), (2.95, 4.9, 1.6), 0.05, "bois_brut", 5)
    for (a, b, c, t) in ((1.7, 5.0, 0.2, "camp"), (2.1, 5.0, 0.2, "lin"), (2.5, 5.05, 0.2, "guede"), (1.9, 5.0, 0.52, "enduit_ocre"), (2.3, 5.02, 0.52, "camp"), (1.8, 6.0, 0.2, "lin"), (2.25, 6.0, 0.2, "guede")):
        _ballot(m, a, b, c, 0.95, t, math.pi * 0.5)
    for k in range(4):
        _sac(m, r, 3.2 + 0.18 * (k % 2), 5.3 + 0.32 * k, 0.05, 0.27)


# --- L'intendance ----------------------------------------------------------------------------------------------

def intendance(m, d, r):
    """L'hôtel de l'intendant : le corps de logis de pierre, le portail à colonnes et son grand fronton, deux pavillons aux
    toits plus hauts ; derrière, le jardin de broderies et l'aile des commis."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.3)
    x, W, D = 0.0, 13.96, 5.6
    y = -6.7 + D * 0.5
    f = y - D * 0.5
    h1, h2 = 3.4, 2.9
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    m.boite((x, y, 0.25), (W, D + 0.1, 0.5), PIERRE, 0.03)
    _corps(m, x, y, W, D, h1, h2, PIERRE)
    _bandeau(m, x, y, W - 0.04, D, h1 + 0.02, 0.1, 0.22)
    z = h1 + h2
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-3.35, -2.05, 2.05, 3.35)):
        _croisee(m, C[0], t, 1.0, 0.8, 1.6, 2 * k + 1)
        _croisee(m, C[0], t, h1 + 0.75, 0.8, 1.45, 3 * k, "rond" if k % 2 else "pointu")
    _rang(m, C[1], 1.0, 7, 0.85, 1.6, 4, False, 0.3)
    _rang(m, C[1], h1 + 0.75, 7, 0.8, 1.45, 9, False, 0.3)
    _corniche(m, x, y, W - 0.1, D, z + 0.08, 0.24)
    p.toit(m, x, y, 9.6, D, z + 0.12, 3.0, "ardoise", 0.14, 0.14, "X")
    for (i, t) in enumerate((-3.0, 3.0)):
        _lucarne(m, t, f + 0.12, z + 0.12, 0.75, 1.0, "ardoise", 1.7, bool(i), 3 + 4 * i)
    # Les pavillons, aux deux bouts.
    for s in (-1, 1):
        px, l = x + s * 5.6, 2.76
        m.boite((px, f - 0.02, (z + 1.6) * 0.5), (l, 0.24, z + 1.6), PIERRE, 0.03)
        _corps(m, px, y, l, D + 0.02, z, 1.6, PIERRE)
        A = (px, f - 0.14, l, "X", 0.0, -1.0)
        _croisee(m, A, 0.0, 1.0, 1.15, 1.6, 6 + s)
        _croisee(m, A, 0.0, h1 + 0.75, 1.15, 1.45, 11 + s, "rond")
        for e in (-1, 1):
            commun._piece_sur_cote(m, A, e * 1.18, h1 * 0.5 + 0.3, 0.26, h1 - 0.5, 0.06, 0.08, PIERRE)
            commun._piece_sur_cote(m, A, e * 1.18, h1 + h2 * 0.5 + 0.1, 0.26, h2 - 0.3, 0.06, 0.08, PIERRE)
        _bandeau(m, px, y, l - 0.06, D, h1 + 0.02, 0.18, 0.22)
        for t in (-0.62, 0.62):
            p.fen(m, A, t, z + 0.55, 0.5, 0.7, PIERRE, ep=0.08, bord=0.09, croix=(1, 1), piece=8)
        _corniche(m, px, y, l - 0.36, D, z + 1.68, 0.2)
        p.toit(m, px, y, l - 0.32, D, z + 1.72, 3.2, "ardoise", 0.14, 0.14, "Y", 1.2)
        for b in (-1, 1):
            _epi(m, px, y + b * (D * 0.5 - 1.2), z + 5.0, 0.9)
        _souche(m, px - s * 1.1, y + 1.4, z + 1.9, z + 4.7, 0.55, 1.0)
    # Le portail : quatre colonnes, le balcon, le fronton aux armes.
    _porte(m, C[0], 0.0, 1.35, 2.3)
    p.fen(m, C[0], 0.0, h1 + 0.35, 1.2, 1.95, PIERRE, ep=0.12, bord=0.14, croix=(1, 2), piece=2)
    for t in (-1.38, -1.0, 1.0, 1.38):
        m.boite((x + t, f - 0.02, 0.2), (0.34, 0.34, 0.4), PIERRE, 0.03)
        m.cylindre((x + t, f - 0.02, 1.75), 0.14, 2.7, PIERRE, 12, 0.12)
        m.boite((x + t, f - 0.02, 3.17), (0.36, 0.36, 0.18), PIERRE, 0.03)
        m.cylindre((x + t, f - 0.02, h1 + 1.65), 0.12, 2.4, PIERRE, 12, 0.1)
        m.boite((x + t, f - 0.02, h1 + 0.35), (0.3, 0.3, 0.3), PIERRE, 0.03)
    m.boite((x, f - 0.02, h1 + 0.08), (3.3, 0.42, 0.24), PIERRE, 0.03)
    m.boite((x, f + 0.5, z + 0.6), (3.5, 1.3, 1.0), PIERRE, 0.03)
    A = (x, f - 0.15, 3.5, "X", 0.0, -1.0)
    _fronton(m, A, 0.0, z + 1.16, 3.8, 1.15, ep=0.13)
    _medaillon(m, x, f - 0.22, z + 1.6, 0.36)
    p.toit(m, x, f + 1.4, 3.5, 3.0, z + 1.1, 1.12, "ardoise", 0.05, 0.1, "Y")
    p.banniere(m, x - 0.95, f - 0.18, z + 1.06, 0.62, 0.74)
    p.banniere(m, x + 0.95, f - 0.18, z + 1.06, 0.62, 0.74)
    # Derrière : l'aile des commis à gauche, le jardin et son bassin.
    g = y + D * 0.5
    ax, la, da = -5.2, 3.5, 7.9
    ay = g + da * 0.5 - 0.02
    _corps(m, ax, ay, la, da, 0.0, 3.2, CHAUX, True, True)
    P = cotes(ax, ay, la, da)
    _loggia(m, (ax + la * 0.5 + 1.1, g + 0.4), (ax + la * 0.5 + 1.1, g + da - 0.4), 0.05, 2.7, 4, 0.24, 0.12)
    for i in range(4):
        p.huis(m, P[3], -da * 0.5 + da * (i + 0.5) / 4, 0.95, 2.0, "bois_taille", PIERRE, 0.1, z=0.06, bord=0.12)
    m.loft([[(ax + la * 0.5, q, 3.35), (ax + la * 0.5 + 1.35, q, 2.75), (ax + la * 0.5 + 1.35, q, 2.88), (ax + la * 0.5, q, 3.5)] for q in (g + 0.1, g + da - 0.1)], "ardoise")
    p.toit(m, ax, ay - 0.1, la - 0.4, da - 0.2, 3.3, 1.9, "ardoise", 0.18, 0.14, "Y", 1.4)
    _parterre(m, 3.0, 1.35, 6.4, 3.0, 2)
    _parterre(m, 3.0, 5.2, 6.4, 2.6, 2)
    for (a, b) in ((-0.9, 0.2), (-0.9, 6.3), (6.4, 3.25), (-0.4, 3.25)):
        _buis(m, r, a, b, 0.36)
    m.revolution([(0.8, 0.0), (0.84, 0.1), (0.74, 0.16), (0.78, 0.4), (0.86, 0.46), (0.68, 0.48), (0.62, 0.15)], (3.0, 3.3, 0.05), PIERRE, 12)
    m.cylindre((3.0, 3.3, 0.38), 0.66, 0.03, "eau", 12)
    m.revolution([(0.16, 0.0), (0.09, 0.3), (0.14, 0.9), (0.0, 1.1)], (3.0, 3.3, 0.3), PIERRE, 9)


# --- La banque -------------------------------------------------------------------------------------------------

def banque(m, d, r):
    """Un palais de banquier : le rez-de-chaussée en bossages, fenêtres grillées et porte ferrée ; deux étages d'arcades ; la
    loge ouverte sous le toit, la corniche énorme. Derrière, la cour et la chambre forte."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.02)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D = 0.0, 9.96, 7.0
    y = -4.68 + D * 0.5
    f = y - D * 0.5
    h1 = 3.3
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for j in range(8):                                                                         # les bossages, assise après assise
        zz = 0.24 + 0.41 * j
        n = 9
        for i in range(n):
            t = -W * 0.5 + W * (i + (0.75 if j % 2 else 0.25)) / n
            if abs(t) > W * 0.5 - 0.45 or (abs(t) < 1.05 and zz < 2.95) or (abs(abs(t) - 3.15) < 1.1 and 0.9 < zz < 2.75):
                continue
            commun._piece_sur_cote(m, C[0], t, zz, W / n - 0.07, 0.35, 0.09, 0.09, PIERRE)
        for a in (-1, 1):
            commun._piece_sur_cote(m, C[0], a * (W * 0.5 - (0.36 if j % 2 else 0.24)), zz, 0.7 if j % 2 else 0.46, 0.35, 0.11, 0.11, PIERRE)
    _cintre(m, C[0], 0.0, 1.55, 2.75, 0.04, "ombre", 0.17)
    commun._piece_sur_cote(m, C[0], 0.0, 1.0, 1.42, 1.95, 0.08, 0.07, "bois_sombre")
    for zz in (0.35, 0.95, 1.55):                                                              # pentures et clous
        commun._piece_sur_cote(m, C[0], 0.0, zz, 1.42, 0.1, 0.11, 0.04, "fer_forge")
        for i in range(6):
            commun._piece_sur_cote(m, C[0], -0.6 + 0.24 * i, zz + 0.3, 0.06, 0.06, 0.11, 0.04, "fer_forge")
    for s in (-1, 1):
        p.fen(m, C[0], s * 3.15, 1.15, 1.2, 1.35, PIERRE, ep=0.13, bord=0.16, croix=(0, 0), piece=4 + s)
        for i in range(5):
            m.barre(commun._P(C[0], s * 3.15 - 0.48 + 0.24 * i, 1.13, 0.17), commun._P(C[0], s * 3.15 - 0.48 + 0.24 * i, 2.52, 0.17), 0.024, "fer_forge", 4)
        for q in (1.45, 1.85, 2.25):
            m.barre(commun._P(C[0], s * 3.15 - 0.62, q, 0.17), commun._P(C[0], s * 3.15 + 0.62, q, 0.17), 0.022, "fer_forge", 4)
        m.boite((x + s * 3.15, f - 0.25, 0.3), (2.3, 0.42, 0.5), PIERRE, 0.03)                     # le banc de pierre où l'on attend
        m.barre((x + s * 1.35, f - 0.05, 2.55), (x + s * 1.35, f - 0.42, 2.75), 0.03, "fer_forge", 5)  # lanternes
        m.boite((x + s * 1.35, f - 0.42, 2.98), (0.2, 0.2, 0.36), "fer_forge", 0.02)
        m.boite((x + s * 1.35, f - 0.42, 2.98), (0.215, 0.13, 0.26), "enduit_ocre", 0.0)
    z = h1
    for e in range(2):
        h = (2.7, 2.35)[e]
        _corps(m, x, y, W, D, z, h, PIERRE)
        _bandeau(m, x, y, W - 0.04, D, z + 0.03, 0.12, 0.22)
        for i in range(5):
            t = (W - 0.9) * ((i + 0.5) / 5 - 0.5)
            _vitrail(m, C[0], t, 0.95, h - 0.75, z + 0.5, 0.12, 3 * i + 5 * e)
            commun._piece_sur_cote(m, C[0], t, z + 0.5 + (h - 0.95) * 0.5, 0.09, h - 0.95, 0.09, 0.06, PIERRE)
            commun._piece_sur_cote(m, C[0], t, z + h - 0.75, 0.9, 0.08, 0.09, 0.06, PIERRE)
        _rang(m, C[1], z + 0.6, 4, 0.8, h - 1.15, 3 + 7 * e)
        z += h
    # La loge, sous le toit ; la corniche.
    _bandeau(m, x, y, W - 0.04, D, z + 0.03, 0.12, 0.2)
    m.boite((x, y + 0.5, z + 0.95), (W - 1.1, D - 1.3, 1.9), CHAUX, 0.02)
    u, v = W * 0.5 - 0.22, D * 0.5 - 0.22
    for (a, b, n) in (((-u, y - v), (u, y - v), 8), ((u, y - v), (u, y + v), 5), ((u, y + v), (-u, y + v), 8), ((-u, y + v), (-u, y - v), 5)):
        for i in range(n):
            (q, w) = (a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n)
            m.boite((q, w, z + 0.2), (0.32, 0.32, 0.22), PIERRE, 0.02)
            m.cylindre((q, w, z + 0.92), 0.11, 1.3, PIERRE, 9, 0.095)
            m.boite((q, w, z + 1.66), (0.32, 0.32, 0.18), PIERRE, 0.02)
    m.boite((x, y, z + 1.84), (W - 0.1, D, 0.22), PIERRE, 0.03)
    _corniche(m, x, y, W - 0.1, D, z + 2.2, 0.42)
    p.toit(m, x, y, W - 0.7, D + 0.3, z + 2.24, 1.7, "tuile_ocre", 0.3, 0.14, "X", 3.6)
    p.banniere(m, x - 1.0, f - 0.16, h1 + 2.55, 0.62, 1.8)
    p.banniere(m, x + 1.0, f - 0.16, h1 + 2.55, 0.62, 1.8)
    m.boite((x, f - 0.14, h1 + 0.02), (0.9, 0.16, 0.95), "camp", 0.05)                           # l'écu aux trois besants
    for (a, b) in ((-0.2, 0.18), (0.2, 0.18), (0.0, -0.16)):
        m.sphere((x + a, f - 0.24, h1 + b), 0.13, "bronze", 9, 6)
    # Derrière : la chambre forte, les coffres, une charrette d'espèces.
    g = y + D * 0.5
    m.boite((3.0, g + 1.0, 1.15), (3.3, 2.0, 2.3), PIERRE, 0.03)
    V = cotes(3.0, g + 1.0, 3.3, 2.0)
    p.huis(m, V[1], 0.0, 1.1, 1.7, "fer_forge", PIERRE, 0.14, z=0.06, bord=0.16)
    _bandeau(m, 3.0, g + 1.0, 3.26, 2.0, 2.34, 0.08, 0.16)
    p.toit(m, 3.0, g + 1.0, 2.9, 2.0, 2.42, 0.55, "tuile_ocre", 0.18, 0.12, "X", 0.9)
    for (a, b, q) in ((-3.8, 3.3, 0.1), (-2.8, 3.5, -0.05), (-3.4, 4.2, 0.0), (-1.4, 4.3, 0.3)):
        _coffre(m, a, b, q)
    _buis(m, r, -0.2, 3.1, 0.34)
    _buis(m, r, 0.7, 4.3, 0.34)


# --- Les immeubles de brique ------------------------------------------------------------------------------------

def logis_immeuble(m, d, r):
    """Trois étages de brique et de pierre sous un grand toit d'ardoise : une famille par étage."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    z = _maison(m, 0.0, 9.96, 6.4, 3, BRIQUE, 3.0, 2.55, 2.3, porte=0.0, frontons=True, lucarnes=(-3.3, 0.0, 3.3), ht=2.9, piece=3, n=5)
    C = cotes(0.0, -4.86 + 3.2, 9.96, 6.4)
    for (k, t) in enumerate((-3.7, -1.95, 1.95, 3.7)):
        _croisee(m, C[0], t, 0.98, 0.8, 1.35, 3 * k + 1)
    for (t, k) in ((-2.95, 0), (-0.98, 0), (0.98, 0), (2.95, 0)):                                 # chaînes de pierre, de haut en bas
        commun._piece_sur_cote(m, C[0], t, (3.0 + z) * 0.5, 0.24, z - 3.1, 0.05, 0.08, PIERRE)
    for s in (-1, 1):
        _souche(m, s * 4.55, -1.6, z + 0.4, z + 4.0, 0.5, 1.0)
        _souche(m, s * 1.65, -1.2, z + 1.6, z + 4.0, 0.5, 0.9)
        p.banniere(m, s * 0.95, -5.0, 5.4, 0.5, 1.7)
    m.barre((-4.4, 2.4, 2.2), (0.4, 2.4, 2.2), 0.014, "corde", 4)                                 # la lessive, dans la cour
    for q in (-4.4, 0.4):
        m.barre((q, 2.4, 0.0), (q, 2.4, 2.3), 0.05, "bois_brut", 5)
    for (i, t) in enumerate(("lin", "guede", "lin", "enduit_ocre")):
        for s in (-1, 1):
            m.face([(-4.1 + 1.1 * i, 2.4 + 0.01 * s, 2.2), (-3.3 + 1.1 * i, 2.4 + 0.01 * s, 2.2), (-3.3 + 1.1 * i, 2.4 + 0.01 * s, 1.2), (-4.1 + 1.1 * i, 2.4 + 0.01 * s, 1.2)], t, (0, s, 0))
    p.tas_bois(m, r, 3.4, 4.2, 1.8, True, 0)
    for (a, b) in ((-4.3, 4.3), (-3.7, 4.4), (1.6, 4.4)):
        _tonneau(m, a, b)
    _buis(m, r, 4.2, 2.6)


def logis_b_immeuble(m, d, r):
    """Deux immeubles mitoyens : l'un de brique à pignon sur la rue, l'autre plus sobre, sa boutique d'angle murée en porche."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    za = _maison(m, 2.49, 4.98, 6.0, 3, BRIQUE, 2.9, 2.4, 2.25, porte=1.45, baie=(-0.75, 2.1), lucarnes=(-1.1, 1.1), ht=2.8, piece=9)
    # À gauche : le pignon à redents.
    x, W, D = -2.49, 4.98, 6.6
    y = -4.86 + D * 0.5
    f = y - D * 0.5
    z = 3.1
    _corps(m, x, y, W, D, 0.0, z, PIERRE)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    _porte(m, C[0], -1.4, 0.95, 2.0, fronton=False)
    _croisee(m, C[0], 0.2, 0.95, 0.8, 1.3, 4)
    _croisee(m, C[0], 1.6, 0.95, 0.8, 1.3, 7)
    for (e, h) in enumerate((2.5, 2.35, 2.2)):
        _corps(m, x, y, W, D, z, h, BRIQUE, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02)
        _rang(m, C[0], z + 0.62, 3, 0.8, h - 1.15, 2 + 5 * e, e == 0)
        _rang(m, C[1], z + 0.66, 2, 0.75, h - 1.2, 6 + e)
        z += h
    ht = 3.2
    p.toit(m, x, y + 0.15, W - 0.3, D - 0.5, z, ht, "ardoise", 0.12, 0.14, "Y")
    for (yy, e) in ((f + 0.14, 0), (y + D * 0.5 - 0.14, 1)):
        for k in range(6):                                                                     # les redents
            l = W - 0.02 - 0.82 * k
            m.boite((x, yy, z + 0.3 + 0.6 * k), (l, 0.28, 0.62), BRIQUE, 0.01)
            for s in (-1, 1):
                m.boite((x + s * (l * 0.5 - 0.21), yy, z + 0.64 + 0.6 * k), (0.46, 0.38, 0.1), PIERRE, 0.02)
    G = (x, f, W, "X", 0.0, -1.0)
    _croisee(m, G, 0.0, z + 0.5, 0.85, 1.15, 12)
    _epi(m, x, f + 0.14, z + 3.6, 0.7)
    _souche(m, x - 1.6, y + 1.2, z + 0.4, z + 3.4, 0.5, 0.9)
    _souche(m, 4.55, -1.9, za + 0.4, za + 3.7, 0.5, 0.9)
    m.barre((0.0, -4.86, 4.4), (0.0, -5.85, 4.4), 0.035, "fer_forge", 5)
    p.banniere(m, 0.0, -5.45, 4.38, 0.55, 0.95, (1, 0))
    m.boite((2.5, 3.3, 0.9), (3.6, 1.9, 1.8), "bois_taille", 0.02)                                # la remise
    p.toit(m, 2.5, 3.3, 3.6, 1.9, 1.8, 0.7, "tuile_ocre", 0.2, 0.1, "X")
    p.huis(m, cotes(2.5, 3.3, 3.6, 1.9)[0], 0.0, 1.3, 1.5, "bois_sombre", "bois_sombre", 0.08, z=0.06, bord=0.1)
    p.tas_bois(m, r, -3.0, 4.2, 1.9, True, 0)
    for (a, b) in ((-0.9, 3.0), (-0.4, 3.5)):
        _tonneau(m, a, b)
    _buis(m, r, -4.2, 2.9)


def maison_immeuble(m, d, r):
    """La maison que l'on bâtit soi-même, devenue immeuble : cinq travées de brique, la galerie sur la cour."""
    p.sol(m, r, 4.7, 4.6, "sol", irreg=0.05)
    _dallage(m, r, 4.2, 4.2, 1.2)
    x, W, D = 0.0, 9.96, 5.6
    y = -4.86 + D * 0.5
    z = 2.95
    _corps(m, x, y, W, D, 0.0, z, PIERRE)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    _porte(m, C[0], 0.0, 1.05, 2.05)
    for (k, t) in enumerate((-3.7, -1.95, 1.95, 3.7)):
        _croisee(m, C[0], t, 0.95, 0.8, 1.3, 2 * k + 1)
    for t in (-3.6, 0.0, 3.6):
        p.huis(m, C[1], t, 0.95, 2.0, "bois_taille", PIERRE, 0.12, z=0.08, bord=0.14)
    for (e, h) in enumerate((2.4, 2.25, 2.1)):
        _corps(m, x, y, W, D, z, h, BRIQUE, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02)
        _rang(m, C[0], z + 0.6, 5, 0.82, h - 1.12, 3 + 6 * e, e == 0)
        _rang(m, C[1], z + 0.64, 5, 0.72, h - 1.17, 8 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 3.0, "ardoise", 0.14, 0.14, "X", 1.9)
    for (i, t) in enumerate((-2.3, 0.0, 2.3)):
        _lucarne(m, x + t, y - D * 0.5 + 0.12, z + 0.1, 0.72, 1.0, "ardoise", 1.7, i != 1, 5 * i + 2)
    for s in (-1, 1):
        _souche(m, x + s * 4.0, y + 0.9, z + 0.5, z + 3.7, 0.55, 1.1)
        _epi(m, x + s * 2.93, y, z + 3.2)
    g = y + D * 0.5
    _loggia(m, (-4.6, g + 1.5), (4.6, g + 1.5), 0.05, 2.35, 5, 0.26, 0.12)
    _loggia(m, (-4.6, g + 1.5), (4.6, g + 1.5), 2.6, 2.1, 5, 0.22, 0.1)                            # deux galeries, l'une sur l'autre
    m.boite((x, g + 0.85, 2.5), (9.4, 1.75, 0.16), "bois_sombre", 0.02)
    m.loft([[(q, g, 5.45), (q, g + 1.75, 4.75), (q, g + 1.75, 4.88), (q, g, 5.58)] for q in (-4.85, 4.85)], "ardoise")
    m.barre((0.95, -4.86, 4.3), (0.95, -5.9, 4.3), 0.035, "fer_forge", 5)
    p.banniere(m, 0.95, -5.5, 4.27, 0.6, 1.0, (1, 0))
    p.tas_bois(m, r, -2.6, 4.0, 1.7, True, 0)
    for (a, b) in ((0.2, 4.1), (0.85, 4.0), (3.9, 4.2)):
        _tonneau(m, a, b, 0.27, 0.7)


def _boutique_immeuble(m, r, quoi, toiles, arcades, toit, croupe, h1=3.2):
    x, W, D = 0.0, 9.96, 6.1
    y = -4.72 + D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for (k, (t, l)) in enumerate(arcades):
        _arcade_de_boutique(m, C[0], t, l, toiles[k % len(toiles)], quoi, r)
    p.huis(m, C[1], 1.4, 1.3, 2.1, "bois_taille", PIERRE, 0.12, z=0.06, bord=0.14)
    p.fen(m, C[1], -2.4, 1.0, 1.0, 1.2, PIERRE, ep=0.1, bord=0.12, croix=(1, 1), piece=6)
    z = h1
    for (e, h) in enumerate((2.6, 2.4, 2.2)):
        _corps(m, x, y, W, D, z, h, BRIQUE, True, True)
        _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.1, 0.2)
        _rang(m, C[0], z + 0.66, 5, 0.85, h - 1.18, 2 + 5 * e, e == 0)
        _rang(m, C[1], z + 0.68, 4, 0.75, h - 1.22, 7 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    if croupe:
        p.toit(m, x, y, W - 0.3, D, z + 0.1, toit, "ardoise", 0.14, 0.14, "X", croupe)
    else:
        _pignons(m, x, y, W, D, z, toit, BRIQUE)
        p.toit(m, x, y, W - 0.44, D, z + 0.1, toit, "ardoise", 0.16, 0.14, "X")
    return (x, y, W, D, z)


def boutique_immeuble(m, d, r):
    """Le drapier de la capitale : trois arcades, trois étages de brique, la lucarne des ballots et son treuil."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    (x, y, W, D, z) = _boutique_immeuble(m, r, "draps", ("camp", "guede", "enduit_ocre"), ((-3.3, 2.1), (3.3, 2.1), (-0.95, 1.9)), 3.0, 0.0)
    C = cotes(x, y, W, D)
    f = y - D * 0.5
    _porte(m, C[0], 1.2, 0.95, 2.15, fronton=False)
    m.boite((0.0, f + 1.0, z + 0.95), (1.7, 2.0, 1.8), PIERRE, 0.02)
    L = cotes(0.0, f + 1.0, 1.7, 2.0)
    _cintre(m, L[0], 0.0, 0.95, 1.4, z + 0.2, "ombre", 0.1)
    _fronton(m, L[0], 0.0, z + 1.88, 1.9, 0.6)
    p.toit(m, 0.0, f + 1.2, 1.7, 2.4, z + 1.86, 0.57, "ardoise", 0.06, 0.08, "Y")
    m.barre((0.0, f + 0.1, z + 1.75), (0.0, f - 1.0, z + 1.75), 0.07, "bois_sombre", 6)
    m.barre((0.0, f - 0.9, z + 1.7), (0.0, f - 0.9, z - 0.6), 0.014, "corde", 4)
    _ballot(m, 0.0, f - 0.9, z - 0.8, 0.75, "enduit_rouge")
    for (i, s) in enumerate((-1, 1)):
        _lucarne(m, s * 3.1, f + 0.12, z + 0.1, 0.72, 1.0, "ardoise", 1.7, True, 3 + 6 * i)
        _souche(m, x + s * 4.5, y + 0.2, z + 0.6, z + 3.9, 0.55, 1.1)
        p.banniere(m, s * 2.0, f - 0.14, 5.55, 0.5, 1.6)
    for (a, b, q) in ((-3.0, 2.6, 0.0), (-3.0, 3.25, 0.1), (-2.1, 2.75, 0.2), (3.2, 3.6, 0.0)):
        _coffre(m, a, b, q)
    for (a, b, c, t) in ((-0.9, 2.9, 0.2, "camp"), (-0.55, 2.95, 0.2, "lin"), (-0.72, 2.92, 0.44, "guede")):
        _ballot(m, a, b, c, 0.9, t, math.pi * 0.5)


def boutique_b_immeuble(m, d, r):
    """L'apothicaire de la capitale : trois étages de brique sous une haute croupe, ses pots de faïence, son jardin."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    (x, y, W, D, z) = _boutique_immeuble(m, r, "pots", ("guede", "camp"), ((-3.05, 2.6), (3.05, 2.6)), 3.3, 2.1)
    C = cotes(x, y, W, D)
    f = y - D * 0.5
    _porte(m, C[0], 0.0, 1.1, 2.15)
    for t in (-2.95, -1.0, 1.0, 2.95):
        commun._piece_sur_cote(m, C[0], t, (3.2 + z) * 0.5, 0.24, z - 3.3, 0.06, 0.08, PIERRE)
    for s in (-1, 1):
        _epi(m, x + s * ((W - 0.3) * 0.5 - 2.1), y, z + 3.5)
        _souche(m, x + s * 3.9, y + 1.3, z + 0.6, z + 3.9, 0.6, 1.0)
    for (i, t) in enumerate((-2.05, 2.05)):
        _lucarne(m, t, f + 0.12, z + 0.1, 0.8, 1.05, "ardoise", 1.8, bool(i), 4 + 5 * i)
    _parterre(m, -1.6, 3.5, 5.0, 2.2, 2)
    m.boite((3.6, 3.4, 0.24), (1.2, 1.2, 0.42), BRIQUE, 0.03)
    m.revolution([(0.5, 0.0), (0.55, 0.35), (0.42, 0.55), (0.3, 0.6), (0.24, 0.95), (0.12, 1.15), (0.0, 1.18)], (3.6, 3.4, 0.45), "cuivre", 12)
    _tonneau(m, 4.4, 4.2, 0.28, 0.72)


# --- Le galion -------------------------------------------------------------------------------------------------

LG, BG, HG, ZG = 12.6, 2.05, 2.5, -0.85                # long, demi-large, haut du bord, quille sous l'eau


def _sections():
    return _bordage(LG, BG, HG, 1.35, n=17)


def _coque_de_galion(m, x0, y0, z0, k=1.0, bordee=1.0, n=6):
    """La coque : bordé, préceintes, étrave et tableau. « bordee » : jusqu'où monte le bordé (chantier). Rend les couples."""
    S = _sections()
    P = lambda u, t, v: (x0 + u * k, y0 + t * k, z0 + v * k)
    prof = [[P(u, t, v) for (u, v) in _membrure(b, a, c, 0.5, n)] for (t, b, a, c) in S]
    w = len(prof[0])
    for i in range(len(prof) - 1):
        for j in range(w - 1):
            q = [prof[i][j], prof[i][j + 1], prof[i + 1][j + 1], prof[i + 1][j]]
            haut = 1 - min(j, w - 2 - j) / ((w - 2) * 0.5)                                     # 1 au plat-bord, 0 à la quille
            if haut > bordee and i > 1:
                continue
            c = [sum(v[a] for v in q) / 4 for a in range(3)]
            for s in (1, -1):
                m.face(q, "bois_sombre" if (haut > 0.55 and haut < 0.8) or haut < 0.3 else "bois_taille", (s * (c[0] - x0), 0.0, s * (c[2] - z0 - 1.5 * k)))
    return prof


def galion(m, d, r):
    """Le grand navire du royaume : l'eau est à l'origine, la proue vers -Y. Éperon, château arrière à galerie et à lanterne,
    douze sabords et leurs pièces, trois mâts dont le jeu pose les voiles (voir age05 dans dessin.gd)."""
    prof = _coque_de_galion(m, 0.0, 0.0, ZG)
    w = len(prof[0])
    for (j, e) in ((0, 0.09), (1, 0.07), (2, 0.06), (w - 3, 0.06), (w - 2, 0.07), (w - 1, 0.09)):   # préceintes et lisse
        for (a, b) in zip(prof, prof[1:]):
            m.barre(a[j], b[j], e, "bois_sombre" if j in (0, w - 1) else "enduit_ocre", 5)
    zp = ZG + 1.9                                                                              # le pont
    S = _sections()
    pont = range(1, 16)
    m.face([(-S[i][1] * 0.9, S[i][0], zp) for i in pont] + [(S[i][1] * 0.9, S[i][0], zp) for i in reversed(pont)], "bois_taille", (0, 0, 1))
    # Le château arrière : deux ponts, la galerie, les fenêtres du capitaine, la lanterne.
    for (yy, l, b, z0, h) in ((4.15, 3.5, 3.2, zp - 0.2, 1.45), (4.95, 2.1, 2.7, zp + 1.25, 1.15)):
        m.loft([[(-b * 0.5 * k, yy + s * l * 0.5, z0), (b * 0.5 * k, yy + s * l * 0.5, z0), (b * 0.46 * k, yy + s * l * 0.5, z0 + h), (-b * 0.46 * k, yy + s * l * 0.5, z0 + h)] for (s, k) in ((-1, 1.0), (1, 0.88))], "bois_taille")
        m.boite((0, yy, z0 + h + 0.04), (b * 0.94, l + 0.1, 0.1), "bois_sombre", 0.02)
        for s in (-1, 1):
            m.barre((s * b * 0.5, yy - l * 0.5, z0 + h * 0.55), (s * b * 0.44, yy + l * 0.5, z0 + h * 0.55), 0.06, "camp", 5)
            for i in range(5):                                                                 # la rambarde
                q = yy - l * 0.5 + l * i / 4
                m.barre((s * b * 0.44, q, z0 + h + 0.05), (s * b * 0.44, q, z0 + h + 0.5), 0.035, "bois_sombre", 4)
            m.barre((s * b * 0.44, yy - l * 0.5, z0 + h + 0.5), (s * b * 0.44, yy + l * 0.5, z0 + h + 0.5), 0.045, "enduit_ocre", 5)
    A = (0.0, 5.92, 2.6, "X", 0.0, 1.0)                                                         # le tableau
    for (z, n) in ((zp + 0.35, 4), (zp + 1.55, 3)):
        for i in range(n):
            commun.vitre_sur_cote(m, A, -1.0 + 2.0 * (i + 0.5) / n, z + 0.2, 0.36, 0.5, 0.06, "vitre_fenetre", 3 * i + 1)
            commun.cadre(m, A, -1.0 + 2.0 * (i + 0.5) / n, z + 0.2, 0.36, 0.5, 0.06, 0.0, 0.1, "enduit_ocre")
    m.boite((0, 6.02, zp - 0.1), (2.7, 0.5, 0.1), "bois_sombre", 0.02)                             # la galerie
    for i in range(8):
        m.barre((-1.3 + 0.37 * i, 6.24, zp - 0.05), (-1.3 + 0.37 * i, 6.24, zp + 0.3), 0.03, "enduit_ocre", 4)
    m.barre((-1.32, 6.24, zp + 0.32), (1.32, 6.24, zp + 0.32), 0.04, "enduit_ocre", 5)
    m.boite((0, 5.95, zp + 2.75), (0.9, 0.1, 0.55), "camp", 0.03)
    m.barre((0, 6.0, zp + 2.5), (0, 6.25, zp + 3.0), 0.035, "fer_forge", 5)
    m.revolution([(0.05, 0.0), (0.15, 0.1), (0.17, 0.35), (0.08, 0.5), (0.0, 0.6)], (0, 6.28, zp + 2.95), "bronze", 8)
    m.boite((0, 6.3, ZG + 0.95), (0.12, 0.5, 2.1), "bois_sombre", 0.02)                             # le gouvernail
    # Le gaillard d'avant, le beaupré et l'éperon.
    m.boite((0, -4.0, zp + 0.42), (2.5, 1.9, 0.9), "bois_taille", 0.03)
    m.boite((0, -4.0, zp + 0.9), (2.66, 2.06, 0.1), "bois_sombre", 0.02)
    for s in (-1, 1):
        m.barre((s * 1.25, -4.95, zp + 1.3), (s * 1.25, -3.05, zp + 1.3), 0.045, "enduit_ocre", 5)
        for q in (-4.95, -4.3, -3.65, -3.05):
            m.barre((s * 1.25, q, zp + 0.92), (s * 1.25, q, zp + 1.3), 0.035, "bois_sombre", 4)
    m.loft([[(-0.34, -5.6, zp + 0.2 + z), (0.34, -5.6, zp + 0.2 + z), (0.05, -7.5, zp + 0.55 + z * 0.4), (-0.05, -7.5, zp + 0.55 + z * 0.4)] for z in (0.0, 0.3)], "bois_sombre")
    m.barre((0, -4.8, zp + 0.9), (0, -8.2, zp + 2.35), 0.12, "bois_taille", 7, 0.06)
    m.boule((0, -7.55, zp + 0.72), 0.2, "bronze", 1, (0.7, 1.2, 1.0))                             # la figure de proue
    # Les sabords, trois de chaque bord à la batterie, trois sur le pont.
    for s in (-1, 1):
        for (i, q) in enumerate((-2.3, -0.9, 0.5, 1.9)):
            b = BG * (0.1 + 0.9 * (1 - abs(q / (LG * 0.5)) ** 2.8)) * 0.985
            m.boite((s * b, q, ZG + 1.55), (0.12, 0.44, 0.38), "ombre", 0.0)
            m.boite((s * (b + 0.13), q, ZG + 1.86), (0.32, 0.46, 0.05), "camp", 0.01)
            m.barre((s * (b - 0.2), q, ZG + 1.55), (s * (b + 0.42), q, ZG + 1.57), 0.1, "bronze", 9, 0.085)
            m.barre((s * (b + 0.415), q, ZG + 1.57), (s * (b + 0.425), q, ZG + 1.57), 0.06, "ombre", 9)
    # Sur le pont : écoutille, chaloupe, tonneaux, cabestan ; le pied des trois mâts.
    m.boite((0, 1.0, zp + 0.1), (1.2, 1.3, 0.2), "bois_sombre", 0.02)
    for i in range(5):
        m.boite((-0.44 + 0.22 * i, 1.0, zp + 0.22), (0.08, 1.2, 0.05), "bois_taille")
    m.revolution([(0.22, 0.0), (0.16, 0.3), (0.26, 0.55), (0.26, 0.68), (0.0, 0.7)], (0, 2.0, zp), "bois_sombre", 9)
    for (a, b) in ((-0.95, -1.7), (-0.5, -2.1), (0.95, -1.6), (0.6, -2.15)):
        _tonneau(m, a, b, 0.25, 0.66, zp)
    _coffre(m, -1.05, 0.1, 1.5, 0.75, zp)
    _coffre(m, 1.05, -0.2, 1.6, 0.75, zp)
    for (a, b) in ((0.0, zp), (-3.55, zp + 0.92), (3.55, zp + 1.25)):
        m.barre((0, a, b - 0.1), (0, a, b + 0.35), 0.21, "bois_sombre", 8)


def galion_voilure(m, d, r):
    """Un mât et ses voiles carrées, le pied à l'origine : basse voile, hune, hunier, haubans, pavillon. Le jeu en pose trois."""
    m.barre((0, 0, 0), (0, 0, 9.4), 0.15, "bois_taille", 9, 0.06)
    for (z0, z1, l0, l1, gonfle, basse) in ((5.15, 1.35, 2.75, 2.95, 0.85, True), (8.5, 5.65, 1.75, 2.55, 0.65, False)):
        m.barre((-l0 - 0.2, -0.2, z0), (l0 + 0.2, -0.2, z0), 0.08, "bois_sombre", 6)
        nx, nz = 9, 6
        L = lambda k: l0 + (l1 - l0) * k / nz
        P = lambda i, k, s=1: (L(k) * (2 * i / nx - 1), -0.26 + 0.02 * s - gonfle * math.sin(math.pi * k / nz * 0.92) * (0.5 + 0.5 * math.sin(math.pi * i / nx)), z0 - 0.05 - (z0 - z1) * k / nz)
        for i in range(nx):
            for k in range(nz):
                rouge = basse and i % 3 == 1                                                   # les laizes du joueur, sur la basse voile
                for s in (1, -1):
                    m.face([P(i, k, s), P(i + 1, k, s), P(i + 1, k + 1, s), P(i, k + 1, s)], "camp" if rouge else "lin", (0, s, 0.1))
        for i in (0, nx):
            m.barre(P(i, nz), ((-1.5 if i == 0 else 1.5), 1.9 if basse else 0.0, 0.15 if basse else 5.3), 0.014, "corde", 4)
    m.revolution([(0.24, 0.0), (0.52, 0.14), (0.58, 0.5), (0.5, 0.5), (0.44, 0.18)], (0, 0, 5.35), "bois_sombre", 11)
    for s in (-1, 1):
        for y in (0.3, 0.75, 1.2):
            m.barre((s * 0.1, 0.02, 5.4), (s * 1.75, y, 0.1), 0.016, "corde", 4)
        for k in range(5):
            t = 0.12 + 0.17 * k
            m.barre((s * (1.75 - 1.65 * t), 0.3 - 0.28 * t, 0.1 + 5.3 * t), (s * (1.75 - 1.65 * t), 1.2 - 1.18 * t, 0.1 + 5.3 * t), 0.012, "corde", 3)
        m.face([(0, 0.02 * s, 9.4), (0, 0.02 * s, 8.95), (0.12, 1.5, 9.1)], "camp", (s, 0, 0))
        m.barre((0, 0, 8.4), (s * 0.5, 0.05, 5.75), 0.012, "corde", 4)


# --- Le Grand arsenal naval ------------------------------------------------------------------------------------

def arsenal_naval(m, d, r):
    """Deux cales vers l'eau : l'une couverte, haute halle sur piliers de pierre ; l'autre à ciel ouvert, un galion en
    membrures sous ses étais. Au fond, le magasin général et la tour de l'horloge ; sur le quai, les pièces et les mâts."""
    p.sol(m, r, 6.95, 6.95, "terre_battue", irreg=0.02)
    # Le magasin général, au fond, d'un bord à l'autre.
    x, y, W, D = 0.0, 5.2, 13.96, 3.5
    z = 0.0
    for (e, h) in enumerate((3.2, 2.6)):
        _corps(m, x, y, W, D, z, h, PIERRE if e == 0 else CHAUX, True, True)
        C = cotes(x, y, W, D)
        _rang(m, C[1], z + 0.85, 7, 0.8, h - 1.4, 5 * e)
        if e:
            _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.09, 0.2)
            for t in (-5.6, -3.6, 1.2, 3.2, 5.2):
                _croisee(m, C[0], t, z + 0.65, 0.8, h - 1.2, int(t * 3))
        z += h
    C = cotes(x, y, W, D)
    for t in (1.6, 4.4):
        _cintre(m, C[0], t, 1.9, 2.5, 0.05, "ombre", 0.14)
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 2.0, "tuile_ocre", 0.16, 0.14, "X", 1.4)
    for t in (-4.4, 1.2, 4.4):
        _lucarne(m, t, y - D * 0.5 + 0.12, z + 0.1, 0.62, 0.8, "tuile_ocre", 1.3, t > 2, 4)
    # La tour de l'horloge.
    tx, ty, l, ht = -0.75, 3.2, 1.9, 8.0
    _corps(m, tx, ty, l, l, 0.0, ht, PIERRE)
    T = cotes(tx, ty, l, l)
    _porte(m, T[0], 0.0, 0.8, 1.9, fronton=False)
    _croisee(m, T[0], 0.0, 3.7, 0.6, 1.1, 5)
    _cadran(m, T[0], 0.0, 6.6, 0.62)
    for zz in (3.3, 5.6):
        _bandeau(m, tx, ty, l, l, zz, 0.08, 0.18)
    _campanile(m, tx, ty, ht - 0.75, 1.75, 1.1)
    p.banniere(m, tx, ty - l * 0.5 - 0.1, 5.4, 0.7, 1.6)
    # La cale couverte : piliers de pierre, arcs sur le front, toit de tuiles.
    cx, cy, w, dd, h = -4.1, -1.3, 5.6, 9.4, 4.6
    f, g = cy - dd * 0.5, cy + dd * 0.5
    for s in (-1, 1):
        for i in range(6):
            q = f + 0.4 + (dd - 0.8) * i / 5
            m.boite((cx + s * (w * 0.5 - 0.3), q, h * 0.5), (0.55, 0.62, h), PIERRE, 0.03)
            m.boite((cx + s * (w * 0.5 - 0.3), q, h - 0.12), (0.72, 0.8, 0.2), PIERRE, 0.02)
        m.boite((cx + s * (w * 0.5 - 0.3), cy, h + 0.14), (0.5, dd, 0.34), "bois_sombre", 0.02)
    for q in (f + 0.3, g - 0.1):                                                               # les pignons ajourés d'un arc
        R = w * 0.5 - 0.62
        G = [(-w * 0.5, h - 1.9)] + [(-w * 0.5 + 0.55, h - 1.9)] + [(-R * math.cos(math.pi * i / 12), h - 1.9 + R * 0.86 * math.sin(math.pi * i / 12)) for i in range(13)] + [(w * 0.5 - 0.55, h - 1.9), (w * 0.5, h - 1.9)]
        haut = lambda u: h + 0.3 + 2.35 * (1 - abs(u) / (w * 0.5))
        for (a, b) in zip(G, G[1:]):
            if b[0] - a[0] > 0.01:
                m.loft([[(cx + a[0], q + e, a[1]), (cx + b[0], q + e, b[1]), (cx + b[0], q + e, haut(b[0])), (cx + a[0], q + e, haut(a[0]))] for e in (-0.22, 0.22)], BRIQUE)
        for (a, b) in zip(G[2:-2], G[3:-2]):
            m.barre((cx + a[0], q - 0.24, a[1]), (cx + b[0], q - 0.24, b[1]), 0.13, PIERRE, 4)
    _medaillon(m, cx, f + 0.05, h + 1.35, 0.42)
    p.toit(m, cx, cy + 0.1, w - 0.1, dd - 0.3, h + 0.3, 2.35, "tuile_ocre", 0.2, 0.15, "Y")
    p.banniere(m, cx, f + 0.02, h + 0.55, 0.9, 1.4)
    for s in (-1, 1):                                                                          # sa pente, et une galère qui attend
        m.barre((cx + s * 0.8, g - 0.5, 0.5), (cx + s * 0.8, -6.95, 0.03), 0.14, "bois_sombre", 6)
    _coque_de_galion(m, cx, -1.5, 0.45, 0.62)
    m.face([(cx - 0.95, -4.3, 1.55), (cx + 0.95, -4.3, 1.55), (cx + 0.95, 1.3, 1.55), (cx - 0.95, 1.3, 1.55)], "bois_taille", (0, 0, 1))
    # La cale ouverte : le galion en chantier.
    ox, oy, k = 3.1, -2.05, 0.7
    for s in (-1, 1):
        m.barre((ox + s * 0.85, 2.9, 0.55), (ox + s * 0.85, -6.9, 0.03), 0.15, "bois_sombre", 6)
    for i in range(11):
        yy = 2.6 - 0.93 * i
        m.boite((ox, yy, max(0.06, 0.42 - 0.047 * i)), (3.1, 0.22, 0.17), "bois_taille", 0.02)
    prof = _coque_de_galion(m, ox, oy, 0.62, k, 0.55)
    w2 = len(prof[0])
    for i in range(1, len(prof) - 1):                                                          # les couples nus
        for (a, b) in zip(prof[i], prof[i][1:]):
            m.barre(a, b, 0.06, "bois_taille", 4)
    for j in (0, w2 - 1):
        for (a, b) in zip(prof, prof[1:]):
            m.barre(a[j], b[j], 0.07, "bois_sombre", 5)
    for i in range(1, 16, 2):                                                                  # les étais
        for (j, s) in ((1, -1), (w2 - 2, 1)):
            (a, b, c) = prof[i][j]
            m.barre((ox + s * 2.6, b, 0.0), (a, b, c), 0.06, "bois_brut", 5)
    for q in (-5.4, -3.2, -1.0, 1.2):                                                          # l'échafaud
        for e in (5.45, 6.25):
            m.barre((e, q, 0.0), (e, q, 2.7), 0.06, "bois_brut", 5)
        m.barre((5.35, q, 1.35), (6.35, q, 1.35), 0.05, "bois_brut", 5)
        m.barre((5.35, q, 2.4), (6.35, q, 2.4), 0.05, "bois_brut", 5)
    for zz in (1.42, 2.47):
        m.boite((5.85, -2.1, zz), (0.8, 7.0, 0.07), "bois_taille", 0.01)
    # Le quai : la grue, les pièces de bronze, les boulets, les mâts qui attendent.
    gx, gy = 0.0, -3.6
    m.boite((gx, gy, 0.2), (1.5, 1.5, 0.4), PIERRE, 0.04)
    m.barre((gx, gy, 0.3), (gx, gy, 6.2), 0.18, "bois_sombre", 8)
    m.barre((gx - 1.1, gy - 0.1, 4.5), (gx + 2.9, gy + 0.3, 7.0), 0.13, "bois_sombre", 6)
    m.barre((gx, gy, 3.9), (gx + 1.7, gy + 0.17, 6.2), 0.07, "bois_sombre", 5)
    m.barre((gx + 2.8, gy + 0.29, 6.9), (gx + 2.8, gy + 0.29, 3.6), 0.02, "corde", 4)
    m.barre((gx + 2.75, gy - 0.9, 3.5), (gx + 2.85, gy + 1.4, 3.55), 0.12, "bois_taille", 6)
    m.revolution([(0.62, -0.14), (0.7, -0.12), (0.7, 0.12), (0.62, 0.14)], (gx - 0.42, gy, 1.3), "bois_taille", 14, "X")   # la roue à marcher
    for i in range(6):
        a = math.pi * i / 3
        m.barre((gx - 0.42, gy, 1.3), (gx - 0.42, gy + 0.66 * math.cos(a), 1.3 + 0.66 * math.sin(a)), 0.035, "bois_sombre", 4)
    for (i, q) in enumerate((-0.6, 0.0, 0.6)):
        for e in (-0.5, 0.5):
            m.boite((gx + q, -0.9 + e, 0.16), (0.5, 0.16, 0.22), "bois_taille", 0.02)
        m.barre((gx + q, -0.05, 0.4), (gx + q, -1.9, 0.4), 0.17, "bronze", 10, 0.11)
        m.sphere((gx + q, 0.02, 0.4), 0.13, "bronze", 8, 6)
    _boulets(m, -0.45, 0.85, 3, 0.13)
    _boulets(m, 0.55, 0.85, 3, 0.13)
    for k2 in range(3):
        m.barre((-0.55 + 0.36 * k2, -6.7, 0.2), (-0.55 + 0.36 * k2, -4.8, 0.2), 0.14, "bois_taille", 7)
    for (a, b, q) in ((6.4, 2.6, 0.4), (5.7, 2.75, 0.34)):
        for k2 in range(3):
            m.revolution([(q - 0.1, 0.0), (q, 0.06), (q - 0.1, 0.12), (q - 0.2, 0.06)], (a, b, 0.04 + 0.1 * k2), "corde", 14)
    _planches(m, 0.95, 2.4, 1.6, 6, "Y")
    for s in (-1, 1):
        m.barre((ox + s * 2.7, -6.7, -0.2), (ox + s * 2.7, -6.7, 0.75), 0.14, "bois_brut", 8)


# --- Ce que la terre donne -------------------------------------------------------------------------------------

def minerai(m, d, r):
    """Affleurement de minerai de fer : le même qu'aux âges de la pierre, fendu et rouillé."""
    for (x, y, q, h) in ((0.0, 0.0, 1.05, 0.95), (1.0, 0.45, 0.66, 0.85), (-0.95, 0.35, 0.72, 0.8), (0.25, -0.95, 0.52, 0.75), (-0.7, -0.75, 0.4, 0.7)):
        p.rocher(m, r, (x, y, q * h * 0.38), q, "minerai_fer", (1.0, 0.9, h), True, 0.24)
    for _ in range(12):
        a, k = r.uniform(0, 6.28), r.uniform(1.25, 1.95)
        q = r.uniform(0.09, 0.21)
        p.rocher(m, r, (k * math.cos(a), k * math.sin(a), q * 0.4), q, "minerai_fer", detail=False)


def charbon(m, d, r):
    """Une veine de charbon de terre, trouvée par les mineurs : la fosse noire, ses blocs, l'étai et le fanion du joueur."""
    p.sol(m, r, 1.9, 1.8, "cendre", irreg=0.14, herbe=False)
    for (x, y, q, h) in ((-0.2, 0.25, 0.8, 0.55), (0.75, 0.5, 0.55, 0.6), (-0.95, -0.1, 0.5, 0.6), (0.35, -0.6, 0.42, 0.6), (-0.4, 1.0, 0.45, 0.5)):
        p.rocher(m, r, (x, y, q * h * 0.36), q, "charbon", (1.15, 0.9, h), False, 0.26)
    for i in range(22):
        a, k = r.uniform(0, 6.28), r.uniform(0.7, 1.7)
        q = r.uniform(0.07, 0.17)
        p.rocher(m, r, (k * math.cos(a), k * math.sin(a), q * 0.4), q, "charbon", detail=False)
    m.barre((1.25, -0.7, 0.0), (1.25, -0.7, 2.3), 0.05, "bois_brut", 6)
    for (q, s) in ((-0.71, -1), (-0.69, 1)):
        m.face([(1.27, q, 2.25), (2.0, q, 2.05), (1.27, q, 1.8)], "camp", (0, s, 0))
    m.barre((-1.35, -0.95, 0.05), (-0.6, -1.3, 0.12), 0.03, "bois_taille", 5)                        # la pioche, posée
    m.barre((-0.72, -1.52, 0.12), (-0.5, -1.05, 0.16), 0.035, "fer_forge", 5, 0.015)

# Âge III, Antiquité : l'armée. Le camp militaire de la cité, le bélier sur roues (sa poutre à part : le jeu la
# balance), et le repaire des pillards : enceinte de troncs par longueurs de deux mètres, porte, tour d'angle, maison
# du chef, tente. La cité garde ses matières ; le repaire a celles des pillards : troncs, peaux, os, bleu de guède.
# Façade vers -Y.

import math

import commun
import pieces as p
from age02 import jarre
from age02_village import _pieu
from age03_cite import _colonne, _dallage, _soleil, _tuiles
from commun import cotes


def _toile(m, cx, cy, L, P, h, r, camp=True):
    """Tente de toile à deux pans, faîte le long de Y : pans un peu creusés, bande de couleur, entrée ouverte vers -Y."""
    prof = [(-L * 0.5, 0.05), (-L * 0.42, h * 0.22), (-L * 0.2, h * 0.62), (0.0, h), (L * 0.2, h * 0.62), (L * 0.42, h * 0.22), (L * 0.5, 0.05)]
    y0, y1 = cy - P * 0.5, cy + P * 0.5
    n = 5
    for k in range(n):
        a, b = y0 + P * k / n, y0 + P * (k + 1) / n
        mat = "camp" if camp and k == 2 else "lin"
        m.loft([[(cx + x, y, z) for (x, z) in prof] + [(cx + x * 0.965, y, z * 0.965) for (x, z) in reversed(prof)] for y in (a, b)], mat)
    m.face([(cx + x, y1 - 0.02, z) for (x, z) in prof], "lin", (0, 1, 0))
    m.face([(cx + x * 0.95, y0 + 0.35, z * 0.96) for (x, z) in prof], "ombre", (0, -1, 0))
    for s in (-1, 1):                                                            # rabats
        m.face([(cx + s * L * 0.47, y0 + 0.02, 0.05), (cx + s * L * 0.16, y0 + 0.02, 0.05), (cx, y0 + 0.02, h * 0.95), (cx + s * L * 0.2, y0 + 0.02, h * 0.6)], "lin", (0, -1, 0))
        m.face([(cx + s * L * 0.47, y0 + 0.05, 0.05), (cx + s * L * 0.16, y0 + 0.05, 0.05), (cx, y0 + 0.05, h * 0.95), (cx + s * L * 0.2, y0 + 0.05, h * 0.6)], "lin", (0, 1, 0))
        for y in (y0 + 0.3, cy, y1 - 0.3):                                       # tendeurs et piquets
            m.barre((cx + s * L * 0.42, y, h * 0.22), (cx + s * L * 0.78, y, 0.02), 0.012, "corde", 3)
            m.barre((cx + s * L * 0.76, y, -0.05), (cx + s * L * 0.8, y, 0.18), 0.03, "bois_taille", 4)
    m.barre((cx, y0 - 0.12, h * 0.985), (cx, y1 + 0.12, h * 0.985), 0.045, "bois_taille", 5)
    for y in (y0 + 0.08, y1 - 0.08):
        m.barre((cx, y, 0), (cx, y, h + 0.2), 0.045, "bois_taille", 5)


def _mannequin(m, x, y, rot, r):
    """Mannequin d'exercice : poteau, bras, corps de paille, casque de bronze et bouclier."""
    c, s = math.cos(rot), math.sin(rot)
    def P(a, b, z):
        return (x + a * c - b * s, y + a * s + b * c, z)
    m.barre(P(0, 0, -0.1), P(0, 0, 1.75), 0.05, "bois_taille", 6)
    m.barre(P(-0.55, 0, 1.38), P(0.55, 0, 1.38), 0.035, "bois_taille", 5)
    m.revolution([(0.14, 0.78), (0.21, 0.95), (0.23, 1.25), (0.19, 1.45), (0.08, 1.52)], (x, y, 0), "chaume", 9)
    for z in (0.95, 1.3):
        m.cylindre((x, y, z), 0.225, 0.05, "corde", 9)
    m.boule((x, y, 1.68), 0.14, "chaume", 1, (1, 1, 1.1), 0.05, r)
    m.revolution([(0.165, 1.66), (0.165, 1.74), (0.11, 1.86), (0.0, 1.92)], (x, y, 0), "bronze", 10)
    q = P(-0.42, -0.1, 1.2)
    m.revolution([(0.0, -0.09), (0.18, -0.06), (0.3, 0.0), (0.3, 0.03), (0.0, 0.03)], q, "bronze", 14, "Y")
    m.revolution([(0.0, -0.1), (0.1, -0.085), (0.1, -0.05)], q, "camp", 10, "Y")


def _ratelier(m, x, y, r):
    """Râtelier : lances dressées et boucliers ronds au pied."""
    for a in (-1.0, 1.0):
        m.barre((x + a, y, -0.05), (x + a, y, 1.35), 0.055, "bois_taille", 6)
    for z in (0.55, 1.25):
        m.boite((x, y, z), (2.2, 0.1, 0.09), "bois_taille", 0.015)
    for k in range(7):
        a = -0.84 + 0.28 * k
        m.barre((x + a, y - 0.2, 0.0), (x + a + r.uniform(-0.02, 0.02), y + 0.05, 2.35), 0.017, "bois_taille", 5)
        m.barre((x + a, y + 0.05, 2.34), (x + a, y + 0.075, 2.62), 0.035, "fer_forge", 4, 0.003)
    for k in range(3):
        q = (x - 0.7 + 0.7 * k, y - 0.36, 0.4)
        m.revolution([(0.0, -0.1), (0.2, -0.07), (0.36, 0.0), (0.4, 0.0), (0.4, 0.04), (0.0, 0.04)], q, "bronze", 16, "Y")
        m.revolution([(0.0, -0.105), (0.14, -0.092), (0.14, -0.05)], q, ("camp", "enduit_ocre", "camp")[k], 12, "Y")


def camp_militaire(m, d, r):
    """Le camp militaire : baraquement à portique, tentes en rang, terrain d'exercice, enseignes ; talus et pieux autour."""
    p.sol(m, r, 8.3, 8.2, "terre_battue", irreg=0.05)
    _dallage(m, r, 2.2, 7.0, 1.15)
    # Le baraquement, au fond : mur enduit, cinq portes, portique de bois, toit de tuiles.
    W, D, cy, h = 9.6, 2.9, 4.6, 2.6
    f = cy - D * 0.5
    m.boite((0, cy - 0.5, 0.12), (W + 0.6, D + 1.7, 0.24), "pierre_taille", 0.03)
    m.boite((0, cy, 0.24 + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((0, cy, 0.24 + 0.45), (W + 0.06, D + 0.06, 0.9), "enduit_rouge")
    C = cotes(0, cy, W, D)
    for i in range(5):
        t = -3.8 + 1.9 * i
        p.huis(m, C[0], t, 0.95, 1.9, "bois_taille", "pierre_taille", 0.13, z=0.24, bord=0.11)
    for k in (1, 2, 3):
        L = C[k][2]
        for t in ((-1.0, 1.0) if L < 4 else (-3.6, -1.2, 1.2, 3.6)):
            p.fen(m, C[k], t * (0.8 if L < 4 else 1.0), 1.55, 0.5, 0.5, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    zt = 0.24 + h
    _tuiles(m, 0, cy, W, D, zt, 0.85, 0.35, "X", 13)
    for s in (-1, 1):
        q = s * (W * 0.5 - 0.02)
        m.loft([[(q - s * e, yy, z) for (yy, z) in ((f, zt), (cy + D * 0.5, zt), (cy, zt + 0.85))] for e in (0.0, 0.1)], "enduit_ocre")
    for i in range(6):                                                           # portique
        x = -4.6 + 1.84 * i
        m.barre((x, f - 1.05, 0.2), (x, f - 1.05, 2.2), 0.09, "bois_taille", 7)
        m.barre((x, f - 1.05, 2.24), (x, f + 0.02, 2.62), 0.05, "bois_taille", 5)
    m.boite((0, f - 1.05, 2.24), (W + 0.1, 0.16, 0.16), "bois_taille", 0.02)
    m.loft([[(x, f - 1.3, 2.26), (x, f + 0.05, 2.72), (x, f + 0.05, 2.82), (x, f - 1.3, 2.36)] for x in (-W * 0.5 - 0.15, W * 0.5 + 0.15)], "tuile_ocre")
    for i in range(16):
        x = -W * 0.5 + W * i / 15
        m.barre((x, f - 1.32, 2.36), (x, f + 0.04, 2.83), 0.055, "tuile_ocre", 5)
    # Les tentes des recrues, en rang à l'ouest ; le terrain d'exercice à l'est.
    for (x, y) in ((-5.6, 0.7), (-5.6, -2.7)):
        _toile(m, x, y, 2.5, 2.7, 1.9, r)
    for (x, y, a) in ((4.0, 0.4, 0.15), (5.8, -0.6, 0.35), (4.4, -2.0, 0.1)):
        _mannequin(m, x, y, a, r)
    # Cible de tir : disque de paille, cercles peints.
    q = (6.6, -3.1, 1.05)
    for (R, e, mat) in ((0.72, 0.0, "chaume"), (0.5, 0.02, "lin"), (0.3, 0.04, "camp"), (0.12, 0.06, "lin")):
        m.revolution([(0.0, -0.1 - e), (R, -0.1 - e), (R, 0.08), (0.0, 0.08)], q, mat, 18, "Y")
    for s in (-1, 1):
        m.barre((q[0] + s * 0.55, q[1] + 0.05, 0), (q[0] + s * 0.12, q[1] + 0.2, 1.95), 0.045, "bois_taille", 5)
    m.barre((q[0], q[1] + 0.95, 0), (q[0], q[1] + 0.2, 1.85), 0.045, "bois_taille", 5)
    for (a, b) in ((0.12, 0.2), (-0.2, -0.05), (0.05, -0.28)):
        m.barre((q[0] + a, q[1] - 0.12, q[2] + b), (q[0] + a * 0.8, q[1] - 0.72, q[2] + b + 0.05), 0.012, "bois_taille", 4)
    _ratelier(m, -2.6, -0.6, r)
    _ratelier(m, 2.0, 2.0, r)
    # Feu de camp, amphores, caisses, sacs.
    p.foyer(m, r, -3.1, -3.3, 0.5, True, True)
    for (x, y, k) in ((-3.7, 1.8, 0.85), (-3.2, 2.1, 0.7), (6.7, 2.3, 0.8)):
        jarre(m, x, y, k)
    for (x, y, z, t) in ((6.5, 1.2, 0.3, 0.6), (7.1, 1.7, 0.25, 0.5), (6.6, 1.25, 0.83, 0.45)):
        m.boite((x, y, z), (t, t, t), "bois_taille", 0.02, 0.2)
    # Enseignes de part et d'autre de l'entrée, pieux et talus sur les trois autres côtés.
    for s in (-1, 1):
        m.barre((s * 1.75, -6.4, 0), (s * 1.75, -6.4, 3.9), 0.06, "bois_taille", 7, 0.045)
        m.barre((s * 1.75 - 0.5, -6.44, 3.5), (s * 1.75 + 0.5, -6.44, 3.5), 0.03, "bronze", 5)
        p.banniere(m, s * 1.75, -6.5, 3.48, 0.9, 1.5)
        _soleil(m, s * 1.75, -6.42, 4.12, 0.14, -1)
        m.revolution([(0.0, -0.03), (0.15, -0.03), (0.15, 0.03), (0.0, 0.03)], (s * 1.75, -6.42, 4.12), "bronze", 12, "Y")
    n = 40
    for i in range(n):
        x, y = p.sur_rectangle(7.7, 7.7, (i + 0.5) / n)
        if y < -5.0 and abs(x) < 2.6:
            continue
        u, v = (math.copysign(1.0, x), 0.0) if abs(x) > abs(y) else (0.0, math.copysign(1.0, y))     # vers le dehors
        for k in (-0.09, 0.09):
            xx, yy = x - v * k * 3.2, y + u * k * 3.2
            m.barre((xx, yy, -0.1), (xx + u * 0.3, yy + v * 0.3, 1.15 + r.uniform(-0.08, 0.08)), 0.07, "bois_taille", 5, 0.012)
        x0, y0 = p.sur_rectangle(7.7, 7.7, (i - 0.05) / n)
        x1, y1 = p.sur_rectangle(7.7, 7.7, (i + 1.05) / n)
        m.barre((x0 * 1.015, y0 * 1.015, 0.55), (x1 * 1.015, y1 * 1.015, 0.55), 0.04, "bois_taille", 5)
        m.loft([[(X * 0.9, Y * 0.9, 0.0), (X * 0.97, Y * 0.97, 0.26), (X * 1.03, Y * 1.03, 0.26), (X * 1.09, Y * 1.09, 0.0)] for (X, Y) in ((x0, y0), (x1, y1))], "terre_battue")


def belier(m, d, r):
    """Le bélier, sans ses roues ni sa poutre : châssis ouvert, toit de peaux et de planches. L'avant vers -Y."""
    z = 0.42
    for s in (-1, 1):
        m.boite((s * 0.72, 0, z), (0.17, 3.1, 0.2), "bois_taille", 0.02)
        for y in (-1.35, 0.0, 1.35):
            m.boite((s * 0.72, y, z + 0.75), (0.13, 0.13, 1.4), "bois_taille", 0.015)
            m.barre((s * 0.78, y, z + 1.4), (0, y, z + 2.12), 0.065, "bois_taille", 6)
        for (y0, y1) in ((-1.35, 0.0), (1.35, 0.0)):
            m.barre((s * 0.72, y0, z + 0.1), (s * 0.72, y1, z + 1.35), 0.045, "bois_taille", 5)
        m.boite((s * 0.75, 0, z + 1.42), (0.12, 3.0, 0.12), "bois_taille", 0.015)
        for i in range(6):                                                       # planches du toit, puis les peaux
            y = -1.4 + 0.56 * i
            m.loft([[(s * 1.08, y - 0.27, z + 1.14), (s * 1.08, y + 0.27, z + 1.14), (0.0, y + 0.27, z + 2.16), (0.0, y - 0.27, z + 2.16)],
                    [(s * 1.1, y - 0.27, z + 1.2), (s * 1.1, y + 0.27, z + 1.2), (0.0, y + 0.27, z + 2.23), (0.0, y - 0.27, z + 2.23)]], "bois_taille")
        for (y, l, bas) in ((-1.0, 0.62, 0.03), (0.02, 0.5, 0.12), (1.02, 0.6, 0.05)):
            haut = lambda x: z + 2.27 - 1.02 * x / 1.1
            m.loft([[(s * 1.2, y - l + 0.08, haut(1.2) - bas), (s * 0.6, y - l, haut(0.6) + 0.02), (0.0, y - l + 0.05, haut(0.0) + 0.03),
                     (0.0, y + l - 0.05, haut(0.0) + 0.03), (s * 0.6, y + l, haut(0.6) + 0.02), (s * 1.2, y + l - 0.1, haut(1.2) - bas)],
                    [(s * 1.2, y - l + 0.08, haut(1.2) - bas + 0.04), (s * 0.6, y - l, haut(0.6) + 0.06), (0.0, y - l + 0.05, haut(0.0) + 0.07),
                     (0.0, y + l - 0.05, haut(0.0) + 0.07), (s * 0.6, y + l, haut(0.6) + 0.06), (s * 1.2, y + l - 0.1, haut(1.2) - bas + 0.04)]], "peau")
    for y in (-1.45, 1.45):
        m.boite((0, y, z), (1.6, 0.15, 0.18), "bois_taille", 0.02)
    for y in (-0.95, 0.95):                                                      # essieux
        m.barre((-1.02, y, z), (1.02, y, z), 0.06, "bois_taille", 7)
    m.barre((0, -1.62, z + 2.18), (0, 1.62, z + 2.18), 0.07, "bois_taille", 7)
    m.barre((-0.75, 1.75, z + 0.62), (0.75, 1.75, z + 0.62), 0.045, "bois_taille", 6)   # barre où l'on pousse
    for s in (-1, 1):
        m.barre((s * 0.6, 1.4, z + 0.62), (s * 0.6, 1.76, z + 0.62), 0.04, "bois_taille", 5)
    m.barre((0, 1.5, z + 2.1), (0, 1.5, z + 3.0), 0.03, "bois_taille", 5)
    p.banniere(m, 0.0, 1.5, z + 2.98, 0.42, 0.62, (1, 0))


def belier_poutre(m, d, r):
    """La poutre du bélier, pendue à ses cordes : tête de bronze. Le milieu de la poutre à l'origine ; l'avant vers -Y."""
    m.barre((0, 1.75, 0), (0, -2.0, 0), 0.15, "bois_taille", 10, 0.16)
    for y in (1.2, 0.35, -0.5, -1.35):
        m.revolution([(0.172, -0.05), (0.18, 0.0), (0.172, 0.05)], (0, y, 0), "corde", 10, "Y")
    m.revolution([(0.185, 0.0), (0.2, -0.12), (0.19, -0.3)], (0, -1.78, 0), "bronze", 12, "Y")
    # Tête de bélier : front, museau, cornes enroulées.
    m.boule((0, -2.12, 0.02), 0.2, "bronze", 2, (0.95, 1.15, 1.05))
    m.barre((0, -2.2, -0.02), (0, -2.48, -0.09), 0.13, "bronze", 9, 0.09)
    for s in (-1, 1):
        pts = []
        for k in range(9):
            a = -0.5 + k * 0.62
            R = 0.27 - 0.018 * k
            pts.append((s * (0.17 + 0.018 * k), -2.02 + R * math.sin(a), 0.03 + R * math.cos(a)))
        for k in range(8):
            m.barre(pts[k], pts[k + 1], 0.082 - 0.008 * k, "bronze", 8, 0.074 - 0.008 * k)
        for y in (-0.95, 0.95):                                                   # cordes, jusqu'au faîte
            m.barre((s * 0.1, y, 0.12), (0.0, y, 1.14), 0.018, "corde", 4)


def repaire_mur(m, d, r):
    """Deux mètres d'enceinte, le long de X : troncs appointés, chemin de ronde à l'arrière (+Y), talus et pieux devant (-Y)."""
    for i in range(6):
        _pieu(m, r, -0.835 + 0.334 * i, r.uniform(-0.05, 0.05), r.uniform(2.75, 3.25), 0.178)
        m.barre((-0.835 + 0.334 * i, 0, -0.9), (-0.835 + 0.334 * i, 0, 0.0), 0.178, "bois_brut", 6)
    for z in (0.95, 2.1):
        m.barre((-1.02, 0.24, z), (1.02, 0.24, z), 0.075, "bois_brut", 6)
        for i in range(3):
            m.boite((-0.67 + 0.67 * i, 0.15, z), (0.08, 0.34, 0.2), "corde", 0.02)
    m.boite((0, 0.62, 1.78), (2.02, 0.62, 0.08), "bois_taille")                   # chemin de ronde
    for x in (-0.7, 0.7):
        m.barre((x, 0.85, -0.8), (x, 0.85, 1.76), 0.07, "bois_brut", 5)
    m.loft([[(x, -0.95, -0.35), (x, -0.95, -0.02), (x, -0.2, 0.42), (x, 0.24, 0.42), (x, 0.5, -0.02), (x, 0.5, -0.35)] for x in (-1.02, 1.02)], "terre_battue")
    for x in (-0.5, 0.45):
        m.barre((x + r.uniform(-0.1, 0.1), -0.5, 0.05), (x, -1.15, 0.95), 0.06, "bois_brut", 5, 0.008)
    for s in (1, -1):                                                             # toile de guède accrochée
        m.face([(x, -0.2 - 0.01 * s, z) for (x, z) in ((-0.3, 2.5), (0.3, 2.5), (0.27, 1.65), (0.0, 1.45), (-0.27, 1.65))], "guede", (0, -s, 0))


def repaire_porte(m, d, r):
    """La porte de l'enceinte, close : deux battants de troncs, linteau, crânes et toiles bleues."""
    for s in (-1, 1):
        m.barre((s * 0.88, 0, -0.9), (s * 0.88, 0, 4.1), 0.2, "bois_brut", 9, 0.17)
        p.crane(m, s * 0.88, -0.12, 4.25, 0.95, True, 0.0)
        for k in range(3):
            x = s * (0.12 + 0.24 * k)
            m.barre((x, 0.04, 0.06), (x, 0.04, 2.72), 0.118, "bois_brut", 7)
        for z in (0.6, 1.4, 2.2):
            m.boite((s * 0.37, -0.1, z), (0.7, 0.07, 0.15), "bois_taille", 0.01)
            for k in range(3):
                m.boule((s * (0.12 + 0.24 * k), -0.15, z), 0.035, "os", 0)
    m.barre((-1.25, 0, 3.1), (1.25, 0, 3.1), 0.17, "bois_brut", 8)
    m.barre((-1.15, 0.05, 2.82), (1.15, 0.05, 2.82), 0.1, "bois_brut", 7)
    m.boite((0, 0.62, 1.78 + 1.1), (2.02, 0.62, 0.08), "bois_taille")
    for s in (1, -1):
        m.face([(x, -0.2 - 0.01 * s, z) for (x, z) in ((-0.42, 3.05), (0.42, 3.05), (0.38, 2.45), (0.0, 2.2), (-0.38, 2.45))], "guede", (0, -s, 0))
    m.loft([[(x, -0.95, -0.35), (x, -0.95, -0.02), (x, -0.2, 0.05), (x, 0.24, 0.05), (x, 0.5, -0.02), (x, 0.5, -0.35)] for x in (-1.02, 1.02)], "terre_battue")


def repaire_tour(m, d, r):
    """Tour d'angle : quatre troncs, plate-forme à garde-corps, toit de peaux. Sa base tient dans une maille."""
    for (sx, sy) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.barre((sx * 0.98, sy * 0.98, -0.9), (sx * 0.82, sy * 0.82, 6.0), 0.16, "bois_brut", 8, 0.12)
    for z in (1.6, 3.5):
        k = 0.98 - 0.16 * z / 6.0
        for (a, b) in (((-k, -k), (k, -k)), ((k, -k), (k, k)), ((k, k), (-k, k)), ((-k, k), (-k, -k))):
            m.barre((*a, z), (*b, z), 0.075, "bois_brut", 6)
            m.barre((*a, z - 1.5 if z > 2 else 0.1), (*b, z), 0.05, "bois_brut", 5)
    for i in range(6):                                                            # troncs du pied, comme l'enceinte
        for (x, y) in ((-0.835 + 0.334 * i, -0.9), (-0.9, -0.835 + 0.334 * i), (-0.835 + 0.334 * i, 0.9), (0.9, -0.835 + 0.334 * i)):
            m.barre((x, y, -0.9), (x, y, 2.7), 0.165, "bois_brut", 5)
    m.boite((0, 0, 3.6), (2.35, 2.35, 0.12), "bois_taille", 0.02)
    for s in (-1, 1):
        for z in (4.0, 4.35):
            m.barre((-1.12, s * 1.1, z), (1.12, s * 1.1, z), 0.05, "bois_brut", 5)
            m.barre((s * 1.1, -1.12, z), (s * 1.1, 1.12, z), 0.05, "bois_brut", 5)
        for i in range(5):
            m.barre((-1.0 + 0.5 * i, s * 1.12, 3.55), (-1.0 + 0.5 * i, s * 1.16, 4.62), 0.075, "bois_brut", 5, 0.03)
            m.barre((s * 1.12, -1.0 + 0.5 * i, 3.55), (s * 1.16, -1.0 + 0.5 * i, 4.62), 0.075, "bois_brut", 5, 0.03)
        for t in (1, -1):
            m.face([(x, s * (1.21 + 0.01 * t), z) for (x, z) in ((-0.4, 4.4), (0.4, 4.4), (0.36, 3.2), (0.0, 2.9), (-0.36, 3.2))], "guede", (0, s * t, 0))
    H = [(1.45, 5.55), (0.75, 6.35), (0.1, 7.15)]                                 # toit de peaux, quatre pans creusés
    m.loft([[(sx * k, sy * k, z) for (sx, sy) in ((-1, -1), (0, -1.02), (1, -1), (1.02, 0), (1, 1), (0, 1.02), (-1, 1), (-1.02, 0))] for (k, z) in H], "peau")
    for (sx, sy) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.barre((sx * 1.4, sy * 1.4, 5.55), (-sx * 0.16, -sy * 0.16, 7.5), 0.05, "bois_brut", 5)


def repaire_maison(m, d, r):
    """La maison du chef : longue halle de troncs, grand toit de chaume à pignons croisés, défenses et crânes à l'entrée."""
    W, L, h = 4.6, 6.4, 1.7
    x0, y0 = W * 0.5, L * 0.5
    m.boite((0, 0, -0.35), (W + 0.5, L + 0.5, 1.0), "roche", 0.06)
    for s in (-1, 1):                                                             # murs de troncs couchés
        for k in range(5):
            m.barre((s * x0, -y0 - 0.15, 0.32 + 0.33 * k), (s * x0, y0 + 0.15, 0.32 + 0.33 * k), 0.175, "bois_brut", 7)
            for (a, b) in (((-x0 - 0.15), (-0.62)), (0.62, x0 + 0.15)) if s < 0 else (((-x0 - 0.15), (x0 + 0.15)),):
                m.barre((a, s * y0, 0.45 + 0.33 * k), (b, s * y0, 0.45 + 0.33 * k), 0.17, "bois_brut", 7)
    zf, deb = 4.7, 0.75                                                           # toit : du faîte à 4,7 m presque jusqu'au sol
    def pan(s, y, t, e=0.0):
        q = [(0.0, zf), (0.9, 3.55), (1.9, 2.35), (x0 + deb, 1.25)]
        i = min(2, int(t * 3))
        u = t * 3 - i
        return (s * (q[i][0] + (q[i + 1][0] - q[i][0]) * u), y, q[i][1] + (q[i + 1][1] - q[i][1]) * u + e)
    n = 7
    for s in (-1, 1):
        for i in range(n):                                                        # rangs de chaume qui se recouvrent
            t0, t1 = max(0.0, i / n - 0.02), min(1.0, (i + 1.12) / n)
            a, b = -y0 - 0.55, y0 + 0.55
            m.loft([[pan(s, a, t0, 0.02), pan(s, b, t0, 0.02), pan(s, b, t1, 0.16), pan(s, a, t1, 0.16)],
                    [pan(s, a, t0, -0.14), pan(s, b, t0, -0.14), pan(s, b, t1, -0.06), pan(s, a, t1, -0.06)]], "chaume")
        for y in (-y0 - 0.6, y0 + 0.6):                                           # rives croisées au faîte
            m.barre(pan(s, y, 1.0, 0.1), pan(s, y, 0.0, 0.1), 0.1, "bois_taille", 6)
            m.barre((0, y, zf + 0.1), (-s * 0.75, y, zf + 1.15), 0.09, "bois_taille", 6, 0.03)
    m.barre((0, -y0 - 0.7, zf + 0.12), (0, y0 + 0.7, zf + 0.12), 0.12, "bois_brut", 7)
    for y in (-y0 + 0.02, y0 - 0.02):                                             # pignons de peaux
        m.loft([[(-x0, y + e, 1.95), (x0, y + e, 1.95), (0.9, y + e, 3.5), (0.0, y + e, zf - 0.1), (-0.9, y + e, 3.5)] for e in (-0.04, 0.04)], "peau_claire")
    m.boite((0, -y0 - 0.02, 1.15), (1.2, 0.12, 1.75), "ombre")
    for s in (-1, 1):
        m.barre((s * 0.68, -y0 - 0.12, 0.0), (s * 0.68, -y0 - 0.12, 2.3), 0.12, "bois_taille", 7)
        p.defense_os(m, s * 1.25, -y0 - 0.75, -s * 0.8, 0.0, 2.7, 0.15)
        for t in (1, -1):
            m.face([(s * 1.55 + x, -y0 - 0.2 - 0.01 * t, z) for (x, z) in ((-0.42, 3.05 - 0.9), (0.42, 3.05 - 0.9), (0.38, 1.1), (0.0, 0.85), (-0.38, 1.1))], "guede", (0, -t, 0))
    m.barre((-0.95, -y0 - 0.12, 2.32), (0.95, -y0 - 0.12, 2.32), 0.13, "bois_taille", 7)
    p.crane(m, 0, -y0 - 0.3, 2.75, 1.25, True, 0.0)
    m.boite((0, -y0 - 0.65, 0.05), (1.7, 0.9, 0.16), "roche", 0.04)
    for (x, y) in ((-x0 - 0.75, 1.6), (x0 + 0.75, -0.6)):                         # butin : sacs, jarres prises aux vôtres
        jarre(m, x, y, 0.75)
        m.boule((x * 1.02, y + 0.65, 0.28), 0.3, "lin", 1, (1.0, 0.85, 1.0), 0.07, r)
        m.boite((x * 1.0, y - 0.7, 0.25), (0.5, 0.6, 0.5), "bois_taille", 0.02, 0.3)


def repaire_tente(m, d, r):
    """Tente ronde des pillards : peaux, bande de guède, pierres."""
    p.tente(m, r, 0, 0, 1.25, 2.1, True, "peau", 0.0, 7, False)
    p.lances(m, r, 1.35, 0.35, True, 3, 1.9, False)


def repaire_feu(m, d, r):
    """Le feu devant la maison : pierres et bûches (les flammes sont dans le jeu)."""
    p.foyer(m, r, 0, 0, 0.75, True, True)

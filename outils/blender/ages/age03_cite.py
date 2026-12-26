# Âge III, Antiquité : ce que deviennent trois bâtiments du village au passage. Marbre, enduit ocre à soubassement
# rouge, tuiles, bronze et fer. Mêmes terrains, mêmes entrées et mêmes obstacles que ceux de l'Âge II (age02.py,
# age02_village.py) : le jeu remplace l'un par l'autre sur place. Façade vers -Y.

import math

import commun
import pieces as p
from age02 import jarre
from commun import cotes


def _colonne(m, x, y, z, h, r=0.27, n=14, mat="marbre"):
    """Colonne : base, fût galbé, chapiteau, tailloir."""
    m.revolution([(r * 1.3, z), (r * 1.3, z + 0.1), (r * 1.08, z + 0.2), (r, z + 0.26), (r * 1.02, z + h * 0.35), (r * 0.82, z + h - 0.34),
                  (r * 0.86, z + h - 0.3), (r * 1.2, z + h - 0.16)], (x, y, 0), mat, n)
    m.boite((x, y, z + h - 0.08), (r * 2.7, r * 2.7, 0.16), mat, 0.02)


def _tuiles(m, cx, cy, W, D, z, h, deb=0.4, axe="Y", rangs=9):
    """Toit de tuiles à deux pans : couvre-joints dans la pente, antéfixes au bord, faîtière."""
    p.toit(m, cx, cy, W, D, z, h, "tuile_ocre", deb, 0.16, axe)
    A, B = (D * 0.5, W * 0.5) if axe == "Y" else (W * 0.5, D * 0.5)
    def P(a, b, zz):
        return (cx + b, cy + a, zz) if axe == "Y" else (cx + a, cy + b, zz)
    k = h / B
    for i in range(rangs):
        a = -A - deb * 0.5 + (2 * A + deb) * i / (rangs - 1)
        for s in (-1, 1):
            m.barre(P(a, s * (B + deb), z - deb * k + 0.19), P(a, 0, z + h + 0.2), 0.075, "tuile_ocre", 5)
            m.boite(P(a, s * (B + deb + 0.02), z - deb * k + 0.2), (0.07, 0.2, 0.24) if axe == "X" else (0.2, 0.07, 0.24), "argile", 0.02)


def _fronton(m, cx, y, W, z, h, dehors=-1):
    """Triangle de pignon : tympan rouge, corniches de marbre, disque de bronze."""
    e = 0.14 * dehors
    m.loft([[(cx + x, yy, zz) for (x, zz) in ((-W * 0.5, z), (W * 0.5, z), (0, z + h))] for yy in (y, y + e * 0.4)], "enduit_rouge")
    m.boite((cx, y + e, z + 0.07), (W + 0.3, 0.3, 0.2), "marbre", 0.02)
    for s in (-1, 1):
        m.barre((cx + s * (W * 0.5 + 0.12), y + e, z + 0.1), (cx, y + e, z + h + 0.1), 0.1, "marbre", 6)
    _soleil(m, cx, y + 0.1 * dehors, z + h * 0.42, h * 0.2, dehors)


def _soleil(m, x, y, z, r, dehors):
    """Disque de bronze ceint de rayons, à plat sur le tympan."""
    n = 12
    def P(k, t):
        return (x + r * k * math.cos(t), y, z + r * k * math.sin(t))
    for i in range(n):
        a, e = 2 * math.pi * i / n, math.pi / n
        m.face([(x, y + 0.04 * dehors, z), P(1.0, a - e), P(1.0, a + e)], "bronze", (0, dehors, 0))
        m.face([P(1.08, a - e * 0.7), P(1.08, a + e * 0.7), P(1.6, a)], "bronze", (0, dehors, 0))


def _cypres(m, x, y, h):
    m.barre((x, y, 0), (x, y, 0.5), 0.08, "ecorce", 6)
    m.revolution([(0.05, 0.25), (h * 0.105, h * 0.2), (h * 0.12, h * 0.38), (h * 0.085, h * 0.7), (0.0, h)], (x, y, 0), "feuillage_fonce", 9)


def _amphore(m, x, y, h, z=0.0, penche=0.0):
    m.revolution([(0.02, 0), (h * 0.13, h * 0.18), (h * 0.19, h * 0.5), (h * 0.17, h * 0.66), (h * 0.07, h * 0.78), (h * 0.065, h * 0.95), (h * 0.09, h)], (x, y, z), "argile", 10)
    for s in (-1, 1):
        m.barre((x + s * h * 0.15, y, z + h * 0.68), (x + s * h * 0.075, y, z + h * 0.92), 0.02, "argile", 4)


def _dallage(m, r, rx, ry, pas=1.35):
    """Grandes dalles de pierre, posées seulement où le terrain est foulé."""
    n = int(rx / pas) + 1
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            x, y = (i + 0.5 * (j % 2)) * pas, j * pas * 0.8
            if (x / rx) ** 2 + (y / ry) ** 2 > 0.86:
                continue
            m.boite((x, y, 0.045 + r.uniform(0, 0.02)), (pas - 0.07, pas * 0.8 - 0.07, 0.07), "pierre_taille", 0.03, r.uniform(-0.012, 0.012))


def centre_administratif(m, d, r):
    """La cité se dirige d'ici : podium, portique de six colonnes, fronton. Le feu et le mât restent où ils étaient."""
    p.sol(m, r, 8.8, 8.4, "sol", irreg=0.07)
    _dallage(m, r, 7.9, 7.5)
    W, D, cy = 7.6, 7.9, 2.65
    for (k, z) in ((0.9, 0.0), (0.45, 0.24), (0.0, 0.48)):                       # podium de trois marches
        m.boite((0, cy, z + 0.12), (W + k, D + k, 0.24), "pierre_taille", 0.03)
    z0, h = 0.72, 3.25
    f = cy - D * 0.5
    w, dd, yc = W - 1.0, D - 2.3, cy + 0.75                                      # la salle, derrière le portique
    m.boite((0, yc, z0 + h * 0.5), (w, dd, h), "enduit_ocre")
    m.boite((0, yc, z0 + 0.55), (w + 0.07, dd + 0.07, 1.1), "enduit_rouge")
    m.boite((0, yc, z0 + 1.13), (w + 0.12, dd + 0.12, 0.09), "marbre")
    C = cotes(0, yc, w, dd)
    p.huis(m, C[0], 0.0, 1.5, 2.45, "bronze", "marbre", 0.24, z=z0, bord=0.2)     # deux battants de bronze
    commun._piece_sur_cote(m, C[0], 0.0, z0 + 1.22, 0.05, 2.4, 0.1, 0.08, "ombre")
    for s in (-1, 1):
        for i in range(4):
            commun._piece_sur_cote(m, C[0], s * 0.38, z0 + 0.4 + 0.55 * i, 0.5, 0.36, 0.1, 0.08, "bronze")
        p.banniere(m, s * 1.9, yc - dd * 0.5 - 0.12, z0 + 2.9, 0.85, 1.9)
        for t in (-1.6, 0.0, 1.6):                                               # jours hauts, à claustra
            p.fen(m, C[1] if s > 0 else C[3], t, z0 + 1.95, 0.75, 0.75, "marbre", "ombre", 0.1, 0.1, (2, 2))
        for y in (yc - dd * 0.5, yc - 0.85, yc + 0.85, yc + dd * 0.5):           # pilastres
            m.boite((s * w * 0.5, y, z0 + h * 0.5), (0.2, 0.42, h), "marbre", 0.02)
    for i in range(6):                                                          # portique
        _colonne(m, -W * 0.5 + 0.45 + (W - 0.9) * i / 5, f + 0.45, z0, h, 0.25)
    for s in (-1, 1):
        _colonne(m, s * (W * 0.5 - 0.45), f + 1.55, z0, h, 0.25)
    # Entablement : architrave de marbre, frise à la couleur du joueur, plafond de bois.
    m.boite((0, cy, z0 + h + 0.16), (W, D, 0.32), "marbre", 0.02)
    m.boite((0, cy, z0 + h + 0.44), (W - 0.06, D - 0.06, 0.24), "camp")
    m.boite((0, cy, z0 + h + 0.63), (W + 0.3, D + 0.3, 0.14), "marbre", 0.02)
    for i in range(13):
        x = -W * 0.5 + 0.2 + (W - 0.4) * i / 12
        m.boite((x, f + 0.02, z0 + h + 0.44), (0.16, 0.08, 0.24), "marbre")
    zt = z0 + h + 0.7
    _fronton(m, 0, f + 0.05, W, zt, 1.55)
    _fronton(m, 0, cy + D * 0.5 - 0.05, W, zt, 1.55, 1)
    _tuiles(m, 0, cy, W, D + 0.1, zt + 0.02, 1.62, 0.32, "Y", 11)
    for (x, y) in ((0, f - 0.12), (0, cy + D * 0.5 + 0.12)):                     # acrotères
        m.revolution([(0.1, 0), (0.2, 0.12), (0.08, 0.3), (0.16, 0.5), (0.0, 0.75)], (x, y, zt + 1.86), "bronze", 8)
    # Devant : le foyer de la cité, au même endroit, dans une vasque de pierre ; le mât du joueur.
    m.revolution([(1.12, 0.0), (1.2, 0.1), (1.12, 0.3), (0.92, 0.32), (0.86, 0.16)], (0, -4.3, 0.05), "pierre_taille", 18)
    m.cylindre((0, -4.3, 0.17), 0.9, 0.08, "cendre", 16)
    for i in range(5):
        x, y = p.pol(0, -4.3, 0.62, 72 * i + 20)
        m.barre((x, y, 0.25), (0, -4.3, 0.72), 0.06, "bois_taille", 5)
    for s in (-1, 1):                                                           # bancs de marbre
        m.boite((s * 2.35, -5.4, 0.46), (1.5, 0.5, 0.12), "marbre", 0.02, s * 0.9)
        for e in (-1, 1):
            m.boite((s * 2.35 + e * 0.5 * math.cos(0.9), -5.4 + s * e * 0.5 * math.sin(0.9), 0.22), (0.16, 0.42, 0.4), "pierre_taille", 0.02, s * 0.9)
    m.boite((4.6, -4.0, 0.3), (0.95, 0.95, 0.6), "marbre", 0.05)
    m.barre((4.6, -4.0, 0.6), (4.6, -4.0, 5.5), 0.11, "bois_taille", 9, 0.07)
    m.sphere((4.6, -4.0, 5.6), 0.15, "bronze", 10, 7)
    m.barre((3.85, -4.0, 4.95), (5.35, -4.0, 4.95), 0.05, "bronze", 6)
    p.banniere(m, 4.6, -4.09, 4.92, 1.3, 2.2)
    # Les avis de la cité, gravés ; les jarres scellées des redevances ; deux cyprès.
    for (x, a) in ((-4.7, 0.5), (-5.65, 0.75)):
        c, s = math.cos(a), math.sin(a)
        m.boite((x, -3.5, 0.9), (0.85, 0.16, 1.6), "marbre", 0.03, a)
        for k in range(7):
            q = 0.3 - 0.05 * (k % 3)
            m.boite((x + s * 0.085, -3.5 - c * 0.085, 1.48 - 0.15 * k), (q * 2, 0.02, 0.035), "ombre", 0.0, a)
    for (x, y, h_) in ((-5.6, -1.6, 0.95), (-6.2, -2.2, 0.8), (-5.0, -1.9, 0.7), (5.3, -1.7, 0.9), (5.95, -2.2, 0.7)):
        jarre(m, x, y, h_)
    for x in (-5.7, 5.7):
        _cypres(m, x, 4.6, 5.4)
        _cypres(m, x, 1.6, 4.4)


def grenier(m, d, r):
    """Le grenier agrandi : salle de pierre sur piles, contreforts, meurtrières d'aération, quai et rampe."""
    p.sol(m, r, 4.8, 4.7, "sol", irreg=0.06)
    W, D, cy, z0, h = 5.6, 4.5, 0.65, 0.62, 2.6
    for i in range(7):                                                          # piles : l'air passe dessous, pas les rats
        for j in range(5):
            m.boite((-W * 0.5 + 0.3 + (W - 0.6) * i / 6, cy - D * 0.5 + 0.3 + (D - 0.6) * j / 4, 0.24), (0.38, 0.38, 0.48), "pierre_taille", 0.03)
    m.boite((0, cy, 0.3), (W - 1.0, D - 1.0, 0.3), "ombre")
    m.boite((0, cy, 0.55), (W + 0.3, D + 0.3, 0.16), "pierre_taille", 0.03)
    m.boite((0, cy, z0 + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((0, cy, z0 + 0.35), (W + 0.06, D + 0.06, 0.7), "enduit_rouge")
    m.boite((0, cy, z0 + h - 0.12), (W + 0.05, D + 0.05, 0.2), "camp")
    m.boite((0, cy, z0 + h + 0.06), (W + 0.3, D + 0.3, 0.16), "marbre", 0.02)
    f = cy - D * 0.5
    C = cotes(0, cy, W, D)
    for s in (-1, 1):                                                           # contreforts
        for i in range(4):
            y = f + 0.25 + (D - 0.5) * i / 3
            m.boite((s * (W * 0.5 + 0.16), y, z0 + 0.95), (0.42, 0.42, 1.9), "pierre_taille", 0.03)
            m.loft([[(s * (W * 0.5 - 0.02), y + e * 0.21, z0 + 1.9), (s * (W * 0.5 + 0.37), y + e * 0.21, z0 + 1.9), (s * (W * 0.5 - 0.02), y + e * 0.21, z0 + 2.3)] for e in (-1, 1)], "pierre_taille")
        for t in (-1.25, 0.0, 1.25):
            p.huis(m, C[1] if s > 0 else C[3], t, 0.16, 0.8, "ombre", "pierre_taille", 0.1, z=z0 + 1.2, bord=0.08)
        x = s * (W * 0.5 - 0.35)
        m.boite((x, f - 0.14, z0 + 0.95), (0.42, 0.4, 1.9), "pierre_taille", 0.03)
        p.huis(m, C[0], s * 1.75, 0.16, 0.7, "ombre", "pierre_taille", 0.1, z=z0 + 1.3, bord=0.08)
    for t in (-1.7, 0.0, 1.7):
        p.huis(m, C[2], t, 0.16, 0.8, "ombre", "pierre_taille", 0.1, z=z0 + 1.2, bord=0.08)
    p.huis(m, C[0], 0.0, 1.35, 1.85, "bois_taille", "pierre_taille", 0.2, z=z0, bord=0.18)
    for k in range(3):
        commun._piece_sur_cote(m, C[0], 0.0, z0 + 0.4 + 0.55 * k, 1.3, 0.07, 0.1, 0.08, "bronze")
    _tuiles(m, 0, cy, W, D, z0 + h + 0.12, 1.15, 0.42, "X", 9)
    for (s, x) in ((-1, -W * 0.5 + 0.02), (1, W * 0.5 - 0.02)):                  # pignons
        m.loft([[(xx, y, z) for (y, z) in ((cy - D * 0.5, z0 + h + 0.12), (cy + D * 0.5, z0 + h + 0.12), (cy, z0 + h + 1.27))] for xx in (x, x - s * 0.1)], "enduit_ocre")
        m.cylindre((x + s * 0.02, cy, z0 + h + 0.55), 0.18, 0.05, "ombre", 10)
    # Quai de chargement, rampe, sacs et amphores.
    m.boite((0, f - 0.75, 0.31), (3.2, 1.35, 0.62), "pierre_taille", 0.04)
    m.loft([[(x, f - 1.4, 0.0), (x, f - 1.4, 0.6), (x, f - 3.0, 0.03)] for x in (-0.7, 0.7)], "pierre_taille")
    for (x, y, z, q) in ((-1.2, f - 0.55, 0.62, 0.3), (-0.95, f - 1.0, 0.62, 0.26), (-1.1, f - 0.72, 1.0, 0.25), (1.2, f - 0.95, 0.62, 0.28)):
        m.boule((x, y, z + q * 0.75), q, "lin", 1, (1.0, 0.85, 0.95), 0.07, r)
        m.cylindre((x, y, z + q * 1.5), q * 0.26, q * 0.4, "lin", 7)
    for (x, y, h_) in ((-2.7, -2.75, 0.95), (-3.15, -2.45, 0.9), (-2.3, -3.1, 0.85), (2.55, -2.8, 0.95), (3.0, -2.5, 0.85)):
        _amphore(m, x, y, h_, 0.04)
    p.panier(m, 1.95, -2.75, 0.32, 0.4, "chaume")
    m.boite((2.9, -3.55, 0.3), (0.95, 0.65, 0.5), "bois_taille", 0.03, 0.4)
    _cypres(m, -4.1, 3.6, 3.4)


def forge(m, d, r):
    """La forge : atelier de pierre ouvert sur la rue, foyer sous sa hotte, soufflets, enclume de fer, bas fourneau, armes."""
    p.sol(m, r, 4.7, 4.6, "sol", irreg=0.06)
    W, D, cy, h = 5.9, 3.7, 1.15, 2.55
    f, a = cy - D * 0.5, cy + D * 0.5
    m.boite((0, cy, 0.09), (W + 0.3, D + 0.3, 0.18), "pierre_taille", 0.03)
    m.boite((0, a - 0.17, h * 0.5), (W, 0.34, h), "pierre_taille", 0.02)
    for s in (-1, 1):
        m.boite((s * (W * 0.5 - 0.17), cy + 0.45, h * 0.5), (0.34, D - 0.9, h), "enduit_ocre")
        m.boite((s * (W * 0.5 - 0.17), cy + 0.45, 0.5), (0.39, D - 0.86, 0.9), "enduit_rouge")
    for x in (-W * 0.5 + 0.2, -1.0, 1.0, W * 0.5 - 0.2):                         # piliers de la façade
        m.boite((x, f + 0.2, 0.3), (0.5, 0.5, 0.5), "pierre_taille", 0.03)
        m.boite((x, f + 0.2, 0.5 + (h - 0.5) * 0.5), (0.36, 0.36, h - 0.5), "pierre_taille", 0.03)
    m.boite((0, f + 0.2, h + 0.1), (W + 0.1, 0.42, 0.24), "bois_taille", 0.03)
    m.boite((0, f - 0.02, h + 0.1), (W + 0.1, 0.05, 0.17), "camp")
    for i in range(7):                                                          # chevrons
        x = -W * 0.5 + 0.3 + (W - 0.6) * i / 6
        m.barre((x, f - 0.1, h + 0.18), (x, cy, h + 1.05), 0.06, "bois_taille", 5)
    _tuiles(m, 0, cy, W, D, h + 0.2, 1.0, 0.45, "X", 10)
    for s in (-1, 1):
        m.loft([[(s * (W * 0.5 - 0.05) - s * e, y, z) for (y, z) in ((f + 0.05, h + 0.12), (a, h + 0.12), (cy, h + 1.15))] for e in (0.0, 0.12)], "enduit_ocre")
    # Foyer de pierre, hotte, cheminée au-dessus du toit.
    x, y = -1.75, a - 0.85
    m.boite((x, y, 0.5), (1.5, 1.05, 0.7), "pierre_taille", 0.04)
    m.boite((x, y, 0.88), (1.1, 0.7, 0.08), "cendre")
    m.boite((x, y - 0.05, 0.93), (0.62, 0.4, 0.06), "braise", 0.02)
    m.loft([[(x - q, y - e, z), (x + q, y - e, z), (x + q, y + 0.5, z), (x - q, y + 0.5, z)] for (q, e, z) in ((0.8, 0.55, 1.75), (0.42, 0.05, 2.6))], "enduit_rouge")
    m.boite((x, y + 0.25, 3.35), (0.72, 0.6, 1.9), "pierre_taille", 0.03)
    m.boite((x, y + 0.25, 4.32), (0.88, 0.76, 0.14), "tuile_ocre", 0.02)
    m.boite((x, y + 0.25, 4.41), (0.44, 0.34, 0.05), "ombre")
    m.boule((x + 1.35, y + 0.05, 0.78), 0.36, "bois_taille", 1, (1.25, 0.85, 0.6))   # soufflet : ais, peau, tuyère
    m.boule((x + 1.35, y + 0.05, 0.78), 0.34, "labour", 1, (1.2, 0.8, 0.72))
    m.barre((x + 0.95, y + 0.05, 0.78), (x + 0.5, y, 0.9), 0.05, "fer_forge", 6, 0.035)
    m.barre((x + 1.75, y + 0.05, 0.9), (x + 2.15, y + 0.05, 1.15), 0.03, "bois_taille", 5)
    # Enclume sur son billot, bac de trempe, outils au mur.
    ex, ey = -0.15, cy - 0.35
    m.cylindre((ex, ey, 0.42), 0.3, 0.5, "bois_taille", 10)
    m.boite((ex, ey, 0.78), (0.5, 0.22, 0.2), "fer_forge", 0.03)
    m.revolution([(0.1, 0.0), (0.075, 0.18), (0.0, 0.36)], (ex + 0.25, ey, 0.82), "fer_forge", 8, "X")
    m.boite((ex - 0.05, ey, 0.905), (0.42, 0.07, 0.035), "braise", 0.01)
    m.barre((ex + 0.1, ey - 0.35, 0.93), (ex + 0.15, ey + 0.15, 0.93), 0.025, "bois_taille", 5)
    m.boite((ex + 0.15, ey + 0.17, 0.95), (0.12, 0.26, 0.11), "fer_forge", 0.02)
    m.boite((1.05, cy + 0.2, 0.42), (0.95, 0.5, 0.5), "bois_taille", 0.03)
    m.boite((1.05, cy + 0.2, 0.655), (0.8, 0.36, 0.04), "eau")
    for i in range(6):
        xx = 0.2 + 0.38 * i
        m.barre((xx, a - 0.38, 1.35), (xx, a - 0.38, 2.0), 0.022, "bois_taille", 5)
        m.boite((xx, a - 0.4, 1.32), (0.12, 0.05, 0.2), "fer_forge" if i % 2 else "cuivre", 0.02)
    m.barre((0.0, a - 0.36, 2.02), (2.5, a - 0.36, 2.02), 0.035, "bois_taille", 5)
    # Dehors : bas fourneau à fer, scories, charbon, lingots ; épées, lances et boucliers finis.
    bx, by = 2.75, -2.35
    m.revolution([(0.78, 0.0), (0.74, 0.5), (0.52, 1.25), (0.42, 1.75), (0.3, 1.75), (0.3, 1.5)], (bx, by, 0.04), "argile", 13)
    m.cylindre((bx, by, 1.62), 0.3, 0.05, "braise", 10)
    m.boite((bx - 0.2, by - 0.72, 0.26), (0.4, 0.16, 0.36), "ombre", 0.0, -0.28)
    m.boite((bx - 0.22, by - 0.78, 0.16), (0.32, 0.12, 0.1), "braise", 0.0, -0.28)
    for z in (0.62, 1.2):
        k = 0.72 - 0.36 * (z - 0.5)
        m.revolution([(k, z - 0.05), (k + 0.05, z), (k - 0.02, z + 0.05)], (bx, by, 0.04), "fer_forge", 13)
    for i in range(12):
        u, v = p.pol(bx - 0.75, by - 1.15, r.uniform(0, 0.42), r.uniform(0, 360))
        p.rocher(m, r, (u, v, 0.1 + 0.05 * (i % 3)), r.uniform(0.1, 0.18), "cendre", detail=False)
    m.boule((0.9, -2.9, 0.06), 0.62, "cendre", 1, (1.2, 0.95, 0.5), 0.12, r)
    for k in range(3):
        for i in range(4 - k):
            m.boite((-0.75 + 0.2 * i + 0.1 * k, -2.75, 0.1 + 0.1 * k), (0.15, 0.7, 0.09), "fer_forge" if i % 3 else "cuivre", 0.02)
    for s in (-1, 1):                                                           # râtelier
        m.barre((-2.75 + s * 0.95, -2.5, 0), (-2.75 + s * 0.95, -2.5, 1.25), 0.055, "bois_taille", 6)
    for z in (0.35, 1.15):
        m.barre((-3.75, -2.5, z), (-1.75, -2.5, z), 0.04, "bois_taille", 5)
    for i in range(5):
        xx = -3.5 + 0.36 * i
        m.barre((xx, -2.72, 0.05), (xx, -2.42, 2.0), 0.024, "bois_taille", 5)
        m.barre((xx, -2.42, 2.0), (xx, -2.38, 2.28), 0.05, "fer_forge", 4, 0.004)
    for xx in (-3.15, -2.3):
        _bouclier(m, xx, -2.9, 0.52, 0.42)
    jarre(m, -4.0, -1.3, 0.75)


def _bouclier(m, x, y, z, r):
    """Bouclier rond posé de face, cerclé de bronze."""
    n = 18
    for (q0, q1, mat, e) in ((0.0, 0.28, "bronze", 0.09), (0.28, 0.86, "camp", 0.05), (0.86, 1.0, "bronze", 0.03)):
        for i in range(n):
            a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            pts = [(x + r * q * math.cos(t), y - e, z + r * q * math.sin(t)) for (q, t) in ((q0, a), (q1, a), (q1, b), (q0, b))]
            m.face(pts[1:] if q0 == 0.0 else pts, mat, (0, -1, 0))

# Âge VI, Révolution industrielle : ce que la ville du charbon et de l'acier ajoute. La mine et son chevalement, le puits
# de pétrole et son derrick, la centrale électrique, l'usine sidérurgique et son haut fourneau, l'usine mécanique, la gare
# et sa halle de verre, le centre de transmissions, l'hôpital, l'école, le quartier ouvrier. Mêmes pièces que
# age06_ville.py. Façade vers -Y, sur la route ; derrière la gare, à 6 m de son milieu, la voie, que le jeu pose.
# Les molettes de la mine et le balancier du puits tournent dans le jeu : age06_machines.py.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _ballot, _coffre
from age04_commerce import _raies
from age04_ville import _tonneau
from age05_batir import _gueuse
from age05_industrie import _planches, _roue
from age05_ville import _buis, _cadran
from age06_monuments import _colonne, _crete, _drapeau
from age06_ville import (BLANC, BRIQUE, FER, PEINT, PIERRE, _baie, _balcon, _cheminee_ronde, _comble, _cordon, _corniche, _corps, _fenetre,
                         _grille, _lanterne, _lessive, _mansarde, _marquise, _pignons, _porte, _porte_charretiere, _reverbere, _sheds, _souche, _sur)
from commun import cotes

METAL, OR = "metal_sombre", "bronze"
P = commun._P


# --- Vocabulaire ------------------------------------------------------------------------------------------------

def _lettres(m, c, t, z, n, l=0.2, h=0.28, s=0.14, mat=OR, pas=0.3, mots=5):
    """Une enseigne en lettres de métal, de loin."""
    for i in range(n):
        if i % (mots + 1) != mots:
            _sur(m, c, t + (i - (n - 1) * 0.5) * pas, z, l, h, s, 0.05, mat)


def _socle(m, dx, dy, bas=2.4):
    """Le mur de soutien d'un bâtiment posé sur une pente : rien n'aplanit un gisement."""
    m.boite((0, 0, -bas * 0.5), (2 * dx, 2 * dy, bas), PIERRE, 0.02)


def _pylone(m, x, y, z0, z1, a, b, n=5, r=0.06, mat=FER):
    """Quatre montants qui se rapprochent, ceinturés et croisillonnés. a, b : demi-largeur en bas et en haut."""
    Q = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    k = lambda t: a + (b - a) * t
    N = lambda q, t: (x + q[0] * k(t), y + q[1] * k(t), z0 + (z1 - z0) * t)
    for q in Q:
        m.barre(N(q, 0.0), N(q, 1.0), r, mat, 5, r * 0.8)
    for i in range(n):
        (u, v) = (i / n, (i + 1) / n)
        for j in range(4):
            (q, w) = (Q[j], Q[(j + 1) % 4])
            m.barre(N(q, v), N(w, v), r * 0.62, mat, 4)
            m.barre(N(q, u), N(w, v), r * 0.42, mat, 4)
            m.barre(N(w, u), N(q, v), r * 0.42, mat, 4)


def _tuyau(m, pts, r, mat=METAL, brides=True):
    """Conduite de tôle : coudes arrondis d'une boule, une bride à chaque bout."""
    for (a, b) in zip(pts[:-1], pts[1:]):
        m.barre(a, b, r, mat, 9)
    for q in pts[1:-1]:
        m.sphere(q, r * 1.04, mat, 9, 6)
    if brides:
        for (a, b) in ((pts[0], pts[1]), (pts[-1], pts[-2])):
            L = math.dist(a, b)
            e = [(b[i] - a[i]) / L * 0.09 for i in range(3)]
            m.barre(a, tuple(a[i] + e[i] for i in range(3)), r * 1.28, mat, 9)


def _reservoir(m, x, y, z, R, h, dome=0.25, mat=METAL, echelle=0.0):
    """Cuve de tôle rivetée : viroles, cercles, toit bombé, échelle."""
    m.revolution([(R, 0.0), (R, h), (R * 0.72, h + dome * 0.75), (0.0, h + dome)], (x, y, z), mat, 18)
    n = max(2, int(h / 0.9))
    for i in range(n + 1):
        m.cylindre((x, y, z + 0.04 + (h - 0.08) * i / n), R + 0.03, 0.07, FER, 18)
    if echelle:
        (ca, sa) = (math.cos(echelle), math.sin(echelle))
        (ex, ey) = (x + (R + 0.1) * ca, y + (R + 0.1) * sa)
        for s in (-1, 1):
            m.barre((ex - s * 0.17 * sa, ey + s * 0.17 * ca, z), (ex - s * 0.17 * sa, ey + s * 0.17 * ca, z + h + 0.5), 0.02, FER, 4)
        for i in range(int(h / 0.32)):
            q = z + 0.2 + 0.32 * i
            m.barre((ex - 0.17 * sa, ey + 0.17 * ca, q), (ex + 0.17 * sa, ey - 0.17 * ca, q), 0.014, FER, 4)


def _tas(m, r, x, y, R, h, mat="charbon", n=70, z=0.05):
    """Un tas : un cône bosselé et ses morceaux."""
    k = 14
    s = []
    for (u, v) in ((1.0, 0.0), (0.72, 0.36), (0.38, 0.76), (0.06, 1.0)):
        s.append([(x + R * u * math.cos(2 * math.pi * i / k) * r.uniform(0.92, 1.08), y + R * u * math.sin(2 * math.pi * i / k) * r.uniform(0.92, 1.08), z + h * v) for i in range(k)])
    m.loft(s, mat)
    for i in range(n):
        (a, b) = (r.uniform(0, 2 * math.pi), math.sqrt(r.random()))
        q = r.uniform(0.07, 0.15) * (0.7 + 0.3 * R)
        p.rocher(m, r, (x + R * b * math.cos(a), y + R * b * math.sin(a), z + h * (1.0 - b) + q * 0.2), q, mat, (1.0, 1.0, 0.8), False, 0.35)


def _rail(m, a, b, z=0.1, ec=0.3):
    """Une voie étroite de mine : deux rails, ses traverses."""
    L = math.dist(a, b)
    (ux, uy) = ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
    for s in (-1, 1):
        m.barre((a[0] - s * uy * ec, a[1] + s * ux * ec, z + 0.07), (b[0] - s * uy * ec, b[1] + s * ux * ec, z + 0.07), 0.03, FER, 4)
    n = int(L / 0.55)
    for i in range(n + 1):
        t = L * i / n
        m.boite((a[0] + ux * t, a[1] + uy * t, z), (0.14, ec * 2 + 0.3, 0.08), "bois_sombre", 0.0, math.atan2(uy, ux))


def _berline(m, r, x, y, a=0.0, plein="charbon", z=0.17):
    """Une berline de mine, sur ses rails ; a : l'angle de la voie."""
    (c, s) = (math.cos(a), math.sin(a))
    T = lambda u, v, w: (x + u * c - v * s, y + u * s + v * c, z + w)
    m.loft([[T(u * k, v * k2, w) for (u, v) in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for (k, k2, w) in ((0.42, 0.24, 0.2), (0.56, 0.38, 0.5), (0.58, 0.4, 0.84))], METAL)
    for w in (0.52, 0.83):
        for (u, v) in ((0, -0.4), (0, 0.4)):
            m.barre(T(-0.6, v, w), T(0.6, v, w), 0.022, FER, 4)
        for u in (-0.59, 0.59):
            m.barre(T(u, -0.4, w), T(u, 0.4, w), 0.022, FER, 4)
    for u in (-0.3, 0.3):
        m.barre(T(u, -0.34, 0.15), T(u, 0.34, 0.15), 0.025, FER, 4)
        for v in (-0.3, 0.3):
            m.barre(T(u, v - 0.03, 0.15), T(u, v + 0.03, 0.15), 0.15, FER, 10)
    if plein:
        for i in range(12):
            q = T(r.uniform(-0.45, 0.45), r.uniform(-0.28, 0.28), r.uniform(0.76, 0.9))
            p.rocher(m, r, q, r.uniform(0.1, 0.17), plein, detail=False)


def _croix(m, c, t, z, l=0.9, s=0.12, fond=True):
    """La croix verte des hôpitaux, sur son fond blanc (la croix rouge est un signe protégé par la loi)."""
    if fond:
        _sur(m, c, t, z, l * 1.5, l * 1.5, s - 0.02, 0.06, BLANC)
    _sur(m, c, t, z, l, l * 0.32, s + 0.02, 0.05, "laque_verte")
    _sur(m, c, t, z, l * 0.32, l, s + 0.02, 0.05, "laque_verte")


def _isolateurs(m, x, y, z, l, n=3, axe="X", mat="bois_taille"):
    """Une traverse et ses cloches de porcelaine."""
    V = (lambda t, w: (x + t, y, w)) if axe == "X" else (lambda t, w: (x, y + t, w))
    m.barre(V(-l * 0.5, z), V(l * 0.5, z), 0.05, mat, 4)
    for i in range(n):
        for s in (-1, 1):
            t = s * l * 0.5 * (i + 0.7) / n
            m.barre(V(t, z), V(t, z + 0.14), 0.012, FER, 4)
            m.revolution([(0.05, 0.0), (0.055, 0.04), (0.03, 0.07), (0.042, 0.1), (0.0, 0.15)], V(t, z + 0.1), BLANC, 7)


def _arbre(m, x, y, h=4.2):
    """Un arbre de cour, dans son carré de terre et sa grille."""
    m.boite((x, y, 0.08), (0.95, 0.95, 0.07), FER, 0.01)
    m.boite((x, y, 0.1), (0.7, 0.7, 0.08), "labour")
    commun.arbre(m, x, y, h, False, True)


def _lanterneau(m, x, y, l, D, z, h=0.75, ht=0.35, toit="zinc", axe="X"):
    """Au faîte d'une halle : l'air et la fumée sortent là, entre des lames."""
    if axe == "X":
        m.boite((x, y, z + h * 0.5), (l, D, h), FER)
        n = int(l / 0.4)
        for s in (-1, 1):
            for i in range(n):
                m.boite((x - l * 0.5 + l * (i + 0.5) / n, y + s * (D * 0.5 + 0.02), z + h * 0.5), (l / n * 0.66, 0.05, h * 0.72), "ombre")
    else:
        m.boite((x, y, z + h * 0.5), (D, l, h), FER)
        n = int(l / 0.4)
        for s in (-1, 1):
            for i in range(n):
                m.boite((x + s * (D * 0.5 + 0.02), y - l * 0.5 + l * (i + 0.5) / n, z + h * 0.5), (0.05, l / n * 0.66, h * 0.72), "ombre")
    p.toit(m, x, y, l if axe == "X" else D, D if axe == "X" else l, z + h, ht, toit, 0.16, 0.07, axe)


# --- La mine ----------------------------------------------------------------------------------------------------

def mine(m, d, r):
    """La machine d'extraction dans sa halle de brique, sur la route ; derrière, le puits sous son chevalement de fer, la
    passerelle, le criblage sur ses poteaux, les berlines, le terril."""
    _socle(m, 6.95, 6.95)
    p.sol(m, r, 6.95, 6.95, "terre_battue", irreg=0.02, herbe=False)
    p.sol(m, r, 5.4, 4.6, "cendre", 0.07, 0.9, 1.6, irreg=0.2, herbe=False)
    # La halle de la machine.
    x, W, D, h = -3.0, 7.9, 4.7, 5.3
    y = -6.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    _corps(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.25), (W, D + 0.1, 0.5), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (i, t) in enumerate((-2.55, 0.0, 2.55)):
        _baie(m, C[0], t, 1.75, 4.1)
        _baie(m, C[1], t, 1.6, 3.6)
    for i in range(4):
        _sur(m, C[0], -3.75 + 2.5 * i, h * 0.5, 0.36, h, 0.12, 0.14, BRIQUE)
        _sur(m, C[0], -3.75 + 2.5 * i, h - 0.3, 0.46, 0.18, 0.17, 0.18, PIERRE)
    _baie(m, C[3], 0.0, 1.7, 3.6)
    _corniche(m, x, y, W - 0.1, D, h + 0.06, 13, 0.16)
    ht = 2.1
    p.toit(m, x, y, W - 0.44, D, h + 0.08, ht, "ardoise", 0.14, 0.14, "X")
    _pignons(m, x, y, W, D, h, ht)
    _lanterneau(m, x, y, 3.2, 0.9, h + ht + 0.05)
    _sur(m, C[0], 0.0, h - 0.62, 4.6, 0.46, 0.17, 0.05, PEINT)
    _lettres(m, C[0], 0.0, h - 0.62, 14, s=0.2)
    p.banniere(m, x - 1.28, f - 0.2, 4.3, 0.6, 1.5)
    p.banniere(m, x + 1.28, f - 0.2, 4.3, 0.6, 1.5)
    _cheminee_ronde(m, -6.05, g + 0.95, 13.2, 0.62, 2.2)
    # La lampisterie, et l'entrée entre les deux.
    lx, lw, ld, lh = 5.2, 3.5, 4.0, 3.0
    ly = -6.88 + ld * 0.5
    _corps(m, lx, ly, lw, ld, 0.0, lh)
    m.boite((lx, ly, 0.2), (lw, ld + 0.08, 0.4), PIERRE, 0.02)
    L = cotes(lx, ly, lw, ld)
    _porte(m, L[0], -0.85, 0.9, 2.05, mat=PEINT, marches=1, imposte=False)
    _fenetre(m, L[0], 0.7, 1.0, 1.1, 1.3, 4)
    _fenetre(m, L[1], 0.0, 1.0, 1.1, 1.3, 9)
    _corniche(m, lx, ly, lw - 0.06, ld, lh + 0.04, 6, 0.12)
    _sheds(m, lx, ly, lw, ld, lh + 0.1, 2, 1.1)
    for i in range(5):                                                               # les lampes de mineur, à leurs crochets
        m.barre(P(L[2], -1.4 + 0.42 * i, 1.72, 0.0), P(L[2], -1.4 + 0.42 * i, 1.72, 0.12), 0.012, FER, 4)
        m.revolution([(0.05, 0.0), (0.05, 0.07), (0.035, 0.08), (0.035, 0.2), (0.05, 0.21), (0.0, 0.28)], P(L[2], -1.4 + 0.42 * i, 1.42, 0.12), "lumiere_chaude" if i % 2 else OR, 7)
    for s in (0.98, 3.42):                                                           # le portique d'entrée
        m.boite((s, f + 0.3, 1.5), (0.5, 0.5, 3.0), BRIQUE)
        m.boite((s, f + 0.3, 3.06), (0.66, 0.66, 0.16), PIERRE, 0.03)
        m.sphere((s, f + 0.3, 3.3), 0.19, PIERRE, 9, 7)
    for i in range(10):
        (a, b) = (math.pi * i / 10, math.pi * (i + 1) / 10)
        for (R, q) in ((1.22, 0.045), (0.98, 0.03)):
            m.barre((2.2 - R * math.cos(a), f + 0.3, 3.05 + 0.75 * R / 1.22 * math.sin(a)), (2.2 - R * math.cos(b), f + 0.3, 3.05 + 0.75 * R / 1.22 * math.sin(b)), q, FER, 5)
    for (i, a) in enumerate((-0.6, -0.3, 0.0, 0.3, 0.6)):
        m.boite((2.2 + a, f + 0.27, 3.68 - 0.55 * a * a), (0.17, 0.05, 0.24), OR)
    # Le puits et son chevalement : quatre montants, deux jambes de force vers la machine.
    px, py = -2.6, 2.7
    _corps(m, px, py, 4.0, 3.9, 0.0, 4.2)
    m.boite((px, py, 0.25), (4.1, 4.0, 0.5), PIERRE, 0.03)
    Q = cotes(px, py, 4.0, 3.9)
    for k in (0, 1, 2):
        for t in ((-0.95, 0.95) if k else (0.0,)):
            _baie(m, Q[k], t, 1.3 if k else 1.9, 2.9)
    _porte_charretiere(m, Q[3], 0.0, 1.7, 2.35, METAL)
    m.boite((px, py, 4.28), (4.4, 4.3, 0.18), PIERRE, 0.02)
    m.boite((px, py, 4.4), (4.1, 4.0, 0.1), "zinc")
    _pylone(m, px, py, 0.4, 12.0, 1.25, 0.82, 6, 0.1)
    for s in (-1, 1):
        a, b = (px + s * 1.5, -0.75, 0.15), (px + s * 0.8, py - 0.7, 11.6)
        m.barre(a, b, 0.14, FER, 6, 0.11)
        m.boite((a[0], a[1], 0.2), (0.7, 0.7, 0.5), PIERRE, 0.03)
        for t in (0.3, 0.55, 0.8):                                                   # les étais, du montant à la jambe
            q = tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
            if q[2] > 4.6:
                e = 1.25 - 0.43 * (q[2] - 0.4) / 11.6
                m.barre(q, (px + s * e, py - e, q[2]), 0.06, FER, 4)
    for t in (0.25, 0.5, 0.75):
        z = 0.15 + 11.45 * t
        q = lambda s: (px + s * (1.5 - 0.7 * t), -0.75 + (py + 0.05) * t, z)
        m.barre(q(-1), q(1), 0.07, FER, 4)
    m.boite((px, py, 12.06), (2.7, 3.0, 0.12), METAL, 0.01)                             # la plate-forme des molettes
    for s in (-1, 1):
        for e in (-1, 1):
            m.barre((px + s * 1.3, py + e * 1.45, 12.1), (px + s * 1.3, py + e * 1.45, 12.95), 0.03, FER, 4)
        for z in (12.55, 12.95):
            m.barre((px + s * 1.3, py - 1.45, z), (px + s * 1.3, py + 1.45, z), 0.025, FER, 4)
        m.boite((px + s * 0.78, py, 12.62), (0.16, 0.7, 1.0), METAL, 0.02)               # les paliers des molettes
        m.barre((px + s * 0.4, py - 1.0, 13.3), (x + s * 0.4, y + 0.6, h + 1.5), 0.022, FER, 4)   # les câbles, vers la machine
        m.barre((px + s * 0.4, py + 0.15, 12.0), (px + s * 0.4, py + 0.15, 4.4), 0.022, FER, 4)
    m.boite((px, py, 14.0), (1.9, 2.4, 0.08), "zinc")
    for s in (-1, 1):
        for e in (-1, 1):
            m.barre((px + s * 0.85, py + e * 1.1, 12.1), (px + s * 0.85, py + e * 1.1, 14.0), 0.04, FER, 4)
    _drapeau(m, px + 0.85, py + 1.1, 13.9, 1.5, 0.9)
    # La passerelle et le criblage, où le charbon tombe dans les berlines.
    cx, cy = 4.0, 2.2
    m.boite((0.95, 2.7, 4.35), (3.2, 1.3, 0.12), METAL)
    m.loft([[(q, 2.7 - 0.7, 4.4), (q, 2.7 - 0.7, 5.75), (q, 2.7, 6.2), (q, 2.7 + 0.7, 5.75), (q, 2.7 + 0.7, 4.4)] for q in (-0.7, 2.4)], "zinc")
    for t in (-0.1, 0.9, 1.9):
        commun.vitre_sur_cote(m, cotes(0.85, 2.7, 3.1, 1.4)[0], t - 0.85, 5.1, 0.7, 0.6, 0.02, "vitre")
    for t in (0.2, 1.7):
        for s in (-1, 1):
            m.barre((t, 2.7 + s * 0.55, 0.0), (t, 2.7 + s * 0.55, 4.3), 0.07, FER, 5)
        m.barre((t, 2.15, 0.6), (t, 3.25, 3.8), 0.035, FER, 4)
    m.boite((cx, cy, 5.0), (3.3, 4.6, 2.6), METAL)
    K = cotes(cx, cy, 3.3, 4.6)
    for i in range(9):
        _sur(m, K[0], -1.6 + 0.4 * i, 5.0, 0.05, 2.6, 0.04, 0.05, FER)
        _sur(m, K[1], -1.6 + 0.4 * i, 5.0, 0.05, 2.6, 0.04, 0.05, FER)
    for i in range(12):
        _sur(m, K[3], -2.2 + 0.4 * i, 5.0, 0.05, 2.6, 0.04, 0.05, FER)
    for (k, l) in ((0, (-0.9, 0.0, 0.9)), (3, (-1.6, -0.55, 0.55, 1.6)), (1, (-0.8, 0.8))):
        for (i, t) in enumerate(l):
            p.fen(m, K[k], t, 5.0, 0.6, 0.8, METAL, "vitre_fenetre", ep=0.08, bord=0.05, croix=(1, 1), piece=3 * i + k)
    p.toit(m, cx, cy, 3.3, 4.6, 6.3, 0.9, "zinc", 0.2, 0.1, "Y", 0.0, METAL)
    for t in (-2.0, 0.0, 2.0):
        for s in (-1, 1):
            m.barre((cx + s * 1.45, cy + t, 0.0), (cx + s * 1.45, cy + t, 3.75), 0.09, FER, 6)
            m.barre((cx + s * 1.45, cy + t, 3.1), (cx + s * 0.8, cy + t, 3.7), 0.05, FER, 4)
    for t in (-1.0, 1.0):                                                            # les trémies
        m.loft([[(cx + a * k, cy + t + b * k, z) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for (k, z) in ((0.85, 3.75), (0.24, 2.55), (0.2, 2.1))], METAL)
    _rail(m, (4.0, -2.1), (4.0, 5.2))
    _rail(m, (2.2, -6.6), (2.2, 5.9))
    _rail(m, (-0.55, 2.7), (2.2, 2.7))
    for (a, b, q) in ((4.0, 1.2, 1), (4.0, 2.55, 1), (4.0, 3.9, 1), (2.2, -3.4, 1), (2.2, -4.75, 1), (2.2, 5.0, 0)):
        _berline(m, r, a, b, math.pi * 0.5, "charbon" if q else "")
    _tas(m, r, 4.9, 5.75, 1.75, 1.7, "charbon", 60)
    _tas(m, r, -5.4, 5.45, 1.35, 1.5, "cendre", 30)
    _planches(m, -0.4, 5.6, 2.4, 4, 6)                                                    # les bois de mine
    for i in range(6):
        m.barre((-3.6, 5.55 + 0.27 * (i % 3), 0.2 + 0.26 * (i // 3)), (-1.9, 5.55 + 0.27 * (i % 3), 0.2 + 0.26 * (i // 3)), 0.13, "bois_brut", 7)


# --- Le puits de pétrole ------------------------------------------------------------------------------------------

def puits(m, d, r):
    """Le derrick de bois et son balancier, la machine à vapeur sous son appentis, les cuves rivetées, les barils."""
    _socle(m, 4.95, 4.95)
    p.sol(m, r, 4.95, 4.95, "terre_battue", irreg=0.02, herbe=False)
    for (a, b, u, v) in ((-1.4, 1.3, 1.7, 1.5), (2.4, -1.0, 1.0, 0.7), (1.0, 3.6, 0.8, 0.6)):   # le pétrole, dans la boue
        p.sol(m, r, u, v, "charbon", 0.075, a, b, irreg=0.25, herbe=False)
    x, y = -1.6, 1.7
    for (s, e) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.boite((x + s * 1.72, y + e * 1.72, 0.2), (0.7, 0.7, 0.5), PIERRE, 0.03)
    _pylone(m, x, y, 0.35, 12.6, 1.72, 0.44, 7, 0.115, "bois_taille")
    for k in range(7):                                                               # le plancher et l'échelle
        m.boite((x - 1.5 + 0.5 * k, y, 0.62), (0.46, 3.2, 0.08), "bois_sombre", 0.01)
    for s in (-1, 1):
        m.barre((x - 1.75 + 0.2 * s, y + 0.2, 0.6), (x - 0.62 + 0.2 * s, y + 0.2, 11.6), 0.028, "bois_taille", 4)
    for i in range(24):
        t = (i + 0.5) / 24
        m.barre((x - 1.95 + 1.13 * t, y + 0.2, 0.6 + 11.0 * t), (x - 1.55 + 1.13 * t, y + 0.2, 0.6 + 11.0 * t), 0.02, "bois_taille", 4)
    m.boite((x, y, 12.66), (1.3, 1.3, 0.14), "bois_sombre", 0.02)                          # le bloc de couronne
    for s in (-1, 1):
        m.boite((x + s * 0.2, y, 12.98), (0.08, 0.5, 0.55), "bois_sombre")
    m.cylindre((x, y, 13.05), 0.36, 0.14, FER, 14, axe="X")
    m.barre((x, y + 0.3, 12.95), (x, y + 0.05, 3.4), 0.018, "corde", 4)
    _drapeau(m, x - 0.5, y + 0.5, 12.7, 1.3, 0.8)
    m.revolution([(0.34, 0.0), (0.34, 0.5), (0.24, 0.55), (0.24, 1.05), (0.34, 1.1), (0.34, 1.24), (0.12, 1.3), (0.12, 1.75), (0.05, 1.8), (0.05, 2.3)], (x, y, 0.6), METAL, 12)   # la tête du puits
    m.cylindre((x + 0.36, y, 1.4), 0.2, 0.05, "enduit_rouge", 12, axe="X")
    # Le chevalet du balancier et la roue de la machine.
    bx = 1.35
    for (s, e) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.barre((bx + s * 0.62, y + e * 0.52, 0.1), (bx + s * 0.1, y + e * 0.17, 3.42), 0.085, "bois_taille", 5)
    for z in (1.2, 2.3):
        k = 1.0 - z / 3.6
        for e in (-1, 1):
            m.barre((bx - 0.62 * k - 0.1, y + e * (0.17 + 0.35 * k), z), (bx + 0.62 * k + 0.1, y + e * (0.17 + 0.35 * k), z), 0.05, "bois_taille", 4)
    m.boite((bx, y, 3.46), (0.5, 0.56, 0.14), FER, 0.02)
    # L'appentis de la machine, sur la route, et son tuyau.
    a, W, D, h = 2.55, 4.8, 3.3, 2.9
    b = -4.9 + D * 0.5
    _corps(m, a, b, W, D, 0.0, h)
    m.boite((a, b, 0.2), (W, D + 0.08, 0.4), PIERRE, 0.02)
    C = cotes(a, b, W, D)
    _porte_charretiere(m, C[0], -0.95, 1.7, 2.15)
    p.fen(m, C[0], 1.25, 0.95, 1.2, 1.25, BLANC, ep=0.07, bord=0.07, croix=(2, 2), piece=6, appui=PIERRE)
    p.fen(m, C[1], -1.1, 0.95, 1.1, 1.2, BLANC, ep=0.07, bord=0.07, croix=(2, 2), piece=11, appui=PIERRE)
    p.toit(m, a, b, W, D, h, 1.3, "zinc", 0.14, 0.1, "X", 0.0, BRIQUE)
    _lanterneau(m, a - 0.5, b, 1.6, 0.6, h + 1.25, 0.45, 0.25)
    _tuyau(m, [(4.25, b + 0.7, 3.2), (4.25, b + 0.7, 7.4)], 0.2, METAL)
    m.revolution([(0.21, 0.0), (0.3, 0.12), (0.3, 0.2), (0.0, 0.42)], (4.25, b + 0.7, 7.45), METAL, 9)
    for e in (-1, 1):
        m.barre((4.25, b + 0.7, 6.6), (4.25 - (1.5 if e > 0 else -0.45), b - 0.5 * e, h + (0.9 if e > 0 else 0.2)), 0.012, FER, 4)
    # Les cuves, au bord de la rue, et leurs conduites.
    _reservoir(m, -3.5, -3.45, 0.1, 1.4, 3.5, 0.4, METAL, 0.4)
    _reservoir(m, -1.0, -3.75, 0.1, 1.05, 2.5, 0.3, "zinc", 1.2)
    _sur(m, (-3.5, -4.86, 2.0, "X", 0.0, -1.0), 0.0, 2.35, 1.5, 0.5, 0.05, 0.05, PEINT)
    _lettres(m, (-3.5, -4.86, 2.0, "X", 0.0, -1.0), 0.0, 2.35, 6, 0.15, 0.22, 0.09, OR, 0.22, 6)
    _tuyau(m, [(x, y - 0.3, 1.45), (x, y - 1.95, 1.45), (x, y - 1.95, 0.32), (-1.6, -2.0, 0.32), (-3.4, -2.0, 0.32)], 0.085)
    _tuyau(m, [(-2.2, -3.6, 0.6), (-1.95, -3.7, 0.6)], 0.085)
    m.cylindre((-1.6, -0.95, 0.62), 0.17, 0.04, "enduit_rouge", 12)
    m.barre((-1.6, -0.95, 0.32), (-1.6, -0.95, 0.62), 0.03, FER, 5)
    p.banniere(m, 0.42, -4.95, 3.3, 0.5, 1.2)
    m.barre((0.42, -4.75, 0.0), (0.42, -4.75, 3.5), 0.06, FER, 6)
    m.barre((0.42, -4.75, 3.35), (0.42, -4.98, 3.35), 0.03, FER, 4)
    # Les barils prêts à partir ; le bois de la chaudière.
    for (i, (u, v, z)) in enumerate(((3.6, 3.0, 0), (4.3, 3.05, 0), (3.6, 3.75, 0), (4.3, 3.8, 0), (3.95, 3.4, 0.86), (2.85, 4.3, 0), (3.6, 4.5, 0), (4.35, 4.5, 0))):
        _tonneau(m, u, v, 0.32, 0.84, 0.06 + z)
    for (u, v) in ((-4.3, 4.2), (-3.75, 4.45)):
        _tonneau(m, u, v, 0.32, 0.84, 0.06)
    for i in range(5):                                                               # les tiges de forage, au râtelier
        m.barre((-4.55 + 0.13 * i, -0.4, 0.14), (-4.55 + 0.13 * i, 3.5, 0.14), 0.05, FER, 6)


# --- La centrale électrique ---------------------------------------------------------------------------------------

def _haute_baie(m, c, t, l, h, z0=0.95, colonnes=4, lumiere=True):
    """Une baie de halle, haute de deux étages, en plein cintre : petits fers, et les globes électriques derrière le verre."""
    R = l * 0.5
    zi = h - R
    g = [(-R, z0)] + [(-R * math.cos(math.pi * i / 12), zi + R * math.sin(math.pi * i / 12)) for i in range(13)] + [(R, z0)]
    m.face([P(c, t + a, b, 0.02) for (a, b) in g], "ombre", (c[4], c[5], 0))
    nz = max(2, int((zi - z0) / 1.5))
    for j in range(nz):                                                              # le rectangle, pièce par pièce
        (a, b) = (z0 + (zi - z0) * j / nz, z0 + (zi - z0) * (j + 1) / nz)
        commun.vitre_sur_cote(m, c, t, (a + b) * 0.5, l - 0.04, b - a - 0.04, 0.035, "vitre")
    m.face([P(c, t + a * 0.98, b, 0.035) for (a, b) in g[1:-1]], "vitre", (c[4], c[5], 0))
    for (a, b) in zip(g[1:], g[2:-1]):
        m.barre(P(c, t + a[0] * 1.04, a[1], 0.05), P(c, t + b[0] * 1.04, b[1], 0.05), 0.15, PIERRE, 4)
    for s in (-1, 1):
        _sur(m, c, t + s * (R + 0.05), (z0 + zi) * 0.5, 0.2, zi - z0, 0.13, 0.13, PIERRE)
    for i in range(1, colonnes):
        a = -R + l * i / colonnes
        _sur(m, c, t + a, (z0 + zi + math.sqrt(max(0.0, R * R - a * a))) * 0.5, 0.07, zi - z0 + math.sqrt(max(0.0, R * R - a * a)), 0.08, 0.06, METAL)
    k = max(1, int((zi - z0) / 0.75))
    for j in range(k + 1):
        _sur(m, c, t, z0 + (zi - z0) * j / k, l, 0.06, 0.08, 0.05, METAL)
    _sur(m, c, t, z0 - 0.1, l + 0.5, 0.2, 0.24, 0.24, PIERRE)
    _sur(m, c, t, h + 0.05, 0.4, 0.62, 0.2, 0.2, PIERRE)
    if lumiere:
        for s in (-1, 1):
            m.sphere(P(c, t + s * l * 0.23, zi - 0.1, 0.07), 0.16, "lumiere_chaude", 9, 7)


def centrale(m, d, r):
    """La salle des dynamos, haute comme une église, éclairée à l'électricité ; derrière, la chaufferie, ses deux cheminées, le
    charbon sur son tapis, et le poste d'où partent les fils."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.4)
    x, W, D, h = 0.0, 13.96, 6.4, 7.3
    y = -6.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    _corps(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.4), (W, D + 0.14, 0.8), PIERRE, 0.04)
    C = cotes(x, y, W, D)
    for t in (-4.55, 4.55):
        _haute_baie(m, C[0], t, 3.0, 6.2)
    _haute_baie(m, C[0], 0.0, 3.3, 6.5, 3.35, 4)
    _porte_charretiere(m, C[0], 0.0, 2.5, 2.75, METAL)
    for t in (-4.4, 0.0, 4.4):
        _haute_baie(m, C[1], t, 2.6, 6.6, 4.9, 4, False)
    for k in range(6):
        for (q, w) in ((-6.7, 0.5), (-2.4, 0.7), (2.4, 0.7), (6.7, 0.5)):                       # les piles, brique et pierre
            _sur(m, C[0], q, 1.35 + 1.1 * k, w, 0.24, 0.2, 0.2, PIERRE)
    for (q, w) in ((-6.7, 0.5), (-2.4, 0.7), (2.4, 0.7), (6.7, 0.5)):
        _sur(m, C[0], q, h * 0.5, w - 0.06, h, 0.15, 0.17, BRIQUE)
        _sur(m, C[0], q, h - 0.18, w + 0.12, 0.26, 0.24, 0.24, PIERRE)
    _corniche(m, x, y, W - 0.1, D, h + 0.1, 24, 0.24)
    # Le fronton en gradins, au milieu, l'éclair de bronze ; de chaque côté, le toit de zinc et ses verrières.
    for (l, a, b) in ((5.6, 0.0, 0.8), (4.4, 0.8, 1.6), (3.0, 1.6, 2.3)):
        m.boite((x, f + 0.32, h + 0.18 + (a + b) * 0.5), (l, 0.6, b - a), BRIQUE)
        m.boite((x, f + 0.3, h + 0.2 + b), (l + 0.2, 0.76, 0.12), PIERRE, 0.02)
    A = (x, f, 4.0, "X", 0.0, -1.0)
    m.revolution([(0.0, -0.05), (0.62, -0.05), (0.7, 0.0), (0.7, 0.08)], (x, f, h + 1.22), PIERRE, 20, "Y")
    for (a, b) in (((-0.02, 0.5), (-0.22, -0.02)), ((-0.24, 0.0), (0.2, 0.06)), ((0.2, 0.06), (-0.04, -0.52))):
        m.barre(P(A, a[0], h + 1.22 + a[1], 0.09), P(A, b[0], h + 1.22 + b[1], 0.09), 0.065, OR, 4)
    ht = 2.0
    p.toit(m, x, y, W - 0.44, D, h + 0.16, ht, "zinc", 0.16, 0.12, "X")
    _pignons(m, x, y, W, D, h + 0.06, ht + 0.1)
    _lanterneau(m, x, y, 8.4, 1.0, h + ht + 0.1, 0.6)
    _sur(m, C[0], 0.0, 3.05, 4.3, 0.44, 0.24, 0.06, PEINT)
    _lettres(m, C[0], 0.0, 3.05, 13, 0.19, 0.27, 0.27, OR, 0.3, 8)
    for t in (-2.4, 2.4):
        _lampe_a_arc(m, C[0], t, 3.9)
    p.banniere(m, -2.4, f - 0.26, 6.75, 0.6, 1.7)
    p.banniere(m, 2.4, f - 0.26, 6.75, 0.6, 1.7)
    # La chaufferie, plus basse, contre la salle ; ses deux cheminées.
    bw, bd, bh = 8.6, 3.5, 4.1
    bx, by = -2.66, g + bd * 0.5
    _corps(m, bx, by, bw, bd, 0.0, bh)
    B = cotes(bx, by, bw, bd)
    for i in range(3):
        _baie(m, B[1], -2.8 + 2.8 * i, 1.8, 2.9)
        for q in (-0.4, 0.4):
            _sur(m, B[1], -2.8 + 2.8 * i + q, 0.95, 0.46, 0.46, 0.055, 0.02, "braise")
    m.boite((bx, by, bh + 0.06), (bw, bd + 0.2, 0.14), PIERRE, 0.02)
    _sheds(m, bx, by, bw, bd, bh + 0.1, 4, 1.2)
    for a in (-5.3, -1.2):
        _cheminee_ronde(m, a, 5.55, 17.2, 0.78, 3.0)
        _tuyau(m, [(a, g + bd - 0.2, 3.5), (a, 5.1, 3.5)], 0.34, METAL)
    # Le charbon : le tas, le tapis et sa galerie.
    _tas(m, r, 3.55, 5.35, 1.5, 1.35, "charbon", 46)
    m.loft([[(3.55 + s, 4.6, 0.75), (3.55 + s, 4.6, 1.75), (1.5 + s, 1.2, 5.6), (1.5 + s, 1.2, 4.6)] for s in (-0.45, 0.45)], METAL)
    for t in (0.35, 0.7):
        (a, b, z) = (3.55 - 2.05 * t, 4.6 - 3.4 * t, 0.75 + 3.85 * t)
        for s in (-0.4, 0.4):
            m.barre((a + s, b, 0.0), (a + s, b, z + 0.1), 0.06, FER, 5)
    # Le poste : le portique de fer, ses isolateurs, les fils.
    for s in (4.75, 6.6):
        _pylone(m, s, 5.7, 0.05, 6.6, 0.24, 0.16, 6, 0.035)
    for z in (4.6, 5.5, 6.4):
        _isolateurs(m, 5.67, 5.7, z, 2.5, 3, "X", FER)
        for s in (-0.8, 0.8):
            m.barre((5.67 + s, 5.7, z + 0.2), (5.2 + s * 1.2, g + 0.05, 5.9 + 0.12 * (z - 4.6)), 0.012, FER, 4)
    for (a, b) in ((5.1, 3.2), (6.2, 3.2)):                                              # les transformateurs
        m.boite((a, b, 0.75), (0.8, 0.95, 1.3), METAL, 0.04)
        for i in range(4):
            m.boite((a, b - 0.36 + 0.24 * i, 0.75), (0.94, 0.06, 1.1), METAL)
        for s in (-0.22, 0.0, 0.22):
            m.revolution([(0.05, 0.0), (0.06, 0.08), (0.035, 0.12), (0.055, 0.2), (0.0, 0.28)], (a + s, b, 1.4), BLANC, 7)
    _grille(m, (4.2, 2.35), (4.2, 6.9), 1.5, 0.24, 0.2)


def _lampe_a_arc(m, c, t, z, s=0.85):
    """La lampe électrique : un globe laiteux, au bout de sa crosse."""
    m.barre(P(c, t, z + 0.2, 0.0), P(c, t, z + 0.62, s * 0.7), 0.028, FER, 5)
    m.barre(P(c, t, z + 0.62, s * 0.7), P(c, t, z + 0.5, s), 0.026, FER, 5)
    q = P(c, t, z + 0.2, s)
    m.sphere(q, 0.2, "lumiere_chaude", 10, 8)
    m.revolution([(0.21, 0.0), (0.22, 0.03), (0.1, 0.16), (0.05, 0.28), (0.0, 0.3)], (q[0], q[1], q[2] + 0.06), FER, 9)


# --- L'usine mécanique ----------------------------------------------------------------------------------------------

def usine_mecanique(m, d, r):
    """Le bureau des dessins sur la rue et le grand portail d'où sortent les camions ; derrière, les ateliers en dents de scie ;
    dans la cour, le portique, un châssis qui attend sa caisse, les roues."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.4)
    x, W, D = -2.55, 8.8, 4.2
    y = -6.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    z = 6.5
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.28), (W, D + 0.12, 0.56), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for i in range(4):
        t = -3.3 + 2.2 * i
        if i == 1:
            _porte(m, C[0], t, 1.15, 2.25, mat=PEINT, marches=2)
        else:
            _baie(m, C[0], t, 1.6, 2.85)
        p.fen(m, C[0], t, 3.95, 1.55, 1.75, METAL, "vitre_fenetre", ep=0.09, bord=0.07, croix=(3, 3), piece=3 * i + 2, appui=PIERRE)
        _sur(m, C[0], t, 5.88, 1.95, 0.24, 0.1, 0.12, PIERRE)
        p.fen(m, C[1], t, 4.0, 1.5, 1.6, METAL, "vitre_fenetre", ep=0.09, bord=0.07, croix=(3, 2), piece=2 * i + 7, appui=PIERRE)
    for i in range(5):
        _sur(m, C[0], max(-4.2, min(4.2, -4.4 + 2.2 * i)), z * 0.5, 0.36, z, 0.12, 0.14, BRIQUE)
        _sur(m, C[0], max(-4.2, min(4.2, -4.4 + 2.2 * i)), z - 0.25, 0.48, 0.18, 0.18, 0.19, PIERRE)
    _cordon(m, x, y, W - 0.02, D, 3.45, 0.08, 0.2)
    _corniche(m, x, y, W - 0.1, D, z + 0.08, 18, 0.2)
    m.boite((x, y, z + 0.5), (W, D + 0.08, 0.72), BRIQUE)
    m.boite((x, y, z + 0.9), (W, D + 0.26, 0.12), PIERRE, 0.02)
    m.boite((x, y, z + 0.94), (W - 0.6, D - 0.5, 0.08), "zinc")
    _sur(m, C[0], 0.0, z + 0.5, 6.4, 0.5, 0.12, 0.08, PEINT)
    _lettres(m, C[0], 0.0, z + 0.5, 18, 0.2, 0.28, 0.16, OR, 0.33, 5)
    _roue_dentee(m, (x, f - 0.02, z + 1.55), 0.6)
    # Le portail, sous son pignon, et le hall des camions.
    a, w = 4.42, 5.1
    h = 4.7
    ha = y + 1.2
    _corps(m, a, ha, w, D + 2.4, 0.0, h)
    m.boite((a, ha, 0.28), (w, D + 2.52, 0.56), PIERRE, 0.03)
    A = cotes(a, ha, w, D + 2.4)
    m.loft([[(a - w * 0.5, q, h), (a + w * 0.5, q, h), (a + w * 0.5, q, h + 0.5), (a, q, h + 2.1), (a - w * 0.5, q, h + 0.5)] for q in (f, f + 0.36)], BRIQUE)
    for s in (-1, 1):
        m.barre((a + s * w * 0.5, f + 0.16, h + 0.55), (a, f + 0.16, h + 2.16), 0.15, PIERRE, 4)
        m.loft([[(a + s * w * 0.5, q, h + 0.1), (a + s * w * 0.5, q, h + 0.24), (a, q, h + 1.84), (a, q, h + 1.7)] for q in (f + 0.3, ha + D * 0.5 + 1.2)], "zinc")
    m.boite((a, f - 0.0, 1.95), (3.5, 0.06, 3.9), "ombre")
    for s in (-1, 1):                                                                # les vantaux ouverts, et le camion que l'on devine
        _sur(m, A[0], s * 2.12, 1.9, 0.72, 3.6, 0.13, 0.08, PEINT)
        for q in (0.5, 1.9, 3.3):
            _sur(m, A[0], s * 2.12, q, 0.7, 0.1, 0.16, 0.04, FER)
    _sur(m, A[0], 0.0, 4.05, 4.6, 0.34, 0.2, 0.2, METAL)
    for i in range(11):
        m.sphere(P(A[0], -2.1 + 0.42 * i, 4.05, 0.21), 0.035, METAL, 6, 4)
    for s in (-1, 1):
        m.revolution([(0.0, -0.03), (0.14, 0.0), (0.16, 0.06), (0.1, 0.18), (0.0, 0.2)], (a + s * 0.62, f - 0.06, 1.0), "lumiere_chaude", 10, "Y")
    m.revolution([(0.0, -0.05), (0.5, -0.05), (0.58, 0.0), (0.58, 0.05)], (a, f - 0.02, h + 0.95), PIERRE, 20, "Y")
    _cadran(m, (a, f - 0.03, 2.0, "X", 0.0, -1.0), 0.0, h + 0.95, 0.42)
    p.banniere(m, a - 1.95, f - 0.14, h + 0.45, 0.5, 1.0)
    p.banniere(m, a + 1.95, f - 0.14, h + 0.45, 0.5, 1.0)
    # Les ateliers, d'un mur à l'autre.
    sd = 4.6
    sx, sw = -2.55, 8.8
    sy = g + sd * 0.5
    _corps(m, sx, sy, sw, sd, 0.0, 3.6)
    S = cotes(sx, sy, sw, sd)
    for i in range(4):
        _baie(m, S[1], -3.3 + 2.2 * i, 1.6, 2.7) if i != 2 else _porte_charretiere(m, S[1], 1.1, 1.8, 2.5, METAL)
    _sheds(m, sx, sy, sw, sd, 3.6, 5, 1.6)
    _cheminee_ronde(m, -6.15, g + sd + 0.95, 12.4, 0.6, 2.4)
    # La cour : le portique et sa charge, le châssis, les roues, les tôles.
    yc = 4.7
    for q in (0.4, 6.4):
        for s in (-1, 1):
            m.barre((q, yc + s * 1.35, 0.05), (q, yc + s * 0.25, 4.3), 0.1, METAL, 5)
        m.barre((q, yc - 1.0, 1.5), (q, yc + 1.0, 1.5), 0.06, METAL, 4)
    for z in (4.1, 4.62):
        m.boite((3.4, yc, z), (6.7, 0.28, 0.1), METAL)
    for i in range(12):
        t = 0.2 + 6.4 * i / 12
        m.barre((t, yc, 4.6 if i % 2 else 4.12), (t + 0.533, yc, 4.12 if i % 2 else 4.6), 0.035, METAL, 4)
    m.boite((2.5, yc, 4.82), (0.8, 0.6, 0.3), FER, 0.03)
    for s in (-0.12, 0.12):
        m.barre((2.5 + s, yc, 4.0), (2.5 + s * 0.4, yc, 2.7), 0.015, FER, 4)
    m.boite((2.5, yc, 2.45), (1.15, 0.7, 0.62), METAL, 0.05)                              # le moteur que l'on soulève
    for i in range(4):
        m.cylindre((2.12 + 0.25 * i, yc, 2.85), 0.09, 0.22, "cuivre", 9)
    for s in (-0.42, 0.42):                                                          # le châssis
        m.boite((3.3, yc + s, 0.72), (4.0, 0.09, 0.17), PEINT)
    for q in (1.5, 2.6, 3.9, 5.1):
        m.boite((q, yc, 0.72), (0.1, 0.86, 0.13), PEINT)
    for q in (1.95, 4.7):
        m.barre((q, yc - 0.75, 0.5), (q, yc + 0.75, 0.5), 0.05, FER, 6)
        for s in (-1, 1):
            _roue(m, q, yc + s * 0.75, 0.5, 0.46, "Y", 10)
    for i in range(4):                                                               # les roues prêtes, contre le mur
        _roue(m, 6.55 - 0.16 * i, 2.35, 0.55, 0.5, "X", 10)
    for (u, v, q) in ((-2.6, 6.1, 0.1), (-1.6, 6.15, 0.0), (-2.2, 5.2, 0.05)):
        _coffre(m, u, v, q)
    _coffre(m, -2.1, 6.1, 0.05, z=0.55)
    for k in range(5):
        m.boite((-4.4, 6.1, 0.12 + 0.07 * k), (1.7, 1.1, 0.05), METAL, 0.0, 0.03 * (k % 3))


def _roue_dentee(m, q, R, mat=OR, n=12):
    """L'emblème de l'usine : une roue dentée, dressée face à la rue."""
    (x, y, z) = q
    N = 24
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        m.barre((x + R * 0.8 * math.cos(a), y, z + R * 0.8 * math.sin(a)), (x + R * 0.8 * math.cos(b), y, z + R * 0.8 * math.sin(b)), R * 0.13, mat, 5)
    for i in range(n):
        a = 2 * math.pi * i / n
        m.barre((x + R * 0.85 * math.cos(a), y, z + R * 0.85 * math.sin(a)), (x + R * 1.08 * math.cos(a), y, z + R * 1.08 * math.sin(a)), R * 0.12, mat, 4)
    for i in range(6):
        a = math.pi * i / 3
        m.barre((x, y, z), (x + R * 0.8 * math.cos(a), y, z + R * 0.8 * math.sin(a)), R * 0.08, mat, 4)
    m.cylindre((x, y, z), R * 0.2, R * 0.4, mat, 10, axe="Y")


# --- L'usine sidérurgique ---------------------------------------------------------------------------------------------

def usine_siderurgique(m, d, r):
    """La halle de coulée sur la rue, la fonte qui rougeoie derrière ses baies ; au-dessus, le haut fourneau cerclé de fer, son
    monte-charge, les tours où l'air se chauffe, la haute cheminée."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    x, W, D, h = 0.0, 9.96, 3.9, 4.4
    y = -4.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    _corps(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.28), (W, D + 0.12, 0.56), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (i, t) in enumerate((-3.3, 0.0, 3.3)):
        if i == 1:
            _sur(m, C[0], t, 1.55, 2.5, 3.1, 0.03, 0.04, "ombre")
            _sur(m, C[0], t, 0.75, 1.9, 1.0, 0.045, 0.02, "braise")
            for s in (-1, 1):
                _sur(m, C[0], t + s * 1.55, 1.5, 0.6, 2.9, 0.13, 0.08, METAL)
            _sur(m, C[0], t, 3.3, 3.6, 0.34, 0.18, 0.18, METAL)
        else:
            _baie(m, C[0], t, 2.2, 3.4)
            for q in (-0.55, 0.0, 0.55):
                _sur(m, C[0], t + q, 1.0, 0.42, 0.62, 0.055, 0.02, "braise")
        _baie(m, C[1], t, 1.9, 3.1)
    for t in (-4.78, -1.95, 1.95, 4.78):
        _sur(m, C[0], t, h * 0.5, 0.38, h, 0.13, 0.15, BRIQUE)
        _sur(m, C[0], t, h - 0.25, 0.5, 0.18, 0.19, 0.2, PIERRE)
    _corniche(m, x, y, W - 0.1, D, h + 0.06, 16, 0.18)
    ht = 1.55
    p.toit(m, x, y, W - 0.44, D, h + 0.08, ht, "zinc", 0.14, 0.12, "X")
    _pignons(m, x, y, W, D, h, ht)
    _lanterneau(m, x, y, 6.6, 0.95, h + ht - 0.02, 0.6, 0.3)
    _sur(m, C[0], 0.0, 3.85, 5.0, 0.44, 0.2, 0.06, PEINT)
    _lettres(m, C[0], 0.0, 3.85, 15, 0.19, 0.27, 0.23, OR, 0.31, 6)
    p.banniere(m, -1.95, f - 0.2, 3.85, 0.5, 1.4)
    p.banniere(m, 1.95, f - 0.2, 3.85, 0.5, 1.4)
    # Le haut fourneau : colonnes, étalages, cuve de tôle rivetée, gueulard.
    X, Y = 1.35, 1.75
    m.cylindre((X, Y, 0.3), 1.85, 0.6, PIERRE, 18)
    m.revolution([(1.1, 0.0), (1.1, 1.7), (1.62, 3.3), (1.62, 3.9), (1.02, 9.6), (1.02, 10.3), (1.25, 10.5), (1.25, 10.75), (0.55, 11.5), (0.55, 11.9), (0.0, 12.0)], (X, Y, 0.5), METAL, 20)
    for (R, z) in ((1.13, 1.0), (1.13, 1.9), (1.66, 3.85), (1.66, 4.35), (1.5, 5.6), (1.37, 6.9), (1.23, 8.2), (1.09, 9.5), (1.06, 10.4)):
        m.cylindre((X, Y, z), R, 0.13, FER, 20)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        (u, v) = (X + 1.66 * math.cos(a), Y + 1.66 * math.sin(a))
        m.barre((u, v, 0.5), (u, v, 3.9), 0.1, FER, 7)
    for i in range(20):                                                              # la ceinture de vent et ses tuyères
        (a, b) = (2 * math.pi * i / 20, 2 * math.pi * (i + 1) / 20)
        m.barre((X + 1.98 * math.cos(a), Y + 1.98 * math.sin(a), 2.75), (X + 1.98 * math.cos(b), Y + 1.98 * math.sin(b), 2.75), 0.17, METAL, 8)
        if i % 4 == 0:
            m.barre((X + 1.98 * math.cos(a), Y + 1.98 * math.sin(a), 2.7), (X + 1.12 * math.cos(a), Y + 1.12 * math.sin(a), 1.55), 0.07, "cuivre", 6)
    m.boite((X, Y - 1.05, 1.0), (0.6, 0.3, 0.75), "braise")                                   # le trou de coulée, vers la halle
    m.cylindre((X, Y, 10.72), 1.95, 0.1, METAL, 18)                                    # la plate-forme du gueulard
    for i in range(16):
        (a, b) = (2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16)
        (A, B) = ((X + 1.9 * math.cos(a), Y + 1.9 * math.sin(a)), (X + 1.9 * math.cos(b), Y + 1.9 * math.sin(b)))
        m.barre((*A, 10.75), (*A, 11.65), 0.025, FER, 4)
        for z in (11.2, 11.65):
            m.barre((*A, z), (*B, z), 0.022, FER, 4)
    for s in (-1, 1):
        m.barre((X + s * 0.75, Y, 10.75), (X + s * 0.75, Y, 13.4), 0.06, FER, 5)
    m.barre((X - 0.85, Y, 13.4), (X + 0.85, Y, 13.4), 0.07, FER, 5)
    m.cylindre((X, Y, 13.4), 0.3, 0.1, FER, 12, axe="X")
    _drapeau(m, X + 0.75, Y, 13.35, 1.4, 0.85)
    # Le monte-charge, du fond de la cour au gueulard.
    for s in (-0.32, 0.32):
        m.barre((-3.9, 4.45 + s, 0.2), (X - 0.9, Y + 0.6 + s, 11.0), 0.07, FER, 5)
        m.barre((-3.9, 4.45 + s, -0.0), (X - 1.0, Y + 0.6 + s, 10.0), 0.05, FER, 4)
    for i in range(16):
        t = (i + 0.3) / 16
        q = lambda u, s, e: (-3.9 + (X + 3.0) * u, 4.45 + (Y - 3.85) * u + s, 0.2 + 10.8 * u - e)
        m.barre(q(t, -0.32, 0), q(t, 0.32, 0), 0.035, FER, 4)
        for s in (-0.32, 0.32):
            m.barre(q(t, s, 0), q(min(1.0, t + 0.05), s, 0.62 * (0.32 + 0.68 * t)), 0.025, FER, 4)
    q = (-3.9 + (X + 3.0) * 0.42, 4.45 + (Y - 3.85) * 0.42, 0.2 + 10.8 * 0.42 + 0.42)
    m.boite(q, (0.85, 0.56, 0.6), METAL, 0.03)
    for i in range(7):
        p.rocher(m, r, (q[0] + r.uniform(-0.3, 0.3), q[1] + r.uniform(-0.18, 0.18), q[2] + 0.32), 0.15, "minerai_fer" if i % 2 else "charbon", detail=False)
    # Les tours à vent, où l'air se chauffe ; la conduite des gaz ; le dépoussiéreur ; la cheminée.
    for (u, v) in ((-2.05, 0.55), (-3.9, 1.0)):
        m.revolution([(0.86, 0.0), (0.86, 7.4), (0.72, 7.95), (0.4, 8.3), (0.0, 8.42)], (u, v, 0.1), METAL, 16)
        for z in (0.2, 1.6, 3.0, 4.4, 5.8, 7.2):
            m.cylindre((u, v, z), 0.89, 0.09, FER, 16)
        m.cylindre((u, v - 0.86, 1.0), 0.24, 0.14, FER, 10, axe="Y")
    _tuyau(m, [(-2.05, 0.55, 2.75), (-0.62, Y - 0.35, 2.75)], 0.17)
    _tuyau(m, [(-3.9, 1.0, 5.2), (-2.05, 0.55, 5.2)], 0.17)
    _tuyau(m, [(X + 0.35, Y, 11.9), (X + 0.75, Y + 0.3, 12.8), (3.85, 3.6, 12.2), (3.85, 3.6, 5.2)], 0.3)
    m.revolution([(0.12, 0.0), (0.14, 0.7), (0.82, 1.9), (0.82, 4.0), (0.35, 4.8)], (3.85, 3.6, 0.5), METAL, 14)
    for i in range(4):
        a = math.pi * (0.25 + 0.5 * i)
        m.barre((3.85 + 0.8 * math.cos(a), 3.6 + 0.8 * math.sin(a), 0.05), (3.85 + 0.8 * math.cos(a), 3.6 + 0.8 * math.sin(a), 2.8), 0.06, FER, 5)
    _cheminee_ronde(m, 4.25, 0.05, 16.6, 0.52, 2.2)
    # Le minerai, le charbon, les lingots encore rouges.
    _tas(m, r, -4.0, 3.35, 0.7, 0.8, "minerai_fer", 16)
    _tas(m, r, -2.2, 3.9, 0.75, 0.8, "charbon", 16)
    for k in range(3):
        for i in range(4 - k):
            _gueuse(m, 0.6, 4.55 - 0.26 * i - 0.13 * k, 0.14 + 0.15 * k, 1.3, 0.0, "braise" if k == 2 else FER)


# --- La gare ----------------------------------------------------------------------------------------------------------

def _verriere(m, x0, x1, y0, y1, z, ht, n=10, travees=5):
    """Halle de fer et de verre en berceau, ouverte aux deux bouts : le train y entre."""
    (yc, R) = ((y0 + y1) * 0.5, (y1 - y0) * 0.5)
    g = lambda i: (yc - R * math.cos(math.pi * i / n), z + ht * math.sin(math.pi * i / n))
    L = (x1 - x0) / travees
    for i in range(n):
        (a, b) = (g(i), g(i + 1))
        mat = "zinc" if i in (0, n - 1) or i in (n // 2 - 1, n // 2) else "vitre"
        for s in (1, -1):
            N = ((a[1] - b[1]) * s, (b[0] - a[0]) * s)
            m.face([(x0, a[0], a[1] + 0.02 * s), (x1, a[0], a[1] + 0.02 * s), (x1, b[0], b[1] + 0.02 * s), (x0, b[0], b[1] + 0.02 * s)], mat, (0, N[0], N[1]))
        m.barre((x0, *a), (x1, *a), 0.05, FER, 4)
    m.barre((x0, *g(n)), (x1, *g(n)), 0.05, FER, 4)
    for k in range(travees + 1):                                                     # les fermes, en arc double
        q = x0 + L * k
        for i in range(n):
            (a, b) = (g(i), g(i + 1))
            m.barre((q, *a), (q, *b), 0.085, FER, 5)
            c = lambda w: (yc + (w[0] - yc) * 0.88, z + (w[1] - z) * 0.84 - 0.1)
            m.barre((q, *c(a)), (q, *c(b)), 0.045, FER, 4)
            m.barre((q, *a), (q, *c(b if i % 2 else a)), 0.028, FER, 4)
    for q in (x0 - 0.02, x1 + 0.02):                                                 # les pignons vitrés, au-dessus du passage
        s = -1 if q < (x0 + x1) * 0.5 else 1
        h = [(yc + (w[0] - yc) * 0.86, z + (w[1] - z) * 0.82) for w in (g(i) for i in range(n + 1))]
        for i in range(1, n - 1):
            (a, b) = (g(i), g(i + 1))
            if min(h[i][1], h[i + 1][1]) > z + ht * 0.45:
                m.face([(q, a[0], z + ht * 0.45), (q, b[0], z + ht * 0.45), (q, *b), (q, *a)], "vitre", (s, 0, 0))
                m.barre((q, a[0], z + ht * 0.45), (q, *a), 0.035, FER, 4)
        l = R * math.sqrt(1 - 0.45 ** 2)
        m.barre((q, yc - l, z + ht * 0.45), (q, yc + l, z + ht * 0.45), 0.07, FER, 5)


def _pilier(m, x, y, z0, z1):
    """Colonne de fonte et ses consoles."""
    m.revolution([(0.22, 0.0), (0.22, 0.2), (0.12, 0.34), (0.1, 0.9), (0.13, 0.98), (0.09, 1.06), (0.08, z1 - z0 - 0.3), (0.17, z1 - z0 - 0.06), (0.17, z1 - z0)], (x, y, z0), FER, 9)
    for s in (-1, 1):
        m.barre((x, y, z1 - 0.95), (x + s * 0.75, y, z1 - 0.06), 0.035, FER, 4)


def gare(m, d, r):
    """La gare de voyageurs : le pavillon et sa grande verrière en éventail, l'horloge, les deux ailes ; derrière, le quai et la
    halle de fer et de verre, au-dessus de la voie."""
    p.sol(m, r, 8.95, 8.95, "sol", irreg=0.02)
    _dallage(m, r, 8.6, 4.0, 1.4)
    f = -8.86
    # Les ailes.
    D, h = 4.7, 4.9
    y = f + D * 0.5 + 0.35
    for s in (-1, 1):
        x, W = s * 6.05, 5.86
        _corps(m, x, y, W, D, 0.0, h)
        m.boite((x, y, 0.25), (W, D + 0.12, 0.5), PIERRE, 0.03)
        C = cotes(x, y, W, D)
        for (i, t) in enumerate((-1.95, 0.0, 1.95)):
            for (k, c) in enumerate((C[0], C[1])):
                if (k == 0 and i == 1) or (k == 1 and i != 1):
                    _porte(m, c, t, 1.15, 2.4, mat=PEINT, marches=1)
                else:
                    _haute_baie(m, c, t, 1.35, 3.55, 0.95, 3, False)
            _sur(m, C[0], t, 4.15, 1.5, 0.12, 0.09, 0.1, PIERRE)
        for t in (-2.82, -0.98, 0.98, 2.82):
            _sur(m, C[0], t, h * 0.5, 0.3, h, 0.09, 0.11, PIERRE)
        _corniche(m, x, y, W - 0.06, D, h + 0.08, 12, 0.22)
        for t in range(9):                                                           # la balustrade
            m.boite((x - W * 0.5 + 0.25 + (W - 0.5) * t / 8, y - D * 0.5 + 0.12, h + 0.48), (0.16, 0.16, 0.6), PIERRE, 0.02)
        m.boite((x, y - D * 0.5 + 0.12, h + 0.82), (W, 0.3, 0.12), PIERRE, 0.02)
        p.toit(m, x, y + 0.1, W - 0.3, D - 0.5, h + 0.14, 1.5, "zinc", 0.1, 0.1, "X", 1.2)
        _souche(m, x + s * 1.9, y + 0.9, h + 0.5, h + 2.5, 1.1, 3, 0.5)
        _marquise(m, x, f + 0.36, 3.75, W - 0.5, 0.36)
        p.banniere(m, x - s * 2.35, f + 0.2, 4.75, 0.55, 1.5)
    # Le pavillon.
    W, D, h = 6.5, 5.9, 8.4
    y = f + D * 0.5
    g = y + D * 0.5
    _corps(m, 0, y, W, D, 0.0, h)
    m.boite((0, y, 0.25), (W + 0.1, D + 0.14, 0.5), PIERRE, 0.03)
    for (k, c) in enumerate(cotes(0, y, W, D)[:2]):
        for t in (-1, 1):
            for q in range(14):                                                      # les chaînes d'angle
                _sur(m, c, t * (W * 0.5 - (0.32 if q % 2 else 0.24)), 0.8 + 0.55 * q, 0.64 if q % 2 else 0.48, 0.44, 0.08, 0.1, PIERRE)
        for (i, t) in enumerate((-1.55, 0.0, 1.55)):
            _porte(m, c, t, 1.1, 2.35, mat="bois_sombre", marches=1)
        _cordon(m, 0, y, W, D, 3.55, 0.12, 0.24)
        # L'éventail de verre.
        zi, R = 4.15, 2.25
        n = 16
        A = [(R * math.cos(math.pi * i / n), zi + R * math.sin(math.pi * i / n)) for i in range(n + 1)]
        m.face([P(c, a, b, 0.02) for (a, b) in A], "ombre", (c[4], c[5], 0))
        for i in range(n):
            (a, b) = (A[i], A[i + 1])
            m.face([P(c, 0, zi, 0.05), P(c, *a, 0.05), P(c, *b, 0.05)], "vitre_fenetre" if i % 2 else "vitre", (c[4], c[5], 0))
            m.barre(P(c, *a, 0.08), P(c, *b, 0.08), 0.2, PIERRE, 5)
            if i % 2 == 0:
                m.barre(P(c, 0, zi, 0.08), P(c, *a, 0.08), 0.035, FER, 4)
        for q in (0.4, 0.72):
            for i in range(n):
                m.barre(P(c, A[i][0] * q, zi + (A[i][1] - zi) * q, 0.08), P(c, A[i + 1][0] * q, zi + (A[i + 1][1] - zi) * q, 0.08), 0.028, FER, 4)
        _sur(m, c, 0, zi - 0.08, 2 * R + 0.5, 0.2, 0.2, 0.2, PIERRE)
        _sur(m, c, 0, zi + R + 0.12, 0.44, 0.66, 0.26, 0.26, PIERRE)
        # Le fronton rond et l'horloge.
        _corniche(m, 0, y, W, D, h + 0.08, 14, 0.28) if k == 0 else None
        F = [(2.3 * math.cos(math.pi * i / 12), h + 0.2 + 1.9 * math.sin(math.pi * i / 12)) for i in range(13)]
        m.loft([[P(c, a, b, e) for (a, b) in F] for e in (-0.35, 0.1)], PIERRE)
        for (a, b) in zip(F[:-1], F[1:]):
            m.barre(P(c, *a, 0.06), P(c, *b, 0.06), 0.13, PIERRE, 5)
        _cadran(m, (c[0], c[1] + c[5] * 0.12, 2.0, "X", c[4], c[5]), 0.0, h + 1.12, 0.72)
    _sur(m, cotes(0, y, W, D)[0], 0.0, 3.05, 5.6, 0.46, 0.18, 0.06, PEINT)
    _lettres(m, cotes(0, y, W, D)[0], 0.0, 3.05, 15, 0.2, 0.28, 0.21, OR, 0.33, 4)
    zt = _comble(m, 0, y, W, D, h + 0.16, 2.0, 0.6, "zinc", 0.9)
    _crete(m, (-W * 0.5 + 0.5, y), (W * 0.5 - 0.5, y), zt + 0.62, 0.4)
    _drapeau(m, 0.0, y, zt + 0.6, 1.9, 1.1)
    _marquise(m, 0.0, f + 0.0, 2.95, 5.6, 0.1)
    for s in (-1, 1):
        _lampe_a_arc(m, cotes(0, y, W, D)[0], s * 2.75, 2.35, 0.5)
    # Le quai, la halle, ce que l'on y attend.
    m.boite((0, 0.62, 0.32), (17.8, 7.4, 0.56), PIERRE, 0.03)
    m.boite((0, 4.22, 0.63), (17.8, 0.42, 0.08), BLANC, 0.01)
    x0, x1 = -7.6, 7.6
    _verriere(m, x0, x1, -2.5, 8.55, 5.0, 3.6)
    for k in range(6):
        q = x0 + (x1 - x0) * k / 5
        _pilier(m, q, -2.45, 0.6, 5.0)
        _pilier(m, q, 8.5, 0.05, 5.0)
        if k in (1, 4):
            _pendule(m, q, 1.6)
        elif k in (2, 3):
            _reverbere(m, q, 3.4, 3.2)
    m.boite((0, 8.72, 0.65), (17.8, 0.3, 1.3), BRIQUE)
    m.boite((0, 8.72, 1.34), (17.8, 0.42, 0.12), PIERRE)
    for q in (-5.4, -2.2, 2.2, 5.4):                                                 # les bancs
        m.boite((q, -1.1, 1.05), (1.9, 0.44, 0.07), "bois_taille", 0.01)
        m.boite((q, -1.36, 1.42), (1.9, 0.05, 0.4), "bois_taille", 0.01)
        for s in (-0.75, 0.75):
            m.boite((q + s, -1.1, 0.82), (0.06, 0.4, 0.44), FER)
    for (a, b, q) in ((6.7, 2.6, 0.2), (7.4, 2.9, 0.0), (-6.9, 2.7, -0.1)):                      # les malles, le chariot à bagages
        _coffre(m, a, b, q, z=0.6)
    _coffre(m, 6.9, 2.7, 0.1, l=0.6, z=1.1)
    m.boite((-3.4, 2.7, 1.0), (1.7, 0.85, 0.08), "bois_taille")
    for s in (-0.55, 0.55):
        for e in (-0.42, 0.42):
            m.cylindre((-3.4 + s, 2.7 + e, 0.78), 0.18, 0.05, FER, 10, axe="Y")
    _ballot(m, -3.7, 2.7, 1.04, 0.6, "lin")
    _coffre(m, -3.05, 2.7, 0.1, l=0.6, z=1.04)
    m.revolution([(0.3, 0.0), (0.26, 0.3), (0.16, 0.4), (0.14, 2.9), (0.2, 3.0), (0.2, 3.3), (0.0, 3.45)], (8.35, 4.1, 0.55), PEINT, 10)   # la grue à eau
    m.barre((8.35, 4.1, 3.65), (8.35, 5.6, 3.65), 0.12, PEINT, 8)
    m.barre((8.35, 5.55, 3.65), (8.35, 5.6, 2.9), 0.13, "labour", 8)


def _pendule(m, x, y):
    """L'horloge du quai, à deux faces, sur son pied."""
    m.revolution([(0.2, 0.0), (0.2, 0.12), (0.09, 0.3), (0.06, 2.3), (0.1, 2.4)], (x, y, 0.6), FER, 8)
    m.cylindre((x, y, 3.4), 0.4, 0.2, FER, 16, axe="X")
    for s in (-1, 1):
        _cadran(m, (x + s * 0.1, y, 1.0, "Y", float(s), 0.0), 0.0, 3.4, 0.33)


# --- Le centre de transmissions ------------------------------------------------------------------------------------------

def transmissions(m, d, r):
    """La poste et le télégraphe : guichets au rez-de-chaussée, les appareils à l'étage, et sur le toit le mât de fer d'où
    partent les fils."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    x, W, D, h1, h2 = 0.0, 9.96, 6.1, 3.6, 3.1
    y = -4.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for k in range(6):
        _sur(m, C[0], 0.0, 0.62 + 0.52 * k, W, 0.022, 0.02, 0.03, "ombre")
    m.boite((x, y, 0.25), (W, D + 0.14, 0.5), PIERRE, 0.03)
    for t in (-3.6, 3.6):
        _haute_baie(m, C[0], t, 1.75, 3.1, 0.95, 3, False)
    for t in (-1.55, 1.55):
        _haute_baie(m, C[0], t, 1.15, 2.95, 0.95, 2, False)
    _porte(m, C[0], 0.0, 1.35, 2.35, mat=PEINT, marches=2)
    for i in range(4):
        p.fen(m, C[1], -3.5 + 2.33 * i, 0.95, 1.0, 1.7, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=3 * i + 4, appui=PIERRE)
    _corps(m, x, y, W, D, h1, h2)
    _cordon(m, x, y, W - 0.02, D, h1 + 0.04, 0.12, 0.24)
    for i in range(5):
        t = -3.9 + 1.95 * i
        _fenetre(m, C[0], t, h1 + 0.6, 1.0, 1.75, 3 * i + 1, True)
        p.fen(m, C[1], t * 0.9, h1 + 0.65, 0.85, 1.5, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=2 * i + 8, appui=PIERRE)
    for t in (-4.8, -2.92, -0.98, 0.98, 2.92, 4.8):
        _sur(m, C[0], t, h1 + h2 * 0.5, 0.26, h2, 0.06, 0.08, PIERRE)
    z = h1 + h2
    _corniche(m, x, y, W - 0.1, D, z + 0.06, None, 0.26)
    zt = _comble(m, x, y, W, D, z + 0.14, 1.9, 0.5)
    for (i, t) in enumerate((-3.75, 3.75)):
        _mansarde(m, t, f + 0.1, z + 0.2, 0.75, 1.1, 5 * i + 3, True)
    # Le fronton du milieu : le cadran, les deux globes de lumière, le nom.
    m.boite((x, f + 0.5, z + 1.15), (3.3, 1.0, 2.1), PIERRE, 0.03)
    m.loft([[(x + 1.75 * math.cos(math.pi * i / 10), q, z + 2.2 + 0.8 * math.sin(math.pi * i / 10)) for i in range(11)] for q in (f - 0.1, f + 1.1)], PIERRE)
    F = (x, f, 3.3, "X", 0.0, -1.0)
    _cadran(m, F, 0.0, z + 1.35, 0.68)
    for s in (-1, 1):
        _sur(m, F, s * 1.35, z + 1.2, 0.3, 1.9, 0.08, 0.1, PIERRE)
        _lampe_a_arc(m, C[0], s * 0.98, 2.6, 0.6)
        p.banniere(m, s * 2.6, f - 0.14, z - 0.15, 0.5, 1.4)
    _sur(m, C[0], 0.0, h1 - 0.32, 5.4, 0.42, 0.12, 0.06, PEINT)
    _lettres(m, C[0], 0.0, h1 - 0.32, 17, 0.18, 0.26, 0.15, OR, 0.3, 5)
    for s in (-2.6, 2.6):                                                            # les boîtes aux lettres
        _sur(m, C[0], s, 1.35, 0.42, 0.62, 0.2, 0.2, PEINT)
        _sur(m, C[0], s, 1.7, 0.48, 0.08, 0.24, 0.24, OR)
        _sur(m, C[0], s, 1.5, 0.28, 0.045, 0.21, 0.02, "ombre")
    # Le mât, ses traverses, les fils qui descendent sur les potelets de la façade et de la cour.
    zm = zt + 0.35
    m.boite((x, y, zm + 0.1), (1.9, 1.9, 0.3), PIERRE, 0.02)
    _pylone(m, x, y, zm + 0.2, 13.1, 0.62, 0.14, 6, 0.05)
    for (q, l) in ((10.9, 3.2), (11.7, 2.7), (12.5, 2.2)):
        _isolateurs(m, x, y, q, l, 4)
    m.barre((x, y, 13.0), (x, y, 13.7), 0.025, FER, 5, 0.008)
    for s in (-1, 1):
        q = x + s * 4.35
        m.barre((q, f + 0.9, zt - 0.4), (q, f + 0.9, zt + 1.7), 0.05, FER, 5)
        _isolateurs(m, q, f + 0.9, zt + 1.1, 0.9, 2)
        _isolateurs(m, q, f + 0.9, zt + 1.5, 0.7, 2)
        for (a, b) in ((0.35, 1.5), (0.18, 1.1)):
            m.barre((x + s * a * 3.2, y, 11.1 + (b - 1.1)), (q - s * a * 0.6, f + 0.9, zt + b + 0.2), 0.011, FER, 4)
        _souche(m, x + s * 4.66, y + 1.0, zt - 0.3, zt + 1.4, 1.9, 5)
    # La cour : poteaux, bobines de fil, la voiture des postes.
    for i in range(5):
        m.barre((-4.7, 4.55 - 0.24 * (i % 3), 0.18 + 0.22 * (i // 3)), (-0.6, 4.55 - 0.24 * (i % 3), 0.18 + 0.22 * (i // 3)), 0.11, "bois_brut", 7, 0.08)
    for (a, b) in ((-4.0, 2.35), (-3.0, 2.3)):
        for s in (-0.26, 0.26):
            m.cylindre((a, b + s, 0.5), 0.44, 0.06, "bois_taille", 14, axe="Y")
        m.cylindre((a, b, 0.5), 0.3, 0.48, "cuivre", 14, axe="Y")
    a, b = 2.5, 3.1
    m.boite((a, b, 1.15), (2.0, 1.15, 1.15), PEINT, 0.04)
    m.boite((a, b, 1.78), (2.2, 1.35, 0.1), "bois_sombre", 0.03)
    _lettres(m, cotes(a, b, 2.0, 1.15)[0], 0.0, 1.3, 6, 0.16, 0.2, 0.03, OR, 0.24, 7)
    for q in (-0.65, 0.65):
        for s in (-0.72, 0.72):
            _roue(m, a + q, b + s, 0.46, 0.42, "Y", 8)
    m.barre((a + 1.0, b, 0.6), (a + 2.15, b, 0.3), 0.045, "bois_taille", 5)


# --- L'hôpital ----------------------------------------------------------------------------------------------------------

def hopital(m, d, r):
    """Le pavillon d'entrée et sa croix verte, les salles de malades aux grandes fenêtres, deux ailes sur un jardin où l'on se
    promène sous une galerie de verre."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.4)
    f = -6.88
    D, h = 4.9, 3.35
    z = 2 * h
    y = f + D * 0.5 + 0.3
    for s in (-1, 1):                                                                # les salles, sur la rue
        x, W = s * 4.6, 4.76
        _corps(m, x, y, W, D, 0.0, z)
        m.boite((x, y, 0.3), (W, D + 0.1, 0.6), PIERRE, 0.03)
        C = cotes(x, y, W, D)
        for e in range(2):
            for (i, t) in enumerate((-1.5, 0.0, 1.5)):
                _fenetre(m, C[0], t, 0.95 + h * e, 1.02, 1.85, 3 * i + 5 * e + 2 + s, e == 0)
                if e or abs(t) > 1:
                    p.fen(m, C[1], t * 0.6 - s * 1.0, 0.95 + h * e, 0.85, 1.7, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=2 * i + 3 * e, appui=PIERRE) if t * s < 0.5 else None
        _cordon(m, x, y, W - 0.02, D, h, 0.08, 0.2)
        for t in (-2.24, -0.75, 0.75, 2.24):
            _sur(m, C[0], t, z * 0.5, 0.26, z, 0.05, 0.07, PIERRE)
        _corniche(m, x, y, W - 0.06, D, z + 0.06, 9, 0.2)
        # L'aile, vers le jardin.
        ax, aw, ad = s * 5.15, 3.6, 13.76 - D - 0.3
        ay = y + D * 0.5 + ad * 0.5
        _corps(m, ax, ay, aw, ad, 0.0, z - 0.6)
        A = cotes(ax, ay, aw, ad)
        q = A[2] if s > 0 else A[3]
        for e in range(2):
            for i in range(4):
                _fenetre(m, q, -3.1 + 2.05 * i, 0.95 + (h - 0.25) * e, 1.0, 1.75, 2 * i + 7 * e + s)
            _fenetre(m, A[1], 0.0, 0.95 + (h - 0.25) * e, 1.3, 1.75, 4 + 6 * e)
        _cordon(m, ax, ay, aw, ad, h - 0.2, 0.05, 0.16)
        _cordon(m, ax, ay, aw, ad, z - 0.55, 0.1, 0.16)
        p.toit(m, ax, ay, aw, ad, z - 0.48, 1.5, "ardoise", 0.14, 0.12, "Y", 1.3)
        p.toit(m, x, y, W - 0.1, D, z + 0.1, 1.9, "ardoise", 0.12, 0.12, "X")
        for (i, t) in enumerate((-1.3, 0.9)):
            _mansarde(m, x + t, f + 0.62, z + 0.18, 0.62, 0.85, 7 * i + 2, True, prof=1.3)
        _souche(m, x + s * 1.5, y + 0.7, z + 0.6, z + 2.9, 1.1, 3, 0.5)
        for t in (0.2, 3.4):
            m.revolution([(0.2, 0.0), (0.18, 0.5), (0.34, 0.56), (0.05, 0.86), (0.0, 1.0)], (ax, ay + t - 1.4, z + 0.85), "zinc", 9)
    # Le pavillon d'entrée, en avant, plus haut : portail, croix, fronton, campanile.
    W, D2 = 4.5, 5.6
    y2 = f + D2 * 0.5
    zc = z + 1.5
    _corps(m, 0, y2, W, D2, 0.0, zc, PIERRE)
    m.boite((0, y2, 0.3), (W + 0.08, D2 + 0.1, 0.6), PIERRE, 0.03)
    C = cotes(0, y2, W, D2)
    _porte(m, C[0], 0.0, 1.7, 2.5, mat=BLANC, marches=3)
    for s in (-1, 1):
        _colonne(m, s * 1.32, f - 0.0, 0.1, 3.1, 0.15)
        _fenetre(m, C[0], s * 1.35, h + 0.85, 0.7, 1.7, 5 + s)
        _lampe_a_arc(m, C[0], s * 1.95, 2.5, 0.35)
    m.boite((0, f + 0.02, 3.3), (3.5, 0.6, 0.26), PIERRE, 0.03)
    _fenetre(m, C[0], 0.0, h + 0.75, 1.15, 1.9, 9, True)
    _cordon(m, 0, y2, W, D2, h + 0.1, 0.1, 0.2)
    _corniche(m, 0, y2, W, D2, zc + 0.05, 9, 0.24)
    A = (0.0, f, 4.6, "X", 0.0, -1.0)
    m.loft([[P(A, -2.45, zc + 0.12, e), P(A, 2.45, zc + 0.12, e), P(A, 0.0, zc + 1.7, e)] for e in (-0.4, 0.05)], PIERRE)
    for s in (-1, 1):
        m.barre(P(A, s * 2.5, zc + 0.16, 0.0), P(A, 0.0, zc + 1.78, 0.0), 0.13, PIERRE, 5)
    m.revolution([(0.0, -0.05), (0.42, -0.05), (0.48, 0.0), (0.48, 0.08)], (0, f - 0.06, zc + 0.72), BLANC, 20, "Y")
    _croix(m, A, 0.0, zc + 0.72, 0.6, 0.16, False)
    _sur(m, C[0], 0.0, z + 0.95, 1.55, 1.1, 0.1, 0.06, BLANC)
    _croix(m, C[0], 0.0, z + 0.95, 0.85, 0.13, False)
    p.toit(m, 0, y2, W, D2, zc + 0.12, 1.6, "ardoise", 0.1, 0.12, "Y")
    q = (0.0, y2 + 0.5)                                                              # le campanile
    m.boite((*q, zc + 1.75), (1.4, 1.4, 1.1), PIERRE, 0.02)
    for (a, b) in ((-0.55, -0.55), (0.55, -0.55), (0.55, 0.55), (-0.55, 0.55)):
        m.boite((q[0] + a, q[1] + b, zc + 2.9), (0.2, 0.2, 1.3), PIERRE)
    m.revolution([(0.32, 0.0), (0.3, 0.08), (0.2, 0.3), (0.13, 0.44), (0.0, 0.48)], (*q, zc + 2.7), OR, 12)
    m.boite((*q, zc + 3.6), (1.6, 1.6, 0.16), PIERRE, 0.02)
    m.revolution([(0.92, 0.0), (0.86, 0.3), (0.55, 0.75), (0.16, 1.05), (0.1, 1.4), (0.0, 1.45)], (*q, zc + 3.66), "zinc", 8)
    _drapeau(m, *q, zc + 5.0, 1.2, 0.8)
    for s in (-1, 1):
        p.banniere(m, s * 2.02, f - 0.1, z + 1.1, 0.4, 1.5)
    # Le jardin : la galerie de verre, le gazon, les buis, les bancs, la fontaine.
    gy = y + D * 0.5
    m.boite((0, gy + 0.55, 2.95), (6.7, 1.3, 0.08), "vitre")
    for i in range(6):
        q = -3.2 + 1.28 * i
        m.barre((q, gy + 1.15, 0.05), (q, gy + 1.15, 2.95), 0.05, BLANC, 6)
        m.barre((q, gy, 3.05), (q, gy + 1.2, 2.98), 0.03, BLANC, 4)
    m.barre((-3.3, gy + 1.15, 2.95), (3.3, gy + 1.15, 2.95), 0.05, BLANC, 5)
    for s in (-1, 1):
        m.boite((s * 1.75, 3.6, 0.1), (2.3, 5.2, 0.1), "herbe")
        for (a, b) in ((2.7, 1.2), (2.7, 6.0), (0.8, 1.2), (0.8, 6.0)):
            _buis(m, r, s * a, b)
        commun.arbre(m, s * 1.8, 4.9, 4.4, False, True)
        m.boite((s * 0.95, 3.4, 0.5), (0.42, 1.6, 0.07), BLANC, 0.01)
        for e in (-0.6, 0.6):
            m.boite((s * 0.95, 3.4 + e, 0.28), (0.36, 0.06, 0.4), FER)
    m.revolution([(0.62, 0.0), (0.66, 0.3), (0.56, 0.34), (0.5, 0.2), (0.12, 0.2), (0.1, 0.8), (0.36, 0.95), (0.3, 0.98), (0.06, 0.94), (0.0, 1.25)], (0, 5.0, 0.05), PIERRE, 14)
    m.cylindre((0, 5.0, 0.32), 0.5, 0.02, "eau", 14)
    _grille(m, (-3.3, 6.85), (3.3, 6.85), 1.6)


# --- L'école ------------------------------------------------------------------------------------------------------------

def _tilleul(m, x, y):
    _arbre(m, x, y, 4.6)


def ecole(m, d, r):
    """L'école communale : le logement du maître au milieu, l'horloge et la cloche ; de chaque côté une classe, l'une pour les
    garçons, l'autre pour les filles ; derrière, la cour, ses arbres, le préau."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 3.2, 1.4)
    p.sol(m, r, 6.7, 4.6, "terre_battue", 0.09, 0.0, 2.2, irreg=0.01, herbe=False)
    f = -6.88
    D, h = 5.0, 4.3
    y = f + D * 0.5 + 0.35
    for s in (-1, 1):                                                                # les classes
        x, W = s * 4.62, 4.72
        _corps(m, x, y, W, D, 0.0, h)
        m.boite((x, y, 0.4), (W, D + 0.1, 0.8), PIERRE, 0.03)
        C = cotes(x, y, W, D)
        for (i, t) in enumerate((-1.45, 0.0, 1.45)):
            for c in (C[0], C[1]):
                if c is C[1] and i == 1:
                    _porte(m, c, 0.0, 1.0, 2.2, mat=PEINT, marches=2)
                    continue
                p.fen(m, c, t, 1.15, 1.0, 2.3, BLANC, ep=0.08, bord=0.08, croix=(1, 3), piece=5 * i + 3 + s, appui=PIERRE)
                _sur(m, c, t, 3.72, 1.4, 0.28, 0.08, 0.1, PIERRE)
                _sur(m, c, t, 3.76, 0.24, 0.42, 0.12, 0.13, PIERRE)
        _sur(m, C[0], 0.0, 4.08, 3.0, 0.3, 0.1, 0.06, PIERRE)
        _lettres(m, C[0], 0.0, 4.08, 7, 0.16, 0.2, 0.13, PEINT, 0.27, 8)
        _corniche(m, x, y, W - 0.06, D, h + 0.1, 10, 0.18)
        p.toit(m, x, y, W - 0.12, D, h + 0.14, 2.0, "tuile_ocre", 0.16, 0.12, "X")
        k = x + s * W * 0.5
        m.loft([[(k - s * a, yy, zz) for (yy, zz) in ((y - D * 0.5, h), (y + D * 0.5, h), (y, h + 2.2))] for a in (0.0, 0.22)], BRIQUE)
        _souche(m, x + s * 1.9, y + 0.8, h + 0.8, h + 3.1, 0.8, 2, 0.5)
        for t in (-0.9, 0.9):
            m.revolution([(0.2, 0.0), (0.18, 0.4), (0.32, 0.46), (0.05, 0.72), (0.0, 0.86)], (x + t, y, h + 2.1), "zinc", 8)
    # Le pavillon du milieu.
    W, D2 = 4.56, 5.7
    y2 = f + D2 * 0.5
    z = 7.3
    _corps(m, 0, y2, W, D2, 0.0, z)
    m.boite((0, y2, 0.4), (W + 0.06, D2 + 0.1, 0.8), PIERRE, 0.03)
    C = cotes(0, y2, W, D2)
    for t in (-2.06, 2.06):
        for q in range(12):
            _sur(m, C[0], t, 1.0 + 0.55 * q, 0.5 if q % 2 else 0.36, 0.44, 0.07, 0.09, PIERRE)
    _porte(m, C[0], 0.0, 1.35, 2.45, mat=PEINT, marches=3)
    for s in (-1, 1):
        _fenetre(m, C[0], s * 1.35, 1.25, 0.62, 1.55, 6 + s)
        _fenetre(m, C[0], s * 1.2, 4.75, 0.95, 1.65, 9 + s, True)
        p.fen(m, C[1], s * 1.2, 4.75, 0.9, 1.5, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=3 + s, appui=PIERRE)
        _lanterne(m, C[0], s * 0.98, 2.9, 0.55)
    _porte(m, C[1], 0.0, 1.1, 2.2, mat=PEINT, marches=2)
    _cordon(m, 0, y2, W, D2, 4.2, 0.09, 0.22)
    _sur(m, C[0], 0.0, 3.82, 3.6, 0.42, 0.12, 0.06, PIERRE)
    _lettres(m, C[0], 0.0, 3.82, 11, 0.18, 0.26, 0.15, PEINT, 0.29, 5)
    _corniche(m, 0, y2, W, D2, z + 0.06, 9, 0.24)
    zt = _comble(m, 0, y2, W, D2, z + 0.12, 1.5, 0.6, "ardoise", 0.9)
    m.boite((0, f + 0.45, z + 0.95), (1.7, 0.9, 1.6), PIERRE, 0.03)                         # l'horloge
    m.loft([[(0.98 * math.cos(math.pi * i / 10), q, z + 1.75 + 0.55 * math.sin(math.pi * i / 10)) for i in range(11)] for q in (f - 0.08, f + 0.95)], "zinc")
    _cadran(m, (0, f, 1.7, "X", 0.0, -1.0), 0.0, z + 1.0, 0.56)
    q = (0.0, y2)                                                                    # la cloche, dans son clocheton
    m.boite((*q, zt + 0.65), (1.05, 1.05, 0.5), PIERRE, 0.02)
    for (a, b) in ((-0.4, -0.4), (0.4, -0.4), (0.4, 0.4), (-0.4, 0.4)):
        m.boite((q[0] + a, q[1] + b, zt + 1.35), (0.13, 0.13, 1.0), BLANC)
    m.revolution([(0.27, 0.0), (0.25, 0.07), (0.16, 0.26), (0.1, 0.38), (0.0, 0.4)], (*q, zt + 1.15), OR, 12)
    m.revolution([(0.82, 0.0), (0.8, 0.06), (0.4, 0.55), (0.08, 0.95), (0.0, 1.25)], (*q, zt + 1.85), "ardoise", 8)
    p.banniere(m, -0.98 - 1.08, f - 0.14, 7.0, 0.36, 1.2)
    p.banniere(m, 2.06, f - 0.14, 7.0, 0.36, 1.2)
    for s in (-1, 1):
        m.barre((s * 0.4, f + 0.1, 4.35), (s * 0.7, f - 0.75, 5.5), 0.022, FER, 4)
        for e in (-1, 1):
            m.face([(s * 0.48, f - 0.1 + 0.01 * e, 4.65), (s * 0.68, f - 0.7 + 0.01 * e, 5.42), (s * 0.95, f - 0.7 + 0.01 * e, 4.8), (s * 0.72, f - 0.12 + 0.01 * e, 4.1)], "camp", (0, e, 0))
    # La cour : le préau contre le mur du fond, les arbres, la marelle, la pompe, les bancs.
    for i in range(6):
        q = -6.3 + 2.52 * i
        m.boite((q, 5.0, 1.35), (0.16, 0.16, 2.7), "bois_taille", 0.01)
        m.barre((q, 5.0, 2.1), (q + (0.55 if i < 5 else -0.55), 5.0, 2.68), 0.05, "bois_taille", 4)
    m.boite((0, 5.0, 2.75), (13.1, 0.16, 0.16), "bois_taille")
    m.loft([[(q, 4.75, 2.78), (q, 6.92, 3.75), (q, 6.92, 3.86), (q, 4.75, 2.9)] for q in (-6.88, 6.88)], "tuile_ocre")
    m.boite((0, 6.82, 1.9), (13.8, 0.2, 3.8), BRIQUE)
    for i in range(5):
        m.boite((-5.0 + 2.5 * i, 6.5, 0.5), (1.9, 0.36, 0.07), "bois_taille", 0.01)
        for s in (-0.7, 0.7):
            m.boite((-5.0 + 2.5 * i + s, 6.5, 0.27), (0.08, 0.3, 0.42), "bois_sombre")
    for (a, b) in ((-4.7, 2.0), (4.7, 2.0)):
        _tilleul(m, a, b)
    for (i, (a, b)) in enumerate(((0, 0), (0, 1), (0, 2), (-0.5, 3), (0.5, 3), (0, 4), (-0.5, 5), (0.5, 5))):   # la marelle, à la craie
        (u, v) = (1.6 + a * 0.55, 0.4 + b * 0.55)
        for (cx, cy, l, w) in ((u, v - 0.26, 0.52, 0.045), (u, v + 0.26, 0.52, 0.045), (u - 0.26, v, 0.045, 0.52), (u + 0.26, v, 0.045, 0.52)):
            m.boite((cx, cy, 0.13), (l, w, 0.02), BLANC)
    m.revolution([(0.2, 0.0), (0.2, 0.1), (0.11, 0.2), (0.1, 1.1), (0.15, 1.18), (0.0, 1.45)], (-1.9, 0.9, 0.08), PEINT, 9)   # la pompe
    m.barre((-1.9, 0.9, 1.2), (-1.35, 0.9, 1.45), 0.025, FER, 4)
    m.barre((-1.9, 0.85, 0.85), (-1.9, 0.55, 0.78), 0.035, PEINT, 5)
    m.boite((-1.9, 0.4, 0.2), (0.6, 0.45, 0.3), PIERRE, 0.03)
    m.sphere((0.2, 2.6, 0.24), 0.14, "enduit_rouge", 9, 7)                                    # un ballon, un cerceau
    for i in range(14):
        (a, b) = (2 * math.pi * i / 14, 2 * math.pi * (i + 1) / 14)
        m.barre((-0.6 + 0.38 * math.cos(a), 3.4, 0.5 + 0.38 * math.sin(a)), (-0.6 + 0.38 * math.cos(b), 3.4, 0.5 + 0.38 * math.sin(b)), 0.018, "bois_taille", 4)


# --- Le quartier ouvrier --------------------------------------------------------------------------------------------------

def _coursives(m, c, z, h, n, l, s=0.95):
    """Les galeries de fer sur la cour, et l'escalier qui les relie."""
    for e in range(n):
        q = z + h * e
        _sur(m, c, 0.0, q, l, 0.1, s, s, METAL)
        for i in range(int(l / 0.24) + 1):
            t = -l * 0.5 + 0.24 * i
            m.barre(P(c, t, q, s - 0.05), P(c, t, q + 0.95, s - 0.05), 0.012, FER, 4)
        for k in (0.5, 0.95):
            m.barre(P(c, -l * 0.5, q + k, s - 0.05), P(c, l * 0.5, q + k, s - 0.05), 0.024, FER, 4)
        for i in range(4):
            t = -l * 0.5 + l * (i + 0.5) / 4
            m.barre(P(c, t, q - 0.65, 0.0), P(c, t, q - 0.04, s * 0.85), 0.03, FER, 4)


def _ouvrier(m, r, facade, piece, balcons):
    """Deux corps de logis dos à dos sur la même place, une cour étroite entre eux, les coursives de fer, le linge."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    W, D, h1, h, n = 9.96, 4.5, 3.0, 2.62, 4
    y = -4.88 + D * 0.5
    f = y - D * 0.5
    z = h1 + n * h
    _corps(m, 0, y, W, D, 0.0, h1, PIERRE if facade == "pierre" else BRIQUE)
    _corps(m, 0, y, W, D, h1, z - h1)
    m.boite((0, y, 0.22), (W, D + 0.12, 0.44), PIERRE, 0.03)
    C = cotes(0, y, W, D)
    T = (-4.0, -2.4, -0.8, 0.8, 2.4, 4.0)
    for (i, t) in enumerate(T):
        if i in (1, 4) and facade != "pierre":
            _porte(m, C[0], t, 0.95, 2.05, mat=PEINT if i == 1 else "bois_sombre", marches=2)
        elif facade == "pierre" and i in (2, 3):
            if i == 2:                                                                # le porche de la cour
                _sur(m, C[0], 0.0, 1.35, 2.0, 2.6, 0.03, 0.04, "ombre")
                for s in (-1, 1):
                    _sur(m, C[0], s * 1.1, 1.4, 0.26, 2.7, 0.12, 0.14, PIERRE)
                _sur(m, C[0], 0.0, 2.78, 2.6, 0.28, 0.14, 0.16, PIERRE)
        else:
            _fenetre(m, C[0], t, 0.95, 0.9, 1.45, piece + 2 * i)
    for e in range(n):
        q = h1 + h * e
        _cordon(m, 0, y, W - 0.02, D, q, 0.05 if e else 0.09, 0.14 if e else 0.2)
        for (i, t) in enumerate(T):
            _fenetre(m, C[0], t, q + 0.6, 0.86, 1.42, piece + 3 * i + 5 * e, e == 0)
            if balcons and (i + e) % 3 == 1 and e < 3:
                _balcon(m, C[0], t, q + 0.46, 1.25, 0.42, 1)
            if i % 2 == 0:
                p.fen(m, C[1], t * 0.95, q + 0.62, 0.8, 1.3, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=piece + i + 4 * e, appui=PIERRE)
            else:
                p.huis(m, C[1], t * 0.95, 0.8, 1.95, PEINT if e % 2 else "bois_sombre", BLANC, 0.1, z=q + 0.06, bord=0.08)
    for t in (-4.86, 4.86) if facade == "pierre" else (-4.86, 0.0, 4.86):
        _sur(m, C[0], t, h1 + n * h * 0.5, 0.24, n * h, 0.05, 0.07, PIERRE)
    _corniche(m, 0, y, W - 0.1, D, z + 0.08, 18, 0.22)
    m.boite((0, y, z + 0.4), (W, D + 0.06, 0.5), BRIQUE)
    m.boite((0, y, z + 0.68), (W, D + 0.2, 0.1), PIERRE, 0.02)
    m.boite((0, y, z + 0.66), (W - 0.5, D - 0.4, 0.06), "zinc")
    for t in (-4.0, -1.35, 1.35, 4.0):
        _souche(m, t, y + 0.4, z + 0.5, z + 2.1, 1.7, 4, 0.52)
    _coursives(m, C[1], h1 + 0.02, h, n, W - 0.3, 0.8)
    # Le corps du fond.
    D2, n2 = 2.75, 3
    y2 = 4.9 - D2 * 0.5
    z2 = 2.7 + n2 * 2.6
    _corps(m, 0, y2, W, D2, 0.0, z2)
    B = cotes(0, y2, W, D2)
    for e in range(n2 + 1):
        q = 0.0 if e == 0 else 2.7 + 2.6 * (e - 1)
        for (i, t) in enumerate((-3.9, -2.0, 0.0, 2.0, 3.9)):
            if e == 0 and i in (1, 3):
                p.huis(m, B[0], t, 0.85, 1.95, PEINT, BLANC, 0.1, z=0.08, bord=0.1)
            else:
                p.fen(m, B[0], t, q + 0.75, 0.8, 1.25, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=piece + 2 * i + 3 * e, appui=PIERRE)
            _fenetre(m, B[1], t, q + 0.75, 0.82, 1.3, piece + 3 * i + e)
    _cordon(m, 0, y2, W - 0.02, D2, z2 + 0.05, 0.12, 0.16)
    m.loft([[(q, y2 - D2 * 0.5 - 0.12, z2 + 0.12), (q, y2 + D2 * 0.5 + 0.05, z2 + 0.12), (q, y2 + D2 * 0.5 + 0.05, z2 + 1.0), (q, y2 - D2 * 0.5 - 0.12, z2 + 0.24)] for q in (-W * 0.5 + 0.02, W * 0.5 - 0.02)], "zinc")
    for t in (-3.4, 0.0, 3.4):
        _souche(m, t, y2 + 0.7, z2 + 0.5, z2 + 2.0, 1.0, 3, 0.5)
    # L'escalier de la cour, et le linge d'une galerie à l'autre.
    g, b = y + D * 0.5, y2 - D2 * 0.5
    for e in range(3):
        for i in range(9):
            t = i / 9
            m.boite((-4.4 + (1.9 * t if e % 2 == 0 else 1.9 * (1 - t)), g + 1.15, (0.0 if e == 0 else h1 + h * (e - 1)) + (h1 if e == 0 else h) * (t + 0.06)), (0.26, 0.62, 0.05), METAL)
    for (i, (t, z0)) in enumerate(((-1.4, 5.0), (1.0, 7.6), (3.2, 5.2), (0.2, 10.0))):
        _linge(m, (t, g + 0.8, z0), (t + 0.3, b, z0 + 0.1), i)
    _lanterne(m, C[0], 0.0 if facade != "pierre" else 1.62, 2.7, 0.6)
    p.banniere(m, -1.6, f - 0.12, h1 + 2.55, 0.4, 1.15)
    p.banniere(m, 1.6, f - 0.12, h1 + 2.55, 0.4, 1.15)
    m.cylindre((3.9, g + 1.3, 0.35), 0.3, 0.6, "zinc", 12)


def _linge(m, a, b, k):
    """Une corde à linge tendue entre deux murs."""
    m.barre(a, b, 0.01, "corde", 4)
    L = b[1] - a[1]
    n = max(2, int(L / 0.42))
    for i in range(n):
        t = "lin" if (i + k) % 3 else ("camp" if (i + k) % 2 else "guede")
        (y0, y1) = (a[1] + L * (i + 0.14) / n, a[1] + L * (i + 0.86) / n)
        bas = a[2] - (0.62 if i % 2 else 0.48)
        for s in (-1, 1):
            m.face([(a[0] + 0.15 + 0.008 * s, y0, a[2]), (a[0] + 0.15 + 0.008 * s, y1, a[2]), (a[0] + 0.19 + 0.008 * s, y1, bas), (a[0] + 0.19 + 0.008 * s, y0, bas)], t, (s, 0, 0))


def logis_ouvrier(m, d, r):
    """L'immeuble ouvrier de brique, deux portes, cinq niveaux ; un second corps de logis au fond de la cour."""
    _ouvrier(m, r, "brique", 1, False)


def logis_ouvrier_b(m, d, r):
    """Le même, sur un rez-de-chaussée de pierre percé d'un porche ; un balcon de fer sur trois."""
    _ouvrier(m, r, "pierre", 6, True)

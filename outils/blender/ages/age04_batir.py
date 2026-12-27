# Âge IV, Moyen Âge : ce que la ville ajoute. Le domaine seigneurial (18 m sur 18), l'atelier d'artisans et
# l'imprimerie (10 m sur 10), la Grande Halle (14 m sur 14, à la place d'un marché), le moulin (à la place d'un grenier)
# et ses ailes, qui tournent dans le jeu, le chantier naval, face à l'eau, l'université, le navire marchand et sa
# voilure, qui se couche sous les ponts. Mêmes pièces que age04_ville.py. Façade vers -Y.

import math

import commun
import pieces as p
from age02_village import _coque, roue
from age03_cite import _dallage
from age03_zones import _ble
from age04_ville import _arc, _baies, _bottes, _chaume, _cheminee, _claie_basse, _corbeaux, _pans, _pignon, _rives, _tonneau, _volets
from commun import cotes


# --- Pièces ------------------------------------------------------------------------------------------

def _poteau(m, x, y, z0, z1, dirs, e=0.24, aisselier=0.7):
    """Poteau de bois sur un dé de pierre, et ses aisseliers vers chaque direction de dirs."""
    m.boite((x, y, z0 + 0.16), (e + 0.22, e + 0.22, 0.32), "pierre_taille", 0.03)
    m.boite((x, y, (z0 + 0.32 + z1) * 0.5), (e, e, z1 - z0 - 0.32), "bois_sombre", 0.02)
    for (dx, dy) in dirs:
        m.barre((x, y, z1 - aisselier), (x + dx * aisselier, y + dy * aisselier, z1 - 0.06), 0.07, "bois_sombre", 4)


def _chaines(m, x, y, W, D, z0, z1, e=0.32):
    """Chaînes d'angle en pierre de taille, aux quatre coins d'un bâtiment."""
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        for k in range(int((z1 - z0) / 0.42)):
            l = 0.46 if k % 2 else 0.3
            m.boite((x + a * (W * 0.5 - l * 0.5 + 0.03), y + b * (D * 0.5 - 0.1), z0 + 0.21 + 0.42 * k), (l, e, 0.34), "pierre_taille", 0.02)


def _pignon_x(m, x, y, D, z, h, s, mat="moellons"):
    """Triangle d'un pignon de côté (toit d'axe X), tourné vers s."""
    m.loft([[(x - s * e, yy, zz) for (yy, zz) in ((y - D * 0.5, z), (y + D * 0.5, z), (y, z + h))] for e in (0.0, 0.16)], mat)


def _tour(m, x, y, R, h, toit, mat="moellons", n=16, couvre="ardoise"):
    """Tour ronde : fruit au pied, cordon de pierre, toit en poivrière."""
    m.revolution([(R * 1.1, 0.0), (R * 1.02, 0.5), (R, 0.6), (R, h)], (x, y, 0), mat, n)
    m.revolution([(R + 0.02, h - 0.3), (R + 0.16, h - 0.18), (R + 0.16, h), (R, h)], (x, y, 0), "pierre_taille", n)
    m.revolution([(R + 0.34, h - 0.06), (R * 0.92, h + toit * 0.14), (R * 0.42, h + toit * 0.6), (0.0, h + toit)], (x, y, 0), couvre, n)
    m.barre((x, y, h + toit - 0.1), (x, y, h + toit + 0.55), 0.03, "fer_forge", 5)


def _muret(m, a, b, h=1.0, e=0.34):
    """Mur bas de moellons, sa couverte de pierre, de a à b (le long de X ou de Y)."""
    cx, cy = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
    lx, ly = abs(b[0] - a[0]) + e, abs(b[1] - a[1]) + e
    m.boite((cx, cy, h * 0.5), (lx, ly, h), "moellons", 0.03)
    m.boite((cx, cy, h + 0.05), (lx + 0.1, ly + 0.1, 0.12), "pierre_taille", 0.03)


def _puits(m, x, y, R=0.62):
    m.revolution([(R, 0.0), (R + 0.02, 0.72), (R - 0.18, 0.74), (R - 0.2, 0.35)], (x, y, 0.05), "moellons", 12)
    m.cylindre((x, y, 0.45), R - 0.18, 0.03, "eau", 12)
    for s in (-1, 1):
        m.barre((x + s * (R - 0.04), y, 0.6), (x + s * (R - 0.04), y, 2.0), 0.06, "bois_sombre", 5)
    m.barre((x - R - 0.1, y, 1.92), (x + R + 0.1, y, 1.92), 0.07, "bois_sombre", 6)
    m.barre((x, y, 1.88), (x, y, 0.9), 0.016, "corde", 4)
    p.toit(m, x, y, 2 * R + 0.5, 1.15, 2.0, 0.55, "bois_taille", 0.1, 0.06, "X")


def _planches(m, x, y, L, n=5, axe="X", z=0.12):
    """Pile de planches sur deux cales."""
    for s in (-0.35, 0.35):
        c = (x + s * L, y, 0.06) if axe == "X" else (x, y + s * L, 0.06)
        m.boite(c, (0.12, 0.9, 0.12) if axe == "X" else (0.9, 0.12, 0.12), "bois_sombre")
    for k in range(n):
        for i in range(3):
            q = (i - 1) * 0.3
            c = (x + 0.05 * (k % 2), y + q, z + 0.035 + 0.075 * k) if axe == "X" else (x + q, y + 0.05 * (k % 2), z + 0.035 + 0.075 * k)
            m.boite(c, (L, 0.27, 0.06) if axe == "X" else (0.27, L, 0.06), "bois_taille", 0.01)


def _coffre(m, x, y, a=0.0, l=0.8, z=0.05):
    m.boite((x, y, z + 0.2), (l, 0.46, 0.4), "bois_taille", 0.02, a)
    m.boite((x, y, z + 0.44), (l + 0.05, 0.5, 0.09), "bois_sombre", 0.02, a)


def _sac(m, r, x, y, z=0.05, q=0.28):
    m.boule((x, y, z + q * 0.75), q, "lin", 1, (1.0, 0.85, 0.95), 0.07, r)
    m.cylindre((x, y, z + q * 1.5), q * 0.26, q * 0.4, "lin", 7)


def _ballot(m, x, y, z, l=0.7, toile="lin", a=0.0):
    """Rouleau de drap, ficelé."""
    c, s = math.cos(a) * l * 0.5, math.sin(a) * l * 0.5
    m.barre((x - c, y - s, z), (x + c, y + s, z), 0.14, toile, 9)


def _epi(m, x, y, z, h=0.7):
    """Épi de faîtage."""
    m.barre((x, y, z), (x, y, z + h), 0.035, "fer_forge", 5)
    m.sphere((x, y, z + h * 0.45), 0.08, "bronze", 7, 5)


# --- Le domaine seigneurial --------------------------------------------------------------------------------

def domaine(m, d, r):
    """Manoir de pierre et sa tour d'escalier, grange à toit de chaume, pigeonnier, cour close, charrue et gerbes."""
    p.sol(m, r, 8.9, 8.7, "terre_battue", irreg=0.05)
    # Le manoir : deux niveaux de pierre, haut toit d'ardoise, fenêtres à meneaux.
    x, y, W, D, h = -2.7, 4.0, 8.4, 5.0, 5.4
    m.boite((x, y, h * 0.5), (W, D, h), "moellons", 0.03)
    _chaines(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.18), (W + 0.3, D + 0.3, 0.36), "pierre_taille", 0.03)
    m.boite((x, y, 2.85), (W + 0.12, D + 0.12, 0.14), "pierre_taille", 0.02)
    m.boite((x, y, h - 0.02), (W + 0.26, D + 0.26, 0.2), "pierre_taille", 0.03)
    C = cotes(x, y, W, D)
    _arc(m, x + 0.4, y - D * 0.5, 0.36, 1.25, 2.15)
    p.huis(m, C[0], 0.4, 0.95, 1.5, "bois_taille", "bois_sombre", 0.1, z=0.36, bord=0.05)
    for (i, t) in enumerate((-3.1, -1.4, 2.35)):
        p.fen(m, C[0], t, 1.05, 0.75, 1.15, "pierre_taille", ep=0.14, bord=0.13, croix=(1, 1), piece=i * 4)
    for (i, t) in enumerate((-3.1, -1.4, 0.4, 2.35)):
        p.fen(m, C[0], t, 3.35, 0.95, 1.4, "pierre_taille", ep=0.14, bord=0.14, croix=(1, 1), piece=i * 3 + 1)
    for k in (1, 2, 3):
        for t in ((-2.6, 0.0, 2.6) if k == 1 else (-1.2, 1.2)):
            for z in (1.05, 3.4):
                p.fen(m, C[k], t, z, 0.7, 1.15, "pierre_taille", ep=0.13, bord=0.12, croix=(1, 1), piece=(k * 5 + int(t + z)) % 16)
    ht = 3.7
    for s in (-1, 1):
        _pignon_x(m, x + s * W * 0.5, y, D, h, ht + 0.35, s)
        p.fen(m, C[3] if s < 0 else C[2], 0.0, h + 0.9, 0.5, 0.8, "pierre_taille", ep=0.13, bord=0.1, croix=(0, 1), piece=10)
        _cheminee(m, x + s * (W * 0.5 - 0.42), y + 0.35, h + ht * 0.6, h + ht + 1.0, 0.8)
    p.toit(m, x, y, W - 0.35, D, h, ht, "ardoise", 0.3, 0.16, "X")
    for s in (-1, 1):                                                              # lucarnes de pierre
        lx, ly = x + 0.4 + s * 2.1, y - D * 0.5 + 0.65
        m.boite((lx, ly + 0.2, h + 0.85), (1.05, 1.5, 1.5), "enduit_chaux")
        p.fen(m, cotes(lx, ly + 0.2, 1.05, 1.5)[0], 0.0, h + 0.55, 0.55, 0.85, "pierre_taille", ep=0.13, bord=0.11, croix=(1, 1), piece=12)
        _pignon(m, lx, ly - 0.55, 1.05, h + 1.6, 0.85, -1, False)
        p.toit(m, lx, ly + 0.4, 1.05, 1.9, h + 1.6, 0.85, "ardoise", 0.14, 0.1, "Y")
    _tour(m, x + W * 0.5 + 0.15, y - D * 0.5 + 0.35, 1.2, 7.6, 3.3)                # la tour d'escalier
    for (a, z) in ((15, 1.6), (-20, 3.6), (15, 5.6)):
        q = p.pol(x + W * 0.5 + 0.15, y - D * 0.5 + 0.35, 1.2, a)
        m.boite((*q, z), (0.24, 0.2, 0.75), "ombre", 0.02, math.radians(a))
    p.banniere(m, x + 0.4, y - D * 0.5 - 0.16, 5.15, 0.8, 1.55)
    # La grange, le pignon sur la cour.
    gx, gy, gw, gd = 5.9, 2.9, 4.6, 8.6
    m.boite((gx, gy, 0.45), (gw + 0.12, gd + 0.12, 0.9), "moellons", 0.03)
    _pans(m, gx, gy, gw, gd, 0.9, 2.0, 1.15, True, "torchis")
    G = cotes(gx, gy, gw, gd)
    p.huis(m, G[0], 0.0, 2.2, 2.5, "bois_taille", "bois_sombre", 0.2, z=0.05, bord=0.16)
    commun._piece_sur_cote(m, G[0], 0.55, 1.3, 0.95, 2.45, 0.1, 0.05, "ombre")      # un vantail ouvert
    m.boite((gx + 1.15, gy - gd * 0.5 - 0.5, 1.3), (0.07, 1.05, 2.4), "bois_taille", 0.01, -0.25)
    for t in (-2.6, 0.0, 2.6):
        p.fen(m, G[3], t, 1.6, 0.45, 0.6, "bois_sombre", "ombre", 0.12, 0.08, (1, 0))
    for s in (-1, 1):
        _pignon(m, gx, gy + s * gd * 0.5, gw, 2.9, 3.1, s, True, "torchis")
    p.fen(m, G[0], 0.0, 3.4, 0.8, 0.95, "bois_sombre", "ombre", 0.13, 0.1, (0, 0))
    _chaume(m, gx, gy, gw, gd, 2.9, 3.1, "Y", 0.45)
    # Le pigeonnier : une tour basse, ses trous d'envol, un lanternon.
    qx, qy = -6.3, -3.4
    _tour(m, qx, qy, 1.25, 4.0, 1.9, couvre="tuile_ocre")
    for i in range(10):
        for z in (2.6, 3.1):
            u = p.pol(qx, qy, 1.26, 36 * i + (18 if z > 3 else 0))
            m.boite((*u, z), (0.18, 0.12, 0.2), "ombre", 0.0, math.radians(36 * i + (18 if z > 3 else 0)))
    u = p.pol(qx, qy, 1.27, 40)
    m.boite((*u, 0.85), (0.72, 0.16, 1.6), "bois_taille", 0.02, math.radians(40))
    # La cour, son mur, son portail.
    for (a, b) in (((-7.5, -7.2), (-1.8, -7.2)), ((1.8, -7.2), (7.5, -7.2)), ((-7.9, -6.8), (-7.9, 1.2)), ((7.9, -6.8), (7.9, -1.8))):
        _muret(m, a, b)
    for s in (-1, 1):                                                              # bornes d'angle
        m.boite((s * 7.9, -7.2, 0.62), (0.5, 0.5, 1.24), "pierre_taille", 0.04)
    for s in (-1, 1):
        m.boite((s * 1.4, -7.2, 1.2), (0.62, 0.62, 2.4), "pierre_taille", 0.04)
        m.revolution([(0.36, 0.0), (0.36, 0.1), (0.0, 0.5)], (s * 1.4, -7.2, 2.4), "pierre_taille", 4)
        p.banniere(m, s * 1.4, -7.55, 2.25, 0.42, 1.2)
    for i in range(3):
        m.boite((0.0, -6.2 + i * 1.25, 0.045), (1.6, 1.1, 0.07), "pierre_taille", 0.03, r.uniform(-0.05, 0.05))
    _puits(m, -1.9, -1.8, 0.7)
    _bottes(m, r, 3.1, -4.7, 4)
    for (a, b) in ((6.9, -3.3), (6.4, -4.1), (7.2, -4.4), (5.8, -3.4)):
        _ble(m, a, b, 1.05)
    _charrue(m, 3.0, -2.2, 0.5)
    _claie_basse(m, r, (-7.4, -0.4), (-4.4, -0.4))
    _tonneau(m, 0.7, 0.75)
    _tonneau(m, 1.35, 0.6, 0.27, 0.7)
    for (a, b) in ((-3.6, -5.6), (-4.4, -6.1)):
        _sac(m, r, a, b, q=0.32)


def _charrue(m, x, y, a):
    """Charrue lourde : roues, age, coutre et soc de fer, versoir, deux mancherons."""
    c, s = math.cos(a), math.sin(a)
    P = lambda u, v, z: (x + u * c - v * s, y + u * s + v * c, z)
    m.barre(P(-1.5, 0, 0.62), P(1.1, 0, 0.55), 0.075, "bois_taille", 6)
    for v in (-0.42, 0.42):
        q = P(-1.25, v, 0.42)
        m.loft([[(q[0] + 0.42 * math.cos(t) * c - e * s, q[1] + 0.42 * math.cos(t) * s + e * c, q[2] + 0.42 * math.sin(t)) for t in [2 * math.pi * i / 14 for i in range(14)]] for e in (-0.04, 0.04)], "bois_taille")
    m.barre(P(-1.25, -0.5, 0.42), P(-1.25, 0.5, 0.42), 0.05, "bois_sombre", 6)
    m.barre(P(-0.35, 0, 0.6), P(-0.55, 0, 0.02), 0.035, "fer_forge", 5)
    m.loft([[P(-0.3, 0, 0.02), P(0.75, 0.05, 0.02), P(0.75, 0.05, 0.1)], [P(-0.1, 0.02, 0.2), P(0.75, 0.32, 0.5), P(0.7, 0.36, 0.5)]], "fer_forge")
    for v in (-1, 1):
        m.barre(P(0.7, 0, 0.35), P(1.75, v * 0.34, 1.0), 0.045, "bois_taille", 5)


# --- L'atelier d'artisans ------------------------------------------------------------------------------------

def atelier(m, d, r):
    """Ouvroir : au rez-de-chaussée, trois travées ouvertes sur la rue, les établis derrière ; un étage à pans de bois."""
    p.sol(m, r, 4.85, 4.8, "sol", irreg=0.04)
    _dallage(m, r, 4.4, 4.4, 1.2)
    x, y, W, D, h1 = 0.0, 0.9, 7.4, 4.8, 2.75
    f = y - D * 0.5
    m.boite((x, y + D * 0.5 - 0.15, h1 * 0.5), (W, 0.3, h1), "moellons", 0.03)     # le mur du fond et les deux joues
    for s in (-1, 1):
        m.boite((x + s * (W * 0.5 - 0.15), y, h1 * 0.5), (0.3, D, h1), "moellons", 0.03)
        m.boite((x + s * (W * 0.5 - 0.02), f + 0.1, h1 * 0.5), (0.45, 0.4, h1), "pierre_taille", 0.03)
    m.boite((x, y + 0.6, 0.1), (W - 0.6, D - 1.2, 0.08), "bois_taille")
    m.boite((x, f + 0.12, h1 - 0.14), (W, 0.3, 0.28), "bois_sombre", 0.02)
    for s in (-1, 1):
        _poteau(m, x + s * 1.22, f + 0.12, 0.05, h1 - 0.24, ((-1, 0), (1, 0)), 0.24, 0.65)
    for i in range(3):                                                             # établis et ouvrages
        t = x + (i - 1) * 2.42
        m.boite((t, f + 0.62, 0.82), (1.75, 0.6, 0.09), "bois_taille", 0.02)
        for (a, b) in ((-0.75, -0.2), (0.75, -0.2), (-0.75, 0.2), (0.75, 0.2)):
            m.boite((t + a, f + 0.62 + b, 0.4), (0.09, 0.09, 0.8), "bois_sombre")
        m.boite((t, y + D * 0.5 - 0.36, 1.5), (1.7, 0.1, 0.06), "bois_taille")      # étagère et outils au mur
        for k in range(5):
            q = t - 0.65 + 0.32 * k
            m.barre((q, y + D * 0.5 - 0.34, 1.6), (q + 0.05, y + D * 0.5 - 0.34, 2.0 + 0.1 * (k % 2)), 0.022, "fer_forge" if k % 2 else "bois_sombre", 4)
    for k in range(4):                                                             # drap, coffrets, cuivre, chaise
        _ballot(m, x - 2.95 + 0.33 * k, f + 0.62, 1.0, 0.5, ("camp", "lin")[k % 2], math.pi * 0.5)
    m.revolution([(0.12, 0.0), (0.17, 0.12), (0.1, 0.28), (0.13, 0.34)], (x - 0.35, f + 0.6, 0.87), "bronze", 10)
    m.revolution([(0.2, 0.0), (0.22, 0.1), (0.2, 0.1)], (x + 0.1, f + 0.62, 0.87), "bronze", 12)
    m.boite((x + 0.55, f + 0.62, 0.98), (0.36, 0.26, 0.22), "bois_sombre", 0.02)
    m.barre((x + 1.95, f + 0.62, 1.05), (x + 2.95, f + 0.62, 1.05), 0.07, "bois_taille", 8)   # tour à bois
    for q in (1.85, 3.0):
        m.boite((x + q, f + 0.62, 1.0), (0.14, 0.3, 0.32), "bois_sombre", 0.02)
    # L'étage en saillie, le toit, deux lucarnes.
    y2, D2, W2, h2 = y - 0.22, D + 0.44, W + 0.16, 2.15
    _corbeaux(m, x, f, W, h1, 0.44, 7)
    _pans(m, x, y2, W2, D2, h1, h2, 0.95)
    E = cotes(x, y2, W2, D2)
    for (i, t) in enumerate(_baies(W2, 0.95)):
        p.fen(m, E[0], t, h1 + 0.72, 0.62, 1.0, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=i * 3)
        p.fen(m, E[1], t, h1 + 0.72, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=i * 2 + 1)
    for k in (2, 3):
        for t in _baies(D2, 0.95, (1, 4)):
            p.fen(m, E[k], t, h1 + 0.75, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=k + 6)
    z, ht = h1 + h2, 3.0
    for s in (-1, 1):
        _pignon_x(m, x + s * W2 * 0.5, y2, D2, z, ht, s, "enduit_chaux")
        for (a, b) in (((-1, 0), (0, 1)), ((1, 0), (0, 1)), ((0, 0), (0, 1)), ((-0.55, 0.45), (0.55, 0.45))):
            q = x + s * (W2 * 0.5 + 0.03)
            m.barre((q, y2 + a[0] * D2 * 0.5, z + a[1] * ht), (q, y2 + b[0] * D2 * 0.5, z + b[1] * ht), 0.075, "bois_sombre", 4)
    p.toit(m, x, y2, W2, D2, z, ht, "tuile_ocre", 0.32, 0.17, "X")
    lx, ly = x, y2 - D2 * 0.5 + 0.55                                               # la lucarne à poulie
    m.boite((lx, ly + 0.35, z + 0.8), (1.35, 1.7, 1.5), "enduit_chaux")
    p.huis(m, cotes(lx, ly + 0.35, 1.35, 1.7)[0], 0.0, 0.7, 1.05, "bois_taille", "bois_sombre", 0.12, z=z + 0.2, bord=0.1)
    _pignon(m, lx, ly - 0.5, 1.35, z + 1.55, 0.95, -1)
    p.toit(m, lx, ly + 0.55, 1.35, 2.3, z + 1.55, 0.95, "tuile_ocre", 0.2, 0.13, "Y")
    m.barre((lx, ly, z + 2.3), (lx, ly - 1.35, z + 2.3), 0.07, "bois_sombre", 5)
    m.barre((lx, ly - 1.25, z + 2.28), (lx, ly - 1.25, 1.75), 0.014, "corde", 4)
    _ballot(m, lx, ly - 1.25, 1.62, 0.7, "lin")
    _cheminee(m, x + 2.6, y2 + 1.0, z + 1.2, z + ht + 0.95, 0.7)
    m.barre((x - W * 0.5 + 0.2, f - 0.4, 4.35), (x - W * 0.5 + 0.2, f - 1.35, 4.35), 0.035, "fer_forge", 5)
    p.banniere(m, x - W * 0.5 + 0.2, f - 0.95, 4.33, 0.6, 1.0, (1, 0))
    # La cour : ce qui attend d'être travaillé, ce qui attend l'acheteur.
    _planches(m, -3.0, 4.15, 2.6)
    _coffre(m, 3.35, -2.6, 0.25)
    _coffre(m, 3.5, -2.55, 0.1, 0.55, 0.52)
    _coffre(m, 2.4, -2.95, -0.2, 0.7)
    _tonneau(m, -3.75, -2.35)
    _tonneau(m, -3.2, -2.75, 0.27, 0.7)
    roue(m, d, r, (-1.95, -2.05, 0.5), 0.5, 14)
    p.panier(m, 0.0, -2.75, 0.3, 0.34, None)


# --- La Grande Halle ---------------------------------------------------------------------------------------------

def grande_halle(m, d, r):
    """Halle de charpente ouverte sur la place : piliers de pierre, grand toit à croupes, campanile, étals dessous."""
    p.sol(m, r, 6.75, 6.7, "sol", irreg=0.04)
    _dallage(m, r, 6.2, 6.1, 1.2)
    W, D, cy, h = 10.4, 8.6, 1.5, 3.5
    for (k, z) in ((0.9, 0.0), (0.4, 0.14)):
        m.boite((0, cy, z + 0.08), (W + k, D + k, 0.16), "pierre_taille", 0.03)
    z0 = 0.3
    xs = [-W * 0.5 + 0.35 + (W - 0.7) * i / 4 for i in range(5)]
    ys = [cy - D * 0.5 + 0.35 + (D - 0.7) * j / 3 for j in range(4)]
    for (i, x) in enumerate(xs):
        for (j, y) in enumerate(ys):
            bord = i in (0, 4) or j in (0, 3)
            if bord:                                                               # au bord : piliers de pierre
                m.boite((x, y, z0 + 0.2), (0.72, 0.72, 0.4), "pierre_taille", 0.04)
                m.boite((x, y, z0 + 1.2), (0.52, 0.52, 2.0), "moellons", 0.04)
                m.boite((x, y, z0 + 2.24), (0.66, 0.66, 0.14), "pierre_taille", 0.03)
                m.boite((x, y, z0 + 2.75), (0.3, 0.3, 0.9), "bois_sombre", 0.02)
            else:
                _poteau(m, x, y, z0, h, (), 0.32)
            for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (dx < 0 and i == 0) or (dx > 0 and i == 4) or (dy < 0 and j == 0) or (dy > 0 and j == 3):
                    continue
                m.barre((x, y, h - 0.85), (x + dx * 0.85, y + dy * 0.85, h - 0.02), 0.075, "bois_sombre", 4)
    for y in ys:
        m.boite((0, y, h + 0.1), (W, 0.26, 0.3), "bois_sombre", 0.02)
    for x in xs:
        m.boite((x, cy, h + 0.34), (0.26, D, 0.26), "bois_sombre", 0.02)
    # La salle des échevins, au-dessus de l'entrée : un étage à pans de bois en saillie, son pignon.
    zt = h + 0.44
    p.toit(m, 0, cy, W, D, zt, 4.0, "tuile_ocre", 0.6, 0.2, "X", croupe=2.2)
    sx, sw, sd = 0.0, 3.9, 3.6
    sy = cy - D * 0.5 + sd * 0.5 - 0.75
    m.boite((sx, sy, h + 0.12), (sw + 0.2, sd + 0.1, 0.3), "bois_sombre", 0.02)
    _pans(m, sx, sy, sw, sd, h + 0.25, 2.0, 0.95)
    S = cotes(sx, sy, sw, sd)
    for (i, t) in enumerate(_baies(sw, 0.95, range(4))):
        p.fen(m, S[0], t, h + 0.85, 0.62, 1.1, "bois_sombre", ep=0.13, bord=0.09, croix=(1, 2), piece=i * 3 + 1)
    zs, hs = h + 2.25, 2.7
    _pignon(m, sx, sy - sd * 0.5, sw, zs, hs, -1)
    p.toit(m, sx, sy + 0.9, sw, sd + 1.8, zs, hs, "tuile_ocre", 0.32, 0.16, "Y")
    _rives(m, sx, sy + 0.9, sw, sd + 1.8, zs, hs, 0.32)
    m.revolution([(0.0, -0.05), (0.52, -0.05), (0.56, 0.0), (0.52, 0.05), (0.0, 0.05)], (sx, sy - sd * 0.5 - 0.1, zs + 0.85), "bronze", 20, "Y")
    for s in (-1, 1):                                                              # deux piliers portent la salle
        q = (s * (sw * 0.5 - 0.15), sy - sd * 0.5 + 0.15)
        m.boite((*q, 0.32), (0.7, 0.7, 0.5), "pierre_taille", 0.04)
        m.boite((*q, 1.75), (0.46, 0.46, 2.5), "pierre_taille", 0.04)
        m.barre((*q, h - 0.75), (q[0] - s * 0.8, q[1], h), 0.08, "bois_sombre", 4)
        p.banniere(m, q[0], q[1] - 0.26, 3.05, 0.5, 1.5)
    # Le campanile, sur le faîte.
    zc = zt + 3.75
    m.boite((0, cy, zc + 0.35), (1.35, 1.35, 1.0), "enduit_chaux", 0.02)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        m.boite((a * 0.58, cy + b * 0.58, zc + 1.35), (0.16, 0.16, 1.25), "bois_sombre", 0.02)
    m.boite((0, cy, zc + 0.88), (1.5, 1.5, 0.1), "bois_sombre", 0.02)
    m.revolution([(0.34, 0.0), (0.28, 0.12), (0.2, 0.36), (0.0, 0.48)], (0, cy, zc + 1.1), "bronze", 12)
    m.boite((0, cy, zc + 1.98), (1.55, 1.55, 0.12), "bois_sombre", 0.02)
    b0 = [(a * 0.92, cy + b * 0.92, zc + 2.0) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        u, v = b0[i], b0[(i + 1) % 4]
        m.face([u, v, (0, cy, zc + 3.9)], "tuile_ocre", ((u[0] + v[0]) * 0.5, (u[1] + v[1]) * 0.5 - cy, 0.5))
    m.face(b0, "bois_sombre", (0, 0, -1))
    m.barre((0, cy, zc + 3.8), (0, cy, zc + 4.9), 0.035, "fer_forge", 5)
    for n in (-1, 1):
        m.face([(0, cy, zc + 4.85), (0.65, cy, zc + 4.65), (0, cy, zc + 4.4)], "camp", (0, n, 0))
    # Sous la halle et sur la place : étals, drap, sacs, tonneaux, balance.
    for (i, (x, y, a)) in enumerate(((-3.6, 0.2, 0), (3.6, 0.2, 0), (-3.6, 3.3, 0), (0.0, 3.3, 0), (3.6, 3.3, 0), (-3.9, -4.3, 0.2), (3.9, -4.3, -0.2))):
        m.boite((x, y, z0 + 0.55 if i < 5 else 0.62), (1.9, 0.85, 0.08), "bois_taille", 0.02, a)
        for s in (-1, 1):
            m.boite((x + s * 0.75, y, (z0 + 0.25) if i < 5 else 0.32), (0.09, 0.75, 0.55), "bois_sombre", 0.0, a)
        zz = z0 + 0.6 if i < 5 else 0.67
        for k in range(5):
            q = x - 0.72 + 0.36 * k
            if i % 3 == 0:
                _ballot(m, q, y, zz + 0.14, 0.62, ("camp", "lin")[k % 2], math.pi * 0.5)
            elif i % 3 == 1:
                p.panier(m, q, y, 0.15, 0.16, "baie" if k % 2 else "chaume", True, zz)
            else:
                m.revolution([(0.07, 0.0), (0.13, 0.12), (0.08, 0.26), (0.1, 0.3)], (q, y, zz), "bronze" if k % 2 else "bois_taille", 8)
    for (x, y, s) in ((-3.9, -4.3, 0.2), (3.9, -4.3, -0.2)):                         # deux étals de plein air, sous leur toile
        for (a, b) in ((-0.95, -0.5), (0.95, -0.5), (-0.95, 0.5), (0.95, 0.5)):
            m.barre((x + a, y + b, 0.0), (x + a, y + b, 2.05 + (0.35 if b > 0 else 0.0)), 0.045, "bois_taille", 5)
        m.loft([[(x + q, y - 0.75, 1.98), (x + q, y + 0.62, 2.48), (x + q, y + 0.62, 2.44), (x + q, y - 0.75, 1.94)] for q in (-1.1, 1.1)], "camp" if s > 0 else "lin")
    for (x, y, q) in ((-1.5, -4.2, 0.3), (-1.0, -4.6, 0.28), (-1.35, -4.75, 0.26), (1.4, 5.0, 0.3)):
        _sac(m, r, x, y, 0.08, q)
    for (x, y) in ((1.5, -4.4), (2.1, -4.75), (5.9, 0.6), (5.95, -0.15), (-5.95, 1.4)):
        _tonneau(m, x, y, 0.29, 0.76, 0.08)
    m.barre((0.0, 0.0, z0), (0.0, 0.0, z0 + 1.75), 0.05, "bois_sombre", 6)            # la balance, au milieu
    m.barre((-0.7, 0.0, z0 + 1.66), (0.7, 0.0, z0 + 1.66), 0.03, "fer_forge", 5)
    for s in (-1, 1):
        for k in range(3):
            q = p.pol(s * 0.66, 0.0, 0.2, 120 * k)
            m.barre((s * 0.66, 0.0, z0 + 1.65), (*q, z0 + 1.0), 0.008, "corde", 3)
        m.revolution([(0.05, 0.0), (0.22, 0.04), (0.23, 0.06), (0.05, 0.03)], (s * 0.66, 0.0, z0 + 0.96), "bronze", 10)


# --- Le moulin -----------------------------------------------------------------------------------------------------

MOYEU = (0.0, -2.95, 6.55)      # où les ailes tournent ; dessin.gd a le même point
AILE = 4.75


def moulin(m, d, r):
    """Moulin-tour : fruit de pierre, calotte de bois, cabestan ; à ses pieds, la réserve de l'ancien grenier."""
    p.sol(m, r, 4.85, 4.8, "terre_battue", irreg=0.05)
    x, y, h = 0.0, 0.0, 6.0
    m.revolution([(2.75, 0.0), (2.6, 0.5), (2.35, 2.5), (2.1, h)], (x, y, 0), "moellons", 20)
    m.revolution([(2.9, 0.0), (2.9, 0.22), (2.72, 0.24)], (x, y, 0), "pierre_taille", 20)
    m.revolution([(2.1, 0.0), (2.34, 0.1), (2.34, 0.3), (2.1, 0.32)], (x, y, h - 0.2), "pierre_taille", 20)
    # La calotte de bois, qui porte l'arbre des ailes.
    m.revolution([(2.3, 0.0), (2.3, 0.35), (1.95, 1.25), (1.2, 2.25), (0.0, 2.85)], (x, y, h + 0.12), "bois_taille", 16)
    for k in (0.35, 1.25):
        R = 2.33 if k < 1 else 1.98
        m.revolution([(R - 0.05, k - 0.05), (R + 0.03, k), (R - 0.05, k + 0.05)], (x, y, h + 0.12), "bois_sombre", 16)
    _epi(m, x, y, h + 2.9, 0.75)
    m.barre((x, y + 0.6, MOYEU[2] - 0.1), (x, MOYEU[1] + 0.12, MOYEU[2]), 0.17, "bois_sombre", 8)
    m.boite((x, -2.18, MOYEU[2] - 0.05), (1.15, 0.55, 1.0), "bois_sombre", 0.04)
    for s in (-1, 1):                                                              # la queue, pour tourner la calotte au vent
        m.barre((x + s * 0.9, 1.9, h + 0.5), (x, 4.15, 1.15), 0.09, "bois_sombre", 5)
    m.barre((x, 4.15, 1.2), (x, 4.15, 0.0), 0.06, "bois_sombre", 5)
    # Porte, fenêtres.
    m.boite((x, -2.45, 1.2), (1.5, 0.6, 2.4), "pierre_taille", 0.04)
    p.huis(m, (x, -2.75, 1.5, "X", 0.0, -1.0), 0.0, 0.95, 1.9, "bois_taille", "bois_sombre", 0.1, z=0.2, bord=0.08)
    m.boite((x, -3.15, 0.1), (1.7, 0.8, 0.2), "pierre_taille", 0.03)
    for (a, z, R) in ((0, 4.15, 2.3), (75, 3.0, 2.4), (140, 4.4, 2.28), (215, 3.0, 2.4), (285, 4.4, 2.28)):
        q = p.pol(x, y, R - 0.02, a)
        m.boite((*q, z), (0.62, 0.2, 0.85), "pierre_taille", 0.02, math.radians(a))
        q = p.pol(x, y, R + 0.07, a)
        m.boite((*q, z), (0.38, 0.08, 0.6), "ombre", 0.0, math.radians(a))
    m.boite((x, -2.52, 3.35), (1.0, 0.06, 0.24), "camp", 0.0)
    # La réserve, adossée : on y garde toujours le grain.
    gx, gy, gw, gd = 3.05, 1.55, 2.7, 4.4
    m.boite((gx, gy, 0.3), (gw + 0.1, gd + 0.1, 0.6), "moellons", 0.03)
    _pans(m, gx, gy, gw, gd, 0.6, 1.6, 0.9, True, "torchis")
    p.huis(m, cotes(gx, gy, gw, gd)[0], 0.2, 0.95, 1.75, "bois_taille", "bois_sombre", 0.15, z=0.08, bord=0.1)
    for s in (-1, 1):
        _pignon(m, gx, gy + s * gd * 0.5, gw, 2.2, 1.7, s, True, "torchis")
    p.toit(m, gx, gy, gw, gd, 2.2, 1.7, "tuile_ocre", 0.28, 0.14, "Y")
    # Meules, sacs, farine.
    for (a, b, c) in ((-3.3, -1.9, 0.2), (-3.55, -2.35, 0.55)):
        m.revolution([(0.0, -0.12), (0.62, -0.12), (0.66, 0.0), (0.62, 0.12), (0.0, 0.12)], (a, b, 0.62), "pierre_taille", 16, "X")
    for (a, b, z, q) in ((1.6, -3.2, 0.05, 0.31), (2.15, -3.0, 0.05, 0.3), (1.85, -3.05, 0.48, 0.27), (2.6, -3.35, 0.05, 0.29)):
        _sac(m, r, a, b, z, q)
    _tonneau(m, -2.6, 3.1)
    _bottes(m, r, -4.0, 1.6, 2)
    for (a, b) in ((-3.6, 0.3), (-4.0, -0.2)):
        _ble(m, a, b, 0.9)


def ailes(m, d, r):
    """Les quatre ailes, l'axe à l'origine le long de Y : verges, lattes, et la toile sur un côté."""
    m.revolution([(0.0, -0.3), (0.2, -0.3), (0.26, -0.1), (0.26, 0.3), (0.0, 0.3)], (0, 0, 0), "bois_sombre", 10, "Y")
    for k in range(4):
        a = math.pi * 0.5 * k
        c, s = math.cos(a), math.sin(a)
        P = lambda u, v, w: (u * c - v * s, w, u * s + v * c)                         # u : le long de l'aile, v : sa largeur
        m.barre(P(0.0, 0, -0.12), P(AILE, 0, -0.12), 0.085, "bois_sombre", 5, 0.05)
        for v in (0.42, 0.98):
            m.barre(P(1.0, v, -0.12 - v * 0.14), P(AILE, v, -0.12 - v * 0.14), 0.03, "bois_taille", 4)
        for i in range(10):
            u = 1.0 + (AILE - 1.0) * i / 9
            m.barre(P(u, -0.18, -0.1), P(u, 1.0, -0.26), 0.026, "bois_taille", 4)
        for n in (-1, 1):
            m.face([P(1.05, 0.04, -0.15 - 0.012 * n), P(AILE - 0.02, 0.04, -0.15 - 0.012 * n), P(AILE - 0.02, 0.95, -0.28 - 0.012 * n), P(1.05, 0.95, -0.28 - 0.012 * n)],
                   "lin", (0, -n, 0))
        m.face([P(AILE - 0.5, 0.04, -0.175), P(AILE - 0.02, 0.04, -0.175), P(AILE - 0.02, 0.95, -0.305), P(AILE - 0.5, 0.95, -0.305)], "camp", (0, -1, 0))


# --- L'atelier d'imprimerie ------------------------------------------------------------------------------------------

def _feuilles(m, a, b, z, n):
    """Feuilles qui sèchent, pendues à une corde de a à b."""
    P = lambda t, u, zz: (a[0] + (b[0] - a[0]) * t - u * (b[1] - a[1]), a[1] + (b[1] - a[1]) * t + u * (b[0] - a[0]), zz)
    m.barre(P(0, 0, z), P(1, 0, z), 0.012, "corde", 4)
    for i in range(n):
        t = (i + 0.7) / (n + 0.4)
        for s in (-1, 1):
            m.face([P(t - 0.3 / n, 0.004 * s, z), P(t + 0.3 / n, 0.004 * s, z), P(t + 0.3 / n, 0.03 * s, z - 0.46), P(t - 0.3 / n, 0.03 * s, z - 0.46)], "lin", (-(b[1] - a[1]) * s, (b[0] - a[0]) * s, 0.1))


def imprimerie(m, d, r):
    """Maison à pignon et sa haute verrière ; à côté, sous l'appentis, la presse à vis et les feuilles qui sèchent."""
    p.sol(m, r, 4.85, 4.8, "sol", irreg=0.04)
    _dallage(m, r, 4.4, 4.4, 1.2)
    x, y, W, D, h1 = -1.55, 0.65, 4.4, 6.0, 2.9
    f = y - D * 0.5
    m.boite((x, y, h1 * 0.5), (W, D, h1), "moellons", 0.03)
    _chaines(m, x, y, W, D, 0.0, h1)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], -1.35, 0.95, 2.0, "bois_taille", "pierre_taille", 0.18, z=0.06, bord=0.16)
    p.fen(m, C[0], 0.72, 0.75, 1.9, 1.7, "bois_sombre", ep=0.13, bord=0.12, croix=(3, 2), piece=5, appui="pierre_taille")
    for t in (-1.6, 0.6):
        p.fen(m, C[3], t, 1.0, 0.7, 1.2, "pierre_taille", ep=0.13, bord=0.12, croix=(1, 2), piece=2)
    p.fen(m, C[1], 0.0, 1.0, 0.9, 1.2, "pierre_taille", ep=0.13, bord=0.12, croix=(1, 2), piece=8)
    y2, D2, W2, h2 = y - 0.2, D + 0.4, W + 0.16, 2.2
    _corbeaux(m, x, f, W, h1, 0.4, 5)
    _pans(m, x, y2, W2, D2, h1, h2, 0.95)
    E = cotes(x, y2, W2, D2)
    for (i, t) in enumerate(_baies(W2, 0.95, range(5))):                            # la lumière qu'il faut pour composer
        p.fen(m, E[0], t, h1 + 0.6, 0.66, 1.25, "bois_sombre", ep=0.12, bord=0.08, croix=(1, 3), piece=i * 3)
    for k in (2, 3):
        for t in _baies(D2, 0.95, (0, 2, 4, 6)):
            p.fen(m, E[k], t, h1 + 0.65, 0.6, 1.1, "bois_sombre", ep=0.12, bord=0.08, croix=(1, 2), piece=(k + int(t * 3)) % 16)
    z, ht = h1 + h2, 3.0
    for s in (-1, 1):
        _pignon(m, x, y2 + s * D2 * 0.5, W2, z, ht, s)
    p.fen(m, E[0], 0.0, z + 0.4, 0.6, 0.85, "bois_sombre", ep=0.16, bord=0.08, croix=(1, 1), piece=9)
    p.toit(m, x, y2, W2, D2, z, ht, "ardoise", 0.3, 0.16, "Y")
    _rives(m, x, y2, W2, D2, z, ht, 0.3)
    _cheminee(m, x - 1.3, y2 + 1.7, z + 0.9, z + ht + 0.75, 0.62)
    # L'enseigne : un livre ouvert.
    ex, ey = x + W * 0.5 - 0.1, f - 1.15
    m.barre((ex, f - 0.3, 4.35), (ex, f - 1.75, 4.35), 0.035, "fer_forge", 5)
    for q in (-0.35, 0.35):
        m.barre((ex, ey + q, 4.33), (ex, ey + q, 4.05), 0.014, "fer_forge", 4)
    for s in (-1, 1):
        m.loft([[(ex + a, ey, zz), (ex + a, ey + s * 0.5, zz + 0.12)] + [(ex + a, ey + s * 0.5, zz + 0.0), (ex + a, ey, zz - 0.12)] for (a, zz) in ((-0.03, 3.55), (0.03, 3.55))], "camp")
        for u in (-1, 1):
            m.face([(ex + u * 0.045, ey, 3.5), (ex + u * 0.045, ey + s * 0.46, 3.62), (ex + u * 0.045, ey + s * 0.46, 4.05), (ex + u * 0.045, ey, 3.95)], "lin", (u, 0, 0))
    # L'appentis : la presse, la casse, les feuilles.
    ax, ay, aw, ad = 2.55, 1.35, 3.3, 4.3
    for (a, b) in ((ax + aw * 0.5 - 0.15, ay - ad * 0.5 + 0.15), (ax + aw * 0.5 - 0.15, ay + ad * 0.5 - 0.15), (ax - aw * 0.5 + 0.5, ay - ad * 0.5 + 0.15)):
        _poteau(m, a, b, 0.0, 2.3, ((-1, 0),) if a > ax else ((1, 0),), 0.2, 0.55)
    m.boite((ax, ay - ad * 0.5 + 0.15, 2.38), (aw, 0.2, 0.2), "bois_sombre", 0.02)
    m.boite((ax + aw * 0.5 - 0.15, ay, 2.38), (0.2, ad, 0.2), "bois_sombre", 0.02)
    xa, xb = x + W * 0.5 - 0.05, ax + aw * 0.5 + 0.35
    m.loft([[(xa, yy, 3.3), (xb, yy, 2.32), (xb, yy, 2.46), (xa, yy, 3.46)] for yy in (ay - ad * 0.5 - 0.3, ay + ad * 0.5 + 0.3)], "ardoise")
    m.boite((ax, ay + ad * 0.5 - 0.1, 1.2), (aw - 0.3, 0.1, 2.3), "bois_taille")
    qx, qy = 2.55, 0.1                                                              # la presse à vis
    for s in (-1, 1):
        m.boite((qx + s * 0.52, qy, 1.12), (0.18, 0.24, 2.1), "bois_sombre", 0.02)
        m.boite((qx + s * 0.52, qy, 0.1), (0.24, 0.9, 0.14), "bois_sombre", 0.02)
    m.boite((qx, qy, 2.08), (1.3, 0.28, 0.24), "bois_sombre", 0.02)
    m.boite((qx, qy, 1.52), (0.95, 0.24, 0.16), "bois_sombre", 0.02)
    m.barre((qx, qy, 2.0), (qx, qy, 1.14), 0.075, "fer_forge", 9)
    m.boite((qx, qy, 1.08), (0.62, 0.48, 0.1), "bois_taille", 0.01)
    m.barre((qx - 0.1, qy, 1.36), (qx + 0.55, qy - 0.55, 1.4), 0.03, "bois_taille", 5)
    m.boite((qx, qy - 0.25, 0.84), (0.72, 1.6, 0.1), "bois_taille", 0.02)
    m.boite((qx, qy - 0.55, 0.92), (0.56, 0.66, 0.05), "lin")
    for (a, b) in ((-0.28, -0.95), (0.28, -0.95), (-0.28, 0.45), (0.28, 0.45)):
        m.boite((qx + a, qy + b, 0.4), (0.09, 0.09, 0.8), "bois_sombre")
    m.loft([[(ax - 0.9, 2.55 + e, 0.95), (ax + 0.5, 2.55 + e, 0.95), (ax + 0.5, 2.95 + e, 1.2), (ax - 0.9, 2.95 + e, 1.2)] for e in (0.0, 0.05)], "bois_taille")   # la casse
    for s in (-0.8, 0.4):
        m.boite((ax + s, 2.8, 0.5), (0.08, 0.5, 1.0), "bois_sombre")
    for (yy, n) in ((1.35, 5), (1.95, 5)):
        _feuilles(m, (ax - 1.1, yy), (ax + 1.35, yy), 2.2, n)
    for (a, b) in ((2.0, -3.3), (4.1, -3.0)):                                       # la corde de la cour
        m.barre((a, b, 0.0), (a, b, 2.05), 0.055, "bois_brut", 6)
    _feuilles(m, (2.0, -3.3), (4.1, -3.0), 1.95, 6)
    _coffre(m, 1.2, -2.75, 0.15, 0.85)
    for k in range(5):                                                              # livres empilés
        m.boite((1.15 + 0.03 * (k % 2), -2.75, 0.585 + 0.075 * k), (0.42, 0.3, 0.06), ("bois_sombre", "camp", "bois_taille")[k % 3], 0.01, 0.15 + 0.09 * (k % 3))
    _tonneau(m, 4.1, 3.85)
    _tonneau(m, 0.95, 4.2, 0.27, 0.7)
    _planches(m, -2.4, 4.25, 1.8, 3)


# --- Le chantier naval --------------------------------------------------------------------------------------------------

def _bordage(L, B, H, leve, plat=0.55, n=13):
    """Sections d'une coque de cogue, de la proue (-Y) à la poupe : pour chaque couple, les points du bord gauche au droit."""
    o = []
    for i in range(n):
        t = i / (n - 1) * 2 - 1
        e = max(0.03, 1 - abs(t) ** (2.4 if t < 0 else 3.2))
        b, zq = B * (0.1 + 0.9 * e), leve * abs(t) ** 2.6 * (1.15 if t < 0 else 0.9)
        zb = leve * 0.75 * max(0.0, abs(t) - 0.55) ** 1.4 * 1.6
        o.append((t * L * 0.5, b, zb, H + zq))
    return o


def _membrure(b, z0, z1, plat, k=7):
    """Un couple : du plat-bord gauche à la quille, puis au plat-bord droit."""
    pts = []
    for i in range(k + 1):
        u = i / k
        w = b * (plat * min(1.0, u * 2.2) + (1 - plat) * math.sin(u * math.pi * 0.5)) if u < 1 else b
        pts.append((w, z0 + (z1 - z0) * u ** 1.7))
    return [(-w, z) for (w, z) in reversed(pts)] + [(w, z) for (w, z) in pts[1:]]


def chantier_naval(m, d, r):
    """Cale en pente vers l'eau, une cogue à demi bordée, sa coque tenue par des étais ; grue, halle aux bois, brai."""
    p.sol(m, r, 6.7, 6.6, "terre_battue", irreg=0.05)
    # La halle, au fond : bois à couvert, étage du maître charpentier.
    x, y, W, D = -1.4, 4.7, 9.0, 3.0
    for i in range(5):
        for s in (-1, 1):
            _poteau(m, x - W * 0.5 + 0.25 + (W - 0.5) * i / 4, y + s * (D * 0.5 - 0.2), 0.0, 2.9, [(e, 0) for e in (-1, 1) if 0 <= i + e <= 4], 0.24, 0.6)
    for s in (-1, 1):
        m.boite((x, y + s * (D * 0.5 - 0.2), 3.0), (W + 0.2, 0.24, 0.24), "bois_sombre", 0.02)
        _pignon_x(m, x + s * W * 0.5, y, D, 3.1, 1.75, s, "bois_taille")
    m.boite((x, y + D * 0.5 - 0.15, 1.3), (W, 0.12, 2.4), "bois_taille")
    p.toit(m, x, y, W, D, 3.1, 1.75, "tuile_ocre", 0.45, 0.16, "X")
    for (a, b, l) in ((-4.0, 4.7, 2.8), (-0.9, 4.9, 2.6)):
        _planches(m, a, b, l, 9)
    for k in range(6):                                                              # grumes
        m.barre((1.0, 4.35 + 0.42 * (k % 3) + 0.21 * (k // 3), 0.24 + 0.38 * (k // 3)), (2.9, 4.35 + 0.42 * (k % 3) + 0.21 * (k // 3), 0.24 + 0.38 * (k // 3)), 0.2, "bois_brut", 8)
    # La cale : deux longrines vers l'eau, des traverses.
    for s in (-1, 1):
        m.barre((0.6 + s * 0.75, 2.7, 0.42), (0.6 + s * 0.75, -6.7, 0.02), 0.14, "bois_sombre", 6)
    for i in range(11):
        yy = 2.5 - 0.88 * i
        z = 0.36 - 0.038 * i
        m.boite((0.6, yy, max(0.06, z - 0.1)), (2.7, 0.2, 0.16), "bois_taille", 0.02)
    # La cogue en chantier : quille, étrave, couples nus, bordé jusqu'à mi-hauteur.
    L, B, H = 7.6, 1.55, 1.95
    S = _bordage(L, B, H, 0.75)
    cy, zk = -1.7, 0.62
    haut = lambda yy: zk - 0.045 * (2.7 - yy) * 0.5
    m.barre((0.6, cy - L * 0.5 + 0.2, haut(cy - L * 0.5)), (0.6, cy + L * 0.5 - 0.2, haut(cy + L * 0.5)), 0.13, "bois_sombre", 6)
    prof = []
    for (t, b, z0, z1) in S:
        M = _membrure(b, z0, z1, 0.55)
        prof.append([(0.6 + u, cy + t, haut(cy + t) + v) for (u, v) in M])
    n = len(prof[0])
    for i in range(1, len(prof) - 1):                                               # les couples
        for (a, b) in zip(prof[i], prof[i][1:]):
            m.barre(a, b, 0.055, "bois_taille", 4)
    for i in range(len(prof) - 1):                                                  # le bordé
        for j in range(n - 1):
            u = min(j, n - 2 - j) / (n * 0.5)
            if u < 0.42 and not (i < 2):
                continue
            q = [prof[i][j], prof[i][j + 1], prof[i + 1][j + 1], prof[i + 1][j]]
            c = [sum(v[k] for v in q) / 4 for k in range(3)]
            for s in (1, -1):
                m.face(q, "bois_sombre" if s > 0 else "bois_taille", (s * (c[0] - 0.6), 0.0, s * (c[2] - haut(c[1]) - 1.5)))
    for k in (0, -1):                                                               # étrave, étambot
        for (a, b) in zip(prof[k][: n // 2 + 1], prof[k][1: n // 2 + 1]):
            m.barre((0.6, a[1], a[2]), (0.6, b[1], b[2]), 0.11, "bois_sombre", 5)
    for j in (0, n - 1):                                                            # lisse
        for (a, b) in zip(prof, prof[1:]):
            m.barre(a[j], b[j], 0.07, "bois_sombre", 5)
    for i in range(1, 12, 2):                                                       # étais
        (yy, b, _z0, z1) = (cy + S[i][0], S[i][1], S[i][2], S[i][3])
        for s in (-1, 1):
            m.barre((0.6 + s * (b + 0.95), yy, 0.0), (0.6 + s * (b * 0.96), yy, haut(yy) + z1 * 0.72), 0.055, "bois_brut", 5)
    # Un échafaud le long du bord.
    for i in range(4):
        yy = -4.3 + 1.75 * i
        m.barre((3.35, yy, 0.0), (3.35, yy, 2.0), 0.055, "bois_brut", 5)
        m.barre((2.45, yy, 1.35), (3.4, yy, 1.35), 0.045, "bois_brut", 5)
    m.boite((2.98, -1.7, 1.43), (0.7, 5.7, 0.06), "bois_taille", 0.01)
    m.barre((3.6, 1.3, 0.0), (3.1, 1.1, 1.45), 0.04, "bois_taille", 5)
    m.barre((3.95, 1.0, 0.0), (3.45, 0.8, 1.45), 0.04, "bois_taille", 5)
    # La grue à bras, qui lève les bois.
    gx, gy = -3.7, -1.4
    m.boite((gx, gy, 0.16), (1.9, 1.9, 0.32), "moellons", 0.04)
    m.barre((gx, gy, 0.3), (gx, gy, 5.1), 0.17, "bois_sombre", 8)
    for (a, b) in ((0.8, 0.8), (-0.8, 0.8), (0.8, -0.8), (-0.8, -0.8)):
        m.barre((gx + a, gy + b, 0.32), (gx, gy, 1.7), 0.075, "bois_sombre", 5)
    m.barre((gx - 1.5, gy + 0.25, 3.7), (gx + 3.6, gy - 0.5, 5.75), 0.12, "bois_sombre", 6)
    m.barre((gx, gy, 3.2), (gx + 1.9, gy - 0.28, 5.0), 0.07, "bois_sombre", 5)
    m.barre((gx + 3.5, gy - 0.48, 5.68), (gx + 3.5, gy - 0.48, 3.35), 0.018, "corde", 4)
    m.barre((gx + 3.5 - 0.02, gy - 1.5, 3.28), (gx + 3.5, gy + 0.6, 3.32), 0.11, "bois_taille", 6)
    m.barre((gx - 1.4, gy + 0.24, 3.75), (gx - 1.4, gy + 0.24, 1.15), 0.016, "corde", 4)
    m.boite((gx - 1.4, gy + 0.24, 0.85), (0.7, 0.7, 0.6), "pierre_taille", 0.05)
    p.banniere(m, gx, gy - 0.2, 3.1, 0.6, 1.3)
    # Brai, cordages, pièces de charpente, tonneaux, ancre.
    m.revolution([(0.5, 0.0), (0.55, 0.3), (0.42, 0.32)], (-4.6, 1.5, 0.03), "moellons", 12)
    m.revolution([(0.2, 0.0), (0.38, 0.12), (0.42, 0.42), (0.36, 0.42), (0.3, 0.3)], (-4.6, 1.5, 0.45), "fer_forge", 12)
    m.cylindre((-4.6, 1.5, 0.78), 0.33, 0.03, "ombre", 12)
    for (a, b, q) in ((-2.4, 1.9, 0.42), (-2.9, 2.5, 0.36), (4.6, -3.8, 0.4)):
        for k in range(3):
            m.revolution([(q - 0.1, 0.0), (q, 0.06), (q - 0.1, 0.12), (q - 0.2, 0.06)], (a, b, 0.04 + 0.1 * k), "corde", 14)
    _planches(m, 5.2, 0.2, 3.2, 5, "Y")
    for k in range(4):                                                              # courbes qui attendent
        m.barre((-5.7, -3.6 + 0.35 * k, 0.12), (-4.9, -3.6 + 0.35 * k, 0.14), 0.07, "bois_taille", 5)
        m.barre((-5.7, -3.6 + 0.35 * k, 0.12), (-5.95, -3.6 + 0.35 * k, 0.85), 0.07, "bois_taille", 5)
    m.barre((-2.6, -4.4, 0.1), (-1.5, -5.1, 0.12), 0.05, "fer_forge", 6)
    m.barre((-1.75, -5.35, 0.12), (-1.25, -4.75, 0.12), 0.05, "fer_forge", 6)
    for (a, b) in ((4.9, 3.4), (5.5, 3.0), (5.3, 3.75)):
        _tonneau(m, a, b)
    for s in (-1, 1):                                                               # bittes, au bord de l'eau
        m.barre((0.6 + s * 2.6, -6.0, -0.2), (0.6 + s * 2.6, -6.0, 0.75), 0.13, "bois_brut", 8)


# --- L'université ----------------------------------------------------------------------------------------------------------

def universite(m, d, r):
    """La grande salle et ses hautes verrières, l'aile des études sur sa galerie d'arcades, la tour de l'horloge."""
    p.sol(m, r, 8.9, 8.7, "sol", irreg=0.05)
    _dallage(m, r, 8.1, 7.8, 1.35)
    # La grande salle : pierre, contreforts, verrières en arc brisé, flèche.
    x, y, W, D, h = 1.2, 4.4, 11.6, 5.2, 5.6
    f = y - D * 0.5
    m.boite((x, y, 0.2), (W + 0.4, D + 0.4, 0.4), "pierre_taille", 0.03)
    m.boite((x, y, h * 0.5), (W, D, h), "enduit_chaux", 0.02)
    m.boite((x, y, 0.75), (W + 0.1, D + 0.1, 1.1), "moellons", 0.03)
    m.boite((x, y, h), (W + 0.3, D + 0.3, 0.22), "pierre_taille", 0.03)
    pas = W / 5
    for i in range(6):
        for s in (-1, 1):
            q = x - W * 0.5 + pas * i
            m.boite((q, y + s * (D * 0.5 + 0.22), 1.6), (0.5, 0.75, 3.2), "pierre_taille", 0.03)
            m.boite((q, y + s * (D * 0.5 + 0.1), 3.9), (0.42, 0.5, 1.5), "pierre_taille", 0.03)
            m.revolution([(0.3, 0.0), (0.0, 0.75)], (q, y + s * (D * 0.5 + 0.12), 4.62), "pierre_taille", 4)
    for i in range(5):
        q = x - W * 0.5 + pas * (i + 0.5)
        for s in (-1, 1):
            if s < 0 and i == 2:
                continue
            _verriere(m, q, y + s * D * 0.5, 1.55, 1.25, 3.55, s)
    q = x - W * 0.5 + pas * 2.5                                                     # le portail
    m.boite((q, f - 0.25, 1.75), (2.1, 0.55, 3.5), "pierre_taille", 0.04)
    _pignon(m, q, f - 0.5, 2.1, 3.5, 1.35, -1, False, "pierre_taille")
    _arc(m, q, f - 0.53, 0.3, 1.35, 2.75)
    p.huis(m, (q, f - 0.53, 2.0, "X", 0.0, -1.0), 0.0, 1.05, 1.75, "bois_taille", "bois_sombre", 0.07, z=0.3, bord=0.05)
    m.revolution([(0.0, -0.05), (0.3, -0.05), (0.33, 0.0), (0.3, 0.05), (0.0, 0.05)], (q, f - 0.58, 4.0), "bronze", 16, "Y")
    for s in (-1, 1):
        p.banniere(m, q + s * 1.72, f - 0.62, 3.0, 0.5, 1.7)
        m.boite((q + s * 0.0, f - 0.95 - 0.35 * (s + 1), 0.22 - 0.08 * (s + 1)), (2.3 + 0.35 * (s + 1), 0.6, 0.16), "pierre_taille", 0.03)
    ht = 4.1
    for s in (-1, 1):
        _pignon_x(m, x + s * W * 0.5, y, D, h, ht + 0.35, s, "enduit_chaux")
        for e in (-1, 1):
            m.barre((x + s * W * 0.5, y + e * (D * 0.5 + 0.1), h + 0.1), (x + s * W * 0.5, y, h + ht + 0.5), 0.13, "pierre_taille", 4)
        _epi(m, x + s * W * 0.5, y, h + ht + 0.5, 0.8)
    p.toit(m, x, y, W - 0.3, D, h, ht, "ardoise", 0.3, 0.16, "X")
    zf = h + ht                                                                     # la flèche
    m.boite((x, y, zf + 0.35), (0.95, 0.95, 1.1), "bois_sombre", 0.02)
    m.revolution([(0.78, 0.0), (0.42, 0.7), (0.0, 3.0)], (x, y, zf + 0.85), "ardoise", 8)
    _epi(m, x, y, zf + 3.8, 0.8)
    # L'aile des études, en retour sur la cour : galerie d'arcades, étage à pans de bois.
    ax, ay, aw, ad = -5.7, -1.6, 4.2, 9.6
    gal = ax + aw * 0.5
    m.boite((ax - 0.7, ay, 1.45), (aw - 1.4, ad, 2.9), "moellons", 0.03)
    n = 5
    for i in range(n + 1):
        yy = ay - ad * 0.5 + 0.2 + (ad - 0.4) * i / n
        m.boite((gal - 0.2, yy, 0.22), (0.5, 0.5, 0.44), "pierre_taille", 0.03)
        m.cylindre((gal - 0.2, yy, 1.25), 0.15, 1.7, "pierre_taille", 9)
        m.boite((gal - 0.2, yy, 2.12), (0.46, 0.46, 0.16), "pierre_taille", 0.03)
    for i in range(n):                                                              # arcs brisés entre les colonnes
        y0 = ay - ad * 0.5 + 0.2 + (ad - 0.4) * i / n
        y1 = y0 + (ad - 0.4) / n
        c, R = (y0 + y1) * 0.5, (y1 - y0) * 0.5
        pts = [(y0, 2.2)] + [(c - R * math.cos(math.pi * k / 10), 2.2 + 0.72 * math.sin(math.pi * k / 10) ** 0.8) for k in range(1, 10)] + [(y1, 2.2)]
        for (a, b) in zip(pts, pts[1:]):
            for s in (-1, 1):
                m.face([(gal - 0.2 + s * 0.15, a[0], a[1]), (gal - 0.2 + s * 0.15, b[0], b[1]), (gal - 0.2 + s * 0.15, b[0], 3.0), (gal - 0.2 + s * 0.15, a[0], 3.0)], "pierre_taille", (s, 0, 0))
            m.face([(gal - 0.35, *a), (gal - 0.05, *a), (gal - 0.05, *b), (gal - 0.35, *b)], "pierre_taille", (0, c - (a[0] + b[0]) * 0.5, -1.0))
    m.boite((ax, ay, 0.1), (aw + 0.2, ad + 0.2, 0.2), "pierre_taille", 0.03)
    for i in range(n):
        yy = ay - ad * 0.5 + 0.2 + (ad - 0.4) * (i + 0.5) / n
        M = (ax + 0.0, ay, ad, "Y", 1.0, 0.0)
        if i in (1, 3):
            p.huis(m, M, yy - ay, 0.85, 1.85, "bois_taille", "pierre_taille", 0.14, z=0.2, bord=0.13)
        else:
            p.fen(m, M, yy - ay, 1.0, 0.7, 1.1, "pierre_taille", ep=0.12, bord=0.11, croix=(1, 2), piece=i * 3)
    _pans(m, ax, ay, aw + 0.1, ad + 0.1, 3.0, 2.1, 1.05)
    A = cotes(ax, ay, aw + 0.1, ad + 0.1)
    for t in _baies(ad, 1.05, (0, 2, 4, 6, 8)):
        for k in (2, 3):
            p.fen(m, A[k], t, 3.65, 0.62, 1.05, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=(k + int(t * 2)) % 16)
    for t in _baies(aw, 1.05, (1, 2)):
        p.fen(m, A[0], t, 3.65, 0.62, 1.05, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=7)
    p.fen(m, (ax - 0.7, ay - ad * 0.5, 2.8, "X", 0.0, -1.0), 0.0, 1.0, 0.9, 1.2, "pierre_taille", ep=0.13, bord=0.13, croix=(1, 2), piece=11)
    _pignon(m, ax, ay - ad * 0.5 - 0.05, aw + 0.1, 5.1, 2.7, -1)
    _pignon(m, ax, ay + ad * 0.5 + 0.05, aw + 0.1, 5.1, 2.7, 1)
    p.toit(m, ax, ay, aw + 0.1, ad + 0.1, 5.1, 2.7, "ardoise", 0.32, 0.16, "Y")
    _rives(m, ax, ay, aw + 0.1, ad + 0.1, 5.1, 2.7, 0.32)
    _cheminee(m, ax - 0.9, ay + 1.4, 6.2, 8.5, 0.65)
    # La tour de l'horloge, à l'angle des deux.
    tx, ty, tw, th = -5.6, 5.0, 2.9, 9.4
    m.boite((tx, ty, th * 0.5), (tw, tw, th), "moellons", 0.03)
    _chaines(m, tx, ty, tw, tw, 0.0, th)
    for z in (3.2, 6.3, th):
        m.boite((tx, ty, z), (tw + 0.24, tw + 0.24, 0.2), "pierre_taille", 0.03)
    T = cotes(tx, ty, tw, tw)
    for k in (0, 1, 2, 3):
        p.fen(m, T[k], 0.0, 6.75, 0.5, 1.25, "pierre_taille", "ombre", 0.14, 0.12, (0, 0))
    m.revolution([(0.0, -0.06), (0.62, -0.06), (0.68, 0.0), (0.62, 0.04), (0.0, 0.04)], (tx, ty - tw * 0.5 - 0.04, 8.65), "bronze", 20, "Y")
    m.barre((tx, ty - tw * 0.5 - 0.13, 8.65), (tx, ty - tw * 0.5 - 0.13, 9.1), 0.03, "ombre", 4)
    m.barre((tx, ty - tw * 0.5 - 0.13, 8.65), (tx + 0.3, ty - tw * 0.5 - 0.13, 8.5), 0.03, "ombre", 4)
    b0 = [(tx + a * (tw * 0.5 + 0.32), ty + b * (tw * 0.5 + 0.32), th + 0.06) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        u, v = b0[i], b0[(i + 1) % 4]
        m.face([u, v, (tx, ty, th + 4.2)], "ardoise", ((u[0] + v[0]) * 0.5 - tx, (u[1] + v[1]) * 0.5 - ty, 0.5))
    m.face(b0, "bois_sombre", (0, 0, -1))
    _epi(m, tx, ty, th + 4.1, 0.95)
    # La cour : la chaire de plein air et ses bancs, un arbre, le puits.
    for i in range(3):
        for s in (-1, 1):
            m.boite((2.3 + s * 1.25, -3.1 - 1.05 * i, 0.4), (1.9, 0.34, 0.08), "bois_taille", 0.02)
            for e in (-0.75, 0.75):
                m.boite((2.3 + s * 1.25 + e, -3.1 - 1.05 * i, 0.2), (0.1, 0.3, 0.34), "bois_sombre")
    m.boite((2.3, -1.35, 0.35), (1.5, 1.2, 0.7), "pierre_taille", 0.04)
    m.boite((2.3, -0.65, 0.2), (0.9, 0.5, 0.4), "pierre_taille", 0.03)
    m.boite((2.3, -1.8, 1.05), (0.6, 0.4, 0.8), "bois_sombre", 0.03)
    m.loft([[(2.3 + q, -2.1, 1.42), (2.3 + q, -1.6, 1.72), (2.3 + q, -1.6, 1.66), (2.3 + q, -2.1, 1.36)] for q in (-0.38, 0.38)], "bois_taille")
    for s in (-1, 1):                                                               # le livre ouvert
        m.face([(2.3, -2.06, 1.47), (2.3 + s * 0.28, -2.06, 1.46), (2.3 + s * 0.28, -1.68, 1.69), (2.3, -1.68, 1.7)], "lin", (0, -0.4, 1))
    m.barre((6.6, -2.6, 0.0), (6.7, -2.5, 2.1), 0.2, "ecorce", 8, 0.13)
    for i in range(7):
        q = p.pol(6.7, -2.5, 0.85, 51 * i)
        m.boule((*q, 2.75 + 0.3 * (i % 2)), 0.78, "feuillage", 1, (1, 1, 0.8), 0.2, r)
    m.boule((6.7, -2.5, 3.5), 0.95, "feuillage_clair", 1, (1, 1, 0.8), 0.2, r)
    m.revolution([(1.05, 0.0), (1.05, 0.42), (0.85, 0.44), (0.85, 0.2)], (6.65, -2.55, 0.05), "pierre_taille", 14)
    _puits(m, -1.6, -5.4, 0.7)
    _muret(m, (0.4, -7.1), (4.4, -7.1), 0.7)
    _coffre(m, -2.7, -2.6, 0.3, 0.8)


def _verriere(m, x, y, l, z, h, s):
    """Haute fenêtre en arc brisé, vers s : vitre, meneau, claveaux."""
    R = l * 0.98
    pts = [(R - l * 0.5 + R * math.cos(math.pi - math.acos((R - l * 0.5) / R) * i / 6), R * math.sin(math.pi - math.acos((R - l * 0.5) / R) * i / 6)) for i in range(7)]
    zi = z + h - pts[-1][1]
    tour = [(-l * 0.5, z)] + [(a, zi + b) for (a, b) in pts]
    tour += [(-a, b) for (a, b) in reversed(tour[:-1])]
    q = y + s * 0.02
    uv = [((a / l + 0.5) * 0.24 + 0.005, (b - z) / h * 0.24 + 0.255) for (a, b) in tour]
    m.face([(x + a, q, b) for (a, b) in tour], "vitre_fenetre", (0, s, 0), uv)
    for (a, b) in zip(tour, tour[1:] + tour[:1]):
        m.barre((x + a[0], q, a[1]), (x + b[0], q, b[1]), 0.11, "pierre_taille", 4)
    m.barre((x, q, z), (x, q, zi + 0.25), 0.055, "pierre_taille", 4)
    for e in (-1, 1):
        m.barre((x, q, zi + 0.2), (x + e * l * 0.3, q, zi + 0.75), 0.045, "pierre_taille", 4)
    for k in (0.33, 0.66):
        m.barre((x - l * 0.5, q, z + (zi - z) * k), (x + l * 0.5, q, z + (zi - z) * k), 0.028, "fer_forge", 4)


# --- Le navire marchand ---------------------------------------------------------------------------------------------------------

MAT = 0.35                      # le pied du mât, sur le pont : dessin.gd le couche sous les ponts


def navire(m, d, r):
    """Cogue : l'eau est à l'origine, la proue vers -Y. Coque à clins, châteaux avant et arrière, gouvernail, cargaison."""
    L, B, H, z0 = 9.2, 1.62, 1.75, -0.62
    S = _bordage(L, B, H, 0.95, n=15)
    prof = [[(u, t, z0 + v) for (u, v) in _membrure(b, a, c, 0.55, 6)] for (t, b, a, c) in S]
    n = len(prof[0])
    for i in range(len(prof) - 1):
        for j in range(n - 1):
            q = [prof[i][j], prof[i][j + 1], prof[i + 1][j + 1], prof[i + 1][j]]
            c = [sum(v[k] for v in q) / 4 for k in range(3)]
            for s in (1, -1):
                m.face(q, "bois_sombre" if min(j, n - 2 - j) == 0 else "bois_taille", (s * c[0], 0.0, s * (c[2] - z0 - 1.2)))
    for j in (0, 1, 2, n - 3, n - 2, n - 1):                                        # clins et lisse
        for (a, b) in zip(prof, prof[1:]):
            m.barre(a[j], b[j], 0.075 if j in (0, n - 1) else 0.045, "bois_sombre", 5)
    for k in (0, -1):
        c = prof[k]
        m.barre((0, c[0][1], c[n // 2][2] - 0.05), (0, c[0][1] + (-0.35 if k == 0 else 0.12), c[0][2] + (0.55 if k == 0 else 0.25)), 0.11, "bois_sombre", 6)
    zp = z0 + 1.35                                                                  # le pont
    m.face([(-S[i][1] * 0.86, S[i][0], zp) for i in range(1, 14)] + [(S[i][1] * 0.86, S[i][0], zp) for i in range(13, 0, -1)], "bois_taille", (0, 0, 1))
    for i in range(9):                                                              # bancs et baux
        t = -3.2 + 0.8 * i
        m.boite((0, t, zp + 0.03), (2.4 * (1 - (abs(t) / 5.2) ** 2.4), 0.09, 0.05), "bois_sombre")
    for (yy, l, w, zc, h) in ((3.35, 2.1, 2.5, 1.55, 0.62), (-3.3, 1.5, 1.95, 1.7, 0.5)):   # châteaux crénelés
        m.boite((0, yy, z0 + zc + 0.55), (w, l, 0.1), "bois_taille", 0.02)
        for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            m.boite((a * (w * 0.5 - 0.1), yy + b * (l * 0.5 - 0.1), z0 + zc + 0.15), (0.13, 0.13, 0.85), "bois_sombre")
        for c in cotes(0, yy, w, l):
            commun._piece_sur_cote(m, c, 0, z0 + zc + 0.78, c[2], 0.36, 0.03, 0.06, "bois_sombre")
            k = max(2, int(c[2] / 0.5))
            for i in range(k):
                commun._piece_sur_cote(m, c, -c[2] * 0.5 + c[2] * (i + 0.5) / k, z0 + zc + 1.06, c[2] / k * 0.55, 0.22, 0.03, 0.06, "camp" if i % 2 == 0 else "bois_taille")
    m.boite((0, 4.72, z0 + 0.95), (0.09, 0.42, 1.9), "bois_sombre", 0.02)            # gouvernail, barre
    m.barre((0, 4.7, z0 + 1.85), (0, 3.5, z0 + 2.65), 0.05, "bois_taille", 5)
    for (x, y, q) in ((-0.55, 1.5, 0.3), (0.05, 1.7, 0.31), (0.6, 1.45, 0.29), (-0.3, 0.95, 0.27), (0.35, 1.0, 0.28)):
        _sac(m, r, x, y, zp, q)
    for (x, y) in ((-0.6, -0.9), (0.05, -1.1), (0.65, -0.85), (-0.3, -1.55), (0.4, -1.6)):
        _tonneau(m, x, y, 0.27, 0.7, zp)
    _coffre(m, 0.75, 0.25, 1.4, 0.8, zp)
    _ballot(m, -0.8, 0.3, zp + 0.15, 0.8, "camp", 1.5)
    _ballot(m, -0.52, 0.32, zp + 0.15, 0.8, "lin", 1.5)
    m.revolution([(0.2, 0.0), (0.3, 0.06), (0.2, 0.12), (0.1, 0.06)], (0.0, -2.35, zp), "corde", 12)
    m.barre((0.0, MAT - 0.05, zp - 0.1), (0.0, MAT - 0.05, zp + 0.55), 0.17, "bois_sombre", 8)
    for s in (-1, 1):                                                               # écu du joueur, à la proue
        m.boite((s * 0.62, -3.9, z0 + 1.7), (0.05, 0.42, 0.5), "camp", 0.02, s * 0.42)


def voilure(m, d, r):
    """Le mât et sa voile, le pied à l'origine : vergue, voile gonflée vers la proue, hune, haubans, flamme."""
    m.barre((0, 0, 0), (0, 0, 7.4), 0.13, "bois_taille", 9, 0.07)
    m.barre((-2.3, -0.18, 6.0), (2.3, -0.18, 6.0), 0.075, "bois_sombre", 6)
    nx, nz = 8, 6
    P = lambda i, k, s=1: (-2.15 + 4.3 * i / nx, -0.24 + 0.02 * s - 0.75 * math.sin(math.pi * k / nz * 0.92) * (0.55 + 0.45 * math.sin(math.pi * i / nx)), 5.95 - 4.0 * k / nz)
    for i in range(nx):
        for k in range(nz):
            for s in (1, -1):                                                       # une épaisseur : sans elle, Godot efface la voile de loin
                q = [P(i, k, s), P(i + 1, k, s), P(i + 1, k + 1, s), P(i, k + 1, s)]
                m.face(q, "camp" if (i // 2) % 2 else "lin", (0, s, 0.1))
    for i in (0, nx):                                                               # écoutes
        m.barre(P(i, nz), ((-1.35 if i == 0 else 1.35), 1.7, 0.2), 0.014, "corde", 4)
    m.revolution([(0.2, 0.0), (0.42, 0.12), (0.46, 0.55), (0.4, 0.55), (0.36, 0.16)], (0, 0, 6.35), "bois_sombre", 10)
    for s in (-1, 1):
        for y in (0.35, 0.85, 1.3):
            m.barre((s * 0.08, 0.02, 6.35), (s * 1.42, y, 0.3), 0.014, "corde", 4)
    m.barre((0, 0, 6.5), (0, -4.6, 0.95), 0.014, "corde", 4)
    m.barre((0, 0, 6.5), (0, 3.6, 1.0), 0.014, "corde", 4)
    for s in (-1, 1):
        m.face([(0, 0.02 * s, 7.4), (0, 0.02 * s, 7.05), (0.1, 1.3, 7.18)], "camp", (s, 0, 0))

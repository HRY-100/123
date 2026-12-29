# Âge VI, Révolution industrielle : ce qui roule et ce qui tourne. La locomotive, son tender, la voiture des voyageurs et
# le wagon ; leurs roues motrices et leurs bielles, que le jeu fait tourner ; la voie, par longueurs de 2 m ; le camion à
# pétrole et ses roues ; les molettes de la mine, le balancier du puits ; le pétrole qui affleure, et les barils d'un
# contrat. L'avant vers -Y. Sur la voie, le dessus du rail est à RAIL m du sol.

import math

import commun
import pieces as p
from age04_batir import _ballot, _coffre
from age04_ville import _tonneau
from age05_industrie import _cordes
from commun import cotes

METAL, OR, FER, PEINT, BLANC = "metal_sombre", "bronze", "fer_forge", "volet", "menuiserie"
ROUGE = "enduit_rouge"
RAIL = 0.34                            # m ; mêmes nombres dans bench/ages/dessin.gd
ECART = 0.74                           # du milieu de la voie à un rail
MOTRICE = 0.82                         # rayon des roues motrices
MANIVELLE = 0.3


def _roue_de_fer(m, x, y, z, R, s, rayons=12, mat=FER, ep=0.12):
    """Roue de wagon ou de locomotive : bandage, boudin, rayons, moyeu. s : de quel côté est le dehors."""
    N = 20
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        (ca, sa, cb, sb) = (math.cos(a), math.sin(a), math.cos(b), math.sin(b))
        k = 0.86
        e = ep * 0.5
        F = lambda u, r1, ca_, sa_: (x + u, y + r1 * ca_, z + r1 * sa_)
        m.loft([[F(-e, R, c, q), F(e, R, c, q), F(e, R * k, c, q), F(-e, R * k, c, q)] for (c, q) in ((ca, sa), (cb, sb))], METAL, False, False)
        m.face([F(-s * e, R + 0.035, ca, sa), F(-s * e, R + 0.035, cb, sb), F(-s * e, R * 0.9, cb, sb), F(-s * e, R * 0.9, ca, sa)], METAL, (-s, 0, 0))
        m.face([F(-s * e * 0.7, R + 0.035, ca, sa), F(-s * e * 0.7, R + 0.035, cb, sb), F(-s * e * 0.7, R * 0.9, cb, sb), F(-s * e * 0.7, R * 0.9, ca, sa)], METAL, (s, 0, 0))
    for i in range(rayons):
        a = 2 * math.pi * i / rayons
        m.barre((x, y + R * 0.12 * math.cos(a), z + R * 0.12 * math.sin(a)), (x, y + R * 0.9 * math.cos(a), z + R * 0.9 * math.sin(a)), R * 0.055, mat, 5)
    m.cylindre((x, y, z), R * 0.2, ep * 1.7, mat, 12, axe="X")


def _petite_roue(m, y, R=0.42):
    for s in (-1, 1):
        x = s * ECART
        m.cylindre((x, y, RAIL + R), R, 0.1, METAL, 16, axe="X")
        m.cylindre((x - s * 0.05, y, RAIL + R), R + 0.035, 0.03, METAL, 16, axe="X")
        m.cylindre((x + s * 0.055, y, RAIL + R), R * 0.72, 0.02, "ombre", 14, axe="X")
        for i in range(8):
            a = math.pi * i / 4
            m.barre((x + s * 0.06, y, RAIL + R), (x + s * 0.06, y + R * 0.72 * math.cos(a), RAIL + R + R * 0.72 * math.sin(a)), 0.024, ROUGE, 4)
        m.cylindre((x + s * 0.07, y, RAIL + R), 0.09, 0.06, FER, 9, axe="X")
    m.barre((-ECART, y, RAIL + R), (ECART, y, RAIL + R), 0.055, FER, 6)


def _tampons(m, y, s, z=RAIL + 0.92):
    """La traverse, ses deux tampons, le crochet. s : 1 vers l'arrière, −1 vers l'avant."""
    m.boite((0, y, z), (2.5, 0.14, 0.34), "camp", 0.02)
    for e in (-1, 1):
        m.barre((e * 0.86, y, z), (e * 0.86, y + s * 0.24, z), 0.06, FER, 7)
        m.cylindre((e * 0.86, y + s * 0.27, z), 0.19, 0.05, METAL, 12, axe="Y")
    m.barre((0, y, z), (0, y + s * 0.2, z - 0.02), 0.045, FER, 5)
    m.sphere((0, y + s * 0.2, z - 0.05), 0.07, FER, 6, 4)


def _fanal(m, x, y, z, s=-1):
    m.boite((x, y, z), (0.2, 0.2, 0.26), FER, 0.02)
    m.cylindre((x, y + s * 0.12, z), 0.085, 0.05, OR, 10, axe="Y")
    m.cylindre((x, y + s * 0.14, z), 0.07, 0.04, "lumiere_chaude", 10, axe="Y")
    m.revolution([(0.07, 0.0), (0.05, 0.08), (0.08, 0.1), (0.0, 0.15)], (x, y, z + 0.13), FER, 7)


def locomotive(m, d, r):
    """La machine : longue chaudière peinte et ses cercles de laiton, haute cheminée, dôme de cuivre, abri du mécanicien. Sans
    ses roues motrices ni ses bielles. 7,6 m de long."""
    z = RAIL
    for s in (-1, 1):                                                                # le châssis, le marchepied
        m.boite((s * 0.52, -0.1, z + 0.92), (0.07, 7.3, 0.42), ROUGE)
        m.boite((s * 1.08, 0.35, z + 1.34), (0.46, 5.7, 0.06), METAL, 0.01)
        for (y, l) in ((0.2, 1.0), (2.1, 1.0)):                                              # les couvre-roues
            n = 8
            q = lambda i, R: (y - R * math.cos(math.pi * (0.12 + 0.76 * i / n)), z + MOTRICE + R * math.sin(math.pi * (0.12 + 0.76 * i / n)))
            m.loft([[(s * 0.88, *q(i, 0.92)), (s * 1.14, *q(i, 0.92)), (s * 1.14, *q(i, 0.97)), (s * 0.88, *q(i, 0.97))] for i in range(n + 1)], PEINT)
        # Le cylindre, sa tige, la glissière.
        m.cylindre((s * 1.08, -2.4, z + MOTRICE - 0.05), 0.27, 0.95, PEINT, 14, axe="Y")
        for y in (-2.9, -1.9):
            m.cylindre((s * 1.08, y, z + MOTRICE - 0.05), 0.29, 0.07, OR, 14, axe="Y")
        m.boite((s * 0.98, -2.4, z + MOTRICE + 0.3), (0.3, 0.8, 0.26), METAL, 0.03)
        for e in (-0.09, 0.09):
            m.boite((s * 1.08, -1.25, z + MOTRICE - 0.05 + e), (0.07, 1.25, 0.04), METAL)
        m.barre((s * 0.72, -2.4, z + 1.2), (s * 0.55, -2.75, z + 1.6), 0.09, METAL, 7)
        # Rampe, marchepied, tuyaux.
        m.barre((s * 0.86, -3.1, z + 2.3), (s * 0.86, 1.15, z + 2.3), 0.022, OR, 5)
        for y in (-3.0, -1.6, -0.2, 1.0):
            m.barre((s * 0.72, y, z + 2.24), (s * 0.86, y, z + 2.3), 0.016, OR, 4)
        for k in (0.35, 0.72):
            m.boite((s * 1.12, 2.95, z + k), (0.34, 0.36, 0.04), FER)
        for e in (-0.17, 0.17):
            m.barre((s * 1.24, 2.95 + e, z + 0.35), (s * 1.24, 2.95 + e, z + 1.3), 0.016, FER, 4)
        m.barre((s * 1.32, 1.28, z + 1.4), (s * 1.32, 1.28, z + 2.5), 0.02, OR, 5)
        m.barre((s * 1.32, 2.72, z + 1.4), (s * 1.32, 2.72, z + 2.5), 0.02, OR, 5)
    m.boite((0, 2.35, z + 1.33), (2.6, 2.0, 0.08), METAL)
    # Chaudière, boîte à fumée, cheminée, dôme, soupape, sifflet.
    c = z + 2.02
    m.revolution([(0.66, 0.0), (0.7, 0.02), (0.7, 4.1), (0.0, 4.1)], (0, -2.85, c), PEINT, 20, "Y")
    m.revolution([(0.0, -0.06), (0.42, -0.06), (0.58, 0.0), (0.72, 0.03), (0.74, 0.1), (0.74, 0.86), (0.7, 0.9)], (0, -3.6, c), METAL, 20, "Y")
    m.cylindre((0, -3.66, c), 0.07, 0.1, OR, 9, axe="Y")
    for a in (0.6, 2.6):
        m.barre((0, -3.7, c), (0.3 * math.cos(a), -3.72, c + 0.3 * math.sin(a)), 0.018, OR, 4)
    for i in range(10):
        a = 2 * math.pi * i / 10
        m.sphere((0.64 * math.cos(a), -3.6, c + 0.64 * math.sin(a)), 0.03, FER, 5, 4)
    for y in (-2.7, -1.75, -0.8, 0.15, 1.1):
        m.cylindre((0, y, c), 0.717, 0.06, OR, 20, axe="Y")
    m.revolution([(0.34, 0.0), (0.25, 0.12), (0.19, 0.2), (0.19, 0.95), (0.23, 1.0), (0.31, 1.3), (0.29, 1.36), (0.2, 1.36), (0.18, 1.0)], (0, -3.2, c + 0.62), METAL, 16)
    m.cylindre((0, -3.2, c + 1.93), 0.315, 0.07, "cuivre", 16)
    m.revolution([(0.46, 0.0), (0.36, 0.1), (0.35, 0.42), (0.27, 0.62), (0.12, 0.72), (0.0, 0.74)], (0, -1.3, c + 0.6), "cuivre", 16)
    m.revolution([(0.26, 0.0), (0.2, 0.08), (0.18, 0.3), (0.22, 0.34), (0.0, 0.38)], (0, 0.4, c + 0.64), OR, 12)
    for x in (-0.07, 0.07):
        m.barre((x, 0.4, c + 0.95), (x, 0.4, c + 1.25), 0.03, OR, 6)
    m.barre((0.32, 0.95, c + 0.6), (0.32, 0.95, c + 0.95), 0.03, OR, 6)
    m.boite((0, 0.95, z + 1.35), (0.96, 1.3, 1.1), PEINT, 0.03)                             # le foyer
    m.boite((0, 1.3, z + 1.6), (0.7, 0.05, 0.4), "braise")
    # L'abri : devant percé de deux hublots, côtés échancrés, toit cintré.
    a, b, h = 1.25, 3.2, z + 3.55
    for s in (-1, 1):
        m.boite((s * 1.24, (a + b) * 0.5 - 0.0, z + 1.86), (0.07, b - a, 1.02), PEINT)
        m.boite((s * 1.24, a + 0.16, z + 2.95), (0.07, 0.32, 1.2), PEINT)
        m.boite((s * 1.24, b - 0.05, z + 2.95), (0.07, 0.1, 1.2), PEINT)
        m.boite((s * 1.285, (a + b) * 0.5, z + 1.86), (0.02, b - a - 0.3, 0.72), OR)
        m.boite((s * 1.29, (a + b) * 0.5, z + 1.86), (0.02, b - a - 0.4, 0.62), PEINT)
        m.cylindre((s * 0.82, a - 0.04, z + 2.98), 0.22, 0.05, OR, 14, axe="Y")
        m.cylindre((s * 0.82, a - 0.06, z + 2.98), 0.18, 0.05, "vitre", 14, axe="Y")
    m.boite((0, a, z + 2.45), (2.5, 0.07, 2.2), PEINT)
    n = 8
    g = [(-1.42 + 2.84 * i / n, h + 0.26 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(x, y, q) for (x, q) in g] + [(x, y, q - 0.07) for (x, q) in reversed(g)] for y in (a - 0.2, b + 0.35)], METAL)
    m.boite((0, a + 0.16, z + 2.1), (1.5, 0.2, 1.0), METAL, 0.03)                            # les manomètres, les leviers
    for (x, q) in ((-0.4, 2.45), (0.0, 2.55), (0.4, 2.45)):
        m.cylindre((x, a + 0.28, z + q), 0.09, 0.04, OR, 10, axe="Y")
    m.barre((0.7, a + 0.5, z + 1.4), (0.7, a + 0.65, z + 2.3), 0.025, FER, 5)
    for y in (-2.95, -1.75):
        _petite_roue(m, y)
    m.boite((0, -2.35, z + 0.5), (0.9, 1.6, 0.12), FER)
    _tampons(m, -3.62, -1)
    for s in (-1, 1):
        m.barre((s * 0.72, -3.6, z + 0.8), (s * 0.74, -3.72, z + 0.12), 0.04, FER, 5)        # les chasse-pierres
        _fanal(m, s * 0.95, -3.6, z + 1.24)
    _fanal(m, 0.0, -3.72, c + 0.95)
    m.boite((0, 3.55, z + 1.33), (1.5, 0.5, 0.05), METAL)                                    # la passerelle du tender


def loco_roue(m, d, r):
    """Un essieu moteur : le jeu le fait tourner autour de X."""
    for s in (-1, 1):
        _roue_de_fer(m, s * ECART, 0, 0, MOTRICE, s, 14, ROUGE)
        a = math.pi                                                                  # le contrepoids, en face de la manivelle
        g = [(s * (ECART + 0.05), MOTRICE * k * math.sin(a + t), MOTRICE * k * math.cos(a + t)) for (k, ts) in ((0.84, (-0.7, -0.35, 0.0, 0.35, 0.7)), (0.5, (0.6, 0.0, -0.6))) for t in ts]
        m.face(g, ROUGE, (s, 0, 0))
        m.barre((s * ECART, 0, MANIVELLE), (s * (ECART + 0.3), 0, MANIVELLE), 0.06, METAL, 8)
        m.cylindre((s * (ECART + 0.09), 0, MANIVELLE), 0.12, 0.08, ROUGE, 10, axe="X")
    m.barre((-ECART, 0, 0), (ECART, 0, 0), 0.08, FER, 8)


def loco_bielle(m, d, r):
    """Les deux bielles d'accouplement, entre les deux essieux moteurs (1,9 m) : le jeu les fait suivre la manivelle."""
    for s in (-1, 1):
        x = s * (ECART + 0.22)
        m.boite((x, 0, 0), (0.05, 1.9, 0.13), METAL, 0.01)
        m.boite((x + s * 0.03, 0, 0), (0.012, 1.6, 0.05), "ombre")
        for y in (-0.95, 0.95):
            m.cylindre((x, y, 0), 0.13, 0.08, METAL, 12, axe="X")
            m.cylindre((x + s * 0.045, y, 0), 0.07, 0.03, OR, 10, axe="X")


def _bogie(m, y, e=0.62):
    """Deux essieux dans leur châssis."""
    for s in (-1, 1):
        _petite_roue(m, y + s * e, 0.4)
        m.boite((s * 0.92, y, RAIL + 0.42), (0.09, 2 * e + 0.7, 0.2), FER, 0.02)
        for q in (-e, e):
            m.boite((s * 0.98, y + q, RAIL + 0.42), (0.12, 0.26, 0.3), METAL, 0.02)
        for i in range(4):
            m.boite((s * 0.98, y, RAIL + 0.3 + 0.06 * i), (0.08, 0.7 - 0.14 * i, 0.04), METAL)
    m.boite((0, y, RAIL + 0.55), (1.7, 0.34, 0.16), FER)


def tender(m, d, r):
    """Le charbon et l'eau de la machine. 4,2 m de long."""
    z = RAIL
    for y in (-1.25, 0.0, 1.25):
        _petite_roue(m, y, 0.46)
    for s in (-1, 1):
        m.boite((s * 0.95, 0, z + 0.8), (0.08, 3.9, 0.36), ROUGE)
        for y in (-1.25, 0.0, 1.25):
            m.boite((s * 1.0, y, z + 0.5), (0.1, 0.3, 0.4), METAL, 0.02)
        m.boite((s * 1.22, 0.05, z + 1.66), (0.07, 3.8, 1.3), PEINT)
        m.boite((s * 1.265, 0.05, z + 1.66), (0.02, 3.4, 0.9), OR)
        m.boite((s * 1.27, 0.05, z + 1.66), (0.02, 3.3, 0.8), PEINT)
        m.barre((s * 1.22, -1.85, z + 2.34), (s * 1.22, 1.95, z + 2.34), 0.045, OR, 6)
    m.boite((0, 0.05, z + 1.02), (2.5, 3.9, 0.1), METAL)
    m.boite((0, 1.92, z + 1.66), (2.5, 0.07, 1.3), PEINT)
    m.boite((0, 1.15, z + 1.95), (2.38, 1.5, 0.7), PEINT)
    m.cylindre((0, 1.4, z + 2.36), 0.24, 0.12, METAL, 12)
    m.boite((0, -0.65, z + 1.6), (2.36, 2.1, 1.0), "charbon")
    for i in range(80):
        (x, y) = (r.uniform(-1.05, 1.05), r.uniform(-1.6, 0.5))
        k = 1.0 - (x / 1.2) ** 2
        p.rocher(m, r, (x, y, z + 2.08 + 0.42 * k * (0.5 + 0.5 * min(1.0, (y + 1.8)))), r.uniform(0.1, 0.19), "charbon", (1.0, 1.0, 0.8), False, 0.4)
    _tampons(m, 2.02, 1)
    for s in (-1, 1):
        _fanal(m, s * 0.95, 1.98, z + 1.36, 1)


def voiture(m, d, r):
    """La voiture des voyageurs : caisse de bois peinte, dix fenêtres éclairées, plate-formes aux deux bouts, toit cintré. 7,2 m."""
    z = RAIL
    L = 5.9
    m.boite((0, 0, z + 0.82), (2.3, 7.0, 0.16), FER)
    for y in (-2.3, 2.3):
        _bogie(m, y)
    m.boite((0, 0, z + 1.42), (2.6, L, 1.05), PEINT, 0.02)
    m.boite((0, 0, z + 2.98), (2.6, L, 0.42), PEINT, 0.02)
    m.boite((0, 0, z + 2.35), (2.44, L - 0.1, 0.9), "bois_sombre")
    C = cotes(0, 0, 2.6, L)
    for k in (2, 3):
        for i in range(5):
            t = -L * 0.5 + L * (i + 0.5) / 5
            commun.vitre_sur_cote(m, C[k], t, z + 2.36, 0.92, 0.82, -0.05, "vitre_fenetre", (3 * i + 5 * k) % 16)
        for i in range(6):
            t = -L * 0.5 + 0.06 + (L - 0.12) * i / 5
            commun._piece_sur_cote(m, C[k], t, z + 2.36, 0.12, 0.9, 0.0, 0.08, BLANC)
        for q in (z + 1.93, z + 2.8):
            commun._piece_sur_cote(m, C[k], 0.0, q, L, 0.06, 0.025, 0.03, OR)
        for i in range(5):
            t = -L * 0.5 + L * (i + 0.5) / 5
            commun._piece_sur_cote(m, C[k], t, z + 1.42, 0.98, 0.66, 0.012, 0.02, OR)
            commun._piece_sur_cote(m, C[k], t, z + 1.42, 0.92, 0.6, 0.018, 0.02, PEINT)
        for i in range(10):
            if i % 5 != 4:
                commun._piece_sur_cote(m, C[k], -1.35 + 0.3 * i, z + 2.98, 0.17, 0.2, 0.02, 0.03, OR)
        m.boite((C[k][0] + C[k][4] * 0.06, 0, z + 0.5), (0.24, L, 0.05), "bois_sombre")
    for k in (0, 1):
        s = -1 if k == 0 else 1
        p.huis(m, C[k], 0.0, 0.75, 1.9, "bois_sombre", BLANC, 0.05, z=z + 0.95, bord=0.07)
        for e in (-1, 1):
            commun.vitre_sur_cote(m, C[k], e * 0.85, z + 2.36, 0.5, 0.8, 0.02, "vitre_fenetre", 6 + e)
            m.barre((e * 1.2, s * 3.45, z + 0.9), (e * 1.2, s * 3.45, z + 3.2), 0.035, FER, 5)
            m.barre((e * 1.2, s * 3.45, z + 1.85), (e * 0.45, s * 3.45, z + 1.85), 0.025, OR, 5)
            for i in range(5):
                x = e * (0.45 + 0.17 * i)
                m.barre((x, s * 3.45, z + 0.9), (x, s * 3.45, z + 1.85), 0.013, FER, 4)
            for q in (0.35, 0.62):
                m.boite((e * 1.2, s * 3.2, z + q), (0.3, 0.5, 0.04), FER)
        _tampons(m, s * 3.5, s)
    n = 8
    for (w, h0, h1, l, mat) in ((2.86, 3.18, 0.34, 7.05, "zinc"), (1.2, 3.5, 0.24, 5.0, "zinc")):
        g = [(-w * 0.5 + w * i / n, z + h0 + h1 * math.sin(math.pi * i / n)) for i in range(n + 1)]
        m.loft([[(x, y, q) for (x, q) in g] + [(x, y, q - 0.08) for (x, q) in reversed(g)] for y in (-l * 0.5, l * 0.5)], mat)
    for i in range(6):                                                               # le lanterneau
        for s in (-1, 1):
            m.boite((s * 0.52, -2.05 + 0.82 * i, z + 3.52), (0.04, 0.6, 0.14), "vitre")
    m.boite((0, 0, z + 3.5), (1.02, 4.9, 0.2), "bois_sombre")
    for y in (-2.6, 2.6):
        m.revolution([(0.09, 0.0), (0.09, 0.22), (0.15, 0.25), (0.0, 0.36)], (0, y + 0.35, z + 3.5), FER, 8)


def wagon(m, d, r):
    """Le wagon de marchandises : ridelles de bois, caisses, ballots, barils et lingots sous les cordes. 7,2 m."""
    z = RAIL
    m.boite((0, 0, z + 0.86), (2.3, 6.9, 0.18), FER)
    for y in (-2.3, 2.3):
        _bogie(m, y)
    m.boite((0, 0, z + 1.0), (2.5, 6.8, 0.08), "bois_taille")
    for s in (-1, 1):
        for k in range(3):
            m.boite((s * 1.24, 0, z + 1.17 + 0.24 * k), (0.06, 6.8, 0.22), "bois_taille" if k % 2 else "bois_sombre")
            m.boite((0, s * 3.4, z + 1.17 + 0.24 * k), (2.5, 0.06, 0.22), "bois_taille" if k % 2 else "bois_sombre")
        for i in range(7):
            m.boite((s * 1.29, -3.3 + 1.1 * i, z + 1.4), (0.05, 0.1, 0.78), FER)
        _tampons(m, s * 3.45, s)
    b = z + 1.04
    for (x, y, q, l, h) in ((-0.55, -2.7, 0.05, 1.0, 0), (0.55, -2.65, 0.0, 0.95, 0), (-0.5, -1.7, 0.0, 0.95, 0), (0.55, -1.75, 0.08, 1.0, 0), (0.0, -2.2, 0.1, 1.0, 0.68)):
        _coffre(m, x, y, q, l, b + h * 0.82)
    for (x, y, h) in ((-0.6, -0.55, 0), (0.6, -0.6, 0), (0.0, -0.5, 0.66)):
        _ballot(m, x, y, b + h, 0.95, "lin")
    for i in range(3):
        for j in range(2):
            _tonneau(m, -0.72 + 0.72 * i, 0.6 + 0.72 * j, 0.33, 0.88, b)
    for k in range(3):
        for i in range(5 - k):
            m.boite((-0.8 + 0.36 * i + 0.18 * k, 2.55, b + 0.1 + 0.2 * k), (0.28, 1.4, 0.18), METAL, 0.03)
    m.loft([[(1.2 * math.cos(math.pi * i / 8), y, b + 0.4 + 0.98 * math.sin(math.pi * i / 8) + (0.05 if (i + j) % 2 else 0.0)) for i in range(9)] for (j, y) in enumerate((-3.2, -2.6, -2.0, -1.35))], "camp")
    for y in (-2.9, -1.7, -0.5):
        for s in (-1, 1):
            m.barre((s * 1.25, y, z + 1.6), (s * 0.72, y, b + 1.32), 0.018, "corde", 4)
        m.barre((-0.72, y, b + 1.32), (0.72, y, b + 1.32), 0.018, "corde", 4)


def voie(m, d, r):
    """Deux mètres de voie : le ballast, dont le talus descend dans le sol, trois traverses, deux rails. Ses bouts se
    touchent, même dans un virage."""
    m.loft([[(-2.5, y, -1.2), (2.5, y, -1.2), (1.25, y, 0.13), (-1.25, y, 0.13)] for y in (-1.04, 1.04)], "roche")
    for i in range(9):
        (x, y) = (r.choice((-1, 1)) * r.uniform(1.0, 1.75), r.uniform(-0.95, 0.95))
        p.rocher(m, r, (x, y, 0.13 - max(0.0, abs(x) - 1.25) * 1.06), r.uniform(0.05, 0.1), "roche", detail=False)
    for y in (-0.667, 0.0, 0.667):
        m.boite((0, y, 0.15), (2.3, 0.25, 0.14), "bois_sombre", 0.015)
    for s in (-1, 1):
        x = s * ECART
        m.boite((x, 0, 0.23), (0.13, 2.06, 0.025), METAL)
        m.boite((x, 0, 0.275), (0.035, 2.06, 0.08), METAL)
        m.boite((x, 0, 0.32), (0.075, 2.06, 0.045), METAL)


def heurtoir(m, d, r):
    """Le bout d'une voie sans issue."""
    for s in (-1, 1):
        m.barre((s * 0.74, 0.7, 0.2), (s * 0.74, -0.1, 1.35), 0.09, FER, 5)
        m.barre((s * 0.74, -0.1, 0.2), (s * 0.74, -0.1, 1.4), 0.09, FER, 5)
        m.cylindre((s * 0.86, -0.3, RAIL + 0.92), 0.2, 0.1, METAL, 12, axe="Y")
    m.boite((0, -0.18, RAIL + 0.92), (2.5, 0.18, 0.4), "bois_taille", 0.02)
    for i in range(5):
        m.boite((-1.0 + 0.5 * i, -0.28, RAIL + 0.92), (0.24, 0.02, 0.4), "camp" if i % 2 == 0 else BLANC)


# --- Le camion ----------------------------------------------------------------------------------------------------------

def camion(m, d, r):
    """Le camion à pétrole : radiateur de laiton, capot, siège ouvert sous son toit de toile, plateau à ridelles. Sans ses roues,
    dont les essieux sont à y = −1,45 et 1,35, à 0,48 m du sol."""
    for s in (-1, 1):
        m.boite((s * 0.42, 0.0, 0.72), (0.09, 4.3, 0.17), METAL)
        for y in (-1.45, 1.35):                                                          # les lames de ressort
            for i in range(4):
                m.boite((s * 0.55, y, 0.6 - 0.045 * i), (0.09, 0.95 - 0.2 * i, 0.035), FER)
        n = 7                                                                          # les ailes
        q = lambda i, yc: (yc - 0.6 * math.cos(math.pi * (0.1 + 0.62 * i / n)), 0.48 + 0.6 * math.sin(math.pi * (0.1 + 0.62 * i / n)))
        m.loft([[(s * 0.62, *q(i, -1.45)), (s * 0.98, *q(i, -1.45)), (s * 0.98, q(i, -1.45)[0], q(i, -1.45)[1] + 0.04), (s * 0.62, q(i, -1.45)[0], q(i, -1.45)[1] + 0.04)] for i in range(n + 1)], PEINT)
        m.boite((s * 0.8, -0.3, 0.56), (0.36, 1.2, 0.05), "bois_sombre")
        m.barre((s * 0.62, -0.3, 0.7), (s * 0.8, -0.3, 0.57), 0.03, FER, 4)
        m.revolution([(0.0, -0.05), (0.13, -0.03), (0.15, 0.03), (0.09, 0.14), (0.0, 0.16)], (s * 0.52, -2.18, 1.12), OR, 10, "Y")   # les phares
        m.cylindre((s * 0.52, -2.23, 1.12), 0.11, 0.03, "lumiere_chaude", 10, axe="Y")
        m.barre((s * 0.42, -2.1, 0.78), (s * 0.52, -2.12, 1.02), 0.025, FER, 5)
    m.boite((0, -2.14, 0.72), (1.2, 0.1, 0.16), METAL)
    m.barre((0, -2.14, 0.66), (0, -2.42, 0.66), 0.03, FER, 5)                                  # la manivelle
    m.barre((0, -2.42, 0.66), (0.18, -2.42, 0.66), 0.025, FER, 5)
    m.boite((0, -1.98, 1.14), (0.82, 0.13, 0.78), OR, 0.03)                                    # le radiateur
    m.boite((0, -2.05, 1.12), (0.66, 0.02, 0.6), "ombre")
    for i in range(6):
        m.boite((0, -2.065, 0.87 + 0.1 * i), (0.66, 0.015, 0.025), METAL)
    m.cylindre((0, -1.98, 1.58), 0.07, 0.1, OR, 9)
    m.loft([[(-0.4, y, 0.8), (0.4, y, 0.8), (0.42, y, 1.3), (0.25, y, 1.5), (-0.25, y, 1.5), (-0.42, y, 1.3)] for y in (-1.92, -1.02)], PEINT)
    for s in (-1, 1):
        for i in range(5):
            m.boite((s * 0.42, -1.75 + 0.14 * i, 1.08), (0.02, 0.05, 0.3), "ombre")
    m.boite((0, -0.98, 1.2), (1.3, 0.07, 0.86), PEINT, 0.02)                                    # le tablier, le volant, le siège
    m.boite((0, -0.6, 0.84), (1.4, 0.9, 0.06), "bois_sombre")
    m.barre((0.32, -0.95, 1.2), (0.32, -0.58, 1.62), 0.025, FER, 5)
    N = 14
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        g = lambda t: (0.32 + 0.2 * math.cos(t), -0.58 - 0.15 * math.sin(t), 1.62 + 0.13 * math.sin(t))
        m.barre(g(a), g(b), 0.02, "bois_sombre", 5)
    m.boite((0, -0.12, 1.12), (1.4, 0.5, 0.5), PEINT, 0.02)
    m.boite((0, -0.12, 1.42), (1.36, 0.52, 0.14), "labour", 0.05)
    m.boite((0, 0.14, 1.72), (1.36, 0.12, 0.6), "labour", 0.05)
    for s in (-1, 1):
        m.barre((s * 0.68, 0.2, 1.1), (s * 0.68, 0.2, 2.66), 0.03, FER, 5)
        m.barre((s * 0.68, -0.98, 1.6), (s * 0.68, -0.98, 2.6), 0.028, FER, 5)
    n = 6
    t = [(-0.82 + 1.64 * i / n, 2.6 + 0.16 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(x, y, q) for (x, q) in t] + [(x, y, q - 0.05) for (x, q) in reversed(t)] for y in (-1.2, 0.32)], "camp")
    # Le plateau et sa charge.
    m.boite((0, 1.25, 0.9), (1.7, 2.0, 0.09), "bois_taille")
    for s in (-1, 1):
        for k in range(2):
            m.boite((s * 0.84, 1.25, 1.06 + 0.24 * k), (0.05, 2.0, 0.2), "bois_taille")
        for y in (0.35, 1.25, 2.15):
            m.boite((s * 0.87, y, 1.12), (0.04, 0.07, 0.56), FER)
    for k in range(2):
        m.boite((0, 0.27, 1.06 + 0.24 * k), (1.7, 0.05, 0.2), "bois_taille")
        m.boite((0, 2.23, 1.06 + 0.24 * k), (1.7, 0.05, 0.2), "bois_taille")
    for (x, y, a, z) in ((-0.38, 0.72, 0.04, 0.95), (0.42, 0.7, 0.0, 0.95), (0.4, 1.4, 0.06, 0.95), (0.0, 0.75, 0.08, 1.45)):
        _coffre(m, x, y, a, 0.72, z)
    _ballot(m, -0.4, 1.45, 0.95, 0.72, "lin")
    for x in (-0.45, 0.2):
        _tonneau(m, x, 1.95, 0.25, 0.66, 0.95)
    for y in (0.7, 1.45):
        for s in (-1, 1):
            m.barre((s * 0.86, y, 1.34), (s * 0.4, y, 1.98 if y < 1 else 1.62), 0.014, "corde", 4)
        m.barre((-0.4, y, 1.98 if y < 1 else 1.62), (0.4, y, 1.98 if y < 1 else 1.62), 0.014, "corde", 4)


def camion_roue(m, d, r):
    """Un essieu du camion et ses deux roues de bois à bandage : le jeu le fait tourner autour de X."""
    R = 0.48
    for s in (-1, 1):
        x = s * 0.78
        N = 18
        for i in range(N):
            (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
            g = lambda t, q: (x, q * math.cos(t), q * math.sin(t))
            m.barre(g(a, R - 0.055), g(b, R - 0.055), 0.06, "labour", 6)
            m.barre(g(a, R - 0.13), g(b, R - 0.13), 0.036, "bois_taille", 5)
        for i in range(12):
            a = math.pi * i / 6
            m.barre((x, 0.07 * math.cos(a), 0.07 * math.sin(a)), (x, (R - 0.12) * math.cos(a), (R - 0.12) * math.sin(a)), 0.026, "bois_taille", 5)
        m.cylindre((x, 0, 0), 0.1, 0.16, OR, 10, axe="X")
    m.barre((-0.78, 0, 0), (0.78, 0, 0), 0.05, FER, 7)


# --- Ce qui tourne à la mine et au puits ----------------------------------------------------------------------------------

def molette(m, d, r):
    """La roue du chevalement, sur laquelle passe le câble : le jeu la fait tourner autour de X."""
    R, N = 1.05, 26
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        for (x, q, e) in ((-0.07, R, 0.045), (0.07, R, 0.045), (0.0, R - 0.07, 0.05)):
            m.barre((x, q * math.cos(a), q * math.sin(a)), (x, q * math.cos(b), q * math.sin(b)), e, METAL, 5)
    for i in range(12):
        a = math.pi * i / 6
        m.barre((0.08 if i % 2 else -0.08, 0.1 * math.cos(a), 0.1 * math.sin(a)), (0, (R - 0.05) * math.cos(a), (R - 0.05) * math.sin(a)), 0.028, METAL, 5)
    m.cylindre((0, 0, 0), 0.17, 0.3, FER, 12, axe="X")
    m.barre((-0.72, 0, 0), (0.72, 0, 0), 0.06, FER, 7)


def balancier(m, d, r):
    """La poutre du puits, la tête du côté du forage (−X) ; le jeu la fait basculer autour de Y (l'axe du chevalet)."""
    m.boite((0.0, 0, 0.12), (5.5, 0.26, 0.4), "bois_taille", 0.03)
    for x in (-2.3, -1.1, 1.1, 2.3):
        m.boite((x, 0, 0.12), (0.1, 0.3, 0.45), FER)
    m.boite((0, 0, 0.0), (0.36, 0.42, 0.22), FER, 0.03)
    m.barre((0, -0.32, 0), (0, 0.32, 0), 0.07, FER, 8)
    n = 6                                                                             # la tête, en quart de cercle
    g = [(-2.95 * math.cos(-0.34 + 0.68 * i / n), 2.95 * math.sin(-0.34 + 0.68 * i / n)) for i in range(n + 1)]
    m.loft([[(x, y, z) for (x, z) in g] + [(-2.35, y, 0.25), (-2.35, y, -0.1)] for y in (-0.13, 0.13)], METAL)
    for y in (-0.06, 0.06):
        m.barre((-2.97, y, 0.0), (-2.95, y, -1.35), 0.014, FER, 4)
    m.boite((-2.95, 0, -1.4), (0.12, 0.3, 0.09), FER)
    m.boite((2.55, 0, -0.35), (0.7, 0.5, 0.6), METAL, 0.04)                                    # le contrepoids


# --- Le pétrole --------------------------------------------------------------------------------------------------------------

def _flaque(m, r, x, y, a, b, z, mat, n=22, irreg=0.16):
    """Une nappe au bord ondulé, abattue sur l'herbe."""
    ph = [(k, r.uniform(0, 6.28), irreg / k ** 0.5) for k in (2, 3, 5)]
    def tour(q, h):
        return [(x + a * k * math.cos(t), y + b * k * math.sin(t), h) for (t, k) in
                ((6.2832 * i / n, q * (1.0 + sum(c * math.sin(j * 6.2832 * i / n + f) for (j, f, c) in ph))) for i in range(n))]
    m.loft([tour(1.0, 0.0), tour(0.93, z)], mat, fermer_debut=False)


def petrole(m, d, r):
    """Le pétrole affleure : des flaques noires et luisantes dans l'herbe brûlée, un seau, le fanion du joueur."""
    _flaque(m, r, 0.0, 0.0, 1.75, 1.55, 0.05, "cendre")
    for (x, y, a, b, z) in ((-0.25, 0.2, 1.15, 0.85, 0.09), (0.95, -0.55, 0.55, 0.42, 0.085), (-1.1, -0.85, 0.42, 0.34, 0.085), (0.75, 0.95, 0.36, 0.3, 0.085)):
        _flaque(m, r, x, y, a * 0.9, b * 0.9, z, "charbon")
    for i in range(9):                                                               # les bulles
        (x, y) = (r.uniform(-0.95, 0.5), r.uniform(-0.35, 0.75))
        q = r.uniform(0.04, 0.1)
        m.sphere((x, y, 0.09), q, "charbon", 8, 5, (1.0, 1.0, 0.6))
    for i in range(14):
        (a, k) = (r.uniform(0, 6.28), r.uniform(1.35, 1.8))
        p.rocher(m, r, (k * math.cos(a), k * 0.88 * math.sin(a), 0.05), r.uniform(0.08, 0.2), "roche" if i % 3 else "charbon", detail=False)
    m.barre((1.35, 0.55, 0.0), (1.35, 0.55, 2.3), 0.05, "bois_brut", 6)
    for (q, s) in ((0.54, -1), (0.56, 1)):
        m.face([(1.37, q, 2.25), (2.1, q, 2.05), (1.37, q, 1.8)], "camp", (0, s, 0))
    m.revolution([(0.14, 0.0), (0.19, 0.3), (0.21, 0.31), (0.17, 0.3), (0.13, 0.05)], (-1.25, 0.75, 0.05), "zinc", 10)
    m.cylindre((-1.25, 0.75, 0.24), 0.16, 0.02, "charbon", 10)


def charge_petrole(m, d, r):
    """Cinq barils cerclés, couchés et liés, sur un chariot des contrats."""
    for (x, z) in ((-0.28, 0.98), (0.28, 0.98), (0.0, 1.44)):
        for y in ((-0.34, 0.46) if z < 1.2 else (0.06,)):
            m.revolution([(0.0, -0.36), (0.21, -0.36), (0.27, -0.12), (0.275, 0.12), (0.21, 0.36), (0.0, 0.36)], (x, y, z), "bois_sombre", 14, "Y")
            for q in (-0.3, -0.13, 0.13, 0.3):
                m.cylindre((x, y + q, z), 0.232 if abs(q) > 0.2 else 0.274, 0.045, FER, 14, axe="Y")
            m.cylindre((x, y, z + 0.275), 0.04, 0.03, OR, 7)
    _cordes(m, (-0.3, 0.5), 0.36, 1.32)


MODELES = [("LOCOMOTIVE", locomotive), ("LOCO_ROUE", loco_roue), ("LOCO_BIELLE", loco_bielle), ("TENDER", tender), ("VOITURE", voiture), ("WAGON", wagon),
           ("VOIE", voie), ("HEURTOIR", heurtoir), ("CAMION", camion), ("CAMION_ROUE", camion_roue), ("MOLETTE", molette), ("BALANCIER", balancier),
           ("PETROLE", petrole), ("CHARGE_PETROLE", charge_petrole)]

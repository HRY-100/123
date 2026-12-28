# Âge V, la zone industrielle : les deux fabriques qui y poussent. Un terrain de 10 × 10 m, d'un voisin à l'autre, façade
# vers -Y, sur la route. En bas, l'atelier s'ouvre sur la rue par de larges arches ; au-dessus, de hautes fenêtres pour
# travailler à la lumière et le logement du maître ; une grande cheminée ; derrière, la cour, ses matières et ses biens.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _ballot, _coffre
from age04_ville import _tonneau
from age05_armee import METAL, NOYER, _haute_cheminee
from age05_batir import _gueuse
from age05_ville import BRIQUE, PIERRE, _bandeau, _cintre, _corniche, _corps, _lucarne, _pignons, _porte, _rang, _souche
from commun import cotes


def _treuil(m, x, f, z, toile="lin"):
    """La lucarne du grenier, sa poutre et ce qu'elle monte de la rue."""
    m.boite((x, f + 1.0, z + 0.95), (1.7, 2.0, 1.8), PIERRE, 0.02)
    L = cotes(x, f + 1.0, 1.7, 2.0)
    _cintre(m, L[0], 0.0, 1.0, 1.45, z + 0.2, "ombre", 0.1)
    p.toit(m, x, f + 1.2, 1.7, 2.4, z + 1.86, 0.62, "tuile_ocre", 0.1, 0.08, "Y")
    m.barre((x, f + 0.1, z + 1.72), (x, f - 1.0, z + 1.72), 0.075, "bois_sombre", 6)
    m.cylindre((x, f - 0.9, z + 1.56), 0.11, 0.07, "fer_forge", 9)
    m.barre((x, f - 0.9, z + 1.56), (x, f - 0.9, z - 0.5), 0.014, "corde", 4)
    _ballot(m, x, f - 0.9, z - 0.66, 0.8, toile)


def _planches(m, x, y, L, n, rangs, z=0.05, l=0.26, mat="bois_taille"):
    """Une pile de planches, sur ses cales."""
    for t in (-0.36, 0.36):
        m.boite((x + L * t, y, z + 0.06), (0.12, n * l + 0.1, 0.12), "bois_sombre")
    for k in range(rangs):
        for i in range(n):
            m.boite((x + 0.05 * ((i + k) % 3 - 1), y + (i - (n - 1) * 0.5) * l, z + 0.17 + 0.09 * k), (L, l - 0.03, 0.07), mat, 0.01)


def _etabli(m, x, y, L=1.9, a=0):
    """Un établi ; a : il est dans le sens de la profondeur."""
    (u, v) = (0.7, L) if a else (L, 0.7)
    m.boite((x, y, 0.84), (u, v, 0.1), "bois_taille", 0.015)
    for i in (-1, 1):
        for j in (-1, 1):
            m.boite((x + i * (u * 0.5 - 0.1), y + j * (v * 0.5 - 0.1), 0.42), (0.11, 0.11, 0.8), NOYER)


def _roue(m, x, y, z, R, axe="Y", n=8):
    """Roue de charrette : moyeu, rais, jante."""
    P = (lambda a, k: (x + k * math.cos(a), y, z + k * math.sin(a))) if axe == "Y" else (lambda a, k: (x, y + k * math.cos(a), z + k * math.sin(a)))
    N = 16
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        m.barre(P(a, R), P(b, R), 0.055, NOYER, 5)
    for i in range(n):
        a = 2 * math.pi * i / n
        m.barre(P(a, 0.08), P(a, R), 0.032, "bois_taille", 5)
    m.cylindre((x, y, z), 0.12, 0.24, NOYER, 9, axe=axe)


def _corps_de_fabrique(m, r, bas, haut, baies, h1, h2, h3, n):
    """L'atelier et ses arches, un étage de hautes fenêtres, le logement du maître. Rend (x, y, W, D, z)."""
    x, W, D = 0.0, 9.96, 5.9
    y = -4.86 + D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, bas, True, True)
    m.boite((x, y, 0.24), (W, D + 0.08, 0.48), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (t, l, fond) in baies:
        _cintre(m, C[0], t, l, h1 - 0.55, 0.05, fond, 0.15)
        for s in (-1, 1):                                                           # les vantaux, rabattus contre le mur
            commun._piece_sur_cote(m, C[0], t + s * (l * 0.5 + 0.28), 1.12, 0.46, 1.95, 0.05, 0.05, "bois_taille")
            for q in (0.5, 1.75):
                commun._piece_sur_cote(m, C[0], t + s * (l * 0.5 + 0.28), q, 0.44, 0.07, 0.08, 0.03, "fer_forge")
    for t in (-2.9, 2.9):
        _cintre(m, C[1], t, 2.2, h1 - 0.6, 0.05, "ombre", 0.13)
    _bandeau(m, x, y, W - 0.04, D, h1 + 0.02, 0.09, 0.2)
    _corps(m, x, y, W, D, h1, h2, haut, True, True)
    for k in (0, 1):                                                                # les fenêtres de l'atelier, presque jointives
        L = W - 0.9
        for i in range(n):
            p.fen(m, C[k], -L * 0.5 + L * (i + 0.5) / n, h1 + 0.45, L / n - 0.42, h2 - 0.8, PIERRE, ep=0.1, bord=0.09, croix=(2, 3), piece=(3 * i + 5 * k) % 16)
    z = h1 + h2
    _bandeau(m, x, y, W - 0.04, D, z + 0.02)
    _corps(m, x, y, W, D, z, h3, haut, True, True)
    _rang(m, C[0], z + 0.6, 5, 0.75, h3 - 1.15, 4)
    _rang(m, C[1], z + 0.62, 4, 0.7, h3 - 1.2, 9)
    z += h3
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    return (x, y, W, D, z)


def fabrique(m, d, r):
    """La menuiserie : on y fait coffres, meubles et roues. Brique à chaînes de pierre, toit de tuile, scierie dans la cour."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    (x, y, W, D, z) = _corps_de_fabrique(m, r, PIERRE, BRIQUE, ((-3.0, 2.3, "ombre"), (3.0, 2.3, "ombre")), 3.2, 2.3, 2.1, 5)
    f, g = y - D * 0.5, y + D * 0.5
    C = cotes(x, y, W, D)
    _porte(m, C[0], 0.0, 1.05, 2.1, fronton=False)                                   # celle du maître
    _pignons(m, x, y, W, D, z, 2.7, BRIQUE)
    p.toit(m, x, y, W - 0.44, D, z + 0.1, 2.7, "tuile_ocre", 0.16, 0.14, "X")
    _treuil(m, 0.0, f, z)
    for (i, s) in enumerate((-1, 1)):
        _lucarne(m, s * 3.0, f + 0.12, z + 0.1, 0.7, 0.9, "tuile_ocre", 1.6, False, 3 + 6 * i)
    _haute_cheminee(m, 3.9, y + 1.5, z + 0.4, z + 4.3, 0.95)
    _souche(m, -4.4, y + 0.6, z + 0.6, z + 3.4, 0.5, 0.9)
    m.barre((1.45, f, 4.75), (1.45, f - 0.95, 4.75), 0.035, "fer_forge", 5)            # l'enseigne : une roue
    for q in (-0.3, -0.75):
        m.barre((1.45, f + q, 4.75), (1.45, f + q, 4.45), 0.012, "fer_forge", 4)
    _roue(m, 1.45, f - 0.52, 4.12, 0.36, "X", 6)
    for (t, k) in ((-3.0, 0), (3.0, 1)):                                              # ce que l'on voit de la rue, sous les arches
        commun._piece_sur_cote(m, C[0], t, 0.84, 1.9, 0.1, 0.06, 0.06, "bois_taille")
        for s in (-0.8, 0.8):
            commun._piece_sur_cote(m, C[0], t + s, 0.42, 0.12, 0.8, 0.05, 0.05, NOYER)
        for i in range(3):
            commun._piece_sur_cote(m, C[0], t - 0.6 + 0.55 * i, 1.08 + 0.08 * ((i + k) % 2), 0.34, 0.36, 0.05, 0.05, ("bois_taille", NOYER, "enduit_ocre")[(i + k) % 3])
    # La cour : la pile de grumes, le chevalet du scieur de long, les planches, les meubles finis sous l'appentis.
    for k in range(3):
        for i in range(4 - k):
            m.barre((-4.75, 4.45 - 0.42 * i - 0.21 * k, 0.24 + 0.37 * k), (-1.9, 4.45 - 0.42 * i - 0.21 * k, 0.24 + 0.37 * k), 0.21, "bois_brut", 8, 0.19)
    for q in (-3.9, -2.4):                                                            # le chevalet
        for s in (-1, 1):
            m.barre((q - 0.3 * s, 1.75, 0.05), (q + 0.12 * s, 1.75, 1.75), 0.055, NOYER, 5)
    m.barre((-4.6, 1.75, 1.72), (-1.7, 1.75, 1.72), 0.16, "bois_taille", 7)
    m.boite((-3.1, 1.75, 1.5), (0.05, 0.16, 1.7), METAL)
    for h in (0.68, 2.34):
        m.barre((-3.1, 1.45, h), (-3.1, 2.05, h), 0.035, NOYER, 5)
    _planches(m, 0.0, 4.2, 2.5, 4, 7)
    _planches(m, -0.2, 2.6, 2.1, 3, 4)
    for q in (g + 0.2, 4.7):                                                          # l'appentis
        for t in (1.75, 4.68):
            m.boite((t, q, 1.2), (0.16, 0.16, 2.4), "bois_taille", 0.02)
    m.loft([[(1.55, q, 2.45), (4.93, q, 3.05), (4.93, q, 3.17), (1.55, q, 2.57)] for q in (g + 0.05, 4.93)], "tuile_ocre")
    _etabli(m, 4.2, 2.1, 1.9, 1)
    for (a, b, q) in ((2.6, 4.2, 0.0), (3.55, 4.25, 0.1), (2.65, 3.4, 1.57)):
        _coffre(m, a, b, q)
    _coffre(m, 2.62, 4.2, 0.06, z=0.55)
    _roue(m, 1.72, 2.3, 0.62, 0.55, "X")
    _roue(m, 1.5, 2.62, 0.62, 0.55, "X")


def fabrique_b(m, d, r):
    """La ferronnerie : grilles, serrures, chaudrons. Murs de moellons, forge rougeoyante sur la rue, croupes de tuile."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    (x, y, W, D, z) = _corps_de_fabrique(m, r, "moellons", "enduit_ocre", ((-1.0, 2.0, "ombre"), (2.95, 2.4, "ombre")), 3.3, 2.2, 2.05, 6)
    f = y - D * 0.5
    C = cotes(x, y, W, D)
    _porte(m, C[0], -3.85, 1.0, 2.1, fronton=False)
    p.toit(m, x, y, W - 0.3, D, z + 0.1, 2.9, "tuile_ocre", 0.14, 0.14, "X", 1.9)
    m.boite((x, y, z + 3.05), (W - 4.3, 0.16, 0.16), "argile")
    for (i, t) in enumerate((-2.4, 0.0, 2.4)):
        _lucarne(m, x + t, f + 0.12, z + 0.1, 0.62, 0.85, "tuile_ocre", 1.6, i == 1, 5 * i + 1)
    for (a, b, h) in ((3.75, y + 1.5, 4.5), (2.15, y + 1.7, 4.0)):
        _haute_cheminee(m, a, b, z + 0.5, z + h, 0.95)
    _souche(m, -4.4, y + 0.4, z + 0.5, z + 3.3, 0.5, 0.9)
    commun._piece_sur_cote(m, C[0], 2.95, 0.55, 1.4, 1.05, 0.05, 0.05, BRIQUE)         # la forge, au fond de sa grande arche
    commun._piece_sur_cote(m, C[0], 2.95, 1.1, 1.15, 0.12, 0.08, 0.06, "braise")
    commun._piece_sur_cote(m, C[0], 2.95, 2.0, 1.5, 0.7, 0.06, 0.05, BRIQUE)
    for (i, t) in enumerate((-1.62, -1.2, -0.78, -0.36)):                             # une grille ouvragée, à vendre
        commun._piece_sur_cote(m, C[0], t, 1.2, 0.06, 2.1, 0.07, 0.04, METAL)
        m.sphere(commun._P(C[0], t, 2.28, 0.1), 0.07, "bronze", 7, 5)
    for h in (0.35, 1.25, 1.95):
        commun._piece_sur_cote(m, C[0], -0.99, h, 1.5, 0.07, 0.08, 0.04, METAL)
    m.barre((-2.75, f, 4.7), (-2.75, f - 0.95, 4.7), 0.035, "fer_forge", 5)            # l'enseigne : une clef
    for q in (-0.3, -0.75):
        m.barre((-2.75, f + q, 4.7), (-2.75, f + q, 4.4), 0.012, "fer_forge", 4)
    m.barre((-2.75, f - 0.2, 4.25), (-2.75, f - 0.85, 4.25), 0.04, "bronze", 6)
    for i in range(10):
        (a, b) = (2 * math.pi * i / 10, 2 * math.pi * (i + 1) / 10)
        m.barre((-2.75, f - 0.98 + 0.15 * math.cos(a), 4.25 + 0.15 * math.sin(a)), (-2.75, f - 0.98 + 0.15 * math.cos(b), 4.25 + 0.15 * math.sin(b)), 0.032, "bronze", 5)
    for q in (0.24, 0.38):
        m.boite((-2.75, f - q, 4.13), (0.05, 0.07, 0.2), "bronze")
    # La cour : le tas de charbon, le fer en barres, la petite forge à deux enclumes, les chaudrons et les grilles finies.
    for i in range(34):
        (a, b) = (r.uniform(0.0, 1.0), r.uniform(0.0, math.pi * 0.5))
        p.rocher(m, r, (-4.5 + 1.8 * a * math.cos(b), 4.4 - 1.8 * a * math.sin(b), 0.12 + 0.75 * (1.0 - a)), r.uniform(0.2, 0.32), "charbon", detail=False)
    for k in range(3):
        for i in range(5 - k):
            m.barre((-1.6, 4.5 - 0.26 * i - 0.13 * k, 0.14 + 0.17 * k), (1.0, 4.5 - 0.26 * i - 0.13 * k, 0.14 + 0.17 * k), 0.075, "fer_forge", 5)
    for i in range(6):
        _gueuse(m, -0.9 + 0.06 * (i % 2), 2.5 + 0.24 * (i % 3), 0.14 + 0.16 * (i // 3), 1.0)
    m.boite((3.9, 2.0, 0.45), (1.5, 1.2, 0.9), BRIQUE, 0.03)
    m.boite((3.9, 2.0, 0.93), (1.05, 0.8, 0.08), "braise")
    for (a, b) in ((2.35, 1.95), (2.5, 3.2)):
        m.boite((a, b, 0.3), (0.46, 0.46, 0.6), NOYER, 0.03)
        m.boite((a, b, 0.7), (0.62, 0.24, 0.2), METAL, 0.04)
        m.barre((a + 0.28, b, 0.72), (a + 0.62, b, 0.75), 0.09, METAL, 6, 0.02)
    for (i, (a, b)) in enumerate(((4.4, 3.5), (3.7, 3.7), (4.35, 4.3))):               # les chaudrons
        m.revolution([(0.0, 0.0), (0.2, 0.03), (0.34, 0.2), (0.36, 0.42), (0.3, 0.52), (0.35, 0.56), (0.28, 0.5), (0.0, 0.3)], (a, b, 0.06), "cuivre" if i % 2 == 0 else "fer_forge", 12)
    for k in range(3):                                                                # les grilles, appuyées au mur du fond
        (a, b) = (1.7 + 0.12 * k, 4.4 + 0.16 * k)
        for i in range(6):
            m.barre((a + 0.28 * i, b - 0.3, 0.05), (a + 0.28 * i, b, 1.75), 0.026, METAL, 5)
        for (h, e) in ((0.25, 0.26), (1.55, 0.04)):
            m.barre((a - 0.05, b - e, h), (a + 1.45, b - e, h), 0.03, METAL, 5)
    _tonneau(m, 3.0, 4.3)


# --- Ce que porte un chariot des contrats : le plateau est à 0,66 m, ses côtés à 1,1 m ----------------------------------

def _cordes(m, ys, l, z):
    """Deux cordes passées sur le chargement."""
    for y in ys:
        for s in (-1, 1):
            m.barre((s * 0.56, y, 1.08), (s * l, y, z), 0.016, "corde", 4)
        m.barre((-l, y, z), (l, y, z), 0.016, "corde", 4)


def charge_bois(m, d, r):
    """Des poutres équarries et des planches, plus longues que le chariot."""
    for (k, n) in ((0, 4), (1, 3)):
        for i in range(n):
            e = r.uniform(-0.12, 0.12)
            m.boite(((i - (n - 1) * 0.5) * 0.255, 0.42 + e, 0.79 + 0.235 * k), (0.235, 2.3, 0.225), "bois_brut" if (i + k) % 3 == 2 else "bois_taille", 0.015)
    for i in range(2):
        for k in range(3):
            m.boite(((i - 0.5) * 0.3 + 0.015 * k, 0.35 + r.uniform(-0.1, 0.1), 1.19 + 0.05 * k), (0.28, 2.1, 0.042), "bois_taille", 0.006)
    _cordes(m, (-0.45, 0.65), 0.36, 1.33)


def charge_fer(m, d, r):
    """Des gueuses en travers, des barres en long : le fer d'une forge lointaine."""
    for k in range(3):
        for i in range(6 - k):
            _gueuse(m, r.uniform(-0.025, 0.025), -0.55 + 0.12 * k + 0.25 * i, 0.74 + 0.155 * k, 0.96)
    for i in range(5):
        m.barre((-0.24 + 0.12 * i, -0.62, 1.2), (-0.24 + 0.12 * i, 1.35 + r.uniform(-0.1, 0.12), 1.2), 0.05, METAL, 6)
    _cordes(m, (-0.35, 0.55), 0.34, 1.26)


def charge_charbon(m, d, r):
    """Du charbon de terre en vrac, en dôme au-dessus des ridelles, et la pelle plantée dedans."""
    m.boite((0, 0.05, 0.84), (1.06, 1.6, 0.36), "charbon", 0.05)
    for i in range(74):
        (a, k) = (r.uniform(0.0, 2.0 * math.pi), math.sqrt(r.uniform(0.0, 1.0)))
        e = (r.uniform(0.7, 1.25), r.uniform(0.7, 1.25), r.uniform(0.6, 0.95))
        p.rocher(m, r, (0.42 * k * math.cos(a), 0.05 + 0.68 * k * math.sin(a), 1.02 + 0.34 * (1.0 - k * k)), r.uniform(0.08, 0.145), "charbon", e, False, 0.4)
    m.barre((0.12, 0.3, 1.2), (0.42, 0.75, 2.0), 0.022, "bois_taille", 5)
    m.barre((0.36, 0.78, 2.02), (0.48, 0.72, 1.98), 0.02, "bois_taille", 5)
    m.boite((0.11, 0.28, 1.17), (0.22, 0.05, 0.3), METAL, 0.01, 0.3)

# Âge VII, Ère moderne : ce qui se refait rue par rue — maisons à toit plat, immeubles à terrasses, logements modernes,
# boutiques, fabriques, bureaux et fermes. Enduit blanc, béton, métal ; angles arrondis, bandeaux de fenêtres, hublots,
# garde-corps de paquebot, toits-terrasses ; la couleur du joueur sur les marquises, les enseignes et les bandeaux.
# Façade vers -Y, sur la route ; chaque maison va d'un voisin à l'autre.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _coffre
from age04_ville import _tonneau
from age05_ville import _buis, _parterre
from age06_batir import _arbre
from age06_ville import _lessive, _sur
from commun import cotes

P = commun._P
ENDUIT, BETON, SOMBRE, FER, BLANC = "facade_claire", "beton", "beton_sombre", "metal_sombre", "menuiserie"
BRIQUE, CAMP, VOLET, BOIS, CREME = "brique_rouge", "camp", "volet", "bois_taille", "enduit_chaux"
X = 4.98


# --- La ligne de façade ------------------------------------------------------------------------------------------

class Ligne:
    """Une façade vue de dessus, de gauche à droite : des sommets (x, y, rayon), chacun arrondi. On s'y repère par la distance
    parcourue s, et l'écart e vers la rue."""

    def __init__(self, sommets, n=7):
        self.pts = []                                                            # (x, y, nx, ny)
        S = [(q[0], q[1], q[2] if len(q) > 2 else 0.0) for q in sommets]
        dirs = []
        for (a, b) in zip(S, S[1:]):
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            dirs.append(((b[0] - a[0]) / L, (b[1] - a[1]) / L))
        nor = [(d[1], -d[0]) for d in dirs]
        self.pts.append((S[0][0], S[0][1], *nor[0]))
        for i in range(1, len(S) - 1):
            (x, y, R) = S[i]
            (a, b, na, nb) = (dirs[i - 1], dirs[i], nor[i - 1], nor[i])
            croix = a[0] * b[1] - a[1] * b[0]
            ang = math.atan2(croix, a[0] * b[0] + a[1] * b[1])
            if R <= 0.0 or abs(ang) < 0.01:
                q = (na[0] + nb[0], na[1] + nb[1])
                k = 1.0 / max(0.4, (q[0] * na[0] + q[1] * na[1]))
                self.pts.append((x, y, q[0] * k, q[1] * k))
                continue
            t, s = R * math.tan(abs(ang) * 0.5), 1.0 if croix > 0 else -1.0
            c = (x - a[0] * t - s * R * na[0], y - a[1] * t - s * R * na[1])
            for k in range(n + 1):
                w = ang * k / n
                v = (na[0] * math.cos(w) - na[1] * math.sin(w), na[0] * math.sin(w) + na[1] * math.cos(w))
                self.pts.append((c[0] + s * R * v[0], c[1] + s * R * v[1], *v))
        self.pts.append((S[-1][0], S[-1][1], *nor[-1]))
        self.s = [0.0]
        for (a, b) in zip(self.pts, self.pts[1:]):
            self.s.append(self.s[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        self.L = self.s[-1]

    def en(self, s, e=0.0):
        """(x, y, nx, ny) à la distance s, à l'écart e."""
        s = min(self.L, max(0.0, s))
        for i in range(len(self.pts) - 1):
            if s <= self.s[i + 1] or i == len(self.pts) - 2:
                k = (s - self.s[i]) / max(1e-6, self.s[i + 1] - self.s[i])
                (a, b) = (self.pts[i], self.pts[i + 1])
                (x, y, u, v) = (a[j] + (b[j] - a[j]) * k for j in range(4))
                return (x + u * e, y + v * e, u, v)

    def a(self, x):
        """La distance où la façade passe à cette abscisse."""
        for i in range(len(self.pts) - 1):
            (a, b) = (self.pts[i][0], self.pts[i + 1][0])
            if a <= x <= b and b > a:
                return self.s[i] + (self.s[i + 1] - self.s[i]) * (x - a) / (b - a)
        return 0.0 if x < self.pts[0][0] else self.L

    def entre(self, s0, s1):
        """Les distances à suivre de s0 à s1, sommets compris."""
        return [s0] + [s for s in self.s if s0 + 0.02 < s < s1 - 0.02] + [s1]


def _volume(m, li, yb, z0, z1, mat=ENDUIT, e=0.0):
    """Le corps du bâtiment : la ligne de façade devant, un mur droit au fond (yb)."""
    av = [li.en(s, e)[:2] for s in li.entre(0.0, li.L)]
    m.loft([[(x, y, z) for (x, y) in av] + [(av[-1][0], yb, z), (av[0][0], yb, z)] for z in (z0, z1)], mat)


def _lame(m, li, s0, s1, e0, e1, z0, z1, mat):
    """Une lame qui suit la façade : bandeau, appui, dalle de balcon, marquise."""
    m.loft([[(*li.en(s, e0)[:2], z0), (*li.en(s, e1)[:2], z0), (*li.en(s, e1)[:2], z1), (*li.en(s, e0)[:2], z1)] for s in li.entre(s0, s1)], mat)


def _ruban(m, li, s0, s1, z, h, pas=0.95, piece=0, traverse=0.0, cad=FER):
    """Fenêtres en bandeau : elles suivent la courbe, entre un appui et un linteau de béton."""
    S = li.entre(s0, s1)
    T = []
    for (a, b) in zip(S, S[1:]):
        k = max(1, round((b - a) / pas)) if b - a > pas * 0.7 else 1
        T += [a + (b - a) * i / k for i in range(k)]
    T.append(s1)
    for (i, (a, b)) in enumerate(zip(T, T[1:])):
        (A, B) = (li.en(a, 0.03), li.en(b, 0.03))
        (g, k0) = divmod(a - s0 + 0.001, pas)                                     # dans la courbe, une même pièce derrière plusieurs carreaux
        k1 = min(1.0, k0 / pas + (b - a) / pas)
        U = commun.uv_piece((piece + (i if b - a > pas * 0.7 else int(g))) % 16)
        (k0, k1) = (0.0, 1.0) if b - a > pas * 0.7 else (min(0.9, k0 / pas), k1)
        en = lambda u, v, k: tuple(u[j] + (v[j] - u[j]) * k for j in range(2))
        uv = [en(U[0], U[1], k0), en(U[0], U[1], k1), en(U[3], U[2], k1), en(U[3], U[2], k0)]
        m.face([(A[0], A[1], z), (B[0], B[1], z), (B[0], B[1], z + h), (A[0], A[1], z + h)], "vitre_fenetre", (A[2] + B[2], A[3] + B[3], 0), uv)
    for (i, s) in enumerate(T):
        if 0 < i < len(T) - 1 and T[i + 1] - T[i] < 0.5 and i % 2:
            continue
        q = li.en(s, 0.05)
        m.barre((q[0], q[1], z), (q[0], q[1], z + h), 0.032, cad, 4)
    for q in (z + 0.02, z + h - 0.02) + ((z + h * traverse,) if traverse else ()):
        _lame(m, li, s0, s1, 0.0, 0.075, q - 0.03, q + 0.03, cad)
    _lame(m, li, s0 - 0.1, s1 + 0.1, 0.0, 0.14, z - 0.14, z - 0.03, BETON)


def _corde(m, li, s0, s1, e, z, r=0.028, mat=FER):
    S = li.entre(s0, s1)
    for (a, b) in zip(S, S[1:]):
        m.barre((*li.en(a, e)[:2], z), (*li.en(b, e)[:2], z), r, mat, 4)


def _garde(m, li, s0, s1, e, z, h=0.95, lisses=3, retours=0.0):
    """Le garde-corps de pont de navire : des tubes, tenus par de fins poteaux ; ses retours vers le mur."""
    for k in range(lisses):
        _corde(m, li, s0, s1, e, z + h * (k + 1) / lisses, 0.034 if k == lisses - 1 else 0.022)
    n = max(1, round((s1 - s0) / 1.1))
    for i in range(n + 1):
        q = li.en(s0 + (s1 - s0) * i / n, e)
        m.barre((q[0], q[1], z), (q[0], q[1], z + h), 0.03, FER, 4)
    if retours:
        for s in (s0, s1):
            (a, b) = (li.en(s, e), li.en(s, e - retours))
            for k in range(lisses):
                m.barre((a[0], a[1], z + h * (k + 1) / lisses), (b[0], b[1], z + h * (k + 1) / lisses), 0.022, FER, 4)


def _balcon(m, li, s0, s1, z, prof=0.85, plein=0.0, mat=ENDUIT):
    """Un balcon qui suit la façade : dalle de béton, bas plein ou tubes. Il ne sort pas du terrain : la façade est en retrait."""
    _lame(m, li, s0, s1, -0.05, prof, z - 0.14, z + 0.02, BETON)
    if plein:
        _lame(m, li, s0, s1, prof - 0.1, prof, z, z + plein, mat)
        for s in (s0, s1):
            (a, b) = (li.en(s, prof - 0.05), li.en(s, 0.0))
            m.loft([[(q[0] + k, q[1], zz) for (q, zz) in ((a, z), (b, z), (b, z + plein), (a, z + plein))] for k in (-0.05, 0.05)], mat)
        _corde(m, li, s0, s1, prof - 0.05, z + plein + 0.14, 0.03)
    else:
        _garde(m, li, s0 + 0.03, s1 - 0.03, prof - 0.06, z, retours=prof - 0.06)


def _hublot(m, li, s, z, R=0.3):
    q = li.en(s, 0.0)
    m.revolution([(0.0, -0.06), (R + 0.09, -0.06), (R + 0.09, 0.05), (0.0, 0.05)], (q[0], q[1], z), FER, 16, "Y")
    m.cylindre((q[0], q[1] - 0.075, z), R, 0.02, "vitre", 16, axe="Y")
    for a in (0.0, math.pi * 0.5):
        m.barre((q[0] - R * math.cos(a), q[1] - 0.09, z - R * math.sin(a)), (q[0] + R * math.cos(a), q[1] - 0.09, z + R * math.sin(a)), 0.018, FER, 4)


def _porte(m, li, s, l=1.1, h=2.25, z=0.12, mat=VOLET, marquise=1.0):
    """Porte de métal et de verre, sa marquise arrondie à la couleur du joueur, sa marche."""
    q = li.en(s)
    c = (q[0], q[1], l + 1.0, "X", 0, -1)
    _sur(m, c, 0.0, z + h * 0.5, l + 0.24, h + 0.14, 0.05, 0.07, BETON)
    _sur(m, c, 0.0, z + h * 0.5, l, h, 0.08, 0.05, mat)
    for i in (-1, 1):
        commun.vitre_sur_cote(m, c, i * l * 0.23, z + h * 0.6, l * 0.3, h * 0.6, 0.09, "vitre_fenetre", 4)
        _sur(m, c, i * l * 0.08, z + h * 0.45, 0.04, 0.8, 0.13, 0.04, "zinc")
    _sur(m, c, 0.0, z * 0.5, l + 0.7, z, 0.42, 0.42, BETON)
    if marquise:
        _marquise(m, q[0], q[1], z + h + 0.18, l + 0.9, marquise)


def _marquise(m, x, f, z, l, s=1.0, mat=CAMP):
    """Dalle mince aux coins ronds, cerclée de métal."""
    R = min(s * 0.9, l * 0.45)
    bord = [(-l * 0.5, 0.0)] + [(-l * 0.5 + R - R * math.cos(a), -s + R - R * math.sin(a)) for a in (math.pi * 0.5 * i / 6 for i in range(7))] + \
        [(l * 0.5 - R + R * math.sin(a), -s + R - R * math.cos(a)) for a in (math.pi * 0.5 * i / 6 for i in range(7))] + [(l * 0.5, 0.0)]
    m.loft([[(x + a, f + b, q) for (a, b) in bord] for q in (z, z + 0.15)], mat)
    for (a, b) in zip(bord[1:-1], bord[2:-1]):
        for q in (z + 0.01, z + 0.15):
            m.barre((x + a[0], f + a[1] - 0.01, q), (x + b[0], f + b[1] - 0.01, q), 0.024, "zinc", 4)


def _arriere(m, yb, z0, niveaux, h=2.9, n=4, piece=0, W=9.96, x=0.0, porte=True):
    """La façade sur la cour : des fenêtres de métal, une porte."""
    C = cotes(x, yb - 1.0, W, 2.0)[1]
    for e in range(niveaux):
        for i in range(n):
            t = -W * 0.5 + W * (i + 0.5) / n
            if e == 0 and porte and i == n - 2:
                p.huis(m, C, t, 1.0, 2.15, VOLET, BETON, 0.09, z=0.08, bord=0.1)
                continue
            p.fen(m, C, t, z0 + h * e + 0.95, W / n * 0.56, h - 1.55, FER, ep=0.06, bord=0.06, croix=(2, 0), piece=(piece + 3 * i + 5 * e) % 16, appui=BETON)


def _terrasse(m, li, yb, z, h=0.75, tube=True, fond="toit"):
    """Le toit-terrasse : parapet qui suit la façade, sol de bitume, une lisse de tube par-dessus."""
    _volume(m, li, yb - 0.1, z, z + 0.06, fond, -0.14)
    _lame(m, li, 0.0, li.L, -0.2, 0.0, z - 0.02, z + h, ENDUIT)
    _lame(m, li, 0.0, li.L, -0.26, 0.09, z + h, z + h + 0.1, BETON)
    (a, b) = (li.pts[0], li.pts[-1])
    for (x, y, s) in ((a[0], a[1], 1), (b[0], b[1], -1)):
        m.boite((x + s * 0.1, (y + yb) * 0.5, z + h * 0.5), (0.2, yb - y, h), ENDUIT)
        m.boite((x + s * 0.12, (y + yb) * 0.5, z + h + 0.05), (0.24, yb - y, 0.1), BETON)
    m.boite(((a[0] + b[0]) * 0.5, yb - 0.1, z + h * 0.5), (b[0] - a[0], 0.2, h), ENDUIT)
    m.boite(((a[0] + b[0]) * 0.5, yb - 0.1, z + h + 0.05), (b[0] - a[0], 0.26, 0.1), BETON)
    if tube:
        _garde(m, li, 0.1, li.L - 0.1, -0.09, z + h + 0.08, 0.4, 1)


def _souche(m, x, y, z, h=1.3, n=3):
    m.boite((x, y, z + h * 0.5), (0.5, 0.36 * n + 0.2, h), ENDUIT, 0.02)
    m.boite((x, y, z + h + 0.05), (0.66, 0.36 * n + 0.36, 0.1), BETON, 0.02)
    for i in range(n):
        m.cylindre((x, y + 0.36 * (i - (n - 1) * 0.5), z + h + 0.28), 0.09, 0.4, FER, 8)


def _antenne(m, x, y, z, h=2.6):
    """Le mât de la T.S.F."""
    m.barre((x, y, z), (x, y, z + h), 0.032, FER, 5)
    for k in range(3):
        m.barre((x - 0.5 + 0.12 * k, y, z + h - 0.25 - 0.3 * k), (x + 0.5 - 0.12 * k, y, z + h - 0.25 - 0.3 * k), 0.016, FER, 4)
    for s in (-1, 1):
        m.barre((x + s * 0.7, y, z), (x, y, z + h * 0.8), 0.01, FER, 3)


def _edicule(m, x, y, z, l=2.2, D=2.0, h=2.2):
    """La sortie de l'escalier, sur le toit."""
    li = Ligne([(x - l * 0.5, y, 0), (x + l * 0.5 - 0.02, y, 0.7), (x + l * 0.5, y + D * 0.6, 0)])
    m.loft([[(q[0], q[1], zz) for q in li.pts] + [(x + l * 0.5, y + D, zz), (x - l * 0.5, y + D, zz)] for zz in (z, z + h)], ENDUIT)
    m.boite((x - 0.05, y + D * 0.5, z + h + 0.06), (l + 0.24, D + 0.24, 0.12), BETON, 0.03)
    c = (x - l * 0.2, y, 2.0, "X", 0, -1)
    p.huis(m, c, 0.0, 0.8, 1.9, VOLET, BETON, 0.08, z=z + 0.02, bord=0.08)


def _pergola(m, x, y, z, l, D, h=2.25):
    """Poutres de béton sur de minces poteaux ronds."""
    for a in (-0.5, 0.5):
        for b in (-0.5, 0.5):
            m.cylindre((x + a * l, y + b * D, z + h * 0.5), 0.07, h, BETON, 8)
        m.boite((x, y + a * D, z + h + 0.07), (l + 0.4, 0.14, 0.16), BETON)
    n = max(3, int(l / 0.55))
    for i in range(n + 1):
        m.boite((x - l * 0.5 + l * i / n, y, z + h + 0.2), (0.08, D + 0.5, 0.12), BETON)


def _transat(m, x, y, z, a=0.0):
    """Chaise longue de toile."""
    (c, s) = (math.cos(a), math.sin(a))
    q = lambda u, v, w: (x + u * c - v * s, y + u * s + v * c, z + w)
    for u in (-0.27, 0.27):
        m.barre(q(u, -0.6, 0.3), q(u, 0.6, 0.72), 0.022, BOIS, 4)
        m.barre(q(u, -0.3, 0.0), q(u, 0.35, 0.62), 0.02, BOIS, 4)
        m.barre(q(u, 0.45, 0.0), q(u, -0.2, 0.45), 0.02, BOIS, 4)
    m.loft([[q(-0.25, -0.55, 0.31), q(0.25, -0.55, 0.31), q(0.25, -0.55, 0.33), q(-0.25, -0.55, 0.33)], [q(-0.25, 0.0, 0.4), q(0.25, 0.0, 0.4), q(0.25, 0.0, 0.42), q(-0.25, 0.0, 0.42)],
            [q(-0.25, 0.58, 0.7), q(0.25, 0.58, 0.7), q(0.25, 0.58, 0.72), q(-0.25, 0.58, 0.72)]], CAMP)


def _bac(m, x, y, z, l=1.2, r_=0.24):
    """Bac de béton et ses buis."""
    m.boite((x, y, z + 0.2), (l, 0.42, 0.4), BETON, 0.03)
    n = max(2, int(l / 0.4))
    for i in range(n):
        m.sphere((x - l * 0.5 + l * (i + 0.5) / n, y, z + 0.5), r_, "feuillage" if i % 2 else "feuillage_fonce", 8, 6, (1.0, 0.85, 0.9))


def _enseigne(m, x, f, z, h, n, s=0.75, mat=CAMP):
    """L'enseigne verticale : une lame perpendiculaire à la rue, ses lettres de lumière."""
    m.boite((x, f - s * 0.5 - 0.06, z + h * 0.5), (0.16, s, h), mat, 0.03)
    for e in (-1, 1):
        for i in range(n):
            m.boite((x + e * 0.095, f - s * 0.5 - 0.06, z + h * (i + 0.5) / n), (0.03, s * 0.5, h / n * 0.62), "lumiere_chaude")
    for q in (z + 0.25, z + h - 0.25):
        m.barre((x, f, q), (x, f - 0.1, q), 0.03, FER, 4)


def _lettres(m, li, s, z, n, l=0.2, h=0.3, pas=0.28, mat=BLANC, mots=5, e=0.06):
    """Le nom, en lettres détachées le long de la façade."""
    for i in range(n):
        if i % (mots + 1) == mots:
            continue
        q = s + (i - (n - 1) * 0.5) * pas
        _lame(m, li, q - l * 0.5, q + l * 0.5, e, e + 0.05, z - h * 0.5, z + h * (0.5 if i % 3 else 0.42), mat)


def _pave_de_verre(m, li, s0, s1, z0, z1, pas=0.34):
    """L'escalier éclairé par un mur de pavés de verre."""
    S = li.entre(s0, s1)
    for (a, b) in zip(S, S[1:]):
        (A, B) = (li.en(a, 0.03), li.en(b, 0.03))
        m.face([(A[0], A[1], z0), (B[0], B[1], z0), (B[0], B[1], z1), (A[0], A[1], z1)], "vitre", (A[2] + B[2], A[3] + B[3], 0))
    n = max(1, round((s1 - s0) / pas))
    for i in range(n + 1):
        q = li.en(s0 + (s1 - s0) * i / n, 0.04)
        m.barre((q[0], q[1], z0), (q[0], q[1], z1), 0.028, BETON, 4)
    k = max(1, round((z1 - z0) / pas))
    for i in range(k + 1):
        _lame(m, li, s0, s1, 0.02, 0.06, z0 + (z1 - z0) * i / k - 0.022, z0 + (z1 - z0) * i / k + 0.022, BETON)


def _carcasse(m, li, yb, z0, niveaux, h, n=4):
    """Pour le chantier (« _OS ») : poteaux et planchers de béton. Le bâtiment fini les cache."""
    if not m.nom.endswith("_OS"):
        return
    for e in range(niveaux + 1):
        _volume(m, li, yb - 0.05, z0 + h * e - 0.1, z0 + h * e + 0.08, BETON, -0.05)
    for i in range(n + 1):
        q = li.en(li.L * i / n, -0.25)
        for y in (q[1], (q[1] + yb) * 0.5, yb - 0.25):
            m.boite((min(4.8, max(-4.8, q[0])), y, z0 + h * niveaux * 0.5), (0.26, 0.26, h * niveaux), BETON)


def _sol(m, r, W=4.95, D=4.95):
    p.sol(m, r, W, D, "sol", irreg=0.02)
    _dallage(m, r, W - 0.25, D - 0.25, 1.2)


# --- Les maisons de la zone résidentielle ------------------------------------------------------------------------------

def logis(m, d, r, etages=1):
    """La maison à toit plat : à gauche l'entrée en retrait et les balcons, à droite l'avancée arrondie et ses fenêtres en
    bandeau, la terrasse sur le toit."""
    _sol(m, r)
    yb, h0, h = 0.9, 3.0, 2.95
    li = Ligne([(-X, -3.95), (-0.95, -3.95, 0.0), (-0.95, -4.86, 0.85), (X, -4.86)])
    z = h0 + h * etages
    _carcasse(m, li, yb, 0.1, etages + 1, h)
    _volume(m, li, yb, 0.0, z)
    _lame(m, li, 0.0, li.L, 0.0, 0.05, 0.0, 0.45, SOMBRE)
    (a, b, q) = (li.a(-0.6), li.L - 0.35, li.a(-0.95) - 0.02)
    _porte(m, li, li.a(-3.6), 1.15, marquise=0.9)
    _hublot(m, li, li.a(-2.2), 1.75, 0.3)
    _ruban(m, li, a, b, 1.05, 1.5, piece=2)
    for e in range(etages):
        zz = h0 + h * e
        _lame(m, li, 0.0, li.L, 0.0, 0.1, zz - 0.06, zz + 0.12, BETON)
        _ruban(m, li, a, b, zz + 0.95, 1.45, piece=5 + 4 * e)
        _ruban(m, li, 0.55, q - 0.35, zz + 0.3, 2.1, 0.8, piece=9 + 3 * e)
        _balcon(m, li, 0.05, q - 0.03, zz + 0.12, 0.86, 0.5 if e == 0 else 0.0)
    _terrasse(m, li, yb, z)
    _arriere(m, yb, 0.0, etages + 1, h, 4, 3)
    _edicule(m, 1.9, -2.2, z)
    _souche(m, 4.55, -1.6, z)
    _antenne(m, -3.6, -0.4, z)
    _transat(m, -1.6, -2.7, z + 0.05, 0.3)
    _transat(m, -0.6, -2.9, z + 0.05, 0.1)
    _bac(m, 3.4, -4.2, z)
    _bac(m, -3.6, -3.4, z)
    _lame(m, li, li.a(0.6), li.a(1.2), 0.02, 0.1, h0 + 0.4, z - 0.2, CAMP) if etages > 1 else p.banniere(m, 4.6, -4.95, z - 0.1, 0.4, 1.1)
    _lessive(m, (-3.6, 3.2), (0.4, 3.2))
    _parterre(m, 3.0, 3.3, 2.6, 1.6, 1)
    _buis(m, r, -4.2, 1.8, 0.35)


def logis_b(m, d, r, etages=1):
    """La maison à la cage d'escalier ronde : un cylindre de pavés de verre au milieu, des terrasses de chaque côté."""
    _sol(m, r)
    yb, h0, h = 0.9, 3.0, 2.95
    li = Ligne([(-X, -4.1), (-0.72, -4.1, 0.0), (-0.72, -4.86, 0.7), (0.72, -4.86, 0.7), (0.72, -4.1, 0.0), (X, -4.1)], 6)
    z = h0 + h * etages
    _carcasse(m, li, yb, 0.1, etages + 1, h)
    _volume(m, li, yb, 0.0, z)
    _lame(m, li, 0.0, li.L, 0.0, 0.05, 0.0, 0.45, SOMBRE)
    (g, dr) = (li.a(-0.9), li.a(0.9))
    _porte(m, li, li.a(-1.75), 1.0, mat=VOLET, marquise=0.76)
    _ruban(m, li, 0.4, li.a(-2.75), 0.95, 1.55, 0.9, piece=1)
    _ruban(m, li, li.a(1.4), li.L - 0.4, 0.95, 1.55, 0.95, piece=6)
    (c0, c1) = (li.s[3], li.s[-4])
    _pave_de_verre(m, li, c0 + 0.12, c1 - 0.12, 0.7, z - 0.35)
    for e in range(etages):
        zz = h0 + h * e
        for (a, b, k) in ((0.0, g, 0), (dr, li.L, 1)):
            _lame(m, li, a, b, 0.0, 0.1, zz - 0.06, zz + 0.12, BETON)
            _ruban(m, li, a + 0.45, b - 0.45, zz + 0.25, 2.15, 0.85, piece=3 + 5 * e + 4 * k)
            _balcon(m, li, a + 0.05, b - 0.05, zz + 0.12, 0.74, 0.48 if (e + k) % 2 else 0.0, CAMP if e == 0 else ENDUIT)
    _terrasse(m, li, yb, z)
    m.cylindre((0.0, -3.9, z + 0.75), 0.95, 1.5, ENDUIT, 18)                              # le haut de la cage
    m.cylindre((0.0, -3.9, z + 1.56), 1.08, 0.14, BETON, 18)
    m.cylindre((0.0, -3.9, z + 1.1), 0.965, 0.35, "vitre", 18)
    _antenne(m, 0.0, -3.9, z + 1.6, 2.0)
    _arriere(m, yb, 0.0, etages + 1, h, 4, 7)
    _pergola(m, 2.9, -1.6, z, 2.8, 2.6)
    _transat(m, 2.5, -1.8, z + 0.05, -0.2)
    _souche(m, -4.55, -1.4, z)
    _bac(m, -2.8, -3.5, z)
    _lessive(m, (-3.8, 3.6), (-0.4, 3.6))
    _parterre(m, 3.0, 3.3, 2.6, 1.6, 2)
    _arbre(m, 4.0, 1.9, 3.2)


def logis_ouvrier(m, d, r):
    """Les logements à bon marché : cinq niveaux de brique rouge et de béton, deux avancées aux angles ronds, le porche, les
    loggias."""
    _logement(m, r, BRIQUE, 2, True)


def logis_ouvrier_b(m, d, r):
    """Le grand immeuble blanc : cinq niveaux, de longs balcons d'un bord à l'autre, la cage d'escalier de verre."""
    _logement(m, r, ENDUIT, 7, False)


def _logement(m, r, mur, piece, porche):
    _sol(m, r)
    yb, h0, h, n = 1.3, 3.1, 2.9, 4
    z = h0 + h * n
    if porche:
        li = Ligne([(-X, -4.86), (-1.6, -4.86, 0.7), (-1.6, -4.0, 0.0), (1.6, -4.0, 0.0), (1.6, -4.86, 0.7), (X, -4.86)], 5)
    else:
        li = Ligne([(-X, -4.0), (-0.8, -4.0, 0.0), (-0.8, -4.86, 0.4), (0.8, -4.86, 0.4), (0.8, -4.0, 0.0), (X, -4.0)], 4)
    _carcasse(m, li, yb, 0.1, n + 1, h)
    _volume(m, li, yb, 0.0, z, mur)
    _lame(m, li, 0.0, li.L, 0.0, 0.05, 0.0, 0.6, SOMBRE)
    (g, dr) = (li.a(-1.6) if porche else li.a(-0.8), li.a(1.6) if porche else li.a(0.8))
    _porte(m, li, li.L * 0.5, 1.5, 2.4, marquise=0.8)
    for (k, (a, b)) in enumerate(((0.0, g), (dr, li.L))):
        for t in (0.28, 0.72):
            q = a + (b - a) * t
            _ruban(m, li, q - 0.62, q + 0.62, 1.0, 1.45, 0.62, piece=piece + 3 * k)
    for e in range(n):
        zz = h0 + h * e
        _lame(m, li, 0.0, li.L, 0.0, 0.1, zz - 0.06, zz + 0.14, BETON)
        if porche:
            for (k, (a, b)) in enumerate(((0.45, li.a(-1.6) - 0.5), (li.a(1.6) + 0.5, li.L - 0.45))):
                _ruban(m, li, a, b, zz + 0.9, 1.4, 0.8, piece=piece + 5 * e + 3 * k)
            (a, b) = (li.a(-1.55), li.a(1.55))
            _ruban(m, li, a + 0.4, b - 0.4, zz + 0.3, 2.05, 0.75, piece=piece + 2 * e)
            _balcon(m, li, a + 0.04, b - 0.04, zz + 0.12, 0.8, 0.5 if e % 2 else 0.0, CAMP if e == 1 else ENDUIT)
        else:
            for (k, (a, b)) in enumerate(((0.0, g), (dr, li.L))):
                for t in (0.27, 0.73):
                    q = a + (b - a) * t
                    _ruban(m, li, q - 0.72, q + 0.72, zz + 0.3, 2.05, 0.72, piece=piece + 5 * e + 3 * k + int(4 * t))
                _balcon(m, li, a + 0.03, b - 0.03, zz + 0.12, 0.8, 0.46 if (e + k) % 2 else 0.0, CAMP if e == 3 else ENDUIT)
    if not porche:
        _pave_de_verre(m, li, li.a(-0.5), li.a(0.5), h0 + 0.35, z - 0.4)
    _terrasse(m, li, yb, z, 0.6)
    _arriere(m, yb, 0.0, n + 1, h, 5, piece)
    _edicule(m, -2.0, -1.4, z)
    for s in (-1, 1):
        _souche(m, s * 4.55, -1.8, z, 1.2, 4)
        p.banniere(m, s * 4.7, (li.pts[0][1]) - 0.14, z - 0.3, 0.45, 1.8)
    _antenne(m, 1.4, -0.6, z, 3.0)
    _lessive(m, (1.0, -1.6), (3.9, -1.6), 1.9)
    m.cylindre((3.3, 0.2, z + 0.75), 0.62, 1.3, "zinc", 14)                                # la citerne du toit
    _parterre(m, -2.6, 3.4, 3.4, 1.5, 1)
    _lessive(m, (0.6, 3.6), (4.2, 3.6))


def maison(m, d, r, etages=1):
    """La maison que l'on bâtit soi-même : deux niveaux de terrasses en gradins, un grand salon vitré, une pergola."""
    _sol(m, r)
    yb, h0, h = 1.1, 3.05, 2.9
    li = Ligne([(-X, -4.86), (1.5, -4.86, 1.5), (1.5, -3.5, 0.0), (X, -3.5)], 8)
    z = h0 + h * etages
    _carcasse(m, li, yb, 0.1, etages + 1, h)
    _volume(m, li, yb, 0.0, z)
    _lame(m, li, 0.0, li.L, 0.0, 0.05, 0.0, 0.4, SOMBRE)
    fin = li.a(1.45) + 0.0
    _ruban(m, li, 0.4, fin, 0.75, 1.9, 0.95, piece=1, traverse=0.72)
    _porte(m, li, li.a(3.3), 1.25, marquise=1.1)
    for e in range(etages):
        zz = h0 + h * e
        _lame(m, li, 0.0, li.L, 0.0, 0.12, zz - 0.06, zz + 0.12, BETON)
        _ruban(m, li, 0.4, fin, zz + 0.9, 1.45, piece=4 + 5 * e)
        _ruban(m, li, li.a(2.2), li.L - 0.5, zz + 0.3, 2.05, 0.8, piece=8 + 3 * e)
        _balcon(m, li, li.a(1.75), li.L - 0.04, zz + 0.12, 1.28, 0.5 if e % 2 == 0 else 0.0)
    _lame(m, li, 0.0, fin, 0.03, 0.07, h0 + 0.3, h0 + 0.6, CAMP)
    for q in range(1, etages + 1):
        _hublot(m, li, li.a(1.9) - 0.02, h0 + h * q - 0.9, 0.24)
    _terrasse(m, li, yb, z)
    _edicule(m, -3.0, -1.6, z, 2.6, 2.4, 2.3)
    _pergola(m, 0.6, -2.6, z, 3.4, 2.6)
    for (a, b, q) in ((0.2, -2.9, 0.2), (1.2, -2.7, -0.2)):
        _transat(m, a, b, z + 0.05, q)
    _souche(m, 4.55, -0.9, z)
    _bac(m, 3.2, -2.9, z, 2.0)
    _antenne(m, 3.4, 0.3, z)
    p.banniere(m, 4.7, -3.56, z - 0.1, 0.45, 1.2)
    _arriere(m, yb, 0.0, etages + 1, h, 4, 5)
    m.boite((0.0, 2.2, 0.16), (5.2, 2.0, 0.2), BETON, 0.02)                               # la terrasse du jardin
    m.cylindre((-1.0, 2.3, 0.62), 0.45, 0.05, BLANC, 14)
    m.barre((-1.0, 2.3, 0.2), (-1.0, 2.3, 0.62), 0.04, FER, 5)
    _transat(m, 1.2, 2.3, 0.26, 2.9)
    _parterre(m, -3.0, 4.0, 2.8, 1.0, 1)
    _parterre(m, 2.4, 4.0, 3.2, 1.0, 2)


# --- Les boutiques ----------------------------------------------------------------------------------------------------------

def _vitrine(m, li, s0, s1, z=0.45, h=2.5, piece=0, etal=None):
    """La grande vitrine : verre courbe, soubassement sombre, le store à la couleur du joueur."""
    _lame(m, li, s0, s1, 0.0, 0.1, 0.0, z, SOMBRE)
    _ruban(m, li, s0 + 0.08, s1 - 0.08, z + 0.06, h, 1.25, piece, cad="zinc")
    _lame(m, li, s0, s1, 0.0, 0.12, z + h + 0.1, z + h + 0.62, CAMP)


def boutique(m, d, r, etages=1):
    """La boutique à la vitrine arrondie, sa grande enseigne verticale ; la famille loge au-dessus."""
    _sol(m, r)
    yb, h0, h = 1.0, 3.9, 2.9
    li = Ligne([(-X, -4.86), (2.0, -4.86, 1.3), (2.0, -3.9, 0.0), (X, -3.9)], 8)
    z = h0 + h * etages
    _carcasse(m, li, yb, 0.1, etages + 1, h)
    _volume(m, li, yb, 0.0, z)
    fin = li.a(1.95)
    _vitrine(m, li, 0.12, fin, piece=2)
    _lettres(m, li, li.a(-1.7), 3.32, 11, 0.24, 0.32, 0.36)
    _porte(m, li, li.a(3.5), 1.3, 2.4, marquise=0.9)
    _lame(m, li, 0.0, li.L, 0.0, 0.5, h0 - 0.12, h0 + 0.02, BETON)
    for e in range(etages):
        zz = h0 + h * e
        _ruban(m, li, 0.4, fin - 0.1, zz + 0.85, 1.4, piece=6 + 4 * e)
        _lame(m, li, 0.0, li.L, 0.0, 0.1, zz + h - 0.14, zz + h, BETON)
        _ruban(m, li, li.a(2.6), li.L - 0.5, zz + 0.3, 2.05, 0.8, piece=1 + 3 * e)
        _balcon(m, li, li.a(2.15), li.L - 0.04, zz + 0.1, 0.9, 0.0 if e else 0.5)
    _enseigne(m, 2.12, -4.0, h0 + 0.4, max(2.6, h * etages + 0.9), 7 + etages * 2)
    _terrasse(m, li, yb, z)
    _edicule(m, -2.6, -1.6, z)
    _souche(m, 4.55, -1.0, z)
    _antenne(m, 0.8, -0.6, z)
    for k in range(9):                                                               # le nom de la maison, debout sur le toit
        m.boite((-4.0 + 0.55 * k, -4.4, z + 1.35), (0.34, 0.07, 0.62), CAMP if k != 4 else "zinc")
        m.barre((-4.0 + 0.55 * k, -4.35, z + 0.7), (-4.0 + 0.55 * k, -4.35, z + 1.1), 0.02, FER, 4)
    _arriere(m, yb, 0.0, etages + 1, h + 0.2, 4, 2)
    for (a, b, q) in ((-3.6, 2.4, 0.1), (-2.7, 2.6, -0.1), (-3.2, 3.4, 0.3), (-3.3, 2.6, 0.0)):
        _coffre(m, a, b, q)
    _parterre(m, 2.8, 3.6, 3.0, 1.2, 1)


def boutique_b(m, d, r, etages=1):
    """La galerie : deux vitrines rondes autour d'une entrée en creux, le fronton en gradins et ses néons."""
    _sol(m, r)
    yb, h0, h = 1.0, 3.9, 2.9
    li = Ligne([(-X, -4.86), (-1.0, -4.86, 0.8), (-1.0, -3.6, 0.0), (1.0, -3.6, 0.0), (1.0, -4.86, 0.8), (X, -4.86)], 6)
    ha = Ligne([(-X, -4.5), (X, -4.5)])                                                # les étages, droits, un peu en retrait
    z = h0 + h * etages
    _carcasse(m, ha, yb, 0.1, etages + 1, h)
    _volume(m, li, yb, 0.0, 3.3)
    _volume(m, Ligne([(-X, -4.86), (X, -4.86)]), yb, 3.2, h0, CAMP)
    _lame(m, Ligne([(-X, -4.86), (X, -4.86)]), 0.0, 9.96, 0.0, 0.1, h0 - 0.1, h0 + 0.02, BETON)
    _lame(m, Ligne([(-X, -4.86), (X, -4.86)]), 0.0, 9.96, 0.0, 0.1, 3.14, 3.24, BETON)
    (a, b) = (li.a(-1.0), li.a(1.0))
    _lame(m, li, 0.0, li.L, 0.0, 0.08, 0.0, 0.45, SOMBRE)
    _ruban(m, li, 0.12, a - 0.2, 0.5, 2.5, 1.25, 4, cad="zinc")
    _ruban(m, li, b + 0.2, li.L - 0.12, 0.5, 2.5, 1.25, 9, cad="zinc")
    _porte(m, li, li.L * 0.5, 1.5, 2.5, marquise=0.0)
    _lettres(m, Ligne([(-X, -4.86), (X, -4.86)]), 4.98, 3.58, 17, 0.26, 0.36, 0.38, "lumiere_chaude", 7)
    _volume(m, ha, yb, h0, z)
    for e in range(etages):
        zz = h0 + h * e
        for (k, (a, b)) in enumerate(((0.45, 3.5), (6.46, 9.51))):
            _ruban(m, ha, a, b, zz + 0.85, 1.4, piece=3 + 4 * e + 5 * k)
        _ruban(m, ha, 4.18, 5.78, zz + 0.3, 2.0, 0.8, piece=7 + e)
        _balcon(m, ha, 3.95, 6.0, zz + 0.12, 0.35)
        _lame(m, ha, 0.0, ha.L, 0.0, 0.08, zz + h - 0.14, zz + h, BETON)
    _terrasse(m, ha, yb, z, tube=False)
    for (l, hh) in ((4.6, 0.95), (3.2, 1.5), (1.9, 2.1)):                                  # le fronton en gradins
        m.boite((0.0, -4.4, z + hh * 0.5), (l, 0.34, hh), ENDUIT, 0.02)
        m.boite((0.0, -4.4, z + hh + 0.03), (l + 0.08, 0.42, 0.08), BETON, 0.02)
    m.boite((0.0, -4.6, z + 1.05), (0.7, 0.1, 1.5), CAMP, 0.02)
    for s in (-1, 1):
        for k in range(3):
            m.barre((s * (0.5 + 0.16 * k), -4.6, z + 0.2), (s * (0.5 + 0.16 * k), -4.6, z + 1.75 - 0.35 * k), 0.025, "lumiere_chaude", 5)
        _souche(m, s * 4.55, -0.9, z)
    _edicule(m, -2.0, -1.4, z)
    _antenne(m, 2.0, -0.8, z)
    _arriere(m, yb, 0.0, etages + 1, h + 0.2, 4, 9)
    for (a, b, q) in ((3.0, 2.4, 0.1), (3.9, 2.6, -0.1), (3.5, 3.3, 0.3)):
        _coffre(m, a, b, q)
    _tonneau(m, 2.0, 2.4)
    _parterre(m, -2.8, 3.6, 3.0, 1.2, 2)


# --- Les fabriques -------------------------------------------------------------------------------------------------------------

def _verriere(m, C, t, l, z, h, piece, n=5, k=4):
    """Grand châssis d'atelier : petits carreaux de métal."""
    p.fen(m, C, t, z, l, h, FER, "vitre_fenetre", ep=0.08, bord=0.07, croix=(n - 1, k - 1), piece=piece, appui=BETON)


def _cheminee(m, x, y, z1, R=0.55):
    """Cheminée de béton, cerclée, à peine fuselée."""
    m.boite((x, y, 0.7), (R * 2.6, R * 2.6, 1.4), BETON, 0.04)
    m.cylindre((x, y, z1 * 0.5 + 0.6), R, z1 - 1.2, ENDUIT, 18, R * 0.74)
    for k in range(5):
        z = 2.2 + (z1 - 3.0) * k / 4
        m.cylindre((x, y, z), R * (1.05 - 0.27 * (z - 1.2) / z1) + 0.02, 0.12, FER if k < 4 else CAMP, 18)
    m.revolution([(R * 0.74, 0.0), (R * 0.92, 0.2), (R * 0.92, 0.5), (R * 0.6, 0.5), (R * 0.55, -0.4)], (x, y, z1 - 0.1), BETON, 18)


def fabrique(m, d, r):
    """La fabrique moderne : ossature de béton et murs de brique, trois niveaux de verrières d'atelier, l'angle rond des bureaux, le quai couvert
    dans la cour, le château d'eau."""
    _sol(m, r)
    yb, h0, h, n = 1.4, 3.6, 3.0, 2
    li = Ligne([(-X, -4.86), (X, -4.86)])
    z = h0 + h * n
    _carcasse(m, li, yb, 0.1, n + 1, h0)
    _volume(m, li, yb, 0.0, z, BRIQUE)
    C = cotes(0.0, (yb - 4.86) * 0.5, 9.96, yb + 4.86)
    _lame(m, li, 0.0, li.L, 0.0, 0.06, 0.0, 0.5, SOMBRE)
    for e in range(n + 1):
        zz = 0.0 if e == 0 else h0 + h * (e - 1)
        hh = h0 if e == 0 else h
        for (i, t) in enumerate((-3.55, -0.75, 2.05)):
            if e == 0 and i == 1:
                continue
            _verriere(m, C[0], t, 2.35, zz + 0.75, hh - 1.15, 2 * i + 3 * e)
        for (i, t) in enumerate((-3.6, -1.2, 1.2, 3.6)):
            if e or i != 1:
                _verriere(m, C[1], t, 1.9, zz + 0.8, hh - 1.3, 5 * i + e, 4, 3)
        if e:
            _lame(m, li, 0.0, li.L, 0.0, 0.1, zz - 0.1, zz + 0.1, BETON)
    for t in (-4.85, -2.15, 0.65, 3.42, 4.85):                                            # les poteaux
        _sur(m, C[0], t, z * 0.5, 0.3, z, 0.12, 0.14, BETON)
    _sur(m, C[0], -0.75, 1.55, 2.3, 3.0, 0.05, 0.06, FER)                                    # le portail de tôle
    for k in range(9):
        _sur(m, C[0], -0.75, 0.3 + 0.32 * k, 2.2, 0.05, 0.08, 0.05, SOMBRE)
    _marquise(m, -0.75, -4.86, 3.2, 2.9, 1.0)
    _porte(m, li, li.a(4.15), 0.9, 2.2, marquise=0.7)
    _pave_de_verre(m, li, li.a(3.72), li.a(4.6), h0 + 0.3, z - 0.3)
    _lame(m, li, 0.1, li.a(3.35), 0.02, 0.09, h0 - 0.3, h0 + 0.36, CAMP)
    _lettres(m, li, li.a(-0.75), h0 + 0.03, 19, 0.24, 0.36, 0.34, BLANC, 6, 0.1)
    _terrasse(m, li, yb, z, 0.5, False)
    for k in range(3):                                                                # les sheds, sur le toit
        x = -3.2 + 2.5 * k
        m.loft([[(x - 1.1, y, z), (x + 1.1, y, z), (x + 1.1, y, z + 0.15), (x - 1.05, y, z + 1.35), (x - 1.1, y, z + 1.35)] for y in (-4.0, 0.8)], BETON)
        S = cotes(x, -1.6, 2.2, 4.8)[2]
        m.face([(x - 1.115, -3.9, z + 0.2), (x - 1.115, 0.7, z + 0.2), (x - 1.115, 0.7, z + 1.25), (x - 1.115, -3.9, z + 1.25)], "vitre", (-1, 0, 0))
        for q in range(7):
            m.barre((x - 1.12, -3.9 + 4.6 * q / 6, z + 0.2), (x - 1.12, -3.9 + 4.6 * q / 6, z + 1.25), 0.025, FER, 4)
    (cx, cy) = (4.0, -0.4)                                                             # le château d'eau
    for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.barre((cx + a * 0.6, cy + b * 0.6, z), (cx + a * 0.5, cy + b * 0.5, z + 1.7), 0.07, BETON, 6)
    m.cylindre((cx, cy, z + 2.4), 0.88, 1.5, ENDUIT, 18)
    m.cylindre((cx, cy, z + 2.5), 0.895, 0.4, CAMP, 18)
    m.revolution([(0.98, 0.0), (0.98, 0.1), (0.1, 0.42), (0.0, 0.5)], (cx, cy, z + 3.15), BETON, 18)
    _cheminee(m, -3.7, 3.4, 13.4)
    m.boite((2.2, 2.6, 0.45), (4.6, 1.6, 0.9), BETON, 0.02)                              # le quai et son auvent
    m.boite((2.2, 2.7, 3.2), (5.0, 2.4, 0.14), BETON, 0.02)
    for s in (0.2, 4.2):
        m.cylindre((s, 3.7, 1.6), 0.1, 3.2, BETON, 8)
    for (a, b, c) in ((0.8, 2.5, 0.92), (1.7, 2.6, 0.92), (3.3, 2.5, 0.92), (1.2, 2.6, 1.5)):
        _coffre(m, a, b, 0.05, 0.7, c)
    for (a, b) in ((-1.4, 4.2), (-0.7, 4.3)):
        _tonneau(m, a, b)


def fabrique_b(m, d, r):
    """L'atelier à la grande nef : une voûte de béton et de verre sur la rue, la tour de bureaux arrondie, deux silos."""
    _sol(m, r)
    yb, W = 1.4, 6.9
    x = -X + W * 0.5
    f = -4.86
    n, hm, hv = 16, 5.0, 3.0                                                           # la nef : murs droits, puis la voûte
    arc = [(x - W * 0.5 * math.cos(math.pi * i / n), hm + hv * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(x - W * 0.5, y, 0.0)] + [(a, y, b) for (a, b) in arc] + [(x + W * 0.5, y, 0.0)] for y in (f, yb)], ENDUIT)
    for k in range(5):                                                                # les arcs de béton, par-dessus
        y = f + 0.12 + (yb - f - 0.24) * k / 4
        for (a, b) in zip(arc, arc[1:]):
            m.barre((a[0], y, a[1] + 0.02), (b[0], y, b[1] + 0.02), 0.13, BETON, 5)
    if m.nom.endswith("_OS"):
        for k in range(5):
            for s in (-1, 1):
                m.boite((x + s * (W * 0.5 - 0.15), f + 0.2 + 1.45 * k, hm * 0.5), (0.26, 0.26, hm), BETON)
    k = 0.86                                                                          # la verrière de la façade
    pts = [(x + (a - x) * k, f - 0.03, hm + (b - hm) * k) for (a, b) in arc]
    m.face([(pts[0][0], f - 0.03, 3.5)] + pts + [(pts[-1][0], f - 0.03, 3.5)], "vitre", (0, -1, 0))
    for (a, b) in zip(pts, pts[1:]):
        m.barre(a, b, 0.05, FER, 5)
    for i in range(1, n, 2):
        m.barre((pts[i][0], f - 0.05, 3.5), pts[i], 0.03, FER, 4)
    for z in (3.5, 4.4, 5.3, 6.2):
        l = W * 0.5 * k * (1.0 if z < hm else math.sqrt(max(0.0, 1.0 - ((z - hm) / (hv * k)) ** 2)))
        m.barre((x - l, f - 0.05, z), (x + l, f - 0.05, z), 0.03, FER, 4)
    C = cotes(x, (yb + f) * 0.5, W, yb - f)
    _sur(m, C[0], 0.0, 1.45, 3.0, 2.9, 0.05, 0.06, VOLET)                                    # les deux vantaux
    for q in (-1.4, -0.7, 0.0, 0.7, 1.4):
        _sur(m, C[0], q, 1.45, 0.07, 2.8, 0.09, 0.05, FER)
    for s in (-1, 1):
        _verriere(m, C[0], s * 2.45, 1.4, 0.9, 1.9, 4 + s, 3, 3)
    _sur(m, C[0], 0.0, 3.18, W - 0.2, 0.44, 0.1, 0.1, CAMP)
    li = Ligne([(x - W * 0.5, f), (x + W * 0.5, f)])
    _lettres(m, li, W * 0.5, 3.18, 15, 0.22, 0.28, 0.32, BLANC, 6, 0.1)
    for (i, t) in enumerate((-2.4, 0.0, 2.4)):
        _verriere(m, C[1], t, 1.7, 1.0, 2.6, 6 + 3 * i, 4, 4)
    z = 9.6                                                                          # la tour des bureaux
    tl = Ligne([(x + W * 0.5, f), (X - 0.02, f, 1.35), (X, -2.4)], 8)
    m.loft([[(q[0], q[1], zz) for q in tl.pts] + [(X, 0.4, zz), (x + W * 0.5, 0.4, zz)] for zz in (0.0, z)], ENDUIT)
    m.boite(((x + W * 0.5 + X) * 0.5, -2.2, 3.1), (X - x - W * 0.5, 5.2, 6.2), ENDUIT)               # contre le voisin, un mur droit
    _porte(m, tl, 0.85, 1.0, 2.2, marquise=0.7)
    for e in range(1, 3 + 1):
        zz = 0.2 + 2.95 * e
        if zz + 2.4 < z:
            _ruban(m, tl, 0.3, tl.L - 0.3, zz + 0.7, 1.4, 0.8, piece=3 * e)
            _lame(m, tl, 0.0, tl.L, 0.0, 0.1, zz - 0.1, zz + 0.08, BETON)
    _lame(m, tl, 0.0, tl.L, 0.0, 0.14, z - 0.2, z + 0.06, BETON)
    _enseigne(m, x + W * 0.5 + 0.12, f, 4.2, 4.6, 8, 0.6)
    for (a, b) in ((-3.4, 3.4), (-1.5, 3.4)):                                             # les silos
        m.cylindre((a, b, 4.0), 0.86, 7.8, ENDUIT, 20)
        for q in range(5):
            m.cylindre((a, b, 0.7 + 1.7 * q), 0.885, 0.09, FER, 20)
        m.revolution([(0.95, 0.0), (0.95, 0.12), (0.2, 0.55), (0.0, 0.6)], (a, b, 7.85), BETON, 20)
    m.boite((-2.45, 3.4, 8.75), (3.2, 0.7, 0.7), "zinc", 0.03)
    _cheminee(m, 3.6, 3.5, 12.6, 0.5)
    for (a, b, q) in ((0.4, 2.6, 0.0), (1.2, 2.8, 0.2), (0.6, 3.5, 0.1)):
        _coffre(m, a, b, q)


# --- Les bureaux ---------------------------------------------------------------------------------------------------------------

def bureau(m, d, r):
    """L'immeuble de bureaux : cinq niveaux de fenêtres en bandeau sur un angle rond, l'horloge et l'enseigne de la tour."""
    _sol(m, r)
    yb, h0, h, n = 1.4, 3.7, 2.7, 4
    li = Ligne([(-X, -4.0), (-2.6, -4.0, 0.0), (-2.6, -4.86, 0.0), (X, -4.86)], 8)
    z = h0 + h * n
    _carcasse(m, li, yb, 0.1, n + 1, h)
    _volume(m, li, yb, 0.0, z)
    (g, dr) = (li.a(-3.0), li.a(-2.55))
    _lame(m, li, dr, li.L, 0.0, 0.08, 0.0, 0.55, SOMBRE)
    _ruban(m, li, dr + 0.35, li.L - 0.35, 0.65, 2.3, 1.15, 1, cad="zinc")
    _porte(m, li, li.a(-3.85), 1.5, 2.5, marquise=0.82)
    for e in range(n):
        zz = h0 + h * e
        _lame(m, li, dr, li.L, 0.0, 0.14, zz - 0.12, zz + 0.1, BETON)
        _ruban(m, li, dr + 0.3, li.L - 0.3, zz + 0.75, 1.45, 0.92, piece=3 * e + 2)
        _hublot(m, li, li.a(-4.25), zz + 1.4, 0.36)
    _enseigne(m, -2.75, -4.0, h0 + 0.8, h * n - 1.4, 12, 0.8)
    _lame(m, li, dr + 0.2, li.L - 0.2, 0.02, 0.09, 3.1, 3.5, CAMP)
    _lettres(m, li, (dr + li.L) * 0.5, 3.3, 19, 0.2, 0.28, 0.32, BLANC, 6, 0.1)
    _terrasse(m, li, yb, z, 0.6)
    ht = Ligne([(-3.4, -3.2), (3.4, -3.2, 1.4), (3.4, -0.6)], 7)                             # l'étage en retrait
    m.loft([[(q[0], q[1], zz) for q in ht.pts] + [(3.4, 0.6, zz), (-3.4, 0.6, zz)] for zz in (z, z + 2.5)], ENDUIT)
    _ruban(m, ht, 0.5, ht.L - 0.4, z + 0.8, 1.3, 0.95, 6)
    m.loft([[(*ht.en(s, 0.35)[:2], zz) for s in ht.entre(0.0, ht.L)] + [(3.75, 0.7, zz), (-3.4, 0.7, zz)] for zz in (z + 2.5, z + 2.68)], BETON)
    m.boite((-3.9, -3.0, z + 1.75), (1.7, 1.7, 3.5), ENDUIT, 0.03)                         # la tour et son horloge
    m.boite((-3.9, -3.0, z + 3.55), (1.9, 1.9, 0.14), BETON, 0.02)
    H = cotes(-3.9, -3.0, 1.7, 1.7)
    for k in (0, 2, 3):
        q = P(H[k], 0.0, z + 2.6, 0.03)
        ax = "Y" if k < 2 else "X"
        m.cylindre(q, 0.6, 0.06, FER, 20, axe=ax)
        m.cylindre(P(H[k], 0.0, z + 2.6, 0.065), 0.53, 0.02, "lumiere_chaude", 20, axe=ax)
        m.barre(P(H[k], 0.0, z + 2.6, 0.09), P(H[k], 0.0, z + 3.0, 0.09), 0.025, SOMBRE, 4)
        m.barre(P(H[k], 0.0, z + 2.6, 0.09), P(H[k], 0.26, z + 2.45, 0.09), 0.03, SOMBRE, 4)
    _antenne(m, -3.9, -3.0, z + 3.6, 3.2)
    _arriere(m, yb, 0.0, n + 1, h + 0.12, 5, 4)
    _souche(m, 4.55, -0.4, z)
    _parterre(m, -2.6, 3.4, 3.4, 1.5, 1)
    _parterre(m, 2.6, 3.4, 3.4, 1.5, 2)
    _bac(m, 1.0, 2.0, 0.05, 2.0)


def bureau_b(m, d, r):
    """Le gratte-ciel en gradins : des piliers de béton du sol au toit, trois retraits, une flèche."""
    _sol(m, r)
    yb, h0, h = 1.4, 3.8, 2.7
    (W, D, y) = (9.96, yb + 4.86, (yb - 4.86) * 0.5)
    li = Ligne([(-X, -4.86), (X, -4.86)])
    zs = [h0 + h * 2, h0 + h * 3 + 0.4, h0 + h * 4 + 1.0]
    _carcasse(m, li, yb, 0.1, 3, 3.0)
    corps = ((W, D, 0.0, zs[0]), (7.0, D - 1.0, zs[0], zs[1]), (4.2, D - 2.0, zs[1], zs[2]))
    for (i, (w, q, z0, z1)) in enumerate(corps):
        m.boite((0.0, y + 0.3 * i, (z0 + z1) * 0.5), (w, q, z1 - z0), CREME)
        C = cotes(0.0, y + 0.3 * i, w, q)
        m.boite((0.0, y + 0.3 * i, z1 + 0.06), (w + (0.0 if i == 0 else 0.16), q + 0.14, 0.14), BETON, 0.02)
        nb = (6, 4, 2)[i]
        for k in range(nb + 1):                                                        # les piliers, qui dépassent en créneaux
            t = -w * 0.5 + 0.2 + (w - 0.4) * k / nb
            for c in ((0,) if i == 0 else (0, 1)):
                _sur(m, C[c], t, (z0 + z1) * 0.5 + 0.3, 0.34, z1 - z0 + 0.6, 0.16, 0.2, CREME)
                _sur(m, C[c], t, z1 + 0.62, 0.4, 0.12, 0.2, 0.26, BETON)
        niveaux = [(h0 + 0.1, h), (h0 + 0.1 + h, h)] if i == 0 else [(z0 + 0.25, z1 - z0 - 0.2)]
        for k in range(nb):
            t = -w * 0.5 + 0.2 + (w - 0.4) * (k + 0.5) / nb
            l = (w - 0.4) / nb - 0.5
            for (e, (zz, hh)) in enumerate(niveaux):
                for c in (0, 1):
                    p.fen(m, C[c], t, zz + 0.6, l, hh - 1.05, FER, ep=0.05, bord=0.05, croix=(1, 1), piece=(3 * k + 5 * e + 2 * i + c) % 16)
                    _sur(m, C[c], t, zz + 0.25, l, 0.46, 0.06, 0.06, CAMP if (i > 0 and c == 0) else BETON)
    C = cotes(0.0, y, W, D)
    _lame(m, li, 0.0, li.L, 0.0, 0.1, 0.0, 0.55, SOMBRE)
    for s in (-1, 1):
        _ruban(m, li, li.a(s * 3.2) - 1.5, li.a(s * 3.2) + 1.5, 0.7, 2.2, 1.0, 5 + s, cad="zinc")
    _sur(m, C[0], 0.0, 1.9, 2.9, 3.8, 0.14, 0.16, BETON)                                  # le portail en gradins
    _sur(m, C[0], 0.0, 1.75, 2.3, 3.5, 0.2, 0.08, CREME)
    q = Ligne([(-X, -5.06 + 0.02), (X, -5.06 + 0.02)])
    _porte(m, q, q.a(0.0), 1.5, 2.5, marquise=0.0)
    _marquise(m, 0.0, -5.0, 2.95, 2.8, 0.7)
    _lame(m, li, 0.1, li.L - 0.1, 0.02, 0.1, h0 - 0.42, h0 - 0.02, CAMP)
    _lettres(m, li, li.L * 0.5, h0 - 0.2, 23, 0.22, 0.28, 0.36, BLANC, 7, 0.1)
    z = zs[2]
    for (l, hh) in ((2.6, 0.7), (1.7, 1.5), (0.9, 2.3)):
        m.boite((0.0, y + 0.6, z + hh * 0.5), (l, l, hh), CREME, 0.02)
        m.boite((0.0, y + 0.6, z + hh + 0.04), (l + 0.1, l + 0.1, 0.09), BETON, 0.02)
    m.revolution([(0.3, 0.0), (0.2, 0.5), (0.1, 1.2), (0.03, 2.2), (0.0, 2.3)], (0.0, y + 0.6, z + 2.3), "zinc", 10)
    for s in (-1, 1):
        p.banniere(m, s * 4.2, -5.0, zs[0] - 0.2, 0.55, 2.6)
        _bac(m, s * 4.0, -3.6, zs[0] + 0.1, 1.4)
    p.huis(m, C[1], 0.0, 1.1, 2.15, VOLET, BETON, 0.09, z=0.08, bord=0.1)
    for t in (-3.4, -1.7, 1.7, 3.4):
        p.fen(m, C[1], t, 1.0, 1.1, 1.7, FER, ep=0.06, bord=0.06, croix=(1, 1), piece=int(t + 5), appui=BETON)
    _parterre(m, -2.6, 3.4, 3.4, 1.5, 2)
    _arbre(m, 3.4, 3.2, 3.4)


# --- Les fermes ----------------------------------------------------------------------------------------------------------------------

def _gerbe(m, x, y, h=0.75):
    m.revolution([(0.2, 0.0), (0.09, h * 0.5), (0.12, h * 0.62), (0.26, h)], (x, y, 0.05), "chaume", 8)


def _tracteur(m, x, y, a=0.0, k=1.0):
    """Le tracteur, l'avant vers -Y avant de tourner de a."""
    (c, s) = (math.cos(a) * k, math.sin(a) * k)
    q = lambda u, v, w: (x + u * c - v * s, y + u * s + v * c, w * k + 0.05)
    B = lambda u, v, w, t, mat, ch=0.0: m.boite(q(u, v, w), (t[0] * k, t[1] * k, t[2] * k), mat, ch, a)
    B(0.0, -0.55, 0.82, (0.5, 1.3, 0.5), CAMP, 0.04)
    B(0.0, -1.22, 0.82, (0.46, 0.06, 0.46), FER)
    B(0.0, 0.35, 0.66, (0.6, 0.8, 0.34), CAMP, 0.03)
    B(0.0, 0.55, 1.05, (0.44, 0.4, 0.08), FER, 0.03)
    m.barre(q(0.14, -0.7, 1.05), q(0.14, -0.7, 1.75), 0.045 * k, FER, 6)
    m.barre(q(0.0, 0.05, 1.0), q(0.0, 0.28, 1.3), 0.02 * k, FER, 4)
    N = 14
    for (R, v, l) in ((0.62, 0.42, 0.55), (0.32, -0.95, 0.42)):
        for e in (-1, 1):
            for i in range(N):
                (t0, t1) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
                m.barre(q(e * l, v + (R - 0.09) * math.cos(t0), R + (R - 0.09) * math.sin(t0)), q(e * l, v + (R - 0.09) * math.cos(t1), R + (R - 0.09) * math.sin(t1)), 0.09 * k, "caoutchouc", 6)
            m.barre(q(e * (l - 0.05), v, R), q(e * (l + 0.05), v, R), R * 0.72 * k, CAMP, 12)


def fermette(m, d, r):
    """La ferme moderne le long de la route : la maison à toit plat, la grange sous sa voûte de béton, le tracteur devant."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    f, yb = -2.7, 1.9
    a = Ligne([(-X, f), (-0.62, f, 0.8), (-0.6, -1.2)], 7)                                 # la maison
    z = 3.1
    m.loft([[(q[0], q[1], zz) for q in a.pts] + [(-0.6, yb, zz), (-X, yb, zz)] for zz in (0.0, z)], ENDUIT)
    m.loft([[(*a.en(s, 0.28 if s > 0.3 else 0.12)[:2], zz) for s in a.entre(0.0, a.L)] + [(-0.6, yb, zz), (-X, yb, zz)] for zz in (z, z + 0.2)], BETON)
    _lame(m, a, 0.0, a.L, 0.0, 0.05, 0.0, 0.4, SOMBRE)
    _porte(m, a, a.a(-3.95), 0.95, 2.1, marquise=0.0)
    _ruban(m, a, a.a(-3.1), a.L - 0.4, 0.95, 1.35, 0.8, 3)
    _lame(m, a, 0.0, a.L - 0.1, 0.0, 0.1, 2.62, 2.82, CAMP)
    (gx, W, hm, hv, n) = (2.2, 5.56, 2.5, 2.1, 12)                                      # la grange
    arc = [(gx - W * 0.5 * math.cos(math.pi * i / n), hm + hv * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(gx - W * 0.5, y, 0.0)] + [(u, y, v) for (u, v) in arc] + [(gx + W * 0.5, y, 0.0)] for y in (f, yb)], ENDUIT)
    m.loft([[(gx + (u - gx) * (1.0 + e), y, hm + (v - hm) * (1.0 + e)) for (e, l) in ((0.0, arc), (0.035, arc[::-1])) for (u, v) in l] for y in (f - 0.12, yb + 0.08)], BETON)
    C = cotes(gx, (f + yb) * 0.5, W, yb - f)
    _sur(m, C[0], 0.0, 1.35, 3.1, 2.7, 0.03, 0.05, "ombre")
    for s in (-1, 1):                                                                # les vantaux, ouverts
        _sur(m, C[0], s * 2.05, 1.35, 1.1, 2.7, 0.1, 0.07, VOLET)
        for q in (0.4, 1.35, 2.3):
            _sur(m, C[0], s * 2.05, q, 1.1, 0.12, 0.13, 0.05, FER)
    m.cylindre((gx, f - 0.03, 3.65), 0.52, 0.06, FER, 18, axe="Y")
    m.cylindre((gx, f - 0.07, 3.65), 0.44, 0.02, "vitre", 18, axe="Y")
    _tracteur(m, gx, -1.9, 0.0, 0.92)
    for (i, t) in enumerate((-1.8, 0.0, 1.8)):
        p.fen(m, C[1], t, 1.1, 0.9, 1.0, FER, ep=0.05, bord=0.05, croix=(1, 1), piece=i + 3, appui=BETON)
    A = cotes(-2.79, (f + yb) * 0.5, 4.38, yb - f)
    for (i, t) in enumerate((-1.2, 1.2)):
        p.fen(m, A[1], t, 1.1, 1.3, 1.1, FER, ep=0.05, bord=0.05, croix=(1, 0), piece=2 * i + 6, appui=BETON)
    _souche(m, -4.6, 0.6, z + 0.2, 1.1, 2)
    _antenne(m, -2.4, 0.8, z + 0.2, 2.0)
    for (i, u) in enumerate((-4.4, -3.8, -3.2, 3.4, 4.0, 4.5)):
        _gerbe(m, u, 2.4 + 0.1 * (i % 2))
    _tonneau(m, -1.4, 2.35, 0.25, 0.66)


def fermette_b(m, d, r):
    """La ferme au silo : la maison à étage, l'étable basse et ses jours, le silo de béton."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    f, yb = -2.7, 1.9
    a = Ligne([(0.6, -1.2), (0.62, f, 0.8), (X, f)], 7)
    z = 5.6
    m.loft([[(q[0], q[1], zz) for q in a.pts] + [(X, yb, zz), (0.6, yb, zz)] for zz in (0.0, z)], ENDUIT)
    m.loft([[(*a.en(s, 0.2)[:2], zz) for s in a.entre(0.0, a.L)] + [(X, yb, zz), (0.6, yb, zz)] for zz in (z, z + 0.18)], BETON)
    _lame(m, a, 0.0, a.L, 0.0, 0.05, 0.0, 0.4, SOMBRE)
    _porte(m, a, a.a(4.1), 0.95, 2.1, marquise=0.24)
    _ruban(m, a, 0.4, a.a(3.3), 0.95, 1.3, 0.8, 2)
    _ruban(m, a, 0.4, a.L - 0.35, 3.55, 1.3, 0.8, 8)
    _lame(m, a, 0.0, a.L, 0.0, 0.1, 2.85, 3.02, BETON)
    (W, x) = (5.58, -X + 5.58 * 0.5)                                                   # l'étable
    m.boite((x, (f + yb) * 0.5 + 0.25, 1.25), (W, yb - f - 0.5, 2.5), ENDUIT)
    m.loft([[(q, f - 0.2, 2.5), (q, yb, 2.95), (q, yb, 3.1), (q, f - 0.2, 2.65)] for q in (-X, -X + W)], BETON)
    m.loft([[(q, f + 0.5, 2.45), (q, yb, 2.45), (q, yb, 2.98)] for q in (-X, -X + W)], ENDUIT)
    C = cotes(x, (f + yb) * 0.5 + 0.25, W, yb - f - 0.5)
    for s in (-X + 0.15, -X + W * 0.5, -X + W - 0.15):
        m.cylindre((s, f - 0.05, 1.25), 0.09, 2.5, BETON, 8)
    for (k, t) in enumerate((-2.0, -0.7)):
        _sur(m, C[0], t, 1.05, 1.0, 2.1, 0.03, 0.04, VOLET)
        _sur(m, C[0], t, 1.05, 1.02, 0.08, 0.07, 0.06, FER)
    _ruban(m, Ligne([(-X, f + 0.5), (-X + W, f + 0.5)]), 3.2, 5.3, 1.25, 0.8, 0.7, 4)
    for t in (-1.9, 0.0, 1.9):
        p.fen(m, C[1], t, 1.3, 1.2, 0.7, FER, ep=0.05, bord=0.05, croix=(2, 0), piece=5, appui=BETON)
    A = cotes(2.79, (f + yb) * 0.5, 4.38, yb - f)
    for e in (0, 1):
        for (i, t) in enumerate((-1.2, 1.2)):
            p.fen(m, A[1], t, 1.05 + 2.6 * e, 1.3, 1.1, FER, ep=0.05, bord=0.05, croix=(1, 0), piece=2 * i + 6 + e, appui=BETON)
    (sx, sy) = (-3.9, 1.6)                                                              # le silo
    m.cylindre((sx, sy, 3.3), 0.95, 6.6, ENDUIT, 20)
    for q in range(5):
        m.cylindre((sx, sy, 0.7 + 1.35 * q), 0.975, 0.08, FER, 20)
    m.cylindre((sx, sy, 5.9), 0.985, 0.4, CAMP, 20)
    m.revolution([(1.03, 0.0), (1.03, 0.1), (0.8, 0.5), (0.4, 0.8), (0.0, 0.9)], (sx, sy, 6.6), "zinc", 20)
    for k in range(14):
        m.barre((sx + 0.98, sy - 0.14, 0.5 + 0.45 * k), (sx + 0.98, sy + 0.14, 0.5 + 0.45 * k), 0.018, FER, 4)
    _souche(m, 4.6, 0.8, z + 0.18, 1.0, 2)
    _antenne(m, 2.2, 0.6, z + 0.18, 2.0)
    for (u, v) in ((-1.0, 2.4), (-0.4, 2.45), (0.2, 2.4)):
        _gerbe(m, u, v)
    _coffre(m, -2.2, 2.4, 0.0, 0.6)


def _etages(fab, n):
    return lambda m, d, r: fab(m, d, r, n)


ETAGES = [("%s%s%s" % (nom, suite, b), _etages(fab, n)) for (n, suite) in ((2, "_ETAGE"), (3, "_IMMEUBLE"))
          for (nom, b, fab) in (("LOGIS", "", logis), ("LOGIS", "_B", logis_b), ("MAISON", "", maison), ("BOUTIQUE", "", boutique), ("BOUTIQUE", "_B", boutique_b))]
VILLE = [("FERMETTE", fermette), ("FERMETTE_B", fermette_b), ("LOGIS", logis), ("LOGIS_B", logis_b), ("LOGIS_OUVRIER", logis_ouvrier), ("LOGIS_OUVRIER_B", logis_ouvrier_b),
         ("MAISON", maison), ("BOUTIQUE", boutique), ("BOUTIQUE_B", boutique_b), ("FABRIQUE", fabrique), ("FABRIQUE_B", fabrique_b), ("BUREAU", bureau), ("BUREAU_B", bureau_b)] + ETAGES

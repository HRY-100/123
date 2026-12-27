# Pièces communes aux modèles des âges : perches, tentes, foyers, claies, rochers, paniers…
# Mêmes conventions que commun.py (mètres, façade vers -Y dans Blender, origine au sol).

import math
import random

from mathutils import Vector

import commun
import matieres


class MaillageAge(commun.Maillage):
    """Maillage dont le fil du bois suit la longueur de chaque pièce."""

    def _uv(self) -> None:
        super()._uv()
        import textures
        uvl = self.bm.loops.layers.uv.verify()
        for f in self.bm.faces:
            if f[self._uv_fixe] or self.mats[f.material_index] not in matieres.FIL:
                continue
            nom = self.mats[f.material_index]
            pave = textures.pave(nom, commun.TEXTURES[nom][1])
            long_ = max(f.edges, key=lambda e: e.calc_length())
            d = long_.verts[1].co - long_.verts[0].co
            if d.length < 1e-6:
                continue
            v_ax = d.normalized()
            if v_ax.z < 0 or (abs(v_ax.z) < 1e-6 and v_ax.x < 0):
                v_ax = -v_ax
            u_ax = v_ax.cross(f.normal).normalized()
            for lp in f.loops:
                co = lp.vert.co
                lp[uvl].uv = (co.dot(u_ax) / pave, co.dot(v_ax) / pave)


def alea(nom: str) -> random.Random:
    import zlib
    return random.Random(zlib.crc32(nom.encode()))


def pol(cx, cy, r, a):
    """Point du cercle ; a en degrés, 0 = devant (la rue), sens horaire vu de dessus."""
    t = math.radians(a)
    return (cx + r * math.sin(t), cy - r * math.cos(t))


def perche(m, a, b, r=0.05, mat="bois_brut", n=5):
    m.barre(a, b, r, mat, n, r * 0.72)


def _cotes(rx, ry):
    """Les quatre côtés d'un rectangle : début et fin sur son pourtour (0 à 1), longueur."""
    p = 4.0 * (rx + ry)
    s, out = 0.0, []
    for long in (2 * rx, 2 * ry, 2 * rx, 2 * ry):
        out.append((s, s + long / p, long))
        s += long / p
    return out


def sur_rectangle(rx, ry, s):
    """Point du pourtour d'un rectangle centré ; s de 0 à 1 depuis le coin avant gauche, par la droite."""
    d = (s % 1.0) * 4.0 * (rx + ry)
    for (x, y, ux, uy, long) in ((-rx, -ry, 1, 0, 2 * rx), (rx, -ry, 0, 1, 2 * ry), (rx, ry, -1, 0, 2 * rx), (-rx, ry, 0, -1, 2 * ry)):
        if d <= long:
            return (x + ux * d, y + uy * d)
        d -= long
    return (-rx, -ry)


def pieux_carres(R, w, n):
    """Places des n pieux d'une clôture carrée de demi-côté R, ouverte de 2 w devant ; un pieu à chaque coin."""
    sommets = [(w, -R), (R, -R), (R, R), (-R, R), (-R, -R), (-w, -R)]
    longs = [abs(b[0] - a[0]) + abs(b[1] - a[1]) for (a, b) in zip(sommets, sommets[1:])]
    nb = [max(1, int((n - 1) * long / sum(longs))) for long in longs]
    while sum(nb) < n - 1:                         # le reste va aux travées les plus longues
        nb[max(range(5), key=lambda i: longs[i] / nb[i])] += 1
    pts = [sommets[0]]
    for (a, b, k) in zip(sommets, sommets[1:], nb):
        pts += [(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k) for i in range(1, k + 1)]
    return pts


TERRAIN = None    # demi-côtés du terrain du jeu (colle.py) : le sol le remplit alors jusqu'aux bords


def sol(m, rng, rx, ry=None, mat="terre_battue", z=0.05, cx=0.0, cy=0.0, n=30, irreg=0.07, herbe=True):
    """Terrain rectangulaire du bâtiment (demi-côtés rx et ry), propre à l'âge : bords droits s'il est pavé, un peu
    ondulés, toujours vers l'intérieur, s'il est en terre. Le bord est abattu : pas d'arête visible."""
    ry = ry or rx
    if TERRAIN and cx == 0.0 and cy == 0.0:
        (rx, ry), irreg, herbe = TERRAIN, 0.0, False
    n = 18 if m.nom.endswith("_lod1") else (n if rx < 7 else n * 2)
    ph = [(k, rng.uniform(0, 6.28), irreg / k ** 0.6) for k in (2, 3, 5)]
    pave = mat == "sol"
    creux = 0.0 if pave else 0.6 * min(rx, ry)
    def bord(s, dedans, h):
        """Point du pourtour ; s de 0 à 1 depuis le coin avant gauche, « dedans » en retrait du bord."""
        d = dedans + creux * sum(a * (0.5 + 0.5 * math.sin(k * 2 * math.pi * s + q)) for (k, q, a) in ph) / 1.8
        x, y = sur_rectangle(rx, ry, s)
        return (cx + x * (1 - d / rx), cy + y * (1 - d / ry), h)
    pas = []                                       # les quatre coins y sont toujours
    for (s0, s1, long) in _cotes(rx, ry):
        nb = 1 if pave else max(2, round(long / (2.0 if m.nom.endswith("_lod1") else 0.8)))
        pas += [s0 + (s1 - s0) * i / nb for i in range(nb)]
    if TERRAIN and cx == 0.0 and cy == 0.0:        # plein, le bord d'aplomb : la route et le voisin le touchent
        m.loft([[bord(s, 0.0, -0.25) for s in pas], [bord(s, 0.0, z) for s in pas]], mat, fermer_debut=False)
        return
    m.loft([[bord(s, 0.0, 0.0) for s in pas], [bord(s, 0.14 if pave else 0.35, z) for s in pas]], mat, fermer_debut=False)
    if m.nom.endswith("_lod1") or not herbe:
        return
    for (x, y, _z) in [bord((i + 0.5) / n, 0.08, 0.0) for i in range(n)]:
        if rng.random() < 0.45:
            continue
        for _ in range(5):                    # touffe : cinq brins
            a, h, l = rng.uniform(0, 6.28), rng.uniform(0.16, 0.34), rng.uniform(0.03, 0.055)
            bx, by = x + rng.uniform(-0.16, 0.16), y + rng.uniform(-0.16, 0.16)
            ca, sa = math.cos(a), math.sin(a)
            pen = rng.uniform(0.04, 0.16)
            m.face([(bx - l * ca, by - l * sa, 0), (bx + l * ca, by + l * sa, 0), (bx - pen * sa, by + pen * ca, h)],
                   "herbe", (sa, -ca, 0.6))
            m.face([(bx - l * ca, by - l * sa, 0), (bx + l * ca, by + l * sa, 0), (bx - pen * sa, by + pen * ca, h)],
                   "herbe", (-sa, ca, 0.6))


def rocher(m, rng, c, r, mat="roche", ech=(1.0, 1.0, 0.8), detail=True, bosses=0.16):
    m.boule(c, r, mat, 1 if detail and r > 0.25 else 0, ech, bosses, rng)


def tente(m, rng, cx, cy, r, h, detail=True, mat="peau", porte=0.0, perches=9, bande=True):
    """Tente conique en peaux : perches croisées au sommet, entrée ouverte sur l'ombre, pierres au pied."""
    n = 14 if detail else 8
    prof = [(1.0, 0.0), (0.86, 0.13), (0.55, 0.42), (0.27, 0.70), (0.09, 0.90)]
    if not detail:
        prof = [prof[0], prof[2], prof[4]]
    ond = [rng.uniform(-0.04, 0.04) for _ in range(n)]
    secs = []
    for (k, t) in prof:
        # Entre deux perches, la peau se creuse un peu.
        secs.append([(*pol(cx, cy, r * k * (1 + ond[i] - (0.045 if i % 2 else 0.0)), porte + 360.0 * (i + 0.5) / n), h * t)
                     for i in range(n)])
    m.loft(secs, mat, fermer_debut=False)
    # Entrée : ouverture sombre, rabats relevés de part et d'autre.
    def rayon(t):
        """Rayon du cône à la hauteur relative t (profil ci-dessus)."""
        pr = [(1.0, 0.0), (0.86, 0.13), (0.55, 0.42), (0.27, 0.70), (0.09, 0.90)]
        for (k0, t0), (k1, t1) in zip(pr, pr[1:]):
            if t <= t1:
                return r * (k0 + (k1 - k0) * (t - t0) / (t1 - t0))
        return r * 0.09
    def pt(k_a, t):
        x, y = pol(cx, cy, rayon(t) + r * 0.035, porte + k_a)
        return (x, y, h * t)
    ouv = [pt(-17, 0.0), pt(17, 0.0), pt(12, 0.26), pt(0, 0.44), pt(-12, 0.26)]
    nx, ny = pol(0, 0, 1, porte)
    m.face(ouv, "ombre", (nx, ny, 0.4))
    if detail:
        for s in (-1, 1):
            a, b, c = pt(s * 16, 0.0), pt(s * 1, 0.45), pt(s * 36, 0.10)
            dehors = Vector((nx, ny, 0.3)) * 0.10
            for signe in (1, -1):
                m.face([tuple(Vector(p) + dehors * (1.0 if signe > 0 else 0.7)) for p in (a, b, c)], "peau_claire",
                       tuple(Vector((nx, ny, 0.3)) * signe))
    # Bande peinte : la marque du joueur.
    if bande:
        t0, t1 = 0.50, 0.57
        s0 = [(*pol(cx, cy, rayon(t0) * (1.03 + ond[i] - (0.045 if i % 2 else 0.0)), porte + 360.0 * (i + 0.5) / n), h * t0) for i in range(n)]
        s1 = [(*pol(cx, cy, rayon(t1) * (1.035 + ond[i] - (0.045 if i % 2 else 0.0)), porte + 360.0 * (i + 0.5) / n), h * t1) for i in range(n)]
        m.loft([s0, s1], "camp", False, False)
    # Perches qui dépassent du sommet, fumée libre.
    k = perches if detail else 4
    for i in range(k):
        a = porte + 360.0 * (i + 0.5) / k + rng.uniform(-6, 6)
        x0, y0 = pol(cx, cy, r * 0.12, a)
        x1, y1 = pol(cx, cy, -r * rng.uniform(0.16, 0.26), a)
        perche(m, (x0, y0, h * 0.86), (x1, y1, h * rng.uniform(1.12, 1.24)), 0.045, n=5 if detail else 3)
    if detail:
        for i in range(perches):
            a = porte + 24 + (360.0 - 48) * i / (perches - 1)
            x, y = pol(cx, cy, r * 1.03, a)
            rocher(m, rng, (x, y, 0.06), rng.uniform(0.13, 0.21), detail=False)


def foyer(m, rng, cx, cy, r=0.6, detail=True, feu=True):
    """Cercle de pierres, cendres, bûches en étoile, flammes."""
    n = (10 if detail else 6)
    m.cylindre((cx, cy, 0.05), r * 0.9, 0.06, "cendre", 10 if detail else 6)
    for i in range(n):
        x, y = pol(cx, cy, r, 360.0 * i / n + rng.uniform(-6, 6))
        rocher(m, rng, (x, y, 0.09), r * rng.uniform(0.24, 0.31), detail=False)
    for i in range(5 if detail else 3):
        a = 360.0 * i / (5 if detail else 3) + 20
        x0, y0 = pol(cx, cy, r * 0.72, a)
        perche(m, (x0, y0, 0.12), (cx, cy, 0.12 + r * 0.55), 0.055, n=5 if detail else 3)
    if feu:
        m.cylindre((cx, cy, 0.10), r * 0.45, 0.06, "braise", 7)
        for i in range(5 if detail else 2):
            a = 72.0 * i + rng.uniform(-20, 20)
            x, y = pol(cx, cy, r * (0.0 if i == 0 else 0.22), a)
            h = r * (1.25 if i == 0 else rng.uniform(0.6, 0.95))
            m.revolution([(r * 0.05, 0.12), (r * 0.13, 0.12 + h * 0.25), (r * 0.06, 0.12 + h * 0.62), (0.0, 0.12 + h)],
                         (x, y, 0.0), "flamme", 5 if detail else 3)


def claie(m, rng, cx, cy, L, h, rot=0.0, detail=True, quoi="viande", rangs=2):
    """Séchoir : deux chevalets, des traverses, des lanières de viande ou des poissons."""
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    def P(x, y, z):
        return (cx + x * ca - y * sa, cy + x * sa + y * ca, z)
    for s in (-1, 1):
        for t in (-1, 1):
            perche(m, P(s * L * 0.5, t * 0.55, 0.0), P(s * L * 0.5, -t * 0.12, h * 1.1), 0.05, n=5 if detail else 3)
    for k in range(rangs):
        z = h - k * h * 0.42
        ys = [0.0] if k == 0 else [-0.27, 0.27]
        for y in ys:
            perche(m, P(-L * 0.58, y, z), P(L * 0.58, y, z), 0.035, n=5 if detail else 3)
            if not detail:
                for s in (-0.22, 0.22):
                    m.boite(P(s * L, y, z - 0.22), (L * 0.36, 0.05, 0.36), quoi, 0.0, math.radians(rot))
                continue
            nb = int(L / 0.24)
            for i in range(nb):
                if rng.random() < 0.12:
                    continue
                x = -L * 0.45 + L * 0.9 * i / max(1, nb - 1)
                if quoi == "poisson":
                    c = P(x, y, z - 0.23)
                    m.boule(c, 0.075, "poisson", 0, (0.45, 1.0, 2.5))
                    m.boite(P(x, y, z - 0.45), (0.02, 0.13, 0.09), "poisson", 0.0, math.radians(rot))
                else:
                    l = rng.uniform(0.28, 0.44)
                    m.boite(P(x, y, z - l * 0.5), (0.13, 0.035, l), quoi, 0.0, math.radians(rot) + rng.uniform(-0.3, 0.3))


def peau_tendue(m, cx, cy, l, h, rot=0.0, detail=True, penche=0.16):
    """Peau tendue dans un cadre de perches, pour la racler et la sécher."""
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    def P(x, z, y=0.0):
        y = y + z * penche
        return (cx + x * ca - y * sa, cy + x * sa + y * ca, z)
    for s in (-1, 1):
        perche(m, P(s * l * 0.5, 0.0), P(s * l * 0.5, h * 1.08), 0.05, n=5 if detail else 3)
        perche(m, P(s * l * 0.4, h * 0.8), P(s * l * 0.4, 0.02, h * 0.55), 0.04, n=5 if detail else 3)
    for z in (0.16, 0.97):
        perche(m, P(-l * 0.58, h * z), P(l * 0.58, h * z), 0.045, n=5 if detail else 3)
    contour = [(-0.16, 0.24), (-0.36, 0.20), (-0.27, 0.38), (-0.30, 0.66), (-0.40, 0.90), (-0.17, 0.82), (0.0, 0.92),
               (0.17, 0.82), (0.40, 0.90), (0.30, 0.66), (0.27, 0.38), (0.36, 0.20), (0.16, 0.24), (0.0, 0.30)]
    n = Vector((sa, -ca, 0.2))
    m.face([P(x * l, z * h, -0.02) for (x, z) in contour], "peau_claire", tuple(n))
    m.face([P(x * l, z * h, 0.0) for (x, z) in contour], "peau", tuple(-n))
    if detail:
        for (x, z) in ((-0.36, 0.20), (-0.40, 0.90), (0.40, 0.90), (0.36, 0.20), (-0.30, 0.66), (0.30, 0.66)):
            m.barre(P(x * l, z * h, -0.01), P(math.copysign(0.5, x) * l, z * h, 0.0), 0.012, "corde", 3)


def panier(m, cx, cy, r=0.28, h=0.32, contenu=None, detail=True, z=0.0):
    n = 9 if detail else 6
    m.revolution([(r * 0.72, z), (r, z + h * 0.6), (r * 0.94, z + h), (r * 0.80, z + h), (r * 0.74, z + h * 0.72)],
                 (cx, cy, 0), "vannerie", n)
    if contenu:
        m.revolution([(r * 0.78, z + h * 0.74), (r * 0.5, z + h * 0.98), (0.0, z + h * 1.1)], (cx, cy, 0), contenu, n)


def lances(m, rng, cx, cy, detail=True, n=4, h=2.1, support=True):
    """Râtelier : lances à pointe de silex appuyées sur une traverse."""
    if support:
        for s in (-1, 1):
            perche(m, (cx + s * 0.55, cy + 0.25, 0), (cx + s * 0.55, cy + 0.25, 1.15), 0.05, n=5 if detail else 3)
        perche(m, (cx - 0.7, cy + 0.25, 1.1), (cx + 0.7, cy + 0.25, 1.1), 0.04, n=5 if detail else 3)
    for i in range(n):
        x = cx - 0.42 + 0.84 * i / max(1, n - 1)
        b = Vector((x + rng.uniform(-0.05, 0.05), cy + 0.42, h * rng.uniform(0.95, 1.05)))
        a = Vector((x, cy - 0.15, 0.0))
        m.barre(a, b, 0.02, "bois_taille", 4 if detail else 3)
        d = (b - a).normalized()
        m.barre(b - d * 0.05, b + d * 0.20, 0.038, "silex", 4, 0.002)


def tas_bois(m, rng, cx, cy, L=1.2, detail=True, rot=0.0):
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    rangs = (4, 3, 2) if detail else (2, 1)
    for k, nb in enumerate(rangs):
        for i in range(nb):
            y, z = (i - (nb - 1) * 0.5) * 0.2, 0.1 + k * 0.17
            a, b = -L * 0.5 + rng.uniform(-0.06, 0.06), L * 0.5 + rng.uniform(-0.06, 0.06)
            perche(m, (cx + a * ca - y * sa, cy + a * sa + y * ca, z), (cx + b * ca - y * sa, cy + b * sa + y * ca, z), 0.1,
                   n=6 if detail else 4)


def tronc_assis(m, a, b, r=0.17, detail=True):
    m.barre((*a, r * 0.85), (*b, r * 0.85), r, "bois_brut", 8 if detail else 5, r * 0.92)


def auvent(m, rng, cx, cy, L, P, h, detail=True, mat="peau", rot=0.0, marque=True):
    """Abri ouvert vers la rue : couverture en pente douce (bien visible de haut), dossier jusqu'au sol."""
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    def Q(x, y, z):
        return (cx + x * ca - y * sa, cy + x * sa + y * ca, z)
    n = 5 if detail else 3
    ha = h * 0.62                                  # hauteur à l'arrière
    for s in (-1, 1):
        perche(m, Q(s * L * 0.47, -P * 0.42, 0), Q(s * L * 0.47, -P * 0.42, h * 1.14), 0.065, n=n)
        perche(m, Q(s * L * 0.47, P * 0.42, 0), Q(s * L * 0.47, P * 0.42, ha * 1.12), 0.06, n=n)
    perche(m, Q(-L * 0.56, -P * 0.42, h), Q(L * 0.56, -P * 0.42, h), 0.055, n=n)
    perche(m, Q(-L * 0.54, P * 0.42, ha), Q(L * 0.54, P * 0.42, ha), 0.05, n=n)
    pente = (h - ha) / (0.84 * P)
    for i in range(6 if detail else 3):
        x = -L * 0.48 + L * 0.96 * i / (5 if detail else 2)
        perche(m, Q(x, -P * 0.62, h + 0.05 + 0.2 * P * pente), Q(x + rng.uniform(-0.05, 0.05), P * 0.55, ha + 0.05 - 0.13 * P * pente), 0.04, n=n)
    cols = 9 if detail else 3
    lig = [(-0.58, h + 0.16 * P * pente), (-0.25, h - 0.17 * P * pente), (0.1, h - 0.52 * P * pente), (0.44, ha - 0.02 * P * pente),
           (0.56, ha * 0.55), (0.64, 0.03)]
    if not detail:
        lig = [lig[0], lig[3], lig[5]]
    grille = []
    for k, (y, z) in enumerate(lig):
        grille.append([Q(-L * 0.53 + L * 1.06 * i / (cols - 1), y * P + rng.uniform(-0.04, 0.04) - (0.10 if k == 0 and i % 2 else 0.0),
                         max(0.02, z + 0.11 - (0.07 if i % 2 else 0.0) + rng.uniform(-0.02, 0.02))) for i in range(cols)])
    bas = Vector(Q(0, 0, 0)) + Vector((0, 0, h * 0.3))
    for a in range(len(grille) - 1):
        for i in range(cols - 1):
            q = [grille[a][i], grille[a][i + 1], grille[a + 1][i + 1], grille[a + 1][i]]
            dehors = sum((Vector(v) for v in q), Vector()) / 4 - bas
            m.face(q, mat, tuple(dehors))
            r_ = -dehors.normalized() * 0.045
            m.face([tuple(Vector(v) + r_) for v in q], "peau_claire" if mat != "feuille_seche" else mat, tuple(-dehors))
    if marque:
        fanions(m, Q(-L * 0.5, -P * 0.62, h * 0.985), Q(L * 0.5, -P * 0.62, h * 0.985), max(5, int(L * 2.2)) if detail else 4)
    return Q


def fanions(m, a, b, n, h=0.34, mat="camp"):
    """Pendeloques triangulaires teintes à l'ocre : la marque du joueur sur les abris."""
    a, b = Vector(a), Vector(b)
    u = (b - a) / n
    nx = Vector((u.y, -u.x, 0.0)).normalized()
    for i in range(n):
        p0, p1 = a + u * (i + 0.12), a + u * (i + 0.88)
        q = [p0, p1, (p0 + p1) * 0.5 - Vector((0, 0, h * (1.0 if i % 2 else 0.72)))]
        m.face([tuple(v) for v in q], mat, tuple(nx))
        m.face([tuple(v - nx * 0.02) for v in q], mat, tuple(-nx))
    m.barre(tuple(a), tuple(b), 0.018, "corde", 3)


def cloture(m, r, R, rangs, trou=16, n=22, h=1.15):
    """Clôture carrée (demi-côté R) de pieux et de branches ; ouverture devant, fermée de deux perches."""
    pts = [(x * k, y * k) for ((x, y), k) in zip(pieux_carres(R, R * math.sin(math.radians(trou)), n), [r.uniform(0.99, 1.01) for _ in range(n)])]
    for (x, y) in pts:
        m.barre((x, y, -0.1), (x + r.uniform(-0.05, 0.05), y + r.uniform(-0.05, 0.05), h * r.uniform(0.95, 1.2)), 0.07, "bois_brut", 6, 0.05)
    for k in range(rangs):
        z = 0.28 + (h - 0.4) * k / max(1, rangs - 1)
        for (a, b) in zip(pts, pts[1:]):
            perche(m, (a[0], a[1], z + r.uniform(-0.07, 0.07)), (b[0], b[1], z + r.uniform(-0.07, 0.07)), 0.045, n=5)
    a, b = pts[0], pts[-1]
    for z in (0.45, 0.9):
        perche(m, (a[0] + 0.25, a[1] - 0.06, z), (b[0] - 0.25, b[1] - 0.06, z), 0.04, n=5)
    fanions(m, (a[0], a[1] - 0.1, 1.12), (b[0], b[1] - 0.1, 1.12), 7, 0.28)


def auge(m, x, y, L=1.7, rot=0.0):
    """Tronc creusé, plein d'eau."""
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    def P(u, v, z):
        return (x + c * u - s * v, y + s * u + c * v, z)
    ext = [[P(u, v, z) for (v, z) in ((-0.3, 0.42), (-0.26, 0.12), (0.26, 0.12), (0.3, 0.42), (0.2, 0.42), (0.16, 0.24), (-0.16, 0.24), (-0.2, 0.42))]
           for u in (-L / 2, L / 2)]
    m.loft(ext, "bois_brut")
    m.face([P(-L / 2 + 0.1, -0.18, 0.36), P(L / 2 - 0.1, -0.18, 0.36), P(L / 2 - 0.1, 0.18, 0.36), P(-L / 2 + 0.1, 0.18, 0.36)], "eau", (0, 0, 1))
    for u in (-L / 2 + 0.06, L / 2 - 0.06):
        m.boite(P(u, 0, 0.3), (0.12, 0.4, 0.24), "bois_brut", 0.0, math.radians(rot))


def meule(m, r, x, y, R=0.9, h=1.3):
    """Tas d'herbe sèche autour d'un piquet."""
    m.revolution([(R * 0.92, 0.0), (R, h * 0.25), (R * 0.72, h * 0.62), (R * 0.25, h * 0.95), (0.0, h)], (x, y, 0), "feuille_seche", 11)
    m.barre((x, y, h * 0.8), (x + 0.03, y, h * 1.25), 0.035, "bois_brut", 4)


def toit(m, cx, cy, w, d, z, h, mat, deb=0.45, ep=0.18, axe="X", croupe=0.0, pignon=None):
    """Toit à deux pans (ou à croupes : croupe = recul du faîtage aux deux bouts), épais, sans zinc."""
    A, B = (w * 0.5, d * 0.5) if axe == "X" else (d * 0.5, w * 0.5)
    def P(a, b, zz):
        return (cx + a, cy + b, zz) if axe == "X" else (cx + b, cy + a, zz)
    k = h / B
    zb = z - deb * k
    if croupe > 0.0:
        bord = [(-A - deb, -B - deb), (A + deb, -B - deb), (A + deb, B + deb), (-A - deb, B + deb)]
        f = A - croupe
        faite = [(-f, 0.0), (f, 0.0)]
        b0 = [P(a, b, zb) for (a, b) in bord]
        b1 = [P(a, b, zb + ep) for (a, b) in bord]
        f1 = [P(a, b, z + h + ep) for (a, b) in faite]
        for (i, j) in ((0, 1), (1, 2), (2, 3), (3, 0)):
            c = Vector(b0[i]) + Vector(b0[j]) - 2 * Vector((cx, cy, zb))
            m.face([b0[i], b0[j], b1[j], b1[i]], mat, tuple(c))
        m.face([b1[0], b1[1], f1[1], f1[0]], mat, tuple(Vector(P(0, -1, 0)) - Vector((cx, cy, -1.0))))
        m.face([b1[2], b1[3], f1[0], f1[1]], mat, tuple(Vector(P(0, 1, 0)) - Vector((cx, cy, -1.0))))
        m.face([b1[1], b1[2], f1[1]], mat, tuple(Vector(P(1, 0, 0)) - Vector((cx, cy, -1.0))))
        m.face([b1[3], b1[0], f1[0]], mat, tuple(Vector(P(-1, 0, 0)) - Vector((cx, cy, -1.0))))
        m.face(b0, mat, (0, 0, -1))
        m.barre(f1[0], f1[1], 0.11, mat, 5)
        return
    for s in (-1, 1):
        sec = [(s * (B + deb), zb), (0.0, z + h), (0.0, z + h + ep * 1.2), (s * (B + deb), zb + ep)]
        m.loft([[P(a, b, zz) for (b, zz) in sec] for a in (-A - deb * 0.8, A + deb * 0.8)], mat)
    m.barre(P(-A - deb * 0.8, 0, z + h + ep), P(A + deb * 0.8, 0, z + h + ep), 0.12, mat, 5)
    if pignon:
        m.loft([[P(a, b, zz) for (b, zz) in ((-B, z), (B, z), (0.0, z + h))] for a in (-A, A)], pignon)


def bas_cote(m, x0, x1, y, D, z0, z1, toit_, bois="bois_taille", ep=0.12):
    """Passage couvert le long d'une maison : un pan de toit de son mur (x0, à z0) au bord du terrain (x1, à z1), sur poteaux."""
    s = 1 if x1 > x0 else -1
    a, b = y - D * 0.5, y + D * 0.5
    m.loft([[(x0, q, z0), (x1, q, z1), (x1, q, z1 + ep), (x0, q, z0 + ep)] for q in (a - 0.25, b + 0.15)], toit_)
    for i in range(4):
        q = a + 0.1 + (D - 0.2) * i / 3
        m.boite((x1 - s * 0.12, q, z1 * 0.5), (0.16, 0.16, z1), bois, 0.02)
        m.barre((x1 - s * 0.12, q, z1 - 0.05), (x0, q, z0 - 0.05), 0.055, bois, 4)
    m.boite((x1 - s * 0.12, y, z1 - 0.06), (0.16, D + 0.2, 0.16), bois, 0.02)


def fen(m, cote, t, z, l, h, cad="bois_sombre", verre="vitre_fenetre", ep=0.12, bord=0.10, croix=(1, 1), piece=0, appui=None):
    """Fenêtre posée sur un côté (commun.cotes) : t le long du côté, z le bas ; croix : petits bois."""
    zc = z + h * 0.5
    if m.nom.endswith("_lod1"):                    # de loin : encadrement et vitre à plat
        commun.vitre_sur_cote(m, cote, t, zc, l + 2 * bord, h + 2 * bord, 0.03, cad)
        commun.vitre_sur_cote(m, cote, t, zc, l, h, 0.05, verre, piece)
        return
    commun.vitre_sur_cote(m, cote, t, zc, l, h, 0.02, verre, piece)
    commun.cadre(m, cote, t, zc, l, h, bord, 0.0, ep, cad)
    for i in range(croix[0]):
        commun._piece_sur_cote(m, cote, t - l * 0.5 + l * (i + 1) / (croix[0] + 1), zc, 0.06, h, ep * 0.75, 0.05, cad)
    for i in range(croix[1]):
        commun._piece_sur_cote(m, cote, t, z + h * (i + 1) / (croix[1] + 1), l, 0.055, ep * 0.7, 0.045, cad)
    if appui:
        commun._piece_sur_cote(m, cote, t, z - bord - 0.05, l + 2 * bord + 0.2, 0.12, ep + 0.1, ep + 0.1, appui)


def huis(m, cote, t, l, h, vantail="bois_sombre", cad="bois_sombre", ep=0.18, z=0.0, bord=0.14):
    """Porte pleine à deux ais, encadrement et seuil."""
    commun._piece_sur_cote(m, cote, t, z + h * 0.5, l, h, 0.06, 0.05, vantail)
    for s in (-1, 1):
        commun._piece_sur_cote(m, cote, t + s * (l + bord) * 0.5, z + h * 0.5, bord, h, ep, ep, cad)
    commun._piece_sur_cote(m, cote, t, z + h + bord * 0.5, l + 2 * bord, bord, ep, ep, cad)


def banniere(m, x, y, z, l=0.6, h=1.6, face=(0, -1)):
    """Bannière du joueur, pendue à une hampe perpendiculaire au mur ou à une perche."""
    nx, ny = face
    ux, uy = -ny, nx
    pts = [(-0.5, 0.0), (0.5, 0.0), (0.5, -0.8), (0.0, -1.0), (-0.5, -0.8)]
    for s in (1, -1):
        m.face([(x + ux * a * l + nx * 0.015 * s, y + uy * a * l + ny * 0.015 * s, z + b * h) for (a, b) in pts], "camp", (nx * s, ny * s, 0))


def pieux(m, rng, pts, detail=True, h=1.5):
    """Pieux appointés penchés vers l'extérieur ; pts : (x, y, direction x, direction y)."""
    for (x, y, dx, dy) in pts:
        hh = h * rng.uniform(0.85, 1.1)
        b = Vector((x + dx * 0.55, y + dy * 0.55, hh))
        a = Vector((x, y, 0.0))
        d = (b - a).normalized()
        m.barre(a, b, 0.075, "bois_brut", 5 if detail else 3)
        m.barre(b, b + d * 0.28, 0.075, "bois_taille", 5 if detail else 3, 0.004)


def defense_os(m, x, y, dirx, diry, h, r=0.13, detail=True):
    """Défense de mammouth plantée au sol, courbée vers (dirx, diry)."""
    secs = []
    k = 7 if detail else 4
    n = 7 if detail else 4
    for i in range(k):
        t = i / (k - 1)
        a = t * math.radians(100)
        cx = x + dirx * h * 0.62 * (1 - math.cos(a))
        cy = y + diry * h * 0.62 * (1 - math.cos(a))
        cz = h * math.sin(min(a, math.pi / 2)) - h * 0.06 * max(0.0, a - math.pi / 2)
        rr = max(0.015, r * (1.0 - 0.85 * t))
        # Section perpendiculaire à la courbe (dans le plan de la courbe).
        tx, tz = math.sin(a) * 0.62, math.cos(a)
        L = math.hypot(tx, tz)
        ux, uz = tz / L, -tx / L
        secs.append([(cx + dirx * ux * rr * math.cos(b) - diry * rr * math.sin(b),
                      cy + diry * ux * rr * math.cos(b) + dirx * rr * math.sin(b), cz + uz * rr * math.cos(b))
                     for b in [2 * math.pi * j / n for j in range(n)]])
    m.loft(secs, "os")


def crane(m, x, y, z, s=1.0, detail=True, face=0.0):
    """Crâne à bois (cervidé) : totem, entrée de camp."""
    fx, fy = pol(0, 0, 1, face)
    m.boule((x, y, z), 0.17 * s, "os", 1 if detail else 0, (0.8, 0.9, 1.0))
    m.barre((x, y, z), (x + fx * 0.38 * s, y + fy * 0.38 * s, z - 0.2 * s), 0.11 * s, "os", 6 if detail else 4, 0.05 * s)
    for sgn in (-1, 1):
        lx, ly = -fy * sgn, fx * sgn
        p = [Vector((x, y, z + 0.1 * s)), Vector((x + lx * 0.35 * s, y + ly * 0.35 * s, z + 0.35 * s)),
             Vector((x + lx * 0.5 * s, y + ly * 0.5 * s, z + 0.75 * s)), Vector((x + lx * 0.38 * s, y + ly * 0.38 * s, z + 1.05 * s))]
        for i in range(3):
            m.barre(p[i], p[i + 1], (0.04 - 0.009 * i) * s, "os", 5 if detail else 3, (0.031 - 0.009 * i) * s)
        if detail:
            m.barre(p[1], p[1] + Vector((fx * 0.25, fy * 0.25, 0.25)) * s, 0.025 * s, "os", 4, 0.004)
            m.barre(p[2], p[2] + Vector((lx * 0.22, ly * 0.22, 0.22)) * s, 0.02 * s, "os", 4, 0.004)

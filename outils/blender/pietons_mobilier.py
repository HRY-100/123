# Passants, mobilier urbain et végétation de CITÉ.
#
# Passants : debout, de face vers -Y (+Z dans Godot), pieds à l'origine. « haut » et « bas »
# sont les couleurs teintées par instance dans le jeu (peds.gd, SHIRTS). Silhouettes lissées en
# marche, autour de 1 000 triangles en LOD0 et quelques centaines en LOD1 : le jeu en affiche
# jusqu'à 2 000 (peds.gd, MAX_PEDS), le LOD1 sert au-delà de quelques dizaines de mètres.

import math

from commun import arbre


def _ellipse(cx, cy, z, rx, ry, n):
    return [(cx + rx * math.cos(2 * math.pi * k / n), cy + ry * math.sin(2 * math.pi * k / n), z)
            for k in range(n)]


def _membre(m, chaine, mat, n):
    """Membre lissé : chaine = liste de (point (x, y, z), rayon x, rayon y), sections horizontales
    si le membre est plutôt vertical, sinon perpendiculaires à l'axe."""
    secs = []
    for k, (p, rx, ry) in enumerate(chaine):
        a = chaine[max(0, k - 1)][0]
        b = chaine[min(len(chaine) - 1, k + 1)][0]
        d = [b[i] - a[i] for i in range(3)]
        L = math.sqrt(sum(c * c for c in d)) or 1.0
        t = [c / L for c in d]
        # Base orthonormée autour de l'axe t.
        ref = (1.0, 0.0, 0.0) if abs(t[0]) < 0.9 else (0.0, 1.0, 0.0)
        u = [t[1] * ref[2] - t[2] * ref[1], t[2] * ref[0] - t[0] * ref[2], t[0] * ref[1] - t[1] * ref[0]]
        lu = math.sqrt(sum(c * c for c in u))
        u = [c / lu for c in u]
        v = [t[1] * u[2] - t[2] * u[1], t[2] * u[0] - t[0] * u[2], t[0] * u[1] - t[1] * u[0]]
        sec = []
        for j in range(n):
            ca, sa = math.cos(2 * math.pi * j / n), math.sin(2 * math.pi * j / n)
            sec.append(tuple(p[i] + u[i] * rx * ca + v[i] * ry * sa for i in range(3)))
        secs.append(sec)
    m.loft(secs, mat)


def _personne(m, detail, s=1.0, jupe=False, cheveux_longs=False, canne=False, voute=0.0,
              mat_cheveux="cheveux", manches_longues=False, sac=None, pas_=0.12):
    """Silhouette lissée en marche : jambes et bras en sections elliptiques, buste galbé, tête et
    chevelure. s : échelle (enfant 0,62). sac : None, « dos » (sac à dos) ou « main » (cabas)."""
    n = 8 if detail else 5
    hy = -voute
    hanche = 0.92 * s
    # Jambes (une en avant, une en arrière) et chaussures.
    for sx, av in ((-1, 1), (1, -1)):
        yp = -av * pas_ * s
        x0, x1 = sx * 0.09 * s, sx * 0.1 * s
        ch = [((x0, 0.0, hanche + 0.02 * s), 0.085 * s, 0.09 * s),
              ((x0 * 1.02, yp * 0.25, hanche - 0.15 * s), 0.075 * s, 0.08 * s),
              ((x1, yp * 0.55, hanche - 0.44 * s), 0.052 * s, 0.056 * s),
              ((x1, yp * 0.75, hanche - 0.58 * s), 0.055 * s, 0.06 * s),
              ((x1, yp * 0.95, 0.12 * s), 0.038 * s, 0.04 * s),
              ((x1, yp, 0.08 * s), 0.035 * s, 0.037 * s)]
        _membre(m, ch, "bas", n)
        pied = [((x1, yp + 0.06 * s, 0.05 * s), 0.045 * s, 0.045 * s), ((x1, yp - 0.04 * s, 0.045 * s), 0.05 * s, 0.04 * s),
                ((x1, yp - 0.13 * s, 0.035 * s), 0.042 * s, 0.03 * s), ((x1, yp - 0.155 * s, 0.03 * s), 0.02 * s, 0.02 * s)]
        _membre(m, pied, "chaussures", 6 if detail else 4)
    if jupe:
        secs = [_ellipse(0, 0, hanche + 0.04 * s, 0.17 * s, 0.12 * s, n + 2),
                _ellipse(0, 0, hanche - 0.18 * s, 0.22 * s, 0.17 * s, n + 2),
                _ellipse(0, 0, hanche - 0.4 * s, 0.26 * s, 0.21 * s, n + 2)]
        m.loft(secs, "bas")
    # Buste : bassin (« bas »), taille, poitrine, épaules (« haut »).
    buste = [(hanche - 0.03 * s, 0.165, 0.11, 0.0), (hanche + 0.08 * s, 0.155, 0.105, 0.0),
             (hanche + 0.2 * s, 0.145, 0.1, 0.3), (hanche + 0.36 * s, 0.175, 0.115, 0.6),
             (hanche + 0.46 * s, 0.19, 0.1, 0.8), (hanche + 0.53 * s, 0.12, 0.08, 1.0),
             (hanche + 0.55 * s, 0.06, 0.05, 1.0)]
    secs = [_ellipse(0, hy * f, z, rx * s, ry * s, n + 2) for (z, rx, ry, f) in buste]
    m.loft(secs, lambda i, j: "bas" if i == 0 and j != -1 else ("bas" if (i, j) == (0, -1) else "haut"))
    ep = hanche + 0.47 * s
    # Bras : balancement opposé aux jambes ; manche puis avant-bras et main.
    for sx, av in ((-1, -1), (1, 1)):
        yb = -av * pas_ * 0.8 * s + hy
        epaule = (sx * 0.2 * s, hy, ep)
        coude = (sx * 0.235 * s, yb * 0.5 + hy * 0.5, hanche + 0.2 * s)
        poignet = (sx * 0.245 * s, yb, hanche - 0.04 * s)
        m.boule((epaule[0] * 0.85, epaule[1], epaule[2] - 0.015 * s), 0.06 * s, "haut", 1 if detail else 0)
        _membre(m, [(epaule, 0.058 * s, 0.058 * s), (coude, 0.045 * s, 0.045 * s)], "haut", n - 2)
        _membre(m, [(coude, 0.043 * s, 0.043 * s), (poignet, 0.032 * s, 0.03 * s)],
                "haut" if manches_longues else "peau", n - 2)
        m.boule((poignet[0], poignet[1], poignet[2] - 0.05 * s), 0.042 * s, "peau", 1 if detail else 0,
                (0.7, 0.9, 1.3))
    # Cou, tête, nez, cheveux.
    m.cylindre((0, hy, ep + 0.1 * s), 0.045 * s, 0.1 * s, "peau", n - 2)
    tete = (0, hy - 0.01 * s, ep + 0.25 * s)
    m.sphere(tete, 0.1 * s, "peau", 12 if detail else 6, 8 if detail else 4, (0.88, 1.0, 1.18))
    if detail:
        m.boule((0, tete[1] - 0.098 * s, tete[2] - 0.01 * s), 0.018 * s, "peau", 0, (0.8, 1.0, 1.2))
        for sx in (-1, 1):   # oreilles
            m.boule((sx * 0.088 * s, tete[1] + 0.005 * s, tete[2]), 0.022 * s, "peau", 0, (0.5, 0.9, 1.3))
    m.sphere((0, tete[1] + 0.025 * s, tete[2] + 0.035 * s), 0.104 * s, mat_cheveux, 12 if detail else 6,
             6 if detail else 3, (0.93, 1.0, 0.95))
    if cheveux_longs:
        m.loft([_ellipse(0, tete[1] + 0.04 * s, tete[2] - z * s, rx * s, ry * s, n)
                for (z, rx, ry) in ((0.0, 0.098, 0.085), (0.12, 0.1, 0.07), (0.24, 0.085, 0.05))], mat_cheveux)
    if canne:
        m.barre((0.3 * s, hy - 0.12 * s, hanche - 0.08 * s), (0.34 * s, -0.16 * s, 0.0), 0.012, "bois", 5)
        m.barre((0.3 * s, hy - 0.12 * s, hanche - 0.08 * s), (0.26 * s, hy - 0.12 * s, hanche - 0.06 * s), 0.012,
                "bois", 5)
    if sac == "dos":
        m.boite((0, hy + 0.17 * s, hanche + 0.3 * s), (0.26 * s, 0.13 * s, 0.34 * s), "sac", 0.04 * s)
        for sx in (-1, 1):
            m.boite((sx * 0.1 * s, hy + 0.035 * s, hanche + 0.38 * s), (0.03 * s, 0.19 * s, 0.03 * s), "sac")
    elif sac == "main":
        x = 0.3 * s
        m.boite((x, 0.04 * s, hanche - 0.25 * s), (0.08 * s, 0.3 * s, 0.32 * s), "sac", 0.02 * s)
        m.barre((x, -0.06 * s, hanche - 0.09 * s), (0.26 * s, -0.04 * s, hanche - 0.07 * s), 0.008, "sac", 4)


def homme(m, detail):
    _personne(m, detail, manches_longues=True)


def femme(m, detail):
    _personne(m, detail, s=0.96, jupe=True, cheveux_longs=True, sac="main")


def enfant(m, detail):
    _personne(m, detail, s=0.62, sac="dos", pas_=0.15)


def senior(m, detail):
    _personne(m, detail, s=0.97, canne=True, voute=0.06, mat_cheveux="blanc", manches_longues=True, pas_=0.07)


# --- Mobilier et végétation -----------------------------------------------------------------

def arbre_feuillu(m, detail):
    arbre(m, 0, 0, 7.0, False, detail)


def grand_arbre(m, detail):
    arbre(m, 0, 0, 11.0, False, detail)


def conifere(m, detail):
    arbre(m, 0, 0, 9.0, True, detail)


def buisson(m, detail):
    if not detail:
        m.boule((0, 0, 0.45), 0.7, "feuillage", 1, (1.2, 1.0, 0.7))
        return
    import random
    rng = random.Random(5)
    for k in range(5):
        a = 2 * math.pi * k / 5
        m.boule((math.cos(a) * 0.35, math.sin(a) * 0.3, 0.4 + rng.uniform(-0.05, 0.1)), rng.uniform(0.35, 0.45),
                rng.choice(("feuillage", "feuillage_clair", "feuillage_fonce")), 1, (1.0, 1.0, 0.85), 0.15, rng)
    m.boule((0, 0, 0.6), 0.45, "feuillage", 1, (1.0, 1.0, 0.8), 0.12, rng)


def lampadaire(m, detail):
    seg = 10 if detail else 5
    m.cylindre((0, 0, 0.3), 0.14, 0.6, "metal_sombre", seg, rayon_haut=0.1)              # socle
    m.cylindre((0, 0, 3.3), 0.08, 5.4, "metal_sombre", seg, rayon_haut=0.05)
    # Crosse : quart d'ellipse, verticale au départ du mât, horizontale sous la lanterne.
    k_max = 6 if detail else 2
    pts = [(0, -1.1 + 1.1 * math.cos(math.pi * 0.5 * k / k_max), 5.85 + 0.45 * math.sin(math.pi * 0.5 * k / k_max))
           for k in range(k_max + 1)]
    for p0, p1 in zip(pts, pts[1:]):
        m.barre(p0, p1, 0.04, "metal_sombre", 6)
    _x, ye, ze = pts[-1]
    m.boite((0, ye - 0.15, ze - 0.05), (0.34, 0.6, 0.1), "metal_sombre", 0.03)               # lanterne
    m.boite((0, ye - 0.15, ze - 0.12), (0.26, 0.48, 0.04), "phare")


def banc(m, detail):
    if detail:
        for k in range(3):   # lattes d'assise et de dossier
            m.boite((0, -0.15 + k * 0.15, 0.45), (1.8, 0.12, 0.04), "bois", 0.01)
            m.boite((0, 0.24, 0.6 + k * 0.13), (1.8, 0.03, 0.1), "bois", 0.01)
    else:
        m.boite((0, 0, 0.45), (1.8, 0.45, 0.06), "bois")
        m.boite((0, 0.22, 0.75), (1.8, 0.06, 0.4), "bois")
    for sx in (-0.75, 0.75):
        m.boite((sx, 0.0, 0.22), (0.06, 0.45, 0.44), "metal_sombre", 0.01)
        m.boite((sx, 0.24, 0.65), (0.06, 0.06, 0.45), "metal_sombre")
        if detail:
            m.boite((sx, -0.02, 0.62), (0.06, 0.4, 0.04), "metal_sombre")                    # accoudoir


def poubelle(m, detail):
    seg = 12 if detail else 6
    m.cylindre((0, 0, 0.45), 0.25, 0.8, "vert", seg, rayon_haut=0.27)
    m.cylindre((0, 0, 0.89), 0.29, 0.06, "metal_sombre", seg)
    m.cylindre((0, 0, 0.94), 0.2, 0.06, "metal_sombre", seg, rayon_haut=0.12)
    m.cylindre((0, 0, 0.03), 0.2, 0.06, "metal_sombre", seg)
    if detail:
        m.boite((0, -0.26, 0.75), (0.25, 0.04, 0.14), "metal_sombre")                          # ouverture


def abribus(m, detail):
    m.boite((0, 0.6, 1.3), (3.6, 0.03, 2.2), "vitre_reflet")
    for sx in (-1.75, 1.75):
        m.boite((sx, 0.05, 1.3), (0.03, 1.1, 2.2), "vitre_reflet")
        for sy in (-0.5, 0.6):
            m.boite((sx, sy, 1.25), (0.08, 0.08, 2.5), "metal_sombre")
    m.boite((0, 0.6, 2.45), (3.6, 0.08, 0.1), "metal_sombre")
    m.boite((0, 0.6, 0.2), (3.6, 0.06, 0.08), "metal_sombre")
    m.prisme_x([(-0.75, 2.5), (0.75, 2.62), (0.75, 2.72), (-0.75, 2.6)], -1.9, 1.9, "metal_sombre")   # toit
    m.boite((0, 0.4, 0.45), (2.8, 0.3, 0.05), "bois", 0.01)
    for sx in (-1.2, 0, 1.2):
        m.boite((sx, 0.5, 0.22), (0.05, 0.1, 0.44), "metal_sombre")
    m.boite((1.95, -0.3, 1.4), (0.12, 1.1, 1.7), "metal_sombre", 0.02)                       # panneau publicitaire
    m.boite((1.95, -0.3, 1.4), (0.14, 1.0, 1.55), "enseigne")
    if detail:
        m.cylindre((-2.3, -0.6, 1.4), 0.04, 2.8, "metal_sombre", 6)                           # poteau d'arrêt
        m.boite((-2.3, -0.6, 2.7), (0.04, 0.5, 0.35), "bleu", 0.01)


def feu_tricolore(m, detail):
    m.cylindre((0, 0, 1.7), 0.065, 3.4, "metal_sombre", 8)
    m.cylindre((0, 0, 0.1), 0.12, 0.2, "metal_sombre", 8)
    m.boite((0, -0.05, 3.0), (0.3, 0.2, 0.85), "plastique", 0.03)
    if detail:
        m.boite((0, 0.06, 3.0), (0.42, 0.02, 0.98), "plastique")                              # fond de contraste
        for k, mat in enumerate(["feu_arriere", "jaune", "vert"]):
            z = 3.27 - k * 0.27
            m.cylindre((0, -0.16, z), 0.08, 0.03, mat, 12, axe="Y")
            m.prisme_x([(-0.16, z + 0.1), (-0.32, z + 0.1), (-0.16, z + 0.04)], -0.1, 0.1, "plastique")   # visière
        m.boite((0.18, 0.0, 1.1), (0.14, 0.1, 0.22), "jaune", 0.02)                         # bouton piétons


PIETONS = {"homme": homme, "femme": femme, "enfant": enfant, "senior": senior}
MOBILIER = {"arbre_feuillu": arbre_feuillu, "grand_arbre": grand_arbre, "conifere": conifere,
            "buisson": buisson, "lampadaire": lampadaire, "banc": banc, "poubelle": poubelle,
            "abribus": abribus, "feu_tricolore": feu_tricolore}


def modeles_pietons():
    return [(nom, "pietons", (lambda m, detail, _f=f: _f(m, detail)), {"famille": "pieton"})
            for nom, f in PIETONS.items()]


def modeles_mobilier():
    return [(nom, "mobilier", (lambda m, detail, _f=f: _f(m, detail)), {"famille": "mobilier"})
            for nom, f in MOBILIER.items()]

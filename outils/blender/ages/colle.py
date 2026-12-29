# Bâtiments collés : la route touche la façade, le voisin touche le mur (demande du propriétaire, décembre 2026). Après la
# fabrication d'un modèle, ses pièces sont amenées jusqu'aux bords de son terrain : le corps du bâtiment sur la rue et
# d'un côté à l'autre, ce qui l'entourait dans la cour, derrière, close d'un mur. Le terrain, lui, est rempli par
# pieces.sol. Les maisons et les boutiques sont dessinées tout de suite à cette largeur, dans leur propre fichier.
#
# Règles d'un modèle, la première qui contient le milieu d'une pièce s'applique :
#   E(de, vers, h)        étire du rectangle « de » au rectangle « vers » (x0, x1, y0, y1) ; hauteur × h. Une pièce plus
#                         mince que « mince » dans un sens y garde son épaisseur : poteaux, murs, perches.
#   B(de, dx, dy, bas)    déplace d'un bloc ; avec « bas », seulement ce qui commence au-dessous de cette hauteur.
#   Ce qui est en hauteur (tuiles de rive, bouts de poutres) suit E même s'il en déborde d'un mètre.
#   clos : la clôture, en segments (x0, y0, x1, y1), dans la matière de l'âge.

import math

import pieces as p

TOUT = (-99.0, 99.0, -99.0, 99.0)


def E(de, vers, h=1.0, mince=0.35, mat=None, marge=1.0):
    return ("E", de, vers, h, mince, mat, marge)


def B(de, dx, dy, mat=None, bas=99.0):
    return ("B", de, dx, dy, bas, mat, 0.0)


def _tour(t, y, devant=None):
    """Les côtés et le fond, à partir de y ; avec « devant », la façade aussi, ouverte de 2 × devant au milieu."""
    e = t - 0.1
    l = [(-e, y, -e, e), (-e, e, e, e), (e, e, e, y)]
    if devant is not None:
        l += [(-e, -e, -devant, -e), (devant, -e, e, -e)]
    return l


# Demi-côtés des terrains, comme « demi » (et « front ») dans bench/ages/*.gd.
TERRAINS = {
    1: {"GRANDE_TENTE": 9, "ABRI": 3, "ENCLOS": 7, "FERME": 7, "PRAIRIE": 7, "PIEGE": 1},
    2: {"MAISON_COMMUNAUTAIRE": 9, "ENCLOS_ELEVAGE": 7, "POINT_EAU": 3, "PALISSADE": 0},
    3: {"CENTRE_ADMINISTRATIF": 9, "MARCHE": 7, "CIVIQUE": 7, "TEMPLE": 7, "VILLAGE": 9, "REMPART": 0, "CAMP_MILITAIRE": 9, "FERMETTE": (5, 3), "FERMETTE_B": (5, 3)},
    4: {"BATIMENT_ADMINISTRATIF": 9, "FERMETTE": (5, 3), "FERMETTE_B": (5, 3), "DOMAINE": 9, "GRANDE_HALLE": 7, "CHANTIER_NAVAL": 7, "UNIVERSITE": 9, "ARSENAL": 7, "CHATEAU_FORT": 11},
    5: {"HOTEL_DE_VILLE": 9, "BOURSE": 7, "FERMETTE": (5, 3), "FERMETTE_B": (5, 3), "MANUFACTURE_TISSUS": 7, "INTENDANCE": 7, "ARSENAL_NAVAL": 7, "MANUFACTURE_ARMES": 7, "FONDERIE_ARTILLERIE": 7, "FORTERESSE": 11},
    6: {"PREFECTURE": 9, "GRAND_MAGASIN": 7, "FERMETTE": (5, 3), "FERMETTE_B": (5, 3), "GARE": 9, "MINE": 7, "CENTRALE": 7, "USINE_MECANIQUE": 7, "HOPITAL": 7, "ECOLE": 7, "MANUFACTURE_ARMES": 7, "FORT": 11, "DECHARGE": 7},
    7: {"CENTRE_DE_CONTROLE": 9, "PALAIS_DES_EXPOSITIONS": 7, "FERMETTE": (5, 3), "FERMETTE_B": (5, 3)},
}

CLOS = {1: "branches", 2: "torchis", 3: "muret", 4: "moellons", 5: "pierre", 6: "brique", 7: "enduit"}

REGLES = {
    1: {
        "ABRI": [E((-2.45, 2.45, -2.3, 2.6), (-3.18, 3.18, -3.0, 3.0), 1.15)],
        "HUTTE": [B((-4.5, -3.3, 0.2, 1.6), -0.35, 3.3), B((3.2, 4.4, 1.0, 2.4), 0.6, 2.4), B((-3.9, -2.7, 2.2, 3.3), -0.9, -5.9),
                  B((2.4, 4.4, -2.9, -1.0), 0.95, -2.2), B((-3.1, -1.5, -4.0, -2.8), -1.6, -0.9), E((-3.8, 3.8, -3.75, 3.85), (-5.12, 5.08, -5.0, 5.0), 1.2)],
        "GARDE_MANGER": [E((-3.8, 4.2, -2.7, 3.6), (-4.7, 4.75, -4.55, 4.6), 1.08)],
        "RESERVE": [E((-3.35, 3.35, 0.2, 3.7), (-4.95, 4.95, -4.95, -1.2), 1.08, 1.0), B((-9, 9, -9, 0.2), 0.0, 4.2)],
        "ATELIER": [E((-3.25, 2.45, -0.6, 3.4), (-4.95, 4.95, -4.95, -0.9), 1.08, 1.0), B((-9, 9, -9, -0.6), 0.0, 5.3), B((2.4, 9, -0.6, 9), -0.2, 1.6)],
        "CAMP_PECHE": [E((-3.75, 0.5, 0.2, 3.5), (-4.95, 1.0, 1.0, 4.95), 1.05, 0.6), E((0.5, 3.9, 0.9, 3.6), (1.3, 4.9, 1.4, 4.7)), E((-4.0, 4.0, -3.4, 0.9), (-4.6, 4.6, -4.7, 0.6), 1.0, 9.0)],
        "GRENIER": [E((-2.75, 2.75, -3.35, 2.75), (-4.2, 4.2, -4.95, 4.3), 1.3), B((-9, 9, -9, 9), 0.0, 0.0)],
        "ENCLOS": [B((-6.9, -5.5, -2.4, -0.4), 1.6, 0.4), B((5.5, 6.9, 0.2, 2.2), -1.4, 0.6), E((-5.35, 5.35, -5.35, 5.35), (-7.03, 7.0, -7.0, 7.0))],
        "FERME": [B((3.0, 5.0, -7.2, -5.6), 1.0, 1.6), B((-3.2, -1.6, -6.9, -5.7), 0.0, 1.5), E((-5.45, 5.45, -5.45, 5.45), (-7.06, 7.03, -7.0, 7.0), 1.08)],
        "PARCELLES": [E((-4.8, 4.8, -4.85, 4.95), (-4.95, 4.95, -4.95, 4.95))],
        "PRAIRIE": [E((-6.75, 6.75, -6.75, 6.75), (-6.95, 6.95, -6.95, 6.95))],
        "CHANTIER": [E((-4.25, 4.25, -4.25, 4.25), (-4.9, 4.9, -4.9, 4.9))],
    },
    2: {
        "CHAMP": [B((-6.2, -4.95, 2.2, 4.0), 1.0, 0.0), B((-6.2, -4.95, -4.5, -3.4), 0.75, 0.0), B((4.95, 6.2, -9, 9), -0.9, 0.0), E((-4.95, 4.95, -4.95, 4.95), (-4.97, 4.97, -4.95, 4.95))],
        "ENCLOS_ELEVAGE": [B((3.0, 6.2, -7.6, -5.55), 0.6, 1.5), B((-4.0, -1.7, -7.4, -5.55), -0.2, 1.7), B((-4.95, -3.05, -5.0, -4.0), -1.3, 1.7),
                           E((-5.5, 5.5, -5.6, 5.45), (-7.08, 7.08, -7.05, 7.0), 1.08)],
        "POINT_EAU": [],
        "STOCKAGE": [B((1.2, 3.0, -4.0, -3.3), 1.2, 0.9), B((-2.8, -1.7, -3.6, -3.05), -0.9, -1.7), E((-3.2, 3.2, -3.2, 3.2), (-4.95, 4.95, -4.95, 4.95), 1.06, 0.6)],
        "POTERIE": [E((-3.6, 1.0, -1.2, 3.2), (-4.95, 1.25, -4.95, -0.5), 1.08, 1.0), B((1.0, 3.8, -1.9, 0.9), 1.25, -2.75), B((-9, 9, -9, -1.2), 0.0, 5.2)],
        "TISSAGE": [E((-2.98, 2.98, -0.75, 3.3), (-4.95, 4.95, -4.95, -0.9), 1.08, 1.0), B((-9, 9, -9, -1.2), 0.0, 5.3), B((-9, 9, -1.2, 9), 0.0, 2.6)],
        "METALLURGIE": [B((0.0, 0.62, -1.2, 0.2), 0.95, -3.2, ("labour", "argile")), B((0.0, 0.62, -0.5, 0.0), 0.95, -3.2, ("bois_taille",)), B((0.62, 4.2, -1.6, 1.9), 0.95, -3.15, ("roche", "torchis", "camp", "corde", "braise", "ombre", "cuivre", "labour", "argile", "bois_taille")),
                        E((-3.75, 1.0, -0.7, 3.4), (-4.95, 1.0, -4.95, -0.6), 1.08, 1.0), B((-9, 1.3, -9, -0.7), 0.0, 5.3)],
        "MENUISERIE": [B((-3.4, -2.5, 0.2, 1.0), -1.2, 1.7, ("bois_taille",)), B((2.5, 4.2, -1.3, 1.2), 1.2, 1.9), B((-2.7, 2.7, -2.1, 0.1), 0.0, 3.2), B((-9, 9, -9, -2.1), 0.0, 7.3),
                       E((-2.98, 2.98, -0.2, 3.7), (-4.95, 4.95, -4.95, -1.0), 1.08, 1.0)],
    },
    3: {
        "GRENIER": [E((-1.75, 1.75, -3.1, -1.7), (-2.5, 2.5, -4.95, -3.7), 1.1), E((-3.15, 3.15, -2.05, 3.35), (-4.95, 4.95, -4.2, 2.0), 1.12), B((-9, 9, -9, -1.7), 0.0, 7.0), B(TOUT, 0.0, 0.0)],
        "FORGE": [E((-3.35, 3.35, -1.15, 3.55), (-4.95, 4.95, -4.95, 0.1), 1.08, 0.6), B((-9, 9, -9, -1.0), 0.0, 5.9), B(TOUT, 0.0, 0.0)],
        "MARCHE": [E((-5.05, 5.05, 2.1, 5.9), (-6.95, 6.95, 2.6, 6.95), 1.1), E((-6.8, 6.8, -6.8, 2.1), (-6.8, 6.8, -6.85, 2.3))],
        "CIVIQUE": [B((2.4, 4.9, -5.2, -2.4), 2.0, -2.0, bas=1.6), B((-7.0, -1.8, -6.0, -2.75), -0.6, -1.4, bas=1.7), E((-4.1, 4.1, -3.5, 5.4), (-4.9, 4.9, -5.6, 6.1), 1.18),
                    B((-9, -4.1, -9, 9), -0.6, 0.0), B((4.1, 9, -9, 9), 0.6, 0.0)],
        "TEMPLE": [E((-3.8, 3.8, -5.2, 6.0), (-5.0, 5.0, -6.75, 6.75), 1.15), B((-9, -3.8, -9, 9), -0.6, 0.0), B((3.8, 9, -9, 9), 0.6, 0.0)],
        "AQUEDUC": [E((-5.0, 5.0, -5.7, 5.05), (-4.9, 4.9, -4.95, 4.95))],
        "VILLAGE": [B((1.6, 3.0, -2.6, -1.2), 0.0, 0.0), B((-9, -6.2, -3.0, -0.6), 0.6, -0.9), B((6.45, 9, -3.0, -0.6), -0.6, -1.3), B((6.4, 8.2, 0.8, 2.4), -0.2, 3.2), B((-7.4, -6.3, 2.2, 3.8), 0.0, 1.3),
                    E((-6.8, -3.2, -1.5, 2.7), (-8.95, -5.0, -1.9, 2.9), 1.05), E((3.2, 6.8, -1.0, 3.0), (5.0, 8.95, -1.9, 2.9), 1.05),
                    B((-3.2, -1.2, 6.6, 9), -3.4, 0.4), B((2.0, 4.0, 6.6, 9), 3.2, 0.4), B((5.6, 9, 3.4, 5.4), 0.9, 0.9), B((-9, -5.2, 3.9, 6.2), -1.1, 0.9),
                    E((-6.3, -2.4, -5.9, -2.6), (-8.95, -2.9, -8.95, -4.6), 1.1), E((2.3, 6.5, -5.8, -2.4), (2.9, 8.95, -8.95, -4.6), 1.1),
                    E((-3.1, 3.1, 1.9, 6.6), (-4.4, 4.4, 2.6, 8.95), 1.1)],
        "CAMP_MILITAIRE": [E((-8.02, 8.02, -8.02, 8.02), (-8.95, 8.95, -8.93, 8.93))],
    },
    4: {
        "ATELIER": [E((-4.05, 4.05, -2.35, 3.7), (-4.97, 4.97, -5.1, 1.3), 1.05), B((-9, 9, -9, -2.0), 0.0, 6.9), B(TOUT, 0.0, 0.0)],
        "GRANDE_HALLE": [B((-9, 9, -9, -3.55), 0.0, -1.75, bas=2.5), E((-5.85, 5.85, -3.85, 6.45), (-6.97, 6.97, -5.0, 6.95), 1.08)],
        "MOULIN": [E((1.3, 4.75, -0.95, 4.05), (1.3, 4.97, -0.95, 4.95))],
        "IMPRIMERIE": [B((-1.0, 3.0, -4.6, -2.95), 0.6, 0.9, bas=1.5), E((-4.15, 4.7, -3.1, 4.0), (-4.97, 4.97, -5.05, 3.4), 1.06)],
        "CHANTIER_NAVAL": [E((-6.35, 3.55, 2.7, 6.75), (-6.95, 6.95, 2.9, 6.95), 1.08, 0.6)],
        "UNIVERSITE": [E((-4.78, -4.3, 1.5, 7.4), (-4.777, -4.231, 2.2, 8.95), 1.06, marge=0.0), B((-7.5, -3.7, 3.42, 6.9), -1.5, 2.1), B((-0.4, 2.8, 0.0, 1.75), 0.83, 0.71), E((-8.2, -3.2, -6.7, 3.5), (-8.97, -3.0, -8.97, 5.5), 1.04, marge=0.3),
                       E((-4.8, 7.3, 0.4, 7.4), (-4.8, 8.97, 0.94, 8.95), 1.06), E((-3.2, 8.0, -7.3, 0.4), (-3.0, 8.5, -8.95, 0.94))],
        "ARSENAL": [E((-5.7, 3.85, -0.8, 6.0), (-6.97, 4.0, -0.6, 6.97), 1.06), E((3.85, 6.0, -0.8, 6.0), (4.0, 6.97, -0.6, 6.97), 1.06), E((3.1, 6.5, -6.2, -2.6), (3.5, 6.97, -6.97, -3.4), 1.0),
                    E((-6.6, 3.1, -6.3, -0.8), (-6.7, 3.4, -6.6, -0.6))],
        "CHATEAU_FORT": [],
        "DOMAINE": [E((-7.1, 1.6, 1.2, 6.8), (-8.95, 1.5, 1.4, 8.95), 1.06), E((-8.1, 8.6, -7.4, 7.6), (-8.95, 8.95, -8.95, 8.95))],
    },
    5: {},                       # dessinés d'emblée d'un bord à l'autre
    6: {},
    7: {},
}

CLOTURES = {
    1: {"GARDE_MANGER": _tour(5, -4.9, 1.6), "RESERVE": _tour(5, -1.2), "ATELIER": _tour(5, -0.9), "CAMP_PECHE": _tour(5, -4.9), "GRENIER": _tour(5, -4.9, 2.0)},
    2: {"MAISON": _tour(5, 0.4), "MAISON_BRIQUE": _tour(5, 0.4), "POTERIE": _tour(5, -0.6)[:2] + [(4.9, 4.9, 4.9, -1.7)], "TISSAGE": _tour(5, -1.0),
        "METALLURGIE": _tour(5, -0.7)[:2] + [(4.9, 4.9, 4.9, -1.4)], "MENUISERIE": _tour(5, -1.0)},
    3: {"LOGIS_B": [(-4.88, 1.5, -4.88, 4.88), (-4.88, 4.88, 4.88, 4.88), (4.88, 4.88, 4.88, -0.4)], "GRENIER": _tour(5, 2.0), "FORGE": _tour(5, 0.0), "CIVIQUE": _tour(7, -6.9, 3.0),
        "MARCHE": [(-6.9, 2.6, -6.9, -6.9), (6.9, 2.6, 6.9, -6.9), (-6.9, -6.9, -4.6, -6.9), (4.6, -6.9, 6.9, -6.9)], "TEMPLE": _tour(7, -6.9, 3.2), "AQUEDUC": _tour(5, -4.9, 2.4), "VILLAGE": _tour(9, -4.6)},
    4: {"MOULIN": _tour(5, -4.9, 1.7), "ATELIER": _tour(5, 1.2), "IMPRIMERIE": _tour(5, 3.3), "CHANTIER_NAVAL": [(-6.9, -6.9, -6.9, 2.9), (6.9, 2.9, 6.9, -6.9)],
        "UNIVERSITE": [(8.9, 2.2, 8.9, -8.9), (8.9, -8.9, 5.2, -8.9)], "ARSENAL": [(-6.9, -0.6, -6.9, -6.9), (-6.9, -6.9, -2.6, -6.9), (0.6, -6.9, 3.6, -6.9), (6.9, -3.6, 6.9, -0.6)]},
    5: {"FERME_ROYALE": _tour(5, 1.6), "FONDERIE": _tour(5, -0.2), "MANUFACTURE": _tour(5, 1.6), "BANQUE": _tour(5, 2.3), "MANUFACTURE_TISSUS": _tour(7, 6.0),
        "INTENDANCE": [(-6.9, 6.3, -6.9, 6.9), (-6.9, 6.9, 6.9, 6.9), (6.9, 6.9, 6.9, -1.1)], "ARSENAL_NAVAL": [(6.9, 3.4, 6.9, -6.9)],
        "MANUFACTURE_ARMES": [(-6.9, 6.9, 6.9, 6.9), (-6.9, 4.7, -6.9, 6.9), (6.9, 4.7, 6.9, 6.9)], "FONDERIE_ARTILLERIE": [(-6.9, 1.6, -6.9, 6.9), (-6.9, 6.9, 3.6, 6.9), (6.9, 3.5, 6.9, -2.7)]},
}
for _n in ("LOGIS", "LOGIS_B", "MAISON", "BOUTIQUE", "BOUTIQUE_B"):
    for _a in (4, 5):
        CLOTURES[_a][_n] = _tour(5, 0.6)
        CLOTURES[_a][_n.replace("_B", "_ETAGE_B") if _n.endswith("_B") else _n + "_ETAGE"] = _tour(5, 0.6)
    CLOTURES[5][_n.replace("_B", "_IMMEUBLE_B") if _n.endswith("_B") else _n + "_IMMEUBLE"] = _tour(5, 1.2)
CLOTURES[5].update({"FABRIQUE": _tour(5, 1.0), "FABRIQUE_B": _tour(5, 1.0)})
CLOTURES[6] = {_n.replace("_B", _s + "_B") if _n.endswith("_B") else _n + _s: _tour(5, 0.7) for _n in ("LOGIS", "LOGIS_B", "MAISON", "BOUTIQUE", "BOUTIQUE_B") for _s in ("", "_ETAGE", "_IMMEUBLE")}
CLOTURES[6].update({"FABRIQUE": _tour(5, 2.2), "FABRIQUE_B": _tour(5, 2.2), "HALLE_AUX_GRAINS": _tour(5, 1.8)[:2] + [(4.9, 4.9, 4.9, -2.1)],
                    "MINE": _tour(7, -2.0), "PUITS": [(-4.9, -4.9, -4.9, 4.9), (-4.9, 4.9, 4.9, 4.9), (4.9, 4.9, 4.9, -1.5)], "CENTRALE": _tour(7, -0.4), "USINE_MECANIQUE": _tour(7, -1.0), "MANUFACTURE_ARMES": _tour(7, -2.9),
                    "BUREAU": _tour(5, 1.6), "BUREAU_B": _tour(5, 1.4), "CASERNE": _tour(5, 1.8), "USINE_SIDERURGIQUE": _tour(5, -0.9), "TRANSMISSIONS": _tour(5, 1.3), "ECOLE": _tour(7, -1.4), "LOGIS_OUVRIER": [(-4.9, -0.3, -4.9, 2.1), (4.9, -0.3, 4.9, 2.1)],
                    "LOGIS_OUVRIER_B": [(-4.9, -0.3, -4.9, 2.1), (4.9, -0.3, 4.9, 2.1)]})
CLOTURES[7] = {_n.replace("_B", _s + "_B") if _n.endswith("_B") else _n + _s: _tour(5, 1.0) for _n in ("LOGIS", "LOGIS_B", "MAISON", "BOUTIQUE", "BOUTIQUE_B") for _s in ("", "_ETAGE", "_IMMEUBLE")}
CLOTURES[7].update({_n: _tour(5, 1.4) for _n in ("LOGIS_OUVRIER", "LOGIS_OUVRIER_B", "FABRIQUE", "FABRIQUE_B", "BUREAU", "BUREAU_B")} | {"FERME_MECANISEE": _tour(5, 3.0)})


def terrain(age, nom):
    """Demi-côtés du terrain (x, y) ; None si le modèle n'en a pas."""
    t = TERRAINS[age].get(nom, 5)
    if not t:
        return None
    return t if isinstance(t, tuple) else (t, t)


def _iles(bm):
    vus = set()
    for v in bm.verts:
        if v in vus:
            continue
        pile, l = [v], []
        vus.add(v)
        while pile:
            a = pile.pop()
            l.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in vus:
                    vus.add(b)
                    pile.append(b)
        yield l


def _appliquer(m, regles):
    for l in list(_iles(m.bm)):
        xs, ys, zs = [v.co.x for v in l], [v.co.y for v in l], [v.co.z for v in l]
        if max(zs) < 0.13 and max(max(xs) - min(xs), max(ys) - min(ys)) > 0.9:
            continue                                             # le sol et ses dalles
        cx, cy = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
        mat = m.mats[l[0].link_faces[0].material_index] if l[0].link_faces else ""
        for (quoi, de, a, b, mince, mats, marge) in regles:
            e = marge if min(zs) > 1.7 else 0.0
            if quoi == "B" and min(zs) > mince:
                continue
            if not (de[0] - e <= cx <= de[1] + e and de[2] - e <= cy <= de[3] + e) or (mats and mat not in mats):
                continue
            if quoi == "B":
                for v in l:
                    v.co.x += a
                    v.co.y += b
                break
            sx, sy = (a[1] - a[0]) / (de[1] - de[0]), (a[3] - a[2]) / (de[3] - de[2])
            X, Y = a[0] + (cx - de[0]) * sx, a[2] + (cy - de[2]) * sy
            kx, ky = 1.0 if max(xs) - min(xs) < mince else sx, 1.0 if max(ys) - min(ys) < mince else sy
            for v in l:
                v.co.x, v.co.y, v.co.z = X + (v.co.x - cx) * kx, Y + (v.co.y - cy) * ky, v.co.z * b
            break


# --- Les clôtures -------------------------------------------------------------------------------------------------------

def _branches(m, r, a, b, h=1.0):
    L = math.dist(a, b)
    n = max(1, round(L / 1.2))
    P = lambda t, z: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z)
    for i in range(n + 1):
        m.barre(P(i / n, -0.1), P(i / n, h * r.uniform(0.95, 1.15)), 0.06, "bois_brut", 5, 0.045)
    for z in (0.3, 0.62, 0.92):
        for i in range(n):
            p.perche(m, P(i / n, z * h + r.uniform(-0.05, 0.05)), P((i + 1) / n, z * h + r.uniform(-0.05, 0.05)), 0.04, n=5)


def _mur(m, a, b, h, ep, corps, dessus, pied=None):
    L, long_x = math.dist(a, b), abs(b[0] - a[0]) > abs(b[1] - a[1])
    x, y = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
    T = lambda l, e, hh: (l, e, hh) if long_x else (e, l, hh)
    if pied:
        m.boite((x, y, 0.14), T(L + 0.1, ep + 0.08, 0.28), pied, 0.04)
    m.boite((x, y, h * 0.5), T(L, ep, h), corps, 0.02)
    m.boite((x, y, h + 0.05), T(L + 0.06, ep + 0.1, 0.12), dessus, 0.03)


def clore(m, r, age, segments):
    for (x0, y0, x1, y1) in segments:
        a, b = (x0, y0), (x1, y1)
        if math.dist(a, b) < 0.5:
            continue
        if CLOS[age] == "branches":
            _branches(m, r, a, b)
        elif CLOS[age] == "torchis":
            _mur(m, a, b, 1.15, 0.2, "torchis", "chaume", "roche")
        elif CLOS[age] == "muret":
            _mur(m, a, b, 1.1, 0.2, "enduit_ocre", "tuile_ocre", "pierre_taille")
        elif CLOS[age] == "moellons":
            _mur(m, a, b, 1.15, 0.2, "moellons", "tuile_ocre")
        elif CLOS[age] == "enduit":
            _mur(m, a, b, 1.05, 0.18, "facade_claire", "beton", "beton_sombre")
        elif CLOS[age] == "brique":
            _mur(m, a, b, 1.35, 0.2, "brique_rouge", "pierre_taille", "pierre_taille")
        else:
            _mur(m, a, b, 1.2, 0.2, "enduit_chaux", "pierre_taille", "pierre_taille")


def coller(m, age, nom):
    """Amène le modèle fini aux bords de son terrain, pose sa clôture, et rabat ce qui dépasse chez le voisin."""
    base = nom.removesuffix("_OS")
    t = terrain(age, base)
    if t is None:
        return
    _appliquer(m, REGLES[age].get(base, []))
    clore(m, p.alea(base + "_clos"), age, CLOTURES[age].get(base, []))
    ex, ey = t[0] - 0.012, t[1] - 0.012
    trop = max([0.0] + [max(abs(v.co.x) - ex, v.co.y - ey) for v in m.bm.verts])
    if trop > 0.6:
        for l in _iles(m.bm):
            if max(max(abs(v.co.x) - ex, v.co.y - ey) for v in l) > 0.6:
                g = [sum(v.co[k] for v in l) / len(l) for k in range(3)]
                print("COLLE", nom, "dépasse chez le voisin, rabattu : %s en %.1f %.1f %.1f" % (m.mats[l[0].link_faces[0].material_index] if l[0].link_faces else "", *g))
    for v in m.bm.verts:
        v.co.x = min(ex, max(-ex, v.co.x))
        v.co.y = min(ey, v.co.y)

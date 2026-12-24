# Modèles du camp jouable de l'Âge I : grande tente communautaire, buisson à baies, affleurement de
# pierre, souche. Mêmes pièces et mêmes matières que les autres modèles des âges.
#
#   python outils/blender/ages/camp_jeu.py -- [--sortie DOSSIER]      (Blender comme module, ou blender -b -P …)
#   python outils/blender/ages/camp_jeu.py --images [--sortie DOSSIER]    (ensuite, avec Pillow, sans Blender)
#
# Sortie par défaut : modeles/age_01 (versionné : le jeu en a besoin). La seconde commande passe les
# images en JPEG, quatre fois plus légères, et corrige les fichiers .gltf.

import glob
import math
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.normpath(os.path.join(ICI, "..", "..", "..", "modeles", "age_01"))
if "--sortie" in sys.argv:
    SORTIE = os.path.abspath(sys.argv[sys.argv.index("--sortie") + 1])


def images() -> None:
    from PIL import Image
    for f in sorted(glob.glob(os.path.join(SORTIE, "tex_*.png"))):
        Image.open(f).convert("RGB").save(f[:-4] + ".jpg", quality=88 if "_normal" in f else 84, optimize=True)
        os.remove(f)
    for f in glob.glob(os.path.join(SORTIE, "*.gltf")):
        t = open(f, encoding="utf-8").read()
        t = t.replace("image/png", "image/jpeg").replace(".png", ".jpg")
        open(f, "w", encoding="utf-8").write(t)
    print("images : %.1f Mo" % (sum(os.path.getsize(f) for f in glob.glob(os.path.join(SORTIE, "*.jpg"))) / 1e6))


if "--images" in sys.argv:
    images()
    sys.exit(0)

for _d in (os.path.dirname(ICI), ICI):
    if _d not in sys.path:
        sys.path.insert(0, _d)

import bpy         # noqa: E402,F401
import commun      # noqa: E402
import textures    # noqa: E402
import matieres    # noqa: E402,F401
import pieces as p  # noqa: E402


def grande_tente(m, d, r):
    """La tente où dorment les 8 personnes, son feu (sans flammes : le jeu les anime), le mât du joueur."""
    p.sol(m, r, 8.6, 8.2, irreg=0.09)
    p.tente(m, r, 0.0, 2.6, 4.3, 6.6, d, "peau", 0, 13)
    p.foyer(m, r, 0.0, -4.3, 0.95, d, False)
    for (a, b) in (((-2.4, -5.2), (-1.6, -6.4)), ((2.4, -5.2), (1.6, -6.4)), ((-2.6, -3.4), (-2.0, -2.4))):
        p.tronc_assis(m, a, b, 0.2, d)
    m.barre((4.6, -4.0, 0), (4.6, -4.0, 4.1), 0.15, "bois_brut", 8 if d else 5, 0.1)
    for z in (1.1, 1.75, 2.4):
        m.cylindre((4.6, -4.0, z), 0.165, 0.2, "camp", 8 if d else 5)
    p.perche(m, (3.6, -4.0, 3.5), (5.6, -4.0, 3.5), 0.055, n=5 if d else 3)
    for s in (-1, 1):
        x0 = 4.6 + s * 0.68
        n_ = [(x0 - 0.3, 3.46), (x0 + 0.3, 3.46), (x0 + 0.26, 2.4), (x0, 2.1), (x0 - 0.26, 2.4)]
        m.face([(x, -4.02, z) for (x, z) in n_], "camp", (0, -1, 0))
        m.face([(x, -3.98, z) for (x, z) in n_], "camp", (0, 1, 0))
    p.crane(m, 4.6, -4.0, 4.3, 1.15, d)
    p.lances(m, r, 4.3, 0.2, d, 5)
    p.claie(m, r, -5.6, -2.6, 2.6, 1.8, 80, d)
    p.tas_bois(m, r, -4.9, 0.9, 1.3, True, 15)
    if d:
        p.peau_tendue(m, 6.4, -1.6, 1.3, 1.7, -60)
        for (x, y, c) in ((2.7, -1.4, "baie"), (3.3, -1.9, None), (-3.0, -1.2, None)):
            p.panier(m, x, y, 0.32, 0.36, c)
        for (x, y, q) in ((6.6, 3.9, 0.6), (5.9, 4.8, 0.4), (-6.5, 4.0, 0.7), (-7.2, 2.6, 0.35)):
            p.rocher(m, r, (x, y, q * 0.45), q)


def buisson(m, d, r, baies=True):
    for (x, y, q) in ((0.0, 0.0, 0.95), (0.75, 0.25, 0.68), (-0.6, 0.45, 0.72), (0.1, -0.7, 0.6)):
        m.boule((x, y, q * 0.72), q, "feuillage", 1, (1, 1, 0.88), 0.24, r)
        if baies:
            for _ in range(16):
                a, e = r.uniform(0, 6.28), r.uniform(0.05, 1.35)
                m.boule((x + q * math.cos(a) * math.cos(e), y + q * math.sin(a) * math.cos(e), q * 0.72 + q * 0.86 * math.sin(e)),
                        0.065, "baie", 0)


def buisson_vide(m, d, r):
    buisson(m, d, r, False)


def pierre(m, d, r):
    """Affleurement où l'on ramasse la pierre."""
    for (x, y, q, h) in ((0.0, 0.0, 1.05, 0.9), (1.0, 0.45, 0.62, 0.8), (-0.95, 0.35, 0.7, 0.75), (0.25, -0.95, 0.5, 0.7), (-0.7, -0.75, 0.36, 0.7)):
        p.rocher(m, r, (x, y, q * h * 0.38), q, "roche", (1.0, 0.9, h), True, 0.22)
    for _ in range(9):
        a, k = r.uniform(0, 6.28), r.uniform(1.3, 1.9)
        q = r.uniform(0.09, 0.2)
        p.rocher(m, r, (k * math.cos(a), k * math.sin(a), q * 0.4), q, "silex" if r.random() < 0.4 else "roche", detail=False)


def souche(m, d, r):
    m.barre((0, 0, -0.1), (0.02, 0.01, 0.42), 0.24, "bois_brut", 9, 0.2)
    m.cylindre((0.02, 0.01, 0.43), 0.19, 0.03, "bois_taille", 9)
    for a in (20, 140, 250):
        x, y = p.pol(0, 0, 0.42, a)
        m.barre((0, 0, 0.12), (x, y, -0.03), 0.09, "bois_brut", 5, 0.04)


MODELES = [("GRANDE_TENTE", grande_tente), ("BUISSON_BAIES", buisson), ("BUISSON_VIDE", buisson_vide), ("PIERRE", pierre),
           ("SOUCHE", souche)]


def main() -> None:
    commun.scene_vide()
    textures.N = 512
    textures.dossier_textures(SORTIE)
    col = commun.collection("AOS_export")
    for (nom, fab) in MODELES:      # les niveaux de détail sont faits par Godot à l'import
        ident = "AGE01_" + nom
        m = p.MaillageAge(ident)
        fab(m, True, p.alea(nom))
        ob = m.objet(col)
        commun.exporter([ob], os.path.join(SORTIE, ident), "gltf")
        print("%-28s %5d triangles, %s" % (ident, commun.triangles(ob), sorted(m.mats)))
        commun.nettoyer([ob])


main()

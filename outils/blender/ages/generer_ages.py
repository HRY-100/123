# Génère les assets des âges d'Age Of Serenity (glTF, deux niveaux de détail, textures, catalogue).
#
#   blender -b -P outils/blender/ages/generer_ages.py -- [--sortie DOSSIER] [--age 1] [--lignee]
#
# Sortie par défaut : assets_blender/ages (non versionné, refait par ce script : mêmes points et mêmes
# matières ; Blender peut seulement couper autrement en triangles quelques facettes).
# Le catalogue signale : matières hors de la palette de l'âge, dépassement du terrain, budget de
# triangles. Toute anomalie fait finir le script en erreur.

import importlib
import json
import os
import sys
import time

ICI = os.path.dirname(os.path.abspath(__file__))
for _d in (os.path.dirname(ICI), ICI):
    if _d not in sys.path:
        sys.path.insert(0, _d)

import bpy         # noqa: E402,F401  (avant bmesh quand Blender est utilisé comme module Python)
import commun      # noqa: E402
import textures    # noqa: E402
import matieres    # noqa: E402
import pieces      # noqa: E402

CASE = commun.CASE
BUDGET = {"lod0": 6000, "lod1": 1000}          # par case de terrain au-delà de la première : + 60 %


def options() -> dict:
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    o = {"sortie": os.path.normpath(os.path.join(ICI, "..", "..", "..", "assets_blender", "ages")), "ages": [], "lignee": False}
    i = 0
    while i < len(a):
        if a[i] == "--sortie":
            o["sortie"], i = a[i + 1], i + 1
        elif a[i] == "--age":
            o["ages"], i = o["ages"] + [int(a[i + 1])], i + 1
        elif a[i] == "--lignee":
            o["lignee"] = True
        else:
            raise SystemExit("option inconnue : " + a[i])
        i += 1
    if not o["ages"] and not o["lignee"]:
        o["ages"], o["lignee"] = [1], True
    return o


def boite(ob):
    v = [w.co for w in ob.data.vertices]
    return [min(c[k] for c in v) for k in range(3)], [max(c[k] for c in v) for k in range(3)]


def main() -> None:
    o = options()
    commun.scene_vide()
    textures.N = 512
    textures.dossier_textures(os.path.join(o["sortie"], "textures"))
    col = commun.collection("AOS_export")
    liste = [(n, "age_%02d" % n, m) for n in o["ages"] for m in importlib.import_module("age%02d" % n).MODELES]
    if o["lignee"]:
        import lignee
        liste += [(m[4], "lignee", m[:4]) for m in lignee.MODELES]
    catalogue, soucis = [], []
    t0 = time.time()
    for (age, dossier, (ident, nom, (cx, cz), fab)) in liste:
        e = {"id": ident, "nom": nom, "age": age, "terrain": [cx, cz]}
        for detail, cle in ((True, "lod0"), (False, "lod1")):
            suffixe = "" if detail else "_lod1"
            m = pieces.MaillageAge(ident + suffixe)
            fab(m, detail, pieces.alea(ident))
            ob = m.objet(col)
            f = commun.exporter([ob], os.path.join(o["sortie"], dossier, ident + suffixe), "gltf")
            tri, (mn, mx) = commun.triangles(ob), boite(ob)
            e[cle] = {"fichier": os.path.relpath(f, o["sortie"]).replace("\\", "/"), "triangles": tri, "materiaux": sorted(m.mats)}
            e.setdefault("dimensions_m", [round(mx[0] - mn[0], 2), round(mx[2], 2), round(mx[1] - mn[1], 2)])
            hors = matieres.hors_palette(age, m.mats)
            if hors:
                soucis.append("%s : matières hors palette %s" % (ident, hors))
            for k, c in ((0, cx), (1, cz)):
                if max(-mn[k], mx[k]) > c * CASE * 0.5 - 0.3:
                    soucis.append("%s %s : dépasse du terrain (%.2f à %.2f)" % (ident, cle, mn[k], mx[k]))
            if mn[2] < -0.6:
                soucis.append("%s %s : descend à %.2f m sous le sol" % (ident, cle, mn[2]))
            if tri > BUDGET[cle] * (1 + 0.6 * (cx * cz - 1)):
                soucis.append("%s %s : %d triangles" % (ident, cle, tri))
            commun.nettoyer([ob])
        catalogue.append(e)
        print("%-46s %5d / %4d triangles, %2d matières, %s" % (ident, e["lod0"]["triangles"], e["lod1"]["triangles"],
                                                                len(e["lod0"]["materiaux"]), e["dimensions_m"]))
    open(os.path.join(o["sortie"], ".gdignore"), "w").close()
    with open(os.path.join(o["sortie"], "catalogue.json"), "w", encoding="utf-8") as fic:
        json.dump(catalogue, fic, ensure_ascii=False, indent=1)
    print("%d modèles en %.1f s ; %d anomalie(s)" % (len(catalogue), time.time() - t0, len(soucis)))
    for s in soucis:
        print("  !", s)
    if soucis:
        sys.exit(1)


main()

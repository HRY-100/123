# Génère les assets de CITÉ en glTF (LOD0 et LOD1), leurs textures, un catalogue JSON et, sur
# demande, des aperçus.
#
# En ligne de commande (recommandé) :
#   blender -b -P outils/blender/generer_tout.py -- --sortie C:\chemin\assets_blender
#   options : --familles zones,services,vehicules,pietons,mobilier   (par défaut : toutes)
#             --variantes 2      (variantes par zone, génération et forme de lot)
#             --sans-lod1        (LOD0 seulement)
#             --apercu           (une image PNG par famille, rendu Cycles sur le processeur)
#             --format gltf      (par défaut : .gltf + .bin, textures partagées dans textures/)
#             --format glb       (un fichier par modèle, textures incluses : plus lourd)
#             --sans-textures    (matériaux unis, comme la première version)
#             --textures-hd      (images 1024 px au lieu de 512 : plus fin de près, 4× plus lourd)
#             --textures-externes C:\chemin\textures_externes
#                                (photos téléchargées, un sous-dossier par matériau : brique,
#                                 enduit, tuiles… ; voir LISEZ-MOI_BLENDER.md)
#             --sans-usure       (photos gardées telles quelles, sans coulures ni mousse)
# Depuis Blender : onglet Scripting, ouvrir ce fichier, « Run Script » (sortie par défaut :
# dossier « assets_blender » à côté du dossier outils ; un dossier « textures_externes » au même
# endroit est pris automatiquement).

import json
import os
import sys
import time

import bpy


def _dossier_script() -> str:
    cands = []
    try:
        cands.append(os.path.dirname(os.path.abspath(__file__)))
    except NameError:
        pass
    sp = getattr(bpy.context, "space_data", None)
    if sp is not None and getattr(sp, "text", None) is not None and sp.text.filepath:
        cands.append(os.path.dirname(bpy.path.abspath(sp.text.filepath)))
    for d in cands:
        if os.path.isfile(os.path.join(d, "commun.py")):
            return d
    raise RuntimeError("Dossier des scripts introuvable : enregistrez generer_tout.py à côté de commun.py.")


ICI = _dossier_script()
if ICI not in sys.path:
    sys.path.insert(0, ICI)

import importlib  # noqa: E402

import textures  # noqa: E402
import commun  # noqa: E402
import batiments_zones  # noqa: E402
import batiments_services  # noqa: E402
import vehicules  # noqa: E402
import pietons_mobilier  # noqa: E402

for _mod in (textures, commun, batiments_zones, batiments_services, vehicules, pietons_mobilier):
    importlib.reload(_mod)   # depuis l'interface : prend les scripts modifiés sans redémarrer


def _arguments() -> dict:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = {"sortie": os.path.normpath(os.path.join(ICI, "..", "..", "assets_blender")),
           "familles": ["zones", "services", "vehicules", "pietons", "mobilier"],
           "variantes": 2, "lod1": True, "apercu": False, "format": "gltf", "textures": True, "hd": False,
           "externes": None, "usure": True}
    auto = os.path.normpath(os.path.join(ICI, "..", "..", "textures_externes"))
    if os.path.isdir(auto):
        opt["externes"] = auto
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--sortie":
            opt["sortie"] = args[i + 1]
            i += 1
        elif a == "--familles":
            opt["familles"] = [f.strip() for f in args[i + 1].split(",") if f.strip()]
            i += 1
        elif a == "--variantes":
            opt["variantes"] = max(1, int(args[i + 1]))
            i += 1
        elif a == "--sans-lod1":
            opt["lod1"] = False
        elif a == "--apercu":
            opt["apercu"] = True
        elif a == "--format":
            opt["format"] = args[i + 1].lower()
            if opt["format"] not in ("gltf", "glb"):
                raise ValueError("--format : gltf ou glb")
            i += 1
        elif a == "--sans-textures":
            opt["textures"] = False
        elif a == "--textures-hd":
            opt["hd"] = True
        elif a == "--textures-externes":
            opt["externes"] = args[i + 1]
            i += 1
        elif a == "--sans-usure":
            opt["usure"] = False
        i += 1
    return opt


def _liste(famille: str, opt: dict):
    if famille == "zones":
        return batiments_zones.modeles(opt["variantes"])
    if famille == "services":
        return batiments_services.modeles()
    if famille == "vehicules":
        return vehicules.modeles()
    if famille == "pietons":
        return pietons_mobilier.modeles_pietons()
    if famille == "mobilier":
        return pietons_mobilier.modeles_mobilier()
    raise ValueError("famille inconnue : " + famille)


def _dimensions(ob) -> list:
    xs = [v.co.x for v in ob.data.vertices]
    ys = [v.co.y for v in ob.data.vertices]
    zs = [v.co.z for v in ob.data.vertices]
    if not xs:
        return [0, 0, 0]
    # Ordre du jeu (Godot) : largeur X, hauteur, profondeur.
    return [round(max(xs) - min(xs), 2), round(max(zs) - min(zs), 2), round(max(ys) - min(ys), 2)]


def _preparer(opt: dict) -> None:
    commun.scene_vide()
    commun.AVEC_TEXTURES = opt["textures"]
    textures.N = 1024 if opt["hd"] else 512
    textures.dossier_textures(os.path.join(opt["sortie"], "textures"))
    textures.SANS_USURE = not opt["usure"]
    textures.EXTERNES.clear()
    if opt["textures"] and opt["externes"]:
        lignes = textures.charger_externes(opt["externes"])
        os.makedirs(opt["sortie"], exist_ok=True)
        with open(os.path.join(opt["sortie"], "textures_externes.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(lignes) + "\n")
        for ligne in lignes:
            print("CITE assets : " + ligne)


def produire(opt: dict) -> list:
    _preparer(opt)
    col = commun.collection("CITE_export")
    catalogue = []
    for famille in opt["familles"]:
        t0 = time.time()
        liste = _liste(famille, opt)
        for (nom, dossier, fab, meta) in liste:
            entree = dict(meta)
            entree["nom"] = nom
            niveaux = [(True, "")] + ([(False, "_lod1")] if opt["lod1"] else [])
            for detail, suffixe in niveaux:
                m = commun.Maillage(nom + suffixe)
                fab(m, detail)
                ob = m.objet(col)
                chemin = commun.exporter([ob], os.path.join(opt["sortie"], dossier, nom + suffixe), opt["format"])
                cle = "lod0" if detail else "lod1"
                entree[cle] = {"fichier": os.path.relpath(chemin, opt["sortie"]).replace("\\", "/"),
                               "triangles": commun.triangles(ob), "materiaux": list(m.mats)}
                if detail:
                    entree["dimensions_m"] = _dimensions(ob)
                commun.nettoyer([ob])
            catalogue.append(entree)
        print("CITE assets : %-9s %3d modèles en %.1f s" % (famille, len(liste), time.time() - t0))
    os.makedirs(opt["sortie"], exist_ok=True)
    # Godot n'importe pas ce dossier tant que les modèles ne sont pas branchés dans le jeu :
    # supprimer « .gdignore » le jour où on les utilise.
    gdi = os.path.join(opt["sortie"], ".gdignore")
    if not os.path.exists(gdi):
        open(gdi, "w").close()
    with open(os.path.join(opt["sortie"], "catalogue.json"), "w", encoding="utf-8") as f:
        json.dump({"conventions": {
            "unite": "mètre", "case_m": commun.CASE, "etage_m": commun.ETAGE,
            "axe_haut": "Y (glTF)", "facade_ou_avant": "+Z dans Godot (-Y dans Blender)",
            "origine": "centre de l'emprise, au sol",
            "textures": "textures/*.png (couleur et normales, pavés en mètres) ; garder ce dossier à "
                        "côté des sous-dossiers de modèles : les .gltf y renvoient par chemin relatif",
            "materiaux_teintes": {"vehicules": "peinture", "pietons": "haut, bas"}},
            "modeles": catalogue}, f, ensure_ascii=False, indent=1)
    return catalogue


def apercu(opt: dict) -> None:
    """Une image par famille : modèles LOD0 en grille, vue de trois quarts, rendu Cycles (processeur)."""
    import math
    from mathutils import Vector

    for famille in opt["familles"]:
        _preparer(opt)
        sc = bpy.context.scene
        col = commun.collection("CITE_apercu")
        liste = _liste(famille, opt)
        if famille == "zones":
            liste = [x for x in liste if x[0].endswith("_v1")]
        pas = {"zones": 40.0, "services": 42.0, "vehicules": 14.0, "pietons": 1.2, "mobilier": 5.0}[famille]
        par_ligne = {"zones": 11, "services": 7, "vehicules": 6, "pietons": 4, "mobilier": 5}[famille]
        objets = []
        for k, (nom, _d, fab, _meta) in enumerate(liste):
            m = commun.Maillage(nom)
            fab(m, True)
            ob = m.objet(col)
            ob.location = ((k % par_ligne) * pas, -(k // par_ligne) * pas, 0.0)
            objets.append(ob)
        lignes = (len(objets) + par_ligne - 1) // par_ligne
        cx, cy = (par_ligne - 1) * pas * 0.5, -(lignes - 1) * pas * 0.5
        sol = commun.Maillage("sol")
        sol.plan((cx, cy, -0.01), (par_ligne * pas + pas, lignes * pas + pas), "toit")
        sol.objet(col)
        soleil = bpy.data.lights.new("soleil", "SUN")
        soleil.energy = 3.5
        so = bpy.data.objects.new("soleil", soleil)
        so.rotation_euler = (math.radians(50), 0, math.radians(35))
        col.objects.link(so)
        cam = bpy.data.cameras.new("camera")
        cam.type = "ORTHO"
        # Cadrage sur l'ensemble des modèles (boîtes englobantes) : largeur et hauteur visibles.
        coins = [ob.location + Vector(c) for ob in objets for c in ob.bound_box]
        ex = max(c.x for c in coins) - min(c.x for c in coins)
        ey = max(c.y for c in coins) - min(c.y for c in coins)
        ez = max(c.z for c in coins)
        cx = (max(c.x for c in coins) + min(c.x for c in coins)) * 0.5
        cy = (max(c.y for c in coins) + min(c.y for c in coins)) * 0.5
        cam.ortho_scale = max(ex * 0.85 + ey * 0.6, (ex * 0.45 + ey * 0.55 + ez * 0.8) * 1.6) * 1.05
        co = bpy.data.objects.new("camera", cam)
        col.objects.link(co)
        cible = Vector((cx, cy, ez * 0.3))
        co.location = cible + Vector((-1.0, -1.3, 1.1)).normalized() * 600.0
        co.rotation_euler = (cible - co.location).to_track_quat("-Z", "Y").to_euler()
        cam.clip_end = 2000.0
        sc.camera = co
        if sc.world is None:
            sc.world = bpy.data.worlds.new("ciel")
        sc.world.color = (0.55, 0.62, 0.70)
        fond = sc.world.node_tree.nodes.get("Background") if sc.world.node_tree else None
        if fond is not None:   # ciel clair : éclaire les façades à l'ombre
            fond.inputs[0].default_value = (0.6, 0.7, 0.85, 1.0)
            fond.inputs[1].default_value = 0.8
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = 32
        sc.render.resolution_x, sc.render.resolution_y = 1600, 1000
        sc.render.filepath = os.path.join(opt["sortie"], "apercus", "apercu_%s.png" % famille)
        bpy.ops.render.render(write_still=True)
        print("CITE assets : aperçu", sc.render.filepath)


def principal() -> None:
    opt = _arguments()
    t0 = time.time()
    cat = produire(opt)
    print("CITE assets : %d modèles écrits dans %s (%.1f s)" % (len(cat), opt["sortie"], time.time() - t0))
    if opt["apercu"]:
        apercu(opt)


principal()

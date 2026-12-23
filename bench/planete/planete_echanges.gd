extends RefCounted
## Planète, étape 6 de 10_PLANETE_ZOOM_CONTINU.md : routes et échanges entre les villes.
##
## Une route relie deux villes de la même planète. Elle se construit depuis la planète, coûte
## selon la distance et se paie sur la trésorerie de la ville de départ (prélevée à sa
## prochaine ouverture). Pendant qu'on joue une ville, elle échange avec les villes reliées
## d'après leur résumé (figé au moment où on les a quittées) :
##   • biens et nourriture : ce qui manque à la ville jouée est d'abord acheté aux villes
##     reliées qui en ont en trop, à un prix entre celui de l'export et celui de l'import ;
##   • électricité et eau : la capacité libre des villes reliées s'ajoute au réseau principal
##     de la ville jouée ; seules les unités consommées sont payées ;
##   • migrations : une part des ménages qui partent (chômage, loyer trop lourd) s'installe
##     dans une ville reliée qui a des emplois libres ; ils y arrivent à sa prochaine ouverture.
## Ce que la ville jouée paie est crédité aux villes vendeuses (même montant : l'argent ne
## se crée pas). Crédits, ménages et coûts de route attendent dans la fiche de la planète
## (« attente ») et sont appliqués à l'ouverture de la ville concernée.

const DIST_MAX := 10.0            # carrés de ville, au plus, entre deux villes reliées [PI]
const COUT_CARRE := 5000          # € par carré de distance (arrondi au carré supérieur) [PI]
const CARRE_M := 1536.0           # côté d'un carré de ville (128 cases de 12 m)
const PRIX_BIENS := 0.9           # € par unité (extérieur : 0,8 à l'export, 1,0 à l'import)
const PRIX_NOURR := 0.4           # € par unité (extérieur : 0,5 à l'import)
const PRIX_ELEC := 0.5            # € par unité et par mois (centrale : 300 € pour 800 unités) [PI]
const PRIX_EAU := 0.45            # € par unité et par mois (château d'eau : 200 € pour 600) [PI]
const PART_MIGR := 0.5            # part des ménages partis qui va vers une ville reliée [PI]
const MENAGE_EMPLOIS := 1.5       # emplois libres occupés par un ménage arrivé [PI]
const ARRIVEES_MAX := 100         # ménages accueillis au plus à chaque ouverture d'une ville [PI]
const MOTIFS_MIGR := ["chomage", "effort"]


## Distance entre les centres de deux carrés, en carrés de ville (arc de grand cercle).
static func distance_carres(gen, a: Vector3i, b: Vector3i) -> float:
	var da: Vector3 = gen.centre_carre(a.x, a.y, a.z)
	var db: Vector3 = gen.centre_carre(b.x, b.y, b.z)
	return da.angle_to(db) * float(gen.rayon) / CARRE_M


static func cout_route(dist: float) -> int:
	return int(ceil(dist - 1e-6)) * COUT_CARRE


static func cle_v(v: Vector3i) -> String:
	return "%d_%d_%d" % [v.x, v.y, v.z]


static func adr(cle: String) -> Vector3i:
	var p := cle.split("_")
	if p.size() != 3:
		return Vector3i(-1, -1, -1)
	return Vector3i(int(p[0]), int(p[1]), int(p[2]))


static func routes(fiche: Dictionary) -> Array:
	var r = fiche.get("routes", [])
	return r if typeof(r) == TYPE_ARRAY else []


static func reliees(fiche: Dictionary, ka: String, kb: String) -> bool:
	for r in routes(fiche):
		if typeof(r) == TYPE_DICTIONARY and ((str(r.get("a")) == ka and str(r.get("b")) == kb) or (str(r.get("a")) == kb and str(r.get("b")) == ka)):
			return true
	return false


## Villes reliées à la ville k (clés triées), parmi celles qui ont un résumé.
static func voisines(fiche: Dictionary, k: String) -> Array:
	var out: Array = []
	var vs: Dictionary = fiche.get("villes", {}) if typeof(fiche.get("villes")) == TYPE_DICTIONARY else {}
	for r in routes(fiche):
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var o := ""
		if str(r.get("a")) == k:
			o = str(r.get("b"))
		elif str(r.get("b")) == k:
			o = str(r.get("a"))
		if o != "" and vs.has(o) and not o in out:
			out.append(o)
	out.sort()
	return out


## Pourquoi une route de a à b est impossible ("" si elle est possible).
static func refus_route(fiche: Dictionary, gen, a: Vector3i, b: Vector3i, argent_a: int) -> String:
	var ka := cle_v(a)
	var kb := cle_v(b)
	var vs: Dictionary = fiche.get("villes", {})
	if ka == kb:
		return "Choisissez une autre ville que celle de départ."
	if not vs.has(ka) or not vs.has(kb):
		return "Une route relie deux villes : ce carré n'a pas de ville."
	if reliees(fiche, ka, kb):
		return "Ces deux villes sont déjà reliées."
	var d := distance_carres(gen, a, b)
	if d > DIST_MAX:
		return "Trop loin : %.1f carrés (%d au plus)." % [d, int(DIST_MAX)]
	var c := cout_route(d)
	# Routes déjà commandées et pas encore payées : déduites de la trésorerie disponible.
	var dispo := argent_a
	if typeof(fiche.get("attente")) == TYPE_DICTIONARY and typeof(fiche.attente.get(ka)) == TYPE_DICTIONARY:
		dispo -= int(ceil(float(fiche.attente[ka].get("routes", 0.0)) + float(fiche.attente[ka].get("terra", 0.0))))
	if dispo < c:
		return "Trésorerie insuffisante : la route coûte %d €, la ville de départ dispose de %d €." % [c, dispo]
	return ""


## Ajoute la route à la fiche (sans l'écrire) ; son coût attend la prochaine ouverture de a.
static func ajouter_route(fiche: Dictionary, gen, a: Vector3i, b: Vector3i) -> Dictionary:
	var d := distance_carres(gen, a, b)
	var r := {"a": cle_v(a), "b": cle_v(b), "carres": snappedf(d, 0.01), "cout": cout_route(d)}
	var rs := routes(fiche)
	rs.append(r)
	fiche["routes"] = rs
	var at := attente(fiche, r.a)
	at["routes"] = float(at.get("routes", 0.0)) + float(r.cout)
	return r


## Ce qui attend la ville k (crédits d'échanges, ménages, coûts de route). Crée l'entrée.
static func attente(fiche: Dictionary, k: String) -> Dictionary:
	if typeof(fiche.get("attente")) != TYPE_DICTIONARY:
		fiche["attente"] = {}
	if typeof(fiche.attente.get(k)) != TYPE_DICTIONARY:
		fiche.attente[k] = {"argent": 0.0, "menages": 0, "routes": 0.0}
	return fiche.attente[k]


## Ajoute à la fiche les crédits et les ménages accumulés par la ville jouée.
static func verser(fiche: Dictionary, credits: Dictionary, menages: Dictionary) -> void:
	for k in credits.keys():
		var at := attente(fiche, str(k))
		at["argent"] = float(at.get("argent", 0.0)) + float(credits[k])
	for k in menages.keys():
		var at2 := attente(fiche, str(k))
		at2["menages"] = int(at2.get("menages", 0)) + int(menages[k])


## Retire de la fiche ce qui attend la ville k et le renvoie.
static func prendre(fiche: Dictionary, k: String) -> Dictionary:
	var out := {"argent": 0.0, "menages": 0, "routes": 0.0, "terra": 0.0}
	if typeof(fiche.get("attente")) == TYPE_DICTIONARY and typeof(fiche.attente.get(k)) == TYPE_DICTIONARY:
		var at: Dictionary = fiche.attente[k]
		out.argent = float(at.get("argent", 0.0))
		out.menages = int(at.get("menages", 0))
		out.routes = float(at.get("routes", 0.0))
		out.terra = float(at.get("terra", 0.0))
		fiche.attente.erase(k)
	return out


## Offres des villes reliées : [{cle, nom, biens, nourriture, elec, eau, emplois}], par clé.
static func offres(fiche: Dictionary, k: String) -> Array:
	var out: Array = []
	for o in voisines(fiche, k):
		var v: Dictionary = fiche.villes[o]
		var e: Dictionary = v.get("echanges", {}) if typeof(v.get("echanges")) == TYPE_DICTIONARY else {}
		out.append({"cle": o, "nom": str(v.get("nom", o)),
			"biens": maxf(0.0, float(e.get("biens", 0.0))), "nourriture": maxf(0.0, float(e.get("nourriture", 0.0))),
			"elec": maxi(0, int(e.get("elec", 0))), "eau": maxi(0, int(e.get("eau", 0))),
			"emplois": maxf(0.0, float(e.get("emplois", 0.0)))})
	return out


## Répartit une demande entre les offres (champ « champ »), dans l'ordre : [total, {cle: q}].
static func repartir(demande: float, offres_: Array, champ: String) -> Array:
	var reste := maxf(0.0, demande)
	var parts := {}
	var total := 0.0
	for o in offres_:
		if reste <= 0.0:
			break
		var q := minf(reste, float(o.get(champ, 0.0)))
		if q > 0.0:
			parts[o.cle] = q
			total += q
			reste -= q
	return [total, parts]


## Échanges d'un mois pour la ville jouée. « besoin » : biens et nourriture à importer,
## électricité et eau importées (unités consommées au-delà de sa propre capacité).
## Renvoie {q_biens, q_nourr, q_elec, q_eau, cout (payé par la ville jouée), credits {cle: €}}.
static func mois(besoin: Dictionary, offres_: Array) -> Dictionary:
	var out := {"q_biens": 0.0, "q_nourr": 0.0, "q_elec": 0.0, "q_eau": 0.0, "cout": 0.0, "credits": {}}
	var lignes := [["biens", "q_biens", PRIX_BIENS], ["nourriture", "q_nourr", PRIX_NOURR], ["elec", "q_elec", PRIX_ELEC], ["eau", "q_eau", PRIX_EAU]]
	for l in lignes:
		var r := repartir(float(besoin.get(l[0], 0.0)), offres_, l[0])
		out[l[1]] = r[0]
		for k in r[1].keys():
			var m: float = float(r[1][k]) * float(l[2])
			out.credits[k] = float(out.credits.get(k, 0.0)) + m
			out.cout += m
	return out


## Ville reliée qui accueille un ménage parti : celle qui a le plus d'emplois libres restants
## (déjà promis retirés), ou "" s'il n'y en a pas.
static func accueil(offres_: Array, promis: Dictionary) -> String:
	var best := ""
	var best_e := 0.0
	for o in offres_:
		var e: float = float(o.emplois) - float(promis.get(o.cle, 0)) * MENAGE_EMPLOIS
		if e >= MENAGE_EMPLOIS and e > best_e:
			best_e = e
			best = o.cle
	return best

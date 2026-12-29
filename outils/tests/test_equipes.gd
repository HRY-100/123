extends "res://outils/tests/test_bureaux.gd"
## Les équipes de la ville, à l'Âge VI : pompiers, police, ambulances, éboueurs, ouvriers des travaux publics ; ce qui
## arrive en ville, leur service sans ordre, les ordres du joueur, les ordures, l'écran, la sauvegarde. En dix parties, à
## lancer en même temps : godot --headless --path . -s res://outils/tests/test_equipes.gd --
## tableau|former|feux|voleurs|malades|ordures|travaux|hasard|ecran_eq|garder_eq
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_equipes_*.json.

const Equipes := preload("res://bench/ages/equipes.gd")

var eq                     # equipes.gd


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["tableau", "former", "feux", "voleurs", "malades", "ordures", "travaux", "hasard", "ecran_eq", "garder_eq"]
	Fichier.chemin = "user://essai_equipes_%s.json" % parties[0]
	Preferences.chemin = "user://essai_equipes_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "tableau":
			await _age6()
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _revoir() -> void:
	super()
	eq = v.equipes


## Ce bâtiment, relié, et son équipe au complet.
func service(type: String) -> Dictionary:
	riche(9000)
	var b := poser(type, c.monde.site, 20.0)
	var nb: int = Age6.EQUIPES[Equipes.du(type)].nb
	attendre(func(): return eq.de(b).size() == nb, 20.0)
	c.gens.arreter(eq.de(b))
	return b


## Une rue de maisons habitées, tant de personnes dans chacune.
func rue_habitee(n: int, membres := 4.0) -> Array:
	peuple_(n)
	var libres: Array = g.filter(func(p): return p.equipe == "" and p.habitant == 0).slice(0, n)
	var l := loger(libres, "residentielle", zone("residentielle", n + 1))
	for b in l:
		b.membres = membres
	z._compter()
	z._pousse = -1.0e9
	return l


## Au moins tant de personnes sans équipe ni maison.
func peuple_(n: int) -> void:
	while g.filter(func(p): return p.equipe == "" and p.habitant == 0 and p.arme == "").size() < n:
		var p = c.gens._nouvelle()
		p.pos = c.monde.point_libre(c.monde.site + Vector2.from_angle(p.n * 2.4) * (6.0 + 0.12 * p.n))


## Le temps passe sans que personne ait faim.
func laisser(s: float, l: Array, pas := 0.5) -> void:
	for _k in roundi(s / pas):
		for b in l:
			b.nourri = 1.0
			b.jeune = 0.0
		c.avancer(pas)


func ordre(p) -> String:
	return p.ordre.get("type", "")


# --- Le document -------------------------------------------------------------------------------------------

func _tableau() -> void:
	var tout := FileAccess.get_file_as_string(ARBRE)
	var l := {}
	for x in tout.get_slice("**Les équipes de la ville, à partir de l'Âge VI**", 1).get_slice("\n**", 0).split("\n"):
		var e := Array(x.trim_prefix("|").trim_suffix("|").split("|")).map(func(y): return y.strip_edges().replace(" ★", ""))
		if x.begins_with("| ") and e.size() == 4 and e[0] != "Équipe":
			l[e[0]] = e
	check("six équipes dans le document", l.keys() == ["Pompiers", "Police", "Hôpital", "Éboueurs", "Militaires", "Ouvriers des travaux publics"], str(l.keys()))
	var noms := {"pompiers": "Pompiers", "police": "Police", "hopital": "Hôpital", "eboueurs": "Éboueurs"}
	check("chacune part du bâtiment du document", noms.keys().all(func(k): return Age6.BATS[Age6.EQUIPES[k].bat].nom == l[noms[k]][3]), str(l))
	check("les ouvriers des travaux publics, de la Préfecture", l["Ouvriers des travaux publics"][3] == Age6.FORMES.tente.nom)
	check("quatre équipes de plus, plus les soldats et les ouvriers", Age6.EQUIPES.keys() == noms.keys() and Age6.TRAVAUX[0] == "Ouvrier des travaux publics")
	check("elles travaillent seules : le document le veut", tout.contains("- **Automatiques par défaut.** Les équipes travaillent seules. Dès que le joueur leur donne un ordre, elles lui obéissent."))
	var bats := {"commissariat": "Départ de la police : arrête les voleurs, patrouille", "caserne": "Départ des pompiers : éteint les incendies", "decharge": "Départ des éboueurs : reçoit les ordures de la ville"}
	check("les trois bâtiments du document, neufs et sans condition", bats.keys().all(func(x): return Age6.BATS[x].sert == bats[x] and Age6.BATS[x].demande == [] and tout.contains("| %s ★ | neuf | rien | %s |" % [Age6.BATS[x].nom, bats[x]])))
	check("ils ont leur page dans « Bâtir »", Age6.MENU[1] == ["Équipes\nde la ville", ["commissariat", "caserne", "decharge"]])
	check("à chaque urgence son équipe", Age6.INCIDENTS.keys().map(Equipes.pour) == ["pompiers", "police", "hopital"] and Equipes.pour("") == "eboueurs")
	check("à chaque bâtiment la sienne", ["caserne", "commissariat", "hopital", "decharge", "ecole"].map(Equipes.du) == ["pompiers", "police", "hopital", "eboueurs", ""])
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (Age6.EQUIPES.values() + Age6.INCIDENTS.values() + bats.keys().map(func(x): return Age6.BATS[x])).all(func(x): return icones.has(x.icone)))
	var modeles: Array = bats.keys().reduce(func(m, x): return m + [Age6.BATS[x].modele, Age6.BATS[x].modele + "_OS"], [])
	modeles.append_array(load("res://bench/ages/dessin_equipes.gd").modeles())
	check("chaque modèle existe : bâtiments, voitures, roues, ordures", modeles.size() >= 12 and modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	for x in bats:
		var info: Dictionary = Age6.BATS[x]
		var boite := _maille_de(load(Dessin._chemin(info.modele)).instantiate()).get_aabb()
		var loin := maxf(maxf(-boite.position.x, boite.end.x), -boite.position.z)
		check("%s remplit son terrain carré, contre ses voisins" % info.nom, loin <= info.demi and loin > info.demi - 0.1 and boite.end.z <= info.demi + 1.0 and absf(boite.end.y - info.haut) < 4.0, "%.2f, devant %.2f, haut %.1f" % [loin, boite.end.z, boite.end.y])
	var tenues := {}
	for k in ["", "pompiers", "police", "hopital", "eboueurs"]:
		tenues[k] = [false, true].map(func(femme): return hash(Corps.maille_personne(femme, 1, 6, false, k).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]))
	check("quatre tenues, toutes différentes de l'habit de ville", tenues.values().all(func(x): return tenues.values().count(x) == 1), str(tenues))


# --- Qui en est ----------------------------------------------------------------------------------------------

func _former() -> void:
	check("pas de bâtiment, pas d'équipe", eq.membres("pompiers").is_empty() and g.all(func(p): return p.equipe == ""))
	var loges: int = v.logements()
	var a_loger: int = v.a_loger()
	dits = []
	var ca := service("caserne")
	var co_ := service("commissariat")
	var ho := service("hopital")
	var de_ := service("decharge")
	check("chaque bâtiment a son équipe : deux pompes, quatre agents, deux ambulances, deux tombereaux", [ca, co_, ho, de_].map(func(b): return eq.de(b).size()) == [2, 4, 2, 2] and dit("equipe").map(func(d): return d.k) == ["pompiers", "police", "hopital", "eboueurs"], str(dit("equipe").map(func(d): return d.k)))
	check("ils logent dans leur bâtiment : aucune place de moins", v.a_loger() == a_loger and v.logements() == loges, "%d %d" % [v.a_loger(), a_loger])
	check("ils ne travaillent pas aux champs et ne vont pas à l'armée", eq.membres("police").all(func(p): return not p in v.travailleurs() and not c.gens.attend(p)))
	var mobilisables: Array = v.reserve.disponibles(ca)
	check("la mobilisation ne les appelle pas", not mobilisables.is_empty() and mobilisables.all(func(p): return p.equipe == ""), str(mobilisables.map(func(p): return p.equipe)))
	var p = eq.de(ca)[0]
	check("on sait qui ils sont", eq.titre(p) == Age6.EQUIPES.pompiers.qui[int(p.femme)] and eq.titre(g.filter(func(x): return x.equipe == "")[0]).begins_with("Ouvri"), eq.titre(p))
	check("à deux pas de leur porte", eq.de(ca).all(func(x): return x.pos.distance_to(eq.poste(x)) < 3.0 and x.pos.distance_to(ca.pos) < 14.0), str(eq.de(ca).map(func(x): return x.pos.distance_to(eq.poste(x)))))
	check("à la caserne, elle attend", eq.activite(p) == "Attend à la caserne", eq.activite(p))
	# L'un d'eux meurt : un autre prend sa place.
	c.gens.mourir(p)
	c.avancer(2.0)
	check("une place vide n'est pas prise tout de suite", eq.de(ca).size() == 1)
	attendre(func(): return eq.de(ca).size() == 2, 20.0)
	check("puis quelqu'un la prend, sans rien payer", eq.de(ca).size() == 2 and eq.de(ca).all(func(x): return x.etat != "mort"))
	# Un ordre de travail ne les prend pas.
	var arbre = c.monde.gisements.values().filter(func(x): return x.genre == "arbre")[0]
	c.gens.recolter(eq.de(ca), arbre)
	check("un arbre à couper : ils y vont, ils ne le coupent pas", eq.de(ca).all(func(x): return ordre(x) in ["aller", ""]), str(eq.de(ca).map(ordre)))
	c.gens.arreter(eq.de(ca))
	# Le bâtiment démoli, l'équipe s'en va.
	var n: int = g.size()
	v.retirer(ca)
	c.avancer(1.0)
	check("leur bâtiment démoli, ils s'en vont", eq.membres("pompiers").is_empty() and g.size() == n - 2 and eq.membres("police").size() == 4)
	c._parti = true


# --- Les incendies --------------------------------------------------------------------------------------------------

func _feux() -> void:
	var l := rue_habitee(3)
	var b: Dictionary = l[0]
	# Personne pour l'éteindre.
	dits = []
	var i: Dictionary = eq.arriver("incendie", b)
	check("sans caserne, on dit qu'il en faut une", dit("incident").size() == 1 and not dit("incident")[0].vient and "il faut une caserne de pompiers en service" in message(), message())
	check("quatre-vingt-dix secondes pour l'éteindre", absf(eq.reste(i) - 90.0) < 0.01 and Age6.INCIDENTS.incendie.s == 90.0, str(eq.reste(i)))
	laisser(45.0, l)
	check("à mi-temps, il reste la moitié", absf(eq.reste(i) - 45.0) < 1.0 and i.feu > 0.5 and i.feu < 0.65, "%.1f s, feu %.2f" % [eq.reste(i), i.feu])
	var famille: float = b.membres
	attendre(func(): return eq.incidents.is_empty(), 60.0)
	check("personne n'est venu : il n'en reste que la moitié", eq.incidents.is_empty() and not b.fini and b.fait >= Age6.BRULE_RESTE and b.fait < 0.95 and b.abime and eq.bilans.incendie == [0, 1], "%s %.2f" % [b.fini, b.fait])
	check("on le dit", dit("incident_manque").size() == 1 and "le feu a gagné" in message(), message())
	c.dessin.montrer(0.1)
	check("et on le voit : une charpente", "_OS" in modele(b).resource_path, modele(b).resource_path)
	check("la famille y tient toujours", b.membres >= famille - 0.01 and b.habitant > 0 and not v.en_service(b))
	attendre(func(): return b.fini, 300.0)
	check("elle le rebâtit seule, sans rien repayer", b.fini and not b.has("abime"), "%.2f" % b.fait)
	# Avec une caserne, tout seuls.
	var ca := service("caserne")
	dits = []
	i = eq.arriver("incendie", l[1])
	c.avancer(1.0)
	check("ils partent seuls, tous les deux", eq.y_vont(i).size() == 2 and dit("incident")[0].vient and eq.de(ca).all(func(p): return eq.activite(p) == "Va à l'incendie"), str(eq.de(ca).map(eq.activite)))
	attendre(func(): return eq.de(ca).any(func(p): return p.etat == "travail"), 60.0, 0.1)
	var feu: float = i.feu
	check("devant la porte, ils l'arrosent", eq.de(ca).any(func(p): return p.etat == "travail" and p.pos.distance_to(i.pos) < 5.0 and eq.activite(p) == "Éteint l'incendie"))
	laisser(3.0, l, 0.1)
	check("le feu recule", i.feu < feu, "%.2f puis %.2f" % [feu, i.feu])
	attendre(func(): return eq.incidents.is_empty(), 60.0)
	check("il est éteint à temps, rien n'a brûlé", eq.incidents.is_empty() and l[1].fini and eq.bilans.incendie == [1, 1] and dit("incident_regle").size() == 1, str(eq.bilans))
	attendre(func(): return eq.de(ca).all(func(p): return p.etat == "repos" and p.pos.distance_to(eq.poste(p)) < 3.0), 120.0)
	check("puis ils rentrent à la caserne", eq.de(ca).all(func(p): return p.etat == "repos" and p.pos.distance_to(eq.poste(p)) < 3.0), str(eq.de(ca).map(func(p): return p.pos.distance_to(eq.poste(p)))))
	# Le joueur choisit l'urgence qui passe en premier.
	var i1: Dictionary = eq.arriver("incendie", l[1])
	var i2: Dictionary = eq.arriver("incendie", l[2])
	c.avancer(1.0)
	var qui: Array = eq.de(ca)
	check("deux feux : les deux premiers vont au plus ancien", eq.y_vont(i1).size() == 2 and eq.y_vont(i2).is_empty())
	check("le joueur les envoie au second", eq.secourir(qui, i2) == 2 and eq.y_vont(i2).size() == 2 and eq.y_vont(i1).is_empty())
	c.avancer(1.0)
	check("ils obéissent : rien ne les reprend", eq.y_vont(i2).size() == 2)
	attendre(func(): return not i2 in eq.incidents, 90.0, 0.2)
	c.avancer(1.0)
	check("l'ordre fini, ils reprennent leur service : au premier feu", not i2 in eq.incidents and (eq.y_vont(i1).size() == 2 or not i1 in eq.incidents), str(eq.incidents))
	# On les place ailleurs, et ils y restent.
	attendre(func(): return eq.incidents.is_empty(), 120.0)
	attendre(func(): return qui.all(func(p): return p.etat == "repos"), 120.0)
	var la: Vector2 = z.porte(l[2])
	c.gens.aller(qui, la)
	attendre(func(): return qui.all(func(p): return p.etat == "repos"), 120.0)
	c.avancer(3.0)
	check("placés ailleurs, ils y attendent", qui.all(func(p): return p.garde != Vector2.INF and p.pos.distance_to(la) < 6.0 and eq.activite(p) == "De garde ici"), str(qui.map(eq.activite)))
	i = eq.arriver("incendie", l[1])
	c.avancer(1.0)
	check("ils partent de là", eq.y_vont(i).size() == 2)
	attendre(func(): return eq.incidents.is_empty() and qui.all(func(p): return p.etat == "repos"), 150.0)
	c.avancer(3.0)
	check("et y reviennent", qui.all(func(p): return p.pos.distance_to(la) < 6.0), str(qui.map(func(p): return p.pos.distance_to(la))))
	eq.rentrer(qui)
	attendre(func(): return qui.all(func(p): return p.etat == "repos" and p.pos.distance_to(eq.poste(p)) < 3.0), 120.0)
	check("« Rentrer » : à la caserne, pour de bon", qui.all(func(p): return p.garde == Vector2.INF and p.pos.distance_to(ca.pos) < 14.0))
	c._parti = true


# --- Les voleurs --------------------------------------------------------------------------------------------------------

func _voleurs() -> void:
	var l := rue_habitee(4)
	c.gens.stock["or"] = 5000
	dits = []
	eq.arriver("vol", l[0])
	laisser(46.0, l)
	check("sans police, le voleur s'enfuit avec deux pièces sur cent", eq.bilans.vol == [0, 1] and dit("incident_manque")[0]["or"] == 100 and "s'est enfui avec 100 pièces" in message(), message())
	for x in [[200, 20], [50000, 200], [5, 5]]:
		c.gens.stock["or"] = x[0]
		eq._manquer(eq.arriver("vol", l[0]))
		check("sur %d pièces, il en prend %d" % x, c.gens.stock["or"] == x[0] - x[1], str(c.gens.stock["or"]))
	c.gens.stock["or"] = 5000
	var co_ := service("commissariat")
	var agents: Array = eq.de(co_)
	dits = []
	c.gens.stock["or"] = 5000          # le commissariat s'est payé
	var i: Dictionary = eq.arriver("vol", l[1])
	c.avancer(1.0)
	check("un agent y court, un seul", eq.y_vont(i).size() == 1 and eq.activite(eq.y_vont(i)[0]) == "Court après un voleur")
	attendre(func(): return eq.incidents.is_empty(), 60.0)
	check("il l'arrête : rien n'est pris", c.gens.stock["or"] >= 5000 and eq.bilans.vol[0] == 1 and dit("incident_regle").size() == 1 and dit("incident_manque").is_empty(), "%s, %d pièces" % [eq.bilans, c.gens.stock["or"]])
	# Les rondes.
	attendre(func(): return agents.filter(func(p): return ordre(p) == "patrouiller").size() == 2, 90.0)
	check("d'eux-mêmes, deux font des rondes et deux restent au commissariat", agents.filter(func(p): return ordre(p) == "patrouiller").size() == 2, str(agents.map(ordre)))
	var ici: Vector2 = z.porte(l[3])
	check("envoyés dans une rue, ils y patrouillent", eq.confier(agents, ici).size() == 4 and agents.all(func(p): return ordre(p) == "patrouiller" and p.garde == ici and p.ronde))
	attendre(func(): return agents.all(func(p): return p.pos.distance_to(ici) < Age6.QUARTIER + 5.0), 120.0)
	var loin := 0.0
	var bouge := 0.0
	for _k in 120:
		var avant: Vector2 = agents[0].pos
		laisser(1.0, l)
		bouge += agents[0].pos.distance_to(avant)
		loin = maxf(loin, agents[0].pos.distance_to(ici))
	check("ils y restent, et ils marchent", loin < Age6.QUARTIER + 6.0 and bouge > 40.0, "au plus à %.0f m, %.0f m en deux minutes" % [loin, bouge])
	check("là où ils passent, aucun voleur ne vient", not l[3] in eq.ou("vol"), str(eq.ou("vol").size()))
	for p in agents:
		p.pos = c.monde.site + Vector2(400.0, 0.0)
	check("ailleurs, il peut en venir", l[3] in eq.ou("vol"))
	c._parti = true


# --- Les malades -----------------------------------------------------------------------------------------------------------

func _malades() -> void:
	var l := rue_habitee(3, 5.0)
	dits = []
	eq.arriver("malaise", l[0])
	laisser(61.0, l)
	check("sans hôpital, la famille perd l'un des siens", eq.bilans.malaise == [0, 1] and l[0].membres < 4.6 and l[0].membres >= 4.0 and "a perdu l'un des siens" in message(), "%.2f %s" % [l[0].membres, message()])
	l[0].membres = 1.2
	eq._manquer(eq.arriver("malaise", l[0]))
	check("jamais moins d'une personne", l[0].membres == 1.0)
	check("une personne seule n'a pas de malaise", not l[0] in eq.ou("malaise") and l[1] in eq.ou("malaise"))
	var ho := service("hopital")
	var i: Dictionary = eq.arriver("malaise", l[1])
	c.avancer(1.0)
	check("une ambulance y va", eq.y_vont(i).size() == 1)
	var p = eq.y_vont(i)[0]
	attendre(func(): return p.etat == "travail", 60.0, 0.1)
	check("il soigne le malade", eq.activite(p) == "Soigne un malade" and p.pos.distance_to(i.pos) < 5.0, eq.activite(p))
	var quand := 0.0
	while i in eq.incidents and quand < 20.0:
		c.avancer(0.1)
		quand += 0.1
	check("quatre secondes, et il l'emmène", absf(quand - 4.0) < 0.8 and p.bord == 1.0 and eq.bilans.malaise[0] == 1, "%.1f s" % quand)
	c.avancer(0.5)
	check("vers l'hôpital", ordre(p) == "rentrer" and eq.activite(p) == "Ramène un malade à l'hôpital", eq.activite(p))
	var membres: float = l[1].membres
	dits = []
	# Une seconde urgence pendant qu'il roule : ce n'est pas lui qui y va.
	var i2: Dictionary = eq.arriver("malaise", l[2])
	c.avancer(1.0)
	check("un second malade : l'autre ambulance", eq.y_vont(i2).size() == 1 and eq.y_vont(i2)[0] != p)
	attendre(func(): return p.bord == 0.0, 120.0)
	check("il l'y dépose ; la famille est au complet", dit("soigne").size() >= 1 and l[1].membres >= membres and p.pos.distance_to(ho.pos) < 14.0, "%.1f m" % p.pos.distance_to(ho.pos))
	c._parti = true


# --- Les ordures -------------------------------------------------------------------------------------------------------------

func _ordures() -> void:
	var l := rue_habitee(4, 5.0)
	for b in l:
		b.ordures = 0.0
	laisser(JOUR, l)
	var b: Dictionary = l[0]
	check("une journée d'ordures devant chaque porte", absf(Equipes.jours(b) - 1.0) < 0.1 and not Equipes.sale(b), "%.2f" % Equipes.jours(b))
	b.ordures = b.membres * 3.9
	var avant: Array = z.humeur(b)
	check("à moins de quatre jours, personne ne se plaint", not Equipes.sale(b) and not "ordures" in str(avant))
	b.ordures = b.membres * 4.0
	check("à quatre jours, la rue est sale et la famille moins contente", Equipes.sale(b) and "les ordures s'entassent" in z.humeur(b)[1] and z.humeur(b)[0] == avant[0] - 1, str(z.humeur(b)))
	b.ordures = b.membres * 5.99
	laisser(JOUR, l)
	check("elles ne s'entassent pas sans fin", Equipes.jours(b) <= 6.01, "%.2f" % Equipes.jours(b))
	for x in l:
		x.ordures = 0.0
	var de_ := service("decharge")
	var qui: Array = eq.de(de_)
	attendre(func(): return qui.all(func(p): return p.etat == "repos"), 60.0)
	for x in l:
		x.ordures = x.membres * 0.9
	c.avancer(4.0)
	check("moins d'un jour : ils ne se dérangent pas", qui.all(func(p): return ordre(p) != "tournee"), str(qui.map(ordre)))
	for x in l:
		x.ordures = x.membres * 2.0
	attendre(func(): return qui.all(func(p): return ordre(p) == "tournee"), 20.0)
	check("d'eux-mêmes, ils partent en tournée, chacun à sa porte", qui.all(func(p): return ordre(p) == "tournee" and eq.activite(p) in ["Fait sa tournée", "Ramasse les ordures"]) and qui[0].ordre.vers != qui[1].ordre.vers, str(qui.map(func(p): return p.ordre)))
	attendre(func(): return l.all(func(x): return Equipes.jours(x) < 1.0), 240.0)
	check("la rue est propre", l.all(func(x): return Equipes.jours(x) < 1.0), str(l.map(Equipes.jours)))
	attendre(func(): return qui.all(func(p): return p.bord == 0.0 and p.etat == "repos"), 200.0)
	check("tout est à la décharge", float(de_.get("recu", 0.0)) >= 35.0 and qui.all(func(p): return p.bord == 0.0), "%.0f" % float(de_.get("recu", 0.0)))
	# Tombereau plein.
	for x in l:
		x.ordures = x.membres * 3.0
	qui[0].bord = Age6.TOMBEREAU
	eq.confier([qui[0]], z.porte(l[0]))
	check("plein, il va d'abord vider", int(qui[0].ordre.vers) == 0 and eq.activite(qui[0]) == "Va à la décharge" or qui[0].etat == "travail", eq.activite(qui[0]))
	attendre(func(): return qui[0].bord < Age6.TOMBEREAU, 90.0)
	# Un quartier au choix du joueur.
	c.gens.arreter(qui)
	for p in qui:
		p.bord = 0.0
	var ici: Vector2 = z.porte(l[3])
	check("un quartier donné par le joueur", eq.confier([qui[0]], ici).size() == 1 and qui[0].ordre.r == Age6.QUARTIER and v.batiments[int(qui[0].ordre.vers)].pos.distance_to(ici) <= Age6.QUARTIER, str(qui[0].ordre))
	check("la police n'y fait pas la tournée, ni les éboueurs des rondes", not qui[0].ronde)
	c._parti = true


# --- Les travaux publics ------------------------------------------------------------------------------------------------------------

func _travaux() -> void:
	riche(9000)
	peuple_(8)
	c.gens.arreter(g)
	var q := endroit("ecole", c.monde.site, 24.0)
	var b: Dictionary = v.fonder("ecole", q)
	v.routes.desservir(b)
	c.avancer(1.0)
	check("sur le coup, personne ne bouge : le joueur peut les choisir", g.all(func(p): return p.ordre.is_empty()))
	c.avancer(4.0)
	var y: Array = g.filter(func(p): return ordre(p) == "batir")
	check("sans ordre, ils vont d'eux-mêmes au chantier, cinq au plus", y.size() == Age6.TRAVAUX_NB and y.all(func(p): return p.ordre.b == b.n and p.ordre.seul), "%d" % y.size())
	attendre(func(): return b.fini, 200.0)
	check("et ils le finissent", b.fini)
	c.avancer(1.0)
	check("le chantier fini, ils ne se mettent pas à autre chose", g.filter(func(p): return p.equipe == "" and p.arme == "").all(func(p): return ordre(p) in ["", "aller", "installer"]), str(g.map(ordre)))
	# Un ordre du joueur passe avant.
	var q2 := endroit("commissariat", c.monde.site, 24.0)
	var d: Dictionary = v.fonder("commissariat", q2)
	v.routes.desservir(d)
	var arbre = c.monde.gisements.values().filter(func(x): return x.genre == "arbre")[0]
	c.gens.arreter(g)
	c.gens.recolter(g.slice(0, 6), arbre)
	c.avancer(6.0)
	check("ceux qui ont un ordre le gardent", g.slice(0, 6).all(func(p): return ordre(p) != "batir"), str(g.slice(0, 6).map(ordre)))
	# Ce qui a brûlé.
	v.batir(d, 1, 10000.0)
	c.gens.arreter(g)
	eq._bruler(b)
	c.avancer(5.0)
	check("ils relèvent aussi ce qui a brûlé", not b.fini and g.any(func(p): return ordre(p) == "batir" and p.ordre.b == b.n))
	attendre(func(): return b.fini, 200.0)
	check("il ressert", b.fini and v.en_service(b) and not b.has("abime"))
	peuple_(6)
	var m: Dictionary = loger(g.filter(func(p): return p.equipe == "" and p.habitant == 0).slice(0, 1), "residentielle", zone("residentielle", 1))[0]
	c.gens.arreter(g)
	eq._bruler(m)
	c.avancer(5.0)
	check("une maison brûlée aussi : la famille n'est plus seule", not m.fini and g.any(func(p): return ordre(p) == "batir" and p.ordre.b == m.n and p.habitant == 0), str(g.map(ordre)))
	v.batir(m, 1, 10000.0)
	# À l'Âge V, rien de tout cela.
	v.age = 5
	c.gens.arreter(g)
	eq._bruler(b)
	c.avancer(8.0)
	check("à l'Âge V, ils attendent un ordre", not g.any(func(p): return ordre(p) == "batir"))
	v.age = 6
	c._parti = true


# --- Le hasard ----------------------------------------------------------------------------------------------------------------------

func _hasard() -> void:
	var l := rue_habitee(4)
	eq.depuis = 0.0
	eq.tirage = {}
	dits = []
	laisser(JOUR * Age6.REPIT_J - 2.0, l)
	check("deux jours de répit à l'entrée de l'âge", Age6.REPIT_J == 2.0 and eq.tirage.is_empty() and dit("incident").is_empty(), str(eq.tirage))
	laisser(4.0, l)
	check("ensuite, chaque sorte a son compte, et pas au même point", eq.tirage.size() == 3 and eq.tirage.values().all(func(x): return x >= -0.41 and x <= 0.45) and eq.tirage.incendie != eq.tirage.vol, str(eq.tirage))
	check("quatre maisons : un incendie par mois environ", pres(eq.par_jour("incendie"), 4 / 120.0, 0.001) and pres(eq.par_jour("malaise"), 4 / 80.0, 0.001), str(eq.par_jour("incendie")))
	# Dans une grande ville, un compte de cent jours.
	var modele_: Dictionary = l[0]
	for k in 200:
		v.batiments[80000 + k] = modele_.duplicate().merged({"n": 80000 + k}, true)
	check("deux cents maisons : pas plus d'un feu et d'un vol tous les deux jours", eq.par_jour("incendie") == 0.5 and eq.par_jour("vol") == 0.5 and eq.par_jour("malaise") == 0.75)
	var vus := {"incendie": 0, "vol": 0, "malaise": 0}
	for _k in 2000:
		eq._tirer_au_sort(JOUR / 20.0)
		for i in eq.incidents:
			vus[i.genre] += 1
		eq.incidents.clear()
	check("en cent jours : une cinquantaine de feux et de vols, environ soixante-quinze malaises", absi(vus.incendie - 50) <= 5 and absi(vus.vol - 50) <= 5 and absi(vus.malaise - 75) <= 7, str(vus))
	for k in 200:
		v.batiments.erase(80000 + k)
	# Deux choses à la fois au même endroit : non.
	eq.incidents.clear()
	eq.arriver("vol", l[0])
	check("rien d'autre là où il se passe déjà quelque chose", not l[0] in eq.ou("incendie") and l[1] in eq.ou("incendie"))
	eq.incidents.clear()
	l[2].habitant = 0
	check("une maison vide ne brûle pas, n'est pas cambriolée", not l[2] in eq.ou("incendie") and not l[2] in eq.ou("vol"))
	check("ce qui peut brûler : ce qui a un toit de bois ou des machines, jamais l'hôpital ni la caserne", not "hopital" in Age6.BRULENT and not "caserne" in Age6.BRULENT and Age6.BRULENT.all(func(t): return Age2.BATIMENTS.has(t)) and Age6.VOLES.all(func(t): return Age2.BATIMENTS.has(t)))
	v.retirer(l[1])
	eq.arriver("incendie", l[3])
	v.retirer(l[3])
	c.avancer(1.0)
	check("un bâtiment démoli emporte son incident", eq.incidents.is_empty())
	v.age = 5
	eq.depuis = 1.0e6
	eq.tirage = {"incendie": 0.999, "vol": 0.999, "malaise": 0.999}
	laisser(30.0, l)
	check("rien de tout cela avant l'Âge VI", eq.incidents.is_empty())
	v.age = 6
	c._parti = true


# --- L'écran -----------------------------------------------------------------------------------------------------------------------------

func _ecran_eq() -> void:
	var l := rue_habitee(3, 5.0)
	var ca := service("caserne")
	var co_ := service("commissariat")
	var de_ := service("decharge")
	calmer()
	peuple_(2)
	c.commandes.choisir(g.filter(func(p): return p.equipe == "" and p.habitant == 0).slice(0, 2))
	await images(4)
	check("« Bâtir » a sa page des équipes", ["commissariat", "caserne", "decharge"].all(func(x): return case_de(x) != null))
	c.commandes.choisir([])
	c.commandes.objet = {"genre": "batiment", "n": ca.n}
	await images(4)
	var fiche := textes(c.hud._milieu)
	check("la caserne : son équipe et ce qu'elle fait", c.hud._titre.text == "Caserne de pompiers" and "Pompiers : 2 sur 2" in fiche, fiche)
	eq.bilans.incendie = [3, 1]
	await images(4)
	check("ce qu'elle a réglé", "Incendies éteints : 3  ·  bâtiments brûlés : 1" in textes(c.hud._milieu), textes(c.hud._milieu))
	de_.recu = 1234.0
	c.commandes.objet = {"genre": "batiment", "n": de_.n}
	await images(4)
	check("la décharge : ce qu'elle a reçu", "Ordures reçues : 1 234" in textes(c.hud._milieu).replace("\u202f", " "), textes(c.hud._milieu))
	# Un feu, vu et dit.
	var b: Dictionary = l[0]
	c.commandes.objet = {}
	await voir(b.pos, 45.0)
	var pompiers: Array = eq.de(ca)
	c.gens.aller(pompiers, c.monde.site)
	var i: Dictionary = eq.arriver("incendie", b)
	i.feu = 0.6
	c.dessin.montrer(0.1)
	await images(3)
	var des = c.dessin.equipes
	check("on voit les flammes et la fumée", des._feux.has(i.n) and des._feux[i.n].flammes.map(func(f): return f.emitting) == [true, true, true, false] and des._feux[i.n].noeud.visible, str(des._feux.keys()))
	c.commandes.objet = {"genre": "batiment", "n": b.n}
	await images(4)
	fiche = textes(c.hud._milieu)
	check("la fiche du bâtiment dit le temps qu'il reste", "Incendie : encore" in fiche and "pour agir" in fiche, fiche)
	# Les pompiers choisis : ce que ferait un clic droit, et ce qu'il fait.
	c.commandes.objet = {}
	c.commandes.choisir(pompiers)
	await bouger(ecran(b.pos))
	await images(3)
	check("le pointeur le propose", c.commandes.intention() == "Éteindre l'incendie", c.commandes.intention())
	c.gens.arreter(pompiers)
	await clic(ecran(b.pos), MOUSE_BUTTON_RIGHT)
	check("un clic droit : ils y vont", pompiers.all(func(p): return ordre(p) == "secourir" and int(p.ordre.i) == i.n and not p.ordre.get("seul", false)), str(pompiers.map(func(p): return p.ordre)))
	c.commandes.choisir(eq.de(co_))
	await bouger(ecran(b.pos))
	await images(3)
	check("la police : ce n'est pas son métier, on le dit", c.commandes.intention() == "Incendie : il faut des pompiers", c.commandes.intention())
	c.gens.arreter(eq.de(co_))
	await clic(ecran(b.pos), MOUSE_BUTTON_RIGHT)
	check("un clic droit ne l'y envoie pas", eq.de(co_).all(func(p): return ordre(p) != "secourir") and "il faut des pompiers" in message(), message())
	eq.incidents.clear()
	c.dessin.montrer(1.2)
	await images(3)
	check("éteint, le feu ne se voit plus", not des._feux.has(i.n) or not des._feux[i.n].flammes[0].emitting)
	# La rue, leur bâtiment, la touche R.
	var rue_: Vector2 = c.monde.centre(v.routes.mailles.keys()[0])
	await voir(rue_, 40.0)
	await bouger(ecran(rue_))
	await images(3)
	check("la police : patrouiller ici", c.commandes.intention() == "Patrouiller ici", c.commandes.intention())
	await clic(ecran(rue_), MOUSE_BUTTON_RIGHT)
	check("elle y fait ses rondes", eq.de(co_).all(func(p): return p.ronde and p.garde.distance_to(rue_) < 3.0), str(eq.de(co_).map(func(p): return p.garde)))
	c.commandes.choisir(eq.de(de_))
	await images(3)
	check("les éboueurs : la tournée du quartier", c.commandes.intention() == "Faire la tournée de ce quartier", c.commandes.intention())
	c.commandes.choisir(pompiers)
	await images(3)
	check("les pompiers : attendre ici", c.commandes.intention() == "Attendre ici", c.commandes.intention())
	c.commandes.choisir(eq.de(co_))
	await touche(KEY_R)
	check("R : rentrer, et reprendre son service", eq.de(co_).all(func(p): return p.garde == Vector2.INF and not p.ronde), str(eq.de(co_).map(func(p): return p.ordre)))
	await voir(co_.pos, 40.0)
	await bouger(ecran(co_.pos))
	await images(3)
	check("sur leur bâtiment aussi", c.commandes.intention() == "Rentrer au commissariat", c.commandes.intention())
	# Une personne d'une équipe.
	var p = eq.de(de_)[0]
	p.bord = 90.0
	c.commandes.choisir([p])
	await images(4)
	fiche = textes(c.hud._contenu)
	check("sa fiche : son métier, sa charge", eq.titre(p) in fiche and "Tombereau plein à 45 %" in fiche, fiche)
	check("elle ne bâtit pas", case_de("commissariat") == null and c.commandes.ouvriers().is_empty() and c.hud.cadran.outils[c.hud.ordres.BATIR].disabled)
	# Sa voiture.
	c.gens.arreter([p])
	for x in l:
		x.ordures = x.membres * 3.0
	eq.confier([p], z.porte(l[1]))
	var pas_ := [Vector2(de_.pos), Vector2(p.pos)]   # par où il est passé, depuis la porte de la décharge
	var ecart := 0.0
	var mene := false
	var derriere := []                 # à quelle distance de lui
	for _k in 250:
		c.avancer(0.1)
		c.dessin.montrer(0.1)
		pas_.append(Vector2(p.pos))
		if des._voitures.has(p.n):
			var ou: Vector2 = des._voitures[p.n].pos
			derriere.append(ou.distance_to(p.pos))
			mene = mene or des.en_voiture(p) and des._voitures[p.n].charge.visible
			ecart = maxf(ecart, range(1, pas_.size()).reduce(func(m, i_): return minf(m, Geometry2D.get_closest_point_to_segment(ou, pas_[i_ - 1], pas_[i_]).distance_to(ou)), 99.0))
	check("en route, il mène son tombereau, attelé", mene, "%s %s" % [des._voitures.keys(), eq.activite(p)])
	check("la voiture suit le chemin de celui qui la mène", ecart < 1.0, "%.2f m" % ecart)
	derriere.sort()
	check("à quelques mètres derrière lui", derriere[derriere.size() / 2] > Dessin.DesEquipes.LOIN * 0.6 and derriere[-1] < Dessin.DesEquipes.LOIN + 1.0, "%.1f m, au plus %.1f" % [derriere[derriere.size() / 2], derriere[-1]])
	# Les ordures devant les portes.
	for x in l:
		x.ordures = 0.0
	l[1].ordures = l[1].membres * 5.0
	c.commandes.choisir([])
	await voir(l[1].pos, 45.0)
	c.dessin.montrer(1.2)
	await images(2)
	check("on voit les ordures devant les portes", des._tas.multimesh.visible_instance_count > 0 or des._tas.multimesh.instance_count > 0)
	c.commandes.objet = {"genre": "batiment", "n": l[1].n}
	await images(4)
	check("et la fiche le dit", "Les ordures s'entassent depuis 5 jours : il faut des éboueurs" in textes(c.hud._milieu), textes(c.hud._milieu))
	# La Gestion, l'aide.
	eq.arriver("vol", l[2])
	c.gestion.ouvrir("zones")
	await images(20)
	var volet := str(c.gestion.detail()).replace("\\'", "'").replace("\u00a0", " ")
	check("Gestion : l'urgence en cours, ce qui a été réglé, les portes sales", "Cambriolage en ce moment" in volet and "Vos équipes ont réglé 3 urgences sur 4" in volet and "Les ordures s'entassent devant" in volet, volet.left(900))
	c.gestion.fermer()
	await images(3)
	c.hud.aide.ouvrir()
	await images(3)
	check("l'aide a sa partie sur les équipes", ["Bâtir, puis Équipes de la ville", "Équipes choisies, clic droit sur une urgence", "Ouvriers des travaux publics"].all(func(m): return m in textes(c.hud.aide)))
	c.hud.aide.fermer()
	c._parti = true


# --- La sauvegarde ----------------------------------------------------------------------------------------------------------------------------

func _etat_eq() -> Dictionary:
	return {"incidents": eq.incidents.map(func(i): return [i.n, i.genre, i.b, i.pos, roundi(i.t), snappedf(i.feu, 0.01)]), "bilans": eq.bilans, "tirage": eq.tirage.values().map(func(x): return snappedf(x, 0.001)),
		"qui": g.filter(func(p): return p.equipe != "").map(func(p): return [p.n, p.equipe, p.depart, p.ordre.get("type", ""), int(p.ordre.get("i", 0)), p.garde, p.ronde, p.bord]),
		"ordures": v.batiments.values().map(func(b): return snappedf(b.get("ordures", 0.0), 0.1)), "abime": v.batiments.values().filter(func(b): return b.get("abime", false)).map(func(b): return b.n)}


func _garder_eq() -> void:
	var l := rue_habitee(4, 5.0)
	var ca := service("caserne")
	var co_ := service("commissariat")
	var ho := service("hopital")
	var de_ := service("decharge")
	eq.depuis = 1.0e6
	eq.incidents.clear()
	eq.tirage = {"incendie": 0.1, "vol": 0.2, "malaise": -0.3}
	eq._bruler(l[0])
	var i: Dictionary = eq.arriver("incendie", l[1])
	eq.arriver("vol", l[2])
	eq.confier(eq.de(co_).slice(2, 4), z.porte(l[3]))
	c.gens.aller([eq.de(ca)[1]], z.porte(l[3]))
	eq.secourir([eq.de(ca)[0]], i)
	eq.de(ho)[0].bord = 1.0
	c.gens._commencer(eq.de(ho)[0], {"type": "rentrer", "pos": eq.poste(eq.de(ho)[0]), "seul": true})
	eq.de(de_)[0].bord = 40.0
	l[3].ordures = 20.0
	c.avancer(1.0)
	var garde: Dictionary = eq.ecrire()
	eq.alea.randf()
	eq.lire(JSON.parse_string(JSON.stringify(garde)))
	check("le hasard reprend au même point", str(eq.ecrire()).replace(".0,", ",") == str(garde).replace(".0,", ",") and eq.ecrire().alea == garde.alea, "%s\n%s" % [eq.ecrire(), garde])
	var avant := _etat_eq()
	check("de quoi garder : un feu, un vol, un malade à bord, des rondes, des ordures", avant.incidents.size() == 2 and avant.qui.size() == 10 and avant.abime == [l[0].n], str(avant).left(700))
	await rouvrir()
	_revoir()
	var apres := _etat_eq()
	apres.qui = range(avant.qui.size()).map(func(i_): return apres.qui[i_] if avant.qui[i_][3] != "" else avant.qui[i_])   # sans ordre, ils ont pu en recevoir un
	var faux := avant.keys().filter(func(x): return str(avant[x]) != str(apres[x]))
	check("tout revient", faux.is_empty(), str(faux.map(func(x): return [x, avant[x], apres[x]])).left(1200))
	eq.tirage = {"incendie": -9.0, "vol": -9.0, "malaise": -9.0}
	dits = []
	attendre(func(): return eq.incidents.is_empty(), 90.0)
	check("les équipes reprennent où elles en étaient : le feu éteint, le voleur arrêté", eq.incidents.is_empty() and dit("incident_regle").size() == 2, str(eq.bilans))
	attendre(func(): return eq.membres("hopital").all(func(p): return p.bord == 0.0), 120.0)
	check("le malade est arrivé", eq.membres("hopital").all(func(p): return p.bord == 0.0))
	c._parti = true

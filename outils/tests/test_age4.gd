extends "res://outils/tests/test_zones.gd"
## Le passage à l'Âge IV : les données du document, les conditions une à une, les trois crises tenues et perdues,
## ce qui change et ce qui reste, la ville refaite rue par rue, l'écran, la sauvegarde. En onze parties, à lancer en
## même temps : godot --headless --path . -s res://outils/tests/test_age4.gd --
## texte|conditions|recolte|commerce|raid|defense|passer|rues|ecran|garder|accueil
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_age4_*.json.

const Corps := preload("res://bench/ages/corps.gd")
const OBLIGE4 := ["Savoirs de la cité", "Ouvrages", "Rempart"]
const CHOIX4 := ["Villages", "Lois", "Cultes", "Caravane"]
const PRIX4 := {"nourriture": 1200, "pierre": 800}

var t: Dictionary          # le centre administratif
var cr                     # la crise
var k                      # les combats
var journal := Journal.new()


## Une erreur de script n'arrête pas Godot : sans cela, elle passerait inaperçue.
class Journal extends Logger:
	var erreurs: Array[String] = []
	var _verrou := Mutex.new()

	func _log_error(_fonction: String, fichier: String, ligne: int, code: String, texte: String, _editeur: bool, genre: int, _piles: Array[ScriptBacktrace]) -> void:
		if genre == ERROR_TYPE_SCRIPT:
			_verrou.lock()
			erreurs.append("%s:%d %s %s" % [fichier.get_file(), ligne, code, texte])
			_verrou.unlock()


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["texte", "conditions", "recolte", "commerce", "raid", "defense", "passer", "rues", "ecran", "garder", "accueil"]
	Fichier.chemin = "user://essai_age4_%s.json" % parties[0]
	Preferences.chemin = "user://essai_age4_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		if p != "texte":
			await _nouveau()
			await _passe()
			await _cite()
			z = v.zones
			_tenir()
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Outils ------------------------------------------------------------------------------------------------

func _reprendre() -> void:
	super()
	_tenir()


func _tenir() -> void:
	t = v.batiments[0]
	cr = v.crise
	k = c.combat


## Note aussi ce que disent les combats.
func _ecouter() -> void:
	super()
	c.combat.sur = v.sur


## Tous les pillards venus tombent.
func chasser() -> void:
	for x in k.pillards.duplicate():
		if not x.garde:
			k.toucher(x, 10000.0, null)


## Des longueurs de palissade, terminées.
func remparer(n: int) -> void:
	riche(5000)
	var l := []
	for i in 40:
		var q: Vector2 = c.monde.site + Vector2.from_angle(i * 0.8) * (40.0 + i)
		l = v.palisser(q, q + Vector2(2.0 * (n - 1), 0.0))
		if l.size() == n:
			break
		for b in l:
			v.retirer(b)
	for b in l:
		v.batir(b, 1, 10000.0)
	check("%d longueurs de rempart" % n, v.finis("palissade").size() == n, str(v.finis("palissade").size()))


## La cité compte ce nombre d'habitants : les familles installées grandissent d'autant.
func grossir(n: int) -> void:
	var l: Array = v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type) and b.habitant > 0)
	var faut: int = n - c.gens.nombre() - v.cite.domaines()
	for i in l.size():
		@warning_ignore("integer_division")
		l[i].membres = 1.0 + faut / l.size() + int(i < faut % l.size())
		l[i].nourri = 1.0
		l[i].jeune = 0.0
	z._compter()


## Les trois obligations, sans rien de ce qui est au choix. Tant de familles installées, dans une rue de chaque zone.
func preparer(fermes := 0, maisons := 5) -> void:
	apprendre(["3A1", "3A2", "3A4"])
	for type in ["metallurgie", "grenier", "marche"]:
		poser(type, c.monde.site, 20.0)
	remparer(Age4.REMPART)
	peuple(8 + fermes + maisons)
	if fermes > 0:
		loger(g.slice(0, fermes), "agricole", zone("agricole", fermes))
	if maisons > 0:
		loger(g.slice(fermes, fermes + maisons), "residentielle", zone("residentielle", maisons))
	grossir(1000)
	garnir()


func garnir(n := 9000) -> void:
	riche(n)
	z.vivres = 1e6


## Deux conditions au choix qui ne demandent rien d'autre : les lois et les cultes.
func choisir4() -> void:
	apprendre(["3B1", "3B2", "3C3"])
	poser("temple", c.monde.site, 24.0)
	garnir()


## Prêts : la recherche est lancée, avec cette crise.
func lancer_avec(quoi: String) -> bool:
	garnir()
	grossir(1000)
	var parti: bool = v.lancer(t, Age2.PASSAGE)
	cr.commencer(quoi)
	return parti


func remplies4() -> Array:
	return v.conditions().filter(func(x): return x.rempli).map(func(x): return x.nom)


# --- Le document ------------------------------------------------------------------------------------------

func _texte() -> void:
	var doc := FileAccess.get_file_as_string(ARBRE)
	var trois := doc.get_slice("## Âge III :", 1).get_slice("\n## ", 0)
	var quatre := doc.get_slice("## Âge IV :", 1).get_slice("\n## ", 0)
	var demandes := trois.get_slice("### Passage à l'Âge IV", 1)
	check("la recherche : 8 unités, 5 jours, au centre administratif", demandes.contains("**Recherche de passage :** 8 unités, 5 jours, à : Centre administratif.") and Age4.UNITES == 8 and Age4.JOURS == 5.0)
	check("son prix, en unités de l'Âge III : 1 200 nourriture et 800 pierre", trois.contains("**Unité de coût :** 150 nourriture + 100 pierre.") and Age4.prix() == PRIX4, str(Age4.prix()))
	check("trois villages, 2 au choix sur 4", ["- Trois villages qui se nourrissent seuls.", "**Au choix, 2 sur 4**", "- Forge, grenier, rempart et marché."].all(func(x): return demandes.contains(x)) and [Age4.VILLAGES, Age4.SAVOIRS] == [3, 2])
	check("autant de lignes au choix que dans le document", demandes.get_slice("**Au choix", 1).count("\n- ") == CHOIX4.size())
	check("les trois crises du document, qui commencent avec la recherche", demandes.contains("(mauvaise récolte, commerce coupé ou pillards)") and demandes.contains("Elle commence quand le joueur lance la recherche de passage") and Age4.CRISES.keys() == ["recolte", "commerce", "pillards"])
	check("une crise finit avant la recherche la plus rapide", Age4.CRISE_J < Age4.JOURS * 0.75 * Age3.ECRITURE)
	check("le bâtiment principal change sur place", quatre.contains("| Bâtiment administratif | Centre administratif (III) | rien | Bâtiment principal |") and Age4.FORMES.tente.nom == "Bâtiment administratif" and Age4.FORMES.tente.sert == "Bâtiment principal")
	check("rue par rue, en quatre jours", doc.contains("à chaque passage d'âge à partir de l'Âge IV") and Age4.RUES_J == 4.0 and Age4.prix_rue(8) == {"pierre": 40})
	check("la date d'entrée", doc.contains("| IV Moyen Âge | %s" % Age2.DATES[4]) or doc.contains("| IV Moyen Âge | %s" % Age2.DATES[4].trim_prefix("l'an ")), Age2.DATES[4])
	check("et son année", Age2.ANNEES[4] == 500)
	var modeles: Array = Age4.FORMES.values().map(func(f): return f.modele) + Age4.REFAITS.values().map(func(f): return f.modele) + Age4.REFAITS.values().map(func(f): return f.modele + "_OS")
	check("chaque modèle existe, et la charpente des maisons", modeles.all(func(m): return ResourceLoader.exists(Dessin._chemin(m))), str(modeles.filter(func(m): return not ResourceLoader.exists(Dessin._chemin(m)))))
	var icones: Dictionary = load("res://bench/ui_fx.gd").ICON_PATHS
	check("chaque icône existe", (Age4.CRISES.values() + Age4.FORMES.values()).all(func(f): return icones.has(f.icone)) and icones.has("batir") and icones.has("play") and icones.has("pause"))
	var noms_ := {}
	for r in Age4.RACINES:
		for f in Age4.FINS:
			for s in f:
				noms_[r + s] = true
	check("360 prénoms, tous différents", noms_.size() == 360, str(noms_.size()))
	check("aucun n'était porté à l'Âge III", Age3.RACINES.all(func(r): return Age3.FINS.all(func(f): return not noms_.has(r + f[0]) and not noms_.has(r + f[1]))))
	var corps := load("res://bench/ages/corps.gd")
	var sommets := func(femme: bool, age: int) -> PackedVector3Array: return corps.maille_personne(femme, 1, age).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check("d'autres habits qu'à l'Âge III, pour les femmes et pour les hommes", [true, false].all(func(s): return sommets.call(s, 4) != sommets.call(s, 3)))
	check("les milliers se lisent", [Village.milliers(999), Village.milliers(1000), Village.milliers(12045)] == ["999", "1\u00a0000", "12\u00a0045"], str([Village.milliers(999), Village.milliers(1000), Village.milliers(12045)]))


# --- Les conditions et la recherche ---------------------------------------------------------------------------

func _conditions() -> void:
	c.gens.stock.nourriture = 0
	check("à l'entrée de l'Âge III : huit conditions, aucune remplie", v.conditions().map(func(x): return x.nom) == OBLIGE4 + ["Crise"] + CHOIX4 and v.conditions().filter(func(x): return x.choix).map(func(x): return x.nom) == CHOIX4 and remplies4() == [], str(remplies4()))
	garnir()
	check("la recherche se refuse, avec la première qui manque", v.empeche(t, Age2.PASSAGE) == "Il manque : administration, architecture en pierre et monnaie" and not v.lancer(t, Age2.PASSAGE), v.empeche(t, Age2.PASSAGE))
	# Une par une.
	var etapes := []
	for code in ["3A1", "3A2", "3A4"]:
		apprendre([code])
		etapes.append("Savoirs de la cité" in remplies4())
	for code in ["3A1", "3A2", "3A4"]:
		v.acquis.erase(code)
		etapes.append("Savoirs de la cité" in remplies4())
		apprendre([code])
	check("il faut les trois savoirs", etapes == [false, false, true, false, false, false], str(etapes))
	etapes = []
	for type in ["metallurgie", "grenier", "marche"]:
		poser(type, c.monde.site, 20.0)
		etapes.append("Ouvrages" in remplies4())
	check("une forge, un grenier et un marché", etapes == [false, false, true], str(etapes))
	var ma: Dictionary = v.finis("marche")[0]
	ma.route = false
	check("en service : un marché sans route ne compte pas, et le texte le nomme", not "Ouvrages" in remplies4() and "(il manque : marché)" in v.conditions()[1].texte, v.conditions()[1].texte)
	ma.route = true
	remparer(Age4.REMPART)
	var mur: Dictionary = v.finis("palissade")[0]
	var dix := "Rempart" in remplies4()
	v.retirer(mur)
	check("dix longueurs de rempart, pas neuf", dix and not "Rempart" in remplies4() and "(9)" in v.conditions()[2].texte, v.conditions()[2].texte)
	riche(5000)
	v.batir(v.fonder("palissade", mur.pos, {"tour": mur.tour, "etire": mur.etire}), 1, 10000.0)
	v.acquis.erase("3A2")
	var bois := "Rempart" in remplies4()
	apprendre(["3A2"])
	check("de pierre : une palissade n'est pas un rempart", not bois and "Rempart" in remplies4())
	peuple(12)
	loger(g.slice(0, 4), "residentielle", zone("residentielle", 4))
	garnir()
	check("une douzaine de personnes : aucun nombre d'habitants à atteindre", v.habitants() < 20 and remplies4() == OBLIGE4 and not v.conditions().any(func(x): return "habitant" in x.texte), "%d %s" % [v.habitants(), remplies4()])
	grossir(1000)
	garnir()
	check("les trois obligations remplies ; la crise vient avec la recherche, et il manque deux choix", remplies4() == OBLIGE4 and v.attend_passage().begins_with("2 des quatre conditions au choix"), "%s %s" % [remplies4(), v.attend_passage()])
	# Les choix, un par un.
	var bourgs := []
	for i in 200:
		if bourgs.size() < 3:
			var q: Vector2 = v.caler(c.monde.site + Vector2.from_angle(i * 0.7) * (75.0 + i * 0.7))
			apprendre(["3C1"])
			riche(5000)
			if v.refus("bourg", q) == "":
				var b: Dictionary = v.fonder("bourg", q)
				v.routes.desservir(b)
				v.batir(b, 1, 10000.0)
				bourgs.append(b)
	for b in bourgs:
		b.habitants = 100.0
	var sans := "Villages" in remplies4()
	apprendre(["3C2"])
	var avec := "Villages" in remplies4()
	bourgs[2].habitants = 99.0
	check("trois villages pleins, avec les domaines autonomes", bourgs.size() == 3 and not sans and avec and not "Villages" in remplies4() and "(2)" in v.conditions()[4].texte, "%d %s" % [bourgs.size(), v.conditions()[4].texte])
	bourgs[2].habitants = 100.0
	var seul: bool = v.pret_a_passer()
	apprendre(["3B2"])
	check("les lois : le savoir suffit, et deux choix suffisent", "Lois" in remplies4() and not seul and v.pret_a_passer(), v.attend_passage())
	v.acquis.erase("3C2")
	apprendre(["3C3"])
	sans = "Cultes" in remplies4()
	poser("temple", c.monde.site, 24.0)
	garnir()
	check("les cultes : le savoir et un temple en service", not sans and "Cultes" in remplies4() and v.pret_a_passer())
	v.acquis.erase("3C3")
	sans = "Caravane" in remplies4()
	v.cite.atteler(ma, "korra")
	check("une caravane : il en faut une avant de lancer", not sans and "Caravane" in remplies4() and v.pret_a_passer(), v.attend_passage())
	# La recherche.
	apprendre(["3C3"])
	c.gens.stock.pierre = 799
	check("il faut 800 de pierre", v.empeche(t, Age2.PASSAGE) == "Il manque 1 pierre.", v.empeche(t, Age2.PASSAGE))
	var tirees := {}
	for i in 60:
		cr.commencer()
		tirees[cr.genre] = tirees.get(cr.genre, 0) + 1
	cr.genre = ""
	check("la crise est tirée au sort : les trois viennent", tirees.size() == 3 and tirees.values().all(func(n): return n >= 8), str(tirees))
	k.repaire.detruit = true
	check("le repaire détruit, les pillards ne viennent plus : deux crises possibles", cr.possibles() == ["recolte", "commerce"] and cr.preparatifs().map(func(x): return x[0]) == ["recolte", "commerce"], str(cr.possibles()))
	k.repaire.detruit = false
	# Ce qu'il vaut mieux avoir : dit juste.
	garnir()
	var pain: int = cr.pain_prevu()
	c.gens.stock.nourriture = 1200 + pain
	c.gens.stock["or"] = 500
	var prets: Array = cr.preparatifs().map(func(x): return x[2])
	c.gens.stock.nourriture -= 1
	c.gens.stock["or"] = 499
	check("prévoir : la nourriture en plus du prix, 500 pièces pour 1 000 habitants, 15 combattants", prets == [true, true, false] and cr.preparatifs().map(func(x): return x[2]) == [false, false, false] and "500 pièces" in cr.preparatifs()[1][1] and "15 combattants" in cr.preparatifs()[2][1], str(cr.preparatifs()))
	var bouches: int = v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).reduce(func(n, b): return n + int(b.membres), 0)
	check("le pain prévu : deux jours de repas des familles, moins la moitié de leurs récoltes", pain == bouches * 5, "%d pour %d" % [pain, bouches])
	garnir()
	dits = []
	check("elle se lance et se paie", v.lancer(t, Age2.PASSAGE) and c.gens.stock.nourriture == 9000 - 1200 and c.gens.stock.pierre == 9000 - 800, str(c.gens.stock))
	check("une crise commence aussitôt", cr.en_cours() and dit("crise").size() == 1 and dit("crise")[0].genre == cr.genre)
	check("une seule recherche à la fois", v.empeche(t, Age2.PASSAGE) == "Recherche en cours")
	v.annuler(t, 0)
	check("annulée en pleine crise : payée en retour, et la crise continue", c.gens.stock.nourriture == 9000 and c.gens.stock.pierre == 9000 and cr.en_cours() and v.empeche(t, Age2.PASSAGE) == "Attendez la fin de la crise", v.empeche(t, Age2.PASSAGE))
	cr._finir(true)
	check("tenue sans recherche : elle ne sert à rien, on la relance avec une autre crise", not cr.tenue and v.lancer(t, Age2.PASSAGE) and cr.en_cours())
	# Aller au bout.
	cr.commencer("commerce")
	garnir(30000)
	var duree: float = v.duree(Age2.PASSAGE)
	check("cinq jours, 25 % de moins avec l'écriture", pres(duree, 5.0 * JOUR) and _avec("3B1", func(): return pres(v.duree(Age2.PASSAGE), 5.0 * JOUR * 0.75)), str(duree))
	c.avancer(JOUR * 2.0 + 3.0)
	check("la crise passée, la recherche a avancé de deux jours", cr.tenue and pres(v.avance(Age2.PASSAGE), 0.4, 0.02) and "Crise" in remplies4(), "%.3f %s" % [v.avance(Age2.PASSAGE), remplies4()])
	check("elle attend la caravane, qui n'a pas circulé : deux choix restent, elle continue", "Lois" in remplies4() and "Cultes" in remplies4() and v.attend(t) == "", v.attend(t))
	c.gens.stock.nourriture = 0
	garnir(30000)
	v.acquis.erase("3B2")
	var a: float = v.avance(Age2.PASSAGE)
	for q in v.finis("temple"):
		q.route = false
	c.avancer(5.0)
	check("les conditions ne tiennent plus : elle attend", v.avance(Age2.PASSAGE) == a and v.attend(t).begins_with("2 des quatre conditions"), v.attend(t))
	for q in v.finis("temple"):
		q.route = true
	apprendre(["3B2"])
	for b in v.batiments.values():   # presque tous partis : la recherche continue
		if Age3.LOGIS.has(b.type):
			b.membres = 1.0
		if b.type == "bourg":
			b.habitants = 0.0
	z._compter()
	v.cite.avancer(0.1)
	var peu: int = v.habitants()
	attendre(func(): return v.age == 4, JOUR * 4.0, 5.0)
	check("au bout des cinq jours, à quelques personnes : l'Âge IV", v.age == 4 and peu < 60 and not v.en_recherche(Age2.PASSAGE), "%d %.2f %s %d" % [v.age, v.avance(Age2.PASSAGE), v.attend(t), peu])
	c._parti = true


## Ce que vaut f quand cette évolution est connue, sans la garder.
func _avec(code: String, f: Callable) -> Variant:
	v.acquis[code] = true
	var x: Variant = f.call()
	v.acquis.erase(code)
	return x


# --- Mauvaise récolte ------------------------------------------------------------------------------------------

func _recolte() -> void:
	preparer(2, 4)
	choisir4()
	var champ := poser("parcelles", c.monde.fertiles[0].pos)
	var bon: float = v.recolte(champ)
	champ.phase = "mure"
	champ.grain = bon
	garnir()
	# Hors crise, la réserve ne nourrit pas les familles.
	z.vivres = 0.0
	var l: Array = v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type) and b.habitant > 0)   # les autres attendent quelqu'un
	for b in l:
		b.jeune = JOUR * 0.9
	c.avancer(JOUR * 0.5)
	check("sans crise, votre réserve reste à vous : le marché vide, elles jeûnent", c.gens.stock.nourriture >= 9000 and cr.moisson() == 1.0 and cr.affames() > 0.5, "%d %.2f" % [c.gens.stock.nourriture, cr.affames()])
	for b in l:
		b.nourri = 0.0
	champ.phase = "mure"
	champ.grain = bon
	check("elle se lance", lancer_avec("recolte") and cr.genre == "recolte")
	for b in l:
		b.nourri = 0.0
		b.jeune = JOUR * 0.5
	champ.phase = "mure"
	champ.grain = bon
	cr.commencer("recolte")
	check("les champs donnent moitié moins, même déjà mûrs", pres(v.recolte(champ), bon * 0.5) and champ.grain == floorf(bon * 0.5), "%.1f %.1f %.1f" % [bon, v.recolte(champ), champ.grain])
	check("la réserve s'ouvre d'abord à ceux qui ont déjà faim", cr.affames() == 0.0 and l.all(func(b): return b.nourri == 1.0) and c.gens.stock.nourriture < 9000, str(c.gens.stock.nourriture))
	# Elle nourrit la ville quand le marché est vide.
	z.vivres = 0.0
	c.gens.stock.nourriture = 9000
	for b in l:
		b.jeune = JOUR * 0.5
	c.avancer(JOUR)
	var faut: float = l.reduce(func(n, b): return n + b.membres * (1.5 - b.jeune / JOUR), 0.0) * Age3.REPAS
	var pris: int = 9000 - c.gens.stock.nourriture
	check("chaque repas est pris à la réserve, moins ce que les fermes récoltent", faut > 4000.0 and pris > faut * 0.9 and pris < faut * 1.02, "%d pour %.0f" % [pris, faut])
	check("et personne n'a faim", cr.affames() == 0.0 and cr.manque == 0.0)
	z.vivres = 1e6
	var s: int = c.gens.stock.nourriture
	c.avancer(JOUR * 0.25)
	check("le marché plein, la réserve ne bouge pas", c.gens.stock.nourriture >= s, "%d %d" % [s, c.gens.stock.nourriture])
	# La faim : ce que la cité supporte.
	for b in l:
		b.nourri = 1.0
	grossir(1000)
	l[0].membres = 120.0
	l[0].nourri = 0.0
	cr.avancer(10.0)
	check("quelques familles affamées : la cité tient", cr.affames() > 0.05 and cr.affames() <= Age4.FAMINE and cr.manque == 0.0, "%.3f %.1f" % [cr.affames(), cr.manque])
	l[1].nourri = 0.0
	cr.avancer(10.0)
	check("plus de 15 % : le compte commence", cr.affames() > Age4.FAMINE and pres(cr.manque, 10.0), "%.3f %.1f" % [cr.affames(), cr.manque])
	l[0].nourri = 1.0
	l[1].nourri = 1.0
	cr.avancer(4.0)
	check("nourries, il s'efface", pres(cr.manque, 6.0), str(cr.manque))
	# Tenue.
	dits = []
	z.vivres = 1e6
	var t0 := attendre(func(): return not cr.en_cours(), JOUR * 2.0)
	check("deux jours en tout, et la crise est tenue", dit("crise_finie") == [{"genre": "recolte", "tenue": true}] and cr.tenue and pres(t0, JOUR * 0.75 - 24.0, 2.0), "%.1f %s" % [t0, dit("crise_finie")])
	check("la recherche continue, les champs redonnent tout", v.en_recherche(Age2.PASSAGE) and pres(v.recolte(champ), bon))
	# Perdue.
	v.annuler(t, 0)
	check("annulée après coup : cette crise ne compte plus", not cr.tenue)
	check("relancée", lancer_avec("recolte"), v.empeche(t, Age2.PASSAGE))
	c.gens.stock.nourriture = 0
	c.gens.stock.pierre = 0
	z.vivres = 0.0
	for b in l:
		b.nourri = 0.0
	dits = []
	t0 = attendre(func(): return not cr.en_cours(), JOUR * 2.0)
	check("rien à manger : perdue au bout d'une demi-journée", dit("crise_finie") == [{"genre": "recolte", "tenue": false}] and pres(t0, JOUR * 0.5, 12.0), "%.1f %s" % [t0, dit("crise_finie")])
	check("la recherche s'arrête et son prix est rendu", not v.en_recherche(Age2.PASSAGE) and c.gens.stock.nourriture >= 1200 and c.gens.stock.pierre == 800 and not cr.tenue, str(c.gens.stock))
	check("personne n'est parti, et le centre est debout", l.all(func(b): return b.habitant > 0) and v.en_service(t))
	garnir()
	grossir(1000)
	check("on peut la relancer tout de suite", v.lancer(t, Age2.PASSAGE) and cr.en_cours(), v.empeche(t, Age2.PASSAGE))
	c._parti = true


# --- Commerce coupé ---------------------------------------------------------------------------------------------

func _commerce() -> void:
	preparer(0, 5)
	choisir4()
	apprendre(["3B3", "3D3"])
	var civ := poser("civique", c.monde.site, 20.0)
	var ma: Dictionary = v.finis("marche")[0]
	garnir()
	c.gens.stock["or"] = 100
	c.avancer(JOUR * 0.1)
	check("avant : l'impôt rentre", v.cite.percoit() and pres(c.gens.stock["or"], 200, 4), str(c.gens.stock["or"]))
	v.cite.atteler(ma, "thalis")
	v.cite.atteler(ma, "korra")
	var loin: Dictionary = v.cite.caravanes[0]
	var pres_: Dictionary = v.cite.caravanes[1]
	check("la crise commence", lancer_avec("commerce") and cr.genre == "commerce")
	c.gens.stock["or"] = 1000
	var qui: int = v.habitants()
	c.avancer(JOUR * 0.5)
	check("plus d'impôt ; la caisse paie 0,25 pièce par habitant et par jour", not v.cite.percoit() and pres(1000 - c.gens.stock["or"], qui * 0.25 * 0.5, 2.0), "%d pour %d" % [1000 - c.gens.stock["or"], qui])
	check("le marché n'achète ni ne vend", v.cite.refuse(ma, "pierre", true) == "Commerce coupé : les marchands ne passent plus" and v.cite.refuse(ma, "pierre", false) != "" and not v.cite.echanger(ma, "pierre", true), v.cite.refuse(ma, "pierre", true))
	check("une seule cité reste joignable, la plus proche", loin.etat == "charge" and pres_.etat != "charge" and cr.joignable("korra") and not cr.joignable("ombrane"), "%s %s" % [loin.etat, pres_.etat])
	check("une caravane circule pendant la crise : c'est noté", cr.caravane)
	v.cite.allie = "thalis"
	check("ou l'alliée", cr.joignable("thalis") and not cr.joignable("korra"))
	v.cite.allie = ""
	c.gens.stock["or"] = 0
	c.avancer(JOUR * 0.2)
	var m: float = cr.manque
	check("caisse vide : le compte commence", pres(m, JOUR * 0.2, 2.0), str(m))
	c.gens.stock["or"] = 1000
	c.avancer(JOUR * 0.1)
	check("remplie, il s'efface", pres(cr.manque, m - JOUR * 0.1, 2.0), str(cr.manque))
	dits = []
	attendre(func(): return not cr.en_cours(), JOUR * 2.0)
	check("tenue, avec la caravane parmi les conditions", dit("crise_finie") == [{"genre": "commerce", "tenue": true}] and "Caravane" in remplies4(), str(remplies4()))
	cr.caravane = false
	check("une cité dont aucune caravane n'a circulé n'a pas cette condition", not "Caravane" in remplies4() and not v.cite.caravanes.is_empty())
	check("le commerce reprend", v.cite.percoit() and v.cite.refuse(ma, "pierre", true) == "" and civ.fini, v.cite.refuse(ma, "pierre", true))
	c.avancer(6.0)
	check("les marchands repartent vers toutes les cités", loin.etat != "charge", loin.etat)
	v.annuler(t, 0)
	cr.caravane = true
	lancer_avec("commerce")
	check("chaque crise repart de zéro", not cr.caravane and not cr.tenue and cr.manque == 0.0)
	c.gens.stock["or"] = 0
	c.gens.stock.pierre = 0
	c.gens.stock.nourriture = 0
	dits = []
	var t0 := attendre(func(): return not cr.en_cours(), JOUR * 2.0)
	check("sans argent : perdue au bout d'une demi-journée, prix rendu", dit("crise_finie") == [{"genre": "commerce", "tenue": false}] and pres(t0, JOUR * 0.5, 2.0) and not v.en_recherche(Age2.PASSAGE) and c.gens.stock.pierre == 800 and c.gens.stock.nourriture >= 1200, "%.1f %s" % [t0, c.gens.stock])
	c._parti = true


# --- Grand raid ---------------------------------------------------------------------------------------------------

func _raid() -> void:
	preparer(0, 3)
	choisir4()
	var devant := poser("grenier", c.monde.site.move_toward(k.repaire.devant(), 45.0))   # un dépôt sur leur chemin
	k.dans = 2.0
	check("la crise commence", lancer_avec("pillards") and cr.genre == "pillards")
	dits = []
	c.avancer(JOUR * 0.25 - 2.0)
	check("un quart de jour pour se préparer ; aucun raid ordinaire ne vient", not k.en_cours() and dit("raid").is_empty() and k.dans == 2.0, "%s %.1f" % [dit("raid"), k.dans])
	c.avancer(3.0)
	check("puis trente pillards", k.en_cours() and k.pillards.filter(func(x): return not x.garde).size() == 30 and dit("raid").size() == 1 and dit("raid")[0].grand and dit("raid")[0].nb == 30, str(dit("raid")))
	c.gens.arreter(g)
	check("ils vont droit au centre, sans s'arrêter au grenier qui est devant", devant.pos.distance_to(k.repaire.devant()) < t.pos.distance_to(k.repaire.devant()) - 25.0 and k.pillards.all(func(x): return x.garde or k._depot(x) == t) and "Vient abattre le centre administratif" in k.pillards.filter(func(x): return not x.garde).map(func(x): return k.activite(x)))
	var plein: float = k.mur_plein(t)
	check("le centre a 3 000 points de vie", plein == Age4.CENTRE_VIE * 2.0 and not t.has("pv"), str(plein))
	var t0 := attendre(func(): return t.has("pv"), JOUR * 3.0, 1.0)
	check("ils l'atteignent et le frappent", t.has("pv") and t.pv < plein and "Abat le centre administratif" in k.pillards.map(func(x): return k.activite(x)), "%.0f s" % t0)
	var avant: Dictionary = c.gens.stock.duplicate()
	attendre(func(): return cr.tombe, JOUR * 2.0, 1.0)
	check("sans défense, il tombe", cr.tombe and t.pv == 0.0, "%s %s" % [cr.tombe, t.get("pv", -1.0)])
	c.gens.stock.pierre = 100
	t0 = attendre(func(): return not cr.en_cours(), JOUR * 3.0, 1.0)
	check("ils se servent, repartent, et la crise est perdue", dit("crise_finie") == [{"genre": "pillards", "tenue": false}] and not k.en_cours() and dit("raid_fini")[0].grand, "%.0f s %s" % [t0, dit("crise_finie")])
	var perdu: Dictionary = dit("raid_fini")[0].perdu
	check("ils ont emporté une partie des réserves", not perdu.is_empty() and perdu.values().all(func(n): return n > 0 and n < 9000), "%s %s" % [perdu, avant])
	check("le prix est rendu, le centre est remis debout", not v.en_recherche(Age2.PASSAGE) and c.gens.stock.pierre >= 800 and not t.has("pv") and v.en_service(t) and v.age == 3, str(c.gens.stock))
	k.dans = 1.0
	c.avancer(3.0)
	check("les raids ordinaires reprennent", k.en_cours() and k.pillards.filter(func(x): return not x.garde).size() < 30 and dit("raid").size() == 2 and not dit("raid")[1].grand, str(dit("raid")))
	c._parti = true
	var vus := [Corps.matiere_gens(), Corps.matiere_pillards()].map(func(m): return (m.next_pass as StandardMaterial3D).albedo_color)
	check("à travers les toits, les habitants se voient en ocre et les pillards en bleu", vus[0].r > vus[0].b and vus[1].b > vus[1].r, str(vus))


func _defense() -> void:
	preparer(0, 3)
	choisir4()
	# Un raid ordinaire est déjà là.
	k._arriver(c.monde.point_libre(c.monde.site + Vector2(-120, 60)), 3)
	check("la crise commence pendant un raid ordinaire", lancer_avec("pillards") and k.en_cours())
	dits = []
	chasser()
	c.avancer(JOUR * 0.25 - 4.0)
	check("lui seul fini, la crise dure toujours", cr.en_cours() and not k.en_cours() and dit("crise_finie").is_empty())
	# Ce que l'on conseille : quinze combattants.
	for i in Age4.COMBATTANTS:
		var p = c.gens.accueillir(t, "frondeur" if i % 3 == 0 else "leger")
		p.pos = c.monde.point_libre(c.monde.site + Vector2(i % 5 * 1.5 - 3.0, 13.0 + i % 3))
		c.gens.arreter([p])
	check("prêts, d'après la liste", cr.preparatifs()[2][2], str(cr.preparatifs()[2]))
	c.avancer(5.0)
	check("les trente arrivent", k.pillards.filter(func(x): return not x.garde).size() == 30)
	t["pv"] = 2000.0   # comme si l'un d'eux l'avait atteint
	var t0 := attendre(func(): return not cr.en_cours(), JOUR * 3.0)
	var reste: int = g.filter(func(p): return p.arme != "" and p.etat != "mort").size()
	check("quinze combattants les repoussent : crise tenue", dit("crise_finie") == [{"genre": "pillards", "tenue": true}] and not cr.tombe, "%.0f s, %d debout, %s" % [t0, reste, dit("crise_finie")])
	check("la recherche continue, le centre se répare", v.en_recherche(Age2.PASSAGE) and cr.tenue and not t.has("pv"))
	# Impossible d'arriver : ils réessaient, la crise ne se perd ni ne se gagne toute seule.
	c._parti = true


# --- Ce qui change et ce qui reste ----------------------------------------------------------------------------------

func _passer() -> void:
	preparer(1, 4)
	choisir4()
	var forge: Dictionary = v.finis("metallurgie")[0]
	g[6].arme = "defenseur"
	g[7].charge = 7
	g[7].porte = "arbre"
	garnir()
	var savait: Array = v.acquis.keys()
	var places: Array = v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait])
	var qui: Array = g.map(func(p): return [p.nom, p.pos, p.femme, p.habitant, p.poste])
	var stock: Dictionary = c.gens.stock.duplicate()
	var avant := [v.logements(), v.habitants(), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.plafond(), z.part, v.territoire(), v.population_max()]
	var types: Array = v.types()
	v._passer()
	check("l'Âge IV : une ville", v.age == 4 and v.lieu() == "ville" and [v.du_lieu(), v.le_lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()] == ["de la ville", "la ville", "le bâtiment administratif", "du bâtiment administratif", "au bâtiment administratif"], str([v.du_lieu(), v.le_lieu(), v.maison(), v.de_la_maison(), v.a_la_maison()]))
	check("les mêmes bâtiments, aux mêmes places, et les mêmes réserves", v.batiments.values().map(func(b): return [b.n, b.type, b.pos, b.fait]) == places and c.gens.stock == stock)
	check("les évolutions connues le restent, aucune n'est donnée", v.acquis.keys() == savait)
	check("un nouveau nom pour le centre ; les autres gardent le leur", v.infos(t).nom == "Bâtiment administratif" and [v.infos(forge).nom, v.forme("grenier").nom, v.forme("marche").nom, v.forme("palissade").nom] == ["Forge", "Grenier", "Marché", "Rempart"])
	check("logements, habitants, travail, routes, réserve, part et territoire ne changent pas", [v.logements(), v.habitants(), v.cadence("arbre"), v.routes.mailles.size(), v.degats(), v.plafond(), z.part, v.territoire(), v.population_max()] == avant, str(avant))
	check("on bâtit les mêmes bâtiments, plus les cinq de la ville et les deux de l'armée", types.all(func(x): return x in v.types()) and v.types().size() == types.size() + 7 and Age4.MENU[0][1].all(func(x): return x in v.types() and not x in types), str(v.types()))
	check("chacun a un descendant, au même endroit, dans la même maison, avec le même travail", range(g.size()).all(func(i): return g[i].ancetre == qui[i][0] and g[i].nom != qui[i][0] and g[i].pos == qui[i][1] and g[i].habitant == qui[i][3] and g[i].poste == qui[i][4]))
	check("des prénoms du Moyen Âge, tous différents", g.all(func(p): return Age4.RACINES.any(func(r): return p.nom.begins_with(r))) and range(g.size()).all(func(i): return range(i).all(func(j): return g[i].nom != g[j].nom)), noms(g))
	check("même charge, même arme", g[7].charge == 7 and g[6].arme == "defenseur")
	check("l'Âge V a ses conditions, et la recherche se refuse", v.conditions().size() == 7 and v.empeche(t, Age2.PASSAGE).begins_with("Il manque : "), v.empeche(t, Age2.PASSAGE))
	check("les évolutions de l'Âge III qui manquent se cherchent encore", v.empeche(t, "3D1") == "" and v.lancer(t, "3D1"), v.empeche(t, "3D1"))
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	garnir()
	check("la ville accueille encore", v.lancer(t, "personne"), v.empeche(t, "personne"))
	attendre(func(): return dit("arrivee").size() > 0, 200.0)
	check("avec un prénom de l'Âge IV, sans ancêtre", g[-1].ancetre == "" and Age4.RACINES.any(func(r): return g[-1].nom.begins_with(r)), g[-1].nom)
	check("aucune crise à l'Âge IV", not cr.en_cours())
	k.dans = 1.0
	c.avancer(3.0)
	check("les raids ordinaires continuent", k.en_cours() and not dit("raid")[-1].grand)
	c._parti = true


# --- Rue par rue ------------------------------------------------------------------------------------------------------

## On voit cette maison refaite, et non sa charpente ; il y en a deux modèles.
func _fini4(b: Dictionary) -> bool:
	var ou: String = modele(b).resource_path
	return "age_04/AGE04_" + str(b.type).to_upper() in ou and not "_OS." in ou


## Les rues d'une zone, d'un bout à l'autre des travaux.
func rues_de(type: String) -> Array:
	return v.rues.reste.get(type, [])


func _rues() -> void:
	apprendre(["3A1", "3A2", "3A4"])
	poser("grenier", c.monde.site, 20.0)
	poser("marche", c.monde.site, 20.0)
	peuple(28)
	var q := zone("agricole", 12, 60)
	var u := axe
	var fermes: Array = loger(g.slice(0, 12), "agricole", q)
	var q2 := zone("residentielle", 4)
	var logis: Array = loger(g.slice(12, 16), "residentielle", q2)
	check("douze fermes et quatre maisons", fermes.all(func(b): return b.get("fini", false)) and logis.all(func(b): return b.get("fini", false)))
	garnir()
	var dedans: Dictionary = {}
	var dehors := {}
	for i in 60:   # une place hors de toute zone
		var p := endroit("maison", c.monde.site + Vector2.from_angle(i * 0.9) * (30.0 + i * 2.0))
		if dehors.is_empty() and z.en(p) == "":
			garnir()
			dehors = v.fonder("maison", p)
			if not dehors.is_empty():
				v.routes.desservir(dehors)
				v.batir(dehors, 1, 10000.0)
	for m in z.libres("residentielle"):
		if dedans.is_empty():
			garnir()
			dedans = v.fonder("maison", endroit("maison", m.pos))
			if not dedans.is_empty():
				v.routes.desservir(dedans)
				v.batir(dedans, 1, 10000.0)
	check("une maison posée à la main dans la zone, une dehors", not dedans.is_empty() and z.en(dedans.pos) == "residentielle" and z.en(dehors.pos) == "", "%s %s" % [z.en(dedans.get("pos", Vector2.ZERO)), z.en(dehors.pos)])
	garnir()
	var chez: Array = g.map(func(p): return [p.habitant, p.poste])
	var vieux := modele(fermes[0])
	v._passer()
	await laisser_passer()
	c.hud.nouvel_age.fermer()
	c.pause = true
	var r = v.rues
	var ferme_rues: Array = rues_de("agricole").duplicate(true)
	var toutes: Array = (ferme_rues + rues_de("residentielle")).reduce(func(l, x): return l + x, [])
	var attendues: Array = v.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type)).map(func(b): return b.n) + [dedans.n]
	attendues.sort()
	var triees := toutes.duplicate()
	triees.sort()
	check("chaque maison des zones est dans une rue, une seule fois ; la maison isolée, dans aucune", triees == attendues and not dehors.n in toutes, "%s\n%s" % [triees, attendues])
	check("huit maisons au plus par rue", ferme_rues.size() >= 2 and (ferme_rues + rues_de("residentielle")).all(func(x): return x.size() >= 1 and x.size() <= 8), str(ferme_rues.map(func(x): return x.size())))
	check("le compte des rues", r.total == ferme_rues.size() + rues_de("residentielle").size() and r.faites == 0 and r.en_cours())
	var loin: Array = ferme_rues.map(func(x): return x.map(func(n): return (v.batiments[n].pos - c.monde.site).dot(u)).min())
	check("du monument vers le bord", range(1, loin.size()).all(func(i): return loin[i] >= loin[i - 1]), str(loin))
	# La première rue.
	c.gens.stock.pierre = 1000
	var prix: int = 5 * (ferme_rues[0].size() + rues_de("residentielle")[0].size())
	c.avancer(0.5)
	check("chaque zone paie sa première rue : 5 pierres par maison", c.gens.stock.pierre == 1000 - prix, "%d pour %d" % [1000 - c.gens.stock.pierre, prix])
	check("ses maisons sont en travaux, l'une après l'autre", r.chantiers().size() == ferme_rues[0].size() + rues_de("residentielle")[0].size())
	var pas: float = r.pas.agricole
	check("quatre jours pour toute la zone", pres(pas * ferme_rues.size(), 4.0 * JOUR) and pres(r.pas.residentielle * rues_de("residentielle").size(), 4.0 * JOUR), str(r.pas))
	var vues := [{}, {}]
	for _i in int(pas * 0.98 / 2.0):
		c.avancer(2.0)
		for j in 2:
			var b: Dictionary = v.batiments[ferme_rues[0][[0, -1][j]]]
			vues[j][r.etape(b)] = true
			c.dessin._edifier(b)
			if r.etape(b) == 1 and j == 0:
				vues[0]["os"] = modele(b)
	check("la première passe par la charpente, puis est refaite ; la dernière aussi, plus tard", vues[0].has(1) and vues[0].has(2) and vues[1].has(0) and vues[1].has(1), str(vues.map(func(x): return x.keys().filter(func(y): return y is int))))
	check("on voit la charpente", vues[0].has("os") and "AGE04_FERMETTE" in vues[0].os.resource_path and "_OS." in vues[0].os.resource_path, str(vues[0].get("os")))
	dits = []
	c.gens.stock.pierre = 0
	c.avancer(pas * 0.04)
	check("la rue finie : ses maisons ont leur nouveau modèle", dit("rue_refaite").any(func(d): return d.type == "agricole") and ferme_rues[0].all(func(n): return v.batiments[n].get("refait", false) and _fini4(v.batiments[n])) and not "age_04" in vieux.resource_path, str(ferme_rues[0].map(func(n): return modele(v.batiments[n]).resource_path)))
	# Sans pierre.
	var suivante: Array = ferme_rues[1]
	check("sans pierre, la rue suivante attend", r.manque() == 5 * suivante.size(), "%d pour %d maisons" % [r.manque(), suivante.size()])
	c.avancer(JOUR * 0.5)
	check("et reste comme elle est", suivante.all(func(n): return not v.batiments[n].get("refait", false) and r.etape(v.batiments[n]) == 0) and not suivante[0] in r.chantiers())
	v.retirer(v.batiments[suivante[-1]])   # démolie avant son tour
	check("une maison démolie ne se paie pas", r.manque() == 5 * (suivante.size() - 1), str(r.manque()))
	c.gens.stock.pierre = r.manque()
	c.avancer(1.0)
	check("la pierre trouvée, les travaux reprennent", c.gens.stock.pierre == 0 and suivante[0] in r.chantiers(), str(c.gens.stock.pierre))
	# S'arrêter, reprendre.
	r.pause = true
	var ici: Dictionary = r.ecrire()
	c.avancer(JOUR)
	check("en pause, rien n'avance et rien ne se perd", r.ecrire() == ici)
	r.pause = false
	garnir()
	dits = []
	attendre(func(): return not r.en_cours(), JOUR * 5.0, 1.0)
	check("toute la ville est refaite", not r.en_cours() and r.faites == r.total and dit("rue_refaite")[-1].reste == 0 and toutes.filter(func(x): return v.batiments.has(x)).all(func(x): return v.batiments[x].refait), "%d sur %d" % [r.faites, r.total])
	check("la maison isolée garde l'aspect d'avant", not dehors.get("refait", false) and not "age_04" in modele(dehors).resource_path and _fini4(dedans))
	check("les habitants sont restés chez eux, au même travail", range(g.size()).filter(func(i): return i < chez.size() and v.batiments.has(chez[i][0]) and chez[i][0] > 0).all(func(i): return g[i].habitant == chez[i][0]))
	# Ce que l'on bâtit ensuite.
	var neuve := poser("maison", c.monde.site + Vector2(60, -60))
	await images(2)
	check("une maison neuve est déjà du Moyen Âge", neuve.get("refait", false) and _fini4(neuve))
	c._parti = true


# --- L'écran ----------------------------------------------------------------------------------------------------------------

func _ecran() -> void:
	preparer(2, 3)
	choisir4()
	c.gens.stock["or"] = 100
	await touche(KEY_H)
	await images(6)
	var bulle: String = case_de(Age2.PASSAGE).tooltip_text.replace("\u00a0", " ")
	check("la case du passage : le prix, la durée, la crise et ce qu'il faut prévoir", case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge IV") and ["Passer à l'Âge IV · Moyen Âge", "la ville se refait rue par rue", "1 200 nourriture, 800 pierre · 7 min 30", "Une crise commence aussitôt", "✓ Mauvaise récolte", "· Commerce coupé : 500 pièces", "· Grand raid : 15 combattants"].all(func(x): return x in bulle), bulle)
	var ecrits: Array = c.hud.ordres.cases.filter(func(x): return x.code == Age2.PASSAGE)[0].bas.get_children().filter(func(l): return l is Label).map(func(l): return l.text.replace("\u00a0", " "))
	check("son prix s'écrit avec une espace", ecrits == ["1 200", "800"], str(ecrits))
	await touche(KEY_T)
	await images(3)
	var arbre_: String = textes(c.hud.arbre)
	check("l'arbre dit les huit conditions et la crise", c.hud.arbre.visible and "Vers l'Âge IV · Moyen Âge" in arbre_ and v.conditions().all(func(x): return str(x.texte).replace("\u00a0", " ") in arbre_) and arbre_.count("Au choix : ") == 4 and "La crise est tirée au sort" in arbre_ and "Grand raid : 15 combattants" in arbre_, arbre_.left(900))
	await touche(KEY_ESCAPE)
	c.gestion.ouvrir("passage")
	await images(3)
	check("la phrase et la fiche de Gestion disent trois conditions, comme les règles", v.conditions().filter(func(x): return not x.choix and not x.get("encours", false)).size() == 3 and v.demande().begins_with("Les trois premières") and str(c.gestion.ch.fiches.passage[6]).begins_with("Trois conditions, "), "%s / %s" % [v.demande(), c.gestion.ch.fiches.passage[6]])
	var dit_: Array = c.gestion._passage()[3].l.map(func(x): return [x.nom, x.val])
	check("Gestion : huit conditions, la crise à prévoir", dit_.map(func(x): return x[0]) == OBLIGE4 + ["Crise"] + CHOIX4 + ["Mauvaise récolte", "Commerce coupé", "Grand raid"] and dit_.slice(8).map(func(x): return x[1]) == ["prêt", "à prévoir", "à prévoir"] and c.gestion.ch.passage_sur() == 6 and c.gestion.ch.passage() == 5, "%d sur %d %s" % [c.gestion.ch.passage(), c.gestion.ch.passage_sur(), dit_])
	c.gestion.fermer()
	await images(2)
	# La crise à l'écran.
	var bandeau = c.hud._bandeau
	check("rien sous la pastille avant", not bandeau.visible)
	var phrases := {}
	for quoi in Age4.CRISES:
		lancer_avec(quoi)
		await images(3)
		phrases[quoi] = [bandeau.visible, bandeau._titre.text, bandeau._texte.text.replace("\u00a0", " "), c.hud._message_texte.text]
		v.annuler(t, 0)
	check("le bandeau dit la crise, le temps qui reste et ce qui baisse", phrases.recolte[0] and phrases.recolte[1].begins_with("Mauvaise récolte : encore 4 min") and "La réserve nourrit la ville" in phrases.recolte[2] and phrases.commerce[1].begins_with("Commerce coupé : encore 4 min") and "250 par jour" in phrases.commerce[2] and phrases.pillards[1].begins_with("Grand raid dans 30 s") and "30 pillards viendront abattre le centre administratif" in phrases.pillards[2], str(phrases))
	check("un message l'explique", Age4.CRISES.keys().all(func(x): return phrases[x][3].begins_with(Age4.CRISES[x].nom) and Age4.CRISES[x].faire in phrases[x][3]))
	check("le message ne couvre pas le bandeau", c.hud._message.get_global_rect().position.y >= bandeau.get_global_rect().end.y - 1.0, "%s %s" % [c.hud._message.get_global_rect(), bandeau.get_global_rect()])
	cr.commencer("commerce")
	c.gens.stock["or"] = 0
	c.avancer(8.0)
	await images(3)
	check("quand la cité souffre : combien de temps elle tient", "La caisse est vide : la cité tient encore" in bandeau._texte.text, bandeau._texte.text)
	cr.genre = ""
	k._arriver(c.monde.point_libre(c.monde.site + Vector2(-120, 60)), 30, true)
	cr.genre = "pillards"
	cr.reste = 0.0
	t["pv"] = k.mur_plein(t) * 0.4
	await images(3)
	check("pendant le raid : combien il en reste, et ce que tient le centre", bandeau._titre.text == "Grand raid : encore 30 pillards" and bandeau._texte.text == "Le centre administratif : 40 % tient encore.", bandeau._titre.text + bandeau._texte.text)
	check("une alerte le dit", "Grand raid ! 30 pillards arrivent" in c.hud._message_texte.text and "abattre le centre administratif" in c.hud._message_texte.text, c.hud._message_texte.text)
	for x in k.pillards:
		if not x.garde:
			x.etat = "part"
	await images(3)
	check("repoussés, ils s'enfuient", bandeau._titre.text == "Grand raid : ils s'enfuient" and bandeau._texte.text.ends_with("40 % tient encore."), bandeau._titre.text)
	cr.tombe = true
	await images(3)
	check("le centre tombé, ils repartent", bandeau._titre.text == "Grand raid : ils repartent" and bandeau._texte.text == "Le centre administratif est tombé.", bandeau._titre.text + bandeau._texte.text)
	cr.tombe = false
	k.pillards = k.pillards.filter(func(x): return x.garde)
	k.bilan = {}
	t.erase("pv")
	cr.genre = ""
	for tenue in [true, false]:
		cr.commencer("recolte")
		cr._finir(tenue)
		check("la fin se dit : " + ("tenue" if tenue else "perdue"), "Mauvaise récolte : la cité %s" % ("a tenu" if tenue else "n'a pas tenu") in c.hud._message_texte.text, c.hud._message_texte.text)
	# Le passage.
	lancer_avec("recolte")
	cr._finir(true)
	for e in t.file:
		e.t = v.duree(Age2.PASSAGE) - 2.0
	garnir()
	grossir(1010)
	c.gens.stock.pierre = 0   # les travaux attendront
	c.avancer(3.0)
	check("la case du passage parle maintenant de l'Âge V", v.age == 4 and "l'Âge V" in str(c.hud.ordres._aide(t, Age2.PASSAGE)) and not "crise" in str(c.hud.ordres._aide(t, Age2.PASSAGE)), str(c.hud.ordres._aide(t, Age2.PASSAGE)))
	c.pause = false
	c._fx.reduce = false
	await images(4)
	check("l'écran du passage couvre le jeu", c.passage != null and c.arrete() and v.age == 4)
	var dates := {}
	var debut := Time.get_ticks_msec()
	while c.passage != null and not dates.has("Vers " + Age2.DATES[4]) and Time.get_ticks_msec() - debut < 12000:
		for l in c.passage.find_children("*", "Label", true, false):
			if "av. J.-C." in l.text or "l'an " in l.text:
				dates[l.text] = true
		await process_frame
	var lues: Array = dates.keys().filter(func(x): return x != Age2.DATES[3] and x != Age2.DATES[4])
	check("la date court de 800 av. J.-C. à l'an 500, en changeant d'ère", lues.any(func(x): return "av. J.-C." in x and not x.begins_with("-")) and lues.any(func(x): return x.begins_with("l'an ")) and dates.keys().all(func(x): return not x.begins_with("-")), str(dates.keys()).left(300))
	await touche(KEY_ESCAPE)
	await laisser_passer()
	c._fx.reduce = true
	c.pause = true
	bandeau = c.hud._bandeau
	check("les couleurs et la musique sont celles de l'Âge IV", Kit.age == 4 and root.get_node("Musique").morceau.begins_with("age_04_"), root.get_node("Musique").morceau)
	check("le coin dit la ville", c.hud._camp_titre.text == "La ville" and c.hud._camp_age.text == "Âge IV · Moyen Âge", c.hud._camp_titre.text + c.hud._camp_age.text)
	var annonce := textes(c.hud.nouvel_age)
	check("une fenêtre dit ce qui a changé", c.hud.nouvel_age.visible and ["Âge IV · Moyen Âge", "l'an 500", "Le bâtiment administratif", "La ville se refait rue par rue", "en 4 jours", "5 pierres par maison", "%s descend %s" % [g[0].nom, Passage.de(g[0].ancetre)], "Rien n'est perdu"].all(func(x): return x in annonce), annonce)
	await touche(KEY_ESCAPE)
	await images(3)
	check("Échap la ferme", not c.hud.fenetre_ouverte())
	# Les travaux.
	c.avancer(1.0)
	await images(3)
	check("sans pierre, le bandeau dit combien il manque", bandeau.visible and bandeau._texte.text == "En attente : il manque %d pierres pour la rue suivante." % v.rues.manque() and v.rues.manque() >= 10, bandeau._texte.text)
	garnir()
	c.avancer(1.0)
	await images(3)
	check("le bandeau dit les rues", bandeau.visible and bandeau._titre.text == "La ville se refait : 0 rue sur %d" % v.rues.total and "matières de l'Âge IV" in bandeau._texte.text and bandeau._arret.visible, bandeau._titre.text + bandeau._texte.text)
	await clic(bandeau._arret.get_global_rect().get_center())
	await images(3)
	check("un vrai clic les arrête", v.rues.pause and bandeau._texte.text == "Travaux arrêtés." and bandeau._arret.tooltip_text == "Reprendre les travaux", bandeau._texte.text)
	await clic(bandeau._arret.get_global_rect().get_center())
	await images(3)
	check("un autre les reprend", not v.rues.pause)
	attendre(func(): return not v.rues.en_cours(), JOUR * 5.0, 1.0)
	await images(3)
	check("à la fin, le bandeau s'en va et un message le dit", not bandeau.visible and c.hud._message_texte.text == "Toute la ville est refaite.", c.hud._message_texte.text)
	# Le reste de l'écran.
	check("le bâtiment administratif a son modèle", modele(t) == c.dessin._maille(Age4.FORMES.tente.modele))
	for page in ["ouvrage", "logement", "nourriture", "bois", "pierre", "distance", "champs", "evolutions"]:
		if not c.gestion.ouverte():
			c.gestion.ouvrir(page)
		else:
			c.gestion.choisir(page)
		await images(2)
	var g_ := textes(c.gestion)
	check("Gestion s'ouvre page par page, aux mots de la ville", c.gestion.ouverte() and c.gestion.entete().nom == "La ville" and not " camp" in str(c.gestion.ch.F).replace("camp de pêche", "").replace("camp militaire", "") and c.gestion.groupes()[-1][1] == ["evolutions", "passage"], str(c.gestion.groupes()[-1]) + g_.left(300))
	c.gestion.voir_objet(0)
	await images(2)
	c.gestion.fermer()
	await images(2)
	await touche(KEY_H)
	await images(3)
	check("le bâtiment administratif : arrivées, recherches et passage", c.hud._titre.text == "Bâtiment administratif" and case_de(Age2.PASSAGE).text.begins_with("Passer à\nl'Âge V") and case_de("famille") != null and case_de("3D1") != null, c.hud._titre.text)
	c.commandes.choisir([g[7]])
	await images(3)
	check("la fiche dit de qui l'on descend", ("Descend " + Passage.de(g[7].ancetre)) in textes(c.hud._contenu))
	check("« Bâtir » propose les bâtiments de la cité", c.hud.ordres._batir.size() >= 9, str(c.hud.ordres._batir.size()))
	await touche(KEY_T)
	await images(3)
	var cartes: Array = c.hud.arbre.find_children("*", "PanelContainer", true, false).filter(func(p): return p.has_meta("nom")).map(func(p): return p.get_meta("nom"))
	var une_fois := {}
	for n in cartes:
		une_fois[n] = true
	check("l'arbre : l'Âge IV d'abord, puis les autres, chacun une fois", cartes.size() == une_fois.size() and cartes[0] == "Artisanat urbain" and Age4.EVOS.values().all(func(e): return une_fois.has(e[0])) and une_fois.has("Bâtiment administratif") and Age3.EVOS.values().all(func(e): return une_fois.has(e[0])) and Age2.EVOS.values().all(func(e): return une_fois.has(e[0])) and "Âge IV · Bâtiments" in textes(c.hud.arbre), "%d %d %s" % [cartes.size(), une_fois.size(), cartes.slice(0, 4)])
	await touche(KEY_ESCAPE)
	for f in ["aide", "pause"]:
		c.hud.get(f).ouvrir()
		await images(2)
		var mots := textes(c.hud.get(f))
		check("aux mots de la ville : " + f, ["grande tente", "le camp", "au camp", "du camp", "village", "maison communautaire", "centre administratif"].all(func(x): return not x in mots.replace("au camp de pêche", "").replace("le camp militaire", "")), mots)
		c.hud.get(f).fermer()
	c._parti = true


# --- Enregistrer ---------------------------------------------------------------------------------------------------------------------

func rouvrir() -> void:
	c.enregistrer()
	Kit.prendre(1)
	await ouvrir({"action": "reprendre"})
	_reprendre()


func _pareil4(a: Dictionary, b: Dictionary) -> bool:
	return a.keys().all(func(x): return b.has(x) and (pres(a[x], b[x], 0.2) if a[x] is float else a[x] == b[x]))


func _garder() -> void:
	preparer(2, 10)   # deux rues dans le quartier
	choisir4()
	c.enregistrer()
	var ecrit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	check("au format du jour", int(ecrit.version) == Fichier.VERSION and Fichier.AGES >= 4)
	# En pleine crise.
	for quoi in ["recolte", "commerce"]:
		lancer_avec(quoi)
		c.gens.stock.nourriture = 0
		c.gens.stock["or"] = 0
		z.vivres = 0.0
		for b in v.batiments.values():
			if Age3.LOGIS.has(b.type):
				b.nourri = 0.0
		c.avancer(40.0)
		var avant: Dictionary = cr.ecrire()
		var part: float = v.avance(Age2.PASSAGE)
		await rouvrir()
		check("reprise en pleine crise : " + quoi, cr.genre == quoi and avant.manque > 10.0 and _pareil4(avant, cr.ecrire()) and pres(v.avance(Age2.PASSAGE), part, 0.002) and part > 0.05, "%s\n%s" % [avant, cr.ecrire()])
		await images(3)
		check("et le bandeau est là : " + quoi, c.hud._bandeau.visible and c.hud._bandeau._titre.text.begins_with(Age4.CRISES[quoi].nom))
		garnir()
		grossir(1000)
		v.annuler(t, 0)
		cr.genre = ""
	# En plein raid.
	lancer_avec("pillards")
	c.avancer(JOUR * 0.1)
	await rouvrir()
	check("reprise pendant l'alerte", cr.genre == "pillards" and pres(cr.reste, JOUR * 0.15, 0.6) and not k.en_cours(), str(cr.reste))
	attendre(func(): return t.has("pv"), JOUR * 3.0, 1.0)
	c.avancer(2.0)
	var pv: float = t.pv
	var nb: int = k.pillards.filter(func(x): return not x.garde and x.etat == "siege").size()
	await rouvrir()
	check("reprise en plein siège", t.has("pv") and pres(t.pv, pv, 30.0) and k.en_cours() and k.bilan.get("grand", false) and k.pillards.filter(func(x): return not x.garde and x.etat == "siege").size() >= nb and nb > 0, "%.0f %.0f %d" % [pv, t.get("pv", -1.0), nb])
	chasser()
	attendre(func(): return not cr.en_cours(), 60.0)
	check("et la crise va à son terme", cr.tenue and v.en_recherche(Age2.PASSAGE) and not t.has("pv"))
	await rouvrir()
	check("une crise traversée le reste", cr.tenue and "Crise" in remplies4())
	garnir()
	grossir(1010)
	for e in t.file:
		e.t = v.duree(Age2.PASSAGE) - 1.0
	c.avancer(2.0)
	await laisser_passer()
	check("le passage enregistre la ville tout seul", v.age == 4 and Fichier.age(Fichier.lire()) == 4, str(v.age))
	c.hud.nouvel_age.fermer()
	# En pleins travaux.
	attendre(func(): return v.rues.faites >= 1, JOUR * 5.0, 1.0)
	c.avancer(20.0)
	v.rues.pause = true
	var avant := _tout_dire()
	avant.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	avant.maisons = _etat_zones().maisons
	avant.refaits = v.batiments.values().filter(func(b): return b.get("refait", false)).map(func(b): return b.n)
	avant.erase("betes")   # le gibier fait un pas pendant que l'écran s'ouvre
	var rues_: Dictionary = v.rues.ecrire()
	var chantiers: Array = v.rues.chantiers()
	await rouvrir()
	var apres := _tout_dire()
	apres.ancetres = g.map(func(p): return [p.nom, p.ancetre, p.femme])
	apres.maisons = _etat_zones().maisons
	apres.refaits = v.batiments.values().filter(func(b): return b.get("refait", false)).map(func(b): return b.n)
	for x in avant:
		check("ville reprise à l'identique : %s" % x, avant[x] == apres[x], "" if avant[x] == apres[x] else ("%s\n   /  %s" % [avant[x], apres[x]]).left(400))
	var r: Dictionary = v.rues.ecrire()
	check("les rues reprennent où elles en étaient, arrêtées", rues_.reste == r.reste and rues_.faites == r.faites and rues_.total == r.total and r.pause and rues_.t.keys() == r.t.keys() and rues_.t.keys().all(func(x): return pres(rues_.t[x], r.t[x], 0.2)) and v.rues.chantiers() == chantiers and not avant.refaits.is_empty() and rues_.t.values().any(func(x): return x > 10.0), "%s\n%s" % [rues_, r])
	check("les maisons refaites ont gardé leur nouvel aspect", avant.refaits.all(func(n): return _fini4(v.batiments[n])))
	check("aux couleurs et à la musique de l'Âge IV, sans rejouer le passage", Kit.age == 4 and c.passage == null and not c.hud.nouvel_age.visible and root.get_node("Musique").morceau.begins_with("age_04_") and c.hud._camp_titre.text == "La ville", root.get_node("Musique").morceau)
	v.rues.pause = false
	garnir()
	attendre(func(): return not v.rues.en_cours(), JOUR * 5.0, 1.0)
	check("et les travaux se finissent", not v.rues.en_cours() and v.rues.faites == v.rues.total)
	check("l'accueil sait que la partie est à l'Âge IV", Menu.age_en_cours() == 4 and Menu.reprise().texte.begins_with("la ville de l'Âge IV, jour "), Menu.reprise().get("texte", ""))
	# Une cité enregistrée avant ce passage (version 10).
	c.enregistrer()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Fichier.chemin))
	d["version"] = 10
	d.village.age = 3
	for cle in ["crise", "rues"]:
		d.village.erase(cle)
	for b in d.village.batiments:
		b.erase("refait")
	var f := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	await ouvrir({"action": "reprendre"})
	_reprendre()
	check("une cité d'avant se rouvre à l'Âge III, sans crise ni travaux", v.age == 3 and Kit.age == 3 and v.infos(t).nom == "Centre administratif" and not cr.en_cours() and not cr.tenue and not v.rues.en_cours() and not "Crise" in remplies4())
	garnir()
	grossir(1000)
	check("et peut passer à l'Âge IV", v.lancer(t, Age2.PASSAGE) and cr.en_cours(), v.empeche(t, Age2.PASSAGE))
	c._parti = true


# --- L'écran d'accueil --------------------------------------------------------------------------------------------------------------------

func _accueil() -> void:
	v._passer()
	await laisser_passer()
	c.enregistrer()
	c._parti = true
	check("la partie est à l'Âge IV", Menu.age_en_cours() == 4)
	Kit.prendre(1)
	load("res://bench/accueil/accueil.gd").decor_actif = true   # d'habitude, les essais sans écran s'en passent
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 30000 and not (current_scene and current_scene.get("decor") != null):
		await process_frame
	await images(30)
	var a = current_scene
	check("le décor du Moyen Âge s'ouvre", a.decor != null and a.decor.get_script().resource_path.ends_with("decor_04.gd") and Kit.age == 4)
	var m = a.menu
	check("« Continuer » nomme la ville", "la ville de l'Âge IV" in m._info.text, m._info.text)
	var libres: Array = m.boutons.values().filter(func(b): return not b.disabled)
	check("chaque choix reste dans l'écran, sans en recouvrir un autre", libres.all(func(b): return root.get_visible_rect().encloses(b.get_global_rect())) and range(libres.size()).all(func(i): return range(i).all(func(j): return not libres[i].get_global_rect().grow(-1.0).intersects(libres[j].get_global_rect().grow(-1.0)))), str(libres.map(func(b): return b.get_global_rect())))
	for b in libres:
		b.grab_focus()
		await images(4)
	check("on passe d'un choix à l'autre sans faute", a.decor != null)
	check("un vitrail pour chaque choix, et un pas de côté à l'Âge III", a.decor.VITRAUX.size() == m.combien() and load("res://bench/accueil/ages/decor_03.gd").PAS.size() == m.combien(), str(m.combien()))

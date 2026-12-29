extends "res://outils/tests/test_camp.gd"
## L'environnement de test : chaque âge dans chaque situation, ce que le panneau fait faire à la ville, les
## contrôles, la fenêtre d'accueil, le parcours d'un âge à l'autre, et rien qui touche aux vraies parties.
## godot --headless --path . -s res://outils/tests/test_environnement.gd [-- situations outils controles fenetre panneau parcours]

const Essai := preload("res://bench/ages/essai.gd")
const Essais := preload("res://bench/ui/essais.gd")
const Serie := preload("res://outils/tests/serie.gd")
const Kit := preload("res://bench/ui/kit.gd")
const VRAIE := '{"vraie": "partie du joueur"}'

var v
var es: Essai
var pa
var journal := Journal.new()


## Les erreurs de script de tout l'essai : le jeu a sa propre oreille, vidée à chaque ville.
class Journal extends Logger:
	var erreurs: Array[String] = []

	func _log_error(_fonction: String, ou: String, ligne: int, code: String, texte: String, _editeur: bool, genre: int, _piles: Array[ScriptBacktrace]) -> void:
		if genre == ERROR_TYPE_SCRIPT:
			erreurs.append("%s:%d %s %s" % [ou.get_file(), ligne, code, texte])


func _tout() -> void:
	var args := OS.get_cmdline_user_args()
	var ici := "user://essai_environnement_%s" % (args + PackedStringArray(["tout"]))[0]
	Fichier.chemin = ici + "_vraie.json"
	Essai.fichier = ici + "_ville.json"
	Essai.rapport = ici + "_rapport.txt"
	Preferences.chemin = ici + ".cfg"
	_ecrire(Fichier.chemin, VRAIE)
	OS.add_logger(journal)
	var parties := {"situations": _situations, "outils": _outils, "controles": _controles, "fenetre": _fenetre, "panneau": _panneau, "parcours": _parcours}
	for p in parties:
		if args.is_empty() or p in args:
			await parties[p].call()
	check("la vraie partie du joueur est intacte", FileAccess.get_file_as_string(Fichier.chemin) == VRAIE)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs.slice(0, 3)))
	for f in [Fichier.chemin, Essai.fichier, Essai.rapport, Preferences.chemin]:
		DirAccess.remove_absolute(f)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _ecrire(ou: String, t: String) -> void:
	var f := FileAccess.open(ou, FileAccess.WRITE)
	f.store_string(t)
	f.close()


func ville(age: int, situation: String) -> void:
	await ouvrir({"action": "nouveau", "graine": Essai.GRAINE, "essai": {"age": age, "situation": situation}})
	reprendre()


func reprendre() -> void:
	c = current_scene
	v = c.village
	es = c.essai
	pa = c.panneau_essai


## Attend la scène ouverte par le jeu lui-même.
func rouverte(avant: Node) -> void:
	while current_scene == null or current_scene == avant or not current_scene.get("_booted"):
		await process_frame
	reprendre()
	c.pause = true
	await images(3)


func finir_le_raid() -> void:
	c.combat.pillards.clear()
	if c.combat.en_cours():
		c.combat._finir()


func mauvais() -> Array:
	return es.controler().filter(func(r): return not r[1])


# --- Chaque âge, chaque situation ------------------------------------------------------------------------------

func _situations() -> void:
	for age in range(1, Fichier.AGES + 1):
		for s in Essai.SITUATIONS:
			if s[0] == "veille" and age >= Fichier.AGES:
				continue
			await ville(age, s[0])
			var nom := "Âge %s, %s" % [Kit.ROMAINS[age], str(s[1]).to_lower()]
			check(nom + " : l'âge et l'écran sont les bons", v.age == age and Kit.age == age and c.hud != null and pa != null, "%d %d" % [v.age, Kit.age])
			check(nom + " : les neuf contrôles passent", mauvais().is_empty() and es.resultats.size() == 9, str(mauvais()))
			check(nom + " : tout a trouvé sa place", es.manques.is_empty(), str(es.manques))
			if age > 1 or s[0] != "debut":   # au tout début, la grande tente reste à bâtir
				var de_plus := 0 if s[0] == "debut" else 10
				check(nom + " : une place pour chacun, et pour ceux qui viendront", v.a_loger() + de_plus <= v.logements(), "%d pour %d" % [v.logements(), v.a_loger()])
			var restent: Array = v.types().filter(func(t): return v.actifs(t).is_empty() and v.finis(t).is_empty() and t != "piege" and not (t == "palissade" and v.age < 3))
			var ignores: Array = v.evos().keys().filter(func(e): return not v.sait(e))
			match s[0]:
				"debut" when age >= 7:   # ni évolution ni bâtiment de plus pour l'instant
					check(nom + " : tout l'âge d'avant y est, et rien de neuf", restent.is_empty() and ignores.is_empty() and es.dernier_age(), "%s %s" % [restent, ignores])
				"debut":
					check(nom + " : tout reste à faire", not restent.is_empty() and not ignores.is_empty() and (es.dernier_age() or v.attend_passage() != ""), "%d %d" % [restent.size(), ignores.size()])
				"ville":
					if age >= 4:
						check(nom + " : le marché est devenu la Grande Halle", v.actifs("halle").size() == 1)
					if age >= 5:
						check(nom + " : une Grande commande à la demande", es.provoquer("grande") and v.industrie.grande > 0.0 and not es.provoquer("grande"))
						var livrent := func() -> int: return v.commerce.visiteurs.filter(func(x): return x.livre == "pierre").size()
						var signe: bool = es.provoquer("convoi") and v.contrats.signes == ["pierre"]
						c.avancer(1.0)
						check(nom + " : un contrat de fer et son convoi à la demande", signe and livrent.call() == 1, str(livrent.call()))
						signe = es.provoquer("convoi") and v.contrats.signes == ["pierre"]
						c.avancer(1.0)
						check(nom + " : un second convoi sans attendre", signe and livrent.call() == 2, str(livrent.call()))
						var au_champ: int = v.zones._habites("agricole").size()
						var type: String = v.zones.recente()
						var fabriques: int = v.zones._habites(type).size() + int(not v.zones.libres(type).is_empty())   # une de plus, s'il reste une parcelle libre
						check(nom + " : un paysan change de zone à la demande", es.provoquer("paysan") and v.zones._habites("agricole").size() == au_champ - 1 and v.zones._habites(type).size() == fabriques and v.zones.vides(type).is_empty(), str(es.evenements()).right(300))
					check(nom + " : chaque bâtiment et chaque évolution", restent.is_empty() and ignores.is_empty(), "%s %s" % [restent, ignores])
				"veille":
					check(nom + " : l'âge suivant peut se rechercher", restent.is_empty() and v.attend_passage() == "", "%s %s" % [restent, v.attend_passage()])
			if age >= 3 and s[0] != "debut":
				check(nom + " : les zones sont habitées", v.zones.types().all(func(t): return v.zones.bilan(t).maisons >= 3) and c.gens.chez_eux() >= 8, str(c.gens.chez_eux()))
			c.avancer(20.0)
			check(nom + " : la ville vit vingt secondes", mauvais().is_empty(), str(mauvais()))


# --- Les outils --------------------------------------------------------------------------------------------------

func _outils() -> void:
	await ville(2, "debut")
	var site: Vector2 = c.monde.site
	var b: Dictionary = v.fonder("abri", es.endroit("abri", site, 14.0))
	c.avancer(1.0)
	check("un chantier attend ses bâtisseurs", not b.is_empty() and not b.fini)
	es.batir_vite = true
	es.courir(0.1)
	check("« Bâtir d'un coup » le finit tout de suite", b.fini)
	es.batir_vite = false
	var e := ""
	for x in v.evos():
		var lieu: Array = v.actifs(v.evos()[x][1])
		if e == "" and not v.sait(x) and not lieu.is_empty() and v.lancer(lieu[0], x):
			e = x
	es.courir(0.1)
	check("une recherche prend du temps", e != "" and not v.sait(e), e)
	es.chercher_vite = true
	for _k in 4:
		es.courir(0.5)
	check("« Rechercher d'un coup » la finit tout de suite", v.sait(e), e)
	es.chercher_vite = false
	c.gens.stock.bois = 0
	es.courir(0.1)
	check("sans « Réserve pleine », le bois manque", c.gens.stock.bois < 100, str(c.gens.stock.bois))
	es.sans_fin = true
	es.courir(0.1)
	check("avec elle, il revient", c.gens.stock.bois >= Essai.RESERVE, str(c.gens.stock.bois))
	es.sans_fin = false
	# Le temps : ce qui est demandé passe, sans dépasser la part d'une image.
	var j: int = c.jour()
	var t0: float = c._time
	c.pause = false
	es.passer_des_jours(2.0)
	var tours := 0
	while es.a_courir > 0.0 and tours < 4000:
		await process_frame
		tours += 1
	c.pause = true
	check("« + 2 jours » passe deux jours, puis s'arrête", es.a_courir == 0.0 and c.jour() - j in [2, 3] and absf(c._time - t0 - 2.0 * Essai.Age.JOUR) < 6.0, "%d %.1f" % [c.jour() - j, c._time - t0])
	check("et le jeu reste fluide pendant ce temps", tours > 6, "%d images" % tours)   # une demi-journée par image au plus : quatre, si rien ne la retenait
	es.a_courir = 0.00005               # moins qu'un pas : ce reste bloquait la ville pour toujours
	es.courir(0.1)
	check("un reste infime ne bloque pas la ville", es.a_courir == 0.0, str(es.a_courir))
	# Provoquer.
	var n: int = c.gens.nombre()
	check("cinq personnes de plus", es.provoquer("famille") and c.gens.nombre() == n + 5, "%d puis %d" % [n, c.gens.nombre()])
	n = c.gens.combattants().size()
	check("six soldats de plus", es.provoquer("soldats") and c.gens.combattants().size() == n + Essai.SOLDATS, "%d puis %d" % [n, c.gens.combattants().size()])
	check("un raid à la demande", es.provoquer("raid") and c.combat.en_cours() and not c.combat.pillards.is_empty())
	check("un seul à la fois, et le bouton le dit", not es.provoquer("raid") and es.evenements()[0][3] != "", str(es.evenements()[0]))
	check("ni foire ni crise à l'Âge II", not es.provoquer("foire") and not es.provoquer("crise>recolte"))
	await ville(3, "ville")
	for q in ["recolte", "commerce", "pillards"]:
		check("Âge III, crise « %s » à la demande" % q, es.provoquer("crise>" + q) and v.crise.en_cours() and v.crise.genre == q, v.crise.genre)
		v.crise.genre = ""
		finir_le_raid()
	await ville(4, "ville")
	check("Âge IV, une foire à la demande", es.provoquer("foire") and v.commerce.foire > 0.0 and not es.provoquer("foire"))
	var cm: int = v.commerce.visiteurs.size()
	check("Âge IV, une commande à la demande", es.provoquer("marchand") and v.commerce.visiteurs.size() == cm + 1)
	await ville(5, "debut")
	check("Âge V, pas de Grande commande sans la Manufacture royale", not es.provoquer("grande") and "Manufacture royale" in str(es.evenements()), str(es.evenements()))
	v.retirer(v.finis("halle")[0])
	check("Âge V, pas de convoi sans la Bourse", not es.provoquer("convoi") and "Il faut la Bourse" in str(es.evenements()) and v.contrats.signes.is_empty())
	for r in Essai.Age5.LOINTAINES:
		check("Âge V, la région de %s à la demande" % Essai.Age5.LOINTAINES[r][0], es.provoquer("region") and v.royaume.regions[-1] == r, str(v.royaume.regions))
	check("et plus aucune ensuite", not es.provoquer("region") and v.royaume.regions.size() == 3)
	check("Âge V, avant les fabriques, un paysan va tenir une boutique à la demande", v.zones.recente() == "commerciale" and es.provoquer("paysan") and v.zones.vides("agricole").size() == 1, str(es.evenements()).right(500))
	await ville(Fichier.AGES, "debut")
	check("dernier âge : on ne passe pas au suivant", es.dernier_age() and not es.passer() and c.passage == null)


# --- Les contrôles voient ce qui cloche -----------------------------------------------------------------------------

func rate(nom: String) -> bool:
	var l := mauvais()
	return l.size() >= 1 and l.any(func(r): return r[0] == nom)


func _controles() -> void:
	await ville(3, "ville")
	check("une ville saine passe tout", mauvais().is_empty(), str(mauvais()))
	c.gens.stock.bois = -3
	check("une réserve négative se voit", rate("Réserves jamais négatives"))
	c.gens.stock.bois = 500
	var p = c.gens.gens[0]
	var ou: Vector2 = p.pos
	p.pos = Vector2(99999, 0)
	check("une personne hors de la carte se voit", rate("Chacun est sur la carte"))
	var eau := Vector2.INF
	for k in 4000:
		var q := Vector2(-300.0 + (k % 80) * 7.5, -300.0 + (k / 80) * 12.0)
		if not c.monde.terre_ferme(q) and not v.routes.mailles.has(c.monde.maille(q)) and absf(q.x) < c.monde.cote * 0.45 and absf(q.y) < c.monde.cote * 0.45:
			eau = q
			break
	p.pos = eau
	check("une personne dans l'eau se voit", eau != Vector2.INF and rate("Chacun a les pieds sur terre"), str(eau))
	p.pos = ou
	var h = c.gens.gens.filter(func(x): return x.habitant > 0)[0]
	var chez: int = h.habitant
	h.habitant = 987654
	check("un habitant sans maison se voit", rate("Chaque habitant a sa maison"))
	h.habitant = chez
	var l: Array = v.batiments.values().filter(func(b): return b.fini and b.get("chez", 0) == 0 and not b.type in ["tente", "palissade", "piege", "parcelles"])
	var pos: Vector2 = l[0].pos
	l[0].pos = l[1].pos
	check("deux bâtiments l'un sur l'autre se voient", rate("Aucun bâtiment sur un autre"))
	l[0].pos = eau
	check("un bâtiment dans l'eau se voit", rate("Aucun bâtiment dans l'eau"), str(v.infos(l[0]).nom))
	l[0].pos = pos
	check("tout remis en place, tout repasse", mauvais().is_empty(), str(mauvais()))
	Essai.oreille.erreurs.append("essai.gd:1 erreur inventée")
	check("une erreur du jeu se voit", rate("Aucune erreur du jeu"))
	var r := es.ecrire_rapport("version d'essai")
	check("le rapport dit l'âge, la ville et l'erreur", r.contains("Âge 3, ville complète") and r.contains("version d'essai") and r.contains("NON  Aucune erreur du jeu") and r.contains("erreur inventée"))
	check("il est aussi dans un fichier", FileAccess.get_file_as_string(Essai.rapport) == r)
	var moi := OS.get_environment("USERNAME") if OS.get_name() == "Windows" else ""
	check("aucun chemin ni nom de l'ordinateur", not r.contains("/home") and not r.contains("Users") and (moi == "" or not r.contains(moi)))
	Essai.oreille.erreurs.clear()
	Essai.avant = es.empreinte()
	Essai.avant["personnes"] = 3
	es.comparer()
	check("une ville rouverte autrement se voit", rate("Rien n'a changé en rouvrant") and Essai.avant.is_empty(), str(es.reouverture))
	Essai.avant = es.empreinte()
	await ville(1, "debut")
	check("une ville neuve ne se compare à rien", es.reouverture.is_empty() and Essai.avant.is_empty() and mauvais().is_empty(), str(es.reouverture))


# --- La fenêtre d'accueil ----------------------------------------------------------------------------------------------

func _fenetre() -> void:
	DirAccess.remove_absolute(Essai.fichier)
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	while current_scene == null or current_scene.name != "Accueil" or current_scene.menu == null:
		await process_frame
	await images(4)
	var m = current_scene.menu
	m.fx.reduce = true
	root.size = Vector2i(1920, 1080)
	await images(3)
	var bouton: Array = m.find_children("*", "Button", true, false).filter(func(b): return b.text == "Environnement de test" and b.is_visible_in_tree())
	check("un bouton à l'accueil", bouton.size() == 1 and m.get_global_rect().encloses(bouton[0].get_global_rect()))
	check("il n'est pas dans la liste du menu", bouton.size() == 1 and not m._liste.is_ancestor_of(bouton[0]))
	bouton[0].pressed.emit()
	await images(4)
	var f = m.essais
	check("il ouvre la fenêtre", f.visible)
	check("une carte par âge du jeu, trois situations", f._ages.size() == Fichier.AGES and f._situations.size() == 3)
	check("rien à reprendre la première fois", not f._reprendre.visible)
	f.fermer()
	await images(4)
	touche(KEY_F9)
	await images(4)
	check("F9 l'ouvre aussi", f.visible)
	f._ages[Fichier.AGES].pressed.emit()
	check("au dernier âge, pas de « Prêt à passer »", f._situations.veille[0].disabled)
	f._choisir_age(2)
	f._choisir_situation("veille")
	check("avant, si", not f._situations.veille[0].disabled and f.situation == "veille")
	f._choisir_age(Fichier.AGES)
	check("et la situation revient à la ville complète", f.situation == "ville")
	check("les essais automatiques sont proposés depuis le projet", f._b_serie != null and f._b_serie.text == "Tout vérifier" and not f._copier.visible)
	for e: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768)]:
		root.size = e
		await images(4)
		var cadre: Rect2 = f._lancer.get_global_rect()
		check("« Ouvrir » reste à l'écran en %d × %d" % [e.x, e.y], root.get_visible_rect().encloses(cadre), str(cadre))
	root.size = Vector2i(1920, 1080)
	f._choisir_age(2)
	f._choisir_situation("debut")
	var avant := current_scene
	f._lancer.pressed.emit()
	await rouverte(avant)
	check("« Ouvrir » mène dans la ville choisie", es != null and v.age == 2 and es.situation == "debut", "%s" % v.age)
	check("elle s'enregistre à part", c.enregistrer() and FileAccess.file_exists(Essai.fichier))
	await _serie_sans_lancer()


## La série : ce qu'elle prévoit, et ce qu'elle lit dans un journal. Rien n'est lancé.
func _serie_sans_lancer() -> void:
	var s := Serie.new()
	var l := s.grouper()
	var vues := {}
	for g in l:
		for p in g.parties if not g.parties.is_empty() else [""]:
			vues[g.essai + " " + p] = vues.get(g.essai + " " + p, 0) + 1
	var prevues := 0
	for e in Serie.ESSAIS:
		prevues += maxi(1, Serie.ESSAIS[e].size())
	check("chaque partie de chaque essai, une seule fois", vues.size() == prevues and vues.values().all(func(n): return n == 1), "%d sur %d" % [vues.size(), prevues])
	check("en moins de lancements que de parties", l.size() < prevues * 0.6, "%d pour %d" % [l.size(), prevues])
	check("aucun lancement trop long", l.all(func(g): return g.duree <= Serie.ENSEMBLE or g.parties.size() <= 1))
	check("les plus longs d'abord", range(1, l.size()).all(func(i): return l[i - 1].duree >= l[i].duree))
	var absents := Serie.ESSAIS.keys().filter(func(e): return not FileAccess.file_exists("res://outils/tests/%s.gd" % e))
	check("chacun existe", absents.is_empty(), str(absents))
	check("une seule partie si on le demande", s.grouper(["test_age4 raid"]).map(func(g): return g.parties) == [["raid"]])
	var o := Serie.lire("TEST OK     a\nTEST ÉCHEC  b 12\nTEST machin : 1 réussis, 1 échecs\n")
	check("un échec se lit dans le journal", o.reussis == 1 and o.rates == 1 and o.notes == ["TEST ÉCHEC  b 12"], str(o))
	o = Serie.lire("TEST OK     a\nRÉSULTAT : 7 réussis, 0 échoués\n")
	check("un détail qui cite le mot n'est pas un échec", Serie.lire("TEST OK     a ÉCHEC\n").notes.is_empty())
	check("une réussite aussi", o.reussis == 7 and o.rates == 0 and o.notes.is_empty(), str(o))
	o = Serie.lire("TEST audit boutons : 243 boutons, 3 sans action\n")
	check("les boutons de l'ancienne ville aussi", o.reussis == 240 and o.rates == 3, str(o))
	o = Serie.lire("SCRIPT ERROR: Parse Error: bidule\n")
	check("un essai qui ne se compile pas est un échec", o.rates == 1, str(o))


# --- Le panneau ----------------------------------------------------------------------------------------------------------

func _boutons() -> Dictionary:
	var o := {}
	for b in pa.find_children("*", "Button", true, false):
		o[b.text] = b
	return o


func _panneau() -> void:
	await ouvrir({"action": "nouveau", "graine": Essai.GRAINE})
	reprendre()
	check("une vraie partie n'a ni panneau ni outils", es == null and pa == null and Fichier.chemin == c.fichier())
	touche(KEY_F9)
	await images(3)
	check("F9 n'y fait rien", c.panneau_essai == null and c.hud.a_droite == 0.0)
	c._parti = true
	_ecrire(Fichier.chemin, VRAIE)      # c'était une vraie partie : elle s'est enregistrée
	await ville(3, "veille")
	await images(40)
	check("le panneau est là", pa.is_visible_in_tree())
	var ecran := Rect2(Vector2.ZERO, c.hud.size)
	check("tout entier à l'écran", ecran.encloses(pa.get_global_rect()), str(pa.get_global_rect()))
	check("à côté de la petite carte", not pa.get_global_rect().intersects(c.hud._cadre_carte.get_global_rect()), str(c.hud._cadre_carte.get_global_rect()))
	touche(KEY_F9)
	await images(6)
	check("F9 le cache, et la carte retrouve sa place", not pa.visible and c.hud.a_droite == 0.0)
	touche(KEY_F9)
	await images(40)
	check("F9 le remontre", pa.visible and c.hud.a_droite > 0.0)
	var b := _boutons()
	var sans := b.values().filter(func(x): return x.pressed.get_connections().is_empty())
	check("chaque bouton fait quelque chose", sans.is_empty() and b.size() >= 24, "%d boutons" % b.size())
	b["×40"].pressed.emit()
	check("×40", c.vitesse == 40.0 and not c.pause, str(c.vitesse))
	c.pause = true
	b["×1"].pressed.emit()
	c.pause = true
	b["Bâtir"].pressed.emit()
	b["Rechercher"].pressed.emit()
	b["Réserve pleine"].pressed.emit()
	check("les trois réglages « D'un coup »", es.batir_vite and es.chercher_vite and es.sans_fin)
	check("ils s'enregistrent avec la ville", c.etat().essai.age == 3, str(c.etat().essai))
	c.gens.stock.pierre = 0
	b["Remplir la réserve"].pressed.emit()
	check("« Remplir la réserve »", c.gens.stock.pierre >= Essai.RESERVE)
	b["Raid"].pressed.emit()
	await images(40)
	b = _boutons()
	check("« Raid », puis le bouton attend la fin", c.combat.en_cours() and b["Raid"].disabled and b["Raid"].tooltip_text != "")
	b["Contrôler la ville"].pressed.emit()
	await images(2)
	check("« Contrôler la ville » écrit chaque résultat", pa._resultats.get_child_count() == es.resultats.size() and es.resultats.size() >= 9)
	b["Copier le rapport"].pressed.emit()
	check("« Copier le rapport » l'écrit aussi", FileAccess.get_file_as_string(Essai.rapport).contains("environnement de test"))
	# Rouvrir : la même ville, comparée.
	finir_le_raid()
	var emp := es.empreinte()
	var avant := current_scene
	b["Rouvrir"].pressed.emit()
	await rouverte(avant)
	check("« Rouvrir » rend la même ville", str(es.empreinte()) == str(emp) and es.situation == "veille" and es.age == 3, "%s / %s" % [es.empreinte(), emp])
	check("et le contrôle compare", es.controler().size() == 10 and mauvais().is_empty(), str(mauvais()))
	b = _boutons()
	b["Changer"].pressed.emit()
	await images(4)
	check("« Changer » ouvre le choix, en pause", pa.fenetre.visible and c.pause and c.hud.fenetre_ouverte())
	pa.fenetre.fermer()
	await images(4)
	b["Passer à l'âge suivant"].pressed.emit()
	c.pause = false
	Engine.time_scale = PRESSE
	var t := Time.get_ticks_msec()
	while v.age == 3 or c.passage != null or c._a_passer or c.hud == null:
		await process_frame
		if Time.get_ticks_msec() - t > 20000:
			break
	Engine.time_scale = 1.0
	c.hud.nouvel_age.fermer()
	await images(40)
	check("« Passer à l'âge suivant » : Âge IV, panneau à ses couleurs", v.age == 4 and Kit.age == 4 and pa == c.panneau_essai and pa.visible, "%d %d" % [v.age, Kit.age])
	check("au dernier âge, ce bouton s'éteint", _boutons()["Passer à l'âge suivant"].disabled == es.dernier_age())
	check("les panneaux de l'âge d'avant ont disparu", c._ui_layer.find_children("*", "PanelContainer", true, false).filter(func(x): return x.get_script() == pa.get_script()).size() == 1)
	c.pause = true


# --- Le parcours automatique -------------------------------------------------------------------------------------------------

func _parcours() -> void:
	await ville(1, "debut")
	Engine.time_scale = PRESSE
	pa.parcourir()
	var t := Time.get_ticks_msec()
	while pa._en_route and Time.get_ticks_msec() - t < 180000:   # une douzaine de secondes par âge
		await process_frame
	Engine.time_scale = 1.0
	c.pause = true
	check("il va seul de l'Âge I au dernier âge", v.age == Fichier.AGES and not pa._en_route, "Âge %d en %d s" % [v.age, (Time.get_ticks_msec() - t) / 1000])
	check("un relevé par âge", es.resultats.size() == Fichier.AGES * 10 - 1, str(es.resultats.size()))
	check("tous réussis", es.resultats.all(func(r): return r[1]), str(es.resultats.filter(func(r): return not r[1])))
	check("aucune fenêtre ne reste ouverte", not c.hud.fenetre_ouverte())

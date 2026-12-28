extends PanelContainer
## Le panneau de l'environnement de test, à droite de l'écran : le temps, ce qui se fait d'un coup, ce que l'on
## provoque, le passage d'âge, les contrôles et le rapport à copier. F9 le montre ou le cache. Les règles sont
## dans essai.gd ; il n'existe pas dans une vraie partie.

const Kit := preload("res://bench/ui/kit.gd")
const Essai := preload("res://bench/ages/essai.gd")
const Essais := preload("res://bench/ui/essais.gd")
const PlaneteLien := preload("res://bench/planete/planete_lien.gd")
const Menu := preload("res://bench/ui/menu_accueil.gd")
const LARGE := 396.0
const PATIENCE_J := 3.0                 # jours : la fin d'un raid, pendant le parcours

var camp
var essai: Essai
var fenetre: Essais                      # choisir un autre essai
var montre := true                       # le joueur le veut à l'écran ; une fenêtre du jeu le cache sans l'oublier
var _corps: VBoxContainer
var _ligne: Label
var _titre_ligne: Label
var _vitesses := {}
var _coches := {}                        # réglage → bouton
var _provoquer: HFlowContainer
var _passer: Button
var _parcours: Button
var _resultats: VBoxContainer
var _copier: Button
var _vus := ""                           # ce que les boutons de « Provoquer » disent déjà
var _acc := 0.0
var _passe := 0.0                        # secondes de jeu passées depuis le dernier regard
var _temps := 0.0
var _en_route := false                   # parcours automatique
var _tour := 0


func _init(c) -> void:
	camp = c
	essai = c.essai
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -LARGE - 14.0
	offset_right = -14.0


## Aux couleurs de l'âge en cours ; refait à chaque passage, sans arrêter le parcours.
func habiller() -> void:
	Kit.vider(self)
	_vitesses = {}
	_coches = {}
	_vus = ""
	theme = Kit.theme(12)
	add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.93), 22, Color(Kit.LIMBE, 0.3), 16))
	var v := Kit.pile(10)
	add_child(v)
	var h := Kit.rangee(8)
	v.add_child(h)
	var t := Kit.pile(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(Kit.titre(23, "Environnement de test"))
	_titre_ligne = Kit.texte(17, "", Kit.DISCRET, true)
	t.add_child(_titre_ligne)
	h.add_child(_bouton("F9", basculer, "Cacher ce panneau ; F9 le remontre"))
	_ligne = Kit.texte(17, "", Kit.DOUX, true)
	v.add_child(_ligne)
	var d := ScrollContainer.new()
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	_corps = Kit.pile(9)
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_child(_corps)
	var f := _partie("Temps")
	var groupe := ButtonGroup.new()
	for x in Essai.VITESSES:
		var b := _bouton("×%d" % int(x), func(): camp.regler_vitesse(x), "")
		b.toggle_mode = true
		b.button_group = groupe
		_vitesses[x] = b
		f.add_child(b)
	f.add_child(_bouton("+ 1 jour", essai.passer_des_jours.bind(1.0), "Passe un jour le plus vite possible"))
	f.add_child(_bouton("+ 5 jours", essai.passer_des_jours.bind(5.0), "Passe cinq jours le plus vite possible"))
	f = _partie("D'un coup")
	for x in [["batir_vite", "Bâtir", "Tout chantier se finit tout de suite"], ["chercher_vite", "Rechercher", "Toute recherche et toute arrivée aussi"],
			["sans_fin", "Réserve pleine", "Rien ne manque jamais"]]:
		var b := _bouton(x[1], func(): essai.set(x[0], not essai.get(x[0])), x[2])
		b.toggle_mode = true
		b.button_pressed = essai.get(x[0])
		_coches[x[0]] = b
		f.add_child(b)
	f = _partie("Ville")
	f.add_child(_bouton("Tout bâtir", _completer, "Toutes les évolutions de l'âge, ses zones habitées, chacun de ses bâtiments"))
	f.add_child(_bouton("Remplir la réserve", essai.remplir_la_reserve, ""))
	_provoquer = _partie("Provoquer")
	f = _partie("Âge")
	_passer = _bouton("Passer à l'âge suivant", _passer_l_age, "Tout de suite, sans condition ni recherche")
	f.add_child(_passer)
	f = _partie("Contrôles")
	f.add_child(_bouton("Contrôler la ville", controler, "Cherche ce qui cloche : bâtiments l'un sur l'autre, personnes perdues, erreurs du jeu…"))
	_parcours = _bouton("Parcours automatique", _basculer_le_parcours, "Le jeu bâtit tout, subit un raid, se contrôle et passe à l'âge suivant, jusqu'au dernier")
	f.add_child(_parcours)
	_resultats = Kit.pile(6)
	_corps.add_child(_resultats)
	f = Kit.flot(8)
	v.add_child(f)
	_copier = _bouton("Copier le rapport", copier, "À coller dans un message : l'état de la ville, la vitesse, les contrôles et les erreurs")
	f.add_child(_copier)
	f.add_child(_bouton("Rouvrir", rouvrir, "Enregistre, rouvre, et compare"))
	f.add_child(_bouton("Changer", _changer, "Un autre âge ou une autre situation, ou la même depuis le début"))
	if fenetre != null:
		fenetre.queue_free()
	fenetre = Essais.new()
	fenetre.theme = Kit.theme()
	fenetre.fx = camp._fx
	fenetre.age = essai.age
	fenetre.situation = essai.situation
	fenetre.lancee.connect(_ouvrir)
	get_parent().add_child(fenetre)
	_montrer_resultats()
	_acc = 0.0


func _partie(titre: String) -> HFlowContainer:
	_corps.add_child(Kit.texte(17, titre, Kit.DISCRET))
	var f := Kit.flot(7)
	_corps.add_child(f)
	return f


func _bouton(t: String, action: Callable, aide: String) -> Button:
	var b := Kit.bouton(t, action, 0.0, 36.0)
	b.add_theme_font_size_override("font_size", 17)
	b.tooltip_text = aide
	return b


## Des pastilles du haut aux boutons du coin ; la petite carte se range à sa gauche.
func _ranger() -> void:
	offset_top = camp.hud._sous
	offset_bottom = camp.hud.cadran.haut_coin(true) - camp.hud.size.y - 12.0
	var place := LARGE + 14.0 if visible else 0.0
	if camp.hud.a_droite != place:
		camp.hud.a_droite = place
		camp.hud._disposer()


func basculer() -> void:
	montre = not montre
	visible = montre


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F9 and not fenetre.visible:
		basculer()
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_temps += dt
	_acc -= dt
	visible = montre and not camp.hud.fenetre_ouverte() and camp.passage == null
	_ranger()
	if _acc > 0.0 or not visible:
		return
	_acc = 0.5
	_dire()


func _dire() -> void:
	var v = camp.village
	_titre_ligne.text = "Âge %s, jour %d · %s" % [Kit.ROMAINS[v.age], camp.jour(), Essai.nom_de(essai.situation).to_lower()]
	var allure: float = (camp._time - _passe) / maxf(_temps, 0.001)
	_passe = camp._time
	_temps = 0.0
	var t := "%d img/s, calcul %s ms · %d personnes, %d bâtiments" % [Engine.get_frames_per_second(),
		str(snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1)).replace(".", ","), camp.gens.nombre(), v.batiments.size()]
	if essai.a_courir > 0.0:
		t += "\nEncore %s jours à passer" % str(snappedf(essai.a_courir / Essai.Age.JOUR, 0.1)).replace(".", ",")
	elif not camp.arrete() and camp.vitesse > 4.0 and allure < camp.vitesse * 0.85:
		t += "\n×%d demandé, ×%d tenu par l'ordinateur" % [int(camp.vitesse), roundi(allure)]
	_ligne.text = t
	for x in _vitesses:
		(_vitesses[x] as Button).set_pressed_no_signal(camp.vitesse == x and not camp.pause)
	for x in _coches:
		(_coches[x] as Button).set_pressed_no_signal(essai.get(x))
	_passer.disabled = essai.dernier_age()
	_passer.tooltip_text = "C'est le dernier âge du jeu pour l'instant" if _passer.disabled else "Tout de suite, sans condition ni recherche"
	_parcours.text = "Arrêter le parcours" if _en_route else "Parcours automatique"
	var l := essai.evenements()
	if str(l) != _vus:
		_vus = str(l)
		Kit.vider(_provoquer)
		for e in l:
			var b := _bouton(e[1], provoquer.bind(e[0]), e[3])
			b.disabled = e[3] != ""
			_provoquer.add_child(b)


func provoquer(quoi: String) -> void:
	if not essai.provoquer(quoi):
		camp.hud.dire("Impossible en ce moment.")
	_acc = 0.0


func _completer() -> void:
	essai.completer()
	camp.hud.dire("Tout est bâti." if essai.manques.is_empty() else "Pas de place pour : %s." % ", ".join(essai.manques))


func _passer_l_age() -> void:
	if not essai.passer():
		camp.hud.dire("C'est le dernier âge du jeu pour l'instant.")


# --- Contrôles, rapport ------------------------------------------------------------------------------------

func controler() -> Array:
	var o := essai.controler()
	_montrer_resultats()
	return o


func _montrer_resultats() -> void:
	Kit.vider(_resultats)
	for r in essai.resultats:
		var l := Kit.texte(17, ("Oui  " if r[1] else "Non  ") + str(r[0]) + ("" if r[2] == "" else " : " + str(r[2])), Kit.DOUX if r[1] else Kit.statut(2), true)
		_resultats.add_child(l)


func copier() -> void:
	if essai.resultats.is_empty():
		controler()
	DisplayServer.clipboard_set(essai.ecrire_rapport(Menu.VERSION))
	camp.hud.dire("Rapport copié : collez-le dans un message.")


# --- Une autre ville ---------------------------------------------------------------------------------------

## Enregistre et rouvre la même ville ; le contrôle suivant compare.
func rouvrir() -> void:
	Essai.avant = essai.empreinte()
	if not camp.enregistrer():
		camp.hud.dire("L'enregistrement a échoué.")
		return
	_ouvrir({"action": "reprendre", "essai": {}})


func _changer() -> void:
	camp.pause = true
	fenetre.ouvrir()


func _ouvrir(demande: Dictionary) -> void:
	_en_route = false
	camp._parti = true
	PlaneteLien.demande = demande
	get_tree().change_scene_to_file("res://bench/ages/camp.tscn")


# --- Parcours automatique -------------------------------------------------------------------------------------

func _basculer_le_parcours() -> void:
	if _en_route:
		_en_route = false
		essai.a_courir = 0.0
	else:
		parcourir()


## Du moment présent au dernier âge : tout bâtir, laisser vivre, subir un raid, se contrôler, passer.
func parcourir() -> void:
	_tour += 1
	var tour := _tour
	_en_route = true
	camp.pause = false
	var tous := []
	while _en_route and tour == _tour:
		essai.completer()
		await _jours(1.0)
		if essai.provoquer("raid"):
			var t := 0.0
			while _en_route and camp.combat.en_cours() and t < PATIENCE_J:
				await _jours(0.25)
				t += 0.25
		essai.provoquer("convoi")
		if essai.provoquer("foire"):
			await _jours(1.0)
		if essai.provoquer("grande"):
			await _jours(1.0)
		if not _en_route or tour != _tour:
			break
		var manque := essai.remplir()
		for r in essai.controler():
			tous.append(["Âge %s, %s" % [Kit.ROMAINS[camp.village.age], str(r[0]).left(1).to_lower() + str(r[0]).substr(1)], r[1], r[2]])
		if not essai.dernier_age():
			tous.append(["Âge %s, prêt pour l'âge suivant" % Kit.ROMAINS[camp.village.age], manque == "", manque])
		essai.resultats = tous.duplicate()
		_montrer_resultats()
		if not essai.passer():
			break
		while is_inside_tree() and (camp._a_passer or camp.passage != null):
			await get_tree().process_frame
		if not is_inside_tree():
			return
		camp.hud.nouvel_age.fermer()
	if tour != _tour:
		return
	_en_route = false
	var rates := tous.filter(func(r): return not r[1]).size()
	camp.hud.dire("Parcours terminé : %d contrôles réussis, %s." % [tous.size() - rates, "aucun échec" if rates == 0 else "%d échoués" % rates])


func _jours(n: float) -> void:
	essai.passer_des_jours(n)
	while is_inside_tree() and _en_route and essai.a_courir > 0.0:
		await get_tree().process_frame

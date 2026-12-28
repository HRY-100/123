extends PanelContainer
## Sous la pastille du milieu : la crise que traverse la cité, puis la ville qui se refait rue par rue. Où l'on en
## est, ce qu'il faut tenir, et de quoi arrêter les travaux. Les règles sont dans crise.gd et rues.gd.

const Kit := preload("res://bench/ui/kit.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Ordres := preload("res://bench/ages/ordres.gd")

var camp
var hud
var _icone: TextureRect
var _titre: Label
var _texte: Label
var _barre: ProgressBar
var _arret: Button
var _e := 1.0
var _vu := ""


func _init(c, h) -> void:
	camp = c
	hud = h
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.92), 24, Color(Kit.LIMBE, 0.35), 14))
	var r := Kit.rangee(16)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	_icone = TextureRect.new()
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(_icone)
	var v := Kit.pile(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	_titre = Kit.texte(20, "")
	_titre.add_theme_font_override("font", Kit.police("fort"))
	_texte = Kit.texte(18, "", Kit.DOUX)
	_barre = ProgressBar.new()
	_barre.show_percentage = false
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre.add_theme_stylebox_override("background", Kit.cadre(Color(Kit.TEXTE, 0.14), 3, Kit.RIEN, 0))
	for x in [_titre, _texte, _barre]:
		v.add_child(x)
	_arret = hud._bouton("pause", "", func(): camp.village.rues.pause = not camp.village.rues.pause, 44.0)
	_arret.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(_arret)


func tailler(e: float) -> void:
	_e = e
	_titre.add_theme_font_size_override("font_size", roundi(16.0 * e))
	_texte.add_theme_font_size_override("font_size", roundi(14.0 * e))
	_barre.custom_minimum_size = Vector2(340.0, 5.0) * e
	_arret.custom_minimum_size = Vector2.ONE * 44.0 * e
	_vu = ""


## [clé, icône, titre, phrase, part faite, ça va mal ?] ; vide s'il n'y a rien à dire.
func etat() -> Array:
	var v = camp.village
	var c = v.crise
	if c.en_cours():
		var info: Dictionary = Age4.CRISES[c.genre]
		if c.genre == "pillards":
			var venus: Array = camp.combat.pillards.filter(func(x): return not x.garde)
			var nb := venus.size()
			if c.reste > 0.0 or nb == 0:
				return [c.genre, info.icone, "%s dans %s" % [info.nom, Ordres.duree_texte(maxf(1.0, c.reste))], "%d pillards viendront abattre %s." % [Age4.PILLARDS, v.maison()], 1.0 - c.reste / (Age.JOUR * Age4.ALERTE_J), false]
			var centre: Dictionary = v.batiments[0]
			var tient: float = centre.get("pv", 1.0) / (camp.combat.mur_plein(centre) if centre.has("pv") else 1.0)
			var maison := str(v.maison()).left(1).to_upper() + str(v.maison()).substr(1)
			if c.tombe:
				return [c.genre, info.icone, "%s : ils repartent" % info.nom, "%s est tombé." % maison, 0.0, true]
			var restent := "encore 1 pillard" if nb == 1 else "encore %d pillards" % nb
			if venus.all(func(x): return x.etat == "part"):
				restent = "ils s'enfuient"
			return [c.genre, info.icone, "%s : %s" % [info.nom, restent], "%s : %d %% tient encore." % [maison, ceili(tient * 100.0)], tient, tient < 0.5]
		var dit := "La réserve nourrit la ville : %s de nourriture." % Kit.nombre(camp.gens.stock.nourriture)
		if c.genre == "commerce":
			dit = "La caisse fait vivre la cité : %s pièces, %d par jour." % [Kit.nombre(camp.gens.stock["or"]), ceili(v.habitants() * Age4.SOLDE)]
		if c.manque > 0.0:
			dit = "%s : la cité tient encore %s." % ["Des familles ont faim" if c.genre == "recolte" else "La caisse est vide", Ordres.duree_texte(maxf(1.0, Age4.MANQUE_J * Age.JOUR - c.manque))]
		return [c.genre, info.icone, "%s : encore %s" % [info.nom, Ordres.duree_texte(maxf(1.0, c.reste))], dit, 1.0 - c.reste / (Age.JOUR * Age4.CRISE_J), c.manque > 0.0]
	if v.rues.en_cours():
		var faut: int = v.rues.manque()
		var dit := "Du monument vers le bord, dans les matières de l'Âge %s." % Kit.ROMAINS[v.age]
		if v.rues.pause:
			dit = "Travaux arrêtés."
		elif faut > 0 and v.rues.chantiers().is_empty():
			dit = "En attente : il manque %d %s pour la rue suivante." % [faut, v.nom_res("pierre") + ("s" if faut > 1 and not v.fer else "")]
		return ["rues", "batir", "La ville se refait : %d rue%s sur %d" % [v.rues.faites, "s" if v.rues.faites > 1 else "", v.rues.total], dit, float(v.rues.faites) / maxi(1, v.rues.total), false]
	return []


## Vrai si sa place a changé : le message du dessous suit.
func suivre() -> bool:
	var x := etat()
	var avant := visible
	visible = not x.is_empty()
	if not visible:
		return avant
	_titre.text = x[2]
	_texte.text = x[3]
	_barre.value = clampf(x[4], 0.0, 1.0) * 100.0
	_arret.visible = x[0] == "rues"
	_arret.set_pressed_no_signal(camp.village.rues.pause)
	_arret.tooltip_text = "Reprendre les travaux" if camp.village.rues.pause else "Arrêter les travaux ; rien n'est perdu"
	var cle := "%s %s %s" % [x[0], x[5], camp.village.rues.pause]
	if cle != _vu:
		_vu = cle
		var col: Color = Kit.MAUVAIS if x[5] else Kit.LIMBE
		_icone.texture = camp._fx.icon(x[1], roundi(34.0 * _e), col)
		_barre.add_theme_stylebox_override("fill", Kit.cadre(col, 3, Kit.RIEN, 0))
		_arret.icon = camp._fx.icon("play" if camp.village.rues.pause else "pause", roundi(20.0 * _e), Color.WHITE)
	reset_size()
	return not avant

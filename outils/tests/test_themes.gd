extends SceneTree
## Couleurs et polices des douze âges : tout texte se lit (contraste d'au moins 4,5), et chaque
## police sait écrire le français. Les icônes des boutons se voient, les noms du Cadran tiennent. godot --headless --path . -s res://outils/tests/test_themes.gd

const Kit := preload("res://bench/ui/kit.gd")
const Cadran := preload("res://bench/ui/cadran.gd")
const Effets := preload("res://bench/ui_fx.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const NOMS := ["Choisir", "Bâtir", "Rechercher", "Rapporter", "S'arrêter", "Démolir"]   # ceux du camp
const SIGNES := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789éèêëàâîïôùûüçœÉÈÀÊÇ«»’'·,;:!?%()+-/"

var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


static func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func contraste(a: Color, b: Color) -> float:
	var x := _lum(a) + 0.05
	var y := _lum(b) + 0.05
	return maxf(x, y) / minf(x, y)


## Couleur de l'icône telle qu'on la voit : son dessin, teinté par le bouton.
static func icone_vue(b: Button, etat: String) -> Color:
	var im := b.icon.get_image()
	var c := Color(0, 0, 0, 0)
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a > c.a:
				c = im.get_pixel(x, y)
	return Color(c, 1.0) * b.get_theme_color("icon_%s_color" % etat)


## Un âge : boutons ordinaire, principal, outil du Cadran ; du même geste, la largeur des noms.
func _boutons(fx: Node) -> void:
	var hote := Control.new()
	hote.theme = Kit.theme()
	hote.size = Vector2(1200, 760)
	root.add_child(hote)
	var pire := [99.0, ""]
	for genre in ["ordinaire", "principal"]:
		var b := Kit.bouton("x")
		hote.add_child(b)
		if genre == "principal":
			Kit.principal(b)
		fx.set_icon(b, "pause", 24)
		for etat in ["normal", "hover", "pressed"]:
			var fond := (b.get_theme_stylebox(etat) as StyleBoxFlat).bg_color
			var k := contraste(icone_vue(b, etat), Color(fond, 1.0))
			if k < pire[0]:
				pire = [k, "%s, %s" % [genre, etat]]
	var cadran := Cadran.new(fx)
	hote.add_child(cadran)
	for t in NOMS:
		var b := Kit.bouton(t)
		b.toggle_mode = true
		cadran.ajouter_outil(b, "pause")
	cadran.ranger()
	for etat in ["normal", "pressed"]:
		var k := contraste(icone_vue(cadran.outils[0], etat), Kit.FOND)
		if k < pire[0]:
			pire = [k, "outil du Cadran, %s" % etat]
	check("Âge %s : les icônes des boutons se voient" % Kit.ROMAINS[Kit.age], pire[0] >= 3.0, "au pire %.1f (%s)" % pire)
	var coupes := cadran.outils.filter(func(b: Button) -> bool:
		return b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > b.size.x)
	check("Âge %s : les noms des outils tiennent" % Kit.ROMAINS[Kit.age], coupes.is_empty() and cadran.outils[0].get_theme_font_size("font_size") >= 12,
		"%s taille %d" % [coupes.map(func(b): return b.text), cadran.outils[0].get_theme_font_size("font_size")])
	var pres := contraste(Briques.rampe(Briques.PORTEE, 1.0), Kit.FOND)
	var loin := contraste(Briques.rampe(Briques.PORTEE, 0.0), Kit.FOND)
	check("Âge %s : sur le plan, le plus proche ressort le plus" % Kit.ROMAINS[Kit.age], pres > loin * 1.5 and Briques.vue(Briques.PORTEE[2]).is_equal_approx(Briques.rampe(Briques.PORTEE, 1.0)), "%.1f contre %.1f" % [pres, loin])
	hote.queue_free()


func _initialize() -> void:
	_tout.call_deferred()


func _tout() -> void:
	var fx := Effets.new()
	root.add_child(fx)
	for n in Kit.AGES:
		Kit.prendre(n)
		var pire := [99.0, ""]
		for f in {"fond": Kit.FOND, "carte": Kit.CARTE, "bouton": Kit.BOUTON, "choisi": Kit.CHOISI, "creux": Kit.CREUX}.keys():
			var fond: Color = {"fond": Kit.FOND, "carte": Kit.CARTE, "bouton": Kit.BOUTON, "choisi": Kit.CHOISI, "creux": Kit.CREUX}[f]
			var textes := {"texte": Kit.TEXTE, "doux": Kit.DOUX, "secondaire": Kit.DISCRET}
			if f in ["fond", "carte"]:
				textes.merge({"lumière": Kit.LIMBE, "bon": Kit.BON, "mauvais": Kit.MAUVAIS})
			for t in textes:
				var k := contraste(textes[t], fond)
				if k < pire[0]:
					pire = [k, "%s sur %s" % [t, f]]
		check("Âge %s : tout texte se lit sur les panneaux" % Kit.ROMAINS[n], pire[0] >= 4.5, "au pire %.1f (%s)" % pire)
		var aplats := minf(contraste(Kit.sur_fond(Kit.ACCENT), Kit.ACCENT), contraste(Kit.ENCRE, Kit.IVOIRE))
		check("Âge %s : le texte se lit sur les boutons vifs" % Kit.ROMAINS[n], aplats >= 4.5, "%.1f" % aplats)
		var manque := ""
		for p in ["texte", "fort", "titre"]:
			var f: Font = Kit.police(p).base_font
			for s in SIGNES:
				if not f.has_char(s.unicode_at(0)) and not s in manque:
					manque += s
		check("Âge %s : ses polices écrivent le français" % Kit.ROMAINS[n], manque == "", manque)
		_boutons(fx)
	var vus := {}
	for n in Kit.AGES:
		Kit.prendre(n)
		vus[[Kit.FOND, Kit.TEXTE, Kit.LIMBE]] = true
	check("douze âges, douze mises en couleurs", Kit.AGES.size() == 12 and vus.size() == 12)
	print("TEST thèmes : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)

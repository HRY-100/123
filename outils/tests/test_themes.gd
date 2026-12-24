extends SceneTree
## Couleurs et polices des douze âges : tout texte se lit (contraste d'au moins 4,5), et chaque
## police sait écrire le français. godot --headless --path . -s res://outils/tests/test_themes.gd

const Kit := preload("res://bench/ui/kit.gd")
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


func _initialize() -> void:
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
	var vus := {}
	for n in Kit.AGES:
		Kit.prendre(n)
		vus[[Kit.FOND, Kit.TEXTE, Kit.LIMBE]] = true
	check("douze âges, douze mises en couleurs", Kit.AGES.size() == 12 and vus.size() == 12)
	print("TEST thèmes : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)

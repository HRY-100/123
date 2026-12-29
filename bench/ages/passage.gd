extends CanvasLayer
## Le passage à un autre âge, à l'écran : l'image se couvre, les cernes d'un arbre s'ajoutent pendant que
## la date court, le nouvel âge s'annonce, puis l'image revient. Tout le jeu change dessous. Un clic ou
## une touche abrège ; sans animations, seule l'annonce reste.

const Kit := preload("res://bench/ui/kit.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Combat := preload("res://bench/ages/combat.gd")
const VITE := 8.0                    # un clic : le temps qui reste passe … fois plus vite
const CERNES := """
shader_type canvas_item;
uniform float cours = 0.0;
uniform float ratio = 1.78;
uniform vec4 fond : source_color;
uniform vec4 cerne : source_color;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(ratio, 1.0);
	float a = atan(p.y, p.x);
	float d = length(p) * (1.0 + 0.035 * sin(a * 3.0 + 1.0) + 0.018 * sin(a * 7.0));
	float k = d * 24.0;
	float loin = abs(fract(k) - 0.5 - 0.24 * sin(floor(k) * 12.9));   // du cerne de cet anneau, jamais au milieu
	float trait = (1.0 - smoothstep(0.02, 0.13, loin)) * (0.45 + 0.55 * fract(sin(floor(k) * 7.3) * 91.7));
	float vu = 1.0 - smoothstep(cours * 1.3 - 0.1, cours * 1.3, d);
	COLOR = vec4(mix(fond.rgb * (1.06 - 0.3 * d), cerne.rgb, trait * vu * 0.34 * smoothstep(0.1, 0.34, d)), 1.0);
}
"""

var reduit := false
var _tout: Control
var _fond: ColorRect
var _pages: CenterContainer
var _presse := false


func _init(sans_animations: bool) -> void:
	reduit = sans_animations
	layer = 126


func _ready() -> void:
	_tout = Control.new()
	_tout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tout.mouse_filter = Control.MOUSE_FILTER_STOP
	_tout.modulate.a = 0.0
	add_child(_tout)
	_fond = _toile()
	_pages = CenterContainer.new()
	_pages.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tout.add_child(_pages)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Rien ne passe au jeu pendant ce temps ; un clic ou une touche abrège.
func _input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton or ev is InputEventKey) and ev.is_pressed() and not ev.is_echo():
		_presse = true
	if ev is InputEventMouse or ev is InputEventKey:
		get_viewport().set_input_as_handled()


## changer() est appelé quand plus rien du jeu ne se voit ; ensuite, Kit est celui du nouvel âge.
func jouer(changer: Callable) -> void:
	var avant := Kit.age
	var date := Kit.titre(74, Age2.DATES[avant])
	var page := _page([Kit.texte(26, "Des générations passent", Kit.DOUX), date])
	await _passer(0.13 if reduit else 0.9, func(x: float): _tout.modulate.a = x)
	await changer.call()
	get_viewport().disable_3d = true     # rien n'en est visible : la carte graphique se repose
	if not reduit:
		await _passer(3.6, func(x: float):
			var e := smoothstep(0.0, 1.0, x)
			_fond.material.set_shader_parameter("cours", e)
			var an := roundi(lerpf(Age2.ANNEES[avant], Age2.ANNEES[Kit.age], e) / 10.0) * 10
			date.text = "%s av. J.-C." % Kit.nombre(-an) if an < 0 else "l'an %d" % maxi(1, an))
	var ancien := _fond
	_fond = _toile(1.0)
	_tout.move_child(_fond, 1)
	_fond.modulate.a = 0.0
	var neuve := _page([Kit.titre(92, "Âge " + Kit.ROMAINS[Kit.age]), Kit.texte(38, Kit.NOMS[Kit.age], Kit.LIMBE), Kit.texte(25, "Vers " + Age2.DATES[Kit.age], Kit.DOUX)])
	neuve.modulate.a = 0.0
	await _passer(0.1 if reduit else 0.8, func(x: float):
		_fond.modulate.a = x
		page.modulate.a = 1.0 - minf(1.0, x * 2.0)
		neuve.modulate.a = maxf(0.0, x * 2.0 - 1.0))
	ancien.queue_free()
	await _passer(1.5, func(_x: float): pass)
	get_viewport().disable_3d = false
	await _passer(0.13 if reduit else 1.1, func(x: float): _tout.modulate.a = 1.0 - x)
	queue_free()


## Avance f de 0 à 1 en tant de secondes ; une image longue ne fait pas de saut.
func _passer(duree: float, f: Callable) -> void:
	var t := 0.0
	while t < duree:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05) * (VITE if _presse else 1.0)
		f.call(minf(1.0, t / duree))


func _toile(cours := 0.0) -> ColorRect:
	var c := ColorRect.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CERNES
	m.set_shader_parameter("fond", Kit.FOND.darkened(0.4) if Kit.age == 1 else Kit.FOND)
	m.set_shader_parameter("cerne", Kit.LIMBE)
	m.set_shader_parameter("cours", cours)
	c.material = m
	var tailler := func(): m.set_shader_parameter("ratio", c.size.x / maxf(1.0, c.size.y))
	c.resized.connect(tailler)
	_tout.add_child(c)
	tailler.call()
	return c


func _page(lignes: Array) -> VBoxContainer:
	var v := Kit.pile(10)
	v.theme = Kit.theme()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in lignes:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_pages.add_child(v)
	return v


## Ce que le passage a changé, pour la fenêtre qui suit : [icône, titre, phrase].
static func changements(village, gens: Array) -> Array:
	if village.age > 2:
		return [_vers_la_cite, _vers_la_ville, _vers_la_renaissance, _vers_l_industrie, _vers_l_ere_moderne][village.age - 3].call(village, gens)
	var o := [["home", "La maison communautaire", "Elle a remplacé la grande tente, au même endroit : le village se dirige d'ici."]]
	if village.sait("2A1"):
		var n: int = village.finis("parcelles").size()
		var quoi: String = ["Le champ remplace les parcelles", "Vos parcelles sont devenues un champ"][n] if n < 2 else "Vos %d parcelles sont devenues des champs" % n
		o.append(["epi", "Agriculture", quoi + " : deux fois plus de grain à chaque récolte."])
	if village.sait("2A2"):
		var n: int = village.finis("ferme").size()
		var quoi: String = ["L'enclos d'élevage remplace la ferme", "Votre ferme est devenue un enclos d'élevage"][n] if n < 2 else "Vos %d fermes sont devenues des enclos d'élevage" % n
		o.append(["troupeau", "Domestication animale", quoi + " : viande, lait et laine, deux fois plus de nourriture par bête."])
	o.append(_descendants(gens))
	o.append(["bouclier", "Des pillards viendront", "Dans %d jours, puis tous les %d jours environ, ils viendront prendre vos réserves. La Défense villageoise ouvre les combattants et la palissade." % [int(Combat.PREMIER), int(Combat.ENTRE)]])
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos autres bâtiments et vos %d évolutions sont toujours là." % village.combien_acquises()])
	return o


static func _vers_la_cite(village, gens: Array) -> Array:
	var o := [["home", "Le centre administratif", "Il a remplacé la maison communautaire, au même endroit : la cité se dirige d'ici."]]
	var n: int = village.finis("grenier").size()
	if n > 0:
		o.append(["graine", "Le grenier est agrandi" if n == 1 else "Les greniers sont agrandis", "La cité garde deux fois plus de nourriture : %s." % Kit.nombre(village.plafond())])
	if not village.finis("metallurgie").is_empty():
		o.append(["cuivre", "La forge", "Elle a remplacé l'atelier de métallurgie primitive, au même endroit : elle travaille le cuivre, et travaillera le fer."])
	o.append(_descendants(gens))
	if village.gens.combat.repaire.debout():
		o.append(["repaire", "Le repaire des pillards", "Ils se sont fortifiés %s, et leurs raids partent de là. Le Camp militaire forme l'infanterie et les machines de siège : la maison de leur chef abattue, plus aucun raid ne viendra." % village.gens.combat.du_cote(village.gens.combat.repaire.pos)])
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos autres bâtiments, vos routes et vos %d évolutions sont toujours là." % village.combien_acquises()])
	o.append(["evolutions", "%d évolutions à chercher" % Age3.EVOS.size(), "La Monnaie ouvre le marché, l'Écriture les lois et l'impôt, l'Ingénierie civile les ponts. On bâtit d'abord à moins de %d m du centre ; l'Administration territoriale double cette distance." % int(Age3.TERRITOIRE)])
	return o


static func _vers_la_ville(village, gens: Array) -> Array:
	var o := [["home", "Le bâtiment administratif", "Il a remplacé le centre administratif, au même endroit : la ville se dirige d'ici."]]
	o.append_array(_rues(village))
	if village.gens.combat.repaire.debout():
		o.append(["repaire", "Le fort des pillards", "Ils ont rebâti leur repaire en pierre, %s, et portent des armures. Seule la bombarde, que forme l'arsenal, perce ces murs. Ils reviendront dans %d jours au plus tôt." % [village.gens.combat.du_cote(village.gens.combat.repaire.pos), int(Age4.REPIT_J)]])
	o.append(_descendants(gens))
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos bâtiments, vos routes, vos zones et vos %d évolutions sont toujours là." % village.combien_acquises()])
	o.append(["evolutions", "%d évolutions à chercher" % Age4.EVOS.size(), "L'Artisanat urbain ouvre l'atelier, les Réseaux marchands la Grande Halle, les Techniques de construction les maisons à étages, le chantier naval et l'université. Le Domaine seigneurial cherche tout ce qui touche aux champs, l'Arsenal et le Château fort tout ce qui touche à l'armée."])
	return o


static func _vers_la_renaissance(village, gens: Array) -> Array:
	var o := [["home", "L'hôtel de ville", "Il a remplacé le bâtiment administratif, au même endroit : la ville se dirige d'ici."]]
	var n: int = village.finis("grenier").size()
	if n > 0:
		o.append(["domaine", "La Ferme royale" if n == 1 else "Les Fermes royales", "%s : la même réserve, au même endroit. C'est le monument de la zone agricole." % (("Elle a remplacé le moulin" if n == 1 else "Elles ont remplacé les moulins") if village.sait("4B2") else ("Elle a remplacé le grenier" if n == 1 else "Elles ont remplacé les greniers"))])
	if not village.finis("halle").is_empty():
		o.append(["halle", "La Bourse", "Elle a remplacé la Grande Halle : les foires et les commandes s'y tiennent maintenant. On y signe aussi des contrats : une livraison chaque jour, à prix fixe."])
	if not village.finis("chantier_naval").is_empty():
		o.append(["galion", "Le Grand arsenal naval", "Il a remplacé le chantier naval : la Construction navale y ouvrira les galions."])
	if village.gens.combat.repaire.debout():
		o.append(["repaire", "Le fort des pillards", "Ils lui ont donné des bastions, %s, et leurs raids amènent des canons, qui visent votre château. L'Artillerie ouvre le canon mobile, les Armes à feu le mousquetaire, la Fortification bastionnée la forteresse. Ils reviendront dans %d jours au plus tôt." % [village.gens.combat.du_cote(village.gens.combat.repaire.pos), int(Age4.REPIT_J)]])
	o.append(["fer", "Le fer remplace la pierre", "Les rochers donnent maintenant du minerai, et votre pierre est devenue autant de fer : %s." % Kit.nombre(village.gens.stock.pierre)])
	o.append_array(_rues(village))
	o.append(_descendants(gens))
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos bâtiments, vos routes, vos zones et vos %d évolutions sont toujours là." % village.combien_acquises()])
	o.append(["evolutions", "%d évolutions à chercher" % Age5.EVOS.size(), "Les Sciences ouvrent la Fonderie royale, les Mécanismes et la Production manufacturière les manufactures et la zone industrielle, la Cartographie l'explorateur, l'Administration l'intendance. La banque se bâtit tout de suite. La Manufacture d'armes et la Fonderie d'artillerie cherchent ce qui touche à l'armée."])
	return o


static func _vers_l_industrie(village, gens: Array) -> Array:
	var o := [["home", "La préfecture", "Elle a remplacé l'hôtel de ville, au même endroit : la ville se dirige d'ici."]]
	var n: int = village.finis("grenier").size()
	if n > 0:
		o.append(["domaine", "La Halle aux grains" if n == 1 else "Les Halles aux grains", "%s : la même réserve, au même endroit. C'est le monument de la zone agricole." % ("Elle a remplacé la Ferme royale" if n == 1 else "Elles ont remplacé les Fermes royales")])
	if not village.finis("halle").is_empty():
		o.append(["halle", "Le Grand magasin", "Il a remplacé la Bourse : les foires, les commandes et les contrats s'y tiennent maintenant, aux mêmes prix."])
	if village.gens.combat.repaire.debout():
		o.append(["repaire", "Le fort des pillards", "Ils l'ont retranché, %s, et un sur deux a maintenant un fusil. La Sidérurgie fait de la forteresse un fort moderne : il y cherche les Fortifications et réserve, qui arment un habitant sur %d à chaque alerte. Ils reviendront dans %d jours au plus tôt." % [village.gens.combat.du_cote(village.gens.combat.repaire.pos), Age6.RESERVE, int(Age4.REPIT_J)]])
	if village.royaume.charbon.is_empty():
		o.append(["charbon", "Le charbon par contrat", "Votre terre n'en a pas : tant que ce contrat court, la mine se bâtit n'importe où, comme un dépôt."])
	o.append_array(_rues(village))
	o.append(_descendants(gens))
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos bâtiments, vos routes, vos zones, votre armée et vos %d évolutions sont toujours là." % village.combien_acquises()])
	o.append(["evolutions", "%d évolutions à chercher" % Age6.EVOS.size(), "Commencez par la Machine à vapeur, à la préfecture : elle double la production des manufactures et ouvre la mine de charbon et l'usine mécanique. L'hôpital, l'école publique et le centre de transmissions se bâtissent tout de suite."])
	return o


static func _vers_l_ere_moderne(village, gens: Array) -> Array:
	var o := [["home", "Le centre de contrôle", "Il a remplacé la préfecture, au même endroit : la ville se dirige d'ici."]]
	var n: int = village.finis("grenier").size()
	if n > 0:
		o.append(["domaine", "La Ferme mécanisée" if n == 1 else "Les Fermes mécanisées", "%s : la même réserve, au même endroit. C'est le monument de la zone agricole." % ("Elle a remplacé la Halle aux grains" if n == 1 else "Elles ont remplacé les Halles aux grains")])
	if not village.finis("halle").is_empty():
		o.append(["halle", "Le Palais des expositions", "Il a remplacé le Grand magasin : les rayons, les foires, les commandes et les contrats s'y tiennent maintenant, aux mêmes prix."])
	if village.gens.combat.repaire.debout():
		o.append(["repaire", "Les pillards", "Ils n'ont pas changé : %s, avec un fusil sur deux. Ils reviendront dans %d jours au plus tôt." % [village.gens.combat.du_cote(village.gens.combat.repaire.pos), int(Age4.REPIT_J)]])
	o.append_array(_rues(village))
	o.append(_descendants(gens))
	o.append(["acquis", "Rien n'est perdu", "Vos réserves, vos bâtiments, vos routes, vos zones, vos équipes, votre armée et vos %d évolutions sont toujours là." % village.combien_acquises()])
	o.append(["evolutions", "La suite de l'Âge VII", "Ses évolutions et ses autres bâtiments ne sont pas encore dans le jeu. Tout ce que l'Âge VI permet reste possible : bâtir, chercher, diriger, commercer."])
	return o


## La ville que l'on refait, s'il y a des maisons à refaire.
static func _rues(village) -> Array:
	if not village.rues.en_cours():
		return []
	var n: int = village.rues.total
	return [["batir", "La ville se refait rue par rue", "%s en %d jours, du monument vers le bord, contre %d %s par maison. Les habitants restent chez eux et gardent leur travail ; vous pouvez arrêter les travaux et les reprendre." % ["Une rue" if n == 1 else "%d rues" % n, int(Age4.RUES_J), Age4.RUE_PIERRE, "pierres" if village.age < 5 else village.nom_res("pierre")]]]


static func _descendants(gens: Array) -> Array:
	return ["groupe", "Les descendants", "Chacun a laissé sa place à quelqu'un de sa famille, dans la même maison et au même travail.%s" % (" %s descend %s." % [gens[0].nom, de(gens[0].ancetre)] if not gens.is_empty() else "")]


## « d'Aro », « de Kia »
static func de(nom: String) -> String:
	return ("d'" if nom.left(1).to_upper() in "AEIOUYÂÉÈÊÎÔ" else "de ") + nom

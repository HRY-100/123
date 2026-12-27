extends "res://bench/ui/fenetre.gd"
## Toutes les parties enregistrées, la plus récente d'abord : les parties sur des planètes, puis
## les villes hors planète (emplacements 1 à 3 et sauvegarde automatique). En ville, la même
## fenêtre sert à enregistrer. Le satellite marque la ligne sous la souris ou au clavier.

const Parties := preload("res://bench/parties.gd")
const Apercu := preload("res://bench/ui/apercu_systeme.gd")
const Satellite := preload("res://bench/ui/satellite.gd")
const Camp := preload("res://bench/ages/sauvegarde.gd")
const CARTES := ["Plaine", "Rivière", "Littoral", "Collines", "Lacs", "Montagnes"]

signal partie_choisie(p: Dictionary)
signal ville_choisie(slot: int)
signal camp_choisi                  # celui commencé avant les planètes
signal enregistrer_ici(slot: int)   # 0 : la partie en cours, sur sa planète

var confirmation                 # confirmation.gd
var enregistrer := false         # sinon : charger
var ville_en_cours := ""         # ville de planète en cours : ligne « Partie en cours »
var satellite := Satellite.new(Satellite.GAUCHE)
var _ligne_vue: PanelContainer


func _init() -> void:
	super(1360.0, 640.0)
	satellite.retrait = 30.0
	satellite.zone = defil
	cadre.add_child(satellite)


func ouvrir() -> void:
	remplir()
	super()


func remplir() -> void:
	titrer("Sauvegarder la partie" if enregistrer else "Charger une partie")
	if pied.get_child_count() == 0:
		pied.add_child(Kit.bouton("Retour", fermer, 220.0, 66.0))
	satellite.fx = fx
	satellite.viser(null)
	_ligne_vue = null
	Kit.vider(corps)
	_remplir()
	Kit.focaliser(corps)


func _remplir() -> void:
	if enregistrer:
		_remplir_enregistrer()
		return
	var parties := Parties.liste()
	var villes := Parties.sauvegardes()
	var camp := Camp.lire()
	if parties.is_empty() and villes.is_empty() and camp.is_empty():
		corps.add_child(Kit.texte(26, "Aucune partie enregistrée pour l'instant.", Kit.DOUX, true))
		corps.add_child(Kit.texte(21, "Lancez une nouvelle partie : elle apparaîtra ici.", Kit.DISCRET, true))
	for p in parties:
		corps.add_child(_partie(p))
	if not camp.is_empty():
		var d := Parties.dire_camp({"age": Camp.age(camp), "jour": camp.get("jour", 1), "pop": (camp.gens as Array).size()})
		corps.add_child(_ligne(null, "Camp hors planète", d.left(1).to_upper() + d.substr(1), "Enregistré le %s" % Kit.date_unix(int(FileAccess.get_modified_time(Camp.chemin))),
			"Charger", camp_choisi.emit, Callable(), corps.get_child_count() == 0))
	if not villes.is_empty():
		corps.add_child(Kit.texte(22, "Villes hors planète", Kit.DISCRET))
	for v in villes:
		corps.add_child(_ville(v))


func _remplir_enregistrer() -> void:
	if ville_en_cours != "":
		corps.add_child(_ligne(null, ville_en_cours, "Partie en cours, sur sa planète", "", "Enregistrer", enregistrer_ici.emit.bind(0), Callable(), true))
		corps.add_child(Kit.texte(22, "Garder une copie", Kit.DISCRET))
	for s in range(1, Parties.EMPLACEMENTS + 1):
		var r := Parties.resume(Parties.chemin(s))
		var plein := r.has("name")
		corps.add_child(_ligne(_vignette(s) if plein else null, str(r.name) if plein else "Emplacement libre",
			"Emplacement %d%s" % [s, " · %s habitants" % Kit.nombre(int(r.pop)) if plein else ""],
			"Enregistrée le %s" % Kit.date_lisible(str(r.date)) if plein else "", "Remplacer" if plein else "Enregistrer ici",
			enregistrer_ici.emit.bind(s), _supprimer_ville.bind(s, str(r.get("name", ""))) if plein else Callable(), ville_en_cours == "" and not plein))


func _partie(p: Dictionary) -> Control:
	var a := Apercu.new(int(p.graine))
	a.anime = false
	var n: int = p.villes.size()
	var ages := bool(p.get("ages", false))
	var quoi := "aucune ville" if n == 0 else ("%d ville%s · %s habitants" % [n, "s" if n > 1 else "", Kit.nombre(int(p.pop))])
	if ages:   # commencée à l'Âge I
		quoi = "le camp reste à installer" if n == 0 else ("%d lieux · %s personnes" % [n, Kit.nombre(int(p.pop))] if n > 1 else Parties.dire_camp(p.derniere))
	var d := "partie d'avant" if bool(p.get("avant", false)) else "difficulté %s" % str(Parties.DIFFICULTES[int(p.difficulte)][0]).to_lower()
	var detail := "Enregistrée le %s" % Kit.date_unix(int(p.maj)) if int(p.maj) > 0 else ""
	if not (p.derniere as Dictionary).is_empty():
		detail = "%s : %s · %s" % ["Dernier lieu" if ages else "Dernière ville", p.derniere.get("nom", "?"), detail.to_lower()]
	return _ligne(a, Parties.nom(p), "%s · %s" % [d.left(1).to_upper() + d.substr(1), quoi], detail, "Charger", partie_choisie.emit.bind(p),
		Callable() if bool(p.get("avant", false)) else _supprimer_partie.bind(p), corps.get_child_count() == 0)


func _ville(e: Dictionary) -> Control:
	var s: int = e.slot
	var r: Dictionary = e.resume
	var auto := s >= Parties.AUTO_A
	var carte: String = CARTES[int(r.map)] if int(r.map) >= 0 and int(r.map) < CARTES.size() else "Planète"
	return _ligne(_vignette(s), str(r.name), "%s · %s · %s habitants" % ["Sauvegarde automatique" if auto else "Emplacement %d" % s, carte, Kit.nombre(int(r.pop))],
		"Enregistrée le %s" % Kit.date_lisible(str(r.date)), "Charger", ville_choisie.emit.bind(s), Callable() if auto else _supprimer_ville.bind(s, str(r.name)), corps.get_child_count() == 0)


## Aperçu de la ville, pris au moment de la sauvegarde.
func _vignette(slot: int) -> Control:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var c := Parties.chemin(slot).trim_suffix(".json") + ".png"
	if FileAccess.file_exists(c):
		var img := Image.load_from_file(c)
		if img:
			t.texture = ImageTexture.create_from_image(img)
	return t


func _ligne(image: Control, nom: String, sous: String, detail: String, action: String, cb: Callable, suppr: Callable, premier: bool) -> PanelContainer:
	var boite := PanelContainer.new()
	boite.add_theme_stylebox_override("panel", Kit.cadre(Kit.CARTE, 26, Kit.LISERE, 16))
	(boite.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 60.0
	boite.mouse_filter = Control.MOUSE_FILTER_PASS
	boite.mouse_entered.connect(_viser_ligne.bind(boite))
	var f := Kit.flot(18)
	f.mouse_filter = Control.MOUSE_FILTER_PASS
	boite.add_child(f)
	if image != null:
		var cadre_ := PanelContainer.new()
		cadre_.add_theme_stylebox_override("panel", Kit.cadre(Kit.CREUX, 16, Kit.RIEN, 0))
		cadre_.custom_minimum_size = Vector2(200, 112)
		cadre_.clip_contents = true
		cadre_.add_child(image)
		f.add_child(cadre_)
	var v := Kit.pile(3)
	v.custom_minimum_size.x = 380
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := Kit.texte(26, nom, Kit.TEXTE, true)
	t.add_theme_font_override("font", Kit.police("fort"))
	v.add_child(t)
	v.add_child(Kit.texte(20, sous, Kit.DOUX, true))
	if detail != "":
		v.add_child(Kit.texte(18, detail, Kit.DISCRET, true))
	f.add_child(v)
	var bs := Kit.rangee(10)
	bs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b := Kit.bouton(action, cb, 230.0, 68.0)
	bs.add_child(b)
	if suppr.is_valid():
		var x := Kit.bouton("", suppr, 68.0, 68.0)
		x.tooltip_text = "Supprimer"
		if fx:
			x.icon = fx.icon("trash", 28, Color.WHITE)
			Kit.teinter_icone(x, Kit.MAUVAIS)
			x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			x.text = "×"
		bs.add_child(x)
	f.add_child(bs)
	boite.set_meta("action", b)
	for q in bs.get_children():
		q.mouse_entered.connect(_viser_ligne.bind(boite))
		q.focus_entered.connect(_viser_ligne.bind(boite))
	if premier:
		_viser_ligne(boite)
	return boite


## Ligne choisie : bord de lumière, bouton ivoire, satellite.
func _viser_ligne(boite: PanelContainer) -> void:
	if boite == _ligne_vue:
		return
	for l in [_ligne_vue, boite]:
		if is_instance_valid(l):
			var ici: bool = l == boite
			var st := l.get_theme_stylebox("panel") as StyleBoxFlat
			st.border_color = Kit.LIMBE if ici else Kit.LISERE
			st.bg_color = Kit.CHOISI if ici else Kit.CARTE
			var b: Button = l.get_meta("action")
			if ici:
				Kit.principal(b)
			else:
				Kit.ordinaire(b)
	_ligne_vue = boite
	satellite.viser(boite)


func _depart_clavier() -> Control:
	return _ligne_vue.get_meta("action") if _ligne_vue else super()


func _supprimer_partie(p: Dictionary) -> void:
	var n: int = p.villes.size()
	confirmation.demander("Supprimer cette partie ?", "%s%s : tout sera effacé définitivement." % [Parties.nom(p), " et %s" % ("sa ville" if n == 1 else "ses %d villes" % n) if n > 0 else ""],
		"Supprimer", func(): Parties.supprimer(p); remplir())


func _supprimer_ville(slot: int, nom: String) -> void:
	confirmation.demander("Supprimer « %s » ?" % nom, "L'emplacement %d sera effacé définitivement, aperçu compris." % slot,
		"Supprimer", func(): Parties.supprimer_ville(slot); remplir())

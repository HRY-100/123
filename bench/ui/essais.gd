extends "res://bench/ui/fenetre.gd"
## Choisir un essai : l'âge, puis la situation. La partie s'ouvre toute bâtie, dans son propre fichier.
## Depuis le projet, la même fenêtre lance aussi les essais automatiques (outils/tests/serie.gd) ; ils ne font
## pas partie du jeu exporté.

const Essai := preload("res://bench/ages/essai.gd")
const Fichier := preload("res://bench/ages/sauvegarde.gd")
const SERIE := "res://outils/tests/serie.gd"

signal lancee(demande: Dictionary)

var age := 1
var situation := "ville"
var serie                                # essais automatiques, ou null
var _ages := {}
var _situations := {}
var _reprendre: Button
var _lancer: Button
var _b_serie: Button
var _etat: Label
var _echecs: Label
var _copier: Button


func _init() -> void:
	super(1180.0)
	titrer("Environnement de test", "Une ville toute prête, à part : vos vraies parties ne sont ni lues ni modifiées.")
	corps.add_child(Kit.texte(22, "Âge", Kit.DISCRET))
	var r := Kit.rangee(14)
	corps.add_child(r)
	var groupe := ButtonGroup.new()
	for a in range(1, Fichier.AGES + 1):
		var v := Kit.pile(2)
		for l in [Kit.titre(40, Kit.ROMAINS[a]), Kit.texte(21, Kit.NOMS[a], Kit.DOUX, true)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		var c := Kit.carte_choix(v, groupe, _choisir_age.bind(a))
		r.add_child(c[0])
		_ages[a] = c[1]
	corps.add_child(Kit.texte(22, "Situation", Kit.DISCRET))
	r = Kit.rangee(14)
	corps.add_child(r)
	groupe = ButtonGroup.new()
	for s in Essai.SITUATIONS:
		var v := Kit.pile(6)
		v.add_child(Kit.titre(27, s[1]))
		v.add_child(Kit.texte(20, s[2], Kit.DISCRET, true))
		var c := Kit.carte_choix(v, groupe, _choisir_situation.bind(s[0]))
		r.add_child(c[0])
		_situations[s[0]] = [c[1], c[0]]
	_automatiques()
	var b := Kit.bouton("Fermer", fermer, 0.0, 76.0)
	_reprendre = Kit.bouton("Reprendre le dernier essai", func(): lancee.emit({"action": "reprendre", "essai": {}}), 0.0, 76.0)
	_lancer = Kit.principal(Kit.bouton("Ouvrir", _ouvrir_la_partie, 0.0, 76.0))
	for x in [b, _reprendre, _lancer]:
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pied.add_child(x)


func ouvrir() -> void:
	_reprendre.visible = FileAccess.file_exists(Essai.fichier)
	(_ages[age] as Button).button_pressed = true
	_choisir_age(age)
	(_situations[situation][0] as Button).button_pressed = true
	_dire_la_serie()
	super()


func _depart_clavier() -> Control:
	return _lancer


func _choisir_age(a: int) -> void:
	age = a
	var dernier := a >= Fichier.AGES    # l'âge suivant n'est pas encore dans le jeu
	(_situations.veille[0] as Button).disabled = dernier
	(_situations.veille[1] as Control).modulate.a = 0.4 if dernier else 1.0
	if dernier and situation == "veille":
		situation = "ville"
		(_situations.ville[0] as Button).button_pressed = true


func _choisir_situation(s: String) -> void:
	situation = s


func _ouvrir_la_partie() -> void:
	lancee.emit({"action": "nouveau", "graine": Essai.GRAINE, "essai": {"age": age, "situation": situation}})


# --- Les essais automatiques -------------------------------------------------------------------------------

func _automatiques() -> void:
	if not ResourceLoader.exists(SERIE):
		return
	corps.add_child(Kit.texte(22, "Essais automatiques", Kit.DISCRET))
	var r := Kit.rangee(18)
	corps.add_child(r)
	_b_serie = Kit.bouton("Tout vérifier", _basculer_la_serie, 260.0, 64.0)
	r.add_child(_b_serie)
	_etat = Kit.texte(21, "", Kit.DOUX, true)
	_etat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(_etat)
	_copier = Kit.bouton("Copier les résultats", func(): DisplayServer.clipboard_set(serie.rapport()), 0.0, 64.0)
	r.add_child(_copier)
	_echecs = Kit.texte(20, "", Kit.TEXTE, true)
	corps.add_child(_echecs)


func _basculer_la_serie() -> void:
	if serie != null and serie.en_cours():
		serie.arreter()
	else:
		serie = load(SERIE).new()
		serie.commencer()
	_dire_la_serie()


func _process(_dt: float) -> void:
	if serie != null and serie.en_cours():
		if serie.suivre() or Engine.get_process_frames() % 30 == 0:
			_dire_la_serie()


func _dire_la_serie() -> void:
	if _etat == null:
		return
	var va: bool = serie != null and serie.en_cours()
	_b_serie.text = "Arrêter" if va else "Tout vérifier"
	_copier.visible = serie != null and not serie.resultats.is_empty()
	_etat.text = serie.dire() if serie != null else "Le jeu se vérifie lui-même, sans image, sur les processeurs libres. Vous pouvez continuer à jouer."
	var l: Array = serie.echecs() if serie != null else []
	_echecs.visible = not l.is_empty()
	_echecs.text = "\n".join(l.slice(0, 8))


func _exit_tree() -> void:
	if serie != null:
		serie.arreter()

extends Control
## Écran d'accueil provisoire (lot R0) : explorateur du référentiel civ-1.
## À gauche les 12 âges, à droite les fiches de l'âge choisi.

var _ages: ItemList
var _arbre: Tree
var _etat: Label
var _detail: RichTextLabel


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for c in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		marge.add_theme_constant_override(c, 24)
	add_child(marge)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	marge.add_child(col)

	var titre := Label.new()
	titre.text = "Age of Serenity — référentiel des 12 âges"
	titre.add_theme_font_size_override("font_size", 32)
	col.add_child(titre)

	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 24)
	col.add_child(haut)
	_etat = Label.new()
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(_etat)
	var bouton := Button.new()
	bouton.text = "Explorer le monde (lot R1)"
	bouton.name = "BoutonMonde"
	bouton.add_theme_font_size_override("font_size", 20)
	bouton.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/monde.tscn"))
	haut.add_child(bouton)

	var ligne := HSplitContainer.new()
	ligne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(ligne)

	_ages = ItemList.new()
	_ages.custom_minimum_size = Vector2(420, 0)
	_ages.item_selected.connect(_sur_age)
	ligne.add_child(_ages)

	var droite := VSplitContainer.new()
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(droite)

	_arbre = Tree.new()
	_arbre.columns = 4
	_arbre.column_titles_visible = true
	for i in 4:
		_arbre.set_column_title(i, ["Nom", "Catégorie", "Sous-catégorie", "Statut"][i])
	_arbre.hide_root = true
	_arbre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arbre.item_selected.connect(_sur_fiche)
	droite.add_child(_arbre)

	_detail = RichTextLabel.new()
	_detail.custom_minimum_size = Vector2(0, 220)
	_detail.selection_enabled = true
	_detail.bbcode_enabled = true
	droite.add_child(_detail)

	_remplir()


func _remplir() -> void:
	var ref: Referentiel = Donnees.ref
	var n_err := ref.erreurs.size()
	_etat.text = "%d fiches chargées — %s" % [ref.nombre(), "aucune erreur de format" if n_err == 0 else "%d erreur(s), voir la console" % n_err]
	for age in range(1, 13):
		_ages.add_item("%s  (%d)" % [ref.titre_age(age), ref.nombre_par(age)])
	if _ages.item_count > 0:
		_ages.select(0)
		_sur_age(0)


func _sur_age(i: int) -> void:
	var ref: Referentiel = Donnees.ref
	_arbre.clear()
	_detail.text = ""
	var racine := _arbre.create_item()
	for f in ref.fiches(i + 1):
		var it := _arbre.create_item(racine)
		it.set_text(0, f["nom_fr"])
		it.set_text(1, f["categorie"])
		it.set_text(2, str(f["sous_categorie"]) if f["sous_categorie"] != null else "")
		it.set_text(3, f["statut_validation"])
		it.set_metadata(0, f["id"])


func _sur_fiche() -> void:
	var it := _arbre.get_selected()
	if it == null:
		return
	var f: Dictionary = Donnees.ref.fiche(it.get_metadata(0))
	_detail.text = "[b]%s[/b]  (%s)\n%s\n\nPériode : %s\nSource : %s" % [f["nom_fr"], f["id"], f["description"], f["periode_historique"], f["source"]]

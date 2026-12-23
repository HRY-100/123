extends SceneTree
## Intervention I-01-01 : corrections ponctuelles (T-GOV-08, T-SAV-14).
## godot --headless --path . -s res://outils/tests/test_i0101.gd
## Doit finir par « TEST i0101 : N réussis, 0 échecs », et le journal ne doit contenir
## aucune ligne « raw_to_base64 » (erreur de Marshalls sur un tableau vide).
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")

var g
var t := 0.0
var step := 0
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func _run() -> void:
	# --- T-SAV-14 : sauvegarde d'une ville sans agents (A11) ---
	g._ui._close_menu()
	await g._new_game(0, "Vide", 50000.0)
	check("ville vide : aucun agent", g._citizens.count == 0, "(%d agents)" % g._citizens.count)
	print("TEST repère : début de la sauvegarde de la ville vide")
	var d: Dictionary = g._citizens.save_data({})
	print("TEST repère : fin de la sauvegarde de la ville vide")
	check("ville vide : tableaux écrits vides", str(d.home) == "" and str(d.age) == "" and str(d.hh_prof) == "" and str(d.work) == "", str(d))
	check("ville vide : relecture sans incohérence", g._citizens.load_data(d, []) and g._citizens.count == 0)

	# Même texte qu'avant pour un tableau non vide (format de sauvegarde inchangé).
	var raw := PackedByteArray([1, 2, 3, 250])
	check("_b64 identique à Marshalls si non vide", g._citizens._b64(raw) == Marshalls.raw_to_base64(raw))

	# --- T-GOV-08 : aucun chemin ne dépasse 20 % d'impôt ---
	await VilleRef.build(g)
	var z: int = g.Z_IND
	g._tax[z] = 18
	g._tax_vote[z] = 18   # I-08-01 : les dilemmes votent un taux (appliqué à la clôture du mois)
	g._missions._dilemma = {"id": "essai", "title": "Essai d'impôt", "text": "",
		"a": ["Hausse", {"tax": {z: 10}}], "b": ["Rien", {}]}
	g._missions._choose(0)
	g._apply_tax_votes()
	check("dilemme : impôt plafonné à 20", int(g._tax[z]) == 20, "(%d)" % int(g._tax[z]))
	g._missions._dilemma = {"id": "essai", "title": "Essai d'impôt", "text": "",
		"a": ["Baisse", {"tax": {z: -30}}], "b": ["Rien", {}]}
	g._missions._choose(0)
	g._apply_tax_votes()
	check("dilemme : impôt plancher à 0", int(g._tax[z]) == 0, "(%d)" % int(g._tax[z]))
	g._tax[z] = 19
	g._tax_vote[z] = 19
	g._change_tax(z, 5)
	g._apply_tax_votes()
	check("interface : impôt plafonné à 20", int(g._tax[z]) == 20, "(%d)" % int(g._tax[z]))
	g._tax[z] = 9
	g._tax_vote[z] = 9
	check("invariants actifs", Inv.check_all(g).is_empty(), str(Inv.check_all(g)))

	# --- Texte du dilemme « canicule » sans organisme réel ---
	var src := FileAccess.get_file_as_string("res://bench/missions.gd")
	check("aucun « Météo-France » dans missions.gd", src.find("Météo-France") < 0)
	check("dilemme canicule toujours présent (I-08-02 : température simulée, « service météo »)", src.find("\"canicule\"") >= 0 and src.find("service météo") >= 0)

	print("TEST i0101 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 300.0

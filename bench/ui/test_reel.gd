extends "res://bench/ui/fenetre.gd"
## Mesures et scénarios de test sur la vraie partie en cours.

var game
var diag
var _capture: Button
var _status: Label
var _scenario_status: Label
var _confirmer: Button
var _pending := ""
var _refresh := 0.0
var _last_report := ""
var _scenarios := [
	["fire", "Déclencher un incendie"],
	["medical", "Déclencher un malaise"],
	["accident", "Déclencher un accident"],
	["theft", "Déclencher un cambriolage"],
]


func _init() -> void:
	super(1120.0)
	titrer("Test en jeu réel", "Mesures dans cette ville et scénarios avec leurs conséquences normales.")
	corps.add_child(Kit.texte(21,
		"Les incidents déclenchés sont réels : dégâts, secours, pertes et changements de simulation restent dans la ville et seront enregistrés par la prochaine sauvegarde.",
		Kit.MAUVAIS, true))
	_capture = Kit.bouton("Démarrer la mesure en jeu", _toggle_capture, 0.0, 76.0)
	_capture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corps.add_child(_capture)
	_status = Kit.texte(20, "Mesure inactive.", Kit.DISCRET, true)
	corps.add_child(_status)
	corps.add_child(Kit.titre(26, "Scénario à déclencher"))
	var row := Kit.rangee(12)
	corps.add_child(row)
	for s in _scenarios:
		var b := Kit.bouton(s[1], _select_scenario.bind(str(s[0])), 250.0, 66.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_scenario_status = Kit.texte(19, "Choisissez un scénario. Il ne partira qu'après confirmation.", Kit.DISCRET, true)
	corps.add_child(_scenario_status)
	_confirmer = Kit.bouton("Confirmer et déclencher", _run_scenario, 0.0, 70.0)
	_confirmer.disabled = true
	_confirmer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corps.add_child(_confirmer)
	pied.add_child(Kit.bouton("Fermer", fermer, 220.0, 68.0))


func configurer(g, diagnostics) -> void:
	game = g
	diag = diagnostics
	theme = g._theme
	fx = g._fx


func ouvrir() -> void:
	_pending = ""
	_confirmer.disabled = true
	_scenario_status.text = "Choisissez un scénario. Il ne partira qu'après confirmation."
	_refresh_status()
	super()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh += delta
	if _refresh >= 0.5:
		_refresh = 0.0
		_refresh_status()


func _refresh_status() -> void:
	if diag == null:
		return
	if diag.real_test_running():
		_status.text = diag.real_test_status()
		_capture.text = "Arrêter et enregistrer le rapport"
	else:
		_status.text = _last_report if _last_report != "" else diag.real_test_status()
		_capture.text = "Démarrer la mesure en jeu"


func _toggle_capture() -> void:
	if diag.real_test_running():
		_last_report = diag.finish_real_test()
	else:
		diag.start_real_test()
		_last_report = ""
	_refresh_status()


func _select_scenario(kind: String) -> void:
	_pending = kind
	_confirmer.disabled = false
	for s in _scenarios:
		if str(s[0]) == kind:
			_scenario_status.text = "%s : conséquences normales, non annulées. Confirmez pour le déclencher." % s[1]
			return


func _run_scenario() -> void:
	if _pending.is_empty():
		return
	var name := _pending
	_pending = ""
	_confirmer.disabled = true
	var result: String = game._dispatch.test_scenario(name) if game._dispatch else "Échec : le système de secours n'est pas prêt."
	if diag.real_test_running():
		diag.record_real_scenario(name, result)
	_scenario_status.text = result

## Benchmark de rendu P-02 : la caméra suit un Path3D (vue de haut → ras du sol)
## toujours de la même façon, pour que les mesures soient comparables.
##
## Utilisation : ajouter un nœud avec ce script dans la scène du quartier,
## renseigner « path » et « camera » dans l'inspecteur.
## Nécessite les autoloads « PerfLog » (et « Quality », facultatif).
extends Node

signal finished(summary: Dictionary)
## Émis quand l'enregistrement des mesures commence (après le préchauffage).
signal started

enum Mode { SINGLE, ENDURANCE }

@export var path: Path3D
@export var camera: Camera3D
## Facultatif : point regardé en permanence (conseillé pour les vues plongeantes).
## Sinon, la caméra regarde devant elle le long du trajet.
@export var look_target: Node3D
@export var mode: Mode = Mode.SINGLE
## Durée d'un passage (descente complète).
@export_range(10.0, 600.0, 1.0) var pass_duration_s := 75.0
## Durée totale en mode ENDURANCE (aller-retour en boucle).
@export_range(1.0, 120.0, 1.0) var endurance_minutes := 30.0
## Temps d'attente avant de mesurer (chargement, compilation des shaders).
@export var warmup_s := 5.0
@export var look_ahead_m := 15.0
@export var autostart := true
@export var quit_when_done := false

var _running := false
var _elapsed := 0.0
var _total := 0.0
var _length := 0.0
var _last_us := 0


func _ready() -> void:
	set_process(false)
	if path == null or camera == null or path.curve == null:
		push_error("BenchmarkRunner : renseigner « path » (avec une courbe) et « camera ».")
		return
	_length = path.curve.get_baked_length()
	if _length <= 0.0:
		push_error("BenchmarkRunner : la courbe du Path3D est vide.")
		return
	camera.current = true
	_place(0.0)
	if autostart:
		start()


func start() -> void:
	if _running or _length <= 0.0:
		return
	_total = pass_duration_s if mode == Mode.SINGLE else endurance_minutes * 60.0
	_elapsed = 0.0
	_place(0.0)

	await get_tree().create_timer(warmup_s).timeout

	var perf = get_node_or_null("/root/PerfLog")
	var quality = get_node_or_null("/root/Quality")
	var preset: String = quality.preset_name() if quality else "NA"
	if perf:
		perf.start("%s_%s" % [preset, Mode.keys()[mode]])
	else:
		push_warning("BenchmarkRunner : autoload « PerfLog » absent, aucune mesure enregistrée.")

	_running = true
	started.emit()
	set_process(true)


func _process(_delta: float) -> void:
	# Temps RÉEL : le trajet dure toujours pareil, quel que soit le réglage de vitesse du jeu.
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		_elapsed += minf((now - _last_us) / 1000000.0, 0.25)  # une interruption ne fait pas sauter le trajet
	_last_us = now
	_place(_ratio_at(_elapsed))
	if _elapsed >= _total:
		_finish()


# Position sur le trajet (0 = départ, 1 = arrivée), avec départ et arrivée en douceur.
func _ratio_at(t: float) -> float:
	var phase := t / pass_duration_s
	var r: float
	if mode == Mode.SINGLE:
		r = clampf(phase, 0.0, 1.0)
	else:
		var f := fmod(phase, 2.0)  # aller puis retour, sans téléportation
		r = f if f <= 1.0 else 2.0 - f
	return ease(r, -2.0)


func _place(ratio: float) -> void:
	var curve := path.curve
	var xf := path.global_transform
	var offset := ratio * _length
	var pos := xf * curve.sample_baked(offset, true)
	camera.global_position = pos

	var target: Vector3
	if look_target:
		target = look_target.global_position
	else:
		var ahead := clampf(offset + look_ahead_m, 0.0, _length)
		if ahead - offset < 0.5:
			return  # fin du trajet : on garde l'orientation actuelle
		target = xf * curve.sample_baked(ahead, true)

	var dir := target - pos
	if dir.length_squared() < 0.0001:
		return
	# Vue presque verticale : on change le vecteur « haut » pour éviter une erreur de look_at.
	var up := Vector3.UP
	if absf(dir.normalized().dot(Vector3.UP)) > 0.98:
		up = Vector3.FORWARD
	camera.look_at(target, up)


func _finish() -> void:
	_running = false
	set_process(false)
	var summary := {}
	var perf = get_node_or_null("/root/PerfLog")
	if perf:
		summary = perf.stop()
	finished.emit(summary)
	if quit_when_done:
		get_tree().quit()

## A-05 : test combiné — la ville (P-02) et la simulation (P-08) en même temps,
## pendant la descente de caméra. Mesure le rendu ET la simulation, puis donne un verdict.
##
## UTILISATION : ouvrir combined_scene.tscn (ou la définir comme scène principale),
## lancer à la vitesse 1.0x, attendre « TEST COMBINÉ TERMINÉ ».
extends "res://bench/bench_scene.gd"

const CitySimScript := preload("res://bench/city_sim.gd")

@export_group("Simulation (A-05)")
@export var sim_agents := 50000
@export var sim_tick_rate := 10.0

var _sim
var _sim_label: Label
var _finished := false
var _speed_buttons := {}
const SPEEDS := [0.0, 1.0, 2.0, 4.0, 8.0]


func _ready() -> void:
	cars_per_block = 0  # les voitures fixes sont remplacées par les véhicules simulés
	super._ready()

	_sim = CitySimScript.new()
	_sim.name = "CitySim"
	_sim.agents = sim_agents
	_sim.tick_rate = sim_tick_rate
	_sim.grid_lines = grid_blocks + 1      # les rues longent les îlots
	_sim.block_size = block_size
	_sim.lane_offset = street_width * 0.25
	add_child(_sim)

	_build_sim_overlay()
	_build_speed_bar()

	var runner = get_node_or_null("BenchmarkRunner")
	if runner:
		runner.finished.connect(_on_benchmark_finished)
		# Les statistiques de simulation repartent de zéro quand l'enregistrement commence.
		runner.started.connect(_sim.reset_stats)


func _process(delta: float) -> void:
	super._process(delta)
	if _sim:
		_sim.set_night(_night)  # phares et feux des voitures
	if _finished or _sim == null:
		return
	_sim_label.text = "SIMULATION : %d agents (%d véhicules) | vitesse %s\nTick : %.1f ms / budget %.0f ms | retards : %d" % [
		sim_agents, int(sim_agents * _sim.vehicle_share), _speed_name(_sim.sim_speed), _sim.last_tick_ms,
		1000.0 / sim_tick_rate, _sim.late_ticks]


func _on_benchmark_finished(render: Dictionary) -> void:
	_finished = true
	var sim: Dictionary = _sim.summary()
	var render_verdict := str(render.get("verdict_indicatif", "inconnu"))
	var sim_verdict := str(sim.get("verdict", "inconnu"))
	var ok := render_verdict.begins_with("OK") and sim_verdict == "OK"
	var global := "✅ A-05 RÉUSSI" if ok else "⚠ A-05 À EXAMINER"

	var lines: Array[String] = []
	lines.append("TEST COMBINÉ TERMINÉ — %s" % global)
	lines.append("Rendu : %s img/s moy., p99 %s ms, images lentes %s %% → %s" % [
		render.get("fps_moyen", "?"), render.get("frame_ms_p99", "?"),
		render.get("images_lentes_pct", "?"), render_verdict])
	lines.append("Simulation : tick moy %s ms, p99 %s ms, max %s ms / budget %s ms, retards %s → %s" % [
		sim.get("tick_moy_ms", "?"), sim.get("tick_p99_ms", "?"), sim.get("tick_max_ms", "?"),
		sim.get("budget_ms", "?"), sim.get("retards", "?"), sim_verdict])

	_sim_label.text = "\n".join(PackedStringArray(lines))
	for l in lines:
		print("A-05 | ", l)


func _build_sim_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 127
	_sim_label = Label.new()
	_sim_label.position = Vector2(24, 260)  # sous le panneau de PerfLog
	_sim_label.add_theme_font_size_override("font_size", 28)
	_sim_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_sim_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_sim_label)
	add_child(layer)


# --- Vitesse de la simulation ----------------------------------------------------

## Barre de boutons en bas à droite : pause, x1, x2, x4, x8.
## Accélère la ville (trafic, habitants, cycle jour/nuit) sans toucher aux mesures,
## qui restent en temps réel.
func _build_speed_bar() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 125
	var bar := HBoxContainer.new()
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -560.0
	bar.offset_right = -24.0
	bar.offset_top = -110.0
	bar.offset_bottom = -24.0
	bar.add_theme_constant_override("separation", 8)
	for spd in SPEEDS:
		var b := Button.new()
		b.text = _speed_name(spd)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(100, 80)
		b.add_theme_font_size_override("font_size", 32)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_set_speed.bind(spd))
		bar.add_child(b)
		_speed_buttons[spd] = b
	layer.add_child(bar)
	add_child(layer)
	_set_speed(1.0)


func _set_speed(spd: float) -> void:
	if _sim:
		_sim.sim_speed = spd
	day_speed = spd
	for k in _speed_buttons.keys():
		_speed_buttons[k].button_pressed = is_equal_approx(k, spd)


func _speed_name(spd: float) -> String:
	return "⏸" if spd <= 0.0 else "x%d" % int(spd)

extends CanvasLayer
## Performances : mesures à l'écran, mesure du coût de chaque partie du rendu et de la
## simulation, qualité automatique (baisse les réglages si l'image ralentit), test
## d'endurance de 30 minutes sur une grande ville, avec un verdict sur l'intérêt du C++.

const CSV_PATH := "user://endurance.csv"
const REAL_TEST_DIR := "user://tests_reels/"
const ENDURANCE_MIN := 30
const TARGET_MS := 16.7

var game
var auto_quality := true
var quality := 0                      # 0 = complet … NIVEAU_MAX = le plus léger
var _overlay: Label
var _panel: PanelContainer
var _panel_label: Label
var _frames: Array[float] = []        # temps d'image (ms), fenêtre glissante
var _cpu: Array[float] = []
var _gpu: Array[float] = []
var _last_us := 0
var _q_acc := 0.0
var _q_good := 0
var _q_attente := 3                   # paliers de 4 s confortables avant de remonter d'un niveau
var _q_monte_ms := -1000000           # dernière remontée
var _regle := false                   # réglages du joueur lus au moins une fois
var _au_repos := false                # cadence réduite (cadence.gd) : qualité automatique suspendue
var _q_mesure := 0                    # niveau à rendre après la mesure des coûts
var _vp_rid: RID
# Mesure des coûts
var _phases: Array = []
var _phase := -1
var _phase_t := 0.0
var _phase_frames: Array[float] = []
var _phase_gpu: Array[float] = []
var _results: Array = []
var _seq: Array[int] = []           # ordre des mesures : référence, partie 1, référence, partie 2…
var _measure_speed := 1.0
# Endurance
var _endurance := false
var _end_t := 0.0
var _min_frames: Array[float] = []
var _min_cpu: Array[float] = []
var _min_gpu: Array[float] = []
var _records: Array = []
var _glow_prev := true
var _begin: Node                     # premier nœud traité à chaque image (début du calcul)
# Mesure passive en vraie partie
var _real_test := false
var _real_elapsed := 0.0
var _real_started_usec := 0
var _real_sample_acc := 0.0
var _real_samples: Array[Dictionary] = []
var _real_loads: Array[Dictionary] = []
var _real_scenarios: Array[Dictionary] = []


## Nœud traité avant tous les autres : note l'heure de début des scripts de l'image.
class _FrameBegin extends Node:
	var t_us := 0
	func _process(_d: float) -> void:
		t_us = Time.get_ticks_usec()


func setup(g) -> void:
	game = g
	layer = 128
	_vp_rid = game.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	# Temps processeur réel = scripts de l'image (du premier au dernier nœud traité) +
	# préparation du rendu. L'ancien indicateur (Performance.TIME_PROCESS) comptait aussi
	# l'attente de la carte graphique : il ne disait pas qui limite.
	process_priority = 1000000
	_begin = _FrameBegin.new()
	_begin.process_priority = -1000000
	add_child(_begin)
	print(hardware_text())
	var root := Control.new()
	root.theme = game._theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_overlay = game._label(20)
	_overlay.position = Vector2(20, 120)
	_overlay.visible = false
	root.add_child(_overlay)
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -520
	_panel.offset_right = 520
	_panel.offset_top = 130
	_panel.visible = false
	root.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_panel_label = game._label(24, false)
	_panel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_label.custom_minimum_size = Vector2(980, 0)
	box.add_child(_panel_label)
	var close: Button = game._make_button("Fermer / arrêter", 980.0, false)
	close.pressed.connect(_close_panel)
	box.add_child(close)


func _exit_tree() -> void:
	if _real_test and game:
		finish_real_test()


func set_overlay(on: bool) -> void:
	on = on and not game._vitrine   # jamais derrière l'écran d'accueil
	_overlay.visible = on
	await game.get_tree().process_frame   # PerfLog est ajouté à la fin de la première image
	var p: Node = game.get_tree().root.get_node_or_null("PerfLog") if game.is_inside_tree() else null
	if p:
		p.show_overlay = on   # images par seconde : même réglage


# --- Mesures ---------------------------------------------------------------------------

func _avg(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0.0
	for v in a:
		t += v
	return t / a.size()


func _p99(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[mini(s.size() - 1, int(s.size() * 0.99))]


func _process(delta: float) -> void:
	if game == null or not game._booted:
		return
	var now := Time.get_ticks_usec()
	var ms := 0.0 if _last_us == 0 else (now - _last_us) / 1000.0
	_last_us = now
	if ms <= 0.0 or ms > 250.0:   # pause, chargement : ignoré
		return
	var cpu := cpu_ms()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
	for pair in [[_frames, ms], [_cpu, cpu], [_gpu, gpu]]:
		pair[0].append(pair[1])
		if pair[0].size() > 120:
			pair[0].pop_front()
	if _overlay.visible and Engine.get_process_frames() % 15 == 0:
		_draw_overlay()
	if _phase >= 0:
		_step_measure(ms, gpu)
	elif auto_quality and not _endurance and not _au_repos:
		_auto_quality(ms)
	if _endurance:
		_step_endurance(ms, cpu, gpu)
	if _real_test:
		_capture_real_test(delta)


func _capture_real_test(delta: float) -> void:
	_real_elapsed = (Time.get_ticks_usec() - _real_started_usec) / 1000000.0
	_real_sample_acc += delta
	if _real_sample_acc < 1.0:
		return
	_real_sample_acc = fmod(_real_sample_acc, 1.0)
	_real_samples.append({
		"t": _real_elapsed,
		"frame": _avg(_frames),
		"p99": _p99(_frames),
		"cpu": _avg(_cpu),
		"gpu": _avg(_gpu),
		"memory": OS.get_static_memory_usage() / 1048576.0,
		"video": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"population": int(game._pop),
		"buildings": game._bld.size(),
		"speed": float(game._sim_speed),
		"quality": quality,
	})
	if _real_samples.size() > 3600:
		_real_samples.pop_front()


func real_test_running() -> bool:
	return _real_test


func start_real_test() -> void:
	if _real_test:
		return
	if _phase >= 0 or _endurance:
		game._show_toast("Arrêtez la mesure des coûts ou le test d'endurance avant le test en jeu réel.")
		return
	_real_test = true
	_real_elapsed = 0.0
	_real_started_usec = Time.get_ticks_usec()
	_real_sample_acc = 0.0
	_real_samples.clear()
	_real_loads.clear()
	_real_scenarios.clear()
	_oublier()


func record_real_load(label: String, started_usec: int, outcome := "OK") -> void:
	if not _real_test:
		return
	_real_loads.append({
		"label": label,
		"ms": (Time.get_ticks_usec() - started_usec) / 1000.0,
		"outcome": outcome,
	})


func record_real_scenario(label: String, outcome: String) -> void:
	if not _real_test:
		return
	_real_scenarios.append({"label": label, "outcome": outcome})


func real_test_status() -> String:
	if not _real_test:
		return "Mesure inactive. Les chargements et performances seront relevés pendant la capture."
	var last: Dictionary = _real_samples.back() if not _real_samples.is_empty() else {}
	var t := int(_real_elapsed)
	var perf := "Collecte des premières mesures…"
	if not last.is_empty():
		perf = "%.1f ms/image (p99 %.1f) · CPU %.1f ms · GPU %.1f ms · mémoire %.0f Mo · %d bâtiments · vitesse ×%.1f · qualité auto %d" % [
			float(last.frame), float(last.p99), float(last.cpu), float(last.gpu), float(last.memory),
			int(last.buildings), float(last.speed), int(last.quality)]
	return "Capture en cours : %d min %02d s · %d chargements · %d scénarios\n%s" % [
		t / 60, t % 60, _real_loads.size(), _real_scenarios.size(), perf]


func finish_real_test() -> String:
	if not _real_test:
		return "Aucune mesure en cours."
	_real_elapsed = (Time.get_ticks_usec() - _real_started_usec) / 1000000.0
	_real_test = false
	var lines := [
		"Test en jeu réel — %s" % Time.get_datetime_string_from_system(),
		hardware_text(),
		"Durée : %.1f s ; vitesse de simulation laissée au joueur ; échantillons : %d." % [_real_elapsed, _real_samples.size()],
		"Ville : %s ; habitants : %d ; bâtiments : %d." % [game._city_name, int(game._pop), game._bld.size()],
	]
	if not _real_samples.is_empty():
		var frames: Array[float] = []
		var p99s: Array[float] = []
		var cpus: Array[float] = []
		var gpus: Array[float] = []
		for s in _real_samples:
			frames.append(float(s.frame))
			p99s.append(float(s.p99))
			cpus.append(float(s.cpu))
			gpus.append(float(s.gpu))
		var first: Dictionary = _real_samples[0]
		var last: Dictionary = _real_samples[-1]
		lines.append("Image : moyenne %.1f ms ; p99 des fenêtres d'une seconde %.1f ms ; CPU moyen %.1f ms ; GPU moyen %.1f ms." % [
			_avg(frames), _p99(p99s), _avg(cpus), _avg(gpus)])
		lines.append("Mémoire : %.0f → %.0f Mo ; vidéo : %.0f → %.0f Mo." % [
			float(first.memory), float(last.memory), float(first.video), float(last.video)])
		lines.append("Population : %d → %d ; bâtiments : %d → %d." % [
			int(first.population), int(last.population), int(first.buildings), int(last.buildings)])
		lines.append("Qualité automatique : %d → %d." % [int(first.quality), int(last.quality)])
	lines.append("Chargements observés :")
	if _real_loads.is_empty():
		lines.append("- Aucun chargement de partie observé pendant la capture.")
	for e in _real_loads:
		lines.append("- %s : %.1f ms (%s)" % [str(e.label), float(e.ms), str(e.outcome)])
	lines.append("Scénarios déclenchés :")
	if _real_scenarios.is_empty():
		lines.append("- Aucun.")
	for e in _real_scenarios:
		lines.append("- %s : %s" % [str(e.label), str(e.outcome)])
	var dir_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REAL_TEST_DIR))
	if dir_error != OK:
		push_error("Impossible de créer le dossier du rapport de test réel (erreur %d)." % dir_error)
		return "Mesure arrêtée, mais impossible de créer le dossier du rapport (erreur %d)." % dir_error
	var path := REAL_TEST_DIR + "rapport_%d.txt" % int(Time.get_unix_time_from_system())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Impossible d'écrire le rapport de test réel : %s (erreur %d)." % [path, FileAccess.get_open_error()])
		return "Mesure arrêtée, mais le rapport n'a pas pu être écrit (erreur %d)." % FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	file.close()
	return "Rapport enregistré : %s" % ProjectSettings.globalize_path(path)


## Fenêtre réduite (I-01-11) : mesures et qualité automatique suspendues (à 20 images par
## seconde, elles baisseraient la qualité pour rien) ; elles repartent de zéro au retour.
func suspend(on: bool) -> void:
	set_process(not on)
	_last_us = 0
	if not on:
		_oublier()


func _oublier() -> void:
	_frames.clear()
	_cpu.clear()
	_gpu.clear()
	_q_acc = 0.0
	_q_good = 0


## Cadence réduite à 30 images par seconde (cadence.gd) : ce n'est pas une lenteur.
func repos(on: bool) -> void:
	_au_repos = on
	_oublier()


## Temps processeur de l'image en cours (ms) : scripts + préparation du rendu de l'image précédente.
func cpu_ms() -> float:
	var script: float = (Time.get_ticks_usec() - _begin.t_us) / 1000.0 if _begin and _begin.t_us > 0 else 0.0
	return script + RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu()


## Matériel et réglages qui pèsent sur la mesure : carte graphique, écran, résolution 3D.
func hardware_text() -> String:
	var types := ["autre", "intégrée", "dédiée", "virtuelle", "processeur"]
	var t := int(RenderingServer.get_video_adapter_type())
	var vp: Viewport = game.get_viewport()
	var win := DisplayServer.window_get_size()
	var scr := DisplayServer.screen_get_size()
	var hz := DisplayServer.screen_get_refresh_rate()
	var msaa: String = ["non", "2×", "4×", "8×"][clampi(int(vp.msaa_3d), 0, 3)]
	var vs := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	return "Carte graphique : %s (%s, %s)\nRendu : %s, %s %s\nFenêtre %d × %d, écran %d × %d à %s Hz, résolution 3D %d %%, anticrénelage %s, synchro verticale %s, limite %s img/s" % [
		RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), types[clampi(t, 0, 4)],
		RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_api_version(), win.x, win.y, scr.x, scr.y,
		("%.0f" % hz) if hz > 0.0 else "?", int(round(vp.scaling_3d_scale * 100.0)), msaa,
		"oui" if vs else "non", str(Engine.max_fps) if Engine.max_fps > 0 else "aucune"]


func _draw_overlay() -> void:
	var lines := ["%.0f img/s   image %.1f ms (p99 %.1f)   CPU %.1f ms   GPU %.1f ms" % [
		1000.0 / maxf(_avg(_frames), 0.1), _avg(_frames), _p99(_frames), _avg(_cpu), _avg(_gpu)]]
	lines.append("Appels de dessin %d   Primitives %dk   Mémoire vidéo %d Mo   Qualité auto : niveau %d" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), quality])
	var keys: Array = game._prof.keys()
	keys.sort_custom(func(a, b): return game._prof[a] > game._prof[b])
	var parts := []
	for k in keys.slice(0, 7):
		parts.append("%s %.1f ms" % [k, game._prof[k] / 1000.0])
	lines.append("Scripts : " + ", ".join(parts))
	_overlay.text = "\n".join(lines)


# --- Qualité automatique ----------------------------------------------------------------

## Niveaux : 1 sans anticrénelage, 2 sans herbe 3D, 3 ombres simples et plus courtes,
## 4 moins de passants, 5 sans sonde de reflets, 6 résolution 3D à 80 %, 7 à 67 % (agrandie par
## FSR). Effets d'écran : reflets (SSR) au niveau 0 seulement, lumière renvoyée (SSIL) jusqu'au 1,
## occlusion (SSAO) jusqu'au 2. Un niveau ne fait que retirer : ce que le joueur a coupé dans les
## paramètres reste coupé (optimisation v1.0).
const NIVEAU_MAX := 7


func _choix(cle: String, defaut):
	return game._ui._opt(cle, defaut) if game._ui else defaut


## Réglages du joueur (game_ui._apply_settings). Le dernier niveau de la qualité automatique est
## gardé d'une partie à l'autre : une carte modeste ne repasse plus par les niveaux trop lourds.
func regler(auto: bool, niveau_garde: int) -> void:
	if not auto:
		quality = 0
	elif not _regle or not auto_quality:
		quality = niveau_garde
	_regle = true
	auto_quality = auto
	apply_quality(quality)


func apply_quality(level: int) -> void:
	quality = clampi(level, 0, NIVEAU_MAX)
	var vp: Viewport = game.get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED if quality >= 1 else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(int(_choix("msaa", 1)), 0, 2)]
	game._set_grass_visible(quality < 2 and game.terrain_grass)
	if game._env:   # effets d'écran : reflets et lumière renvoyée d'abord, occlusion ensuite
		game._env.ssr_enabled = quality < 1 and bool(_choix("ssr", true))
		game._env.ssil_enabled = quality < 2 and bool(_choix("ssil", true))
		game._env.ssao_enabled = quality < 3 and bool(_choix("ssao", true))
	var simples := quality >= 3 or int(_choix("ombres", 1)) == 0
	game._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality >= 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_HARD if simples else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if quality >= 1 else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM))
	RenderingServer.directional_shadow_atlas_set_size(2048 if simples else 4096, true)
	game._shadow_cap = 260.0 if quality >= 3 else 450.0
	if game._peds:
		game._peds.limit = 600 if quality >= 4 else game._peds.MAX_PEDS
	if game._probe:
		game._probe.visible = quality < 5 and game.use_probe
	var echelle: float = [0.67, 0.8, 1.0][clampi(int(_choix("resolution", 2)), 0, 2)]
	if quality >= 6:
		echelle = minf(echelle, 0.8 if quality == 6 else 0.67)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if echelle < 0.75 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = echelle


func _auto_quality(ms: float) -> void:
	_q_acc += ms / 1000.0
	if _q_acc < 4.0 or _frames.size() < 60:
		return
	_q_acc = 0.0
	var avg := _avg(_frames)
	var cible := _cible_ms()
	if avg > cible * 1.11 and quality < NIVEAU_MAX:
		if Time.get_ticks_msec() - _q_monte_ms < 30000:   # la remontée était de trop : plus de patience
			_q_attente = mini(_q_attente * 2, 48)
		_changer_niveau(quality + 1)
	elif quality > 0 and _marge(avg, cible):
		_q_good += 1
		if _q_good >= _q_attente:   # 12 s de marge confortable avant de remonter
			_q_monte_ms = Time.get_ticks_msec()
			_changer_niveau(quality - 1)
	else:
		_q_good = 0


func _changer_niveau(n: int) -> void:
	_q_good = 0
	apply_quality(n)
	if game._ui:
		game._ui.garder_niveau(quality)


## Durée d'image visée : 60 images par seconde, ou moins si le joueur (limite d'images) ou l'écran
## (synchronisation verticale) ne permet pas d'y arriver.
func _cible_ms() -> float:
	var c := TARGET_MS
	if Engine.max_fps > 0:
		c = maxf(c, 1000.0 / Engine.max_fps)
	if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED:
		var hz := DisplayServer.screen_get_refresh_rate()
		if hz > 0.0:
			c = maxf(c, 1000.0 / hz)
	return c


## Vrai si la machine a de la réserve. La durée d'image ne le dit pas quand une limite la fixe
## (60 images par seconde = 16,7 ms au mieux) : on regarde le travail réel, processeur et carte.
func _marge(avg: float, cible: float) -> bool:
	var gpu := _avg(_gpu)
	if gpu <= 0.0:   # carte qui ne donne pas son temps de calcul
		return avg < cible * 0.78
	return avg <= cible * 1.11 and maxf(gpu, _avg(_cpu)) < cible * 0.6


# --- Mesure du coût de chaque partie ----------------------------------------------------

func _feature(name: String, off: Callable, on: Callable) -> Array:
	return [name, off, on]


func start_measure() -> void:
	if _real_test:
		game._show_toast("Arrêtez le test en jeu réel avant de mesurer le coût du rendu.")
		return
	_phases = [
		_feature("Référence (tout activé)", func(): pass, func(): pass),
		_feature("Herbe 3D", func(): game._set_grass_visible(false), func(): game._set_grass_visible(game.terrain_grass)),
		_feature("Ombres du soleil", func(): game._sun.shadow_enabled = false, func(): game._sun.shadow_enabled = true),
		_feature("Anticrénelage", func(): game.get_viewport().msaa_3d = Viewport.MSAA_DISABLED, func(): game._ui._apply_settings()),
		_feature("Sonde de reflets", func(): _vis(game._probe, false), func(): _vis(game._probe, game.use_probe)),
		_feature("Piétons", func(): _run(game._peds, false), func(): _run(game._peds, true)),
		_feature("Habitants (calcul)", func(): _run(game._citizens, false), func(): _run(game._citizens, true)),
		_feature("Voitures (affichage)", func(): _vis(game._sim, false), func(): _vis(game._sim, true)),
		_feature("Bus et camions", func(): _run(game._fleet, false), func(): _run(game._fleet, true)),
		_feature("Forêts et rochers", func(): _named(["Foret", "ForetLoin", "Rochers"], false), func(): _named(["Foret", "ForetLoin", "Rochers"], true)),
		_feature("Horizon lointain", func(): _named(["DecorLointain"], false), func(): _named(["DecorLointain"], true)),
		_feature("Météo (pluie)", func(): _run(game._weather, false), func(): _run(game._weather, true)),
		_feature("Ombres douces (→ nettes)", func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD), func(): game._ui._apply_settings()),
		_feature("Brouillard", func(): game._env.fog_enabled = false, func(): game._env.fog_enabled = true),
		_feature("Halo lumineux", func(): _glow_prev = game.glow; game.glow = false, func(): game.glow = _glow_prev),
		_feature("Résolution 3D à 80 %", func(): game.get_viewport().scaling_3d_scale = 0.8, func(): game.get_viewport().scaling_3d_scale = 1.0),
	]
	_q_mesure = quality
	apply_quality(0)
	# Une référence avant et après chaque partie : la ville bouge (nuit, pluie, trafic), et
	# comparer à la moyenne des deux références voisines annule cette dérive.
	_seq.clear()
	for i in range(1, _phases.size()):
		_seq.append(0)
		_seq.append(i)
	_seq.append(0)
	_measure_speed = game._sim_speed
	game._set_speed(1.0)   # vitesse ×1 : mesures comparables d'une fois sur l'autre
	_results.clear()
	_phase = 0
	_phase_t = 0.0
	_phase_frames.clear()
	_phase_gpu.clear()
	_panel.visible = true
	_panel_label.text = "Mesure en cours : ne touchez ni à la souris ni au clavier (environ 2 min 30)…"


func _vis(n: Node, v: bool) -> void:
	if n and n is Node3D:
		n.visible = v


func _run(n: Node, v: bool) -> void:
	if n == null:
		return
	n.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
	if n is Node3D:
		n.visible = v


func _named(names: Array, v: bool) -> void:
	if game._terrain_root == null:
		return
	for c in game._terrain_root.get_children():
		for nm in names:
			if String(c.name).begins_with(nm):
				c.visible = v


func _step_measure(ms: float, gpu: float) -> void:
	_phase_t += ms / 1000.0
	if _phase_t > 1.2:   # 1,2 s pour que l'image se stabilise
		_phase_frames.append(ms)
		_phase_gpu.append(gpu)
	if _phase_t < 4.5:
		return
	var ph: Array = _phases[_seq[_phase]]
	_results.append([_seq[_phase], _median(_phase_frames), _median(_phase_gpu)])
	ph[2].call()   # on réactive
	_phase += 1
	_phase_t = 0.0
	_phase_frames.clear()
	_phase_gpu.clear()
	if _phase >= _seq.size():
		_phase = -1
		game._set_speed(_measure_speed)
		_show_measure()
		return
	_panel_label.text = "Mesure en cours (%d / %d) : %s…" % [_phase + 1, _seq.size(), _phases[_seq[_phase]][0]]
	_phases[_seq[_phase]][1].call()   # on coupe la partie suivante


## Médiane : insensible aux quelques images ralenties (sauvegarde, chantier…).
func _median(a: Array[float]) -> float:
	if a.is_empty():
		return 0.0
	var c := a.duplicate()
	c.sort()
	return c[c.size() >> 1]


func _show_measure() -> void:
	# Gain d'une partie = moyenne des deux références qui l'encadrent − mesure sans elle.
	var rows := []
	var ref_ms := 0.0
	var ref_gpu := 0.0
	var nref := 0
	for k in _results.size():
		var r: Array = _results[k]
		if int(r[0]) == 0:
			ref_ms += float(r[1])
			ref_gpu += float(r[2])
			nref += 1
			continue
		var a: Array = _results[k - 1]
		var b: Array = _results[mini(k + 1, _results.size() - 1)]
		var rm := (float(a[1]) + float(b[1])) * 0.5
		var rg := (float(a[2]) + float(b[2])) * 0.5
		rows.append([_phases[int(r[0])][0], rm - float(r[1]), rg - float(r[2])])
	ref_ms /= maxi(nref, 1)
	ref_gpu /= maxi(nref, 1)
	rows.sort_custom(func(x, y): return x[1] > y[1])
	var lines := [hardware_text(), "Référence (médiane, ×1) : %.1f ms par image (%.0f img/s), dont GPU %.1f ms." % [ref_ms, 1000.0 / maxf(ref_ms, 0.1), ref_gpu],
		"Gain si on coupe :"]
	for r in rows:
		lines.append("• %s : %+.1f ms  (GPU %+.1f ms)" % [r[0], r[1], r[2]])
	lines.append("Envoyez cette capture : elle dit quoi alléger en priorité.")
	_panel_label.text = "\n".join(lines)
	print("\n".join(lines))
	apply_quality(_q_mesure if auto_quality else 0)


# --- Test d'endurance -------------------------------------------------------------------

func start_endurance() -> void:
	if _real_test:
		game._show_toast("Arrêtez le test en jeu réel avant le test d'endurance.")
		return
	if game._pop < 2000:
		_auto_city()
	game._ledger.post("ajustement", 1e7 - game._money)   # test d'endurance : caisse pleine
	game._milestone = game.MILESTONES.size() - 1
	game._refresh_locks()
	game._set_speed(4.0)
	_endurance = true
	_end_t = 0.0
	_records.clear()
	_min_frames.clear()
	_min_cpu.clear()
	_min_gpu.clear()
	_panel.visible = true
	_panel_label.text = "Test d'endurance : laissez le jeu tourner sans y toucher (PC sur secteur). 30 minutes au plus ; après 10 minutes, « Fermer / arrêter » donne déjà le rapport."
	var f := FileAccess.open(CSV_PATH, FileAccess.WRITE)
	if f:
		f.store_line("# " + hardware_text().replace("\n", " | "))
		f.store_line("minute;img_s;image_ms;p99_ms;cpu_ms;gpu_ms;habitants;agents;voitures;pietons;memoire_mo;video_mo;objets")
		f.close()


func _step_endurance(ms: float, cpu: float, gpu: float) -> void:
	_end_t += ms / 1000.0
	_min_frames.append(ms)
	_min_cpu.append(cpu)
	_min_gpu.append(gpu)
	var minute := int(_end_t / 60.0)
	if minute > _records.size():
		var rec := [minute, 1000.0 / maxf(_avg(_min_frames), 0.1), _avg(_min_frames), _p99(_min_frames), _avg(_min_cpu), _avg(_min_gpu),
			game._pop, game._citizens.count if game._citizens else 0, game._sim.vehicle_count() if game._sim else 0,
			game._peds._count if game._peds else 0, OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT)]
		_records.append(rec)
		_min_frames.clear()
		_min_cpu.clear()
		_min_gpu.clear()
		var f := FileAccess.open(CSV_PATH, FileAccess.READ_WRITE)
		if f:
			f.seek_end()
			var cells := []
			for v in rec:
				cells.append(("%.1f" % v) if v is float else str(v))
			f.store_line(";".join(cells))
			f.close()
		_panel_label.text = "Test d'endurance : %d / %d min\n%.0f img/s (p99 %.1f ms)   CPU %.1f ms   GPU %.1f ms\n%d habitants, %d voitures, mémoire %.0f Mo, vidéo %.0f Mo" % [
			minute, ENDURANCE_MIN, rec[1], rec[3], rec[4], rec[5], rec[6], rec[8], rec[10], rec[11]]
		if minute >= ENDURANCE_MIN:
			_finish_endurance()


func _finish_endurance() -> void:
	_endurance = false
	game._set_speed(1.0)
	var first := _records.slice(2, 7)     # minutes 3 à 7 (après la mise en route)
	var last := _records.slice(_records.size() - 5)
	var col := func(rows: Array, k: int) -> float:
		var t := 0.0
		for r in rows:
			t += float(r[k])
		return t / maxf(1.0, rows.size())
	var f0: float = col.call(first, 2)
	var f1: float = col.call(last, 2)
	var m0: float = col.call(first, 10)
	var m1: float = col.call(last, 10)
	var cpu: float = col.call(last, 4)
	var gpu: float = col.call(last, 5)
	var lines := ["Test d'endurance terminé (%d min)." % _records.size(), hardware_text(),
		"Image : %.1f ms au début, %.1f ms à la fin (%+.0f %%)." % [f0, f1, (f1 / maxf(f0, 0.1) - 1.0) * 100.0],
		"Mémoire : %.0f Mo au début, %.0f Mo à la fin (%+.0f %%)." % [m0, m1, (m1 / maxf(m0, 0.1) - 1.0) * 100.0],
		"Fin : CPU %.1f ms, GPU %.1f ms par image." % [cpu, gpu]]
	var stable := f1 < f0 * 1.1 + 1.0 and m1 < m0 * 1.15 + 20.0
	lines.append("Verdict fluidité : " + ("STABLE dans la durée." if stable else "DÉGRADATION dans la durée (à corriger avant d'ajouter du contenu)."))
	if m1 > m0 * 1.15 + 20.0:
		lines.append("La mémoire grimpe : fuite probable (objets non libérés).")
	if cpu > 9.0 and gpu < 12.0:
		lines.append("Le processeur limite : porter la simulation des habitants et du trafic en C++ serait utile.")
	elif gpu > 13.0:
		lines.append("La carte graphique limite : le C++ n'aiderait pas ; il faut alléger le rendu.")
	else:
		lines.append("Ni le processeur ni la carte graphique ne saturent : le C++ n'est pas nécessaire pour l'instant.")
	lines.append("Détail minute par minute : %s" % ProjectSettings.globalize_path(CSV_PATH))
	_panel_label.text = "\n".join(lines)
	print("\n".join(lines))


## Grande ville de test : quadrillage de rues (avenues tous les 18), zones selon la
## distance au centre, services en nombre.
func _auto_city() -> void:
	var N: int = game.N
	var mid := N >> 1
	for k in range(4, N - 3, 6):
		var t: int = game.R_AVENUE if (k - 4) % 18 == 0 else game.R_STREET
		for x in range(2, N - 2):
			_set_road(k * N + x, t)
		for z in range(2, N - 2):
			_set_road(z * N + k, t)
	game._on_roads_changed()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in N * N:
		if game._road[i] != 0 or game._lot[i] >= 0 or not game._buildable(i) or game._dist[i] > 2:
			continue
		var x := i % N
		@warning_ignore("integer_division")
		var z := i / N
		var r := Vector2(x - mid, z - mid).length()
		var p := rng.randf()
		var zone: int = game.Z_RES
		if r < 10.0:
			zone = game.Z_OFF if p < 0.35 else (game.Z_COM if p < 0.7 else game.Z_RES)
		elif x > mid + 14 and z > mid + 14:
			zone = game.Z_IND
		elif r > 27.0:
			zone = game.Z_AGRI if p < 0.5 else game.Z_RES
		elif p < 0.2:
			zone = game.Z_COM
		game._zone[i] = zone
	game._on_zones_changed()
	for spec in [[game.S_POWER, 18], [game.S_WATER, 18], [game.S_HEALTH, 6], [game.S_SCHOOL, 6], [game.S_POLICE, 6],
			[game.S_FIRE, 6], [game.S_PARK, 10], [game.S_BUS, 2], [game.S_DUMP, 10], [game.S_SEWAGE, 12]]:
		game._svc_type = spec[0]
		var size: Vector2i = game.SVC[spec[0]].size
		var placed := 0
		for _try in 3000:
			if placed >= spec[1]:
				break
			var c := Vector2i(rng.randi() % N, rng.randi() % N)
			if game._service_spot_ok(c, size) and game._relief.cout(game._cases(c, size)) == 0:
				game._place_service(c)
				placed += 1
	game._budget[game.S_POWER] = 150
	game._budget[game.S_WATER] = 150
	game._budget[game.S_DUMP] = 150
	game._budget[game.S_SEWAGE] = 150
	game._compute_effects()


func _set_road(i: int, t: int) -> void:
	if game._terrain[i] == game.T_HILL:
		return
	if game._lot[i] >= 0:
		game._remove_building(game._lot[i])
	game._road[i] = t
	game._zone[i] = 0


func _close_panel() -> void:
	_panel.visible = false
	if _phase >= 0:
		_phases[_seq[_phase]][2].call()
		_phase = -1
		game._set_speed(_measure_speed)
		apply_quality(_q_mesure if auto_quality else 0)
	if _endurance:
		_finish_endurance()
		_panel.visible = true

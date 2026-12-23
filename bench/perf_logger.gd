## Enregistrement des mesures de performance (P-06 / P-02 / P-08).
## À déclarer en Autoload sous le nom « PerfLog ».
##
## - Affiche en permanence un panneau de mesures à l'écran.
## - start(label) / stop() : enregistre un CSV dans user://bench/
##   (un échantillon toutes les 0,5 s) et calcule un résumé à la fin.
##
## Limites : Godot ne donne ni la température ni la batterie. Les relever via adb
## (voir LISEZMOI.md). La mémoire « static » n'est fiable qu'en build debug.
extends Node

## Une image plus longue que ce seuil est comptée comme « image lente ».
const SLOW_FRAME_MS := 50.0
const SAMPLE_INTERVAL := 0.5
## Une image plus longue que ce seuil est traitée comme une interruption, pas comme une lenteur.
const PAUSE_MS := 250.0
const DIR := "user://bench"

## Seuils du verdict indicatif (cibles P-06 validées, palier haut de gamme).
const TARGET_FPS := 60.0
const FPS_TOLERANCE := 0.95        # moyenne >= 57 images/s
const MAX_SLOW_PCT := 1.0          # « images lentes rares »
const MAX_THERMAL_DROP_PCT := 10.0 # « fluidité maintenue après 30 min »

var show_overlay := true:
	set(value):
		show_overlay = value
		if _overlay:
			_overlay.visible = value

var _running := false
var _file: FileAccess
var _path := ""
var _label := ""
var _t := 0.0
var _slow := 0
var _frame_ms := PackedFloat32Array()
var _samples_t := PackedFloat32Array()
var _samples_fps := PackedFloat32Array()

# Fenêtre d'échantillonnage
var _win_time := 0.0
var _win_frames := 0
var _win_max_ms := 0.0

var _overlay: Label
var _last_us := 0
var _speed_altered := false
var _speed_now := false
var _win_delta := 0.0
var _pauses := 0
var _paused_s := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()


func is_running() -> bool:
	return _running


func current_file() -> String:
	return ProjectSettings.globalize_path(_path)


## Démarre un enregistrement. label = nom libre (ex. "ULTRA_endurance").
func start(label: String = "") -> void:
	if _running:
		stop()
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	_path = "%s/bench_%s.csv" % [DIR, stamp]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		push_error("PerfLog : impossible de créer %s (%s)" % [_path, error_string(FileAccess.get_open_error())])
		return

	_label = label
	var quality = get_node_or_null("/root/Quality")
	var preset: String = quality.preset_name() if quality else "inconnu"

	# En-tête : tout ce qu'il faut pour comparer deux essais (demande QA).
	_file.store_line("# label=%s" % label)
	_file.store_line("# date=%s" % Time.get_datetime_string_from_system())
	_file.store_line("# godot=%s" % Engine.get_version_info()["string"])
	_file.store_line("# appareil=%s | %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()])
	_file.store_line("# gpu=%s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	_file.store_line("# rendu=%s" % str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method")))
	_file.store_line("# qualite=%s" % preset)
	_file.store_line("# seuil_image_lente_ms=%.1f" % SLOW_FRAME_MS)
	_file.store_line("# temperature_depart_C=A_RENSEIGNER")
	_file.store_line("t_s,fps,frame_ms_moy,frame_ms_max,draw_calls,primitives,objets,process_ms,mem_static_mo,vram_mo")

	_t = 0.0
	_slow = 0
	_speed_altered = false
	_pauses = 0
	_paused_s = 0.0
	_frame_ms.clear()
	_samples_t.clear()
	_samples_fps.clear()
	_reset_window()
	_running = true
	print("PerfLog : enregistrement → ", current_file())


## Arrête l'enregistrement, écrit le résumé en fin de CSV et le renvoie.
func stop() -> Dictionary:
	if not _running:
		return {}
	_running = false
	var s := _summary()
	if _file:
		_file.store_line("# --- résumé ---")
		for key in s.keys():
			_file.store_line("# %s=%s" % [key, str(s[key])])
		_file.close()
		_file = null
	print("PerfLog : terminé → ", current_file())
	for key in s.keys():
		print("  ", key, " = ", s[key])
	return s


func _process(delta: float) -> void:
	# Temps RÉEL entre deux images : insensible au réglage de vitesse du jeu (x2, x16…),
	# contrairement à « delta » qui est multiplié par Engine.time_scale.
	var now := Time.get_ticks_usec()
	var real_dt := delta / maxf(Engine.time_scale, 0.0001) if _last_us == 0 else (now - _last_us) / 1000000.0
	_last_us = now
	var ms := real_dt * 1000.0

	# Interruption (appli en arrière-plan, capture d'écran, menu système…) :
	# l'image est exclue des statistiques au lieu de fausser la moyenne.
	if ms > PAUSE_MS:
		if _running:
			_pauses += 1
			_paused_s += real_dt
		return

	_win_time += real_dt
	_win_delta += delta
	_win_frames += 1
	_win_max_ms = maxf(_win_max_ms, ms)

	if _running:
		_t += real_dt
		_frame_ms.append(ms)
		if ms > SLOW_FRAME_MS:
			_slow += 1

	if _win_time >= SAMPLE_INTERVAL:
		# Vitesse modifiée ? time_scale ≠ 1, ou temps du jeu durablement plus rapide
		# que le temps réel sur toute la fenêtre (réglage de vitesse de l'éditeur).
		_speed_now = not is_equal_approx(Engine.time_scale, 1.0) or _win_delta > _win_time * 1.5
		if _running and _speed_now:
			_speed_altered = true
		_sample()


func _sample() -> void:
	var fps := _win_frames / _win_time
	var avg_ms := _win_time * 1000.0 / _win_frames
	var draw := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0

	if _running and _file:
		_file.store_line("%.2f,%.1f,%.2f,%.2f,%d,%d,%d,%.2f,%.1f,%.1f" % [
			_t, fps, avg_ms, _win_max_ms, draw, prims, objs, proc_ms, mem_mb, vram_mb])
		_samples_t.append(_t)
		_samples_fps.append(fps)
		if _samples_t.size() % 20 == 0:
			_file.flush()  # limite les pertes si l'appli est tuée

	if _overlay and show_overlay:
		@warning_ignore("integer_division")
		var rec := "● REC %s  %02d:%02d\n" % [_label, int(_t) / 60, int(_t) % 60] if _running else ""
		if _speed_now:
			rec += "ℹ vitesse du jeu ≠ 1.0x (sans effet : tout est mesuré en temps réel)\n"
		@warning_ignore("integer_division")
		_overlay.text = "%s%.0f img/s | %.1f ms (max %.1f)\nDraw %d | Obj %d | Prim %dk\nVRAM %.0f Mo" % [
			rec, fps, avg_ms, _win_max_ms, draw, objs, prims / 1000, vram_mb]

	_reset_window()


func _reset_window() -> void:
	_win_delta = 0.0
	_win_time = 0.0
	_win_frames = 0
	_win_max_ms = 0.0


func _summary() -> Dictionary:
	var n := _frame_ms.size()
	if n == 0:
		return {"erreur": "aucune image enregistrée"}

	var total := 0.0
	for v in _frame_ms:
		total += v
	var sorted := _frame_ms.duplicate()
	sorted.sort()
	var avg_ms := total / n
	var p50: float = sorted[int(n * 0.50)]
	var p99: float = sorted[mini(n - 1, int(n * 0.99))]
	var fps_avg := 1000.0 / avg_ms
	var slow_pct := 100.0 * _slow / n

	# Dérive thermique : moyenne des 5 premières minutes vs 5 dernières
	# (ou 20 % du temps pour un essai court).
	var w := minf(300.0, _t * 0.2)
	var first := _mean_fps(0.0, w)
	var last := _mean_fps(_t - w, _t)
	var drift_pct := (last - first) / first * 100.0 if first > 0.0 else 0.0

	var ok_fps := fps_avg >= TARGET_FPS * FPS_TOLERANCE
	var ok_slow := slow_pct <= MAX_SLOW_PCT
	var long_run := _t >= 25.0 * 60.0
	var ok_thermal := drift_pct >= -MAX_THERMAL_DROP_PCT

	var verdict := "OK" if (ok_fps and ok_slow and (ok_thermal or not long_run)) else "HORS CIBLE"
	if not long_run:
		verdict += " (essai < 25 min : critère thermique non évalué)"

	return {
		"label": _label,
		"duree_s": snappedf(_t, 0.1),
		"images": n,
		"fps_moyen": snappedf(fps_avg, 0.1),
		"frame_ms_median": snappedf(p50, 0.01),
		"frame_ms_p99": snappedf(p99, 0.01),
		"images_lentes_pct": snappedf(slow_pct, 0.01),
		"interruptions": "%d (%.1f s exclues)" % [_pauses, _paused_s],
		"vitesse_jeu": "modifiée (sans effet : mesures en temps réel)" if _speed_altered else "1.0x",
		"fps_debut": snappedf(first, 0.1),
		"fps_fin": snappedf(last, 0.1),
		"derive_thermique_pct": snappedf(drift_pct, 0.1),
		"verdict_indicatif": verdict,
	}


func _mean_fps(from_t: float, to_t: float) -> float:
	var sum := 0.0
	var count := 0
	for i in _samples_t.size():
		if _samples_t[i] >= from_t and _samples_t[i] <= to_t:
			sum += _samples_fps[i]
			count += 1
	return sum / count if count > 0 else 0.0


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	_overlay = Label.new()
	_overlay.position = Vector2(24, 80)  # sous la barre d'état
	_overlay.add_theme_font_size_override("font_size", 30)
	_overlay.add_theme_color_override("font_color", Color.WHITE)
	_overlay.add_theme_color_override("font_outline_color", Color.BLACK)
	_overlay.add_theme_constant_override("outline_size", 8)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = show_overlay
	layer.add_child(_overlay)
	add_child(layer)

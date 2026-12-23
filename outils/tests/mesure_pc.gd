extends SceneTree
## Mesures de référence sur le PC du propriétaire (intervention I-00-02).
## Construit la ville de référence (ville_ref.gd), fixe la population visée, laisse
## la ville se stabiliser, puis enregistre chaque image pendant la durée demandée, à × 8.
##
## Utilisation (PowerShell, depuis le dossier du projet) :
##   godot_console.exe --path . -s res://outils/tests/mesure_pc.gd -- --profil 10000 --duree 180 --qualite 0
## Résultats dans user://mesures (Windows : %APPDATA%\Godot\app_userdata\Age Of Serenity\mesures) :
##   profil_<N>_q<Q>.csv  : une ligne par image (temps, image ms, rendu CPU ms, rendu GPU ms, jour)
##   resume.txt      : une ligne de résumé par lancement (ajoutée à la fin du fichier)

const VilleRef = preload("res://outils/tests/ville_ref.gd")

var g
var profil := 10000
var duree := 180.0
var chauffe := 60.0
var densite := -1      # -1 : choisie selon le profil
var qualite := 0       # niveau de qualité fixe du jeu (0 complet … 6 le plus léger) ; la qualité automatique est coupée
var meteo := 0         # 0 clair, 1 nuageux, 2 pluie ; fixée pour comparer les mesures entre elles
var us0 := 0
var etape := 0
var t := 0.0
var vp: RID
var f: FileAccess
var images := PackedFloat32Array()
var gpu := PackedFloat32Array()
var cpu_rendu := PackedFloat32Array()
var lentes := 0
var info := {}
var jour0 := 0


func _initialize() -> void:
	# Options lues après « -- » et aussi sans lui : PowerShell retire « -- » quand Godot est lancé
	# par une fonction (ex. gdtc), et les options arriveraient alors à Godot lui-même.
	var a := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in a.size() - 1:
		if a[i] == "--profil":
			profil = int(a[i + 1])
		elif a[i] == "--duree":
			duree = float(a[i + 1])
		elif a[i] == "--qualite":
			qualite = clampi(int(a[i + 1]), 0, 6)
		elif a[i] == "--meteo":
			meteo = clampi(int(a[i + 1]), 0, 2)
		elif a[i] == "--densite":
			densite = int(a[i + 1])
		elif a[i] == "--chauffe":
			chauffe = float(a[i + 1])
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func _go() -> void:
	# Même construction que ville_ref.gd, avec une densité de zone choisie avant les
	# constructions (la ville de référence, en densité 0, plafonne vers 9 000 logements).
	g._ui._close_menu()
	seed(VilleRef.GRAINE)
	await g._new_game(0, "Mesure", VilleRef.ARGENT)
	g._diag._auto_city()
	if densite < 0:
		densite = 0 if profil <= 8000 else (1 if profil <= 15000 else 2)
	g._zdens.fill(densite)
	for i in maxi(VilleRef.HABITANTS, profil / 2):
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = float(profil)   # population visée ; écriture tolérée dans les outils de test
	g._compute_effects()
	g._compute_stats()
	g._set_speed(8.0)
	# Météo fixe : la pluie coûte cher à la carte graphique et changerait les résultats d'un essai à l'autre.
	g._weather.auto = false
	g._weather.state = meteo
	# Qualité fixe : la qualité automatique du jeu change les réglages graphiques toutes les
	# 4 s selon la vitesse des images, ce qui rendait les essais incomparables entre eux.
	g._diag.apply_quality(qualite)
	g._diag.auto_quality = false   # après : au niveau 0, apply_quality relit les réglages du joueur
	# Après le démarrage de la partie, qui applique les réglages du joueur.
	# Ni synchronisation verticale ni limite d'images : on mesure ce que le PC peut faire.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	info = VilleRef.summary(g)
	vp = root.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	print("MESURE ville prête : ", info, " ; densité ", densite, " ; population visée ", profil, " ; logements ", g._housing)
	print("MESURE chauffe de ", chauffe, " s, puis mesure de ", duree, " s à × 8")
	t = 0.0
	etape = 2


func _process(d: float) -> bool:
	t += d
	if g == null or not g._booted:
		return false
	if etape == 0:
		etape = 1
		_go()
	elif etape == 2 and t > chauffe:
		DirAccess.make_dir_recursive_absolute("user://mesures")
		f = FileAccess.open("user://mesures/profil_%d_q%d.csv" % [profil, qualite], FileAccess.WRITE)
		f.store_line("t_s;image_ms;rendu_cpu_ms;rendu_gpu_ms;jour;qualite")
		jour0 = g._last_day
		t = 0.0
		us0 = Time.get_ticks_usec()
		etape = 3
	elif etape == 3:
		# Temps réel entre deux images (le « delta » de Godot peut être lissé ou fixé).
		var now := Time.get_ticks_usec()
		var ms := (now - us0) / 1000.0
		us0 = now
		var rc := RenderingServer.viewport_get_measured_render_time_cpu(vp)
		var rg := RenderingServer.viewport_get_measured_render_time_gpu(vp)
		images.append(ms)
		cpu_rendu.append(rc)
		gpu.append(rg)
		if ms > 50.0:
			lentes += 1
		f.store_line("%.3f;%.3f;%.3f;%.3f;%d;%d" % [t, ms, rc, rg, g._last_day, g._diag.quality])
		if t >= duree:
			f.close()
			_resume()
			return true
	return false


func _centile(a: PackedFloat32Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[clampi(int(ceil(p * s.size())) - 1, 0, s.size() - 1)]


func _moy(a: PackedFloat32Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(1.0, a.size())


func _resume() -> void:
	var c = g._citizens
	var l := "%s | carte : %s | fenêtre %dx%d | profil %d | densité %d | météo %d | qualité %d→%d | habitants %d | agents %d | bâtiments %d | jours simulés %d | images %d | i/s %.1f | image moy %.2f ms, p99 %.2f, max %.2f | lentes (>50 ms) %d | rendu CPU moy %.2f ms, p99 %.2f | rendu GPU moy %.2f ms, p99 %.2f | mémoire %d Mo" % [
		Time.get_datetime_string_from_system(), RenderingServer.get_video_adapter_name(),
		root.size.x, root.size.y, profil, densite, meteo, qualite, g._diag.quality, int(g._pop), c.count if c else 0, g._bld.size(),
		g._last_day - jour0, images.size(), images.size() / maxf(0.001, t),
		_moy(images), _centile(images, 0.99), _centile(images, 1.0), lentes,
		_moy(cpu_rendu), _centile(cpu_rendu, 0.99), _moy(gpu), _centile(gpu, 0.99),
		OS.get_static_memory_usage() / 1048576]
	print("MESURE ", l)
	var path := "user://mesures/resume.txt"
	var r := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	r.seek_end()
	r.store_line(l)
	r.close()
	print("MESURE fichiers dans ", ProjectSettings.globalize_path("user://mesures"))
	print("MESURE FIN")

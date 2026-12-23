extends SceneTree
## Essai automatique : nouvelle partie, zonage par densité, service sur zone, agrandissement,
## simulation accélérée, missions, dilemme, sauvegarde/chargement.
var g
var t := 0.0
var step := 0

func _initialize() -> void:
	var sc: PackedScene = load("res://bench/game_scene.tscn")
	g = sc.instantiate()
	root.add_child(g)

func _start() -> void:
	await g._new_game(0, "Test", 900000.0)
	print("TEST nouvelle partie prête")
	t = 0.0
	step = 10


func _process(delta: float) -> bool:
	t += delta
	if g == null or not g._booted:
		return t > 120.0
	match step:
		0:
			step = 1
			g._ui._close_menu()
			_start()
		1:
			pass
		10:
				step = 2
				var row: int = g.N >> 1
				# Rues perpendiculaires et zonage rural / ville / grande ville.
				for z in range(row - 12, row + 13):
					g._road[z * g.N + 20] = 1
					g._road[z * g.N + 40] = 1
				g._on_roads_changed()
				g._milestone = 3
				g._refresh_locks()
				for d in 3:
					g._set_tool(2)  # Résid.
					g._set_density(d)
					g._drag_a = Vector2i(14 + d * 12, row + 1)
					g._drag_b = Vector2i(19 + d * 12, row + 4)
					g._tool_end()
				g._set_tool(3)
				g._set_density(1)
				g._drag_a = Vector2i(14, row - 4)
				g._drag_b = Vector2i(30, row - 1)
				g._tool_end()
				g._set_tool(5)
				g._set_density(0)
				g._drag_a = Vector2i(42, row - 4)
				g._drag_b = Vector2i(50, row - 1)
				g._tool_end()
				g._set_speed(8.0)
				print("TEST zonage ok, zdens rural/ville/grande: ", g._zdens[(row + 2) * g.N + 15], g._zdens[(row + 2) * g.N + 27], g._zdens[(row + 2) * g.N + 39])
		2:
			if t > 30.0:
				step = 3
				var counts := [0, 0, 0]
				var sites := 0
				var maxf_ := [0, 0, 0]
				for b in g._bld.values():
					if int(b.kind) == 1:
						var d := int(b.get("dens", 1))
						counts[d] += 1
						maxf_[d] = maxi(maxf_[d], int(b.floors))
					if float(b.get("build", 0.0)) > 0.0:
						sites += 1
				print("TEST bâtiments rés. par densité: ", counts, " étages max: ", maxf_, " chantiers: ", sites, " grues: ", g._cranes.size(), " pop: ", g._pop)
				# Service posé sur une zone bâtie (priorité sur les zones).
				var row: int = g.N >> 1
				g._set_tool(8)
				g._set_service(12)
				var victim := -1
				for x in range(14, 20):
					if g._lot[(row + 1) * g.N + x] >= 0:
						victim = x
						break
				var before: int = g._bld.size()
				g._drag_a = Vector2i(maxi(victim, 14), row + 1)
				g._drag_b = g._drag_a
				g._tool_end()
				var sid: int = g._lot[(row + 1) * g.N + maxi(victim, 14)]
				print("TEST service sur zone: avant ", before, " après ", g._bld.size(), " id ", sid, " kind ", g._bld[sid].kind if g._bld.has(sid) else -1)
				if g._bld.has(sid):
					g._upgrade_service(sid)
					print("TEST agrandissement: up=", g._bld[sid].get("up", 0), " build=", g._bld[sid].build, " emprise ", g._bld[sid].w, "x", g._bld[sid].d)
					var vars := {}
					for bb in g._bld.values():
						if int(bb.kind) < 10:
							var key := "%d-%d-%d" % [int(bb.kind), int(bb.get("dens", 1)), g._variant(bb)]
							vars[key] = vars.get(key, 0) + 1
					print("TEST variantes (zone-densité-variante): ", vars)
					g._ui.show_info(sid)
					print("TEST fiche service: ", g._ui._info_label.text.split("\n")[0], " | bouton: ", g._ui._info_up.text)
				for b_id in g._bld.keys():
					if int(g._bld[b_id].kind) == 1:
						g._ui.show_info(b_id)
						print("TEST avis: ", g._ui._info_quotes.text)
						break
				g._ui.hide_info()
		3:
			if t > 60.0:
				step = 4
				var sid := -1
				for id in g._bld.keys():
					if int(g._bld[id].kind) == 12:
						sid = id
				if sid >= 0:
					print("TEST niveau clinique après travaux: ", g._svc_lv(g._bld[sid]), " nom ", g._svc_name(g._bld[sid]))
				print("TEST missions: ", g._missions.missions.size(), " journal: ", g._missions.journal.size())
				for m in g._missions.missions:
					print("   - ", m.title, " | ", g._missions._progress(m)[1])
				for j in g._missions.journal:
					print("   * ", j[1])
				g._missions._open_dilemma()
				print("TEST dilemme: ", g._missions._dl_title.text, " vitesse=", g._sim_speed)
				g._missions._choose(0)
				print("TEST après choix vitesse=", g._sim_speed, " contrats=", g._contracts, " humeur=", g._mood)
				g._save(3)
				var n: int = g._bld.size()
				g._load(3)
				print("TEST sauvegarde/chargement: ", n, " -> ", g._bld.size(), " zdens ok=", g._zdens.size() == g.N * g.N)
		4:
			if t > 150.0:
				for id in g._bld.keys():
					if int(g._bld[id].kind) == 12:
						print("TEST clinique: niveau ", g._svc_lv(g._bld[id]), " ", g._svc_name(g._bld[id]), " emprise ", g._bld[id].w, "x", g._bld[id].d)
					g._upgrade_service(id)
					print("TEST agrandissement niv3: up=", g._bld[id].get("up", 0), " emprise ", g._bld[id].w, "x", g._bld[id].d)
				print("TEST pop ", g._pop, " jour ", int(g._time / g.day_cycle_s), " missions ", g._missions.missions.size(), " journal ", g._missions.journal.size())
				for m in g._missions.missions:
					print("   - ", m.title, " | ", g._missions._progress(m)[1])
				for j in g._missions.journal:
					print("   * ", j[1], " — ", j[2])
				g._dirty.clear()
				for cid in 64:
					g._rebuild_chunk(cid)
				print("TEST reconstruction de tous les blocs ok")
				print("TEST FIN")
				return true
	return false

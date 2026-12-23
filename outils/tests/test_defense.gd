extends SceneTree
## Age Of Serenity : catégorie « Défense » du cadran (bâtiments militaires, types 33 à 39).
## godot --headless --path . -s res://outils/tests/test_defense.gd
## Doit finir par « TEST defense : N réussis, 0 échecs ».

const VilleRef := preload("res://outils/tests/ville_ref.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
var g
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func images(n := 3) -> void:
	for i in n:
		await process_frame


## Pose un bâtiment au premier emplacement permis (la ville est pleine : on y démolit au besoin, jamais
## un autre bâtiment militaire) ; renvoie son identifiant, -1 sinon.
func poser(k: int) -> int:
	var t: Vector2i = g.SVC[k].size
	for z in g.N - t.y:
		for x in g.N - t.x:
			var o := Vector2i(x, z)
			if g._service_spot_ok(o, t):
				g._set_tool(g.Tool.DEFENSE)
				g._set_service(k)
				g._drag_a = o
				g._drag_b = o
				var avant: Array = g._bld.keys()
				g._place_service(o)
				for id in g._bld:
					if not id in avant:
						return id
				return -1
	return -1


## Mène les chantiers à leur dernier instant, puis laisse le jeu les terminer.
func finir(ids: Array) -> void:
	for id in ids:
		if float(g._bld[id].get("build", 0.0)) > 0.0:
			g._bld[id].build = 0.01
	g._set_speed(1.0)
	for i in 600:
		if ids.all(func(id): return float(g._bld[id].get("build", 0.0)) <= 0.0):
			break
		await process_frame
	g._set_speed(0.0)


func _initialize() -> void:
	Preferences.chemin = "user://test_defense.cfg"
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	await VilleRef.build(g)
	root.size = Vector2i(1920, 1080)
	g._set_speed(0.0)
	g._fx.reduce = true
	await images(5)
	_catalogue()
	await _outil()
	await _pose()
	print("TEST defense : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _catalogue() -> void:
	var Inst = g.InstitutionsScript
	var faux := []
	for k in g.DEFENSE:
		var s: Dictionary = g.SVC.get(k, {})
		if s.is_empty() or int(s.cost) <= 0 or int(s.upkeep) <= 0 or not Inst.is_inst(k) or not Inst.NEED.has(k) or not g._gestion.ch.ICONES.has(k) \
				or k in g.SERVICES or k in g.LEISURE or g.outil_de(k) != g.Tool.DEFENSE:
			faux.append(k)
	check("sept bâtiments militaires complets : prix, entretien, effectif, icône, outil", g.DEFENSE.size() == 7 and faux.is_empty(), str(faux))
	check("les autres catégories gardent leur outil", g.SERVICES.all(func(k): return g.outil_de(k) == g.Tool.SERVICE) and g.LEISURE.all(func(k): return g.outil_de(k) == g.Tool.LEISURE))
	check("le zonage n'a pas changé : cinq zones, mêmes outils", g.Tool.RES == 2 and g.Tool.AGRI == 6 and g.TOOL_NAMES.slice(2, 7) == ["Résid.", "Comm.", "Bureaux", "Indus.", "Agri."])
	g._milestone = 0
	g._refresh_locks()
	var libres: Array = g.DEFENSE.filter(func(k): return not g._svc_buttons[k].disabled)
	check("au départ : la tour de guet seule", libres == [g.D_TOUR] and not g._tool_buttons[g.Tool.DEFENSE].disabled, str(libres))
	check("la recherche de Gestion ne propose que ce qui est débloqué", _proposes() == [g.D_TOUR], str(_proposes()))
	g._milestone = 5
	g._refresh_locks()
	check("au dernier palier : tout est débloqué", g.DEFENSE.all(func(k): return not g._svc_buttons[k].disabled))


func _proposes() -> Array:
	return g._gestion.cockpit.commandes().filter(func(c): return str(c[3]).begins_with("poser:")).map(func(c): return int(str(c[3]).split(":")[1]))


func _outil() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_B
	e.pressed = true
	Input.parse_input_event(e)
	await images(4)
	check("la touche B prend l'outil Défense, sur la tour de guet", g._tool == g.Tool.DEFENSE and g._svc_type == g.D_TOUR, "%s %s" % [g._tool, g._svc_type])
	var o: Control = g._cadran.orbites[g.Tool.DEFENSE]
	var vue := root.get_visible_rect()
	var bs: Array = o.get_children()
	check("ses sept options sont autour du cadran, dans l'écran", o.visible and bs.size() == 7 and bs.all(func(b): return vue.encloses(b.get_global_rect())))
	g._set_tool(g.Tool.SERVICE)
	check("revenir à Service reprend un service", g._svc_type in g.SERVICES)
	var trouve: Array = g._gestion.ch.chercher("caserne", g._gestion.cockpit.commandes())
	check("chercher « caserne » trouve la caserne militaire", trouve.any(func(r): return r.id == "poser:%d" % g.D_CASERNE), str(trouve.map(func(r): return r.nom)))
	g._gestion.open()
	await images(4)
	g._gestion.cockpit.aller_commande("poser:%d" % g.D_CASERNE)
	await images(4)
	check("la choisir ferme Gestion et prend l'outil", not g._gestion.visible_now() and g._tool == g.Tool.DEFENSE and g._svc_type == g.D_CASERNE)


func _pose() -> void:
	g._money = 500000.0
	var ids := {}
	for k in g.DEFENSE:
		var id := poser(k)
		if id >= 0:
			ids[k] = id
	check("les sept se posent au bord d'une route", ids.size() == 7, str(ids.keys()))
	await finir(ids.values())
	await images(20)
	check("les chantiers se terminent", ids.values().all(func(id): return float(g._bld[id].get("build", 0.0)) <= 0.0))
	var vides := []
	for k in ids:
		var ctx := _dessin(g._bld[ids[k]])
		if ctx.n == 0 or not ctx.dedans:
			vides.append([k, ctx])
	check("chaque bâtiment a son dessin, dans son terrain", vides.is_empty(), str(vides))
	var b0 := 0.0
	g._budget[g.B_DEF] = 100
	b0 = g._monthly_flows()
	g._budget[g.B_DEF] = 150
	var b1: float = g._monthly_flows()
	check("un seul budget pour toute la Défense", g.DEFENSE.all(func(k): return is_equal_approx(g._budget_f(k), 1.5)) and b1 < b0 and is_equal_approx(g._budget_f(g.S_POLICE), g._budget[g.S_POLICE] / 100.0), "%d € → %d €" % [b0, b1])
	g._budget[g.B_DEF] = 100
	var need: Array = g._institutions.need_of(g._bld[ids[g.D_CASERNE]])
	check("la caserne demande 25 personnes", need == [20, 4, 1], str(need))
	g._set_tool(g.Tool.CAMERA)
	g._ui.show_info(ids[g.D_CASERNE])
	await images(3)
	var textes: Array = g._ui._info.find_children("*", "Label", true, false).map(func(l): return l.text)
	check("sa fiche dit « Caserne » et « Défense »", "Caserne" in textes and textes.any(func(t): return t.begins_with("Défense")), str(textes.slice(0, 6)))
	g._ui.hide_info()
	# Recrutement parmi les habitants
	g._set_speed(8.0)
	var j0: int = g._citizens.today()
	while g._citizens.today() < j0 + 4:
		await process_frame
	g._set_speed(0.0)
	var f: Dictionary = g._institutions.inst_at(ids[g.D_CASERNE])
	var tenus: int = 0 if f.is_empty() else int(f.held[0]) + int(f.held[1]) + int(f.held[2])
	check("des habitants y sont recrutés en quelques jours", tenus > 0, "%d en poste" % tenus)
	# Sauvegarde, démolition
	var avant := {}
	for k in ids:
		var b: Dictionary = g._bld[ids[k]]
		avant[k] = [int(b.x), int(b.z), int(b.w), int(b.d)]
	g._budget[g.B_DEF] = 120
	g._save(2)
	await images(3)
	g._budget[g.B_DEF] = 100
	g._demolish(ids[g.D_FORT])
	check("un fort se démolit", not g._bld.has(ids[g.D_FORT]))
	var charge: bool = g._load(2, true)
	await images(10)
	g._set_speed(0.0)
	var apres := {}
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if int(b.kind) in g.DEFENSE:
			apres[int(b.kind)] = [int(b.x), int(b.z), int(b.w), int(b.d)]
	check("la sauvegarde rend les sept bâtiments et leur budget", charge and apres.size() == 7 and g.DEFENSE.all(func(k): return apres.get(k) == avant[k]) and int(g._budget[g.B_DEF]) == 120, str(apres))


## Dessine un bâtiment à part : nombre de volumes, et s'ils tiennent dans son terrain.
func _dessin(b: Dictionary) -> Dictionary:
	var lw: float = b.w * g.CELL
	var ld: float = b.d * g.CELL
	g._arch_ctx = {"bxf": [], "bcol": [], "ixf": [], "icol": [], "trees": [], "tcol": [], "fields": [], "fcol": []}
	g._arch_ctx.merge(g.Defense.volumes())
	var pieces: Array = g._arch_mods.keys()   # celles du dernier vrai dessin
	g._arch_mods = {}
	for m in pieces:
		g._arch_mods[m] = {"xf": [], "lit": []}
	g.Defense.dessiner(g, b, Vector3.ZERO, lw, ld, g._arch_mods)
	var n := 0
	var dedans := true
	for l in ["bxf", "ixf", "pierres", "sols"]:
		for x: Transform3D in g._arch_ctx[l]:
			n += 1
			var demi := Vector3(absf(x.basis.x.x) + absf(x.basis.z.x), 0, absf(x.basis.x.z) + absf(x.basis.z.z)) * 0.5
			if absf(x.origin.x) + demi.x > lw * 0.5 + 0.01 or absf(x.origin.z) + demi.z > ld * 0.5 + 0.01:
				dedans = false
	return {"n": n, "dedans": dedans}

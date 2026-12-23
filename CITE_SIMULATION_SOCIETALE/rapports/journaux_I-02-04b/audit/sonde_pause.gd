extends SceneTree
## Sonde I-02-04b : chargements successifs, arbre en pause (pas de trafic en temps réel).
## --mode fabrique : construit une ville, joue 8 jours (arbre actif), sauve l'emplacement 4.
## --mode double --etiquette X : charge 4, 5 jours en pause, puis recharge 4 et 5 jours ;
##   écrit user://pause/X.json = [[états passe 1], [états passe 2]] (sauvegarde sans date ni caméra).
var g
var t := 0.0
var started := false
var mode := "double"
var etiquette := "a"
const JOURS := 5
const SOUS := ["_citizens", "_economy", "_fleet", "_sim", "_dispatch", "_ev", "_demography", "_registry",
	"_weather", "_missions", "_gestion", "_ledger", "_clock"]
var emp := []
var det := []

func _detail() -> Dictionary:
	var out := {}
	var NN: int = g.N * g.N
	for sl in int(g._cov.size() / NN):
		out["cov%d" % sl] = hash(var_to_str(g._cov.slice(sl * NN, (sl + 1) * NN)))
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		for f in b.keys():
			out["b." + str(f)] = hash(str(out.get("b." + str(f), "")) + var_to_str(b[f]))
	for nom in ["_road_fx_dirty", "_pop", "_housing", "_unemployment", "_jobs", "_q_unemp", "_q_relief", "_misery", "_light_at", "_budget", "_road_cov", "_road_noise", "_res_table", "_shop_table"]:
		if nom in g:
			out["g." + nom] = hash(var_to_str(g.get(nom)))
	out["stops"] = hash(var_to_str(g._fleet.served_stops()))
	return out

func _empreinte_objet(o: Object, prefixe: String, out: Dictionary) -> void:
	for p in o.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var nom := str(p.name)
		if _bruit(nom):
			continue
		var v = o.get(nom)
		# Tableaux : seule la partie utile compte (personnes, véhicules).
		if prefixe == "_citizens." and _tableau(v) and v.size() >= int(g._citizens.n_pers) and v.size() > 0 and int(g._citizens.n_pers) < v.size():
			v = v.slice(0, int(g._citizens.n_pers))
		if prefixe == "_sim." and _tableau(v) and nom.begins_with("_v_"):
			v = v.slice(0, int(g._sim._v_count) * maxi(1, v.size() / maxi(1, int(g._sim._cap))))
		var h := 0
		if v is Object:
			h = hash(str(v.get_class()) if v != null else "null")
		elif v is Callable:
			continue
		else:
			h = hash(var_to_str(v))
		out[prefixe + nom] = h

const BRUIT := ["_us", "_ms", "acc", "toast", "prof", "frame", "hud", "_mm", "mats", "chunk", "dirty", "arch", "_ver", "task", "light_offset", "_alert", "cost", "_last_net", "_crane", "_fx_next", "_fx_step", "_fx_list", "_events", "_queued_day"]

func _bruit(nom: String) -> bool:
	for b in BRUIT:
		if nom.contains(b):
			return true
	return false

func _tableau(v) -> bool:
	return v is PackedInt32Array or v is PackedFloat32Array or v is PackedByteArray or v is PackedInt64Array or v is PackedFloat64Array or v is PackedVector3Array or v is PackedColorArray or v is Array

func _empreinte() -> Dictionary:
	var out := {}
	_empreinte_objet(g, "g.", out)
	for s in SOUS:
		if s in g and g.get(s) is Object and g.get(s) != null:
			_empreinte_objet(g.get(s), s + ".", out)
	return out

func _diff(a: Dictionary, b: Dictionary) -> Array:
	var d := []
	for k in a.keys():
		if a[k] != b.get(k, -1):
			d.append(k)
	d.sort()
	return d


func _initialize() -> void:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in args.size() - 1:
		if args[i] == "--mode":
			mode = args[i + 1]
		elif args[i] == "--etiquette":
			etiquette = args[i + 1]
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func etat() -> Dictionary:
	var d: Dictionary = g._save_dict()
	d.erase("date")
	d.erase("camera")
	return JSON.parse_string(JSON.stringify(d))

func _fabrique() -> void:
	await g._new_game(0, "Pause", 900000.0)
	g._citizens.indiv_max = 10000
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	await frames(2)
	for k in 8:
		g._clock.run_days(1)
		await frames(2)
	g._save(4)
	print("FABRIQUE jour %d" % int(g._last_day))

func _double() -> void:
	paused = true
	var passes := []
	for r in 2:
		var ok: bool = await g._load(4)
		g._set_speed(0.0)
		g._clock.flush()
		var e := [etat()]
		var ee := [_empreinte()]
		det.append(_detail())
		for k in JOURS:
			g._clock.run_days(1)
			e.append(etat())
			ee.append(_empreinte())
		emp.append(ee)
		passes.append(e)
		print("PASSE %d chargement %s argent %.2f" % [r, str(ok), float(g._money)])
	print("DETAIL jour 0 : %s" % str(_diff(det[0], det[1])))
	for k in JOURS + 1:
		var d := _diff(emp[0][k], emp[1][k])
		print("MEMOIRE jour +%d : %d variables différentes %s" % [k, d.size(), str(d)])
	paused = false
	DirAccess.make_dir_recursive_absolute("user://pause")
	var f := FileAccess.open("user://pause/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify(passes))
	f.close()

## --mode continu : charge 4, 2 jours, sauve 5, 3 jours (suite continue) ; puis charge 5,
## 3 jours (suite rechargée). Écrit [[suite continue], [suite rechargée]] (4 états chacune).
func _continu() -> void:
	paused = true
	await g._load(4)
	g._set_speed(0.0)
	g._clock.advance(-1)   # comme la première image après chargement
	for k in 2:
		g._clock.run_days(1)
	g._save(5)
	var passes := []
	var e := [etat()]
	var ee := [_empreinte()]
	for k in 3:
		g._clock.run_days(1)
		e.append(etat())
		ee.append(_empreinte())
	passes.append(e)
	emp.append(ee)
	await g._load(5)
	g._set_speed(0.0)
	g._clock.advance(-1)   # comme la première image après chargement
	e = [etat()]
	ee = [_empreinte()]
	for k in 3:
		g._clock.run_days(1)
		e.append(etat())
		ee.append(_empreinte())
	passes.append(e)
	emp.append(ee)
	for k in 4:
		var d := _diff(emp[0][k], emp[1][k])
		print("MEMOIRE jour +%d : %d variables différentes %s" % [k, d.size(), str(d)])
	paused = false
	DirAccess.make_dir_recursive_absolute("user://pause")
	var f := FileAccess.open("user://pause/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify(passes))
	f.close()


## --mode autre : joue d'abord une autre ville (autre carte), puis charge 4 et joue 5 jours
## comme la passe 1 de « double » ; écrit [[états], [états]] (même suite deux fois).
func _autre() -> void:
	await g._new_game(1, "Autre", 900000.0)
	g._citizens.indiv_max = 10000
	g._diag._auto_city()
	for i in 1500:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 2000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(6.0).timeout
	g._set_speed(0.0)
	await frames(2)
	for k in 3:
		g._clock.run_days(1)
		await frames(2)
	print("AUTRE ville jouée : %d bâtiments, population %d" % [g._bld.size(), int(g._pop)])
	paused = true
	var ok: bool = await g._load(4)
	g._set_speed(0.0)
	g._clock.flush()
	var e := [etat()]
	for k in JOURS:
		g._clock.run_days(1)
		e.append(etat())
	print("PASSE autre chargement %s argent %.2f" % [str(ok), float(g._money)])
	paused = false
	DirAccess.make_dir_recursive_absolute("user://pause")
	var f := FileAccess.open("user://pause/%s.json" % etiquette, FileAccess.WRITE)
	f.store_string(JSON.stringify([e, e]))
	f.close()


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	if mode == "fabrique":
		await _fabrique()
	elif mode == "autre":
		await _autre()
	elif mode == "continu":
		await _continu()
	else:
		await _double()
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0

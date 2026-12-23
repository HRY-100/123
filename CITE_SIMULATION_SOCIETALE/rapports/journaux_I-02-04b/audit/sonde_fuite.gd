extends SceneTree
## I-02-04b, audit : deux chargements du même fichier ; toutes les variables du jeu et de ses
## sous-systèmes comparées juste après chaque chargement. Celles qui diffèrent ne viennent
## pas du fichier : elles viennent de la partie d'avant (« fuite »).
var g
var t := 0.0
var started := false
const SOUS := ["_citizens", "_economy", "_fleet", "_sim", "_dispatch", "_ev", "_demography", "_registry",
	"_weather", "_missions", "_gestion", "_ledger", "_clock"]

func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _jour() -> void:
	g._clock.run_days(1)
	await frames(2)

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

func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Fuite", 900000.0)
	var c = g._citizens
	c.indiv_max = 10000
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
		await _jour()
	var dir := DirAccess.open("user://")
	for f in dir.get_files():
		if f.begins_with("ville_4."):
			dir.remove(f)
	g._save(4)
	var e := []
	for r in 2:
		await g._load(4)
		var e0 := _empreinte()       # juste après le chargement, avant toute image
		g._set_speed(0.0)
		await frames(2)
		var e1 := _empreinte()       # après 2 images
		await _jour()
		var e2 := _empreinte()       # après 1 jour
		e.append([e0, e1, e2])
		print("SONDE chargement %d : vitesse %.1f, %d variables relevées" % [r + 1, float(g._sim_speed), e0.size()])
		# Entre les deux chargements, la partie continue 3 jours (comme dans test_i0203).
		for k in 3:
			await _jour()
	var noms := ["juste après le chargement", "après 2 images", "après 1 jour"]
	for k in 3:
		var d := _diff(e[0][k], e[1][k])
		print("SONDE %s : %d variables différentes %s" % [noms[k], d.size(), str(d)])
	quit()

func _process(dt: float) -> bool:
	t += dt
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 900.0

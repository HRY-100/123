extends SceneTree
## Transpose les mouvements de la Universal Animation Library (Quaternius, CC0) sur le squelette des personnes
## (bench/ages/corps.gd) et les range dans modeles/gens/gestes.res. À relancer seulement pour changer la liste.
##   SOURCE=…/AnimationLibrary_Godot_Standard.gltf godot --headless --path . --script res://outils/animations/transposer.gd
## Le squelette de la bibliothèque est au repos les bras en croix, le nôtre les bras le long du corps : on applique à
## chacun de nos os la rotation que l'os d'origine a faite depuis son repos, après avoir amené le nôtre dans sa pose.

const Corps := preload("res://bench/ages/corps.gd")
const SORTIE := "res://modeles/gens/gestes.res"
const IMAGES := 30.0
## notre nom → [le leur, en boucle, et si l'on n'en garde qu'un morceau, à peu près d'où à où : s'agenouiller et se
## relever ne font pas partie du travail à genoux]
const GESTES := {
	"attente": ["Idle_Loop", true], "marche": ["Walk_Loop", true], "course": ["Jog_Fwd_Loop", true], "parler": ["Idle_Talking_Loop", true],
	"genoux": ["Fixing_Kneeling", true, 0.7, 4.5], "pousser": ["Push_Loop", true], "epee": ["Sword_Attack", false],
	"viser": ["Pistol_Aim_Neutral", true], "tirer": ["Pistol_Shoot", false], "recharger": ["Pistol_Reload", false], "assis": ["Sitting_Idle_Loop", true],
	"mort": ["Death01", false],
}
## Leur mannequin a les épaules plus larges : au repos et en marchant, on ramène les bras vers le corps (radians) [PI].
const SERRER := {"attente": 0.17, "marche": 0.1}
## notre os → le leur, et celui vers lequel il va, qui donne sa direction au repos
const OS_ := {
	"bassin": ["DEF-hips", ""], "torse": ["DEF-spine.003", ""], "tete": ["DEF-head", ""],
	"bras_g": ["DEF-upper_arm.L", "DEF-forearm.L"], "avant_g": ["DEF-forearm.L", "DEF-hand.L"], "main_g": ["DEF-hand.L", "DEF-f_middle.01.L"],
	"bras_d": ["DEF-upper_arm.R", "DEF-forearm.R"], "avant_d": ["DEF-forearm.R", "DEF-hand.R"], "main_d": ["DEF-hand.R", "DEF-f_middle.01.R"],
	"cuisse_g": ["DEF-thigh.L", "DEF-shin.L"], "jambe_g": ["DEF-shin.L", "DEF-foot.L"], "pied_g": ["DEF-foot.L", ""],
	"cuisse_d": ["DEF-thigh.R", "DEF-shin.R"], "jambe_d": ["DEF-shin.R", "DEF-foot.R"], "pied_d": ["DEF-foot.R", ""],
}

var _serre := 0.0


func _initialize() -> void:
	_faire.call_deferred()


func _faire() -> void:
	await process_frame   # le squelette ne calcule ses poses qu'une fois dans la scène
	var doc := GLTFDocument.new()
	var etat := GLTFState.new()
	assert(doc.append_from_file(OS.get_environment("SOURCE"), etat) == OK)
	var scene := doc.generate_scene(etat)
	root.add_child(scene)
	var sk: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var joueur: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	for nom in GESTES:
		_serre = SERRER.get(nom, 0.0)
		lib.add_animation(nom, _transposer(sk, joueur.get_animation(GESTES[nom][0]), GESTES[nom][1], _morceau(sk, joueur.get_animation(GESTES[nom][0]), GESTES[nom])))
	# Leur course va à 5 m/s ; nos gens, à 3 : on prend la mi-chemin entre leur marche et leur course, au même pas.
	var trot := _meler(lib.get_animation("marche"), lib.get_animation("course"), 0.5)
	lib.remove_animation("course")
	lib.add_animation("course", trot)
	for nom in ["marche", "course", "pousser"]:
		lib.get_animation(nom).set_meta("foulee", _foulee(lib.get_animation(nom)))
	for nom in GESTES:
		lib.get_animation(nom).optimize(0.004, 0.004, 3)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SORTIE.get_base_dir()))
	assert(ResourceSaver.save(lib, SORTIE, ResourceSaver.FLAG_COMPRESS) == OK)
	for nom in GESTES:
		var a := lib.get_animation(nom)
		print("%-10s %.2f s, foulée %.2f m, coup à %.2f s" % [nom, a.length, a.get_meta("foulee", 0.0), a.get_meta("coup", 0.0)])
	quit()


## Rotation la plus courte de u vers v.
static func _arc(u: Vector3, v: Vector3) -> Quaternion:
	return Quaternion(u.normalized(), v.normalized())


## Le début et la fin de ce que l'on garde : au plus près de ce qui est demandé, là où la pose est la même.
func _morceau(sk: Skeleton3D, de: Animation, g: Array) -> Vector2:
	if g.size() < 4:
		return Vector2(0.0, de.length)
	var poses := {}
	for i in roundi(de.length * IMAGES) + 1:
		_poser(sk, de, i / IMAGES)
		poses[i] = range(sk.get_bone_count()).map(func(b): return sk.get_bone_pose_rotation(b))
	var mieux := INF
	var out := Vector2.ZERO
	for i in range(roundi(float(g[2]) * IMAGES), roundi((float(g[2]) + 0.8) * IMAGES)):
		for j in range(roundi((float(g[3]) - 0.8) * IMAGES), roundi(float(g[3]) * IMAGES)):
			var ecart := 0.0
			for b in sk.get_bone_count():
				ecart += (poses[i][b] as Quaternion).angle_to(poses[j][b])
			if ecart < mieux:
				mieux = ecart
				out = Vector2(i, j) / IMAGES
	return out


func _transposer(sk: Skeleton3D, de: Animation, boucle: bool, garde: Vector2) -> Animation:
	var os: Array = Corps.SQUELETTE
	var a := Animation.new()
	a.length = garde.y - garde.x
	a.loop_mode = Animation.LOOP_LINEAR if boucle else Animation.LOOP_NONE
	var repos := []      # leur rotation au repos, inversée ; ce qui amène notre os dans leur pose
	for k in os.size():
		var o: Array = OS_[os[k][0]]
		var r := sk.get_bone_global_rest(sk.find_bone(o[0]))
		var va := Quaternion.IDENTITY
		if o[1] != "":
			va = _arc(Vector3.DOWN, sk.get_bone_global_rest(sk.find_bone(o[1])).origin - r.origin)
		repos.append([r.basis.get_rotation_quaternion().inverse(), va])
		a.add_track(Animation.TYPE_ROTATION_3D, k)
		a.track_set_path(k, "Skeleton3D:" + str(os[k][0]))
	var hanches := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(hanches, "Skeleton3D:bassin")
	var h := sk.find_bone("DEF-hips")
	var debout := sk.get_bone_global_rest(h).origin
	var echelle: float = os[Corps.CUISSE_G][2].y / sk.get_bone_global_rest(sk.find_bone("DEF-thigh.L")).origin.y
	var n := maxi(1, roundi(a.length * IMAGES))
	var main := []
	for i in n + 1:
		var t := a.length * i / n
		_poser(sk, de, garde.x + t)
		var globaux := []
		for k in os.size():
			var q := sk.get_bone_global_pose(sk.find_bone(OS_[os[k][0]][0])).basis.get_rotation_quaternion()
			globaux.append((q * repos[k][0] * repos[k][1]).normalized())
			var parent := int(os[k][1])
			if k == Corps.BRAS_G or k == Corps.BRAS_D:
				globaux[k] = Quaternion(Vector3.BACK, _serre * (-1.0 if k == Corps.BRAS_G else 1.0)) * globaux[k]
			a.rotation_track_insert_key(k, t, ((globaux[parent] as Quaternion).inverse() * globaux[k]).normalized() if parent >= 0 else globaux[k])
		a.position_track_insert_key(hanches, t, (sk.get_bone_global_pose(h).origin - debout) * echelle + os[Corps.BASSIN][2])
		main.append(sk.get_bone_global_pose(sk.find_bone("DEF-hand.R")).origin)
	if not boucle:        # le coup porte quand la main va le plus vite vers l'avant
		var mieux := 0.0
		for i in range(1, n + 1):
			var v: float = main[i].distance_to(main[i - 1])
			if v > mieux:
				mieux = v
				a.set_meta("coup", a.length * i / n)
	for k in os.size():
		a.track_set_interpolation_type(k, Animation.INTERPOLATION_LINEAR)
	return a


## Deux mouvements au même pas, mêlés.
static func _meler(a: Animation, b: Animation, part: float) -> Animation:
	var out := Animation.new()
	out.length = lerpf(a.length, b.length, part)
	out.loop_mode = Animation.LOOP_LINEAR
	var n := roundi(out.length * IMAGES)
	for k in a.get_track_count():
		out.add_track(a.track_get_type(k), k)
		out.track_set_path(k, a.track_get_path(k))
		for i in n + 1:
			var f := float(i) / n
			if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(k, f * out.length, a.rotation_track_interpolate(k, f * a.length).slerp(b.rotation_track_interpolate(k, f * b.length), part))
			else:
				out.position_track_insert_key(k, f * out.length, a.position_track_interpolate(k, f * a.length).lerp(b.position_track_interpolate(k, f * b.length), part))
	return out


## Ce qu'elle avance pendant une boucle : tant qu'il est à terre, le pied recule à la vitesse de la marche.
static func _foulee(a: Animation) -> float:
	var n := 240
	var pieds := []
	var bas := INF
	for i in n + 1:
		pieds.append([_place(a, Corps.PIED_G, a.length * i / n), _place(a, Corps.PIED_D, a.length * i / n)])
		bas = minf(bas, minf(pieds[i][0].y, pieds[i][1].y))
	var recul := 0.0
	var pose := 0
	for i in n:
		for p in 2:
			if pieds[i][p].y < bas + 0.025 and pieds[i + 1][p].y < bas + 0.025:
				recul += pieds[i][p].z - pieds[i + 1][p].z
				pose += 1
	return recul / maxi(1, pose) * n


## La place d'un de nos os, à cette seconde.
static func _place(a: Animation, os: int, t: float) -> Vector3:
	var s: Array = Corps.SQUELETTE
	var chaine := []
	while os >= 0:
		chaine.push_front(os)
		os = int(s[os][1])
	var out := Transform3D()
	for o in chaine:
		var parent := int(s[o][1])
		var de: Vector3 = a.position_track_interpolate(s.size(), t) if parent < 0 else (s[o][2] as Vector3) - (s[parent][2] as Vector3)
		out *= Transform3D(Basis(a.rotation_track_interpolate(o, t)), de)
	return out.origin


static func _poser(sk: Skeleton3D, de: Animation, t: float) -> void:
	sk.reset_bone_poses()
	for i in de.get_track_count():
		var b := sk.find_bone(de.track_get_path(i).get_concatenated_subnames())
		if b < 0:
			continue
		match de.track_get_type(i):
			Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(b, de.rotation_track_interpolate(i, t))
			Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(b, de.position_track_interpolate(i, t))

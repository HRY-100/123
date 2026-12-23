extends RefCounted
## Environnement (I-07-05, 05_07 §C.1 à C.4, décisions P5.7-D1 et P5.7-D4).
##
## Seul écrivain des calques `_pollution` (air), `_noise` (bruit de jour), `noise_night`,
## `soil` et de la qualité des plans d'eau (05_07 §H).
##
## Air : champ PERSISTANT sur la grille 64 × 64. La passe d'effets (city_life) tamponne les
## sources dans `_air_src` comme avant (S, « concentration d'équilibre » de chaque source :
## mêmes tampons qu'à la révision 17, modulés par l'activité, la charge, l'heure, le chauffage,
## les chantiers et le trafic). Puis, pour les dt heures simulées écoulées depuis la passe
## précédente :
##     A ← A × (1 − λe × g) + λ0e × S,  λe = 1 − (1 − λ)^dt, λ0e pour λ0 = 0,08   (émission E = λ0 × S)
##   λ = λ0 × 2 par vent fort, × 3 sous la pluie : l'équilibre baisse d'autant (lessivage).
## suivi d'une diffusion (4 voisines, D) et d'une advection (fraction 0,1 × vent, vers la case
## sous le vent). Sans vent ni pluie, l'équilibre est S (g = 1) : le champ garde la moyenne
## du tampon de la révision 17 (T-ENV-06), à la perte près par les bords de la carte.
## g = 1,1 sur une case verte (verdure > 0,5) : elle retient 10 % de plus.
##
## Bruit : `_noise` reste le bruit de JOUR lu par la valeur foncière et la satisfaction ;
## bruit routier pondéré par le trafic du quartier (moyenne gardée), chantiers, écrans bâtis.
## `noise_night` : routes × 0,35, industrie et stade × 0,3, vie nocturne, fêtes de quartier.
##
## Sols et plans d'eau : étape quotidienne (horloge, priorité 75).

const LAMBDA := 0.08          # dépôt et dispersion par heure [PI]
const DIFF := 0.15            # diffusion vers les 4 voisines, par heure [PI]
const ADV := 0.1              # advection : 0,1 × vitesse du vent par heure [PI]
const DIFF_MAX := 0.12        # bornes par passe (stabilité aux vitesses rapides)
const ADV_MAX := 0.5
const GREEN_RET := 1.1        # case verte : retient 10 % de plus [PI]
const HILL_IN := 0.5          # une colline ne reçoit que 50 % de l'advection [PI]
const DT_MAX := 48.0          # au-delà, la passe rattrape au plus 48 h

const HEAT_K := 0.004         # chauffage : par logement × besoin × génération [PI] (D-217)
const HEAT_GEN := [1.3, 1.0, 0.6]   # ancien, récent, nouvelle génération [PI]
const TRAF_K := 0.015         # trafic : par véhicule de l'instantané du quartier ÷ routes du quartier [PI]
const BUILD_AIR := 0.1        # chantier : poussières, par case [PI]
const BUILD_NOISE := 0.3      # chantier : bruit de jour, rayon 3 [PI]
const NIGHT_ROAD := 0.35      # routes la nuit [PI]
const NIGHT_BLD := 0.3        # industrie et stade la nuit [PI]
const NIGHTLIFE := 0.15       # vie nocturne, rayon 2 [PI]
const FETE_NOISE := 0.2       # fête de quartier, le soir (I-07-03, D-209)
const SCREEN := 0.7           # écran bâti : bruit × 0,7 derrière un immeuble de 3 étages ou plus
const SCREEN_DEPTH := 3

const SOIL_IND := 0.002       # par jour sous une industrie active [PI]
const SOIL_DUMP := 0.003      # sous une décharge
const SOIL_SEW := 0.001       # sous un bâtiment non raccordé aux eaux usées
const SOIL_DECAY := 0.001     # 0,1 % par jour
const SOIL_BLOCK := 0.5       # pas de logement neuf au-delà
const WATER_R := 6            # rejets : bâtiments à 6 cases au plus d'un plan d'eau
const WATER_REC := 0.01       # récupération 1 % par jour
const WATER_REJ := 0.0005     # baisse par bâtiment non raccordé, ÷ √(taille du plan d'eau / 20) [PI] (D-221)
const RUNOFF := 0.02          # forte pluie : ruissellement des sols pollués voisins [PI]
const AIR_BAD := 0.6          # qualité de l'air mauvaise
const NOISE_DAY_EXP := 0.5    # exposition au bruit : jour, nuit
const NOISE_NIGHT_EXP := 0.35

# I-07-06 (05_07 §C.6 à C.8, P5.7-D3) : inondation, îlot de chaleur, exposition.
const FLOOD_TH := 0.6         # case inondée au-delà de ce risque
const FLOOD_R := 3            # cases à 3 pas au plus de l'eau
const FLOOD_HP := 10.0        # dégâts (× intensité : 5 en « Réduits »)
const HEAT_T := 30.0          # chaleur excessive au-delà de 30 °C, pleine à 38 °C
const RISK_TH := [0.3, 0.5]   # risque sanitaire simulé : seuils des événements
const PARK_KINDS := [16, 18]  # parcs : perméables

var game
var S := 66                   # côté de la grille avec bord (N + 2), recalculé par _alloc
var air := PackedFloat32Array()        # champ d'air avec bord nul
var _nxt := PackedFloat32Array()
var _hill := PackedFloat32Array()      # 1 ou 0,5 (colline)
var noise_night := PackedFloat32Array()
var _night_src := PackedFloat32Array()
var _day_extra := PackedFloat32Array() # chantiers (jour seulement)
var _att := PackedFloat32Array()       # écrans bâtis
var soil := PackedFloat32Array()
var aged := false                      # du temps simulé a passé depuis la pose du champ (D-216)
var rev17 := false                     # calage (T-ENV-06) : sources de la révision 17 seulement
var screens := true                    # écrans bâtis (désactivables pour T-ENV-10)
var _last_time := -1.0
var last_dt := 0.0
var air_us := 0
var pass_us := 0
var emis := {}                         # source → somme des tampons de la dernière passe
var emis_day := {}                     # source → somme des passes du jour
var _emis_n := 0
var _road_cells := PackedInt32Array()
var _road_q := PackedInt32Array()
var _q_roadn := PackedInt32Array()
var _roads_ver := -2
var _wcomp := PackedInt32Array()       # case → plan d'eau (−1 : terre)
var _wnear := PackedInt32Array()       # case → plan d'eau à WATER_R cases au plus (−1 : aucun)
var water_n := PackedInt32Array()      # taille de chaque plan d'eau (cases)
var water_q := PackedFloat32Array()    # qualité de chaque plan d'eau (0 à 1)
var water_rej := PackedFloat32Array()  # rejets non traités du dernier jour
var _terrain_sig := -1
var water_bad := false                 # eau distribuée dégradée (C.3) : lu par l'exposition (I-07-06)
var q_air := PackedFloat32Array()      # indicateurs par quartier (étape quotidienne)
var q_bad := PackedByteArray()
var exp_day := 0.0                     # part des logements exposés au bruit de jour, de nuit
var exp_night := 0.0
var soil_cells := 0                    # cases de sol pollué (> 0,2)
var pending_soil := {}                 # sauvegarde sans section : sols à estimer au premier jour
var perm := PackedFloat32Array()       # perméabilité par case (1 terre libre, parc, champ ; 0,3 jardins ; 0 bâti dense, routes)
var heat_dt := PackedFloat32Array()    # îlot de chaleur, °C par case
var flood_risk := PackedFloat32Array() # risque d'inondation par case (dernière forte pluie ou vue)
var flooded := PackedByteArray()       # cases inondées le jour de l'inondation
var flooded_cells := 0
var flood_damaged := 0                 # bâtiments abîmés par la dernière inondation
var retention := {}                    # quartier → bassin de rétention (levier de 5.8) : risque ÷ 2
var _wdist := PackedInt32Array()       # distance (pas) au plan d'eau le plus proche, −1 au-delà de WATER_R
var _cell_h := PackedFloat32Array()    # hauteur du terrain par case
var _water_h := PackedFloat32Array()   # hauteur moyenne de chaque plan d'eau
var expo := {}                         # bâtiment → exposition du jour (C.8)
var q_risk := PackedFloat32Array()     # risque sanitaire simulé par quartier (moyenne de expo × vuln)
var _risk_acc := PackedFloat32Array()
var _risk_w := PackedFloat32Array()
var _q_risk_lv := PackedByteArray()


func setup(g) -> void:
	game = g
	_alloc()


func _alloc() -> void:
	var n: int = game.N
	S = n + 2
	@warning_ignore("integer_division")
	var nq: int = (n / int(game.Q_SIZE)) * (n / int(game.Q_SIZE))   # quartiers (64 sur une carte de 64)
	air.resize(S * S)
	air.fill(0.0)
	_nxt.resize(S * S)
	_nxt.fill(0.0)
	_hill.resize(S * S)
	_hill.fill(1.0)
	noise_night.resize(n * n)
	noise_night.fill(0.0)
	_night_src.resize(n * n)
	_day_extra.resize(n * n)
	_att.resize(n * n)
	_att.fill(1.0)
	soil.resize(n * n)
	soil.fill(0.0)
	q_air.resize(nq)
	q_air.fill(0.0)
	q_bad.resize(nq)
	q_bad.fill(0)
	perm.resize(n * n)
	perm.fill(1.0)
	heat_dt.resize(n * n)
	heat_dt.fill(0.0)
	flood_risk.resize(n * n)
	flood_risk.fill(0.0)
	flooded.resize(n * n)
	flooded.fill(0)
	q_risk.resize(nq)
	q_risk.fill(0.0)
	_risk_acc.resize(nq)
	_risk_acc.fill(0.0)
	_risk_w.resize(nq)
	_risk_w.fill(0.0)
	_q_risk_lv.resize(nq)
	_q_risk_lv.fill(0)
	# Caches liés à la carte : refaits au prochain passage (changement de taille de carte).
	_roads_ver = -2
	_road_cells = PackedInt32Array()
	_road_q = PackedInt32Array()
	_q_roadn = PackedInt32Array()
	_hill_sig = -1


func reset() -> void:
	_alloc()
	aged = false
	_last_time = -1.0
	emis.clear()
	emis_day.clear()
	_emis_n = 0
	_roads_ver = -2
	_terrain_sig = -1
	_hill_sig = -1
	water_q = PackedFloat32Array()
	water_n = PackedInt32Array()
	water_bad = false
	pending_soil.clear()
	retention.clear()
	expo.clear()
	flooded_cells = 0
	flood_damaged = 0


# --- Passe d'effets : sources (appelées par city_life) ----------------------------------

## Début de la passe (étape 0 des effets) : calques auxiliaires remis à zéro.
func begin_pass() -> void:
	_night_src.fill(0.0)
	_day_extra.fill(0.0)
	_att.fill(1.0)
	emis = {"industrie": 0.0, "energie": 0.0, "dechets": 0.0, "chauffage": 0.0, "chantiers": 0.0, "trafic": 0.0}


func add_emis(src: String, v: float) -> void:
	emis[src] = float(emis.get(src, 0.0)) + v


## Facteur horaire des industries (jours ouvrés 6 h–22 h) : moyenne journalière 1.
func ind_period() -> float:
	if rev17:
		return 1.0
	var h: float = float(game._hour)
	return 1.25 if h >= 6.0 and h < 22.0 else 0.5


## Charge des centrales : 0,4 + 0,6 × consommation ÷ capacité (D-218).
func power_factor() -> float:
	if rev17:
		return 1.0
	var cap := float(game._power_cap)
	return 0.4 + 0.6 * clampf(float(game._power_use) / cap, 0.0, 1.0) if cap > 0.0 else 1.0


## Besoin de chauffage du jour (05_07 §C.1) : clamp((16 − T) / 16, 0, 1).
func heat_need() -> float:
	if rev17 or game._climate == null or int(game._climate.day) < 0:
		return 0.0
	return clampf((16.0 - float(game._climate.t_mean)) / 16.0, 0.0, 1.0)


## Contribution d'un bâtiment aux calques propres de l'environnement (même boucle que les
## tampons de city_life) : chantiers, vie nocturne, fêtes, écrans bâtis.
func on_building(b: Dictionary, kind: int, cx: float, cz: float) -> void:
	if int(b.get("build", 0)) > 0:
		if not rev17:
			game._stamp(0, cx, cz, 1, BUILD_AIR)
			add_emis("chantiers", BUILD_AIR)
		_stamp_arr(_day_extra, cx, cz, 3, BUILD_NOISE)
		return
	if kind == game.Z_IND or kind == game.L_STADIUM:
		_stamp_arr(_night_src, cx, cz, 3 if kind == game.Z_IND else 4, NIGHT_BLD * (0.3 if kind == game.Z_IND else 0.5))
	elif kind == game.L_PLAZA or (kind == game.Z_COM and int(b.get("dens", 0)) >= 2):
		_stamp_arr(_night_src, cx, cz, 2, NIGHTLIFE)
	elif kind == game.S_HALL and game._social:
		@warning_ignore("integer_division")
		var q: int = (int(cz) / game.Q_SIZE) * (game.N / game.Q_SIZE) + int(cx) / game.Q_SIZE
		var fd: int = int(game._social.fete_q.get(q, -999))
		if int(game._last_day) - fd >= 0 and int(game._last_day) - fd < int(game._social.FETE_DAYS):
			_stamp_arr(_night_src, cx, cz, 3, FETE_NOISE)
	if screens and int(b.get("floors", 1)) >= 3 and int(b.get("road", -1)) >= 0 and kind <= game.Z_IND:
		_screen(b)


## Écran bâti (05_07 §C.4, approximation sans rayons) : derrière l'immeuble, vu de sa rue,
## le bruit est multiplié par 0,7 sur SCREEN_DEPTH cases (et sur l'emprise de l'immeuble).
func _screen(b: Dictionary) -> void:
	var n: int = game.N
	var r := int(b.road)
	var rx := r % n
	@warning_ignore("integer_division")
	var rz := r / n
	var x0 := int(b.x)
	var z0 := int(b.z)
	var w := int(b.w)
	var d := int(b.d)
	var dx := 0
	var dz := 0
	if rx < x0:
		dx = 1
	elif rx >= x0 + w:
		dx = -1
	elif rz < z0:
		dz = 1
	else:
		dz = -1
	var xa := x0
	var xb := x0 + w - 1
	var za := z0
	var zb := z0 + d - 1
	if dx > 0:
		xb = x0 + w - 1 + SCREEN_DEPTH
	elif dx < 0:
		xa = x0 - SCREEN_DEPTH
	elif dz > 0:
		zb = z0 + d - 1 + SCREEN_DEPTH
	else:
		za = z0 - SCREEN_DEPTH
	for z in range(maxi(0, za), mini(n - 1, zb) + 1):
		for x in range(maxi(0, xa), mini(n - 1, xb) + 1):
			_att[z * n + x] *= SCREEN


func _stamp_arr(arr: PackedFloat32Array, cx: float, cz: float, radius: int, amount: float) -> void:
	var n: int = game.N
	var x0 := maxi(0, int(cx) - radius)
	var x1 := mini(n - 1, int(cx + 0.5) + radius)
	var z0 := maxi(0, int(cz) - radius)
	var z1 := mini(n - 1, int(cz + 0.5) + radius)
	var r2 := float(radius * radius)
	var inv := 1.0 / (radius + 1.0)
	for z in range(z0, z1 + 1):
		var dz := z - cz
		for x in range(x0, x1 + 1):
			var dx := x - cx
			var d2 := dx * dx + dz * dz
			if d2 <= r2:
				arr[z * n + x] += amount * (1.0 - sqrt(d2) * inv)


## Routes et leur quartier (refait quand le réseau change).
func _update_roads() -> void:
	var ver: int = int(game._routes.version) if game._routes else -1
	if ver == _roads_ver and _road_cells.size() > 0:
		return
	_roads_ver = ver
	var n: int = game.N
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	_road_cells = PackedInt32Array()
	_road_q = PackedInt32Array()
	_q_roadn.resize(qn * qn)
	_q_roadn.fill(0)
	for i in n * n:
		if game._road[i] != 0:
			@warning_ignore("integer_division")
			var q: int = (int(i / n) / qs) * qn + (i % n) / qs
			_road_cells.append(i)
			_road_q.append(q)
			_q_roadn[q] += 1


## Collines (relief), refait quand le terrain change ; la verdure est lue dans le pas d'air.
var _hill_sig := -1


func _update_cells() -> void:
	var n: int = game.N
	var nn := n * n
	var ter: PackedByteArray = game._terrain
	if ter.size() != nn:
		return
	var sig := ter.size() + int(ter.count(game.T_HILL)) * 7919
	if sig == _hill_sig:
		return
	_hill_sig = sig
	for z in n:
		var row := (z + 1) * S + 1
		for x in n:
			_hill[row + x] = HILL_IN if ter[z * n + x] == game.T_HILL else 1.0


# --- Passe d'effets : air et bruit (fin de l'étape des réseaux) -------------------------

func air_pass() -> void:
	var t0 := Time.get_ticks_usec()
	var n: int = game.N
	var nn := n * n
	var src: PackedFloat32Array = game._air_src
	if src.size() != nn:
		return
	_update_roads()
	# Trafic par quartier (instantané de 5.5) : TRAF_K × véhicules ÷ routes du quartier.
	var mob = game._mobility
	var traf_f := PackedFloat32Array()   # facteur du bruit routier par quartier (moyenne 1)
	traf_f.resize(_q_roadn.size())
	traf_f.fill(1.0)
	if mob != null and (mob.q_veh as PackedInt32Array).size() == _q_roadn.size() and not rev17:
		var qv: PackedInt32Array = mob.q_veh
		var tot := 0
		var nq := 0
		for q in qv.size():
			if _q_roadn[q] > 0:
				tot += qv[q]
				nq += 1
		if tot > 0:
			var mean := float(tot) / float(nq)
			for q in qv.size():
				traf_f[q] = 0.5 + 0.5 * float(qv[q]) / mean
			var te := 0.0
			for k in _road_cells.size():
				var q: int = _road_q[k]
				var v := TRAF_K * float(qv[q]) / float(maxi(1, _q_roadn[q]))
				src[_road_cells[k]] += v
				te += v
			add_emis("trafic", te)
	# Temps écoulé.
	var now := float(game._time)
	var dt := 0.0
	if _last_time >= 0.0 and now > _last_time:
		dt = minf((now - _last_time) / float(game.DAY_LENGTH) * 24.0, DT_MAX)
	_last_time = now
	last_dt = dt
	_update_cells()
	if not aged:
		# Tant qu'aucune heure simulée n'a passé depuis la pose (nouvelle partie, sauvegarde sans
		# section, 05_07 §L), le champ est l'équilibre sans vent des sources : S (D-216).
		for z in n:
			var row := (z + 1) * S + 1
			for x in n:
				air[row + x] = src[z * n + x]
		aged = dt > 0.0
	elif dt > 0.0:
		_step(src, dt)
	# Écriture des calques lus par le jeu : air, bruit de jour et de nuit.
	var pol: PackedFloat32Array = game._pollution
	var noi: PackedFloat32Array = game._noise
	var road: PackedFloat32Array = game._road_noise
	var has_road := road.size() == nn
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	for z in n:
		var row := (z + 1) * S + 1
		@warning_ignore("integer_division")
		var qrow: int = (z / qs) * qn
		for x in n:
			var i := z * n + x
			pol[i] = air[row + x]
			var r := road[i] if has_road else 0.0
			@warning_ignore("integer_division")
			var rf: float = r * traf_f[qrow + x / qs]
			var a := _att[i]
			noi[i] = (noi[i] - r + rf + _day_extra[i]) * a
			noise_night[i] = (rf * NIGHT_ROAD + _night_src[i]) * a
	air_us = Time.get_ticks_usec() - t0
	for k in emis:
		emis_day[k] = float(emis_day.get(k, 0.0)) + float(emis[k])
	_emis_n += 1
	pass_us = air_us


## Un pas de dt heures : dépôt et sources, diffusion, advection (tampons alternés).
func _step(src: PackedFloat32Array, dt: float) -> void:
	var n: int = game.N
	var cl = game._climate
	var spd := 0.0
	var dir := 0.0
	var lm := LAMBDA
	if cl != null and int(cl.day) >= 0 and not rev17:
		spd = float(cl.wind_spd)
		dir = float(cl.wind_dir)
		if spd > 0.67:
			lm *= 2.0
		if bool(cl.rain):
			lm *= 3.0
	var le := 1.0 - pow(1.0 - minf(lm, 0.9), dt)
	var le0 := 1.0 - pow(1.0 - LAMBDA, dt)
	var nn := n * n
	var cov: PackedFloat32Array = game._cov
	var has_cov := cov.size() >= 5 * nn
	var off := 4 * nn
	var dm := minf(DIFF * dt, DIFF_MAX)
	var am := minf(ADV * spd * dt, ADV_MAX)
	# Le vent VIENT de « dir » (0 = nord, 90 = est) : l'air part vers dir + 180°.
	# Case amont (d'où vient l'air) : vent du nord → amont au nord (−z) ; vent d'ouest → amont à l'ouest (−x).
	var up := 0
	var sector := int(round(dir / 90.0)) % 4
	match sector:
		0: up = -S     # vent du nord : l'air descend vers le sud (+z)
		1: up = 1      # vent d'est : vers l'ouest
		2: up = S      # vent du sud : vers le nord
		3: up = -1     # vent d'ouest : vers l'est (+x)
	var keep := 1.0 - 4.0 * dm - am
	for z in n:
		var row := (z + 1) * S + 1
		var srow := z * n
		for x in n:
			var p := row + x
			var t := air[p] * keep + dm * (air[p - 1] + air[p + 1] + air[p - S] + air[p + S]) + am * _hill[p] * air[p + up]
			var gr := GREEN_RET if has_cov and cov[off + srow + x] > 0.5 else 1.0
			_nxt[p] = t * (1.0 - le * gr) + le0 * src[srow + x]
	var tmp := air
	air = _nxt
	_nxt = tmp


## Air moyen (sur les cases de la carte).
func air_mean() -> float:
	var s := 0.0
	var pol: PackedFloat32Array = game._pollution
	for v in pol:
		s += v
	return s / maxf(1.0, float(pol.size()))


# --- Étape quotidienne (horloge, priorité 75) : sols, plans d'eau, indicateurs ----------

func on_day() -> void:
	var n: int = game.N
	var nn := n * n
	if soil.size() != nn:
		_alloc()
	_update_water()
	if not pending_soil.is_empty():
		_estimate_soil()
	# Sols.
	var penal: bool = game._net_penalties()
	var rej := PackedFloat32Array()
	rej.resize(water_q.size())
	rej.fill(0.0)
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		var kind := int(b.kind)
		var add := 0.0
		if kind == game.Z_IND and not game.is_abandoned(b):
			add = SOIL_IND * (float(game._economy.activity(b)) if game._economy else 1.0)
		elif kind == game.S_DUMP:
			add = SOIL_DUMP
		var unsewered: bool = penal and kind < game.S_POWER and not bool(b.get("sewer", true))
		if unsewered:
			add += SOIL_SEW
			var wc := _wnear[int(b.z) * n + int(b.x)] if _wnear.size() == nn else -1
			if wc >= 0:
				rej[wc] += 1.0
		if add > 0.0:
			for z in range(int(b.z), int(b.z) + int(b.d)):
				for x in range(int(b.x), int(b.x) + int(b.w)):
					var i := z * n + x
					soil[i] = minf(1.0, soil[i] + add)
	var cnt := 0
	for i in nn:
		var v := soil[i] * (1.0 - SOIL_DECAY)
		soil[i] = v
		if v > 0.2:
			cnt += 1
	soil_cells = cnt
	# Plans d'eau : rejets non traités, ruissellement par forte pluie, récupération.
	var heavy: bool = game._climate != null and bool(game._climate.heavy)
	if heavy and _wnear.size() == nn:
		for i in nn:
			var wc := _wnear[i]
			if wc >= 0 and _wcomp[i] < 0 and soil[i] > 0.2:
				rej[wc] += RUNOFF / WATER_REJ * soil[i]
	water_rej = rej
	for c in water_q.size():
		var old := water_q[c]
		var q := old - WATER_REJ * rej[c] / sqrt(maxf(1.0, float(water_n[c]) / 20.0))
		q += WATER_REC * (1.0 - q)
		q = clampf(q, 0.0, 1.0)
		water_q[c] = q
		for th in [0.4, 0.7]:
			if (old >= th) != (q >= th) and game._ev:
				game._ev.emit_record({"kind": "qualite_eau", "src": "environnement", "ids": {"eau": c},
					"vals": {"q": snappedf(q, 0.01), "seuil": th}})
	# Eau distribuée dégradée : un château d'eau près d'un plan d'eau < 0,4 et l'épuration dépassée.
	water_bad = false
	if int(game._sewage_use) >= int(game._sewage_cap) or _any_unsewered():
		for bid in game._bld:
			var b: Dictionary = game._bld[bid]
			if int(b.kind) == game.S_WATER and _wnear.size() == nn:
				var wc := _wnear[int(b.z) * n + int(b.x)]
				if wc >= 0 and water_q[wc] < 0.4:
					water_bad = true
					break
	_indicators()
	_cells_daily()
	_exposure()
	var cl = game._climate
	if cl != null and int(cl.flood_day) == int(game._last_day) and int(cl.day) == int(game._last_day):
		flood(float(cl.intensity()) if int(cl.level()) > 0 else 1.0)
	else:
		flooded.fill(0)
		flooded_cells = 0
	# Émissions du jour, agrégées par source (pas par case).
	if game._ev and _emis_n > 0:
		var vals := {}
		for k in emis_day:
			vals[k] = snappedf(float(emis_day[k]) / float(_emis_n), 0.01)
		game._ev.emit_record({"kind": "emissions", "src": "environnement", "ids": {}, "vals": vals})
	emis_day.clear()
	_emis_n = 0


func _any_unsewered() -> bool:
	if not game._net_penalties():
		return false
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		if int(b.kind) < game.S_POWER and not bool(b.get("sewer", true)):
			return true
	return false


## Indicateurs par quartier : air moyen, quartiers en qualité mauvaise (événement au passage),
## exposition au bruit des logements (jour > 0,5, nuit > 0,35).
func _indicators() -> void:
	var n: int = game.N
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	if q_air.size() != qn * qn:
		q_air.resize(qn * qn)
		q_bad.resize(qn * qn)
		q_bad.fill(0)
	q_air.fill(0.0)
	var pol: PackedFloat32Array = game._pollution
	for i in pol.size():
		@warning_ignore("integer_division")
		var q: int = (int(i / n) / qs) * qn + (i % n) / qs
		q_air[q] += pol[i]
	var per := float(qs * qs)
	for q in q_air.size():
		q_air[q] /= per
		var bad := 1 if q_air[q] >= AIR_BAD else 0
		if bad != int(q_bad[q]) and game._ev:
			game._ev.emit_record({"kind": "pollution_seuil" if bad == 1 else "pollution_retour", "src": "environnement",
				"ids": {"q": q}, "vals": {"air": snappedf(q_air[q], 0.01)}})
		q_bad[q] = bad
	var tot := 0.0
	var ed := 0.0
	var en := 0.0
	var noi: PackedFloat32Array = game._noise
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		if int(b.kind) != game.Z_RES:
			continue
		var i := int(b.z) * n + int(b.x)
		var w := float(b.floors) * float(b.w) * float(b.d)
		tot += w
		if noi.size() > i and noi[i] > NOISE_DAY_EXP:
			ed += w
		if noise_night[i] > NOISE_NIGHT_EXP:
			en += w
	exp_day = ed / tot if tot > 0.0 else 0.0
	exp_night = en / tot if tot > 0.0 else 0.0


## Bruit ressenti la nuit au bâtiment (stress, 05_06 §C.7).
func night_at(b: Dictionary) -> float:
	var i := int(b.z) * int(game.N) + int(b.x)
	return minf(1.0, noise_night[i]) if i >= 0 and i < noise_night.size() else 0.0


## Logement neuf interdit sur un sol pollué (05_07 §C.3) ; la dépollution relève de 5.8.
func soil_blocked(i: int) -> bool:
	return i >= 0 and i < soil.size() and soil[i] > SOIL_BLOCK


## Plans d'eau : composantes connexes des cases d'eau, et plan d'eau proche de chaque case
## (parcours en largeur, WATER_R pas). Refait quand le terrain change.
func _update_water() -> void:
	var ter: PackedByteArray = game._terrain
	var n: int = game.N
	var nn := n * n
	if ter.size() != nn:
		return
	var sig := ter.size()
	var wcount := 0
	for i in nn:
		if ter[i] == game.T_WATER:
			wcount += 1
			sig = (sig * 31 + i) & 0x7FFFFFFF
	if sig == _terrain_sig and _wcomp.size() == nn:
		return
	_terrain_sig = sig
	var old_q: PackedFloat32Array = water_q.duplicate()
	var old_c: PackedInt32Array = _wcomp.duplicate() if _wcomp.size() == nn else PackedInt32Array()
	_wcomp.resize(nn)
	_wcomp.fill(-1)
	var sizes := PackedInt32Array()
	var stack := PackedInt32Array()
	for i in nn:
		if ter[i] != game.T_WATER or _wcomp[i] >= 0:
			continue
		var c := sizes.size()
		sizes.append(0)
		stack.append(i)
		_wcomp[i] = c
		while not stack.is_empty():
			var cur := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			sizes[c] += 1
			var x := cur % n
			for nb in [cur + 1 if x + 1 < n else -1, cur - 1 if x > 0 else -1, cur + n if cur + n < nn else -1, cur - n]:
				if nb >= 0 and ter[nb] == game.T_WATER and _wcomp[nb] < 0:
					_wcomp[nb] = c
					stack.append(nb)
	water_n = sizes
	# Qualité reprise du plan d'eau qui occupait déjà ces cases (sinon 1 : eau neuve).
	var nq := PackedFloat32Array()
	nq.resize(sizes.size())
	nq.fill(-1.0)
	if old_c.size() == nn:
		for i in nn:
			var c := _wcomp[i]
			if c >= 0 and nq[c] < 0.0 and old_c[i] >= 0 and old_c[i] < old_q.size():
				nq[c] = old_q[old_c[i]]
	for c in nq.size():
		if nq[c] < 0.0:
			nq[c] = 1.0
	water_q = nq
	water_rej.resize(sizes.size())
	# Plan d'eau proche.
	_wnear = _wcomp.duplicate()
	var dist := PackedInt32Array()
	dist.resize(nn)
	dist.fill(-1)
	var q := PackedInt32Array()
	for i in nn:
		if _wcomp[i] >= 0:
			dist[i] = 0
			q.append(i)
	var head := 0
	while head < q.size():
		var cur := q[head]
		head += 1
		if dist[cur] >= WATER_R:
			continue
		var x := cur % n
		for nb in [cur + 1 if x + 1 < n else -1, cur - 1 if x > 0 else -1, cur + n if cur + n < nn else -1, cur - n]:
			if nb >= 0 and dist[nb] < 0:
				dist[nb] = dist[cur] + 1
				_wnear[nb] = _wnear[cur]
				q.append(nb)
	_wdist = dist
	# Hauteurs : terrain par case, hauteur moyenne de chaque plan d'eau.
	_cell_h.resize(nn)
	_cell_h.fill(0.0)
	if game.has_method("_terrain_h") and (game._heights as PackedFloat32Array).size() > 0:
		for i in nn:
			var pos: Vector3 = game._cell_pos(float(i % n), float(i / n))
			_cell_h[i] = float(game._terrain_h(pos.x, pos.z))
	_water_h.resize(sizes.size())
	_water_h.fill(0.0)
	for i in nn:
		if _wcomp[i] >= 0:
			_water_h[_wcomp[i]] += _cell_h[i] / float(sizes[_wcomp[i]])


## Perméabilité et îlot de chaleur par case (05_07 §C.7), chaque jour.
##   ΔT = + 2 × densité bâtie − 1,5 × verdure − 0,5 × proximité de l'eau  (°C)
func _cells_daily() -> void:
	var n: int = game.N
	var nn := n * n
	if perm.size() != nn:
		return
	var dens := PackedFloat32Array()
	dens.resize(nn)
	perm.fill(1.0)
	for i in nn:
		if game._road[i] != 0:
			perm[i] = 0.0
			dens[i] = 0.5
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		var kind := int(b.kind)
		var p := 0.0
		var dv := 0.6
		if kind in PARK_KINDS or kind == game.Z_AGRI:
			p = 1.0
			dv = 0.0
		elif kind == game.Z_RES and int(b.get("dens", 1)) == 0 and int(b.floors) <= 2:
			p = 0.3      # jardins des logements anciens
			dv = 0.4
		elif int(b.floors) >= 3:
			dv = 1.0
		for z in range(int(b.z), mini(n, int(b.z) + int(b.d))):
			for x in range(int(b.x), mini(n, int(b.x) + int(b.w))):
				perm[z * n + x] = p
				dens[z * n + x] = dv
	var cov: PackedFloat32Array = game._cov
	var has_cov := cov.size() >= 5 * nn
	for i in nn:
		var green := minf(1.0, cov[4 * nn + i]) if has_cov else 0.0
		var wp := 0.0
		if _wdist.size() == nn and _wdist[i] >= 0:
			wp = maxf(0.0, 1.0 - float(_wdist[i]) / 4.0)
		heat_dt[i] = 2.0 * dens[i] - 1.5 * green - 0.5 * wp
	_flood_risk_map()


## Risque d'inondation par case près de l'eau (05_07 §F) :
##   (1 − d ÷ 4) × (1 − perméabilité) × (1 − hauteur relative), ÷ 2 avec un bassin de rétention.
func _flood_risk_map() -> void:
	var n: int = game.N
	var nn := n * n
	flood_risk.fill(0.0)
	if _wdist.size() != nn:
		return
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	for i in nn:
		var d := _wdist[i]
		if d < 1 or d > FLOOD_R:
			continue
		var hr := 0.0
		var wc := _wnear[i]
		if wc >= 0 and wc < _water_h.size():
			hr = clampf((_cell_h[i] - _water_h[wc]) / 10.0, 0.0, 1.0)
		var r := (1.0 - float(d) / 4.0) * (1.0 - perm[i]) * (1.0 - hr)
		@warning_ignore("integer_division")
		var q: int = (int(i / n) / qs) * qn + (i % n) / qs
		if retention.has(q):
			r *= 0.5
		flood_risk[i] = r


## I-08-02 : bassin de rétention d'une politique (risque ÷ 2 dans le quartier), seul écrivain.
func set_retention(q: int, on: bool) -> void:
	if on:
		retention[q] = true
	else:
		retention.erase(q)
	_flood_risk_map()


## I-08-02 : dépollution d'un quartier : chaque case au-dessus de « cible » perd « part » de
## l'écart par jour (sols ramenés sous 0,2 en quelques jours).
func depollute_step(q: int, cible: float, part: float) -> void:
	var n: int = game.N
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	@warning_ignore("integer_division")
	var z0: int = (q / qn) * qs
	var x0: int = (q % qn) * qs
	if soil.size() != n * n:
		return
	for z in range(z0, mini(n, z0 + qs)):
		for x in range(x0, mini(n, x0 + qs)):
			var i := z * n + x
			if soil[i] > cible:
				soil[i] = maxf(cible - 0.01, soil[i] - maxf(0.02, (soil[i] - cible) * part))


## I-08-02 : risque d'inondation moyen d'un quartier (−1 : ville), indicateur des politiques.
func flood_risk_q(q: int) -> float:
	var n: int = game.N
	if flood_risk.size() != n * n:
		return 0.0
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var qn: int = n / qs
	var s := 0.0
	var c := 0
	for i in n * n:
		@warning_ignore("integer_division")
		var qi: int = (int(i / n) / qs) * qn + (i % n) / qs
		if q < 0 or qi == q:
			s += flood_risk[i]
			c += 1
	return s / c if c > 0 else 0.0


## Inondation du jour (forte pluie pendant les épisodes) : cases au-delà de FLOOD_TH ; les
## bâtiments touchés perdent FLOOD_HP × intensité de PV et gardent une trace 3 jours
## (insalubrité dans les besoins de soins).
func flood(k: float) -> void:
	var n: int = game.N
	flooded.fill(0)
	flooded_cells = 0
	for i in flood_risk.size():
		if flood_risk[i] > FLOOD_TH:
			flooded[i] = 1
			flooded_cells += 1
	flood_damaged = 0
	if flooded_cells == 0:
		return
	var today := int(game._last_day)
	for bid in game._bld.keys():
		var b: Dictionary = game._bld[bid]
		var hit := false
		for z in range(int(b.z), mini(n, int(b.z) + int(b.d))):
			for x in range(int(b.x), mini(n, int(b.x) + int(b.w))):
				hit = hit or flooded[z * n + x] == 1
		if hit:
			b.flood = today
			flood_damaged += 1
			game.damage(int(bid), FLOOD_HP * k, "inondation")
	if game._ev:
		game._ev.emit_record({"kind": "inondation_degats", "src": "environnement", "ids": {},
			"vals": {"cases": flooded_cells, "batiments": flood_damaged}})


## Exposition par logement (05_07 §C.8), chaque jour :
##   expo = 0,4 × air + 0,2 × bruit de nuit + 0,2 × chaleur excessive + 0,2 × eau dégradée
## chaleur excessive = clamp((T max + ΔT − 30) ÷ 8, 0, 1) pendant une canicule.
func _exposure() -> void:
	expo.clear()
	var n: int = game.N
	var pol: PackedFloat32Array = game._pollution
	var cl = game._climate
	var hot: bool = cl != null and bool(cl.heatwave)
	var tmax: float = float(cl.t_mean) + 0.5 * float(cl.T_DAY_AMP) if cl != null else 0.0
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		if int(b.kind) != game.Z_RES:
			continue
		var i := int(b.z) * n + int(b.x)
		var heat := clampf((tmax + heat_dt[i] - HEAT_T) / 8.0, 0.0, 1.0) if hot else 0.0
		expo[bid] = 0.4 * minf(pol[i], 1.0) + 0.2 * minf(noise_night[i], 1.0) + 0.2 * heat + (0.2 if water_bad else 0.0)
	# Risque sanitaire simulé par quartier (relevé pendant les besoins de soins du jour).
	for q in q_risk.size():
		var v := _risk_acc[q] / _risk_w[q] if _risk_w[q] > 0.0 else 0.0
		q_risk[q] = v
		var lv := 0
		for th in RISK_TH:
			if v >= th:
				lv += 1
		if lv != int(_q_risk_lv[q]) and game._ev:
			game._ev.emit_record({"kind": "risque_sanitaire", "src": "environnement", "ids": {"q": q},
				"vals": {"risque": snappedf(v, 0.01), "niveau": lv}})
		_q_risk_lv[q] = lv
	_risk_acc.fill(0.0)
	_risk_w.fill(0.0)


## Exposition d'un logement (avant le premier jour : 0,4 × air, comme le terme d'avant).
func expo_of(bid: int, b: Dictionary) -> float:
	var e = expo.get(bid)
	if e != null:
		return float(e)
	return 0.4 * minf(float(b.get("pol", 0.0)), 1.0)


## Relevé du risque (appelé par les besoins de soins) : quartier du logement, expo × vuln.
func add_risk(b: Dictionary, v: float, w: float) -> void:
	var n: int = game.N
	var qs: int = game.Q_SIZE
	@warning_ignore("integer_division")
	var q: int = (int(b.z) / qs) * (n / qs) + int(b.x) / qs
	if q >= 0 and q < _risk_acc.size():
		_risk_acc[q] += v * w
		_risk_w[q] += w


func risk_max() -> Array:
	var best := 0
	for q in q_risk.size():
		if q_risk[q] > q_risk[best]:
			best = q
	return [best, q_risk[best] if q_risk.size() > 0 else 0.0]


## Qualité moyenne des plans d'eau, pondérée par leur taille (1 sans plan d'eau).
func water_mean() -> float:
	var s := 0.0
	var t := 0
	for c in water_q.size():
		s += water_q[c] * water_n[c]
		t += water_n[c]
	return s / float(t) if t > 0 else 1.0


# --- Sauvegarde ----------------------------------------------------------------------------

func save_data() -> Dictionary:
	var n: int = game.N
	var a := PackedFloat32Array()
	a.resize(n * n)
	for z in n:
		var row := (z + 1) * S + 1
		for x in n:
			a[z * n + x] = air[row + x]
	# Champ encore à l'équilibre (aucune heure simulée depuis la pose) : recalculé au chargement,
	# donc non écrit ; estimation des sols en attente : gardée pour le premier jour.
	return {"air": Marshalls.raw_to_base64(a.to_byte_array()) if aged else "", "sols": Marshalls.raw_to_base64(soil.to_byte_array()),
		"eau": Array(water_q), "init": aged, "attente": not pending_soil.is_empty()}


## Sans section « env » (sauvegarde d'avant I-07-05, 05_07 §L) : air à l'équilibre à la
## première passe ; sols estimés au premier jour (0,2 par année de présence sous les industries
## et les décharges, borné à 0,4) ; qualité de l'eau 1 − 0,5 × part des bâtiments voisins non
## raccordés.
func load_data(d: Dictionary) -> void:
	reset()
	var n: int = game.N
	var nn := n * n
	if d.is_empty():
		pending_soil = {"estimer": true}
		return
	var a := Marshalls.base64_to_raw(str(d.get("air", ""))).to_float32_array()
	if a.size() == nn and bool(d.get("init", true)):
		for z in n:
			var row := (z + 1) * S + 1
			for x in n:
				air[row + x] = maxf(0.0, a[z * n + x])
		aged = true
		var pol: PackedFloat32Array = game._pollution
		if pol.size() == nn:
			for i in nn:
				pol[i] = a[i]
	var s := Marshalls.base64_to_raw(str(d.get("sols", ""))).to_float32_array()
	if s.size() == nn:
		for i in nn:
			soil[i] = clampf(s[i], 0.0, 1.0)
	if bool(d.get("attente", false)):
		pending_soil = {"estimer": true}
	var e = d.get("eau", [])
	if e is Array and not (e as Array).is_empty():
		_update_water()
		for c in mini((e as Array).size(), water_q.size()):
			water_q[c] = clampf(float(e[c]), 0.0, 1.0)


func _estimate_soil() -> void:
	pending_soil.clear()
	var n: int = game.N
	var today := int(game._last_day)
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		var kind := int(b.kind)
		if kind != game.Z_IND and kind != game.S_DUMP:
			continue
		var since := int(b.get("fo", -1))
		var years := 1.0 if since < 0 else float(maxi(0, today - since)) / 360.0
		var v := minf(0.4, 0.2 * years)
		for z in range(int(b.z), int(b.z) + int(b.d)):
			for x in range(int(b.x), int(b.x) + int(b.w)):
				soil[z * n + x] = maxf(soil[z * n + x], v)
	# Qualité de l'eau initiale.
	var tot := PackedFloat32Array()
	var bad := PackedFloat32Array()
	tot.resize(water_q.size())
	bad.resize(water_q.size())
	for bid in game._bld:
		var b: Dictionary = game._bld[bid]
		if int(b.kind) >= game.S_POWER or _wnear.size() != n * n:
			continue
		var wc := _wnear[int(b.z) * n + int(b.x)]
		if wc < 0:
			continue
		tot[wc] += 1.0
		if not bool(b.get("sewer", true)):
			bad[wc] += 1.0
	for c in water_q.size():
		water_q[c] = 1.0 - 0.5 * (bad[c] / tot[c] if tot[c] > 0.0 else 0.0)

extends RefCounted
## Climat simulé (I-07-04, 05_07 §C.5, décision P5.7-D2) : ce module DÉCIDE la météo du jour
## (température, pluie, nuages, vent) ; weather.gd ne fait plus que l'afficher (corrige A7).
##
## Déterminisme : chaque tirage du jour d vient d'un hachage (graine de la partie, d, rang du
## tirage), sans générateur à état. La même graine donne donc la même suite, quel que soit
## l'ordre des chargements. Seuls le vent (persistance) et le compteur de jours secs
## dépendent de la veille : ils sont sauvegardés (section « climat »).
##
## Calendrier : le mois vient de l'horloge (mois calendaire, 0 = janvier), pas de l'année
## démographique (05_07 §A : le climat suit le calendrier, la population ses années).

const T_MEAN := 12.0          # °C, moyenne annuelle [PI]
const T_SEASON := 10.0        # °C, demi-écart saisonnier [PI]
const T_NOISE := 3.0          # °C, bruit quotidien ±3 [PI]
const T_DAY_AMP := 8.0        # °C, écart jour-nuit (maximum à 15 h, minimum à 3 h) [PI]
const RAIN_P := [0.30, 0.25, 0.15, 0.25]    # hiver, printemps, été, automne [PI]
const CLOUD_P := [0.45, 0.35, 0.25, 0.35]   # nuageux les jours sans pluie [PI] (D-212)
const HEAVY_Q := 0.9          # forte pluie : intensité au-dessus du 90ᵉ centile
const WIND_KEEP := 0.6        # 60 % de chances de garder le vent de la veille [PI]

# I-07-06 (05_07 §C.6, P5.7-D3) : épisodes climatiques.
const EP_LEVELS := ["Désactivés", "Réduits", "Normaux"]
const EP_DEFAULT := 1         # « Réduits » par défaut : fréquence et intensité ÷ 2
const HW_P := 0.15            # canicule : probabilité d'un épisode par été (Normaux) [PI]
const HW_T := [0.0, 29.6, 31.0]   # température moyenne minimale pendant l'épisode (T max > 33 °C)
const HW_LEN := 3             # 3 à 6 jours
const DROUGHT_DAYS := 20      # sécheresse : 20 jours sans pluie en été
const GRACE_DAYS := 30        # aucun épisode les 30 premiers jours ni sous 500 habitants (5.1)
const GRACE_POP := 500

var game
var day := -1                 # dernier jour simulé (-1 : aucun encore)
var t_mean := T_MEAN          # température moyenne du jour, °C
var rain := false
var rain_i := 0.0             # intensité de la pluie tirée (0 à 1, 0 sans pluie)
var heavy := false            # forte pluie (intensité > 90ᵉ centile)
var cloudy := false
var wind_dir := 0.0           # direction d'où vient le vent, degrés (0 = nord)
var wind_spd := 0.0           # vitesse relative, 0 à 1
var dry_days := 0             # jours consécutifs sans pluie (épisodes : I-07-06)
var rain_days := 0            # jours de pluie depuis le début (indicateur)
var heavy_days := 0
var hw_start := -1            # canicule prévue ou en cours : [hw_start, hw_end[
var hw_end := -1
var heatwave := false         # canicule en cours (jour simulé)
var drought := false          # sécheresse en cours
var flood_day := -1           # dernier jour d'inondation (forte pluie pendant les épisodes)
var level_force := -1         # tests : réglage imposé (−1 : réglage du joueur)
var _force_heavy := -1        # tests : forte pluie imposée ce jour-là
var _forced := false          # tests : épisode imposé (la grâce ne s'applique pas)
var episodes_total := 0


func setup(g) -> void:
	game = g


func reset() -> void:
	day = -1
	t_mean = T_MEAN
	rain = false
	rain_i = 0.0
	heavy = false
	cloudy = false
	wind_dir = 0.0
	wind_spd = 0.0
	dry_days = 0
	rain_days = 0
	heavy_days = 0
	hw_start = -1
	hw_end = -1
	heatwave = false
	drought = false
	flood_day = -1
	_force_heavy = -1
	_forced = false
	episodes_total = 0


## Tirage n du jour d, uniforme dans [0, 1[.
func _u(d: int, n: int) -> float:
	var seed: int = int(game._registry.game_seed) if game and game._registry else 0
	return float(hash([seed, "climat", d, n]) & 0xFFFFFF) / float(0x1000000)


## Saison du mois (0 = janvier) : 0 hiver (déc.-févr.), 1 printemps, 2 été, 3 automne.
static func season_of(month: int) -> int:
	return int(posmod(month + 1, 12) / 3)


func _month(d: int) -> int:
	if game and game._clock:
		return int(game._clock.month_of_year(d))
	return posmod(int(d / 30), 12)


## Température moyenne saisonnière du mois, sans bruit.
static func seasonal_t(month: int) -> float:
	return T_MEAN + T_SEASON * sin(TAU * (float(month) - 3.5) / 12.0)


## Étape quotidienne (horloge, priorité 15) : météo du jour en cours de simulation.
func on_day() -> void:
	simulate(int(game._last_day) if game else day + 1)


func simulate(d: int) -> void:
	if d == day:
		return
	var m := _month(d)
	var s := season_of(m)
	t_mean = seasonal_t(m) + (_u(d, 0) - 0.5) * 2.0 * T_NOISE
	rain = _u(d, 1) < float(RAIN_P[s])
	rain_i = _u(d, 2) if rain else 0.0
	heavy = rain and rain_i > HEAVY_Q
	cloudy = (not rain) and _u(d, 3) < float(CLOUD_P[s])
	if day < 0 or _u(d, 4) >= WIND_KEEP:
		wind_dir = floorf(_u(d, 5) * 360.0)
		wind_spd = _u(d, 6)
	if d == _force_heavy:
		rain = true
		rain_i = 0.95
		heavy = true
		cloudy = false
	var lv := level()
	var start_ok := lv > 0 and (_grace_ok(d) or _forced or d == _force_heavy) and not _catching_up()
	# Canicule : prévue au 1er juin (une chance par été), 3 à 6 jours dans l'été.
	if m == 5 and game and game._clock and int(game._clock.day_of_month(d)) == 1 and d >= hw_end:
		var p := HW_P * (0.5 if lv == 1 else 1.0)
		if lv > 0 and _u(d, 20) < p:
			hw_start = d + int(floor(_u(d, 21) * 80.0))
			hw_end = hw_start + HW_LEN + int(floor(_u(d, 22) * 4.0))
	var was_hw := heatwave
	heatwave = lv > 0 and d >= hw_start and d < hw_end and (was_hw or start_ok)
	if not heatwave and d >= hw_start and d < hw_end and not was_hw:
		hw_end = -1   # début empêché (grâce, rattrapage, réglage) : l'épisode n'a pas lieu
		hw_start = -1
	if was_hw and not heatwave:
		_forced = false
	if heatwave:
		t_mean = maxf(t_mean, float(HW_T[lv]) + _u(d, 23) * 2.0 * intensity())
		rain = false
		rain_i = 0.0
		heavy = false
	if rain:
		dry_days = 0
		rain_days += 1
		if heavy:
			heavy_days += 1
	else:
		dry_days += 1
	# Sécheresse : en été, 20 jours sans pluie ; une sur deux en « Réduits » ; finit à la pluie.
	var was_dr := drought
	if rain:
		drought = false
	elif not drought and dry_days == DROUGHT_DAYS and season_of(m) == 2 and start_ok:
		drought = lv == 2 or _u(d, 24) < 0.5
	# Inondation : forte pluie pendant les épisodes autorisés ; une sur deux en « Réduits ».
	var flood := heavy and start_ok and (lv == 2 or _u(d, 25) < 0.5 or d == _force_heavy)
	if flood:
		flood_day = d
	day = d
	var ev = game.get("_ev") if game else null
	if ev:
		if heavy:
			ev.emit_record({"kind": "forte_pluie", "src": "climat", "ids": {}, "vals": {"i": snappedf(rain_i, 0.01)}})
		if heatwave and not was_hw:
			episodes_total += 1
			ev.emit_record({"kind": "canicule", "src": "climat", "ids": {}, "vals": {"fin": hw_end, "t": snappedf(t_mean, 0.1)}})
		elif was_hw and not heatwave:
			ev.emit_record({"kind": "canicule_fin", "src": "climat", "ids": {}, "vals": {}})
		if drought and not was_dr:
			episodes_total += 1
			ev.emit_record({"kind": "secheresse", "src": "climat", "ids": {}, "vals": {"jours_secs": dry_days}})
		elif was_dr and not drought:
			ev.emit_record({"kind": "secheresse_fin", "src": "climat", "ids": {}, "vals": {}})
		if flood:
			episodes_total += 1
			ev.emit_record({"kind": "inondation", "src": "climat", "ids": {}, "vals": {"i": snappedf(rain_i, 0.01)}})


## Réglage « Épisodes climatiques » : 0 désactivés, 1 réduits (défaut), 2 normaux.
func level() -> int:
	if level_force >= 0:
		return level_force
	if game and game.get("_ui") and game._ui.has_method("_opt"):
		return clampi(int(game._ui._opt("episodes", EP_DEFAULT)), 0, 2)
	return EP_DEFAULT


## Intensité des effets : 1 en « Normaux », 0,5 en « Réduits », 0 sans épisode.
func intensity() -> float:
	return [0.0, 0.5, 1.0][level()]


func _grace_ok(d: int) -> bool:
	return d >= GRACE_DAYS and (game == null or float(game._pop) >= GRACE_POP)


## Rattrapage d'absence (I-09-01) : aucun épisode n'y démarre.
func _catching_up() -> bool:
	return game != null and bool(game.get("_catching_up"))


## Tests (T-OBL-11) : canicule imposée de d à d + n − 1, forte pluie imposée le jour d.
func force_heatwave(d: int, n: int) -> void:
	hw_start = d
	hw_end = d + n
	_forced = true


func force_heavy_rain(d: int) -> void:
	_force_heavy = d


## Demande d'électricité (05_07 §C.6) : + 15 % pendant une canicule (× intensité).
func power_factor() -> float:
	return 1.0 + (0.15 * intensity() if heatwave else 0.0)


## Capacité des châteaux d'eau : − 30 % pendant une sécheresse (× intensité).
func water_factor() -> float:
	return 1.0 - (0.3 * intensity() if drought else 0.0)


## Risque d'incendie : × 1,5 pendant une sécheresse (« Réduits » : × 1,25).
func fire_factor() -> float:
	return 1.0 + (0.5 * intensity() if drought else 0.0)


## État d'affichage déduit de la simulation : 0 clair, 1 nuageux, 2 pluie (weather.STATES).
func display_state() -> int:
	return 2 if rain else (1 if cloudy else 0)


## Température à l'heure h (0 à 24) : maximum à 15 h, minimum à 3 h, écart T_DAY_AMP.
func temp_at(h: float) -> float:
	return t_mean + 0.5 * T_DAY_AMP * cos(TAU * (h - 15.0) / 24.0)


const WIND_NAMES := ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"]


func wind_name() -> String:
	return WIND_NAMES[int(round(wind_dir / 45.0)) % 8]


## Texte du bandeau : « 14 °C · pluie · vent d'ouest modéré ».
func banner(h: float) -> String:
	if day < 0:
		return ""
	var ciel := "forte pluie" if heavy else ("pluie" if rain else ("nuageux" if cloudy else "clair"))
	if heatwave:
		ciel += " · CANICULE"
	if drought:
		ciel += " · SÉCHERESSE"
	if flood_day == day and day >= 0:
		ciel += " · INONDATION"
	var force := "faible" if wind_spd < 0.33 else ("modéré" if wind_spd < 0.67 else "fort")
	var nom := wind_name()
	var de := "d'" if nom.begins_with("e") or nom.begins_with("o") else "du "
	return "%d °C · %s · vent %s%s %s" % [int(round(temp_at(h))), ciel, de, nom, force]


func save_data() -> Dictionary:
	return {"day": day, "t": t_mean, "rain": rain, "ri": rain_i, "heavy": heavy, "cloudy": cloudy,
		"wdir": wind_dir, "wspd": wind_spd, "dry": dry_days, "rd": rain_days, "hd": heavy_days,
		"hw": [hw_start, hw_end], "chaud": heatwave, "sec": drought, "inond": flood_day, "ep": episodes_total}


## Sans section « climat » (sauvegarde antérieure) : aucun jour simulé, le climat repart au
## prochain jour ; l'affichage garde l'état sauvegardé de weather.gd jusque-là.
func load_data(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	day = int(d.get("day", -1))
	t_mean = float(d.get("t", T_MEAN))
	rain = bool(d.get("rain", false))
	rain_i = float(d.get("ri", 0.0))
	heavy = bool(d.get("heavy", false))
	cloudy = bool(d.get("cloudy", false))
	wind_dir = float(d.get("wdir", 0.0))
	wind_spd = clampf(float(d.get("wspd", 0.0)), 0.0, 1.0)
	dry_days = maxi(0, int(d.get("dry", 0)))
	rain_days = maxi(0, int(d.get("rd", 0)))
	heavy_days = maxi(0, int(d.get("hd", 0)))
	var hw = d.get("hw", [-1, -1])
	if hw is Array and (hw as Array).size() == 2:
		hw_start = int(hw[0])
		hw_end = int(hw[1])
	heatwave = bool(d.get("chaud", false))
	drought = bool(d.get("sec", false))
	flood_day = int(d.get("inond", -1))
	episodes_total = maxi(0, int(d.get("ep", 0)))

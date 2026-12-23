extends RefCounted
## Horloge simulée (intervention I-01-02, architecture §6.1, décision P7-D5).
##
## Un seul ordonnanceur des traitements quotidiens et mensuels. Les modules s'abonnent avec
## une priorité (ordre de la phase 6, §2.2) ; à chaque changement de jour, l'horloge met en
## file les étapes du jour dans l'ordre (priorité, puis ordre d'abonnement) et les exécute au
## fil des images, avec un budget de 6 ms par image [PI] :
##   - une étape n'est jamais coupée en deux, et au moins une étape passe à chaque image ;
##   - l'ordre est le même quelle que soit la vitesse (× 1, × 8) ou la façon d'avancer
##     (images, run_days) ;
##   - les étapes d'un jour se terminent toujours avant celles du jour suivant.
## L'horloge ne contient aucune règle métier. Le temps (_time) reste tenu par le jeu.
## Bus d'événements (I-01-05) : avant chaque étape, l'horloge laisse events.gd livrer ce qui
## est dû aux abonnés de priorité inférieure ; après la dernière étape d'un jour, tout ce qui
## est dû ce jour-là (règle P6-D2, voir events.gd).

const BUDGET_US := 6000   # 6 ms d'étapes d'horloge par image au plus [PI]
## Longueur des 12 mois (I-01-03) ; la partie commence le 1er janvier ; pas d'année bissextile.
const MONTH_DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

var game
var _steps: Array = []    # [priorité, rang d'abonnement, nom, Callable, mensuelle]
var _queue: Array = []    # étapes en attente : [jour, nom, Callable, priorité]
var _queued_day := -1     # dernier jour mis en file
var frame_us := 0         # temps passé dans les étapes à la dernière image
var max_frame_us := 0     # maximum depuis le dernier appel de remise_a_zero_mesures()
var cout_us := {}         # durée de la dernière exécution de chaque étape (estimation)
var cout_max_us := {}     # durée maximale de chaque étape depuis remise_a_zero_mesures()
var _en_cours := false    # une étape s'exécute (pas de relance depuis une étape)
var trace_on := false     # journal des étapes exécutées (tests)
var trace: PackedStringArray = PackedStringArray()


func setup(g) -> void:
	game = g


## Abonne une étape. cadence : "day" (chaque jour) ou "month" (à la fin de chaque mois réel,
## avec les étapes du premier jour du mois suivant, à sa place parmi elles). Même priorité : ordre d'abonnement.
func subscribe(cadence: String, priorite: int, nom: String, f: Callable) -> void:
	_steps.append([priorite, _steps.size(), nom, f, cadence == "month"])
	_steps.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))


# --- Calendrier (I-01-03) -------------------------------------------------------------
# Repère : game._month_index (mois écoulés depuis le début) et game._month_start (premier
# jour de ce mois). Les autres mois se déduisent de la table : le calendrier d'un jour ne
# dépend que de ce repère, même si plusieurs jours sont en file.
# Convention héritée de la révision 17 : les étapes du jour d sont faites quand l'horloge
# entre dans le jour d ; elles terminent la journée d - 1. La fin de mois est donc faite en
# entrant dans le premier jour du mois suivant (avant : jour 30, 60…) et les flux du jour d
# appartiennent au mois du jour d - 1.

static func month_length(month_index: int) -> int:
	return MONTH_DAYS[posmod(month_index, 12)]


## Vector2i(rang du mois depuis le début, premier jour de ce mois) pour le jour « day ».
func calendar(day: int) -> Vector2i:
	var mi: int = game._month_index
	var st: int = game._month_start
	while day >= st + month_length(mi):
		st += month_length(mi)
		mi += 1
	while day < st:
		mi -= 1
		st -= month_length(mi)
	return Vector2i(mi, st)


func month_length_of_day(day: int) -> int:
	return month_length(calendar(day).x)


## Vrai si les étapes du jour « day » comprennent la fin de mois : « day » est le premier
## jour d'un mois (le jour 0, début de partie, n'est jamais traité).
func is_month_end(day: int) -> bool:
	return day > 0 and calendar(day).y == day


## Jour du mois (1 à 31) et mois de l'année (0 = janvier) affichés pour le jour « day ».
func day_of_month(day: int) -> int:
	return day - calendar(day).y + 1


func month_of_year(day: int) -> int:
	return posmod(calendar(day).x, 12)


## Nombre d'étapes en attente (0 : la journée en cours est terminée).
func pending() -> int:
	return _queue.size()


## Appelée à chaque image par game_scene._process, après l'avancée de _time.
## budget_us < 0 : toutes les étapes en attente, sans limite.
func advance(budget_us: int = BUDGET_US) -> void:
	var day := int(game._time / game.day_cycle_s)
	if game._last_day < 0:            # nouvelle partie ou chargement : on repart du jour courant
		_queue.clear()
		_queued_day = day
		game._last_day = day
	while _queued_day < day:
		_queued_day += 1
		_enqueue(_queued_day)
	_run(budget_us)


## Chargement (I-02-04b, D-35 A) : le jour « day » est déjà traité ; le suivant sera le premier
## joué. Avant, l'horloge repartait du jour courant à la première image (_last_day = -1) et un
## outil qui enchaînait run_days juste après un chargement perdait un jour.
func cale(day: int) -> void:
	_queue.clear()
	_queued_day = day
	game._last_day = day


## Tests et rattrapage : avance de n jours sans attendre, toutes les étapes de chaque jour.
func run_days(n: int) -> void:
	flush()
	for k in n:
		game._time += game.day_cycle_s
		advance(-1)


## Termine sans attendre les étapes en attente (avant une sauvegarde, par exemple).
func flush() -> void:
	_run(-1)


## Exécute tout de suite les étapes d'un jour, sans la file (outils de mesure : test_audit).
## Avec mensuelles = false, les étapes de fin de mois sont laissées de côté.
func run_day_steps(day: int, mensuelles: bool) -> void:
	for s in _steps:
		if bool(s[4]) and (not mensuelles or not is_month_end(day)):
			continue
		_call(day, str(s[2]), s[3], int(s[0]))
	_fin_de_jour(day)


func remise_a_zero_mesures() -> void:
	max_frame_us = 0
	cout_max_us.clear()


func _enqueue(day: int) -> void:
	var fin := is_month_end(day)
	for s in _steps:
		if bool(s[4]) and not fin:
			continue
		_queue.append([day, s[2], s[3], s[0]])


## budget_us < 0 : sans limite. Avant chaque étape (sauf la première de l'image), l'horloge
## estime sa durée par celle de sa dernière exécution et la reporte à l'image suivante si le
## budget serait dépassé. Seule une étape qui dure à elle seule plus que le budget le dépasse.
func _run(budget_us: int) -> void:
	if _en_cours:
		return
	_en_cours = true
	var t0 := Time.get_ticks_usec()
	var n := 0
	while not _queue.is_empty():
		var e: Array = _queue[0]
		if budget_us >= 0 and n > 0 and Time.get_ticks_usec() - t0 + int(cout_us.get(e[1], 0)) > budget_us:
			break
		_queue.pop_front()
		var t1 := Time.get_ticks_usec()
		_call(int(e[0]), str(e[1]), e[2], int(e[3]))
		if _queue.is_empty() or int(_queue[0][0]) != int(e[0]):
			_fin_de_jour(int(e[0]))
		cout_us[e[1]] = Time.get_ticks_usec() - t1
		cout_max_us[e[1]] = maxi(int(cout_max_us.get(e[1], 0)), int(cout_us[e[1]]))
		n += 1
	_en_cours = false
	frame_us = Time.get_ticks_usec() - t0
	if budget_us >= 0:
		max_frame_us = maxi(max_frame_us, frame_us)
		if game.has_method("_prof_add"):
			game._prof_add("horloge", frame_us)


func _call(day: int, nom: String, f: Callable, prio: int) -> void:
	game._last_day = day          # les étapes lisent le jour qu'elles traitent
	var bus = game.get("_ev")
	if bus:
		bus.avant_etape(day, prio)
	if trace_on:
		trace.append("%d:%s" % [day, nom])
	f.call()
	if bus:
		bus.apres_etape()


func _fin_de_jour(day: int) -> void:
	var bus = game.get("_ev")
	if bus:
		bus.fin_de_jour(day)

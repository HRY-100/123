extends RefCounted
## Calculs confiés aux autres cœurs du processeur (zoom rapide) : l'image continue pendant ce
## temps. Un calcul ne touche ni aux nœuds, ni à ce que la partie peut modifier entre-temps ; il
## rend ses résultats, posés ensuite par le fil principal. Même résultat quel que soit le nombre
## de cœurs.

const PARTS_MAX := 4      # cœurs pris au plus : le jeu garde les autres [PI]

static var _taches := {}  # objet demandeur (identifiant) → tâches en cours


## Cœurs disponibles pour un calcul : deux restent au jeu (affichage, circulation).
static func nombre() -> int:
	return clampi(OS.get_processor_count() - 2, 1, PARTS_MAX)


## Fait tous ces calculs (fonctions sans argument) et rend leurs résultats, dans l'ordre.
static func tous(qui: Object, calculs: Array) -> Array:
	var lot := {"suivant": 0, "faits": [], "verrou": Mutex.new()}
	(lot.faits as Array).resize(calculs.size())
	var id := qui.get_instance_id()
	var miennes: Array = []
	for i in mini(nombre(), calculs.size()):
		miennes.append(WorkerThreadPool.add_task(_ouvrier.bind(lot, calculs), true, "Calcul en fond"))
	_taches[id] = (_taches.get(id, []) as Array) + miennes
	for t in miennes:
		while not WorkerThreadPool.is_task_completed(t):
			await (Engine.get_main_loop() as SceneTree).process_frame
			if not _taches.has(id):   # le demandeur est parti (finir)
				return []
		WorkerThreadPool.wait_for_task_completion(t)
		(_taches[id] as Array).erase(t)
	if (_taches[id] as Array).is_empty():
		_taches.erase(id)
	return lot.faits


## Partage les rangs 0 à total en bandes : f(premier, dernier exclu). Résultats dans l'ordre.
static func bandes(total: int, f: Callable) -> Array:
	var n := nombre() * 2   # bandes plus courtes : les cœurs finissent ensemble
	var out: Array = []
	for k in n:
		@warning_ignore("integer_division")
		out.append(f.bind(total * k / n, total * (k + 1) / n))
	return out


static func _ouvrier(lot: Dictionary, calculs: Array) -> void:
	var verrou: Mutex = lot.verrou
	while true:
		verrou.lock()
		var k: int = lot.suivant
		lot.suivant = k + 1
		verrou.unlock()
		if k >= calculs.size():
			return
		var r = (calculs[k] as Callable).call()
		verrou.lock()
		lot.faits[k] = r
		verrou.unlock()


## Avant qu'un demandeur disparaisse : ses calculs en cours se terminent.
static func finir(qui: Object) -> void:
	var id := qui.get_instance_id()
	for t in _taches.get(id, []):
		WorkerThreadPool.wait_for_task_completion(t)
	_taches.erase(id)

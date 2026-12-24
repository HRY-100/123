extends RefCounted
## Mémoire de la Carte vivante : chaque jour, ce que vaut chaque information dans chaque quartier, et le
## jour où chaque bâtiment a été vu pour la première fois. C'est ce qui permet de revoir un jour passé.
## Chaque valeur tient sur deux octets, arrondie à l'unité.

const MAX := 120          # jours gardés [PI]
const RIEN := 65535       # ce quartier n'a rien à dire

var cles: Array = []      # informations gardées, dans l'ordre d'écriture
var nq := 0               # nombre de quartiers
var jours: Array = []     # [jour, PackedByteArray], du plus ancien au plus récent
var nes := {}             # bâtiment → jour où il est apparu ; -1 : déjà là au premier relevé


func vider() -> void:
	cles = []
	nq = 0
	jours = []
	nes = {}


## v : information → une valeur par quartier (NAN : rien à dire) ; batis : numéros des bâtiments debout.
func noter(j: int, v: Dictionary, batis: Array) -> void:
	var n: int = v.values()[0].size()
	if v.keys() != cles or n != nq:   # une autre carte, ou une version qui garde autre chose
		cles = v.keys()
		nq = n
		jours = []
	while not jours.is_empty() and jours[-1][0] >= j:
		jours.pop_back()
	var o := PackedByteArray()
	o.resize(cles.size() * nq * 2)
	var i := 0
	for k in cles:
		for x: float in v[k]:
			o.encode_u16(i, RIEN if is_nan(x) else clampi(roundi(x), 0, RIEN - 1))
			i += 2
	jours.append([j, o])
	if jours.size() > MAX:
		jours.pop_front()
	var neuf := nes.is_empty() and jours.size() == 1
	var encore := {}
	for id in batis:
		encore[int(id)] = nes.get(int(id), -1 if neuf else j)
	nes = encore


func premier() -> int:
	return -1 if jours.is_empty() else int(jours[0][0])


## Ce que valait cette information ce jour-là, ou au dernier relevé d'avant ; vide s'il n'y en a pas.
func lire(j: int, cle: String) -> PackedFloat32Array:
	var c := cles.find(cle)
	var o := PackedFloat32Array()
	var i := jours.size() - 1
	while i >= 0 and jours[i][0] > j:
		i -= 1
	if c < 0 or i < 0:
		return o
	o.resize(nq)
	for q in nq:
		var x: int = jours[i][1].decode_u16((c * nq + q) * 2)
		o[q] = NAN if x == RIEN else float(x)
	return o


## Ce bâtiment était-il là ce jour-là ?
func debout(id: int, j: int) -> bool:
	return int(nes.get(id, j + 1)) <= j


# --- Sauvegarde ---------------------------------------------------------------------------

func ecrire() -> Dictionary:
	if jours.is_empty():
		return {}
	var tout := PackedByteArray()
	for x in jours:
		tout.append_array(x[1])
	return {"cles": cles, "nq": nq, "jours": jours.map(func(x): return x[0]), "d": Marshalls.raw_to_base64(tout.compress(FileAccess.COMPRESSION_ZSTD)),
		"ids": nes.keys(), "nes": nes.values()}


## Absente ou abîmée : la mémoire repart de zéro.
func relire(d: Dictionary) -> void:
	vider()
	for x in [["jours", TYPE_ARRAY], ["cles", TYPE_ARRAY], ["ids", TYPE_ARRAY], ["nes", TYPE_ARRAY], ["d", TYPE_STRING]]:
		if typeof(d.get(x[0])) != x[1]:
			return
	var l: Array = d.get("jours", [])
	var c: Array = d.get("cles", [])
	var n := int(d.get("nq", 0))
	var ids: Array = d.get("ids", [])
	var dates: Array = d.get("nes", [])
	if l.is_empty() or l.size() > MAX or c.is_empty() or c.size() > 64 or n < 1 or n > 1024 or ids.size() != dates.size():
		return
	var pas := c.size() * n * 2
	var tout := Marshalls.base64_to_raw(str(d.get("d", "")))
	if tout.is_empty():
		return
	tout = tout.decompress(pas * l.size(), FileAccess.COMPRESSION_ZSTD)
	if tout.size() != pas * l.size():
		return
	cles = c.map(func(x): return str(x))
	nq = n
	for i in l.size():
		jours.append([int(l[i]), tout.slice(i * pas, (i + 1) * pas)])
	for i in ids.size():
		nes[int(ids[i])] = int(dates[i])

# I-02-05 (audit) : prototype de 05_01 §C.7 dans une copie déjà instrumentée (instrumenter_copie.py).
# Usage : python3 prototype_C7.py <copie> <ATTRACT_RATE> <ARRIVALS_MAX> <departs 0|1> [insatisfaction 0|1, défaut 1] [base libres|logements, défaut libres]
# - flux d'attractivité (inflow, outflow) retiré ; attractivité gardée (game._attract) ;
# - retrait aléatoire des ménages retiré ; la demande d'installation ne sert plus qu'au
#   remplissage demandé par les outils et les tests ;
# - étape quotidienne « arrivées » (priorité 45) : clamp(libres / 2,24 × RATE × attractivité, 0, MAX)
#   ménages, chacun n'entre que s'il trouve un logement abordable ;
# - départs (si 1), dans la démographie, une fois par année de vie du ménage : tous les actifs au
#   chômage depuis plus d'1 an de vie → 0,25 par an, plafond 2 % des ménages par année de vie ;
#   bâtiment de satisfaction < 0,25 → 0,15 par an.
import sys
copie, rate, amax, dep = sys.argv[1], float(sys.argv[2]), int(sys.argv[3]), sys.argv[4] == "1"
insat = len(sys.argv) < 6 or sys.argv[5] == "1"
base = sys.argv[6] if len(sys.argv) > 6 else "libres"
def rep(p, old, new):
    p = copie + "/" + p
    s = open(p).read(); assert s.count(old) == 1, (p, old[:60]); open(p, "w").write(s.replace(old, new))
rep("bench/city_data.gd", "var _housing := 0 ", "var _attract := 0.45   # PROTOTYPE I-02-05\nvar _housing := 0 ")
rep("bench/city_life.gd", """	var inflow := _housing * 1.2 * attract * month_f   # un quartier attractif se remplit en ~3 semaines
	var outflow := _settle_demand * 0.3 * clampf(_unemployment * 2.0 + (0.4 - _avg_sat) * 2.0, 0.0, 1.0) * month_f
	_settle_demand = clampf(_settle_demand + inflow - outflow, 0.0, float(_housing))
""", "\t_attract = attract   # PROTOTYPE I-02-05 : plus de flux agrégé\n")
rep("bench/city_life.gd", """	clock.subscribe("day", 50, "secours",""", """	clock.subscribe("day", 45, "arrivées", func(): if _citizens: _citizens.daily_arrivals())   # PROTOTYPE I-02-05
	clock.subscribe("day", 50, "secours",""")
rep("bench/citizens.gd", "\twhile total() > target + hh.MAX_MEM and steps < 60 and hh.n > 0:", "\twhile false and total() > target + hh.MAX_MEM and steps < 60 and hh.n > 0:   # PROTOTYPE I-02-05")
rep("bench/citizens.gd", "## Jour de jeu courant (le même que l'horloge", """## PROTOTYPE I-02-05 : demande d'arrivée du jour (05_01 §C.7).
const C7_RATE := %s
const C7_MAX := %d
func daily_arrivals() -> void:
	var libres := maxf(0.0, float(game._housing - total()))
	var assiette := %s
	var n := clampi(int(round(assiette / 2.24 * C7_RATE * float(game._attract))), 0, C7_MAX)
	n = mini(n, int(ceil(libres / 2.24)))
	sonde["c7_dem"] = int(sonde.get("c7_dem", 0)) + n
	_fused_frame = false
	for k in n:
		_add_household()


## Jour de jeu courant (le même que l'horloge""" % (repr(rate), amax, "libres" if base == "libres" else "float(game._housing)"))
if dep:
    rep("bench/demography.gd", "\t_birth_step(c, hid, day, hw, n, kids, mother, died, forced_b, a1, s1, a2, s2)\n",
        "\t_birth_step(c, hid, day, hw, n, kids, mother, died, forced_b, a1, s1, a2, s2)\n\t_proto_departs(c, hid, day)   # PROTOTYPE I-02-05\n")
    rep("bench/demography.gd", "## Naissance du ménage (§C.3), d'après le relevé.", """## PROTOTYPE I-02-05 : départs par décision du ménage (05_01 §C.7).
const PROTO_INSAT := %s
var proto := {"chomage_hh": 0, "chomage_pers": 0, "chomage_plafond": 0, "insat_hh": 0, "insat_pers": 0}
var _proto_day := -1
var _proto_cap := 0
func _proto_departs(c, hid: int, day: int) -> void:
	var h := int(c.hh.index_of_hid.get(hid, -1))
	if h < 0:
		return
	if day != _proto_day:
		_proto_day = day
		var tot := 0
		for hh_i in c.hh.n:
			tot += int(c.hh.weight[hh_i])
		_proto_cap = int(ceil(0.02 * tot / 3.0))
	var act := 0
	var longs := 0
	for k in c.hh.size[h]:
		var i: int = c.hh.member(h, k)
		var st := int(c._status[i])
		if st == 3 or st == 4:
			act += 1
			if st == 4 and int(c._unemp[i]) >= 0 and day - int(c._unemp[i]) > 3:
				longs += 1
	var w := int(c.hh.weight[h])
	var motif := ""
	var k := 0
	if act > 0 and longs == act:
		k = _draw(w, 0.25, _rng_f)
		if k > 0:
			if _proto_cap <= 0:
				proto.chomage_plafond += k
				k = 0
			else:
				k = mini(k, _proto_cap)
				_proto_cap -= k
				motif = "chomage"
	if k == 0 and PROTO_INSAT:
		var b = game._bld.get(int(c.hh.home[h]))
		if b != null and float(b.get("sat", 1.0)) < 0.25:
			k = _draw(w, 0.15, _rng_f)
			motif = "insat"
	if k <= 0:
		return
	var n := 0
	for _j in k:
		h = int(c.hh.index_of_hid.get(hid, -1))
		if h < 0:
			break
		n += c._leave_one(h)
	proto[motif + "_hh"] += k
	proto[motif + "_pers"] += n


## Naissance du ménage (§C.3), d'après le relevé.""" % ("true" if insat else "false"))
print("prototype C.7 posé : RATE %s, MAX %d, départs %s, insatisfaction %s, base %s" % (rate, amax, dep, insat, base))

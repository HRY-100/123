"""Contrôle l'arbre des douze âges puis écrit docs/ARBRE_DES_AGES.md.
Usage : python3 outils/arbres/generer.py [dossier des fiches civ-1]"""
import itertools, os, re, sys
sys.dont_write_bytecode = True
ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
from donnees import *
ROM = "I II III IV V VI VII VIII IX X XI XII".split()
UN = {"P": 1, "M": 2, "G": 4}; DUR = {"P": .5, "M": 1, "G": 2}; TN = {"P": "petite", "M": "moyenne", "G": "grande"}
PRINC = ["Matières", "Nourriture", "Transport", "Construction", "Savoir", "Combat"]
fautes = []; nf = 0
for a in AGES: a["evos"].sort(key=lambda e: e[0])
fiches = sys.argv[1] if len(sys.argv) > 1 else None
PAR = {a["n"]: a for a in AGES}
EVO = {(a["n"], e[0]): e for a in AGES for e in a["evos"]}
BAT = {(a["n"], b[0]): b for a in AGES for b in a["bats"]}

def faute(t):
    if t not in fautes: fautes.append(t)

def trouve(n, x):
    """Où est x, vu depuis l'âge n : même âge, « II.D3 » d'un âge passé, ou bâtiment plus ancien."""
    if "." in x and x.split(".")[0] in ROM:
        c = tuple(x.split(".", 1))
        if c in EVO and ROM.index(c[0]) < ROM.index(n): return c
    elif (n, x) in EVO or (n, x) in BAT: return (n, x)
    else:
        for m in reversed(ROM[:ROM.index(n)]):
            if (m, x) in BAT: return (m, x)
    faute(f"{n} : « {x} » n'existe pas"); return None

def tout(n, liste, vu=None, pile=()):
    vu = set() if vu is None else vu
    for x in liste:
        c = trouve(n, x)
        if c is None: continue
        if c in pile: faute(f"{n} : boucle sur « {x} »"); return vu
        if c not in vu:
            tout(c[0], [EVO[c][2]] + EVO[c][3] if c in EVO else BAT[c][1], vu, pile + (c,)); vu.add(c)
    return vu

def fiche(n, genre, i):
    global nf
    if i in ("", "-") or not fiches: return
    k = ROM.index(n) + 1; nf += 1
    dossier = {"BAT": "Batiments", "TEC": "Technologies"}[genre]
    if not any(os.path.exists(f"{fiches}/{d}/{dossier}/Fiches/AGE{k:02d}_{genre}_{i}.json") for d in os.listdir(fiches) if d.startswith(f"Age-{k}_")):
        faute(f"{n} : fiche {genre} {i} absente")

# 1. Chaque âge : noms, liens, gains, voies
ACQUIS = {}; avant = set()   # ce que tout joueur possède forcément en quittant l'âge
debut_gain = {}
for a in AGES:
    n = a["n"]; noms = [b[0] for b in a["bats"]]; codes = [e[0] for e in a["evos"]]
    if len(set(noms + codes)) != len(noms + codes): faute(n + " : doublon")
    if a["base"] != noms[0] or a["bats"][0][1]: faute(n + " : bâtiment principal")
    tout(n, noms + codes)
    for b in a["bats"]:
        fiche(n, "BAT", b[3])
        if n in ROM[2:9] and b[2].startswith("Loge"): faute(f"{n} : « {b[0]} » fait double emploi avec la zone résidentielle")
    for c, nom, ou, dem, t, lig, gain, avec, f in a["evos"]:
        fiche(n, "TEC", f)
        if ou not in noms: faute(f"{n} {c} : lieu inconnu {ou}")
        if not re.search(r"\d|[Oo]uvre", gain): faute(f"{n} {c} : gain sans chiffre ni ouverture")
        for p in re.findall(r"(\d+) %", gain):
            if int(p) < 25: faute(f"{n} {c} : gain de {p} %")
        if all(re.search(r"pertes|touche .*moins|rétabli|se répare", p) for p in gain.split(" ; ")): faute(f"{n} {c} : réduit seulement des pertes")
        if not avec or any(x not in codes or x == c for x in avec): faute(f"{n} {c} : complément")
        for quoi, cle in (("nom", nom.lower()), ("gain", gain.lower()[:26])):
            if (quoi, cle) in debut_gain and f != "-":   # « - » : document du propriétaire, laissé tel quel
                faute(f"{n} {c} et {debut_gain[quoi, cle]} : même {quoi}")
            debut_gain[quoi, cle] = f"{n} {c}"
        if re.search(r"[Rr]echerches? .*(plus rapides|× \d)", gain) and (n, c) not in DUREE_RECHERCHE: faute(f"{n} {c} : bonus de recherche non compté")
    manque = [l for l in PRINC if l not in [e[5] for e in a["evos"]]]
    if manque: faute(f"{n} : lignée absente {manque}")
    socle = tout(n, a["oblig"]) | avant
    a["rattrape"] = sorted(c for c in tout(n, a["oblig"]) - avant if c[0] != n and c in EVO)
    for texte, besoin in a["regles"]:
        for x in besoin:
            if trouve(n, x) not in socle: faute(f"{n} : la condition « {texte} » suppose « {x} », qui n'est pas obligatoire")
    a["combi"] = []
    for co in itertools.combinations(a["voies"], a["choix"]) if a["choix"] else []:
        v = tout(n, a["oblig"] + [x for w in co for x in w[1]])
        ev = [EVO[c] for c in v if c in EVO and c[0] == n]
        a["combi"].append((len(ev), sum(DUR[e[4]] for e in ev)))
    if a["choix"] == 2:
        for w in a["voies"]:
            if tout(n, w[1]) <= socle: faute(f"{n} : voie gratuite « {w[0]} »")
            for w2 in a["voies"]:
                if w2 is not w and tout(n, w2[1]) <= tout(n, w[1]) | socle: faute(f"{n} : « {w[0]} » donne aussi « {w2[0]} »")
    if tout(n, a["oblig"]) & AUTRES_CIVILISATIONS: faute(f"{n} : passage impossible sans autre civilisation")
    if sum(not tout(n, w[1]) & AUTRES_CIVILISATIONS for w in a["voies"]) < a["choix"]: faute(f"{n} : pas assez de voies sans autre civilisation")
    ACQUIS[n] = avant = socle
for n, x in AUTRES_CIVILISATIONS:
    if n != "fin": trouve(n, x)
    elif x not in [v[0] for v in VICTOIRES]: faute(f"victoire inconnue {x}")
if sum(("fin", v[0]) not in AUTRES_CIVILISATIONS for v in VICTOIRES) < 1: faute("aucune victoire sans autre civilisation")

# 2. Ressources : on paie un âge avec ce que l'âge d'avant produit à coup sûr
def source_sure(n, s):
    if s == "ventes": return ("III", "Marché") in ACQUIS[n]
    return s in SOURCES or trouve(n, s) in ACQUIS[n]
for k, a in enumerate(AGES):
    n = a["n"]
    if len(RESSOURCES[n]) != len(COMPTEURS): faute(f"{n} : il faut {len(COMPTEURS)} compteurs")
    for forme, s in RESSOURCES[n]:
        if s not in SOURCES: trouve(n, s)
        if n != "XII" and not source_sure(n, s): faute(f"{n} : « {forme} » vient de « {s} », qui n'est pas obligatoire")
    p = ROM[max(k - 1, 0)]
    for mot in re.findall(r"\d (\D+?)(?: \+|$)", a["unite"]):
        if mot == "nourriture": continue
        s = [s for forme, s in RESSOURCES[p] if mot in re.split(r"[ ,]+", forme.lower())]
        if not s: faute(f"{n} : se paie en « {mot} », que l'Âge {p} ne produit pas")

# 3. Équilibre : paysans et vitesse des recherches
cumul = 1.0; EQ = []
for n in AUX_CHAMPS:
    for c, f in PAR_PAYSAN.items():
        if c[0] == n:
            cumul *= f
            if c not in EVO or not re.search({1.25: r"25 %|4 paysans", 2: r"× 2|moitié", 3: r"travail de 3"}.get(f, "$^"), EVO[c][6]): faute(f"{c[0]} {c[1]} : gain par paysan différent du texte")
    besoin = AUX_CHAMPS["III"] / AUX_CHAMPS[n]; EQ.append((n, AUX_CHAMPS[n], besoin, cumul))
    if n != "III" and not 1 <= cumul / besoin <= 1.6: faute(f"{n} : un paysan produit {cumul:.1f} fois plus, il en faut {besoin:.1f}")
d = 1.0
for c, f in DUREE_RECHERCHE.items():
    d *= f
    if c not in EVO or "echerche" not in EVO[c][6]: faute(f"{c} : bonus de recherche absent du texte")
if 1 / d > 4: faute(f"recherches {1 / d:.1f} fois plus rapides")
rend = lambda charge, vitesse: 60 * charge / (charge / vitesse + 2)   # exemple de la règle 2 : le trajet dure 2 fois la récolte
if [round(rend(*x), 1) for x in ((1, 1), (2, 1), (2, 1.5), (1.5, 1.5), (3, 1.5))] != [20, 30, 36, 30, 45]: faute("exemple de la règle 2")
if list(DATES) != ROM or sorted(DATES.values()) != list(DATES.values()): faute("dates")

# 4. Zones et monuments
rangs = [ROM.index(z[1]) for z in ZONES]
if rangs != sorted(rangs): faute("zones : ordre")
for i, z in enumerate(ZONES):
    n = z[1]; tout(n, z[2])
    if MONUMENTS[n][i] != z[2][0]: faute(f"zone {z[0]} : le monument n'ouvre pas la zone")
    if not re.search(r"\d|tout de suite", z[5]): faute(f"zone {z[0]} : pouvoir sans effet visible")
if list(MONUMENTS) != ROM[2:9] or list(MONUMENTS_NOUVEAU_MONDE) != ROM[9:]: faute("monuments : âges")
VIENT = dict(VIENT_DE)
def suite(c, p):
    if VIENT.get(c, p) != p: faute(f"{c[0]} : « {c[1]} » vient de deux bâtiments, « {VIENT[c][1]} » et « {p[1]} »")
    VIENT[c] = p
for table in (MONUMENTS, MONUMENTS_NOUVEAU_MONDE):
    dernier = {}
    for n, formes in table.items():
        if len(formes) != sum(r <= ROM.index(n) for r in rangs): faute(f"{n} : nombre de monuments")
        for i, m in enumerate(formes):
            nom = m.lstrip("*"); connu = any((x, nom) in BAT for x in ROM[:ROM.index(n) + 1])
            if (m[0] == "*") == connu: faute(f"{n} : monument « {m} »")
            if nom in EN_ORBITE: faute(f"{n} : le monument « {nom} » est en orbite, il ne peut pas se transformer sur place")
            if i in dernier and dernier[i][1] != nom and (n, nom) in BAT: suite((n, nom), dernier[i])
            dernier[i] = (n, nom)
for k in range(1, 10): suite((ROM[k], AGES[k]["base"]), (ROM[k - 1], AGES[k - 1]["base"]))
suite(("XII", PAR["XII"]["base"]), ("X", PAR["X"]["base"]))

# 5. Transformations : une origine plus ancienne, et une seule suite par bâtiment
apres = {}
for c, p in VIENT.items():
    if c not in BAT: faute(f"transformation : {c} n'existe pas")
    if ROM.index(p[0]) >= ROM.index(c[0]): faute(f"transformation : {c} avant {p}")
    if c in VIENT_DE and p not in BAT: faute(f"transformation : {p} n'existe pas")
    if apres.setdefault(p, c) != c: faute(f"{p[0]} : « {p[1]} » devient à la fois « {apres[p][1]} » et « {c[1]} »")
for n, x in BAT:
    if any((m, x) in BAT for m in ROM[:ROM.index(n)]) and (n, x) not in VIENT and (n, x) not in NOUVEAU_MONDE: faute(f"{n} : « {x} » existe déjà à un âge plus ancien")

# 6. Équipes : elles arrivent avec la dernière zone, et leur bâtiment existe là où on le dit
if EQUIPES_AGE != ZONES[-1][1]: faute("équipes : elles n'arrivent pas avec la dernière zone")
if len({q[0] for q in EQUIPES}) != len(EQUIPES): faute("équipes : doublon")
for q in EQUIPES:
    ici = {"arbre": (EQUIPES_AGE, q[3]) in BAT, "base": q[3] == PAR[EQUIPES_AGE]["base"]}
    if not all(q): faute(f"équipe {q[0]} : case vide")
    if not ici.get(q[4]): faute(f"équipe {q[0]} : bâtiment « {q[3]} » introuvable ({q[4]})")
# 7. « S'installer » et transformation rue par rue
noms = {z[4] for z in ZONES} | {e[1] for e in EVO.values()} | {b[0] for b in BAT.values()}
if AIDE[0] in noms: faute(f"« {AIDE[0]} » : nom déjà pris")
if TOUJOURS_DIRIGES < 1: faute("s'installer : plus personne à diriger")
debut_rues = ROM.index(ZONES[0][1]) + 1
for a in AGES[debut_rues:-1]:
    if TRANSFORMATION > a["jours"]: faute(f"{a['n']} : la transformation des rues ({TRANSFORMATION} jours) peut finir après l'âge")
    if TRANSFORMATION + APPRENDRE[0] > min(c[1] for c in a["combi"]) + a["jours"]: faute(f"{a['n']} : les derniers habitants n'ont pas le temps d'apprendre leur métier")
if [ROM.index(n) for n in METIERS] != sorted(ROM.index(n) for n in METIERS) or list(METIERS)[0] != ZONES[0][1]: faute("métiers : ordre")
if ECOLE not in BAT: faute("métiers : école introuvable")
if not APPRENDRE[1] < APPRENDRE[0]: faute("métiers : l'école ne sert à rien")
# 8. Marché : une fonction nouvelle par forme, la part, et des contrats avant le premier manque possible
i = [z[0] for z in ZONES].index("Commerciale")
formes = {n: f[i].lstrip("*") for t in (MONUMENTS, MONUMENTS_NOUVEAU_MONDE) for n, f in t.items() if len(f) > i}
if list(MARCHE) != ["III"] + list(formes)[:-2]: faute("marché : un âge sans fonction nouvelle")
for n, m in MARCHE.items():
    if m[0] != formes.get(n, "Marché"): faute(f"{n} : le marché s'appelle « {m[0]} » ici et « {formes.get(n)} » dans les monuments")
    if not all(m): faute(f"{n} : marché, case vide")
for j in (1, 3):
    if len({m[j] for m in MARCHE.values()}) != len(MARCHE): faute("marché : deux fonctions identiques")
if noms & {m[1] for m in MARCHE.values()}: faute(f"marché : nom déjà pris {noms & {m[1] for m in MARCHE.values()}}")
if ("III", "Marché") not in ACQUIS["III"]: faute("marché : facultatif, la zone agricole ne verserait rien")
if [p[0] for p in PARTS] != sorted({p[0] for p in PARTS}) or len({p[1] for p in PARTS}) < 3: faute("marché : les parts ne donnent pas de choix")
if MARCHE.get(CONTRATS[0], ("", ""))[1] != "Contrats": faute("contrats : mauvais âge")
if CONTRATS[1] <= 1: faute("contrats : un gisement ne servirait plus à rien")
for m, n in MANQUES:
    if ROM.index(n) < ROM.index(CONTRATS[0]): faute(f"{n} : {m} demandé avant les contrats")
for a in AGES[:9]:
    for t in [r[0] for r in a["regles"]] + [w[0] for w in a["voies"]] + [b[2] for b in a["bats"] if re.search("demande|gisement", b[2])]:
        manque = [m for m, _ in MANQUES if m in t.lower()]
        if ("gisement" in t.lower() or manque and "livrés sans" not in t) and "contrat" not in t: faute(f"{a['n']} : « {t} » bloque une carte sans gisement")
        for m in manque:
            if ROM.index(a["n"]) < ROM.index(dict(MANQUES)[m]): faute(f"{a['n']} : {m} demandé plus tôt que prévu")
for n, genre, i, _ in REGROUPES:
    fiche(n, genre, i)
    if i in [b[3] for b in PAR[n]["bats"]] + [e[8] for e in PAR[n]["evos"]]: faute(f"{n} : fiche {i} regroupée mais encore présente")
if fautes:
    print("\n".join(fautes)); sys.exit(1)

# ---------------------------------------------------------------- document
OU = {"arbre": "", "base": " ★"}
mil = lambda x: f"{x:,}".replace(",", " ")
nb = lambda x: ("%.3g" % x).replace(".", ",")
date = lambda n: f"{mil(-DATES[n])} av. J.-C." if DATES[n] < 0 else str(DATES[n])
def lien(n, x):
    c = trouve(n, x)
    if c in EVO: return x if c[0] == n else f"{EVO[c][1]} (Âge {c[0]})"
    return x if c[0] == n else f"{x} (Âge {c[0]})"
civ = lambda n, x: " ◆" if (n, x) in AUTRES_CIVILISATIONS else ""
etoile = lambda m: m.lstrip("*") + (" ★" if m[0] == "*" else "")
def tableau_monuments(table):
    return ["| Âge | " + " | ".join(z[0] for z in ZONES) + " |\n|---|" + "---|" * len(ZONES)] + [f"| {n} | " + " | ".join([etoile(m) for m in f] + [" "] * (len(ZONES) - len(f))) + " |" for n, f in table.items()]
E = len(EVO); B = len(BAT); T = len(VIENT); tj = sum(a["jours"] for a in AGES)
o = [f"""# Age Of Serenity : l'arbre des douze âges

**Statut : concept. Programmés : l'Âge I (le camp, ses 19 évolutions et ses 12 bâtiments) ; l'Âge II (le passage, ses 14 évolutions, ses 12 bâtiments, ses raids ; le défenseur, le frondeur et l'archer s'y forment) ; l'Âge III (le passage, ses 16 évolutions, ses 10 bâtiments, son armée, ses zones agricole et résidentielle) ; l'Âge IV (le passage, la ville refaite rue par rue, ses 12 évolutions, ses bâtiments, son armée, sa zone commerciale) ; l'Âge V (le passage, ses 15 évolutions, ses bâtiments, son armée, sa zone industrielle, les contrats de la Bourse, les paysans en trop qui changent de zone, le marché qui achète à la réserve) ; l'Âge VI (le passage, la ville refaite rue par rue, ses 14 évolutions, sa mine, ses usines, sa gare, ses trains et ses camions, son armée et sa réserve, sa zone de bureaux, les rayons du Grand magasin, ses équipes et ce qui arrive en ville) ; l'entrée dans l'Âge VII (le passage, les trois monuments, la ville refaite rue par rue) ; `docs/AGE_OF_SERENITY.md`, parties 8, 9 et 14 à 43.** {E} évolutions, {B} bâtiments, dont {T} sont la nouvelle forme d'un bâtiment plus ancien.
Fichier produit par `outils/arbres/generer.py` : corriger `outils/arbres/donnees.py`, pas ce document.

- L'Âge I suit le document du propriétaire du 23 décembre 2026. Les autres âges suivent les fiches civ-1.
- ★ = ajout proposé, absent du document (Âge I) ou des fiches (Âges II à XII).
- ◆ = demande d'autres civilisations. Jamais obligatoire : on peut passer tous les âges sans adversaire.
- Tous les nombres sont des propositions, jamais essayées en partie.
- Corrigé le 24 décembre 2026 : blocages, incohérences et doublons (liste en partie 6).

## 1. Les règles

1. **Chaque évolution se sent.** Un gain visible d'au moins 25 %, ou une nouvelle possibilité. Jamais seulement « moins de pertes ».
2. **Chaque évolution se complète avec une autre.** Exemple de l'Âge I, ce qu'une personne rapporte par minute. En viande : 20 sans recherche, 30 avec A2, 36 avec A1 et A2. En bois : 20, puis 30 avec A1, 45 avec A1 et A4.
3. **On recherche dans un bâtiment, contre des ressources et du temps.** Le bâtiment est occupé pendant ce temps, comme dans Age of Empires.
4. **Certains bâtiments en demandent un autre**, ou demandent une évolution, parfois d'un âge passé.
5. **Un âge se paie avec ce que l'âge d'avant produisait.** On n'attend jamais une ressource qu'on ne sait pas encore produire.
6. **On peut toujours rattraper.** Une évolution sautée reste à rechercher plus tard, au prix de son âge.
7. **Le passage d'âge se recherche au bâtiment principal**, quand les conditions sont remplies. Si une condition tombe, la recherche attend, puis reprend.
8. **Rien ne disparaît.** Les bâtiments restent et se transforment sur place (partie 5). La nouvelle forme garde tout ce que l'ancienne savait faire. On ne revient pas à l'âge précédent.
9. **Une zone à la fois.** Elle s'ouvre quand faire la même chose à la main devient lassant (partie 4).
10. **Pas de route, pas de service.** Dès l'Âge I et à tous les âges, un bâtiment qu'aucune route ne relie au bâtiment principal est inactif : il ne loge, ne reçoit, ne cherche et ne produit rien, et ne compte pas pour passer à l'âge suivant. À l'Âge I, les routes sont gratuites ; à l'Âge II, elles coûtent 1 pierre tous les 2 m, et 2 pierres à l'Âge III, une fois pavées. Décidé par le propriétaire les 24 et 26 décembre 2026.
11. **Aucun objectif de population.** Le nombre d'habitants n'ouvre ni un âge, ni une zone, ni une évolution, ni un bâtiment, et ne fait pas gagner la partie (demande du propriétaire, 27 décembre 2026).

**Coûts.** Chaque âge a une unité de coût.

| Recherche | Coût | Durée |
|---|---|---|
| Petite | 1 unité | ½ jour (1 minute) |
| Moyenne | 2 unités | 1 jour (2 minutes) |
| Grande | 4 unités | 2 jours (4 minutes) |
| Passage d'âge | 8 unités | selon l'âge |

**Branches.** A : tronc commun. B et C : les voies vers l'âge suivant. D : spécialisations. E (F à l'Âge I) : combat. À l'Âge I, les branches D et E sont celles du document : élevage et agriculture. À l'Âge XII, F est la recherche extrême.

## 2. Vue d'ensemble

| Âge | Date d'entrée ★ | Unité de coût | Évolutions | Minimum pour passer | Passage |
|---|---|---|---|---|---|"""]
for a in AGES:
    n = sorted(c[0] for c in a["combi"])
    m = "dernier âge" if not n else str(n[0]) if n[0] == n[-1] else f"de {n[0]} à {n[-1]}"
    o.append(f"| {a['n']} {a['nom']} | {date(a['n'])} | {a['unite']} | {len(a['evos'])} | {m} | {str(a['jours']) + ' jours' if a['jours'] else 'sans objet'} |")
o.append(f"""
Les onze recherches de passage durent {tj} jours, soit {tj*2//60} h {tj*2%60:02d} à vitesse normale.

**Entre deux âges, des générations passent.** Validé par le propriétaire le 24 décembre 2026. Une année de vie dure 3 jours de jeu : sans ce bond, les 8 premières personnes pourraient voir l'ère interstellaire. À chaque passage, la date saute et chaque habitant est remplacé par un descendant : même famille, même maison, même métier.

## 3. Quatre ressources, du début à la fin

Validé par le propriétaire le 24 décembre 2026. Le joueur voit toujours quatre compteurs. Leur forme change avec l'âge, leur place non.

| Âge | {' | '.join(COMPTEURS)} |
|---|{'---|' * len(COMPTEURS)}""")
o += [f"| {n} | " + " | ".join(f"{f}" for f, s in r) + " |" for n, r in RESSOURCES.items()]
o.append("\n**D'où viennent l'énergie et les matériaux**\n\n| Âge | Énergie | Matériaux |\n|---|---|---|")
o += [f"| {n} | " + " | ".join(SOURCES.get(s, s) for f, s in r[1:3]) + " |" for n, r in RESSOURCES.items()]
o.append(f"""
- **L'ancien stock n'est pas perdu.** Le compteur garde ce qu'il contient, et l'ancienne forme sert encore à construire. Un coût de 500 acier se paie donc avec le compteur Matériaux.
- **Le reste, ce sont des gisements** ({GISEMENTS}) : on les a ou on ne les a pas. Ils ne sont pas comptés. Ce qui manque s'achète par contrat à partir de l'Âge {CONTRATS[0]} (partie 4).
- **Travailleurs aux champs.** À chaque âge, il faut moins de monde pour nourrir la ville. Les bras libérés remplissent la zone suivante.

| Âge | Aux champs ★ | Un paysan doit produire | Avec toutes les évolutions |
|---|---|---|---|""")
part = lambda x: f"{round(x * 10)} sur 10" if x >= .1 else f"1 sur {round(1 / x)}"
o += [f"| {n} | {part(p)} | × {nb(b)} | × {nb(c)} |" for n, p, b, c in EQ]
o.append(f"\nLes recherches ne deviennent jamais plus de {nb(1 / d)} fois plus rapides, toutes évolutions réunies.")
for k, a in enumerate(AGES):
    n = a["n"]
    o.append(f"\n## Âge {n} : {a['nom']}\n\n{a['depart']}\n\n**Bâtiment principal :** {a['base']}. **Unité de coût :** {a['unite']}.\n\n### Évolutions\n\n| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |\n|---|---|---|---|---|---|---|")
    for c, nom, ou, dem, t, lig, gain, avec, f in a["evos"]:
        o.append(f"| {c} | {nom}{'' if f else ' ★'}{civ(n, c)} | {ou} | {', '.join(lien(n, x) for x in dem) or 'rien'} | {TN[t]} | {gain} | {', '.join(avec)} |")
    o.append("\n### Bâtiments\n\n| Bâtiment | Vient de | Demande | À quoi il sert |\n|---|---|---|---|")
    for nom, dem, role, f in a["bats"]:
        v = VIENT.get((n, nom)); v = "" if not v else f"Âge {v[0]}" if v[1] == nom else f"{v[1]} ({v[0]})"
        o.append(f"| {nom}{'' if f else ' ★'}{civ(n, nom)} | {v or 'neuf'} | {' + '.join(lien(n, x) for x in dem) or 'rien'} | {role} |")
    if n in MONUMENTS:
        o.append("\n### Zones et monuments\n")
        for z, m in zip(ZONES, MONUMENTS[n]):
            t = f"- **{z[0]} :** {etoile(m)}"
            if z[1] == n: t += f". **Cette zone s'ouvre ici.** Demande : {' + '.join(z[2])}"
            if z[0] == "Commerciale": t += f". Fonction nouvelle : {MARCHE[n][1][0].lower() + MARCHE[n][1][1:]}"
            o.append(t + ".")
    if n in MONUMENTS_NOUVEAU_MONDE:
        o.append("\n### Monuments d'un nouveau monde\n\nLa ville de départ garde ses monuments de l'Âge IX.\n")
        neuf = lambda z: f" Fonction nouvelle : {MARCHE[n][1][0].lower() + MARCHE[n][1][1:]}." if z[0] == "Commerciale" and n in MARCHE else ""
        o += [f"- **{z[0]} :** {etoile(m)}.{neuf(z)}" for z, m in zip(ZONES, MONUMENTS_NOUVEAU_MONDE[n])]
    if n == EQUIPES_AGE:
        o.append(f"\n### Équipes dirigées\n\nLes civils sont autonomes. Le joueur dirige : {', '.join(q[0].lower() for q in EQUIPES)}. Détail en partie 4.")
    if a["choix"]:
        o.append(f"\n### Passage à l'Âge {ROM[k+1]}\n\n**Obligatoire**\n" + "\n".join("- " + r[0] for r in a["regles"]))
        if a["rattrape"]: o.append("- À rattraper si ce n'est pas fait : " + ", ".join(f"{EVO[c][1]} (Âge {c[0]})" for c in a["rattrape"]) + ".")
        o.append(f"\n**Au choix, {a['choix']} sur {len(a['voies'])}**\n" + "\n".join("- " + w[0] + (" ◆" if tout(n, w[1]) & AUTRES_CIVILISATIONS else "") + "." for w in a["voies"]))
        o.append(f"\n**Recherche de passage :** 8 unités, {a['jours']} jours, à : {a['base']}.")
o.append("\n### Fin de partie\n\nL'Âge XII n'a pas de passage. Une seule de ces sept victoires suffit (seuils proposés ★).\n\n| Victoire | Condition |\n|---|---|")
o += [f"| {x}{civ('fin', x)} | {y} |" for x, y in VICTOIRES]
o.append("""
## 4. Du contrôle individuel au zonage

Validé par le propriétaire le 24 décembre 2026 : l'ordre des zones, les monuments et leurs pouvoirs, les équipes, le geste « S'installer », la transformation rue par rue et les fonctions du marché. Les nombres restent à essayer.

**Quand chaque zone s'ouvre**

| Zone | Âge | Demande | Pourquoi |
|---|---|---|---|""")
o += [f"| {z[0]} | {z[1]} | {' + '.join(z[2])} | {z[3]} |" for z in ZONES]
o.append("""
**Ce qui pousse tout seul, ce qui se pose à la main**

La règle : l'ouvrage fait la matière, la zone fait les biens. Exception : un bâtiment où l'on recherche se pose toujours à la main, même s'il fait des biens (manufacture de tissus, imprimerie).

| Dans les zones, tout seul | À la main, par le joueur |
|---|---|
| Maisons, puis immeubles | Bâtiment principal et monuments |
| Champs et fermes | Ce qui produit une matière : mines, fonderies, puits, centrales |
| Boutiques et marchands | Les lieux de recherche |
| Ateliers et petites usines, qui font les biens à vendre | Transports : gares, ports, bases |
| Bureaux | Services publics et défense |

Quartier résidentiel (III), quartier ouvrier (VI) et complexe résidentiel (XII) sont l'aspect de la zone résidentielle à ces âges.
""")
o.append("**Le monument de chaque zone, dans la ville de départ** (★ = nouvelle forme, absente des bâtiments)\n")
o += tableau_monuments(MONUMENTS)
o.append("\n**Sur un nouveau monde, à partir de l'Âge X**\n")
o += tableau_monuments(MONUMENTS_NOUVEAU_MONDE)
o.append(f"""
- Un seul monument par zone et par ville. Il se transforme sur place : le joueur n'a pas de nouvel emplacement à trouver.
- La ville de départ garde ses monuments de l'Âge IX. Un marché ne devient pas un port en orbite.
- Une forme ★ arrive avec le passage d'âge. Les autres arrivent quand le bâtiment de ce nom est permis dans son âge.

**Le pouvoir de chaque monument** (lancé par le joueur, puis {ATTENTE} jours d'attente)

| Zone | Pouvoir | Effet |
|---|---|---|""")
o += [f"| {z[0]} | {z[4]} | {z[5]} |" for z in ZONES]
marche = "\n".join(f"| {n if n != 'X' else 'X à XII'} | {m[0]} | {m[1]} | {m[2]} | {m[3].format(parts=', '.join(str(p[0]) for p in PARTS[:-1]) + ' ou ' + str(PARTS[-1][0]))} |" for n, m in MARCHE.items())
parts = ", ".join(f"{p} % ({t})" for p, t in PARTS)
manques = "Matières concernées : " + ", ".join(f"{m} ({n})" for m, n in MANQUES)
avant_equipes = ROM[ROM.index(EQUIPES_AGE) - 1]
bornes = list(METIERS) + ["X"]
metiers = " → ".join(f"{m} ({n if ROM[ROM.index(bornes[i + 1]) - 1] == n else n + (' à ' if ROM.index(bornes[i + 1]) - ROM.index(n) > 2 else ' et ') + ROM[ROM.index(bornes[i + 1]) - 1]})" for i, (n, m) in enumerate(METIERS.items()))
o.append(f"""
**Comment une zone vit**
1. Le joueur trace la zone et la paie en la traçant : le prix du bâtiment pour chaque parcelle de terrain nu ★. Il ne pose plus ces bâtiments un par un.
2. Comme dans CITÉ, des bâtiments de son type y sortent de terre tout seuls, collés à la route et les uns aux autres, en partant du centre : un toutes les 10 secondes dans chaque zone ★. Il n'y a plus rien à payer. Les arbres de la parcelle sont abattus ; la pierre et les baies se récoltent d'abord ★.
3. À la différence de CITÉ, un bâtiment vide ne sert à rien : une ferme ne produit pas, une boutique ne vend pas, une maison n'attire aucune famille. Les personnes sans ouvrage s'y installent et y travaillent d'elles-mêmes ; le joueur peut aussi y envoyer qui il veut (demandes du propriétaire, 27 décembre 2026).
4. À chaque âge, ses rues se transforment une par une.
5. Ce qui a été posé à la main reste. Une maison ou un champ pris dans le tracé change avec sa rue ★.
6. Démolir un bâtiment retire la zone sous lui : rien n'y repousse ★.

**« S'installer » : le travailleur devient habitant**
1. Le joueur sélectionne des travailleurs, puis fait un clic droit sur un bâtiment vide, ou dans la zone : ils se répartissent, un par bâtiment. Une personne barrée au-dessus d'un bâtiment dit qu'il attend quelqu'un.
2. Chacun marche jusqu'au sien, aide à le finir s'il est en chantier, puis change de tenue.
3. Il est alors habitant. Il garde son nom, son âge et sa famille. Il gagne un logement, un métier et, dès que la monnaie existe, un salaire.
4. Le joueur ne le dirige plus, mais peut cliquer dessus pour suivre sa vie.

- **Où il habite :** le paysan dans sa ferme, l'artisan et le marchand au-dessus de leur boutique. Avec la zone résidentielle, les gens habitent un quartier et vont travailler ailleurs.
- **Tout seul :** un travailleur sans rien à faire s'installe de lui-même dans un bâtiment vide après une demi-journée ({nb(SEUL_APRES * 2)} minute). Il va là où l'on a le plus besoin de monde : une ferme habitée pour deux maisons, une boutique pour quatre maisons ou fermes ★. Ces départs s'arrêtent quand il ne reste que {TOUJOURS_DIRIGES} travailleurs dirigés ★ : il reste toujours quelqu'un pour le bois et la pierre.
- **Pas d'erreur définitive ★ :** tant qu'il n'est pas arrivé, ou que sa maison n'est pas bâtie, un nouvel ordre annule l'installation. Pour un soldat, un clic droit sur une zone reste un simple déplacement.
- **{AIDE[0]} ★ (Âges {ZONES[0][1]} à {avant_equipes}) :** {AIDE[1]} habitants reviennent sous les ordres du joueur pendant {AIDE[2]} jours, pour un chantier ou une attaque. Leur travail s'arrête pendant ce temps.
- **À l'Âge {EQUIPES_AGE} ★ :** les derniers travailleurs dirigés deviennent les ouvriers des travaux publics.

**Le marché, cœur de la ville**

Chaque forme ajoute une fonction et garde toutes les précédentes. Acheter et vendre reste possible à tous les âges.

| Âge | Forme | Fonction nouvelle | Ce qui se passe | Ce que vous y gagnez |
|---|---|---|---|---|
{marche}

- **La part du joueur :** {parts}. Elle se règle à tout moment. Avant le marché, les paysans installés déposent tout au stock commun, comme à l'Âge II ★.
- **En nature, puis en argent :** une part des récoltes et des ventes aux Âges {ZONES[0][1]} à {avant_equipes}, de l'argent à partir de l'Âge {EQUIPES_AGE}. Toutes les zones la versent. L'impôt (Lois et fiscalité, Âge III) s'y ajoute.
- **Les ouvrages posés à la main** (mines, fonderies, centrales) ne versent pas une part : ils donnent tout au joueur.
- **L'emplacement compte :** les maisons proches du marché sont mieux nourries et plus contentes. À partir de l'Âge IV, les boutiques de la zone commerciale étendent cet effet ★.
- **Les prix bougent :** plus vous vendez une ressource, moins elle vaut. Plus vous en achetez, plus elle est chère. Le prix revient en 5 jours ★.
- **Un contrat remplace un gisement absent.** {manques}. Il compte partout comme le gisement : conditions de passage, bâtiments, recherches. La matière coûte {nb(CONTRATS[1])} fois son prix ★, donc un vrai gisement reste une chance.
- **Avant les contrats,** le fer et le cuivre qui manquent s'achètent au marché, dès l'Âge III.
- **Sans adversaire :** des marchands neutres passent toujours ★. Aucune fonction du marché ne demande une autre civilisation.

**La transformation rue par rue, à chaque passage d'âge à partir de l'Âge {ROM[debut_rues]}**
1. Elle part du monument de chaque zone, même s'il a encore son ancienne forme, et avance rue par rue jusqu'au bord.
2. Chaque rue est refaite dans les matériaux du nouvel âge, par ses habitants. Ils restent chez eux et gardent leur travail pendant ce temps.
3. Toute la ville est refaite en {TRANSFORMATION} jours ★ ({TRANSFORMATION * 2} minutes), quelle que soit sa taille.
4. Quand sa rue est refaite, l'habitant apprend le métier du nouvel âge : {APPRENDRE[0]} jours, ou {APPRENDRE[1]} seul avec une école publique (Âge {ECOLE[0]}) ★.

- **Le métier le plus courant :** {metiers}.
- **Les bras libérés :** à chaque âge, il faut moins de monde aux champs (partie 3). Les paysans en trop partent travailler dans la zone la plus récente, et déménagent si besoin.
- **Les récoltes ne suffisent pas :** dès l'Âge V, le marché achète à votre réserve la nourriture qui manque aux habitants, et vous en laisse autant que vous le décidez.
- **Ce que cela coûte ★ :** un peu du compteur Matériaux par rue. S'il est vide, la rue suivante attend. Le joueur peut aussi mettre la transformation en pause pour garder ses matériaux.
- **Jamais bloquant ★ :** aucun passage d'âge ne demande une ville entièrement refaite. Une rue en retard saute directement à l'aspect le plus récent.
- **L'aspect change, pas le nombre d'habitants :** loger plus de monde vient des évolutions.

**Qui le joueur dirige**
- Âges I et II : tout le monde, un par un, comme dans Age of Empires.
- Âges III à V : ceux qui ne se sont pas encore installés dans une zone.
- À partir de l'Âge VI et des bureaux : les civils sont autonomes. Le joueur dirige les six équipes de la ville, ci-dessous.
- À tous les âges : les soldats.

**Les équipes de la ville, à partir de l'Âge VI**

| Équipe | Clic droit sur | Résultat | Départ |
|---|---|---|---|
""" + "\n".join(f"| {q[0]} | {q[1]} | {q[2]} | {q[3]}{OU[q[4]]} |" for q in EQUIPES) + """

★ = proposition.

- **Automatiques par défaut.** Les équipes travaillent seules. Dès que le joueur leur donne un ordre, elles lui obéissent. L'ordre fini, elles reprennent leur service.
- **Pourquoi automatiques :** dans le jeu actuel, un malaise doit être soigné en 25 secondes et un incendie atteint en 40 secondes.
- **Sélection, groupes et ordres à la suite :** comme dans Age of Empires.
- **Ce que le joueur apporte :** placer une équipe avant un problème, la regrouper dans un quartier, choisir l'urgence qui passe en premier.
- **Éboueurs :** ils reçoivent un quartier, pas des ordres un par un.
- **Ouvriers des travaux publics :** ils bâtissent ce que le joueur pose encore à la main (mines, gares, forts). Ce sont les héritiers des 8 premières personnes.

**Densité.** Basse à l'ouverture, moyenne à l'Âge VI (Logement ouvrier), haute à l'Âge VII (Béton armé). À l'Âge IX, les robots font travailler les zones la nuit (IA embarquée).

**Sur un nouveau monde, à partir de l'Âge X.** On recommence avec 8 astronautes dirigés un par un, comme les 8 personnes de l'Âge I. Les colons s'installent avec le même geste. Chacune des cinq zones s'y ouvre dès que son monument est en service.""")
o.append("\n## 5. Les bâtiments qui se transforment\n\nLe joueur n'a pas à les reconstruire. S'il n'a pas l'ancien, il peut bâtir le nouveau directement.\n")
debuts = [c for c in dict.fromkeys(VIENT.values()) if c not in VIENT and c in BAT]
for c in sorted(debuts, key=lambda c: ROM.index(c[0])):
    ch = [c]
    while ch[-1] in apres: ch.append(apres[ch[-1]])
    vus = [f"{x[1]} ({x[0]})" for i, x in enumerate(ch) if not i or x[1] != ch[i - 1][1]]
    if len(vus) > 1: o.append("- " + " → ".join(vus))
o.append("""
## 6. Ce qui a été corrigé le 24 décembre 2026

- **Blocages levés :** monnaie obligatoire à l'Âge III ; Âges VI, VIII et X payés avec une matière déjà produite ; centrale électrique dès l'Âge VI ; chantier en orbite obligatoire à l'Âge X.
- **Étapes sautées :** le mousquet demande la poudre, le lanceur réutilisable demande les fusées, et ainsi de suite d'un âge à l'autre.
- **Doublons retirés :** Sélection des cultures (II), Études et traductions (IV), Métallurgie (V), Diplomatie d'alliance et Ambassade (VII).
- **Conditions remises entre les mains du joueur :** la crise de l'Âge III commence quand il lance le passage, la cyberattaque de l'Âge IX est un exercice. Plus de guerre supposée aux Âges VII et VIII, et plus d'alliance à l'Âge VII.
- **Bonus ramenés à ce qu'il faut :** un paysan de l'Âge VII produit 9 fois plus qu'au début de l'Âge III, au lieu de 40. Les recherches vont au plus 3,5 fois plus vite, au lieu de 16.
- **Monuments :** ceux de la ville de départ s'arrêtent à l'Âge IX, chaque nouveau monde a les siens.
- **Carte sans gisement :** charbon, pétrole, uranium ou terres rares absents ne bloquent plus la partie, un contrat les remplace.
- **Ajoutés à l'Âge VI :** commissariat, caserne de pompiers et décharge, d'où partent trois des six équipes.

Les fiches civ-1 regroupées avec une autre :

| Âge | Fiche | Où elle est passée |
|---|---|---|""")
o += [f"| {n} | {i} | {ou} |" for n, g, i, ou in REGROUPES]
o.append("\n## 7. Les lignées, d'âge en âge\n\nL'arbre s'allonge au lieu d'exploser : chaque lignée continue celle de l'âge précédent.\n")
for l in PRINC:
    o.append(f"**{l}**\n" + "\n".join(f"- {a['n']} : " + ", ".join(e[1] for e in a["evos"] if e[5] == l) for a in AGES) + "\n")
open(os.path.join(ICI, "../../docs/ARBRE_DES_AGES.md"), "w", encoding="utf-8").write("\n".join(o))
print(E, "évolutions,", B, "bâtiments,", T, "transformations,", nf, "fiches vérifiées, 0 faute ; passages", tj, "jours")
for a in AGES:
    if a["combi"]: print(a["n"], "évolutions min/max", min(c[0] for c in a["combi"]), max(c[0] for c in a["combi"]), "sur", len(a["evos"]), "| jours de recherche", nb(min(c[1] for c in a["combi"])), "à", nb(max(c[1] for c in a["combi"])))

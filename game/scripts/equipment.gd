extends RefCounted
## Équipements de l'aventure (classeur, onglet « Équipements » : AD.EQUIPMENT, AD.EQUIP_SETS, AD.EQUIP_STATS).
##  - Settings.equipped : emplacement (amulet, ring, belt, boots, cape) -> objet porté ;
##  - Settings.equip_prog : objet -> {lv, n} (niveau 1 à 5, objectif rempli vers le niveau suivant) ;
##  - stat(id) : somme des caractéristiques portées (niveau de chaque objet) + bonus des panoplies ;
##  - points de panoplie = somme des niveaux des objets portés de la panoplie ; bonus = par point × (points − 1)
##    à partir de 2 points (3 objets niv. 1 = 3 points = 1 objet niv. 3 ; niv. 3 + 2 × niv. 1 = 5 points) ;
##  - on_event(objectif) : les objets portés dont la panoplie a cet objectif progressent (Ronceux vaincus,
##    champignards vaincus, récoltes réussies) et montent de niveau.
## Caractéristiques : flat_dmg (dommages fixes), thorns (renvoi), flat_res (résistance fixe), pct_res (%),
## poison (% des dégâts réinfligés sur equip.poison_time s), hp (vie), loot (% de butin).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Pets = preload("res://scripts/pets.gd")
const MAX_LEVEL := 5
const SLOTS := ["amulet", "ring", "belt", "boots", "cape"]
const SLOT_NAMES := {"amulet": "AMULETTE", "ring": "ANNEAU", "belt": "CEINTURE", "boots": "BOTTES", "cape": "CAPE",
	"weapon1": "ARME 1", "weapon2": "ARME 2"}


static func def(id: String) -> Dictionary:
	return AD.EQUIPMENT.get(id, {})


static func set_def(sid: String) -> Dictionary:
	for s in AD.EQUIP_SETS:
		if s["id"] == sid:
			return s
	return {}


## Nom court d'une panoplie : « Ronce Noire », « Mycélium », « Faon Lunaire ».
static func set_short(sid: String) -> String:
	var n := String(set_def(sid).get("name", sid))
	for pre in ["PANOPLIE DE LA ", "PANOPLIE DU ", "PANOPLIE DES ", "PANOPLIE DE ", "PANOPLIE "]:
		if n.begins_with(pre):
			n = n.substr(pre.length())
			break
	var words: Array[String] = []
	for w in n.to_lower().split(" "):
		words.append(w.substr(0, 1).to_upper() + w.substr(1))
	return " ".join(words)


static func stat_def(key: String) -> Dictionary:
	for s in AD.EQUIP_STATS:
		if s["id"] == key:
			return s
	return {}


static func level(id: String) -> int:
	return int(Settings.equip_prog.get(id, {}).get("lv", 1))


static func progress(id: String) -> int:
	return int(Settings.equip_prog.get(id, {}).get("n", 0))


## Objectif pour passer au niveau suivant (0 : niveau max).
static func next_goal(id: String) -> int:
	var lv := level(id)
	if lv >= MAX_LEVEL:
		return 0
	return int(def(id)["levels"][lv - 1]["next"])


## Valeurs [carac 1, carac 2] d'un objet à un niveau.
static func values(id: String, lv := -1) -> Array:
	var d := def(id)
	if d.is_empty():
		return [0.0, 0.0]
	var l: Dictionary = d["levels"][clampi((level(id) if lv < 0 else lv), 1, MAX_LEVEL) - 1]
	return [float(l["v1"]), float(l["v2"])]


static func equipped(slot: String) -> String:
	return String(Settings.equipped.get(slot, ""))


static func is_equipped(id: String) -> bool:
	return Settings.equipped.values().has(id)


## Niveau du personnage requis pour équiper l'objet (classeur : « Niveau requis »).
static func req(id: String) -> int:
	return int(def(id).get("req", 1))


static func can_equip(id: String) -> bool:
	return Prog.level_info()[0] >= req(id)


## Retire les objets portés dont le niveau requis n'est pas atteint (ancienne sauvegarde). Renvoie leurs noms.
static func enforce_levels() -> Array:
	var off := []
	for slot in Settings.equipped.keys():
		var id: String = Settings.equipped[slot]
		if not def(id).is_empty() and not can_equip(id):
			Settings.equipped.erase(slot)
			off.append(def(id)["name"])
	return off


static func equip(id: String) -> bool:
	var d := def(id)
	if d.is_empty() or not can_equip(id):
		return false
	Settings.equipped[d["slot"]] = id
	if not Settings.equip_prog.has(id):
		Settings.equip_prog[id] = {"lv": 1, "n": 0}
	return true


static func unequip(slot: String) -> void:
	Settings.equipped.erase(slot)


## Points de chaque panoplie portée : set -> somme des niveaux.
static func set_points() -> Dictionary:
	var pts := {}
	for slot in Settings.equipped:
		var id: String = Settings.equipped[slot]
		var d := def(id)
		if d.is_empty():
			continue
		pts[d["set"]] = int(pts.get(d["set"], 0)) + level(id)
	var fp := Pets.set_points("faon")   # compagnon faon lunaire : compte dans la panoplie du faon
	if fp > 0:
		pts["faon"] = int(pts.get("faon", 0)) + fp
	return pts


## Bonus d'une panoplie pour un nombre de points : {carac: valeur}.
static func set_bonus(sid: String, points: int) -> Dictionary:
	var s := set_def(sid)
	if s.is_empty() or points < 2:
		return {}
	var k := points - 1
	var out := {}
	for i in [1, 2]:
		var key: String = s["stat%d" % i]
		var v: float = float(s["per%d" % i]) * k
		v = floor(v) if stat_def(key).get("unit", "") == "pt" else snappedf(v, 0.1)
		if v > 0.0:
			out[key] = v
	return out


## Total d'une caractéristique : objets portés + bonus de panoplie.
static func stat(key: String) -> float:
	var total := 0.0
	for slot in Settings.equipped:
		var id: String = Settings.equipped[slot]
		var d := def(id)
		if d.is_empty():
			continue
		var v := values(id)
		if d["stat1"] == key:
			total += v[0]
		if d["stat2"] == key:
			total += v[1]
	var pts := set_points()
	for sid in pts:
		total += float(set_bonus(sid, pts[sid]).get(key, 0.0))
	total += Pets.equip_stat(key)   # compagnon : Ronceux (dommages fixes, renvoi), lapin-luciole (résistance), hibou-boule (dégâts critiques)
	if key == "pct_res":
		total = minf(total, float(AD.V["equip.pct_res_cap"]))
	if key == "loot":
		total += Pets.loot_bonus()   # compagnon faon lunaire
	return total


## Texte d'une caractéristique : « +3 DOMMAGES FIXES », « +4 % RÉSISTANCE ».
static func fmt(key: String, v: float) -> String:
	var sd := stat_def(key)
	var num := ("%d" % int(v)) if absf(v - round(v)) < 0.05 else String.num(v, 1)
	return "+%s%s %s" % [num, " %" if sd.get("unit", "") == "%" else "", String(sd.get("name", key)).to_lower()]


## Objectif rempli (ex. un Ronceux vaincu) : les objets portés concernés progressent.
static func on_event(goal: String, hud = null) -> void:
	for slot in Settings.equipped:
		var id: String = Settings.equipped[slot]
		var d := def(id)
		var sg: String = set_def(d["set"]).get("goal", "") if not d.is_empty() else ""
		if d.is_empty() or not (sg == goal or (sg == "kill" and goal.begins_with("kill_"))):   # « kill » : tout monstre
			continue
		var pr: Dictionary = Settings.equip_prog.get(id, {"lv": 1, "n": 0})
		if int(pr["lv"]) >= MAX_LEVEL:
			continue
		pr["n"] = int(pr["n"]) + 1
		var need := int(d["levels"][int(pr["lv"]) - 1]["next"])
		if need > 0 and int(pr["n"]) >= need:
			pr["lv"] = int(pr["lv"]) + 1
			pr["n"] = 0
			if hud:
				hud.show_center("%s : NIVEAU %d !" % [d["name"], int(pr["lv"])], "Caractéristiques et bonus de panoplie augmentés", 3.0)
			Sfx.play("coin", -2.0, 1.4)
		Settings.equip_prog[id] = pr


# ------------------------------------------------------------------ exemplaires multiples, recyclage
## Un même équipement peut être fabriqué plusieurs fois ; chaque exemplaire a son niveau :
##  - Settings.equip_prog[id] : l'exemplaire « actif » (celui qu'on porte ou qu'on vient de choisir) ;
##  - Settings.equip_spares[id] : les autres [{lv, n}] ; un exemplaire fabriqué en plus arrive niveau 1.
## Nombre d'exemplaires = quantité dans l'inventaire (Items.count).

## Tous les exemplaires possédés : [actif, autres...] (complétés au niveau 1 / tronqués selon l'inventaire).
static func copies(p, id: String) -> Array:
	var n := int(p.loot.get(id, 0)) if p != null else 0
	var out := []
	if n <= 0:
		return out
	out.append(Settings.equip_prog.get(id, {"lv": 1, "n": 0}))
	var sp: Array = Settings.equip_spares.get(id, [])
	for i in n - 1:
		out.append(sp[i] if i < sp.size() else {"lv": 1, "n": 0})
	return out


static func _store(id: String, cps: Array) -> void:
	if cps.is_empty():
		Settings.equip_prog.erase(id)
		Settings.equip_spares.erase(id)
		return
	Settings.equip_prog[id] = cps[0]
	if cps.size() > 1:
		Settings.equip_spares[id] = cps.slice(1)
	else:
		Settings.equip_spares.erase(id)


## Piles d'exemplaires : les exemplaires au même stade (même niveau, même avancée du défi) s'empilent ; un
## exemplaire plus avancé forme sa propre pile. L'exemplaire porté forme toujours sa pile à lui.
## Renvoie [{lv, n, count, k (premier indice dans copies), worn}], l'exemplaire actif d'abord.
static func groups(p, id: String) -> Array:
	var cps := copies(p, id)
	var out := []
	var worn := is_equipped(id)
	for k in cps.size():
		var lv := int(cps[k].get("lv", 1))
		var n := int(cps[k].get("n", 0))
		var found := false
		if not (k == 0 and worn):
			for g in out:
				if not g["worn"] and int(g["lv"]) == lv and int(g["n"]) == n:
					g["count"] = int(g["count"]) + 1
					found = true
					break
		if not found:
			out.append({"lv": lv, "n": n, "count": 1, "k": k, "worn": k == 0 and worn})
	return out


## Consomme n exemplaires (ingrédient de recette) : les moins avancés d'abord, l'exemplaire porté en dernier.
static func consume(p, id: String, n: int) -> void:
	var cps := copies(p, id)
	for _i in mini(n, cps.size()):
		var best := -1
		for k in cps.size():
			if k == 0 and is_equipped(id) and cps.size() > 1:
				continue
			if best < 0 or _rank_copy(cps[k]) < _rank_copy(cps[best]):
				best = k
		if best == 0 and is_equipped(id):
			unequip(String(def(id)["slot"]))
		cps.remove_at(best)
	_store(id, cps)
	p.loot[id] = cps.size()


static func _rank_copy(c: Dictionary) -> int:
	return int(c.get("lv", 1)) * 100000 + int(c.get("n", 0))


## Choisit l'exemplaire k comme exemplaire actif (porté si l'objet est porté).
static func select_copy(p, id: String, k: int) -> void:
	var cps := copies(p, id)
	if k <= 0 or k >= cps.size():
		return
	var t = cps[0]
	cps[0] = cps[k]
	cps[k] = t
	_store(id, cps)


## Part des ressources rendue en supprimant un exemplaire de ce niveau (classeur : 70 % au niveau 1 → 150 % au niveau 5).
static func recycle_pct(lv: int) -> float:
	var a := float(AD.V["equip.recycle_lv1"])
	var b := float(AD.V["equip.recycle_max"])
	return a + (b - a) * float(clampi(lv, 1, MAX_LEVEL) - 1) / float(MAX_LEVEL - 1)


## Ressources rendues pour un exemplaire de ce niveau : {ressource: quantité}.
static func recycle_gain(id: String, lv: int) -> Dictionary:
	var out := {}
	var pct := recycle_pct(lv) / 100.0
	for r in AD.RECIPES:
		if r["id"] == id:
			for k in r["cost"]:
				var q := int(floor(float(r["cost"][k]) * pct + 0.0001))
				if q > 0:
					out[k] = q
			break
	return out


## Supprime l'exemplaire k (0 : l'actif) et rend ses ressources. Renvoie {ressource: quantité}.
static func recycle(p, id: String, k: int) -> Dictionary:
	var cps := copies(p, id)
	if k < 0 or k >= cps.size():
		return {}
	var gain := recycle_gain(id, int(cps[k].get("lv", 1)))
	cps.remove_at(k)
	if k == 0 and is_equipped(id):
		unequip(String(def(id)["slot"]))   # l'exemplaire porté disparaît
	_store(id, cps)
	p.loot[id] = maxi(0, int(p.loot.get(id, 0)) - 1)
	var Items = load("res://scripts/items.gd")
	for r in gain:
		Items.add(p, r, int(gain[r]))
	return gain

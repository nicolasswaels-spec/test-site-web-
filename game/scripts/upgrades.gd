extends RefCounted
## Arbres d'amélioration (effets). Les VALEURS (coûts, bonus, niveaux) viennent du classeur
## d'équilibrage, via scripts/balance_data.gd (généré par tools/xlsx_to_balance.py) : ne pas les
## écrire ici. Seuls les barbelés et quelques constantes de jeu (angle de l'onde de choc...) restent ici.

const Bal = preload("res://scripts/balance_data.gd")
const D: Dictionary = Bal.DATA
const W: Dictionary = Bal.DATA["weapons"]

const MAX_LEVEL := 8

## Barbelés (pas dans le classeur pour l'instant).
const GEAR_COSTS := [
	{"wood": 300}, {"wood": 600}, {"stone": 100}, {"stone": 250},
	{"wood": 400, "stone": 200}, {"wood": 700, "stone": 400},
	{"wood": 1000, "stone": 600, "coins": 10}, {"wood": 1500, "stone": 900, "coins": 20},
]

## Niveau de « récolte de bois » de la hache qui permet de récolter la pierre.
const STONE_UNLOCK_LEVEL: int = Bal.DATA["axe"]["stone_unlock"]

const ITEMS := {
	"pistol": {"name": "PISTOLET", "branches": [
		["rate", "Cadence de tir"], ["damage", "Dégâts par balle"], ["mag", "Chargeur et rechargement"], ["defense", "Défense (arme en main)"]]},
	"rifle": {"name": "FUSIL D'ASSAUT", "branches": [
		["rate", "Cadence de tir"], ["damage", "Dégâts par balle"], ["mag", "Chargeur et rechargement"], ["defense", "Défense (arme en main)"]]},
	"axe": {"name": "HACHE", "branches": [
		["wood", "Récolte de bois (payée en bois)"], ["stone", "Récolte de pierre (payée en pierre)"]]},
	"cryo": {"name": "CANON CRYO", "branches": [
		["slow", "Ralentissement (à 10 statuts)"], ["damage", "Dégâts"], ["vuln", "Vulnérabilité (à 10 statuts)"], ["duration", "Durée d'un statut de glace"]]},
	"shock": {"name": "ONDE DE CHOC", "branches": [
		["damage", "Dégâts"], ["cooldown", "Rechargement"], ["range", "Portée"]]},
	"sniper": {"name": "FUSIL DE PRÉCISION", "branches": [
		["cooldown", "Réarmement"], ["damage", "Dégâts de base"], ["headshot", "Multiplicateur tir à la tête"], ["defense", "Défense (arme en main)"]]},
	"zeus": {"name": "ÉCLAIR DE ZEUS", "branches": [
		["targets", "Nombre de cibles"], ["damage", "Dégâts par cible"], ["boost", "Toucher divin (bonus de dégâts)"], ["duration", "Durée du toucher divin"]]},
	"wire": {"name": "BARBELÉS", "branches": [
		["slow", "Ralentissement"], ["damage", "Dégâts"]]},
}


static func new_state() -> Dictionary:
	var st := {}
	for item in ITEMS:
		st[item] = {}
		for b in ITEMS[item]["branches"]:
			st[item][b[0]] = 0
	return st


## Ligne de données d'une branche d'arme à un niveau : {v1, v2, cost}.
static func row(item: String, branch: String, lvl: int) -> Dictionary:
	var bi := -1
	var brs: Array = ITEMS[item]["branches"]
	for i in brs.size():
		if brs[i][0] == branch:
			bi = i
	var levels: Array = W[item]["branches"][bi]["levels"]
	return levels[clampi(lvl, 0, levels.size() - 1)]


static func v1(item: String, branch: String, lvl: int) -> float:
	return row(item, branch, lvl)["v1"]


## Caractéristiques de base d'une arme (dégâts, intervalle, chargeur, rechargement, cibles, tête).
static func base(item: String) -> Dictionary:
	return W[item]


# ------------------------------------------------------------------ création d'arme (menu de la sphère, dès la 2e sphère)
const CRAFTS := [
	{"id": "cryo", "name": "CANON CRYOGÉNIQUE", "icon": "w_cryo", "cost": Bal.DATA["weapons"]["cryo"]["craft"],
		"desc": "Rayon de glace continu : ralentit et rend vulnérable."},
	{"id": "shock", "name": "ONDE DE CHOC", "icon": "w_shock", "cost": Bal.DATA["weapons"]["shock"]["craft"],
		"desc": "1 os par tir : cône large devant toi, dégâts à tous les squelettes touchés."},
	{"id": "zeus", "name": "ÉCLAIR DE ZEUS", "icon": "w_zeus", "cost": Bal.DATA["weapons"]["zeus"]["craft"],
		"desc": "1 nuage magique par tir : la foudre frappe plusieurs ennemis au hasard sur la carte.", "sky_only": true},
	{"id": "sniper", "name": "FUSIL DE PRÉCISION", "icon": "w_sniper", "cost": Bal.DATA["weapons"]["sniper"]["craft"],
		"desc": "Lunette, coup par coup, 1 os par balle ; gros dégâts à la tête."},
]


# ------------------------------------------------------------------ onde de choc
const SHOCK_HALF_ANGLE := 60.0    # cône de 120°


static func shock_damage(lvl: int) -> float:
	return v1("shock", "damage", lvl)


static func shock_cooldown(lvl: int) -> float:
	return v1("shock", "cooldown", lvl)


static func shock_range(lvl: int) -> float:
	return v1("shock", "range", lvl)


## Nombre de niveaux d'une branche.
static func max_level(item: String, branch: String) -> int:
	if item == "axe":
		return (D["axe"][branch] as Array).size() - 1
	if item == "wire":
		return MAX_LEVEL
	var bi := -1
	var brs: Array = ITEMS[item]["branches"]
	for i in brs.size():
		if brs[i][0] == branch:
			bi = i
	return (W[item]["branches"][bi]["levels"] as Array).size() - 1


# ------------------------------------------------------------------ fusil de précision
static func sniper_cooldown(lvl: int) -> float:
	return v1("sniper", "cooldown", lvl)


static func sniper_damage(lvl: int) -> float:
	return v1("sniper", "damage", lvl)


static func sniper_headshot(lvl: int) -> float:
	return v1("sniper", "headshot", lvl)


# ------------------------------------------------------------------ éclair de Zeus
const ZEUS_COOLDOWN := 0.3   # l'arme est limitée par les nuages magiques, pas par la cadence


static func zeus_targets(lvl: int) -> int:
	return int(v1("zeus", "targets", lvl))


static func zeus_damage(lvl: int) -> float:
	return v1("zeus", "damage", lvl)


static func zeus_boost(lvl: int) -> float:
	return v1("zeus", "boost", lvl)


static func zeus_duration(lvl: int) -> float:
	return v1("zeus", "duration", lvl)


# ------------------------------------------------------------------ variantes de Dieu
## Quand TOUTES les branches d'une arme sont au maximum, on peut débloquer sa variante de Dieu
## (pas pour l'éclair de Zeus, la hache ni les barbelés) : cadence ×2, dégâts ×2, chargeur ×2,
## rechargement 2× plus rapide (la défense ne change pas).
const GOD_ITEMS := ["pistol", "rifle", "cryo", "shock", "sniper"]
const GOD_COST := {"magic_wood": 5, "magic_stone": 5, "magic_cloud": 5}
## Avec la compétence MAÎTRE D'ARME ++ (A13).
const GOD_COST_MASTER := {"magic_wood": 3, "magic_stone": 3, "magic_cloud": 3}
const GOD_NAMES := {"pistol": "PISTOLET DE DIEU", "rifle": "FUSIL DE DIEU", "cryo": "CANON CRYO DE DIEU",
	"shock": "ONDE DE CHOC DE DIEU", "sniper": "FUSIL DE PRÉCISION DE DIEU"}
const GOD_MULT := 2.0


## Toutes les branches de l'arme sont-elles au maximum ?
static func all_maxed(state: Dictionary, item: String) -> bool:
	for b in ITEMS[item]["branches"]:
		if state[item][b[0]] < max_level(item, b[0]):
			return false
	return true


## Coût pour passer au niveau « level » (1..max).
static func cost(item: String, branch: String, level: int) -> Dictionary:
	if item == "axe":
		return {branch: int(D["axe"][branch][level]["cost"])}   # "wood" ou "stone"
	if item == "wire":
		return GEAR_COSTS[level - 1].duplicate()
	return (row(item, branch, level)["cost"] as Dictionary).duplicate()


static func cost_text(c: Dictionary) -> String:
	var parts: Array[String] = []
	var names := [["wood", "bois"], ["stone", "pierre"], ["coins", "pièces"], ["bone", "os"], ["magic_wood", "bois magique"],
		["magic_stone", "pierre magique"], ["magic_cloud", "nuage magique"], ["arrow_bone", "os en flèche"], ["big_bone", "os imposant"]]
	for n in names:
		if c.has(n[0]) and c[n[0]] > 0:
			parts.append("%d %s" % [c[n[0]], n[1]])
	return " + ".join(parts)


# ------------------------------------------------------------------ effets (pistolet, fusil, précision)

## Multiplicateur du temps entre deux tirs (cadence).
static func fire_interval_mult(lvl: int, item := "pistol") -> float:
	return 1.0 / (1.0 + v1(item, "rate", lvl))


static func damage_mult(lvl: int, item := "pistol") -> float:
	return 1.0 + v1(item, "damage", lvl)


## Chargeur (nombre de balles) au niveau donné.
static func mag_size(item: String, lvl: int) -> int:
	return int(v1(item, "mag", lvl))


static func reload_mult(lvl: int, item := "pistol") -> float:
	return 1.0 - row(item, "mag", lvl)["v2"]


static func defense(lvl: int, item := "pistol") -> float:
	if item == "" or not ITEMS.has(item) or not W.has(item):
		return 0.0
	for b in ITEMS[item]["branches"]:
		if b[0] == "defense":
			return v1(item, "defense", lvl)
	return 0.0


# ------------------------------------------------------------------ hache
static func harvest_mult(lvl: int, branch := "wood") -> float:
	var a: Array = D["axe"][branch]
	return a[clampi(lvl, 0, a.size() - 1)]["mult"]


## Bonus d'une cible de récolte (0 = pas de cibles) : sur le coup qui la touche, et par cible
## touchée sur le gain final.
static func target_bonus(lvl: int, branch := "wood") -> float:
	var a: Array = D["axe"][branch]
	return a[clampi(lvl, 0, a.size() - 1)]["target"]


# ------------------------------------------------------------------ barbelés
static func wire_slow(lvl: int) -> float:
	return maxf(0.80 - 0.025 * lvl, 0.60)   # vitesse restante des squelettes : 80 % → 60 %


static func wire_dps(lvl: int) -> float:
	return 6.0 * (1.0 + 0.3 * lvl)


# ------------------------------------------------------------------ canon cryo
## Statut de glace de 0 à 10, gagné en touchant la cible. Les effets ci-dessous sont les valeurs à 10 statuts.
const CRYO_STACKS_PER_TICK := 1.05


static func cryo_base_dps() -> float:
	return W["cryo"]["damage"] / W["cryo"]["interval"]


static func cryo_max_slow(lvl: int) -> float:
	return v1("cryo", "slow", lvl)


static func cryo_damage_mult(lvl: int) -> float:
	return v1("cryo", "damage", lvl)


static func cryo_max_vuln(lvl: int) -> float:
	return v1("cryo", "vuln", lvl)


static func cryo_stack_time(lvl: int) -> float:
	return v1("cryo", "duration", lvl)


## Texte de l'effet d'une branche à un niveau donné (pour l'interface).
static func effect_text(item: String, branch: String, lvl: int, _base_mag := 12) -> String:
	if item == "axe":
		var t := "×%s" % _num(harvest_mult(lvl, branch))
		var tb := target_bonus(lvl, branch)
		t += (" · cibles +%d %%" % int(round(tb * 100.0))) if tb > 0.0 else " · pas de cibles"
		if branch == "wood" and lvl == STONE_UNLOCK_LEVEL:
			t += " · DÉBLOQUE LA PIERRE"
		return t
	if item == "wire":
		match branch:
			"damage": return "%.0f PV/s" % wire_dps(lvl)
			"slow": return "vitesse réduite à %d %%" % int(round(wire_slow(lvl) * 100.0))
	var r := row(item, branch, lvl)
	var bi := -1
	var brs: Array = ITEMS[item]["branches"]
	for i in brs.size():
		if brs[i][0] == branch:
			bi = i
	var typ: String = W[item]["branches"][bi]["type"]
	var a: float = r["v1"]
	match typ:
		"cadence_%": return "+%s %% de cadence" % _num(a * 100.0)
		"degats_%": return "+%s %% de dégâts" % _num(a * 100.0)
		"defense_%": return ("-%s %% de dégâts subis" % _num(a * 100.0)) if a > 0.0 else "aucune défense"
		"chargeur":
			var cut: float = r["v2"]
			return "%d balles%s" % [int(a), (" · rechargement -%s %%" % _num(cut * 100.0)) if cut > 0.0 else ""]
		"degats_x": return "%s dégâts / s" % _num(cryo_base_dps() * a)
		"degats_abs": return "%s dégâts" % _num(a)
		"delai_s": return "%s s entre deux tirs" % _num(a)
		"tete_x": return "tête ×%s" % _num(a)
		"ralent_%": return "ralentissement max %s %%" % _num(a * 100.0)
		"vuln_%": return "vulnérabilité max +%s %%" % _num(a * 100.0)
		"boost_%": return "+%s %% de dégâts" % _num(a * 100.0)
		"duree_s": return "%s s" % _num(a)
		"portee_m": return "portée %s m" % _num(a)
		"cibles": return "%d cibles" % int(a)
	return _num(a)


## Nombre lisible : sans décimale inutile.
static func _num(x: float) -> String:
	if is_equal_approx(x, round(x)):
		return str(int(round(x)))
	return str(snappedf(x, 0.01)).replace(".", ",")

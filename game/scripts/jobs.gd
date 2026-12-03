extends RefCounted
## Métiers de l'aventure (onglet MÉTIERS de l'inventaire). Réglages : classeur, onglet « Métiers ».
## Chaque métier a un niveau (1 à jobs.<id>.max) et de l'expérience (Settings.jobs : id -> {lv, xp}) :
## passer du niveau L à L+1 demande jobs.xp_first + jobs.xp_step × (L − 1) points.
##  - RÉCOLTE (harvest) : +jobs.harvest.xp par récolte, +jobs.harvest.pet_xp par caresse d'animal. Chaque
##    ressource récoltable se débloque à un niveau (AD.JOB_HARVEST) ; à partir de ce niveau, chaque niveau
##    gagné ajoute jobs.harvest.bonus à son taux d'obtention (110 % = 1 sûre + 10 % d'une 2e), jusqu'au
##    déblocage de la suivante. Caresses : tranches de niveaux par animal (AD.JOB_PET), chaque niveau gagné
##    dans la tranche ajoute jobs.harvest.pet_bonus à ce qu'il donne.
##  - AMI DES ANIMAUX (pet) : élevage. +jobs.pet.xp_capture par capture au filet, +jobs.pet.xp_produce par
##    ressource produite à l'enclos (pets.gd) ; chaque niveau gagné : +jobs.pet.pen_bonus de production.
##  - BRICOLEUR (craft) : +XP par objet fabriqué à la table de création (filets, équipements, clé) ; les
##    recettes demandent un niveau (équipements : leur niveau requis ; clé de ronce : 5).
##  - HERBORISTE (herb) : +XP par potion fabriquée (recettes « herboriste », colonne XP). Tous les
##    jobs.herb.every niveaux (5, 10, 15... au-delà du niveau requis de la recette) : coût × (1 − jobs.herb.cut), arrondi
##    à l'inférieur, jamais sous 1. Certaines recettes demandent un niveau (grande potion : 20).

const AD = preload("res://scripts/adventure_data.gd")
const JOBS := [
	{"id": "harvest", "name": "RÉCOLTE", "icon": "res://assets/ui/job_harvest.png",
		"desc": "Prélever, cueillir, extraire : chaque récolte fait progresser le métier."},
	{"id": "pet", "name": "AMI DES ANIMAUX", "icon": "res://assets/ui/job_pet.png",
		"desc": "Élevage : capturer des animaux au filet et les faire produire à l'enclos ; ils produisent davantage."},
	{"id": "herb", "name": "HERBORISTE", "icon": "res://assets/ui/job_herb.png",
		"desc": "Fabriquer des potions à la table de création : elles coûtent moins cher, et de nouvelles recettes s'ouvrent."},
	{"id": "craft", "name": "BRICOLEUR", "icon": "res://assets/ui/job_craft.png",
		"desc": "Fabriquer filets, équipements et clés à la table de création : chaque niveau ouvre de nouvelles recettes."},
]


static func jdef(id: String) -> Dictionary:
	for j in JOBS:
		if j["id"] == id:
			return j
	return {}


static func level(id: String) -> int:
	return int(Settings.jobs.get(id, {}).get("lv", 1))


static func xp(id: String) -> int:
	return int(Settings.jobs.get(id, {}).get("xp", 0))


static func max_level(id: String) -> int:
	return int(AD.V.get("jobs.%s.max" % id, 20))


## Points pour passer du niveau lv au suivant.
static func need(lv: int) -> int:
	return maxi(1, int(round(float(AD.V["jobs.xp_first"]) + float(AD.V["jobs.xp_step"]) * (lv - 1))))


## Ajoute de l'expérience ; annonce les niveaux gagnés (et ce qu'ils débloquent). Renvoie les niveaux gagnés.
static func add_xp(id: String, n: int, hud = null) -> int:
	if n <= 0:
		return 0
	var lv := level(id)
	var x := xp(id) + n
	var gained := 0
	while lv < max_level(id) and x >= need(lv):
		x -= need(lv)
		lv += 1
		gained += 1
	if lv >= max_level(id):
		x = 0
	Settings.jobs[id] = {"lv": lv, "xp": x}
	if gained > 0 and hud:
		var extra := unlock_text(id, lv)
		hud.flash_message("%s : NIVEAU %d !%s" % [jdef(id)["name"], lv, ("  " + extra) if extra != "" else ""])
		Sfx.play("coin", -2.0, 1.3)
	return gained


## Ce que débloque exactement le niveau lv (pour l'annonce), "" sinon.
static func unlock_text(id: String, lv: int) -> String:
	var out: Array[String] = []
	if id == "harvest":
		for e in AD.JOB_HARVEST:
			if int(e["lv"]) == lv and lv > 1:
				out.append("Nouvelle récolte : %s" % _item_name(e["item"]).to_lower())
		for e in AD.JOB_PET:
			if int(e["from"]) == lv and lv > 1:
				out.append("Les %s te donnent davantage" % String(e["name"]).to_lower())
	elif id == "pet":
		out.append("Enclos : +%d %% de production" % int(round(pen_bonus() * 100)))
	else:
		for r in AD.RECIPES:
			if r.get("job", "") != id:
				continue
			if int(r.get("job_lv", 1)) == lv and lv > 1:
				out.append("Nouvelle recette : %s" % _item_name(r["id"]).to_lower())
			elif id == "herb" and lv > int(r.get("job_lv", 1)) and lv % int(AD.V["jobs.herb.every"]) == 0:
				out.append("%s moins chère" % _item_name(r["id"]).to_lower())
	return " · ".join(out)


static func _item_name(id: String) -> String:
	return String(AD.ITEMS.get(id, {}).get("name", id))


# ---------------------------------------------------------------- récolte

## Niveau de récolte qui débloque une ressource (1 si elle n'est pas dans le tableau).
static func harvest_unlock(item: String) -> int:
	for e in AD.JOB_HARVEST:
		if e["item"] == item:
			return int(e["lv"])
	return 1


static func can_harvest(item: String) -> bool:
	return level("harvest") >= harvest_unlock(item)


## Niveau où s'arrête la progression d'une ressource : déblocage de la suivante (ou niveau maximum).
static func _harvest_end(item: String) -> int:
	var start := harvest_unlock(item)
	var nxt := max_level("harvest")
	for e in AD.JOB_HARVEST:
		if int(e["lv"]) > start:
			nxt = mini(nxt, int(e["lv"]))
	return nxt


## Bonus de taux d'obtention (0.3 = +30 points de %).
static func harvest_bonus(item: String) -> float:
	var start := harvest_unlock(item)
	var gained := clampi(level("harvest"), start, _harvest_end(item)) - start
	return float(AD.V["jobs.harvest.bonus"]) * maxi(0, gained)


## Une récolte faite : expérience.
static func on_harvest(hud = null) -> void:
	add_xp("harvest", int(AD.V["jobs.harvest.xp"]), hud)


# ---------------------------------------------------------------- ami des animaux

static func _pet_band(animal: String) -> Dictionary:
	for e in AD.JOB_PET:
		if e["id"] == animal:
			return e
	return {}


## Bonus de quantité pour un animal caressé (0.5 = +50 %) : tranches de niveaux de RÉCOLTE.
static func pet_bonus(animal: String) -> float:
	var b := _pet_band(animal)
	if b.is_empty():
		return 0.0
	var gained := clampi(level("harvest"), int(b["from"]), int(b["to"])) - int(b["from"])
	return float(AD.V["jobs.harvest.pet_bonus"]) * maxi(0, gained)


## Une caresse terminée : expérience de RÉCOLTE.
static func on_pet(hud = null) -> void:
	add_xp("harvest", int(AD.V["jobs.harvest.pet_xp"]), hud)


## Élevage : bonus de production de l'enclos (0.2 = +20 %).
static func pen_bonus() -> float:
	return float(AD.V["jobs.pet.pen_bonus"]) * (level("pet") - 1)


static func on_capture(hud = null) -> void:
	add_xp("pet", int(AD.V["jobs.pet.xp_capture"]), hud)


static func on_produce(n: int, hud = null) -> void:
	add_xp("pet", int(AD.V["jobs.pet.xp_produce"]) * n, hud)


## Quantité n augmentée de bonus : la partie entière est sûre, le reste est une chance d'une de plus.
static func scale_qty(n: int, bonus: float) -> int:
	var x := float(n) * (1.0 + maxf(0.0, bonus))
	var k := int(floor(x))
	if randf() < x - k:
		k += 1
	return k


# ---------------------------------------------------------------- herboriste

## Paliers de réduction atteints pour une recette d'herboriste.
static func herb_tiers(recipe: Dictionary) -> int:
	if recipe.get("job", "") != "herb":
		return 0
	var every := maxi(1, int(AD.V["jobs.herb.every"]))
	return maxi(0, level("herb") / every - int(recipe.get("job_lv", 1)) / every)   # paliers aux multiples de every


## Coût réel d'une recette (réduit par l'herboriste).
static func cost(recipe: Dictionary, tiers := -1) -> Dictionary:
	var t := herb_tiers(recipe) if tiers < 0 else tiers
	if t <= 0:
		return recipe["cost"]
	var m := maxf(0.0, 1.0 - float(AD.V["jobs.herb.cut"]) * t)
	var out := {}
	for k in recipe["cost"]:
		out[k] = maxi(1, int(floor(int(recipe["cost"][k]) * m + 0.0001)))
	return out


## Raison pour laquelle la recette est fermée ("" : ouverte).
static func recipe_lock(recipe: Dictionary) -> String:
	if recipe.has("job") and level(recipe["job"]) < int(recipe.get("job_lv", 1)):
		return "%s NIVEAU %d REQUIS" % [jdef(recipe["job"]).get("name", ""), int(recipe["job_lv"])]
	return ""


## n fabrications faites : expérience du métier de la recette.
static func on_craft(recipe: Dictionary, n: int, hud = null) -> void:
	if recipe.has("job"):
		add_xp(recipe["job"], int(recipe.get("job_xp", 1)) * n, hud)

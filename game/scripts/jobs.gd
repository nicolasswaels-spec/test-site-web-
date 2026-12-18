extends RefCounted
## Métiers de l'aventure (onglet MÉTIERS de l'inventaire). Réglages : classeur, onglet « Métiers ».
## Chaque métier a un niveau (1 à jobs.<id>.max) et de l'expérience (Settings.jobs : id -> {lv, xp}) :
## passer du niveau L à L+1 demande AD.JOB_XP_LEVELS[L − 1] points (classeur : N−1 + jobs.xp_mult × N²).
##  - RÉCOLTE (harvest) : XP par récolte / caresse selon la ressource (AD.JOB_HARVEST xp, AD.JOB_PET xp ; rare : ×
##    jobs.harvest.rare_xp_mult) ; ressource rare « ascendante » à chaque récolte (rare_chance × (1 + bonus)). Chaque
##    ressource récoltable se débloque à un niveau (AD.JOB_HARVEST) ; à partir de ce niveau, chaque niveau
##    gagné ajoute jobs.harvest.bonus à son taux d'obtention (110 % = 1 sûre + 10 % d'une 2e), sans plafond.
##    Caresses : niveau de départ par animal (AD.JOB_PET), chaque niveau au-delà ajoute jobs.harvest.pet_bonus
##    à ce qu'il donne, sans plafond.
##  - AMI DES ANIMAUX (pet) : élevage. XP par capture au filet et par ressource produite à l'enclos selon le palier
##    de l'espèce (AD.PETS xp_cap / xp_res ; rare : jobs.pet.xp_rare). Toute espèce se capture ; l'enclos ne
##    l'accepte qu'à partir de son niveau (AD.PETS pen_lv). Comme la récolte : chaque niveau au-delà ajoute
##    le « % drop en plus par niveau » de l'espèce (AD.PETS pen_bonus) à son taux de production, sans plafond.
##  - BRICOLEUR (craft) : +XP par objet fabriqué à la table de création (filets, équipements, clé) ; les
##    recettes demandent un niveau (équipements : leur niveau requis ; clé de ronce : 5).
##  - HERBORISTE (herb) : +XP par potion fabriquée (recettes « herboriste », colonne XP). Tous les
##    jobs.herb.every niveaux (5, 10, 15... au-delà du niveau requis de la recette) : coût × (1 − jobs.herb.cut), arrondi
##    à l'inférieur, jamais sous 1. Certaines recettes demandent un niveau (grande potion : 20).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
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


## Points pour passer du niveau lv au suivant : tableau du classeur (niveau N : N−1 + jobs.xp_mult × N²).
static func need(lv: int) -> int:
	var t: Array = AD.JOB_XP_LEVELS
	return maxi(1, int(t[clampi(lv - 1, 0, t.size() - 1)]))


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
		for sp in AD.PETS:
			if int(AD.PETS[sp].get("pen_lv", 1)) == lv and lv > 1:
				out.append("Enclos : %s accepté" % String(AD.PETS[sp]["name"]).to_lower())
		out.append("Production de l'enclos en hausse")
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


## Bonus de taux d'obtention (0.3 = +30 points de %) : sans plafond, chaque niveau au-delà du déblocage ajoute
## jobs.harvest.bonus (écorce lunaire, 12 % : 100 % au niveau 1, ~448 % au niveau 30 = 4 à 5 écorces par récolte).
static func harvest_bonus(item: String) -> float:
	var gained := level("harvest") - harvest_unlock(item)
	return float(AD.V["jobs.harvest.bonus"]) * maxi(0, gained)


static func _harvest_entry(item: String) -> Dictionary:
	for e in AD.JOB_HARVEST:
		if e["item"] == item:
			return e
	return {}


## Ressource rare (« ascendante ») d'une récolte, "" s'il n'y en a pas.
static func harvest_rare(item: String) -> String:
	return String(_harvest_entry(item).get("rare", ""))


## Tirage de la ressource rare : chance de base × (1 + bonus du métier) × CHANCE (5 % → 10 % avec +100 %).
static func roll_harvest_rare(item: String) -> int:
	var e := _harvest_entry(item)
	if not e.has("rare"):
		return 0
	return Prog.roll_drops(Prog.drop_rate(float(e["rare_chance"]) * (1.0 + harvest_bonus(item))))


## Expérience selon les quantités obtenues : XP de la ressource × nombre obtenu, + XP × jobs.harvest.rare_xp_mult par
## ressource rare obtenue. Ex. écorce lunaire (1 XP) : 3 écorces = 3 XP ; 1 écorce + 1 ascendante = 1 + 10 = 11 XP.
static func gain_xp(x: int, got: int, rare_got: int) -> int:
	return x * maxi(0, got) + x * int(AD.V["jobs.harvest.rare_xp_mult"]) * maxi(0, rare_got)


## Une récolte faite : expérience selon les quantités obtenues (gain_xp).
static func on_harvest(item: String, got: int, rare_got: int, hud = null) -> void:
	var xp := gain_xp(int(_harvest_entry(item).get("xp", 1)), got, rare_got)
	if xp > 0:
		add_xp("harvest", xp, hud)


# ---------------------------------------------------------------- ami des animaux

static func _pet_band(animal: String) -> Dictionary:
	for e in AD.JOB_PET:
		if e["id"] == animal:
			return e
	return {}


## Bonus de caresse (0.06 = +6 points de %) : à partir du niveau de RÉCOLTE de l'animal, sans plafond.
static func pet_bonus(animal: String) -> float:
	var b := _pet_band(animal)
	if b.is_empty():
		return 0.0
	var gained := level("harvest") - int(b["from"])   # sans plafond
	return float(AD.V["jobs.harvest.pet_bonus"]) * maxi(0, gained)


## Niveau de RÉCOLTE à partir duquel on peut caresser cet animal (colonne « dès » du tableau des caresses).
static func pet_unlock(animal: String) -> int:
	return int(_pet_band(animal).get("from", 1))


static func can_pet(animal: String) -> bool:
	return level("harvest") >= pet_unlock(animal)


## Taux réels d'une caresse, calculés EXACTEMENT comme une récolte (harvest_node.gd) pour que l'affichage soit le même :
##  - ressource 1 : chance + bonus du métier (points de %, comme l'écorce lunaire : 100 % au départ, +6 % par niveau) ;
##  - ressource 2 (rare) : chance × (1 + bonus du métier), comme la ressource rare d'une récolte ;
##  tout × CHANCE (Prog.drop_rate). Au-delà de 100 % : une sûre + la chance d'une de plus.
static func pet_rate1(animal: String, k := 1.0) -> float:
	var d: Dictionary = AD.PET_HARVEST.get(animal, {})
	return Prog.drop_rate((float(d.get("chance1", 0.0)) + pet_bonus(animal)) * k) if not d.is_empty() else 0.0


static func pet_rate2(animal: String, k := 1.0) -> float:
	var d: Dictionary = AD.PET_HARVEST.get(animal, {})
	if d.is_empty() or String(d.get("item2", "")) == "":
		return 0.0
	return Prog.drop_rate(float(d["chance2"]) * (1.0 + pet_bonus(animal)) * k)


## Une caresse terminée : expérience de RÉCOLTE selon les quantités obtenues (gain_xp, XP de l'animal au classeur).
static func on_pet(animal: String, got: int, rare_got: int, hud = null) -> void:
	var xp := gain_xp(int(_pet_band(animal).get("xp", 1)), got, rare_got)
	if xp > 0:
		add_xp("harvest", xp, hud)


## Récompense d'une caresse (onglet Créatures pacifiques, tableau pet_harvest) : ressource 1 et ressource 2, chacune
## pet_rate1 / pet_rate2 (mêmes règles qu'une récolte ; 110 % = 1 sûre + 10 % d'une 2e). Ajoute au joueur, annonce,
## donne l'expérience. Renvoie [obtenues 1, obtenues 2].
static func pet_reward(animal: String, by, k := 1.0) -> Array:
	var d: Dictionary = AD.PET_HARVEST.get(animal, {})
	if d.is_empty() or by == null or not by.has_method("add_resource"):
		return [0, 0]
	var n1: int = Prog.roll_drops(pet_rate1(animal, k))
	var n2: int = Prog.roll_drops(pet_rate2(animal, k)) if String(d.get("item2", "")) != "" else 0
	var g1: int = by.add_resource(d["item1"], n1) if n1 > 0 else 0
	var g2: int = by.add_resource(d["item2"], n2) if n2 > 0 else 0
	var hud = by.get("hud")
	if hud:
		if g1 > 0:
			hud.loot_toast(d["item1"], g1, "CARESSE")
		if g2 > 0:
			hud.loot_toast(d["item2"], g2, "CARESSE · RARE")
	on_pet(animal, n1, n2, hud)
	return [g1, g2]


## Niveau AMI DES ANIMAUX requis pour mettre une espèce dans l'enclos (la capture, elle, est toujours possible).
static func pen_unlock(sp: String) -> int:
	return int(AD.PETS.get(sp, {}).get("pen_lv", 1))


static func can_pen(sp: String) -> bool:
	return level("pet") >= pen_unlock(sp)


## Élevage : bonus de taux de production d'une espèce (0.2 = +20 points de %), comme la récolte : chaque niveau
## au-delà du niveau requis pour l'enclos ajoute le « % drop en plus par niveau » de l'espèce (classeur, onglet Animaux,
## colonne H), sans plafond : 100 % au niveau d'obtention, puis +bonus par niveau. Sans espèce : chat mousse.
static func pen_bonus(sp := "moss") -> float:
	return float(AD.PETS.get(sp, {}).get("pen_bonus", 0.0)) * maxi(0, level("pet") - pen_unlock(sp))


## Une capture : expérience selon le palier de l'espèce (AD.PETS xp_cap).
static func on_capture(hud = null, sp := "moss") -> void:
	add_xp("pet", int(AD.PETS.get(sp, {}).get("xp_cap", 5)), hud)


## Production de l'enclos : n points d'expérience (déjà calculés selon les espèces, pets.gd).
static func on_produce(n: int, hud = null) -> void:
	add_xp("pet", n, hud)


## Quantité n augmentée de bonus : la partie entière est sûre, le reste est une chance d'une de plus.
static func scale_qty(n: float, bonus: float) -> int:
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

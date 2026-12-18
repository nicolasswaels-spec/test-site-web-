extends RefCounted
## Marchand (étal près de la sphère, merchant_menu.gd) et GLANDORS (monnaie, objet « glandor », player.glandors).
## Réglages : classeur, onglet « Marchand ».
##  - VENDRE : tout ce que le joueur possède, sauf les objets de quête et les glandors : ressources (valeur du tableau
##    AD.SHOP), équipements (shop.equip_base + shop.equip_lv × niveau requis ; seulement les exemplaires non portés),
##    objets fabriqués (somme des valeurs des ingrédients × shop.craft_ratio ÷ quantité produite), autres :
##    shop.default.
##  - ACHETER : seulement les ressources du tableau AD.SHOP, au prix valeur × shop.buy_mult, à partir du niveau
##    de personnage indiqué (feuille de chat mousse niveau 1, ronce 2, cœur de ronce 3...).

const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")
const Prog = preload("res://scripts/progression.gd")

const MONEY := "glandor"


static func coins(p) -> int:
	return Items.count(p, MONEY)


## Valeur de vente d'un objet (glandors, au moins 1).
static func value(id: String, depth := 0) -> int:
	if AD.SHOP.has(id):
		return int(AD.SHOP[id]["value"])
	var it: Dictionary = Items.LIST.get(id, {})
	if it.get("equip", false):
		var req := int(load("res://scripts/equipment.gd").req(id))
		return int(AD.V["shop.equip_base"]) + int(AD.V["shop.equip_lv"]) * req
	if depth < 3:
		for r in AD.RECIPES:
			if r["id"] == id:
				var tot := 0.0
				for k in r["cost"]:
					tot += float(value(k, depth + 1)) * int(r["cost"][k])
				return maxi(1, int(round(tot * float(AD.V["shop.craft_ratio"]) / maxi(1, int(r.get("qty", 1))))))
	return int(AD.V["shop.default"])


## Se vend-il ? (ni monnaie, ni objet de quête)
static func sellable(id: String) -> bool:
	var it: Dictionary = Items.LIST.get(id, {})
	if it.is_empty() or it.get("money", false) or it.get("quest", false):
		return false
	return not id.begins_with("silver_recipe")


## Exemplaires qu'on peut vendre (un équipement porté ne compte pas).
static func sell_count(p, id: String) -> int:
	return Items.spare(p, id) if sellable(id) else 0


static func buy_price(id: String) -> int:
	return int(ceil(float(value(id)) * float(AD.V["shop.buy_mult"])))


static func buy_level(id: String) -> int:
	return int(AD.SHOP.get(id, {}).get("lv", 999))


static func can_buy_level(id: String) -> bool:
	return AD.SHOP.has(id) and Prog.level() >= buy_level(id)


## Objets à vendre (ceux qu'on possède), triés par nom.
static func sell_list(p) -> Array:
	var out: Array = []
	for id in Items.LIST:
		if sell_count(p, id) > 0:
			out.append(id)
	out.sort_custom(func(a, b): return String(Items.LIST[a]["name"]) < String(Items.LIST[b]["name"]))
	return out


## Ressources du marchand, dans l'ordre de déblocage.
static func buy_list() -> Array:
	return AD.SHOP.keys()


## Vend n exemplaires. Renvoie les glandors gagnés (0 si impossible).
static func sell(p, id: String, n: int) -> int:
	n = mini(n, sell_count(p, id))
	if n <= 0:
		return 0
	var gain := value(id) * n
	Items.add(p, id, -n)
	Items.add(p, MONEY, gain)
	Settings.counters["sold"] = int(Settings.counters.get("sold", 0)) + n   # quête principale (le marchand)
	return gain


## Achète n exemplaires. Renvoie le prix payé (0 si impossible : niveau, glandors).
static func buy(p, id: String, n: int) -> int:
	if n <= 0 or not can_buy_level(id):
		return 0
	var cost := buy_price(id) * n
	if coins(p) < cost:
		return 0
	Items.add(p, MONEY, -cost)
	Items.add(p, id, n)
	Settings.counters["bought"] = int(Settings.counters.get("bought", 0)) + n
	return cost

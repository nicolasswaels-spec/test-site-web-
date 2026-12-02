extends RefCounted
## Objets du monde ouvert : catalogue commun à l'inventaire, à la création (sphère) et au menu de test.
## « prop » : variable du joueur qui en compte le nombre (voir player.gd RES_PROPS).

const AD = preload("res://scripts/adventure_data.gd")   # noms, descriptions, recettes : onglet « Créations & ressources »
const LIST := {
	"moss_leaf": {"prop": "moss_leaves", "name": AD.ITEMS["moss_leaf"]["name"], "icon": "res://assets/ui/moss_leaf.png",
		"desc": AD.ITEMS["moss_leaf"]["desc"], "how": AD.ITEMS["moss_leaf"]["how"], "use": false},
	"bark": {"prop": "bark_pieces", "name": AD.ITEMS["bark"]["name"], "icon": "res://assets/ui/bark.png",
		"desc": AD.ITEMS["bark"]["desc"], "how": AD.ITEMS["bark"]["how"], "use": false},
	"ore": {"prop": "ore_pieces", "name": AD.ITEMS["ore"]["name"], "icon": "res://assets/ui/ore.png",
		"desc": AD.ITEMS["ore"]["desc"], "how": AD.ITEMS["ore"]["how"], "use": false},
	"flower": {"prop": "dawn_flowers", "name": AD.ITEMS["flower"]["name"], "icon": "res://assets/ui/flower.png",
		"desc": AD.ITEMS["flower"]["desc"], "how": AD.ITEMS["flower"]["how"], "use": false},
	"wood_bullet": {"prop": "wood_bullets", "name": AD.ITEMS["wood_bullet"]["name"], "icon": "res://assets/ui/ammo_wood.png",
		"desc": AD.ITEMS["wood_bullet"]["desc"], "how": AD.ITEMS["wood_bullet"]["how"], "use": false},
	"potion_heal": {"prop": "potions", "name": AD.ITEMS["potion_heal"]["name"], "icon": "res://assets/ui/potion_heal.png",
		"desc": AD.ITEMS["potion_heal"]["desc"], "how": AD.ITEMS["potion_heal"]["how"], "use": true},
}

## Recettes de création (menu CRÉATION de la sphère) : objet créé, coût.
const RECIPES: Array = AD.RECIPES

## Objets proposés dans le menu TEST (pause).
const TEST_ITEMS := ["moss_leaf", "bark", "ore", "flower", "potion_heal", "wood_bullet"]


static func count(p, id: String) -> int:
	return int(p.get(LIST[id]["prop"])) if p else 0


static func add(p, id: String, n: int) -> void:
	var prop: String = LIST[id]["prop"]
	p.set(prop, maxi(0, int(p.get(prop)) + n))


## Nombre maximal d'exemplaires qu'on peut fabriquer avec ce qu'on possède.
static func max_craft(p, recipe: Dictionary) -> int:
	var m := 9999
	for k in recipe["cost"]:
		m = mini(m, count(p, k) / int(recipe["cost"][k]))
	return m


static func craft(p, recipe: Dictionary, n: int) -> bool:
	if n <= 0 or max_craft(p, recipe) < n:
		return false
	for k in recipe["cost"]:
		add(p, k, -int(recipe["cost"][k]) * n)
	add(p, recipe["id"], n * int(recipe.get("qty", 1)))
	return true

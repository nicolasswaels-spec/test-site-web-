extends RefCounted
## Objets du monde ouvert : catalogue commun à l'inventaire, à la création (sphère) et au menu de test.
## « prop » : variable du joueur qui en compte le nombre (voir player.gd RES_PROPS).

const LIST := {
	"moss_leaf": {"prop": "moss_leaves", "name": "FEUILLE DE CHAT MOUSSE", "icon": "res://assets/ui/moss_leaf.png",
		"desc": "Offerte par un chat mousse qu'on caresse. Duveteuse et tiède, elle brille un peu dans le noir.",
		"use": false},
	"potion_heal": {"prop": "potions", "name": "POTION DE SOIN", "icon": "res://assets/ui/potion_heal.png",
		"desc": "Restaure 10 PV, sans dépasser le maximum.", "use": true},
}

## Recettes de création (menu CRÉATION de la sphère) : objet créé, coût.
const RECIPES := [
	{"id": "potion_heal", "cost": {"moss_leaf": 5}},
]

## Objets proposés dans le menu TEST (pause).
const TEST_ITEMS := ["moss_leaf"]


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
	add(p, recipe["id"], n)
	return true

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
	# butin des monstres (commun / rare) : compté dans player.loot (prop vide)
	"bramble_thorn": {"prop": "", "name": AD.ITEMS["bramble_thorn"]["name"], "icon": "res://assets/ui/loot/bramble_thorn.png",
		"desc": AD.ITEMS["bramble_thorn"]["desc"], "how": AD.ITEMS["bramble_thorn"]["how"], "use": false, "rare": false},
	"bramble_heart": {"prop": "", "name": AD.ITEMS["bramble_heart"]["name"], "icon": "res://assets/ui/loot/bramble_heart.png",
		"desc": AD.ITEMS["bramble_heart"]["desc"], "how": AD.ITEMS["bramble_heart"]["how"], "use": false, "rare": true},
	"spores": {"prop": "", "name": AD.ITEMS["spores"]["name"], "icon": "res://assets/ui/loot/spores.png",
		"desc": AD.ITEMS["spores"]["desc"], "how": AD.ITEMS["spores"]["how"], "use": false, "rare": false},
	"mycelium_heart": {"prop": "", "name": AD.ITEMS["mycelium_heart"]["name"], "icon": "res://assets/ui/loot/mycelium_heart.png",
		"desc": AD.ITEMS["mycelium_heart"]["desc"], "how": AD.ITEMS["mycelium_heart"]["how"], "use": false, "rare": true},
	"bark_fang": {"prop": "", "name": AD.ITEMS["bark_fang"]["name"], "icon": "res://assets/ui/loot/bark_fang.png",
		"desc": AD.ITEMS["bark_fang"]["desc"], "how": AD.ITEMS["bark_fang"]["how"], "use": false, "rare": false},
	"amber_eye": {"prop": "", "name": AD.ITEMS["amber_eye"]["name"], "icon": "res://assets/ui/loot/amber_eye.png",
		"desc": AD.ITEMS["amber_eye"]["desc"], "how": AD.ITEMS["amber_eye"]["how"], "use": false, "rare": true},
	"knotted_root": {"prop": "", "name": AD.ITEMS["knotted_root"]["name"], "icon": "res://assets/ui/loot/knotted_root.png",
		"desc": AD.ITEMS["knotted_root"]["desc"], "how": AD.ITEMS["knotted_root"]["how"], "use": false, "rare": false},
	"ancestral_tusk": {"prop": "", "name": AD.ITEMS["ancestral_tusk"]["name"], "icon": "res://assets/ui/loot/ancestral_tusk.png",
		"desc": AD.ITEMS["ancestral_tusk"]["desc"], "how": AD.ITEMS["ancestral_tusk"]["how"], "use": false, "rare": true},
	"potion_heal": {"prop": "potions", "name": AD.ITEMS["potion_heal"]["name"], "icon": "res://assets/ui/potion_heal.png",
		"desc": AD.ITEMS["potion_heal"]["desc"], "how": AD.ITEMS["potion_heal"]["how"], "use": true},
}

## Recettes de création (menu CRÉATION de la sphère) : objet créé, coût.
const RECIPES: Array = AD.RECIPES

## Objets proposés dans le menu TEST (pause).
const TEST_ITEMS := ["moss_leaf", "bark", "ore", "flower", "potion_heal", "wood_bullet",
	"bramble_thorn", "bramble_heart", "spores", "mycelium_heart", "bark_fang", "amber_eye", "knotted_root", "ancestral_tusk"]


static func count(p, id: String) -> int:
	if p == null:
		return 0
	var prop: String = LIST[id]["prop"]
	return int(p.loot.get(id, 0)) if prop == "" else int(p.get(prop))


static func add(p, id: String, n: int) -> void:
	var prop: String = LIST[id]["prop"]
	if prop == "":
		p.loot[id] = maxi(0, int(p.loot.get(id, 0)) + n)
		return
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

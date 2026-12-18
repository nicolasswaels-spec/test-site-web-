extends RefCounted
## Objets du monde ouvert : catalogue commun à l'inventaire, à la création (sphère) et au menu de test.
## « prop » : variable du joueur qui en compte le nombre (voir player.gd RES_PROPS).

const AD = preload("res://scripts/adventure_data.gd")   # noms, descriptions, recettes : onglet « Créations & ressources »
## Objets « de base » ; le butin des créatures est ajouté automatiquement (voir LIST).
const BASE := {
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
	"potion_revive": {"prop": "", "name": AD.ITEMS["potion_revive"]["name"], "icon": "res://assets/ui/potion_revive.png",
		"desc": AD.ITEMS["potion_revive"]["desc"], "how": AD.ITEMS["potion_revive"]["how"], "use": true},
	"key_ronce": {"prop": "", "name": AD.ITEMS["key_ronce"]["name"], "icon": "res://assets/ui/key_ronce.png",
		"desc": AD.ITEMS["key_ronce"]["desc"], "how": AD.ITEMS["key_ronce"]["how"], "use": false},
	"silver_bullet": {"prop": "", "name": AD.ITEMS["silver_bullet"]["name"], "icon": "res://assets/ui/ammo_silver.png",
		"desc": AD.ITEMS["silver_bullet"]["desc"], "how": AD.ITEMS["silver_bullet"]["how"], "use": false},
	"potion_big": {"prop": "", "name": AD.ITEMS["potion_big"]["name"], "icon": "res://assets/ui/potion_big.png",
		"desc": AD.ITEMS["potion_big"]["desc"], "how": AD.ITEMS["potion_big"]["how"], "use": true},
	"potion_orb": {"prop": "", "name": AD.ITEMS["potion_orb"]["name"], "icon": "res://assets/ui/potion_orb.png",
		"desc": AD.ITEMS["potion_orb"]["desc"], "how": AD.ITEMS["potion_orb"]["how"], "use": true},
	"net_basic": {"prop": "", "name": AD.ITEMS["net_basic"]["name"], "icon": "res://assets/ui/net_basic.png",
		"desc": AD.ITEMS["net_basic"]["desc"], "how": AD.ITEMS["net_basic"]["how"], "use": false, "net": true},
	"net_fine": {"prop": "", "name": AD.ITEMS["net_fine"]["name"], "icon": "res://assets/ui/net_fine.png",
		"desc": AD.ITEMS["net_fine"]["desc"], "how": AD.ITEMS["net_fine"]["how"], "use": false, "net": true},
	"moss_pearl": {"prop": "", "name": AD.ITEMS["moss_pearl"]["name"], "icon": "res://assets/ui/moss_pearl.png",
		"desc": AD.ITEMS["moss_pearl"]["desc"], "how": AD.ITEMS["moss_pearl"]["how"], "use": false, "rare": true},
	"glandor": {"prop": "glandors", "name": AD.ITEMS["glandor"]["name"], "icon": "res://assets/ui/glandor.png",
		"desc": AD.ITEMS["glandor"]["desc"], "how": AD.ITEMS["glandor"]["how"], "use": false, "money": true},
	"potion_heal": {"prop": "potions", "name": AD.ITEMS["potion_heal"]["name"], "icon": "res://assets/ui/potion_heal.png",
		"desc": AD.ITEMS["potion_heal"]["desc"], "how": AD.ITEMS["potion_heal"]["how"], "use": true},
}

## Tous les objets : BASE + le butin des créatures du classeur (onglet Monstres, « Butin des monstres ») :
## compté dans player.loot (prop vide), icône assets/ui/loot/<id>.png. Une ligne ajoutée au classeur suffit.
static var LIST: Dictionary = _build()


static func _build() -> Dictionary:
	var d := BASE.duplicate(true)
	for n in range(1, 7):   # potions de réinitialisation I à VI (caractéristiques) : assets/ui/potion_reset<n>.png
		var rid := "potion_reset%d" % n
		if AD.ITEMS.has(rid):
			d[rid] = {"prop": "", "name": AD.ITEMS[rid]["name"], "icon": "res://assets/ui/potion_reset%d.png" % n,
				"desc": AD.ITEMS[rid]["desc"], "how": AD.ITEMS[rid]["how"], "use": true, "reset": n}
	for id in AD.ITEMS:
		var it: Dictionary = AD.ITEMS[id]
		if it.get("equip", false) and not d.has(id):   # équipements : assets/ui/equip/<id>.png (fiche : ÉQUIPER)
			d[id] = {"prop": "", "name": it["name"], "icon": "res://assets/ui/equip/%s.png" % id, "desc": it["desc"],
				"how": it["how"], "use": true, "equip": true}
		elif it.get("harvest", false) and not d.has(id):   # nouvelles récoltes (pin à résine...) : assets/ui/res/<id>.png
			d[id] = {"prop": "", "name": it["name"], "icon": "res://assets/ui/res/%s.png" % id, "desc": it["desc"],
				"how": it["how"], "use": false, "rare": it.get("rare", false)}
		elif not d.has(id) and ResourceLoader.exists("res://assets/ui/quest/%s.png" % id):   # objets de quête (cœur apaisé, mûre)
			d[id] = {"prop": "", "name": it["name"], "icon": "res://assets/ui/quest/%s.png" % id, "desc": it["desc"],
				"how": it["how"], "use": false, "rare": true, "quest": true}
		elif it.get("loot", false) and not d.has(id):
			d[id] = {"prop": "", "name": it["name"], "icon": "res://assets/ui/loot/%s.png" % id, "desc": it["desc"],
				"how": it["how"], "use": false, "rare": it.get("rare", false)}
	return d


## Recettes de création : objet créé, coût. Avec un métier (bricoleur, herboriste) : table de création ;
## sans métier (munitions du pistolet) : menu CRÉATION de la sphère.
const RECIPES: Array = AD.RECIPES
const Jobs = preload("res://scripts/jobs.gd")


static func at_table(recipe: Dictionary) -> bool:
	return recipe.has("job")


## Coût réel d'une recette (métier d'herboriste : potions moins chères).
static func cost(recipe: Dictionary) -> Dictionary:
	return Jobs.cost(recipe)


static func count(p, id: String) -> int:
	if p == null:
		return 0
	var prop: String = LIST[id]["prop"]
	return int(p.loot.get(id, 0)) if prop == "" else int(p.get(prop))


## Quantité utilisable comme ingrédient : un équipement porté ne compte pas (il faut d'abord le retirer).
static func spare(p, id: String) -> int:
	var n := count(p, id)
	if n > 0 and LIST.get(id, {}).get("equip", false) and load("res://scripts/equipment.gd").is_equipped(id):
		n -= 1
	return n


static func add(p, id: String, n: int) -> void:
	var prop: String = LIST[id]["prop"]
	if n < 0 and LIST[id].get("equip", false):   # équipement consommé (recette, test) : les exemplaires les moins avancés
		load("res://scripts/equipment.gd").consume(p, id, -n)
		return
	if prop == "":
		p.loot[id] = maxi(0, int(p.loot.get(id, 0)) + n)
		return
	p.set(prop, maxi(0, int(p.get(prop)) + n))


## Nombre maximal d'exemplaires qu'on peut fabriquer avec ce qu'on possède.
static func max_craft(p, recipe: Dictionary) -> int:
	var m := 9999
	if Jobs.recipe_lock(recipe) != "":
		return 0
	var c := cost(recipe)
	for k in c:
		m = mini(m, spare(p, k) / int(c[k]))
	return m


static func craft(p, recipe: Dictionary, n: int) -> bool:
	if n <= 0 or max_craft(p, recipe) < n:
		return false
	var c := cost(recipe)
	for k in c:
		add(p, k, -int(c[k]) * n)
	add(p, recipe["id"], n * int(recipe.get("qty", 1)))
	Jobs.on_craft(recipe, n, p.get("hud"))
	return true

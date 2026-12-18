extends RefCounted
## Animaux capturés (onglet ANIMAUX de l'inventaire), compagnon et enclos. Réglages : classeur, onglet « Animaux ».
##  - Settings.pets : [{id, sp (espèce : clé de AD.PETS, animaux et monstres), lv, xp, t}] (au plus pets.slots) ; capturé au niveau 1 au filet (nets.gd).
##  - Settings.companion : id de l'animal équipé en COMPAGNON (-1 : aucun). Il gagne autant d'expérience que le
##    joueur (Prog.add_xp), courbe propre (AD.PET_XP_LEVELS : N−1 + pets.xp_mult × N²), jusqu'au niveau pets.max_level.
##    Chat mousse : +pets.moss.hp × (niveau − 1) PV max. Faon lunaire : +pets.fawn.loot × (niveau − 1) % de butin
##    et +pets.fawn.set_points point(s) de panoplie du faon (equipment.gd). Lapin-luciole : +pets.bunny.res × (niv − 1) %
##    de résistance. Hibou-boule : +pets.owl.crit_dmg × (niv − 1) % de dégâts critiques. Ronceux : voir bramble_pts.
##  - Settings.pen : ids des animaux dans l'enclos (pen.slots places). Chacun produit sa ressource (AD.PETS) toutes
##    les « time ÷ (1 + speed × (niv − 1)) » secondes de jeu (« t » = temps accumulé), avec une chance de ressource
##    rare (rare_chance × (1 + bonus)) ; quantité × (1 + bonus d'enclos de l'espèce, colonne H). Tout va dans
##    Settings.pen_chest (coffre de l'enclos), à récupérer dans son interface.

const AD = preload("res://scripts/adventure_data.gd")
const Jobs = preload("res://scripts/jobs.gd")
const ICONS := {"moss": "res://assets/ui/bestiary/moss.png", "fawn": "res://assets/ui/bestiary/fawn.png",
	"bramble": "res://assets/ui/bestiary/bramble.png", "bunny": "res://assets/ui/bestiary/bunny.png",
	"owl": "res://assets/ui/bestiary/owl.png"}   # autres espèces : assets/ui/bestiary/<espèce>.png
const MODELS := {"moss": "res://assets/creatures/moss.glb", "fawn": "res://assets/creatures/fawn.glb",
	"bramble": "res://assets/creatures/bramble.glb", "bunny": "res://assets/creatures/bunny.glb",
	"owl": "res://assets/creatures/owl.glb", "champi": "res://assets/creatures/champignard.glb"}
## Monstres capturés : leur modèle est construit par leur propre script (variante 1), à la taille du niveau 1.
const MONSTER_SCRIPTS := {"wolf": "res://scripts/creature_beast.gd", "boar": "res://scripts/creature_beast.gd",
	"sylvan": "res://scripts/creature_edge.gd", "imp": "res://scripts/creature_edge.gd", "wraith": "res://scripts/creature_edge.gd",
	"lavaslime": "res://scripts/creature_z2.gd", "limule": "res://scripts/creature_z2.gd", "charred": "res://scripts/creature_z2.gd",
	"magmadrake": "res://scripts/creature_z2.gd"}
const NAME_MAX := 16
const NAMES := ["Mousse", "Pompon", "Lichen", "Brindille", "Noisette", "Plume", "Sylve", "Fougère", "Truffe", "Myrtille",
	"Grelot", "Lune", "Pistache", "Caillou", "Sorbet", "Zéphyr", "Praline", "Bouleau", "Givre", "Câline"]


static func slots() -> int:
	return int(AD.V["pets.slots"])


static func max_level() -> int:
	return int(AD.V["pets.max_level"])


static func full() -> bool:
	return Settings.pets.size() >= slots()


static func get_pet(id: int) -> Dictionary:
	for pt in Settings.pets:
		if int(pt["id"]) == id:
			return pt
	return {}


static func species_name(sp: String) -> String:
	return String(AD.PETS.get(sp, {}).get("name", sp))


## Nom donné par le joueur (« name », vide par défaut), sinon le nom de l'espèce.
static func display_name(pt: Dictionary) -> String:
	var n := String(pt.get("name", "")).strip_edges()
	return n if n != "" else species_name(pt.get("sp", "moss"))


static func rename(id: int, n: String) -> void:
	var pt := get_pet(id)
	if not pt.is_empty():
		pt["name"] = n.strip_edges().left(NAME_MAX)


static func random_name(avoid: String = "") -> String:
	var used := {}
	for pt in Settings.pets:
		used[String(pt.get("name", ""))] = true
	var free: Array = NAMES.filter(func(x): return not used.has(x) and x != avoid)
	return (free if not free.is_empty() else NAMES).pick_random()


## Modèle 3D de l'animal (enclos, compagnon qui suit le joueur), tourné pour regarder vers -Z.
static func make_model(sp: String) -> Node3D:
	if MONSTER_SCRIPTS.has(sp):
		return _monster_model(sp)
	var path: String = MODELS.get(sp, "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	load("res://scripts/mats.gd").fix_glb_textures(inst, path)
	if sp == "moss":
		inst.rotation.y = PI     # le modèle Meshy regarde vers +Z
		inst.scale = Vector3.ONE * float(AD.V.get("pets.moss.model_scale", 1.5))
	elif sp in ["bunny", "owl"]:   # modèles Meshy centrés : posés au sol, à la hauteur du classeur
		fit_model(inst, float(AD.V["%s.height" % sp]) * float(AD.V["pets.%s.model_scale" % sp]))
	elif sp == "champi":
		inst.rotation.y = PI
		inst.scale = Vector3.ONE * float(AD.V["pets.monster_scale"])
	elif sp == "bramble":   # Ronceux apprivoisé : même modèle que le monstre, plus petit
		inst.rotation.y = PI
		inst.scale = Vector3.ONE * float(AD.V["bramble.scale"]) * float(AD.V["pets.bramble.model_scale"])
	else:
		inst.scale = Vector3.ONE * float(AD.V["fawn.scale"]) * float(AD.V.get("pets.fawn.model_scale", 0.8))
	return inst


## Modèle d'un monstre capturé : son script le construit (variante 1) dans un pivot, sans l'ajouter au monde.
static func _monster_model(sp: String) -> Node3D:
	var c = load(MONSTER_SCRIPTS[sp]).new()
	c.kind = sp
	c.variant = 1
	c.pivot = Node3D.new()
	c._build_model()
	var piv: Node3D = c.pivot
	c.free()
	var levels: Array = AD.BEAST_LEVELS.get(sp, [])
	var sz: float = float(levels[0]["size"]) if not levels.is_empty() else 1.0
	piv.scale = Vector3.ONE * sz * float(AD.V["pets.monster_scale"])
	return piv


## Modèle Meshy centré sur son milieu : mis à la hauteur h (m), posé sur le sol (y = 0), tourné vers -Z.
static func fit_model(inst: Node3D, h: float) -> void:
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k := h / maxf(box.size.y, 0.01)
	inst.scale = Vector3.ONE * k
	inst.rotation.y = PI
	inst.position.y = -box.position.y * k


static func icon(sp: String) -> String:
	var path: String = ICONS.get(sp, "res://assets/ui/bestiary/%s.png" % sp)
	return path if ResourceLoader.exists(path) else ICONS["moss"]


## Nouvel animal (niveau 1). {} si plus de place.
static func capture(sp: String) -> Dictionary:
	if full() or not AD.PETS.has(sp):
		return {}
	var pt := {"id": Settings.pet_next, "sp": sp, "lv": 1, "xp": 0, "t": 0.0}
	Settings.pet_next += 1
	Settings.pets.append(pt)
	return pt


## Relâcher un animal (le retire du compagnon et de l'enclos).
static func release(id: int) -> void:
	if Settings.companion == id:
		Settings.companion = -1
	Settings.pen.erase(id)
	for i in Settings.pets.size():
		if int(Settings.pets[i]["id"]) == id:
			Settings.pets.remove_at(i)
			return


static func in_pen(id: int) -> bool:
	return Settings.pen.has(id)


static func pen_count() -> int:
	return Settings.pen.size()


static func companion() -> Dictionary:
	return get_pet(Settings.companion) if Settings.companion >= 0 else {}


## Équipe (ou retire, -1) le compagnon. Faux si l'animal est dans l'enclos.
static func set_companion(id: int) -> bool:
	if id >= 0 and (get_pet(id).is_empty() or in_pen(id)):
		return false
	Settings.companion = id
	return true


## Place / retire un animal de l'enclos. Faux si l'enclos est plein.
static func pen_put(id: int) -> bool:
	if in_pen(id) or get_pet(id).is_empty() or pen_count() >= int(AD.V["pen.slots"]):
		return false
	if Settings.companion == id:
		Settings.companion = -1
	Settings.pen.append(id)
	get_pet(id)["t"] = 0.0
	return true


static func pen_take(id: int) -> void:
	Settings.pen.erase(id)


# ---------------------------------------------------------------- niveaux

## Expérience pour passer du niveau lv au suivant (courbe du personnage).
## XP pour passer du niveau lv à lv+1 : tableau des animaux du classeur (N−1 + pets.xp_mult × N²).
static func need(lv: int) -> int:
	var t: Array = AD.PET_XP_LEVELS
	return maxi(1, int(t[clampi(lv - 1, 0, t.size() - 1)]))


## Le joueur gagne n points d'expérience : le compagnon aussi. Renvoie les niveaux gagnés.
static func on_player_xp(n: int, hud = null) -> int:
	var pt := companion()
	if pt.is_empty() or n <= 0 or int(pt["lv"]) >= max_level():
		return 0
	var lv := int(pt["lv"])
	var x := int(pt["xp"]) + n
	var gained := 0
	while lv < max_level() and x >= need(lv):
		x -= need(lv)
		lv += 1
		gained += 1
	pt["lv"] = lv
	pt["xp"] = 0 if lv >= max_level() else x
	if gained > 0 and hud:
		hud.flash_message("%s : NIVEAU %d !  %s" % [display_name(pt), lv, bonus_text(pt)])
	return gained


# ---------------------------------------------------------------- bonus du compagnon

static func hp_bonus() -> float:
	var pt := companion()
	if pt.is_empty() or pt["sp"] != "moss":
		return 0.0
	return float(AD.V["pets.moss.hp"]) * (int(pt["lv"]) - 1)


## Butin en plus (en %, comme Equip.stat("loot")).
static func loot_bonus() -> float:
	var pt := companion()
	if pt.is_empty() or pt["sp"] != "fawn":
		return 0.0
	return float(AD.V["pets.fawn.loot"]) * (int(pt["lv"]) - 1)


## Points de panoplie apportés par le compagnon (faon : panoplie du faon).
static func set_points(set_id: String) -> int:
	var pt := companion()
	if pt.is_empty() or pt["sp"] != "fawn" or set_id != "faon":
		return 0
	return int(AD.V["pets.fawn.set_points"])


## Ronceux compagnon : +1 dommage fixe et +1 renvoi de dommages tous les pets.bramble.lv_step niveaux.
static func bramble_pts(lv: int) -> int:
	return lv / maxi(1, int(AD.V["pets.bramble.lv_step"]))


## Caractéristique d'équipement apportée par le compagnon (equipment.gd, Equip.stat).
static func equip_stat(key: String) -> float:
	var pt := companion()
	if pt.is_empty():
		return 0.0
	var lv := int(pt["lv"])
	match pt["sp"]:
		"bramble":
			return float(bramble_pts(lv)) if key in ["flat_dmg", "thorns"] else 0.0
		"bunny":   # lapin-luciole : résistance
			return float(AD.V["pets.bunny.res"]) * (lv - 1) if key == "pct_res" else 0.0
		"owl":     # hibou-boule : dégâts critiques
			return float(AD.V["pets.owl.crit_dmg"]) * (lv - 1) if key == "crit_dmg" else 0.0
	var d: Dictionary = AD.PETS.get(pt["sp"], {})   # monstres capturés : caractéristique du tableau de l'enclos
	if String(d.get("stat", "")) == key and key != "":
		return float(d.get("per_lv", 0.0)) * (lv - 1)
	return 0.0


## « +12 PV maximum » / « +3 % butin · +1 point de panoplie du faon ».
static func bonus_text(pt: Dictionary, lv := -1) -> String:
	var l := int(pt["lv"]) if lv < 0 else lv
	if pt["sp"] == "bramble":
		var b := bramble_pts(l)
		return "+%d dommages fixes · +%d renvoi de dommages (+1 tous les %d niveaux)" % [b, b, int(AD.V["pets.bramble.lv_step"])]
	if pt["sp"] == "bunny":
		return "+%s %% résistance" % String.num(float(AD.V["pets.bunny.res"]) * (l - 1), 1).trim_suffix(".0")
	if pt["sp"] == "owl":
		return "+%s %% dégâts critiques" % String.num(float(AD.V["pets.owl.crit_dmg"]) * (l - 1), 1).trim_suffix(".0")
	if pt["sp"] == "moss":
		return "+%d PV maximum" % int(float(AD.V["pets.moss.hp"]) * (l - 1))
	var d: Dictionary = AD.PETS.get(pt["sp"], {})
	if String(d.get("stat", "")) != "":
		return load("res://scripts/equipment.gd").fmt(String(d["stat"]), float(d.get("per_lv", 0.0)) * (l - 1))
	var lb := float(AD.V["pets.fawn.loot"]) * (l - 1)
	return "+%s %% butin · +%d point de panoplie du faon" % [String.num(lb, 1).trim_suffix(".0"), int(AD.V["pets.fawn.set_points"])]


# ---------------------------------------------------------------- enclos

## Secondes entre deux productions.
static func prod_time(pt: Dictionary) -> float:
	var d: Dictionary = AD.PETS[pt["sp"]]
	return float(d["time"]) / (1.0 + float(d["speed"]) * (int(pt["lv"]) - 1))


## Chance de ressource rare à chaque production : chance de l'espèce × (1 + bonus d'enclos de l'espèce).
static func rare_chance(pt: Dictionary) -> float:
	var d: Dictionary = AD.PETS[pt["sp"]]
	return float(d["rare_chance"]) * (1.0 + Jobs.pen_bonus(pt["sp"]))


## Temps de jeu écoulé : les animaux de l'enclos produisent. Renvoie le nombre de ressources produites.
static func pen_tick(delta: float, hud = null) -> int:
	var made := 0
	var xp := 0
	for id in Settings.pen:
		var pt := get_pet(id)
		if pt.is_empty():
			continue
		pt["t"] = float(pt.get("t", 0.0)) + delta
		var pt_time := prod_time(pt)
		while float(pt["t"]) >= pt_time:
			pt["t"] = float(pt["t"]) - pt_time
			var d: Dictionary = AD.PETS[pt["sp"]]
			# comme une récolte : taux 1 + bonus du métier pour cette espèce (110 % = 1 sûre + 10 % d'une 2e)
			var n := Jobs.scale_qty(1, Jobs.pen_bonus(pt["sp"]))
			var item: String = pen_item(pt["sp"])
			Settings.pen_chest[item] = int(Settings.pen_chest.get(item, 0)) + n
			made += n
			xp += n * int(d.get("xp_res", 1))
			if randf() < rare_chance(pt):
				Settings.pen_chest[d["rare"]] = int(Settings.pen_chest.get(d["rare"], 0)) + 1
				made += 1
				xp += int(AD.V["jobs.pet.xp_rare"])
	if xp > 0:
		Jobs.on_produce(xp, hud)
	return made


## Ressource commune produite : Ronceux = ronce tirée au sort (pets.bramble.thorn1/2/3 : 50 / 30 / 20 %).
static func pen_item(sp: String) -> String:
	if sp == "bramble":
		var w: Array[float] = [float(AD.V["pets.bramble.thorn1"]), float(AD.V["pets.bramble.thorn2"]), float(AD.V["pets.bramble.thorn3"])]
		var r: float = randf() * (w[0] + w[1] + w[2])
		if r < w[0]:
			return "bramble_thorn"
		return "bramble_thorn2" if r < w[0] + w[1] else "bramble_thorn3"
	if sp == "champi":   # spores des 3 variantes, mêmes chances que les ronces
		var w2: Array[float] = [float(AD.V["pets.bramble.thorn1"]), float(AD.V["pets.bramble.thorn2"]), float(AD.V["pets.bramble.thorn3"])]
		var r2: float = randf() * (w2[0] + w2[1] + w2[2])
		if r2 < w2[0]:
			return "spores"
		return "spores2" if r2 < w2[0] + w2[1] else "spores3"
	return String(AD.PETS[sp]["item"])


static func chest_total() -> int:
	var n := 0
	for k in Settings.pen_chest:
		n += int(Settings.pen_chest[k])
	return n


## Récupère tout le coffre de l'enclos. Renvoie {objet: quantité}.
static func take_chest(p) -> Dictionary:
	var Items = load("res://scripts/items.gd")
	var got: Dictionary = Settings.pen_chest.duplicate()
	for k in got:
		if Items.LIST.has(k):
			Items.add(p, k, int(got[k]))
	Settings.pen_chest = {}
	return got

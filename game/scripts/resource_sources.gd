extends RefCounted
## Provenance des ressources (inventaire, onglet RESSOURCES) : pour un objet, toutes les façons de l'obtenir,
## lues dans les données du classeur (butin des monstres et de leurs variantes, récoltes, caresses, enclos,
## coffres, quêtes, fabrication). Chaque source : {kind, name, icon, text, rate (taux de base, -1 : sans taux)}.
## kind : monster / harvest / animal / chest / quest / craft (filtres de l'onglet).

const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")
const Variants = preload("res://scripts/variants.gd")
const Jobs = preload("res://scripts/jobs.gd")

## Monstres présents dans l'aventure : clé de butin -> [nom (clé AD.V), portrait du bestiaire, variantes (kind)].
const MONSTERS := {
	"bramble": ["bramble.name", "bramble", "bramble"],
	"bramble_alpha": ["alpha.name", "bramble", ""],
	"champignard": ["champi.name", "champi", "champi"],
	"wolf": ["wolf.name", "wolf", ""],
	"boar": ["boar.name", "boar", "boar"],
	"fawn": ["fawn.name", "fawn", ""],
	"bunny": ["bunny.name", "bunny", ""],
	"owl": ["owl.name", "owl", ""],
	"lavaslime": ["lavaslime.name", "lavaslime", "lavaslime"],
	"limule": ["limule.name", "limule", "limule"],
	"charred": ["charred.name", "charred", "charred"],
	"magmadrake": ["magmadrake.name", "magmadrake", "magmadrake"],
	"sylvan": ["sylvan.name", "sylvan", "sylvan"],
	"imp": ["imp.name", "imp", "imp"],
	"wraith": ["wraith.name", "wraith", "wraith"],
}
const KINDS := {"monster": "MONSTRES", "harvest": "RÉCOLTE", "animal": "ANIMAUX", "chest": "COFFRES", "quest": "QUÊTES", "craft": "FABRICATION"}


static func _bi(id: String) -> String:
	return "res://assets/ui/bestiary/%s.png" % id


static func _qty(e: Dictionary) -> String:
	return "×%d" % int(e["min"]) if int(e["min"]) == int(e["max"]) else "×%d à %d" % [int(e["min"]), int(e["max"])]


static func sources(id: String) -> Array:
	var out: Array = []
	# monstres (et leurs variantes)
	for key in MONSTERS:
		var m: Array = MONSTERS[key]
		var nm := String(AD.V.get(m[0], key))
		for e in AD.LOOT.get(key, []):
			if e["item"] == id:
				out.append({"kind": "monster", "name": nm, "icon": _bi(m[1]), "text": _qty(e) + " par obtention" + (" · s'il est tué" if key in ["fawn", "bunny", "owl"] else ""), "rate": float(e["chance"])})
		if m[2] != "" and Variants.has(m[2]):
			for v in range(1, Variants.count(m[2]) + 1):
				for e in Variants.loot(m[2], v):
					if e["item"] == id:
						out.append({"kind": "monster", "name": Variants.vname(m[2], v), "icon": _bi(m[1]), "text": "%s par obtention%s" % [_qty(e), "" if v == 1 else " · variante du %s" % nm.to_lower()], "rate": float(e["chance"])})
	# récolte
	for h in AD.HARVEST:
		if h["item"] == id:
			var lv := Jobs.harvest_unlock(id)
			out.append({"kind": "harvest", "name": String(h["name"]), "icon": "res://assets/ui/res/node_%s.png" % h["id"], "text": "×1 par récolte · %s%s" % [String(h["where"]), ("  · RÉCOLTE niveau %d" % lv) if lv > 1 else ""], "rate": float(h["drop"])})
	# animaux : caresses, mort du chat mousse, enclos
	if id == "moss_leaf":
		out.append({"kind": "animal", "name": String(AD.V["moss.name"]), "icon": _bi("moss"), "text": "Caresse : ×%d (et ×%d s'il est tué : −réputation)" % [int(AD.V["moss.leaves_pet"]), int(AD.V["moss.leaves_death"])], "rate": -1.0})
	if id == "moon_velvet":
		out.append({"kind": "animal", "name": String(AD.V["fawn.name"]), "icon": _bi("fawn"), "text": "Caresse : ×%d (une fois par faon)" % int(AD.V["fawn.pet_velvet"]), "rate": -1.0})
	if id == "moon_antler":
		out.append({"kind": "animal", "name": String(AD.V["fawn.name"]), "icon": _bi("fawn"), "text": "Caresse (une fois par faon)", "rate": float(AD.V["fawn.pet_antler"])})
	for sp in ["bunny", "owl"]:   # caresses des petits animaux (creature_critter.gd)
		var cd: Dictionary = AD.PETS[sp]
		if cd["item"] == id:
			out.append({"kind": "animal", "name": String(AD.V["%s.name" % sp]), "icon": _bi(sp), "text": ("Caresse : ×%d (une fois par animal)" % int(AD.V["%s.pet_qty" % sp])) if float(AD.V["%s.pet_qty" % sp]) >= 1.0 else ("Caresse : %d %% de chance (une fois par animal)" % int(round(float(AD.V["%s.pet_qty" % sp]) * 100))), "rate": -1.0})
		if cd["rare"] == id:
			out.append({"kind": "animal", "name": String(AD.V["%s.name" % sp]), "icon": _bi(sp), "text": "Caresse (une fois par animal)", "rate": float(AD.V["%s.pet_rare" % sp])})
	for sp in AD.PETS:
		var pd: Dictionary = AD.PETS[sp]
		if pd["item"] == id:
			out.append({"kind": "animal", "name": "ENCLOS · " + String(pd["name"]), "icon": _bi(sp), "text": "Production : ×1 toutes les %d s" % int(pd["time"]), "rate": -1.0})
		if pd.get("rare", "") == id:
			out.append({"kind": "animal", "name": "ENCLOS · " + String(pd["name"]), "icon": _bi(sp), "text": "Production rare (à chaque production)", "rate": float(pd["rare_chance"])})
	# coffres
	for c in AD.CHESTS:
		if c["item"] == id:
			out.append({"kind": "chest", "name": "COFFRE " + String(c["name"]), "icon": "", "text": _qty(c) + " · coffres cachés dans la forêt", "rate": -1.0})
	# quêtes
	for q in AD.SIDE_QUESTS + AD.NPC_QUESTS:
		for rw in q.get("rewards", []):
			if rw[0] == id:
				out.append({"kind": "quest", "name": String(q["name"]), "icon": "", "text": "Récompense : ×%d" % int(rw[1]), "rate": -1.0})
		if String(q.get("item", "")) == id:
			out.append({"kind": "quest", "name": String(q["name"]), "icon": "", "text": "Reçu en acceptant la quête : ×%d" % int(q["item_n"]), "rate": -1.0})
	if id == "bramble_heart_calm":
		out.append({"kind": "quest", "name": "UN RONCEUX QUI A DU CŒUR", "icon": _bi("bramble"), "text": "Donné par le Ronceux au cœur contre un cœur de ronce", "rate": -1.0})
	# fabrication
	for r in AD.RECIPES:
		if r["id"] == id:
			var parts: Array[String] = []
			for k in r["cost"]:
				parts.append("%d × %s" % [int(r["cost"][k]), String(Items.LIST.get(k, {}).get("name", k)).to_lower()])
			var where := "Table de création · %s niveau %d" % [String(Jobs.jdef(r["job"]).get("name", "")), int(r.get("job_lv", 1))] if r.has("job") else "Sphère, CRÉATION"
			out.append({"kind": "craft", "name": "FABRICATION", "icon": "", "text": "%s : %s" % [where, ", ".join(parts)], "rate": -1.0})
	return out


## Types de sources d'un objet (filtres).
static func kinds_of(id: String) -> Array:
	var k: Array = []
	for s in sources(id):
		if not k.has(s["kind"]):
			k.append(s["kind"])
	return k

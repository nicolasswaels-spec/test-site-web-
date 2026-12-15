extends "res://scripts/waypoint.gd"
## SUIVI + (menu pause, onglet QUÊTES) : une seule quête à la fois (Settings.quest_guide = id, "" : aucune).
## Un chemin lumineux DORÉ mène à l'objectif en cours de cette quête, une colonne dorée le signale de loin,
## et une épingle dorée le marque sur la mini-carte et la grande carte. L'objectif suit l'avancée :
##  - quête de la sphère (donjons) : l'entrée du donjon, puis la sphère pour VALIDER ;
##  - habitant : « tuer » → la zone du monstre (rien si on y est déjà, ou s'il vit partout) ; « apporter » → la
##    zone du monstre qui laisse l'objet (rien pour une récolte) ; « explorer » / faille → le lieu ; objectif
##    rempli → l'habitant ; sauvetage → l'antre ou les fragments ;
##  - Ronceux au cœur : le Ronceux, puis l'autel du Grand Roncier.
## Quête terminée (archivée) ou abandonnée : le suivi + s'arrête tout seul.

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const NQ = preload("res://scripts/npc_quests.gd")
const RQ = preload("res://scripts/ronceux_quest.gd")
const Z = preload("res://scripts/zones.gd")
const GOLD := Color(1.0, 0.8, 0.3)
const DG_PREFIX := {"infiltrer_ronce": "dungeon.", "infiltrer_bauge": "dg_boar.", "infiltrer_champi": "dg_champi.",
	"infiltrer_souche": "dg_sylvan.", "infiltrer_fournaise": "dg_imp."}

var label := ""   # ce que vise le chemin (affiché par la carte)


func _init() -> void:
	col = GOLD


func _target() -> Variant:
	var id: String = Settings.quest_guide
	if id == "":
		return null
	if not active(id):
		Settings.quest_guide = ""
		return null
	var t: Array = target(id, p, main)
	label = String(t[1]) if not t.is_empty() else ""
	return t[0] if not t.is_empty() else null


func _arrived() -> void:
	pass   # on garde le guidage : l'objectif change quand la quête avance


## Quête qu'on peut guider : en cours ou à rendre.
static func active(id: String) -> bool:
	return Prog.side_state(id) in ["active", "done"]


## [position, nom du lieu] de l'objectif en cours ; [] si aucun lieu précis.
static func target(id: String, p, main) -> Array:
	var st := Prog.side_state(id)
	if id == RQ.ID:
		return [RQ.roncier_pos(), "autel du Grand Roncier"] if st == "done" or RQ.step() == 2 else [RQ.npc_pos(), "Ronceux au cœur"]
	if id == "echos_spheres":
		return load("res://scripts/echo_quest.gd").target(main)
	if DG_PREFIX.has(id):
		if st == "done":
			return [main.orb.global_position if main and main.get("orb") else Vector3.ZERO, "la sphère"]
		var pre: String = DG_PREFIX.get(id, "")
		if pre != "" and AD.V.has(pre + "entrance_x"):
			return [Vector3(float(AD.V[pre + "entrance_x"]), 0, float(AD.V[pre + "entrance_z"])), String(AD.V.get(pre + "name", "le donjon")).to_lower()]
		return []
	var d := NQ.def(id)
	if d.is_empty():
		return [main.orb.global_position, "la sphère"] if st == "done" and main and main.get("orb") else []
	var npc := [NQ.npc_pos(d), String(d["npc"]).to_lower()]
	if NQ.ready(id, p):
		return npc
	match String(d["type"]):
		"explore", "zone2":
			return [NQ.spot_pos(d), String(d["spot_name"]).to_lower()]
		"wolf":
			var s := NQ.wolf_step(id)
			if s == 3:
				for i in [1, 2, 3]:
					if not NQ.wolf_parts(id).has(i):
						return [NQ.part_pos(i), String(AD.V["wq.part%d_name" % i]).to_lower()]
			if s == 2:
				return npc
			return [NQ.spot_pos(d), String(d["spot_name"]).to_lower()]
		"kill":
			return _zone_of(String(d["target"]), p)
		"collect":
			for mid in AD.LOOT:
				for e in AD.LOOT[mid]:
					if String(e.get("item", "")) == String(d["target"]):
						return _zone_of(String(mid).split(".")[0], p)
	return []


## Zone où vit ce monstre (la plus proche, son sommet) ; [] si on y est déjà ou s'il n'a pas de zone.
static func _zone_of(monster: String, p) -> Array:
	var alias := {"champi": "champignard"}
	monster = alias.get(monster, monster)
	var here := Vector3.ZERO if p == null else (p as Node3D).global_position
	var best := []
	var bd := INF
	for zs in AD.ZONE_SPAWNS:
		if String(zs["monster"]) != monster:
			continue
		var zid := String(zs["zone"])
		if Z.contains(zid, here.x, here.z):
			return []
		var zd := Z.def(zid)
		if zd.is_empty() or not zd.has("peak"):
			continue
		var at := Vector3(float(zd["peak"][0]), 0, float(zd["peak"][1]))
		var dd := at.distance_to(Vector3(here.x, 0, here.z))
		if dd < bd:
			bd = dd
			best = [at, String(Z.zone_name(zid)).to_lower()]
	return best

extends RefCounted
## Quêtes des habitants (classeur, onglet Quêtes, tableau « npc_quests » : AD.NPC_QUESTS). Chaque quête est donnée
## par un PNJ posé dans le monde (npc_quest.gd, lieu « npc_quest » de pois.gd) et marquée sur la carte :
## « ! » doré (à prendre), « ! » gris (rang de réputation insuffisant), « ? » (objectif rempli : revenir le voir).
## Types :
##  - kill : vaincre `qty` monstres `target` (variante `variant`, 0 = toutes) ; compté par challenges.on_kill ;
##  - collect : rapporter `qty` objets `target` au PNJ (ils lui sont donnés) ;
##  - explore : aller au lieu (spot_x, spot_z), EXAMINER le repère lumineux (quest_spot.gd), revenir ;
##  - zone2 : franchir la FAILLE DE BRAISE (spot) : la quête se termine en arrivant dans la zone volcanique,
##    qui est débloquée (Settings.zone2_unlocked ; bouton VOYAGER de la sphère) ;
##  - wolf (« sauvetage », SAUVER LES VILLAGEOIS) : en plusieurs étapes (Settings.side_quests[id].step) :
##    1 aller à l'antre (lieu spot_x/z, dungeon.gd « wolf ») : le loup est invulnérable et nous tue (sans pénalité) ;
##    2 revenir voir le PNJ ; 3 trouver les 3 fragments de recette (wq.part*_x/z) : réunis, ils forment la recette ;
##    4 la rapporter : recette des balles en argent débloquée (sphère, CRÉATION) ; avec `qty` balles en argent,
##    retourner à l'antre (2e combat) ; le loup vaincu : state done, revenir chercher la récompense.
## État : Settings.side_quests[id] = {state: active / done / claimed, n: progression} (mêmes états que les quêtes
## de la sphère : Prog.accept_side / claim_side ; journal : quest_log.gd).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Items = preload("res://scripts/items.gd")

const MONSTER_NAMES := {"bramble": ["Ronceux", "bramble"], "champignard": ["Champignards", "champi"],
	"wolf": ["Loups-garous", ""], "boar": ["Sangliers", "boar"], "sylvan": ["Arbres anciens", "sylvan"],
	"imp": ["Diablotins", "imp"], "wraith": ["Spectres des brumes", "wraith"]}


static func defs() -> Array:
	return AD.NPC_QUESTS


static func def(id: String) -> Dictionary:
	for d in AD.NPC_QUESTS:
		if d["id"] == id:
			return d
	return {}


static func is_npc_quest(id: String) -> bool:
	return not def(id).is_empty()


static func state(id: String) -> String:
	return Prog.side_state(id)


static func npc_pos(d: Dictionary) -> Vector3:
	return Vector3(float(d["x"]), 0, float(d["z"]))


static func spot_pos(d: Dictionary) -> Vector3:
	return Vector3(float(d["spot_x"]), 0, float(d["spot_z"]))


## Index du rang de réputation requis (0 si vide ou inconnu).
static func rank_index(d: Dictionary) -> int:
	var n := String(d.get("rank", "")).to_upper()
	for i in AD.REPUTATION.size():
		if String(AD.REPUTATION[i][0]).to_upper() == n:
			return i
	return 0


## Rang suffisant ET quêtes prérequises validées (colonne « Prérequis » : quêtes de la sphère ou d'habitants).
static func rank_ok(d: Dictionary) -> bool:
	return Prog.rank() >= rank_index(d) and missing_prereqs(d).is_empty() and Prog.main_gate(String(d["id"])) == ""


## Noms des quêtes prérequises pas encore validées.
static func missing_prereqs(d: Dictionary) -> Array:
	var out := []
	for q in d.get("prereq", []):
		if not Prog.quest_ok(String(q)):
			var sd := Prog.side_def(String(q))
			out.append(String(sd.get("name", q)))
	return out


static func progress(id: String) -> int:
	return int(Settings.side_quests.get(id, {}).get("n", 0))


## Prête à rendre au PNJ : objectif rempli (state done) ou, pour « collect », les objets en poche.
static func ready(id: String, p) -> bool:
	var d := def(id)
	if d.is_empty():
		return false
	var st := state(id)
	if st == "done":
		return true
	if d["type"] == "wolf" and st == "active":
		var s := wolf_step(id)
		return s == 2 or (s == 3 and p != null and Items.count(p, "silver_recipe") > 0)
	return st == "active" and d["type"] == "collect" and p != null and Items.count(p, d["target"]) >= int(d["qty"])


## Repère d'un PNJ : "!" (à prendre), "!rank" (rang insuffisant), "?" (à rendre), "" (en cours ou terminée).
static func marker(d: Dictionary, p) -> String:
	var st := state(d["id"])
	if st == "":
		return "!" if rank_ok(d) else "!rank"
	if ready(d["id"], p):
		return "?"
	return ""


static func accept(id: String, p) -> bool:
	if not rank_ok(def(id)) or not Prog.accept_side(id, p):
		return false
	Settings.side_quests[id]["n"] = 0
	if def(id)["type"] == "wolf":
		Settings.side_quests[id]["step"] = 1
		Settings.side_quests[id]["parts"] = []
	if not Settings.quest_track.has(id):
		Settings.quest_track[id] = true   # suivie d'office
	return true


## Monstre vaincu (challenges.on_kill) : avance les quêtes « kill » actives qui le visent.
static func on_kill(kind: String, variant := 0) -> void:
	for d in AD.NPC_QUESTS:
		if d["type"] != "kill" or d["target"] != kind or state(d["id"]) != "active":
			continue
		if int(d["variant"]) > 0 and int(d["variant"]) != variant:
			continue
		var n := progress(d["id"]) + 1
		Settings.side_quests[d["id"]]["n"] = n
		var hud = _hud()
		if n >= int(d["qty"]):
			Settings.side_quests[d["id"]]["state"] = "done"
			if hud:
				hud.show_center("OBJECTIF REMPLI", "%s\nRetourne voir %s." % [String(d["name"]), _cap(String(d["npc"]))], 3.5)
				Sfx.play("coin", -2.0, 1.3)
		elif hud and hud.has_method("show_notice"):
			hud.show_notice("%s : %d / %d" % [_cap(String(d["name"])), n, int(d["qty"])], 2.0)


## Rendre la quête au PNJ : objets rendus (collect), puis récompenses. [rep, réserve, xp] ou [].
static func turn_in(id: String, p) -> Array:
	var d := def(id)
	if not ready(id, p) or (d["type"] == "wolf" and state(id) != "done"):
		return []
	if d["type"] == "collect" and state(id) == "active":
		Items.add(p, d["target"], -int(d["qty"]))
		Settings.side_quests[id]["state"] = "done"
	return Prog.claim_side(id, p)


## Repère d'une quête « explore » examiné : objectif rempli (retour au PNJ).
static func examine(id: String) -> bool:
	var d := def(id)
	if d.is_empty() or d["type"] != "explore" or state(id) != "active":
		return false
	Settings.side_quests[id]["state"] = "done"
	Settings.side_quests[id]["n"] = 1
	return true


## Arrivée dans la zone 2 par la faille : la quête est terminée et validée, la zone 2 débloquée.
static func arrived_zone2(p) -> Array:
	var out: Array = []
	for d in AD.NPC_QUESTS:
		if d["type"] == "zone2" and state(d["id"]) == "active":
			Settings.side_quests[d["id"]]["state"] = "done"
			Settings.side_quests[d["id"]]["n"] = 1
			out = Prog.claim_side(d["id"], p)
	Settings.zone2_unlocked = true
	return out


## Quêtes dont un repère de lieu doit être visible (explore / zone2 en cours) : [{id, pos, name, type}].
static func active_spots() -> Array:
	var out: Array = []
	for d in AD.NPC_QUESTS:
		if d["type"] in ["explore", "zone2"] and state(d["id"]) == "active":
			out.append({"id": d["id"], "pos": spot_pos(d), "name": String(d["spot_name"]), "type": d["type"]})
		elif d["type"] == "wolf" and state(d["id"]) == "active":
			var s := wolf_step(d["id"])
			if s == 3:
				for i in [1, 2, 3]:
					if not wolf_parts(d["id"]).has(i):
						out.append({"id": "%s#%d" % [d["id"], i], "pos": part_pos(i), "name": String(AD.V["wq.part%d_name" % i]), "type": "part"})
			elif s in [1, 4]:
				out.append({"id": d["id"] + "#lair", "pos": spot_pos(d), "name": String(d["spot_name"]), "type": "lair"})
	out.append_array(load("res://scripts/echo_quest.gd").spots())   # Le chant des sphères
	return out


## Texte du suivi (HUD, menu pause).
static func track_text(id: String, p) -> String:
	var d := def(id)
	var st := state(id)
	var lines: Array[String] = []
	var npc := _cap(String(d["npc"]))
	if st == "claimed":
		return "✔ Terminée"
	match String(d["type"]):
		"kill":
			var n := mini(progress(id), int(d["qty"]))
			lines.append("%s %s   %d / %d" % ["✔" if st == "done" else "▸", String(d["goal"]), n, int(d["qty"])])
		"collect":
			var have := Items.count(p, d["target"]) if p else 0
			var ok := ready(id, p)
			lines.append("%s %s   %d / %d" % ["✔" if ok else "▸", String(d["goal"]), mini(have, int(d["qty"])), int(d["qty"])])
		"explore", "zone2":
			lines.append("%s %s%s" % ["✔" if st == "done" else "▸", String(d["goal"]), "" if st == "done" else where(p, spot_pos(d))])
		"wolf":
			return wolf_track(id, p)
	if ready(id, p):
		lines.append("▸ Retourne voir %s%s" % [npc, where(p, npc_pos(d))])
	return "\n".join(lines)


## Distance et direction d'un lieu (comme le Ronceux au cœur).
static func where(p, to: Vector3) -> String:
	if p == null or not (p is Node3D):
		return ""
	var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
	if d.length() > 5000.0:
		return ""   # autre zone
	if d.length() < 25.0:
		return "  (tout près)"
	var dirs := ["est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest", "nord", "nord-est"]
	var a := fposmod(atan2(d.y, d.x), TAU)   # x vers l'est, z vers le sud
	return "  (%d m, %s)" % [int(d.length()), dirs[int(round(a / (TAU / 8.0))) % 8]]


# ------------------------------------------------------------------ Sauver les villageois (type « wolf »)

static func wolf_def() -> Dictionary:
	for d in AD.NPC_QUESTS:
		if d["type"] == "wolf":
			return d
	return {}


static func wolf_step(id: String) -> int:
	return int(Settings.side_quests.get(id, {}).get("step", 1))


static func wolf_parts(id: String) -> Array:
	return Settings.side_quests.get(id, {}).get("parts", [])


static func part_pos(i: int) -> Vector3:
	return Vector3(float(AD.V["wq.part%d_x" % i]), 0, float(AD.V["wq.part%d_z" % i]))


static func _set_step(id: String, s: int) -> void:
	Settings.side_quests[id]["step"] = s
	Settings.side_quests[id]["n"] = s


## Antre du loup (dungeon.gd) : 0 fermé, 1 = 1re rencontre, 2 = combat réel (balles en argent en poche).
static func wolf_lair_phase(p) -> int:
	var d := wolf_def()
	if not d.is_empty() and state(d["id"]) in ["done", "claimed"]:
		return 2 if Settings.lair_respawn <= 0.0 else 0   # quête finie : il revient (dg_wolf.respawn)
	if d.is_empty() or state(d["id"]) != "active":
		return 0
	match wolf_step(d["id"]):
		1:
			return 1
		4:
			return 2 if p != null and Items.count(p, "silver_bullet") >= int(d["qty"]) else 0
	return 0


static func wolf_lair_block(p) -> String:
	var d := wolf_def()
	if d.is_empty():
		return "L'entrée est bouchée."
	var st := state(d["id"])
	if st == "":
		return "Une odeur de fauve s'échappe de la grotte... Quelqu'un, au hameau des collines, en sait sûrement plus."
	if st != "active":
		return "L'antre est vide... Le Grand méchant loup revient dans %s." % lair_time()
	match wolf_step(d["id"]):
		2:
			return "Tes balles ne lui font rien. Retourne voir %s." % _cap(String(d["npc"]))
		3:
			return "Trouve d'abord les trois fragments de la recette des balles en argent."
		4:
			return "Il te faut %d balles en argent (tu en as %d) : fabrique-les à la sphère (CRÉATION)." % [int(d["qty"]), Items.count(p, "silver_bullet") if p else 0]
	return "Le loup t'attend..."


## Temps avant le retour du loup (m:ss).
static func lair_time() -> String:
	var s := int(ceil(Settings.lair_respawn))
	return "%d:%02d" % [s / 60, s % 60]


## 1re rencontre perdue (main._on_player_died, mort scénarisée) : revenir voir le PNJ.
static func wolf_defeated() -> void:
	var d := wolf_def()
	if not d.is_empty() and state(d["id"]) == "active" and wolf_step(d["id"]) == 1:
		_set_step(d["id"], 2)


## Le loup vaincu au 2e combat (dungeon.gd) : objectif rempli.
static func wolf_boss_slain() -> bool:
	var d := wolf_def()
	if d.is_empty() or state(d["id"]) != "active" or wolf_step(d["id"]) != 4:
		return false
	Settings.side_quests[d["id"]]["state"] = "done"
	return true


## Dialogue : le PNJ a entendu le récit de la défaite (étape 2 -> 3 : chercher les fragments).
static func wolf_go_parts(id: String) -> void:
	if wolf_step(id) == 2:
		_set_step(id, 3)


## Fragment examiné (quest_spot.gd, id « nq_loup#2 ») : le morceau de recette ; les trois réunis : la recette.
static func examine_part(spot_id: String, p) -> String:
	var parts := spot_id.split("#")
	var id := parts[0]
	var i := int(parts[1])
	if state(id) != "active" or wolf_step(id) != 3 or wolf_parts(id).has(i):
		return ""
	var got: Array = wolf_parts(id).duplicate()
	got.append(i)
	Settings.side_quests[id]["parts"] = got
	Items.add(p, "silver_recipe_%d" % i, 1)
	if got.size() >= 3:
		for j in [1, 2, 3]:
			Items.add(p, "silver_recipe_%d" % j, -1)
		Items.add(p, "silver_recipe", 1)
		return "Les trois morceaux s'assemblent : la RECETTE DES BALLES EN ARGENT est complète !\nRapporte-la à %s." % _cap(String(def(id)["npc"]))
	return "Fragment %d / 3 de la recette des balles en argent." % got.size()


## Recette rapportée : le PNJ la garde, la recette des balles en argent est débloquée à la sphère.
static func wolf_give_recipe(id: String, p) -> bool:
	if wolf_step(id) != 3 or Items.count(p, "silver_recipe") < 1:
		return false
	Items.add(p, "silver_recipe", -1)
	Settings.unlocks["silver_bullet"] = true
	_set_step(id, 4)
	return true


static func wolf_track(id: String, p) -> String:
	var d := def(id)
	var npc := _cap(String(d["npc"]))
	var st := state(id)
	var lines: Array[String] = []
	if st == "done":
		return "✔ Le Grand méchant loup est vaincu\n▸ Retourne voir %s%s" % [npc, where(p, npc_pos(d))]
	match wolf_step(id):
		1:
			lines.append("▸ Va à l'antre du Grand méchant loup%s" % where(p, spot_pos(d)))
		2:
			lines.append("✔ Le loup est invulnérable aux balles ordinaires...")
			lines.append("▸ Retourne voir %s%s" % [npc, where(p, npc_pos(d))])
		3:
			var got := wolf_parts(id)
			if p != null and Items.count(p, "silver_recipe") > 0:
				lines.append("✔ Recette des balles en argent reconstituée")
				lines.append("▸ Rapporte-la à %s%s" % [npc, where(p, npc_pos(d))])
			else:
				lines.append("▸ Trouver les fragments de la recette   %d / 3" % got.size())
				for i in [1, 2, 3]:
					if not got.has(i):
						lines.append("   · %s%s" % [_cap(String(AD.V["wq.part%d_name" % i])), where(p, part_pos(i))])
		4:
			var have := Items.count(p, "silver_bullet") if p else 0
			var q := int(d["qty"])
			lines.append("%s Fabriquer des balles en argent (sphère, CRÉATION)   %d / %d" % ["✔" if have >= q else "▸", mini(have, q), q])
			lines.append("%s Vaincre le Grand méchant loup dans son antre%s" % ["▸" if have >= q else "·", where(p, spot_pos(d)) if have >= q else ""])
	return "\n".join(lines)


static func pages(txt: String) -> Array:
	return Array(txt.split("|", false))


static func rewards_text(d: Dictionary) -> String:
	var t := "+%d réputation · +%d XP" % [int(d["rep"]), int(d["xp"])]
	for rw in d.get("rewards", []):
		t += " · %s ×%d" % [String(Items.LIST.get(rw[0], {}).get("name", rw[0])), int(rw[1])]
	return t


static func _cap(s: String) -> String:
	var l := s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)


static func _hud():
	var sc = (Engine.get_main_loop() as SceneTree).current_scene
	if sc and sc.get("players") and not sc.players.is_empty():
		return sc.players[0].get("hud")
	return null

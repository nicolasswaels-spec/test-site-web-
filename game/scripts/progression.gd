extends RefCounted
## Progression du personnage dans l'aventure : réputation (Settings.reputation), expérience
## (Settings.xp) et chats mousse tués (Settings.moss_kills). Règles : classeur de l'aventure
## (onglets Personnage, Réputation, Monstres, Créatures pacifiques).
##  - rang de réputation explicite (Settings.rep_rank, index dans AD.REPUTATION) : la réputation est
##    bornée entre le seuil du rang actuel et celui du rang suivant ; pour passer au rang suivant il faut
##    être au maximum PUIS faire l'offrande de passage à la sphère (AD.RANKUPS) ; rep.rank_cap = rang
##    maximum atteignable pour l'instant ;
##  - réserve (Settings.rep_reserve) : la réputation des défis au-delà du maximum est gardée et versée
##    au passage au rang suivant (les autres gains, eux, sont perdus au-delà du maximum) ;
##  - expérience plafonnée de même au niveau max actuel (player.level_cap) ;
##  - chat mousse tué : -moss.rep_loss, puis -1 de plus tous les moss.rep_loss_step tués ;
##  - mort : -rep.death_loss (20 %) de la réputation TOTALE du rang en cours (INCONNU 0 -> 100 : -20,
##    même si l'on n'en a que 50), sans descendre sous 0.

const AD = preload("res://scripts/adventure_data.gd")


## Rang actuel (index dans AD.REPUTATION).
static func rank() -> int:
	return clampi(Settings.rep_rank, 0, AD.REPUTATION.size() - 1)


## Réputation minimale (seuil du rang actuel) et maximale (seuil du rang suivant).
static func rep_min() -> int:
	return int(AD.REPUTATION[rank()][1])


static func rep_max() -> int:
	var r := rank()
	if r + 1 < AD.REPUTATION.size():
		return int(AD.REPUTATION[r + 1][1])
	return 1 << 30


## Ajoute (ou retire) de la réputation, bornée au rang actuel. Renvoie la variation réelle.
static func add_rep(n: int) -> int:
	var before: int = Settings.reputation
	Settings.reputation = clampi(before + n, rep_min(), rep_max())
	if Settings.reputation > before:   # défi RENOMMÉE : réputation gagnée
		Settings.counters["rep_earned"] = int(Settings.counters.get("rep_earned", 0)) + Settings.reputation - before
	return Settings.reputation - before


## Gain de défi : ce qui dépasse le maximum est mis en réserve. Renvoie [ajouté, mis en réserve].
static func add_rep_reserve(n: int) -> Array:
	var added := add_rep(n)
	var kept := maxi(0, n - added)
	Settings.rep_reserve += kept
	if kept > 0:
		Settings.counters["rep_earned"] = int(Settings.counters.get("rep_earned", 0)) + kept
	return [added, kept]


## Nom du rang suivant ("" si aucun ou s'il n'est pas encore atteignable).
static func next_rank_name() -> String:
	var r := rank()
	if r + 1 >= AD.REPUTATION.size() or r + 1 >= int(AD.V["rep.rank_cap"]):
		return ""
	return AD.REPUTATION[r + 1][0]


## Réputation au maximum du rang : le passage est proposé à la sphère.
static func rank_full() -> bool:
	return Settings.reputation >= rep_max()


## Coût du passage au rang suivant ({} si aucun).
static func rankup_cost() -> Dictionary:
	var n := next_rank_name()
	return AD.RANKUPS.get(n, {}) if n != "" else {}


## Offrande de passage : paie le coût, rang suivant, puis verse la réserve des défis.
static func rank_up(p) -> bool:
	var cost := rankup_cost()
	if cost.is_empty() or not rank_full():
		return false
	var Items = load("res://scripts/items.gd")
	for k in cost:
		if Items.count(p, k) < int(cost[k]):
			return false
	for k in cost:
		Items.add(p, k, -int(cost[k]))
	Settings.rep_rank = rank() + 1
	var r: int = Settings.rep_reserve
	Settings.rep_reserve = 0
	var got := add_rep(r)
	Settings.rep_reserve = r - got
	return true


## Niveau maximum actuel : celui de départ, relevé par les récompenses des rangs atteints.
static func level_cap() -> int:
	var cap := int(AD.V["player.level_cap"])
	for i in range(1, rank() + 1):
		var rw: Dictionary = AD.RANK_REWARDS.get(AD.REPUTATION[i][0], {})
		cap = maxi(cap, int(rw.get("level_cap", 0)))
	return cap


## Palier d'améliorations d'armes débloqué par les rangs atteints (0 : aucun).
static func upgrade_tier() -> int:
	var t := 0
	for i in range(1, rank() + 1):
		t = maxi(t, int(AD.RANK_REWARDS.get(AD.REPUTATION[i][0], {}).get("upgrade_tier", 0)))
	return t


## Texte des récompenses d'un passage au rang « name » (confirmation de l'offrande).
static func rank_rewards_text(name: String) -> String:
	var rw: Dictionary = AD.RANK_REWARDS.get(name, {})
	var parts: Array[String] = []
	if int(rw.get("level_cap", 0)) > level_cap():
		parts.append("• Niveau d'expérience maximum : %d" % int(rw["level_cap"]))
	if int(rw.get("upgrade_tier", 0)) > upgrade_tier():
		parts.append("• Améliorations d'armes de niveau %d débloquées" % int(rw["upgrade_tier"]))
	var nq: Array[String] = []
	for d in AD.NPC_QUESTS:   # quêtes d'habitants ouvertes par ce rang (ex. « Rallumer la flamme » : Balthazar l'armurier)
		var pre: Array = d.get("prereq", [])
		if String(d.get("rank", "")).to_upper() == name.to_upper() and pre.filter(func(q): return String(q).begins_with("nq_")).is_empty():
			var l := String(d["name"]).to_lower()
			nq.append("%s (%s)" % [l.substr(0, 1).to_upper() + l.substr(1), String(d["npc"]).to_lower()])
	if not nq.is_empty():
		parts.append("• Nouvelles quêtes : " + ", ".join(nq.slice(0, 3)) + (" et %d autres" % (nq.size() - 3) if nq.size() > 3 else ""))
	return "\n".join(parts)


static func xp_max() -> int:
	var cap := level_cap()
	var total := 0
	for i in mini(cap, AD.XP_LEVELS.size()):
		total += int(AD.XP_LEVELS[i])
	return total


static func add_xp(n: int) -> int:
	var before: int = Settings.xp
	var lv_before := level()
	Settings.xp = clampi(before + n, 0, xp_max())
	_announce_level_quests(lv_before, level())
	if n > 0 and Settings.companion >= 0:   # le compagnon gagne autant d'expérience (pets.gd), même au plafond de rang
		var hud = null
		var sc = (Engine.get_main_loop() as SceneTree).current_scene
		if sc and sc.get("players") and not sc.players.is_empty():
			hud = sc.players[0].get("hud")
		load("res://scripts/pets.gd").on_player_xp(n, hud)
	return Settings.xp - before


## Une quête de la sphère à niveau minimum (Le chant des sphères, niveau 10) devient disponible : annonce.
static func _announce_level_quests(lv_before: int, lv_now: int) -> void:
	if lv_now <= lv_before:
		return
	for d in AD.SIDE_QUESTS:
		var m := int(d.get("min_lv", 0))
		if m > lv_before and m <= lv_now and side_state(d["id"]) == "" and main_gate(d["id"]) == "":
			var sc = (Engine.get_main_loop() as SceneTree).current_scene
			if sc and sc.get("players") and not sc.players.is_empty() and sc.players[0].get("hud"):
				sc.players[0].hud.show_center("LA SPHÈRE T'APPELLE", "Niveau %d : nouvelle quête à la sphère (onglet QUÊTES)\n« %s »" % [m, String(d["name"])], 5.0)


## Niveau actuel du personnage.
static func level() -> int:
	return int(level_info()[0])


## Part de l'XP gardée selon l'écart de niveau (monstre − joueur) : 100 % jusqu'à xp.gap.free niveaux d'écart,
## puis −xp.gap.below_step (monstre plus faible) ou −xp.gap.above_step (plus fort) par niveau, jamais sous xp.gap.min.
static func xp_gap_mult(monster_lv: int, player_lv := -1) -> float:
	if player_lv < 0:
		player_lv = level()
	var d := monster_lv - player_lv
	var over := absi(d) - int(AD.V["xp.gap.free"])
	if over <= 0:
		return 1.0
	var step := float(AD.V["xp.gap.below_step"]) if d < 0 else float(AD.V["xp.gap.above_step"])
	return maxf(float(AD.V["xp.gap.min"]), 1.0 - step * over)


## XP d'un monstre tué (classeur, onglet Monstres) : type (xp.<kind>.base / per_level) × niveau × écart de niveau.
## kind : bramble, champi, wolf, boar, alpha.
static func kill_xp(kind: String, monster_lv: int, player_lv := -1) -> int:
	var base := floori(float(AD.V["xp.%s.base" % kind]) + float(AD.V["xp.%s.per_level" % kind]) * maxi(0, monster_lv - 1))
	return maxi(int(AD.V["xp.min"]), floori(base * xp_gap_mult(monster_lv, player_lv)))


## [niveau, expérience dans ce niveau, expérience pour le suivant, bloqué ?]
static func level_info() -> Array:
	var xp: int = Settings.xp
	var lv := 1
	var cap := level_cap()
	for need in AD.XP_LEVELS:
		if lv >= cap or xp < int(need):
			var blocked: bool = lv >= cap and xp >= int(need)
			return [lv, mini(xp, int(need)), int(need), blocked]
		xp -= int(need)
		lv += 1
	return [lv, 0, 0, true]


## Réputation perdue pour le prochain chat mousse tué (et compte le meurtre).
static func moss_killed() -> int:
	var step: int = maxi(1, int(AD.V["moss.rep_loss_step"]))
	var loss := int(AD.V["moss.rep_loss"]) + Settings.moss_kills / step
	Settings.moss_kills += 1
	return -add_rep(-loss)


## Mort : retire rep.death_loss × (réputation totale du rang en cours). Renvoie la perte réelle.
static func death_penalty() -> int:
	var r := rank()
	var a: int = AD.REPUTATION[r][1]
	var b: int = AD.REPUTATION[r + 1][1] if r + 1 < AD.REPUTATION.size() else a * 2
	var loss := int(round((b - a) * float(AD.V["rep.death_loss"])))
	return -add_rep(-loss)


# ------------------------------------------------------------------ défis (interface DÉFIS de la sphère)
## Logique dans challenges.gd (étapes, permanents / hebdomadaires) ; ces fonctions gardent l'ancienne interface
## (quête, étape 6 : « À bas les Ronceux »).

static func challenge_def(id: String) -> Dictionary:
	return load("res://scripts/challenges.gd").def(id)


## Débloque les défis (tous les permanents commencent maintenant).
static func unlock_challenge(_id: String) -> void:
	load("res://scripts/challenges.gd").unlock_all()


## Avancement de l'étape en cours : [fait, objectif].
static func challenge_progress(id: String) -> Array:
	return load("res://scripts/challenges.gd").progress(id)


static func challenge_done(id: String) -> bool:
	return load("res://scripts/challenges.gd").done(id)


## Vrai dès que la 1re étape est validée.
static func challenge_claimed(id: String) -> bool:
	return load("res://scripts/challenges.gd").tier(id) >= 1


## VALIDER l'étape en cours : [réputation ajoutée, mise en réserve, XP] ou [].
static func claim_challenge(id: String) -> Array:
	return load("res://scripts/challenges.gd").claim(id)


# ------------------------------------------------------------------ quêtes secondaires (onglet QUÊTES de la sphère)
## Settings.side_quests : id -> {state} ; « active » (acceptée), « done » (objectif rempli), « claimed » (validée).

static func side_def(id: String) -> Dictionary:
	for d in AD.SIDE_QUESTS + AD.NPC_QUESTS:   # quêtes de la sphère et quêtes des habitants (npc_quests.gd)
		if d["id"] == id:
			return d
	return {}


static func side_state(id: String) -> String:
	return String(Settings.side_quests.get(id, {}).get("state", ""))


## Verrou de la quête principale (classeur : quest.gate.<id> = étape, quest.lvl.<id> = niveau) :
## "" si la quête est débloquée, sinon la raison à afficher.
static func main_gate(id: String) -> String:
	var st := int(AD.V.get("quest.gate." + id, 0))
	if st > 0 and Settings.main_step < st:
		return "La quête principale doit d'abord t'y mener (étape %d du chapitre 1)." % st
	var lv := int(AD.V.get("quest.lvl." + id, 0))
	if lv > 0 and level() < lv:
		return "Il faut être au moins niveau %d (tu es niveau %d)." % [lv, level()]
	return ""


## Accepter : la quête devient active et son objet est donné (ex. une clé de ronce).
static func accept_side(id: String, p) -> bool:
	var d := side_def(id)
	if d.is_empty() or side_state(id) != "" or level() < int(d.get("min_lv", 0)) or main_gate(id) != "":   # niveau minimum, étape de la quête principale
		return false
	Settings.side_quests[id] = {"state": "active"}
	if String(d.get("item", "")) != "" and int(d.get("item_n", 0)) > 0 and p != null:
		load("res://scripts/items.gd").add(p, d["item"], int(d["item_n"]))
	return true


## Valider (objectif rempli) : réputation (au-delà du maximum : réserve) et expérience. [rep versée, rep en réserve, xp].
static func claim_side(id: String, p = null) -> Array:
	var d := side_def(id)
	if d.is_empty() or side_state(id) != "done":
		return []
	Settings.side_quests[id]["state"] = "claimed"
	Settings.counters["quests"] = int(Settings.counters.get("quests", 0)) + 1   # défi AVENTURIER
	# objets en récompense (ex. 5 ronces, 1 cœur de ronce, 1 épine maîtresse)
	if p != null:
		var It = load("res://scripts/items.gd")
		for rw in d.get("rewards", []):
			It.add(p, rw[0], int(rw[1]))
			if p.get("hud") and p.hud:
				p.hud.loot_toast(rw[0], int(rw[1]))
	var r := add_rep_reserve(int(d["rep"]))
	return [r[0], r[1], add_xp(int(d["xp"]))]


# ------------------------------------------------------------------ caractéristiques (onglet PERSONNAGE)
## Settings.stat_points : élément -> points investis. Un « palier » = un +1 de l'effet ; son coût en points
## augmente avec les paliers déjà obtenus (AD.STAT_COSTS, comme les paliers de Dofus).

static func stat_def(id: String) -> Dictionary:
	for d in AD.STATS:
		if d["id"] == id:
			return d
	return {}


## Coût (en points) du prochain palier quand on en a déjà « tiers ».
static func stat_cost(id: String, tiers: int) -> int:
	var c := 1
	for st in AD.STAT_COSTS.get(id, [[0, 1]]):
		if tiers >= int(st[0]):
			c = int(st[1])
	return c


## Paliers obtenus avec « pts » points investis.
static func stat_tiers(id: String, pts := -1) -> int:
	var left: int = Settings.stat_points.get(id, 0) if pts < 0 else pts
	var t := 0
	while left >= stat_cost(id, t):
		left -= stat_cost(id, t)
		t += 1
	return t


## Bonus de l'élément (PV, ou fraction : 0,05 = +5 %).
## PV maximum gagnés avec les niveaux (stats.hp_per_level par niveau au-delà du 1er).
static func level_hp() -> float:
	return (level_info()[0] - 1) * float(AD.V.get("stats.hp_per_level", 0.0))


static func stat_bonus(id: String) -> float:
	return (stat_tiers(id) + equip_tiers(id)) * float(stat_def(id).get("value", 0.0))


## Paliers d'élément apportés par l'équipement (caractéristiques st_fire, st_earth, st_air, st_water).
static func equip_tiers(id: String) -> int:
	return int(load("res://scripts/equipment.gd").stat("st_" + id))


static func points_total() -> int:
	return (level_info()[0] - 1) * int(AD.V["stats.points_per_level"])


static func points_spent() -> int:
	var n := 0
	for k in Settings.stat_points:
		n += int(Settings.stat_points[k])
	return n


static func points_free() -> int:
	return points_total() - points_spent()


## Chance de coup critique : base + équipements (COUP CRITIQUE, en %).
static func crit_chance() -> float:
	return float(AD.V["stats.crit_base"]) + load("res://scripts/equipment.gd").stat("crit") / 100.0


## Multiplicateur d'un coup critique : base (stats.crit_mult, 150 %) × (100 % + PRÉCISION (air) + équipements
## (DÉGÂTS CRITIQUES, en %)). Ex. 100 % de PRÉCISION et 100 % d'objets : 150 % × 300 % = × 4,5.
static func crit_mult() -> float:
	return float(AD.V["stats.crit_mult"]) * (1.0 + stat_bonus("air") + load("res://scripts/equipment.gd").stat("crit_dmg") / 100.0)


static func damage_mult() -> float:
	return 1.0 + stat_bonus("earth")


static func loot_mult() -> float:
	var Eq = load("res://scripts/equipment.gd")
	return 1.0 + stat_bonus("water") + Eq.stat("loot") / 100.0   # CHANCE (eau) + équipement


## Taux d'obtention réel (avec la CHANCE) : peut dépasser 1 (100 %).
static func drop_rate(base: float) -> float:
	return base * loot_mult()


## Nombre d'obtentions pour un taux (ex. 1,10 = 1 sûr + 10 % d'un 2e ; 3,0 = 3 sûrs).
static func roll_drops(rate: float) -> int:
	var n := int(floor(rate))
	if randf() < rate - n:
		n += 1
	return n


# ------------------------------------------------------------------ améliorations d'armes
## Settings.weapon_upg : branche -> niveau atteint.

static func upgrade_level(branch: String) -> int:
	return int(Settings.weapon_upg.get(branch, 0))


## Entrée du prochain niveau d'une branche ({} : maximum atteint).
static func upgrade_next(branch: String) -> Dictionary:
	for u in AD.WEAPON_UPGRADES:
		if u["id"] == branch and int(u["level"]) == upgrade_level(branch) + 1:
			return u
	return {}


## Effet cumulé des niveaux obtenus d'une branche.
static func upgrade_value(branch: String) -> float:
	var v := 0.0
	for u in AD.WEAPON_UPGRADES:
		if u["id"] == branch and int(u["level"]) <= upgrade_level(branch):
			v += float(u["value"])
	return v


## Pourquoi on ne peut pas encore acheter ce niveau ("" : possible, ressources à part).
static func upgrade_lock(u: Dictionary) -> String:
	if u.is_empty():
		return "Niveau maximum"
	var need := 0
	for i in AD.REPUTATION.size():
		if AD.REPUTATION[i][0] == u["rank"]:
			need = i
	if rank() < need or (String(u.get("weapon", "")) != "shock" and upgrade_tier() < int(u["level"])):   # onde de choc : seul le rang compte
		return "réputation niveau %d (%s)" % [need + 1, String(u["rank"]).to_lower()]
	var q := String(u["quest"])
	if q != "" and not quest_ok(q):
		var l := q.to_lower()
		var qn := q
		for d in AD.NPC_QUESTS:
			if d["id"] == q:
				qn = String(d["name"])
		l = qn.to_lower()
		return "Valider la quête « %s »" % (l.substr(0, 1).to_upper() + l.substr(1))
	if u["id"] == "flame" and flame_pet() < 0:
		return "Un chat mousse capturé de niveau %d minimum (il rejoint la flamme)" % int(AD.V["flame.pet_lv"])
	return ""


## FLAMME RANIMÉE : chat mousse capturé d'au moins flame.pet_lv niveaux (le moins avancé qui convient), -1 sinon.
static func flame_pet() -> int:
	var best := -1
	var best_lv := 99999
	for pt in Settings.pets:
		var lv := int(pt.get("lv", 1))
		if pt["sp"] == "moss" and lv >= int(AD.V["flame.pet_lv"]) and lv < best_lv:
			best = int(pt["id"])
			best_lv = lv
	return best


## Quête requise remplie : quête secondaire ou quête d'habitant (id ou nom) validée, sinon quête nommée terminée.
static func quest_ok(q: String) -> bool:
	for d in AD.SIDE_QUESTS + AD.NPC_QUESTS:
		if d["id"] == q or String(d["name"]).to_upper() == q.to_upper():
			return side_state(d["id"]) == "claimed"
	return Settings.quests_done.has(q)


## Branches dont le niveau 1 est accessible dès le rang VOYAGEUR (étape 9 : toutes au niveau 1).
static func tier1_branches() -> Array:
	var out := []
	for u in AD.WEAPON_UPGRADES:
		if int(u["level"]) != 1:
			continue
		var need := 0
		for i in AD.REPUTATION.size():
			if AD.REPUTATION[i][0] == u["rank"]:
				need = i
		if need <= 1 and not out.has(u["id"]):
			out.append(u["id"])
	return out


## Nombre de branches de tier1_branches() au niveau 1 ou plus.
static func tier1_done() -> int:
	var n := 0
	for b in tier1_branches():
		if upgrade_level(b) >= 1:
			n += 1
	return n


static func upgrade_affordable(p, u: Dictionary) -> bool:
	var Items = load("res://scripts/items.gd")
	for k in u.get("cost", {}):
		if Items.count(p, k) < int(u["cost"][k]):
			return false
	return true


static func buy_upgrade(p, u: Dictionary) -> bool:
	if upgrade_lock(u) != "" or not upgrade_affordable(p, u):
		return false
	var Items = load("res://scripts/items.gd")
	for k in u["cost"]:
		Items.add(p, k, -int(u["cost"][k]))
	Settings.weapon_upg[u["id"]] = int(u["level"])
	if u["id"] == "flame":   # le chat mousse rejoint la flamme ; le pistolet retrouve son cristal bleuté
		load("res://scripts/pets.gd").release(flame_pet())
		Settings.pistol_flame = true
		if p != null and p.has_method("rekindle_pistol"):
			p.rekindle_pistol()
	for a in AD.AMMO:   # munition débloquée par cette branche (balles en argent) : recette de la sphère
		if String(a.get("upgrade", "")) == u["id"] and a["item"] != "":
			Settings.unlocks[a["item"]] = true
	return true

extends RefCounted
## DÉFIS de la sphère (classeur, onglet Défis -> AD.CHALLENGES) : chaque défi a une ou plusieurs ÉTAPES
## (objectif, réputation, expérience). On VALIDE l'étape en cours à la sphère (interface DÉFIS) : récompense, puis
## l'étape suivante. Deux catégories :
##  - « permanent » : débloqués tous ensemble par la quête (étape 6) ; compteurs cumulés depuis ce moment ;
##  - « hebdo » : mini-jeu de défense, une étape, remis à zéro chaque lundi (UTC). Les exploits de la semaine sont
##    notés par le mini-jeu (main.gd, Settings.world_mode = false) dans user://defis_semaine.cfg, lu par l'aventure.
## État : Settings.challenges[id] = {tier: étapes validées, start: compteur au déblocage} (permanent) ou
## {tier, week} (hebdo). Compteurs : Settings.counters (« compteurs » dans la sauvegarde).

const AD = preload("res://scripts/adventure_data.gd")
const WEEK_FILE := "user://defis_semaine.cfg"
const FIRST := "a_bas_ronceux"   # défi de la quête (étape 6)


static func def(id: String) -> Dictionary:
	for c in AD.CHALLENGES:
		if c["id"] == id:
			return c
	return {}


static func defs(cat: String) -> Array:
	var out := []
	for c in AD.CHALLENGES:
		if c["cat"] == cat:
			out.append(c)
	return out


## Défis débloqués (par la quête) ?
static func unlocked() -> bool:
	return Settings.challenges.has(FIRST)


## Débloque tous les défis permanents (chacun compte à partir de maintenant).
static func unlock_all() -> void:
	for c in defs("permanent"):
		if not Settings.challenges.has(c["id"]):
			Settings.challenges[c["id"]] = {"tier": 0, "start": counter(c["type"])}


# ------------------------------------------------------------------ compteurs

static func count(key: String) -> int:
	return int(Settings.counters.get(key, 0))


static func add(key: String, n := 1) -> void:
	Settings.counters[key] = count(key) + n


## Monstre vaincu (créatures, _die) : kind = bramble / champignard / wolf / boar / alpha ; variante (0 : aucune).
static func on_kill(kind: String, variant := 0) -> void:
	add("kill." + kind)
	if variant > 0:
		add("kill.%s.v%d" % [kind, variant])
	add("kill.all")
	load("res://scripts/npc_quests.gd").on_kill(kind, variant)   # quêtes des habitants


static func rare_count() -> int:
	var n := 0
	for k in String(AD.V.get("chal.rare_kinds", "")).split(","):
		if k.strip_edges() != "":
			n += count("kill." + k.strip_edges())
	return n


## Valeur du compteur d'un type d'objectif permanent.
static func counter(type: String) -> int:
	match type:
		"kill_bramble":
			return Settings.bramble_kills   # compteur historique (quête, anciennes sauvegardes)
		"kill_all":
			return count("kill.all")
		"kill_rare":
			return rare_count()
		"challenges":
			return count("chal_claimed")
		"reputation":
			return count("rep_earned")
		"quests":
			return count("quests")
	if type.begins_with("kill_"):
		return count("kill." + type.substr(5))
	return 0


# ------------------------------------------------------------------ semaine (défis hebdomadaires)

## Numéro de la semaine (lundi 00:00 UTC) depuis 1970.
static func week_id(t: float = -1.0) -> int:
	var now := t if t >= 0.0 else Time.get_unix_time_from_system()
	return int(floor((now / 86400.0 + 3.0) / 7.0))   # 1er janvier 1970 : un jeudi


## Temps avant le renouvellement (texte « 3 j 4 h »).
static func reset_text() -> String:
	var now := Time.get_unix_time_from_system()
	var next := ((week_id(now) + 1) * 7.0 - 3.0) * 86400.0
	var s := int(next - now)
	if s >= 86400:
		return "%d j %d h" % [s / 86400, (s % 86400) / 3600]
	return "%d h %d min" % [s / 3600, (s % 3600) / 60]


## Exploits du mini-jeu cette semaine : {zone1, zone2, zone3, sky : bool, endless : s, speed : s (0 : jamais)}.
static func week_log() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(WEEK_FILE) != OK or int(cf.get_value("semaine", "id", -1)) != week_id():
		return {}
	return cf.get_value("semaine", "exploits", {})


static func _save_week(d: Dictionary) -> void:
	var cf := ConfigFile.new()
	cf.set_value("semaine", "id", week_id())
	cf.set_value("semaine", "exploits", d)
	cf.save(WEEK_FILE)


## Mini-jeu : défense terminée (zone1 / zone2 / zone3 / sky).
static func record_def(flag: String) -> void:
	if Settings.test_mode:
		return
	var d := week_log()
	d[flag] = true
	_save_week(d)


## Mini-jeu : temps tenu en défense sans fin (garde le meilleur de la semaine).
static func record_endless(sec: float) -> void:
	if Settings.test_mode:
		return
	var d := week_log()
	if sec > float(d.get("endless", 0.0)):
		d["endless"] = sec
		_save_week(d)


## Mini-jeu : les 4 défenses terminées en sec secondes (garde le meilleur temps de la semaine).
static func record_speed(sec: float) -> void:
	if Settings.test_mode:
		return
	var d := week_log()
	if float(d.get("speed", 0.0)) <= 0.0 or sec < float(d["speed"]):
		d["speed"] = sec
		_save_week(d)


# ------------------------------------------------------------------ état et avancement

## État d'un défi (anciennes sauvegardes converties, hebdomadaires remis à zéro au changement de semaine).
static func state(id: String) -> Dictionary:
	var c := def(id)
	if c.is_empty():
		return {}
	if c["cat"] == "hebdo":
		var st: Dictionary = Settings.challenges.get(id, {})
		if int(st.get("week", -1)) != week_id():
			st = {"tier": 0, "week": week_id()}
			if unlocked():
				Settings.challenges[id] = st
		return st
	var st: Dictionary = Settings.challenges.get(id, {})
	if st.has("state") and not st.has("tier"):   # ancien format : {state: active / claimed, start}
		st = {"tier": 1 if st["state"] == "claimed" else 0, "start": int(st.get("start", 0))}
		Settings.challenges[id] = st
	return st


static func tier(id: String) -> int:
	return int(state(id).get("tier", 0))


static func n_tiers(id: String) -> int:
	return def(id).get("tiers", []).size()


static func finished(id: String) -> bool:
	return tier(id) >= n_tiers(id)


## Étape en cours (la dernière si tout est fini).
static func cur(id: String) -> Dictionary:
	var t: Array = def(id).get("tiers", [])
	if t.is_empty():
		return {}
	return t[mini(tier(id), t.size() - 1)]


## Avancement de l'étape en cours : [fait, objectif] (temps en secondes pour def_endless, minutes pour def_speed).
static func progress(id: String) -> Array:
	var c := def(id)
	var st := state(id)
	if c.is_empty() or st.is_empty():
		return [0, 1]
	var goal := int(cur(id)["goal"])
	if finished(id):
		return [goal, goal]
	var have := 0
	if c["cat"] == "hebdo":
		var w := week_log()
		match String(c["type"]):
			"def_zone1":
				have = 1 if w.get("zone1", false) else 0
			"def_zone2":
				have = 1 if w.get("zone2", false) else 0
			"def_zone3":
				have = 1 if w.get("zone3", false) else 0
			"def_sky":
				have = 1 if w.get("sky", false) else 0
			"def_endless":
				have = int(float(w.get("endless", 0.0)))
			"def_speed":
				var best := float(w.get("speed", 0.0))
				have = goal if best > 0.0 and best <= goal * 60.0 else 0
	else:
		have = counter(c["type"]) - int(st.get("start", 0))
	return [clampi(have, 0, goal), goal]


static func done(id: String) -> bool:
	if finished(id) or state(id).is_empty():
		return false
	var pr := progress(id)
	return pr[0] >= pr[1]


## Texte de l'étape en cours (« Vaincre 50 Ronceux »).
static func desc(id: String) -> String:
	var t := cur(id)
	if t.is_empty():
		return ""
	var d := String(t["desc"])
	return d % int(t["goal"]) if d.contains("%d") else d


## VALIDER l'étape en cours : [réputation ajoutée, mise en réserve, XP] ou [].
static func claim(id: String) -> Array:
	if not done(id):
		return []
	var t := cur(id)
	var st := state(id)
	st["tier"] = int(st.get("tier", 0)) + 1
	Settings.challenges[id] = st
	if String(def(id)["type"]) != "challenges":
		add("chal_claimed")
	var Prog = load("res://scripts/progression.gd")
	var r: Array = Prog.add_rep_reserve(int(t["rep"]))
	return [r[0], r[1], Prog.add_xp(int(t["xp"]))]


## XP de l'étape en cours qui serait perdue en la validant maintenant (plafond d'XP du rang) : [perdue, totale].
static func xp_loss(id: String) -> Array:
	var t := cur(id)
	if t.is_empty() or finished(id):
		return [0, 0]
	var Prog = load("res://scripts/progression.gd")
	var n := int(t["xp"])
	var room: int = maxi(0, int(Prog.xp_max()) - Settings.xp)
	return [maxi(0, n - room), n]


## Nombre d'étapes prêtes à valider (pastille sur le bouton DÉFIS).
static func ready_count() -> int:
	if not unlocked():
		return 0
	var n := 0
	for c in AD.CHALLENGES:
		if done(c["id"]):
			n += 1
	return n

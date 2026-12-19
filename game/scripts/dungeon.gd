extends Node
## Donjons (classeur, onglet « Donjon ») : un seul contrôleur (main.dungeon_ctl), un donjon actif à la fois (did).
##  - « ronce » : LE DOMAINE DE LA RONCE (Ronceux, maître : Ronceux alpha) — détaillé ci-dessous ;
##  - « boar » : LA BAUGE DU GRAND SANGLIER (sangliers, clé de la bauge, réglages dg_boar.*) ;
##  - « champi » : LA CHAMPIGNONNIÈRE PROFONDE (champignards par groupes, clé mycélienne, dg_champi.*) ;
##  - « sylvan » : LE CŒUR DE LA SOUCHE (arbres anciens, clé de la souche, dg_sylvan.*) ;
##  - « imp » : LA FOURNAISE DES DIABLOTINS (diablotins, clé du soufre, dg_imp.*) ;
##  - « wolf » : L'ANTRE DU GRAND MÉCHANT LOUP (quête « Sauver les villageois », sans clé, une seule salle : PLAN_LAIR).
##    1re rencontre : le loup est invulnérable, enrage et nous tue (mort scénarisée : main.scripted_death, pas de
##    perte de réputation) ; 2e rencontre (balles en argent) : vulnérable, appelle des loups.
## Entrées : lieux « dg_gate » de pois.gd (sauf la ronce : arche du Grand Arbre Mort). Ambiance : THEMES.
## Progression : Settings.dungeon_run (ronce, clé de sauvegarde historique) et Settings.dungeon_runs[id] (autres).
## --- Domaine de la ronce :
##  - Entrée : une arche de ronces au portail rouge, près du Grand Arbre Mort (pois.gd, lieu « arbre ») ;
##    on y entre avec une CLÉ DE RONCE (consommée : dungeon.key_cost).
##  - Le donjon est construit loin du monde (ORIGIN) : un plan en grille (PLAN) de salles et de couloirs,
##    fermé par des murs de ronces de WALL_H m. world_stream.ground_y() renvoie le sol du donjon (floor_y)
##    tant qu'il existe : les créatures s'y déplacent comme dehors, les murs comptent comme de l'eau profonde.
##  - Salles fermées une à une (ROOMS) : chaque passage couloir / salle a une porte (KayKit wall_doorway).
##    On entre dans la salle suivante : ses portes se ferment, les Ronceux apparaissent UN PAR UN
##    (dungeon.per_room, un toutes les dungeon.spawn_delay s, niveau 1 dans la 1re salle ... 5 dans la 5e) ;
##    tous vaincus : seule la porte vers la salle suivante s'ouvre (celles de derrière restent fermées).
##  - Salle du maître : le RONCEUX ALPHA (creature_bramble.gd, alpha = true) ; pendant le combat, renforts :
##    un Ronceux niv. 1 après alpha.add_first s, puis un toutes les alpha.add_every s, niveau +1 à chaque fois
##    jusqu'à alpha.add_lv_max (puis toujours ce niveau) ; au plus alpha.adds_max en vie.
##  - Le maître vaincu : quête secondaire « Infiltrer le domaine des ronces » remplie, portail de sortie
##    au centre de sa salle ; les renforts se fanent. Portail de sortie aussi dans la salle d'entrée.
##  - Progression sauvegardée (Settings.dungeon_run = {cleared}) : mort ou sortie, on peut REPRENDRE
##    (sans clé, à la dernière salle libérée) ou RECOMMENCER (une clé). Maître vaincu : course terminée.

const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")
const Nature = preload("res://scripts/nature.gd")
const BrambleScript = preload("res://scripts/creature_bramble.gd")
const BeastScript = preload("res://scripts/creature_beast.gd")
const ChampiScript = preload("res://scripts/creature_champignard.gd")
const EdgeScript = preload("res://scripts/creature_edge.gd")   # arbre ancien, diablotin (donjons des bords de la zone 1)
const NQ = preload("res://scripts/npc_quests.gd")

const ORIGIN := Vector3(5000.0, 0.0, 5000.0)   # coin du plan (loin du monde : x > X_MIN)
const X_MIN := 4000.0
const FLOOR_Y := 0.0
const WALL_Y := -20.0                          # « sol » d'une case de mur (infranchissable pour les créatures)
const WALL_H := 6.0
## Définition des donjons : p = préfixe des réglages du classeur, key = clé d'entrée, quest = quête secondaire
## remplie par le maître, mob = monstres, mobs = nom au pluriel, lair = plan de l'antre (une salle).
const DEFS := {
	"ronce": {"p": "dungeon.", "key": "key_ronce", "quest": "infiltrer_ronce", "mob": "bramble", "mobs": "Ronceux",
		"place": "LE GRAND ARBRE MORT", "key_name": "CLÉ DE RONCE"},
	"boar": {"p": "dg_boar.", "key": "key_boar", "quest": "infiltrer_bauge", "mob": "boar", "mobs": "Sangliers",
		"place": "LE BOURBIER DES SANGLIERS", "key_name": "CLÉ DE LA BAUGE"},
	"champi": {"p": "dg_champi.", "key": "key_champi", "quest": "infiltrer_champi", "mob": "champi", "mobs": "Champignards",
		"place": "LA ZONE AUX CHAMPIGNONS", "key_name": "CLÉ MYCÉLIENNE"},
	"wolf": {"p": "dg_wolf.", "key": "", "quest": "", "mob": "wolf", "mobs": "Loups", "place": "LES COLLINES DES LOUPS",
		"key_name": "", "lair": true},
	# bords de la zone 1 (haut niveau) : le spectre des brumes n'a pas de donjon
	"sylvan": {"p": "dg_sylvan.", "key": "key_sylvan", "quest": "infiltrer_souche", "mob": "sylvan", "mobs": "Arbres anciens",
		"place": "LA LISIÈRE DES ANCIENS", "key_name": "CLÉ DE LA SOUCHE"},
	"imp": {"p": "dg_imp.", "key": "key_imp", "quest": "infiltrer_fournaise", "mob": "imp", "mobs": "Diablotins",
		"place": "LES CRÊTES DU SOUFRE", "key_name": "CLÉ DU SOUFRE"},
}
const IDS := ["ronce", "boar", "champi", "wolf", "sylvan", "imp"]
## Ambiance : lumières (salles, torches, flammes), fond / brouillard / ambiante, décor des murs.
const THEMES := {
	"ronce": {"room": Color(1.0, 0.25, 0.15), "hall": Color(1.0, 0.6, 0.4), "torch": Color(1.0, 0.55, 0.25), "flame": Color(1.0, 0.62, 0.22),
		"portal": Color(1.0, 0.55, 0.3), "bg": Color(0.025, 0.01, 0.02), "fog": Color(0.06, 0.035, 0.045), "amb": Color(0.42, 0.3, 0.36),
		"vine": Color(0.2, 0.08, 0.09), "thorn": Color(0.12, 0.04, 0.05), "glow": Color(0.6, 0.06, 0.03), "tiles": true, "banners": true},
	"boar": {"room": Color(1.0, 0.6, 0.25), "hall": Color(1.0, 0.75, 0.45), "torch": Color(1.0, 0.65, 0.3), "flame": Color(1.0, 0.7, 0.3),
		"portal": Color(1.0, 0.8, 0.35), "bg": Color(0.03, 0.02, 0.01), "fog": Color(0.07, 0.05, 0.03), "amb": Color(0.45, 0.36, 0.26),
		"vine": Color(0.3, 0.2, 0.1), "thorn": Color(0.26, 0.17, 0.08), "glow": Color(0.0, 0.0, 0.0), "tiles": false, "mud": true},
	"champi": {"room": Color(0.45, 0.4, 1.0), "hall": Color(0.4, 0.9, 1.0), "torch": Color(0.35, 0.9, 1.0), "flame": Color(0.45, 1.0, 0.95),
		"portal": Color(0.5, 0.95, 1.0), "bg": Color(0.015, 0.01, 0.03), "fog": Color(0.04, 0.03, 0.07), "amb": Color(0.32, 0.3, 0.45),
		"vine": Color(0.85, 0.82, 0.75), "thorn": Color(0.5, 0.3, 0.7), "glow": Color(0.3, 0.8, 1.0), "tiles": false, "shrooms": true},
	"wolf": {"room": Color(0.5, 0.65, 1.0), "hall": Color(0.6, 0.75, 1.0), "torch": Color(0.55, 0.7, 1.0), "flame": Color(0.7, 0.85, 1.0),
		"portal": Color(0.6, 0.8, 1.0), "bg": Color(0.01, 0.015, 0.03), "fog": Color(0.03, 0.04, 0.06), "amb": Color(0.3, 0.34, 0.45),
		"vine": Color(0.18, 0.16, 0.14), "thorn": Color(0.85, 0.82, 0.74), "glow": Color(0.0, 0.0, 0.0), "tiles": false, "bones": true},
	"sylvan": {"room": Color(1.0, 0.82, 0.35), "hall": Color(0.75, 1.0, 0.5), "torch": Color(1.0, 0.85, 0.4), "flame": Color(1.0, 0.9, 0.45),
		"portal": Color(0.9, 1.0, 0.5), "bg": Color(0.015, 0.025, 0.01), "fog": Color(0.05, 0.07, 0.03), "amb": Color(0.36, 0.42, 0.28),
		"vine": Color(0.32, 0.22, 0.12), "thorn": Color(0.24, 0.36, 0.12), "glow": Color(0.9, 0.75, 0.2), "tiles": false, "mud": true},
	"imp": {"room": Color(1.0, 0.25, 0.2), "hall": Color(0.45, 1.0, 0.35), "torch": Color(0.4, 1.0, 0.3), "flame": Color(0.5, 1.0, 0.35),
		"portal": Color(0.5, 1.0, 0.4), "bg": Color(0.03, 0.005, 0.005), "fog": Color(0.08, 0.02, 0.02), "amb": Color(0.45, 0.28, 0.26),
		"vine": Color(0.16, 0.05, 0.05), "thorn": Color(0.2, 0.06, 0.04), "glow": Color(0.35, 1.0, 0.25), "tiles": true, "bones": true},
}
## Antre du loup : entrée, un couloir, une grande salle fermée par une porte (la seule ouverture).
const PLAN_LAIR := [
	"######################",
	"#EEEE#################",
	"#EEEE.....BBBBBBBBB###",
	"#EEEE#####BBBBBBBBB###",
	"##########BBBBBBBBB###",
	"##########BBBBBBBBB###",
	"##########BBBBBBBBB###",
	"######################",
]
## # mur · . couloir · E entrée · 1 à 5 salles de Ronceux · B salle du maître
const PLAN := [
	"##############################",
	"#EEEE#####111111######222222##",
	"#EEEE.....111111......222222##",
	"#EEEE#####111111######222222##",
	"##########111111######222222##",
	"#########################.####",
	"#########################.####",
	"####444444######333333###.####",
	"####444444......333333....####",
	"####444444######333333########",
	"####444444######333333########",
	"######.#######################",
	"######.#######################",
	"##555555####BBBBBBBBBB########",
	"##555555....BBBBBBBBBB########",
	"##555555####BBBBBBBBBB########",
	"##555555####BBBBBBBBBB########",
	"############BBBBBBBBBB########",
	"##############################",
]

var main
var active := false
var did := "ronce"               # donjon actif (ou dernier construit)
var plan: Array = PLAN
var theme: Dictionary = THEMES["ronce"]
var phase := 2                   # antre du loup : 1 = 1re rencontre (invulnérable), 2 = combat réel
var enraged := false
var _enrage_t := 0.0
var _wolf_light: OmniLight3D = null
var root: Node3D                 # le donjon construit (null dehors)
var boss: Node3D = null
var boss_dead := false
var exits: Array = []            # [position, texte] des portails de sortie
var cell: float = AD.V["dungeon.cell"]
var _env: Environment = null
var _env_saved := {}
var _boss_announced := false
var ROOMS: Array = ["1", "2", "3", "4", "5", "B"]
var cleared := 0                 # salles libérées dans cette course
var fight := ""                  # salle en cours de combat ("" : aucune)
var to_spawn := 0                # Ronceux encore à faire apparaître dans la salle
var spawn_t := 0.0
var fight_lv := 1
var mobs: Array = []             # Ronceux de la salle (ou renforts du maître)
var boss_t := 0.0                # durée du combat contre le maître
var next_add := 0.0
var add_lv := 1
var doors: Array = []            # {tag, leaf, block, cell, pos, open}
var anc := false                 # course en MODE ANCESTRAL (clé ancestrale ; réglages <préfixe>anc_*)
var bosses: Array = []           # maîtres de la salle B (mode ancestral : dungeon.anc_boss_count)
var closed_cells := {}           # case de couloir derrière une porte fermée -> true (infranchissable)


# ------------------------------------------------------------------ plan

func _ch(cx: int, cz: int) -> String:
	if cz < 0 or cz >= plan.size() or cx < 0 or cx >= String(plan[cz]).length():
		return "#"
	return String(plan[cz])[cx]


func _is_floor(cx: int, cz: int) -> bool:
	return _ch(cx, cz) != "#"


func _cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - ORIGIN.x) / cell), floori((z - ORIGIN.z) / cell))


func cell_center(cx: int, cz: int) -> Vector3:
	return ORIGIN + Vector3((cx + 0.5) * cell, FLOOR_Y, (cz + 0.5) * cell)


## Sol du donjon (world_stream.ground_y / height_at quand x > X_MIN).
func floor_y(x: float, z: float) -> float:
	var c := _cell_of(x, z)
	return FLOOR_Y if _is_floor(c.x, c.y) and not closed_cells.has(c) else WALL_Y


func contains(x: float, _z: float) -> bool:
	return x > X_MIN and x < 6500.0   # au-delà : zone 2 (world_stream.Z2_X0 = 7040)


## Cases d'une salle ('1'..'5', 'E', 'B').
func room_cells(tag: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cz in plan.size():
		for cx in String(plan[cz]).length():
			if _ch(cx, cz) == tag:
				out.append(Vector2i(cx, cz))
	return out


func room_center(tag: String) -> Vector3:
	var cs := room_cells(tag)
	var sum := Vector3.ZERO
	for c in cs:
		sum += cell_center(c.x, c.y)
	return sum / maxf(1.0, cs.size())


# ------------------------------------------------------------------ réglages

## Réglage du donjon `id` (actif par défaut) : préfixe du classeur ; ronce : maître et renforts en alpha.*.
func V(k: String, id := "") -> Variant:
	if id == "":
		id = did
	if id == "ronce":
		if k == "boss_name":
			return AD.V["alpha.name"]
		if k.begins_with("add") and AD.V.has("alpha." + k):
			return AD.V["alpha." + k]
		if k == "add_lv":
			return 1
		if k in ["group_min", "group_max"]:
			return 1
	var key: String = String(DEFS[id]["p"]) + k
	return AD.V.get(key, 0)


func dname(id := "") -> String:
	return String(V("name", id))


## Mode ancestral : réglage <préfixe>anc_<k> du classeur (0 si absent).
func AV(k: String, id := "") -> Variant:
	if id == "":
		id = did
	return AD.V.get(String(DEFS[id]["p"]) + "anc_" + k, 0)


## Clé du mode ancestral (« key_ronce_anc ») ou "" si ce donjon n'en a pas (classeur : <préfixe>anc_key_name).
func anc_key(id := "") -> String:
	if id == "":
		id = did
	var k := String(DEFS[id]["key"])
	if k == "" or str(AV("key_name", id)) in ["", "0"] or not Items.LIST.has(k + "_anc"):
		return ""
	return k + "_anc"


func _anc_tag() -> String:
	return " (ANCESTRAL)" if anc else ""


# ------------------------------------------------------------------ entrée / sortie

func entrance(id := "") -> Vector3:
	var x: float = float(V("entrance_x", id))
	var z: float = float(V("entrance_z", id))
	return Vector3(x, main.stream.ground_y(x, z) if main and main.stream else 0.0, z)


## Où l'on ressort (et où la sauvegarde nous remet) : devant l'entrée, côté stèle.
func exit_spot() -> Vector3:
	var e := entrance()
	var away := Vector3(2.0 - e.x, 0, 2.0 - e.z).normalized()
	var p := e + away * 4.5
	p.y = main.stream.height_at(p.x, p.z) + 0.4 if main and main.stream else 0.4
	return p


## Message d'interaction (main.gd, chaque image) : entrée près d'une porte de donjon, sorties dans le donjon.
func prompt(p) -> String:
	var act: bool = Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked()
	if active:
		for ex in exits:
			if p.global_position.distance_to(ex[0]) < 3.0:
				if act:
					leave(p)
				return "[E / X] " + String(ex[1])
		return ""
	for id in IDS:
		var e := entrance(id)
		if Vector2(p.global_position.x - e.x, p.global_position.z - e.z).length() <= 4.5:
			return _gate_prompt(p, id, act)
	return ""


func _gate_prompt(p, id: String, act: bool) -> String:
	var nm := dname(id)
	if DEFS[id].get("lair", false):
		return _lair_prompt(p, id, act)
	var kname: String = DEFS[id]["key_name"]
	var keys: int = Items.count(p, DEFS[id]["key"])
	if act and not p.hud.menu_open():
		if p.hud.has_method("open_dungeon") and p.hud.dungeon_panel != null:
			p.hud.open_dungeon(p, self, id)
		elif has_run(id):
			enter(p, true, id)
	var extra := ""
	if anc_key(id) != "":
		extra = " · ancestrale : %d" % Items.count(p, anc_key(id))
	if has_run(id):
		return "[E / X] %s : REPRENDRE ou RECOMMENCER" % nm
	return "[E / X] %s   (%s : %d%s)" % [nm, kname.to_lower(), keys, extra]


## Antre du loup : entrée selon l'étape de la quête « Sauver les villageois ».
func _lair_prompt(p, id: String, act: bool) -> String:
	var nm := dname(id)
	var ph := NQ.wolf_lair_phase(p)
	if ph == 0:
		if act:
			p.hud.show_center(nm, NQ.wolf_lair_block(p), 3.5)
		return "[E / X] %s" % nm
	if act:
		enter(p, false, id)
	return "[E / X] ENTRER : %s" % nm


## Progression gardée du donjon (ronce : Settings.dungeon_run ; autres : Settings.dungeon_runs[id]).
func run_of(id := "") -> Dictionary:
	if id == "":
		id = did
	if id == "ronce":
		return Settings.dungeon_run
	return Settings.dungeon_runs.get(id, {})


func _set_run(d: Dictionary) -> void:
	if did == "ronce":
		Settings.dungeon_run = d
	elif DEFS[did].get("lair", false):
		pass   # antre : rien à reprendre
	elif d.is_empty():
		Settings.dungeon_runs.erase(did)
	else:
		Settings.dungeon_runs[did] = d


func _save_run() -> void:
	_set_run({"cleared": cleared, "anc": true} if anc else {"cleared": cleared})


## Course en cours (progression sauvegardée) ?
func has_run(id := "") -> bool:
	return run_of(id).has("cleared")


## resume : reprendre la course sauvegardée (sans clé) ; sinon nouvelle course (clé consommée).
func enter(p, resume := false, id := "", ancestral := false) -> void:
	if active:
		return
	if id != "":
		did = id
	anc = ancestral and anc_key() != ""
	var lair: bool = DEFS[did].get("lair", false)
	plan = PLAN_LAIR if lair else PLAN
	ROOMS = ["B"] if lair else ["1", "2", "3", "4", "5", "B"]
	theme = THEMES[did]
	phase = NQ.wolf_lair_phase(p) if lair else 2
	enraged = false
	_enrage_t = 0.0
	if resume and has_run():
		cleared = clampi(int(run_of()["cleared"]), 0, ROOMS.size() - 1)
		anc = bool(run_of().get("anc", false)) and anc_key() != ""
	else:
		var cost := int(V("key_cost"))
		if cost > 0 and DEFS[did]["key"] != "":
			Items.add(p, anc_key() if anc else DEFS[did]["key"], -cost)
		cleared = 0
	_save_run()
	main.stream.dungeon = self   # avant la construction : les monstres se posent sur le sol du donjon
	_build()
	active = true
	var start := room_center("E") + Vector3(-3.0, 0, 0)
	if cleared > 0:   # reprise : au centre de la dernière salle libérée
		start = room_center(ROOMS[cleared - 1])
	p.global_position = start + Vector3(0, 0.4, 0)
	p.velocity = Vector3.ZERO
	p.rotation.y = -PI * 0.5      # regard vers +X : le premier couloir
	_set_mood(true)
	Sfx.play("coin", -4.0, 0.5)
	var msg := "Reprise : salle %d" % (cleared + 1) if cleared > 0 else "Les portes se referment derrière toi..."
	if anc:
		msg = "MODE ANCESTRAL · " + msg
	if lair:
		msg = "Une odeur de fauve... quelque chose respire, au fond." if phase == 1 else "Cette fois, tes balles sont en argent."
		if NQ.state(NQ.wolf_def().get("id", "")) in ["done", "claimed"]:
			msg = "Le Grand méchant loup est revenu dans son antre..."
	p.hud.flash_message(msg)
	if main.has_method("save_now"):
		main.save_now()


func leave(p, to_stele := false) -> void:
	if not active:
		return
	close()
	if to_stele:
		return
	var spot := exit_spot()
	main.stream.preload_around(spot)
	spot.y = main.stream.ground_y(spot.x, spot.z) + 0.4
	p.global_position = spot
	p.velocity = Vector3.ZERO
	var e := entrance()
	p.rotation.y = atan2(spot.x - e.x, spot.z - e.z)
	p.hud.show_center(String(DEFS[did]["place"]), "Tu ressors : %s." % dname().to_lower(), 2.5)
	if main.has_method("save_now"):
		main.save_now()


## Referme le donjon (sortie, mort).
func close() -> void:
	active = false
	if main and main.get("scripted_death") != null and not (main.players.size() > 0 and main.players[0].dead):
		main.scripted_death = false
	if main and main.stream:
		main.stream.dungeon = null
	if root:
		root.queue_free()
	root = null
	boss = null
	bosses.clear()
	exits.clear()
	doors.clear()
	closed_cells.clear()
	mobs.clear()
	fight = ""
	_wolf_light = null
	_set_mood(false)


# ------------------------------------------------------------------ construction

func _build() -> void:
	root = Node3D.new()
	root.name = "Dungeon"
	main.add_child(root)
	boss_dead = false
	_boss_announced = false
	exits.clear()
	_batches.clear()
	n_lights = 0
	var body := StaticBody3D.new()
	root.add_child(body)
	var w := 0
	for row in plan:
		w = maxi(w, String(row).length())
	var size := Vector3(w * cell, 1.0, plan.size() * cell)
	# sol : un seul plateau de collision ; dalles KayKit (salles) et terre battue (couloirs)
	var floor_cs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = size
	floor_cs.shape = fb
	floor_cs.position = ORIGIN + Vector3(size.x * 0.5, FLOOR_Y - 0.5, size.z * 0.5)
	body.add_child(floor_cs)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var k := cell / 4.0                     # pièces KayKit : 4 m -> une case
	for cz in plan.size():
		for cx in w:
			if not _is_floor(cx, cz):
				continue
			var corridor := _ch(cx, cz) == "."
			var tile := ("floor_dirt_large_rocky" if rng.randf() < 0.3 else "floor_dirt_large") if corridor or not theme.get("tiles", false) \
				else ("floor_tile_large_rocks" if rng.randf() < 0.22 else "floor_tile_large")
			_put(tile, cell_center(cx, cz) + Vector3(0, -0.07, 0), rng.randi_range(0, 3) * PI * 0.5, k)
	# murs de collision : cases de mur qui touchent le sol, regroupées par rangées
	for cz in plan.size():
		var cx := 0
		while cx < w:
			if _is_floor(cx, cz) or not _borders_floor(cx, cz):
				cx += 1
				continue
			var x0 := cx
			while cx < w and not _is_floor(cx, cz) and _borders_floor(cx, cz):
				cx += 1
			var n := cx - x0
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(n * cell, WALL_H + 6.0, cell)
			cs.shape = b
			cs.position = ORIGIN + Vector3((x0 + n * 0.5) * cell, FLOOR_Y + (WALL_H + 6.0) * 0.5, (cz + 0.5) * cell)
			body.add_child(cs)
	# murs de pierre (une pièce par bord sol / mur, face au sol), torches, bannières, ronces grimpantes
	var vine_xf: Array = []
	var thorn_xf: Array = []
	var shroom_xf: Array = []     # champignonnière : [position, taille]
	var bone_xf: Array = []       # antre du loup : os au pied des murs
	var torch_i := 0
	for cz in plan.size():
		for cx in w:
			if not _is_floor(cx, cz):
				continue
			var tag := _ch(cx, cz)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _is_floor(cx + d.x, cz + d.y):
					continue
				var dv := Vector3(d.x, 0, d.y)
				var edge := cell_center(cx, cz) + dv * cell * 0.5
				var yaw := atan2(-dv.x, -dv.z)      # face avant (+Z du modèle) tournée vers le sol
				var roll := rng.randf()
				var piece := "wall"
				if roll < 0.16:
					piece = "wall_cracked"
				elif roll < 0.24 and tag != ".":
					piece = "wall_window_closed"
				elif roll < 0.3 and tag != ".":
					piece = "wall_arched"
				var wc := edge + dv * 0.5 * k
				_put(piece, wc, yaw, k)
				var side := Vector3(d.y, 0, d.x)
				# décor du bord : torche (une sur deux environ), sinon parfois une bannière rouge
				torch_i += 1
				if tag != "." and torch_i % 2 == 0:
					var tp := edge + Vector3(0, 2.7, 0)
					_put("torch_mounted", tp, yaw, 1.15)
					_torch_light(tp - dv * 0.75 + Vector3(0, 0.75, 0))
				elif tag != "." and theme.get("banners", false) and rng.randf() < 0.35:
					_put(["banner_patternA_red", "banner_thin_red", "banner_triple_red"][rng.randi() % 3], wc, yaw, k * 0.95)
				elif tag != "." and theme.get("shrooms", false) and rng.randf() < 0.5:
					shroom_xf.append([edge - dv * 0.8 + side * rng.randf_range(-0.35, 0.35) * cell, rng.randf_range(0.6, 1.6)])
				elif tag != "." and theme.get("bones", false) and rng.randf() < 0.45:
					bone_xf.append(edge - dv * rng.randf_range(0.8, 2.0) + side * rng.randf_range(-0.4, 0.4) * cell)
				# ronces (racines, filaments de mycélium, racines sèches) qui grimpent sur la pierre
				if rng.randf() < (0.75 if did == "ronce" else 0.45):
					var vc := edge - dv * 0.12 + side * rng.randf_range(-0.3, 0.3) * cell + Vector3(0, rng.randf_range(0.8, WALL_H * 0.55), 0)
					var ang := rng.randf_range(0.4, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
					var axis := (side * sin(ang) + Vector3.UP * cos(ang)).normalized()
					vine_xf.append(_thorn_xform(vc - axis * cell * 0.65, axis, 1.0))
					for t in (4 if did in ["ronce", "boar"] else 0):
						var tp2 := vc + axis * rng.randf_range(-2.0, 2.0) - dv * 0.2
						var out := (-dv + Vector3(0, rng.randf_range(-0.3, 0.5), 0) + side * rng.randf_range(-0.4, 0.4)).normalized()
						thorn_xf.append(_thorn_xform(tp2, out, rng.randf_range(0.35, 0.7)))
	# piliers aux sommets de la grille qui séparent deux bords de mur
	for vz in plan.size() + 1:
		for vx in w + 1:
			var fl := 0
			var wl := 0
			for c in [Vector2i(vx - 1, vz - 1), Vector2i(vx, vz - 1), Vector2i(vx - 1, vz), Vector2i(vx, vz)]:
				if _is_floor(c.x, c.y):
					fl += 1
				else:
					wl += 1
			if fl > 0 and wl > 0:
				var vp := ORIGIN + Vector3(vx * cell, FLOOR_Y, vz * cell)
				var boss_room := _ch(vx, vz) == "B" or _ch(vx - 1, vz - 1) == "B" or _ch(vx - 1, vz) == "B" or _ch(vx, vz - 1) == "B"
				_put("pillar_decorated" if boss_room else "pillar", vp, 0.0, k * 0.8)
	_props(rng, body, w)
	_flush()
	_thorns(thorn_xf)
	_vines(vine_xf)
	_theme_decor(rng, shroom_xf, bone_xf)
	_lights()
	_portals()
	_doors()
	_spawn_boss()


# ------------------------------------------------------------------ modèles KayKit (CC0) en MultiMesh

const KK_DIR := "res://assets/dungeon/"
static var _kk_cache := {}
var _batches := {}               # nom -> [Transform3D]
var n_lights := 0
const MAX_TORCH_LIGHTS := 22


## Maillages d'un modèle KayKit : [[Mesh, Transform3D local]...].
static func _kk(name: String) -> Array:
	if not _kk_cache.has(name):
		var out := []
		var scn := load(KK_DIR + name + ".glb") as PackedScene
		if scn:
			var inst := scn.instantiate() as Node3D
			for mi in inst.find_children("*", "MeshInstance3D", true, false):
				var xf := Transform3D()
				var n: Node = mi
				while n != inst and n is Node3D:
					xf = (n as Node3D).transform * xf
					n = n.get_parent()
				out.append([(mi as MeshInstance3D).mesh, xf])
			inst.free()
		_kk_cache[name] = out
	return _kk_cache[name]


func _put(name: String, pos: Vector3, yaw: float, k: float) -> void:
	if not _batches.has(name):
		_batches[name] = []
	_batches[name].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(k, k, k)), pos))


func _flush() -> void:
	for name in _batches:
		var xs: Array = _batches[name]
		for part in _kk(name):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, (xs[i] as Transform3D) * (part[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			root.add_child(mmi)
	_batches.clear()


func _torch_light(pos: Vector3) -> void:
	# flamme (toujours) + lumière (dans la limite de MAX_TORCH_LIGHTS)
	var fl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.34
	fl.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = theme["flame"]
	fl.material_override = m
	fl.position = pos + Vector3(0, -0.15, 0)
	root.add_child(fl)
	if n_lights >= MAX_TORCH_LIGHTS:
		return
	n_lights += 1
	var li := OmniLight3D.new()
	li.light_color = theme["torch"]
	li.light_energy = 1.5
	li.omni_range = 10.0
	li.omni_attenuation = 1.4
	li.position = pos
	root.add_child(li)
	var tw := li.create_tween().set_loops()
	tw.tween_property(li, "light_energy", 1.15, randf_range(0.12, 0.25))
	tw.tween_property(li, "light_energy", 1.6, randf_range(0.12, 0.25))


## Tonneaux, caisses, gravats, épées brisées le long des murs des salles (avec collision simple).
func _props(rng: RandomNumberGenerator, body: StaticBody3D, w: int) -> void:
	var kinds := [["barrel_large", Vector3(1.6, 2.0, 1.6)], ["crates_stacked", Vector3(2.0, 2.1, 2.0)], ["keg", Vector3(1.4, 1.4, 1.4)],
		["rubble_half", Vector3.ZERO], ["sword_shield_broken", Vector3.ZERO], ["rubble_large", Vector3.ZERO]]
	for tag in ["E"] + ROOMS:
		var cs := room_cells(tag)
		var edge_cells: Array[Vector2i] = []
		for c in cs:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not _is_floor(c.x + d.x, c.y + d.y):
					edge_cells.append(c)
					break
		edge_cells.shuffle()
		for i in mini(4 if tag != "B" else 6, edge_cells.size()):
			var c := edge_cells[i]
			var dir := Vector3.ZERO
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not _is_floor(c.x + d.x, c.y + d.y):
					dir = Vector3(d.x, 0, d.y)
					break
			var kd: Array = kinds[rng.randi() % kinds.size()]
			if tag == "E" and kd[0].begins_with("rubble"):
				continue
			var pos := cell_center(c.x, c.y) + dir * (cell * 0.5 - 1.3) + Vector3(dir.z, 0, dir.x) * rng.randf_range(-1.5, 1.5)
			var sc := 0.7 if String(kd[0]).begins_with("rubble") else 1.0
			_put(kd[0], pos, rng.randf() * TAU, sc)
			if kd[1] != Vector3.ZERO:
				var col := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = kd[1]
				col.shape = bx
				col.position = pos + Vector3(0, kd[1].y * 0.5, 0)
				body.add_child(col)


func _borders_floor(cx: int, cz: int) -> bool:
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if (dx != 0 or dz != 0) and _is_floor(cx + dx, cz + dz):
				return true
	return false


func _thorn_xform(pos: Vector3, dir: Vector3, k: float) -> Transform3D:
	var up := dir.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	var b := Basis(x, up, z).scaled(Vector3(k, k, k))
	return Transform3D(b, pos + up * 0.5 * k)


func _thorns(xs: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.12
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = theme["thorn"]
	m.roughness = 0.6
	m.emission_enabled = theme["glow"] != Color(0, 0, 0)
	m.emission = theme["glow"]
	m.emission_energy_multiplier = 0.5
	cone.material = m
	mm.mesh = cone
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _vines(xs: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.18
	cyl.height = cell * 1.3
	cyl.radial_segments = 6
	cyl.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/nature/PineTree_Bark.png")
	m.albedo_color = theme["vine"]
	m.roughness = 0.9
	if theme.get("shrooms", false):   # filaments de mycélium : pâles, légèrement lumineux
		m.albedo_texture = null
		m.emission_enabled = true
		m.emission = Color(0.25, 0.55, 0.6)
		m.emission_energy_multiplier = 0.35
		cyl.top_radius = 0.06
		cyl.bottom_radius = 0.09
	cyl.material = m
	mm.mesh = cyl
	mm.instance_count = xs.size()
	for i in xs.size():
		var t: Transform3D = xs[i]
		mm.set_instance_transform(i, Transform3D(t.basis, t.origin + t.basis.y.normalized() * (cell * 0.65 - 0.5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)


## Lumière d'appoint au centre de chaque salle (couleur du thème ; plus forte chez le maître).
func _lights() -> void:
	for tag in ["E"] + ROOMS:
		var li := OmniLight3D.new()
		li.light_color = theme["room"] if not tag in ["E", "B"] else theme["hall"]
		li.light_energy = 1.3 if tag == "B" else 0.8
		li.omni_range = 26.0 if tag == "B" else 18.0
		li.position = room_center(tag) + Vector3(0, 5.0, 0)
		root.add_child(li)


## Portails de sortie : salle d'entrée (renoncer) ; salle du maître (après sa défaite).
func _portals() -> void:
	var e := room_center("E") + Vector3(-6.0, 0, 0)
	root.add_child(_portal(e, theme["portal"]))
	exits.append([e, "QUITTER : " + dname()])


func _portal(pos: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = PI * 0.5   # ouverture face aux couloirs (axe X)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.25
	tm.outer_radius = 1.5
	ring.mesh = tm
	ring.rotation.x = PI * 0.5
	ring.position.y = 1.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	ring.material_override = m
	n.add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.25
	cm.bottom_radius = 1.25
	cm.height = 0.02
	disc.mesh = cm
	disc.rotation.x = PI * 0.5
	disc.position.y = 1.6
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(col.r, col.g * 0.6, col.b * 0.5, 0.55)
	disc.material_override = dm
	n.add_child(disc)
	var li := OmniLight3D.new()
	li.light_color = col
	li.light_energy = 1.6
	li.omni_range = 7.0
	li.position.y = 1.6
	n.add_child(li)
	var tw := n.create_tween().set_loops()
	tw.tween_property(ring, "rotation:z", TAU, 4.0).from(0.0)
	return n


# ------------------------------------------------------------------ portes et salles fermées

## Une porte (cadre de pierre + battant KayKit) à chaque passage salle / couloir des salles de ROOMS.
func _doors() -> void:
	doors.clear()
	closed_cells.clear()
	var k := cell / 4.0
	var scn := load(KK_DIR + "wall_doorway.glb") as PackedScene
	for tag in ROOMS:
		for c in room_cells(tag):
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if _ch(c.x + d.x, c.y + d.y) != ".":
					continue
				var dv := Vector3(d.x, 0, d.y)
				var yaw := atan2(-dv.x, -dv.z)
				var pos := cell_center(c.x, c.y) + dv * cell * 0.5 + dv * 0.5 * k
				var n := Node3D.new()
				n.position = pos
				n.rotation.y = yaw
				root.add_child(n)
				var leaf: Node3D = null
				if scn:
					var inst := scn.instantiate() as Node3D
					inst.scale = Vector3(k, k, k)
					n.add_child(inst)
					leaf = inst.find_child("wall_doorway_door", true, false) as Node3D
				# collisions : montants, linteau (toujours) ; battant (porte fermée)
				var body := StaticBody3D.new()
				n.add_child(body)
				var hw := 2.0 * k      # demi-largeur du cadre
				var ho := 1.0 * k      # demi-largeur de l'ouverture
				var th := 1.0 * k
				var hh := WALL_H + 6.0
				for sx in [-1.0, 1.0]:
					_box(body, Vector3(sx * (ho + hw) * 0.5, hh * 0.5, 0), Vector3(hw - ho, hh, th))
				_box(body, Vector3(0, 2.75 * k + (hh - 2.75 * k) * 0.5, 0), Vector3(ho * 2.0, hh - 2.75 * k, th))
				var block := _box(body, Vector3(0, 2.75 * k * 0.5, 0), Vector3(ho * 2.0, 2.75 * k, th))
				doors.append({"tag": tag, "leaf": leaf, "block": block, "cell": c + d, "pos": pos, "open": true,
					"out": _leads_to(c + d, tag) == _next_tag(tag)})
	_update_doors(true)


func _next_tag(tag: String) -> String:
	var i := ROOMS.find(tag)
	return ROOMS[i + 1] if i >= 0 and i + 1 < ROOMS.size() else ""


## Salle où mène le couloir qui part de la case `start` (en tournant le dos à la salle `from`).
func _leads_to(start: Vector2i, from: String) -> String:
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			seen[n] = true
			var ch := _ch(n.x, n.y)
			if ch == ".":
				todo.append(n)
			elif ch != "#" and ch != from:
				return ch
	return ""


func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	body.add_child(cs)
	return cs


func _room_index(tag: String) -> int:
	return ROOMS.find(tag)


## Portes ouvertes (hors combat) : seulement le chemin vers la salle suivante, c.-à-d. la porte de SORTIE de la
## dernière salle libérée et la porte d'ENTRÉE de la salle à faire. Tout ce qui est derrière reste fermé :
## pas de retour en arrière (sortie : portail du maître, potion de sphère ou mort).
func _update_doors(instant := false) -> void:
	closed_cells.clear()
	for dr in doors:
		var i := _room_index(dr["tag"])
		var want: bool = fight == "" and ((i == cleared and not dr["out"]) or (i == cleared - 1 and dr["out"]))
		if not want:
			closed_cells[dr["cell"]] = true
		if want == dr["open"] and not instant:
			continue
		dr["open"] = want
		(dr["block"] as CollisionShape3D).set_deferred("disabled", want)
		var leaf: Node3D = dr["leaf"]
		if leaf:
			var ang := -PI * 0.55 if want else 0.0
			if instant:
				leaf.rotation.y = ang
			else:
				var tw := leaf.create_tween()
				tw.tween_property(leaf, "rotation:y", ang, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				Sfx.play_3d("hit", dr["pos"], -4.0, 0.45)


func _spawn_boss() -> void:
	boss = null
	bosses.clear()
	if cleared >= ROOMS.size():
		return
	var n := maxi(1, int(AV("boss_count"))) if anc else 1
	for i in n:
		var off := Vector3(0, 0, (i - (n - 1) * 0.5) * cell * 1.6)
		_spawn_one_boss(room_center("B") + Vector3(cell * 2.5, 0, 0) + off)
	boss = bosses[0] if not bosses.is_empty() else null


func _spawn_one_boss(bc: Vector3) -> void:
	var blv := int(AV("boss_level")) if anc else int(V("boss_level"))
	var b: Node3D
	match String(DEFS[did]["mob"]):
		"bramble":
			b = main.stream._add_creature(root, BrambleScript, bc, {"alpha": true, "alpha_level": int(AV("boss_level")) if anc else 0})
		"champi":
			b = main.stream._add_creature(root, ChampiScript, bc, {"level": blv, "boss_scale": float(V("boss_scale")),
				"boss_hp": float(V("boss_hp")), "boss_name": String(V("boss_name")), "group": {}})
		"sylvan", "imp":
			b = main.stream._add_creature(root, EdgeScript, bc, {"kind": String(DEFS[did]["mob"]), "level": blv,
				"boss_scale": float(V("boss_scale")), "boss_hp": float(V("boss_hp")), "boss_name": String(V("boss_name")),
				"variant": 2 if did == "sylvan" else 1})
		_:
			b = main.stream._add_creature(root, BeastScript, bc, {"kind": String(DEFS[did]["mob"]), "level": blv,
				"boss_scale": float(V("boss_scale")), "boss_hp": float(V("boss_hp")), "boss_name": String(V("boss_name")),
				"invulnerable": phase == 1})
	if b == null:
		return
	b.set("no_passive", true)
	b.remove_from_group("capturable")
	if anc:
		b.set("loot_k", float(AV("loot_mult")))
		b.set("display_name", String(b.get("display_name")) + " ANCESTRAL")
	b.slain.connect(_on_one_boss_slain)
	b.yaw = PI * 0.5   # face à l'entrée de la salle (-X)
	bosses.append(b)


## Une créature du donjon apparaît dans la salle, à l'écart du joueur (gerbe d'épines / de terre / de spores).
func _spawn_in(tag: String, lv: int, p, group := {}, near := Vector3.INF) -> void:
	var pos := near
	if near == Vector3.INF:
		var cs := room_cells(tag)
		cs.shuffle()
		var pick := cs[0]
		for c in cs:
			var d := cell_center(c.x, c.y).distance_to(p.global_position)
			if d > 8.0 and d < 20.0:
				pick = c
				break
		pos = cell_center(pick.x, pick.y)
	pos += Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var m: Node3D
	var col := Color(0.75, 0.12, 0.08)
	match String(DEFS[did]["mob"]):
		"bramble":
			m = main.stream._add_creature(root, BrambleScript, pos, {"level": lv})
		"champi":
			m = main.stream._add_creature(root, ChampiScript, pos, {"level": lv, "group": group})
			col = Color(0.5, 0.85, 1.0)
		"sylvan", "imp":
			m = main.stream._add_creature(root, EdgeScript, pos, {"kind": String(DEFS[did]["mob"]), "level": lv})
			col = Color(0.5, 0.35, 0.18) if did == "sylvan" else Color(0.4, 1.0, 0.3)
		_:
			m = main.stream._add_creature(root, BeastScript, pos, {"kind": String(DEFS[did]["mob"]), "level": lv})
			col = Color(0.45, 0.32, 0.2) if did == "boar" else Color(0.6, 0.7, 0.9)
	mobs.append(m)
	if anc:
		m.set("loot_k", float(AV("loot_mult")))
	m.set("no_passive", true)   # donjon : toujours agressif (aggro.gd)
	if m.get("species") != "bramble":
		m.remove_from_group("capturable")   # ni capture en donjon (sauf Ronceux, comme avant)
	if m.has_method("_alert"):
		m.call_deferred("_alert", p)   # tout de suite en chasse (un champignard ne dort pas ici)
	if main.has_method("spawn_impact"):
		main.spawn_impact(pos + Vector3(0, 0.3, 0), Vector3.UP, col, 16, 1.4)
	Sfx.play_3d("hit", pos, -2.0, 0.55)


## Un groupe (champignards : group_min à group_max ensemble, alertés ensemble) ou un seul monstre.
func _spawn_wave(tag: String, lv: int, p) -> int:
	var gmin := maxi(1, int(V("group_min")))
	var gmax := maxi(gmin, int(V("group_max")))
	var n := mini(randi_range(gmin, gmax), to_spawn)
	if n <= 1:
		_spawn_in(tag, lv, p)
		return 1
	var cs := room_cells(tag)
	cs.shuffle()
	var at := cell_center(cs[0].x, cs[0].y)
	for c in cs:
		var d := cell_center(c.x, c.y).distance_to(p.global_position)
		if d > 10.0 and d < 22.0:
			at = cell_center(c.x, c.y)
			break
	var grp := {}
	for i in n:
		_spawn_in(tag, lv, p, grp, at + Vector3(cos(i * TAU / n), 0, sin(i * TAU / n)) * 2.2)
	return n


## Un maître est-il encore debout ?
func _boss_alive() -> bool:
	for b in bosses:
		if is_instance_valid(b) and not b.dead:
			return true
	return false


## Mode ancestral : le combat ne s'achève qu'une fois TOUS les maîtres vaincus.
func _on_one_boss_slain() -> void:
	if boss_dead:
		return
	if _boss_alive():
		var p = main.players[0] if main and not main.players.is_empty() else null
		if p and p.hud:
			p.hud.flash_message("Un maître est tombé... il en reste encore un !")
		for b in bosses:
			if is_instance_valid(b) and not b.dead:
				boss = b
				break
		return
	_on_boss_slain()


func _alive_mobs() -> int:
	var n := 0
	for m in mobs:
		if is_instance_valid(m) and not m.dead:
			n += 1
	return n


## Monstres restants dans la salle en cours (à venir + en vie).
func monsters_left() -> int:
	if fight == "" or fight == "B":
		return 0
	return to_spawn + _alive_mobs()


## Ligne d'état pour la quête : « Salle 2 / 6 · Ronceux restants : 4 ».
func status_text() -> String:
	if not active:
		return ""
	if boss_dead:
		return "Maître vaincu : prends le portail de sortie"
	if fight == "B":
		if anc and bosses.size() > 1:
			var left := 0
			for b in bosses:
				if is_instance_valid(b) and not b.dead:
					left += 1
			return "Salle des maîtres (ancestral) : %d %s restant%s" % [left, String(V("boss_name")).to_lower(), "s" if left > 1 else ""]
		return "Salle du maître : terrasse %s" % String(V("boss_name")).to_lower()
	if fight != "":
		return "Salle %d / %d%s · %s restants : %d" % [_room_index(fight) + 1, ROOMS.size(), _anc_tag().to_lower(), DEFS[did]["mobs"], monsters_left()]
	return "Salles libérées : %d / %d · avance vers la salle suivante" % [cleared, ROOMS.size()]


func _start_fight(tag: String, p) -> void:
	fight = tag
	mobs.clear()
	_update_doors()
	if tag == "B":
		boss_t = 0.0
		next_add = float(V("add_first"))
		add_lv = maxi(1, int(AV("add_lv")) if anc else int(V("add_lv")))
		_boss_announced = true
		var sub := "Le maître : %s · les portes se referment" % dname().to_lower()
		if did == "wolf" and phase == 1:
			main.scripted_death = true   # 1re rencontre : toute mort ici est scénarisée (sans pénalité)
		if did == "wolf":
			sub = "La porte claque derrière toi..." + ("" if phase == 1 else "  Vise-le avec tes balles en argent !")
		if anc and bosses.size() > 1:
			sub = "%d maîtres de niveau %d · les portes se referment" % [bosses.size(), int(AV("boss_level"))]
		p.hud.show_center(String(V("boss_name")) + _anc_tag(), sub, 2.5)
		for b in bosses:
			if is_instance_valid(b) and b.has_method("_alert"):
				b._alert(p)
		return
	var i := _room_index(tag)
	var t := i / maxf(1.0, ROOMS.size() - 2.0)
	if anc:
		fight_lv = int(round(lerpf(float(AV("lv_first")), float(AV("lv_last")), t)))
		to_spawn = int(round(float(V("per_room")) * maxf(1.0, float(AV("mobs_mult")))))
		spawn_t = float(V("first_spawn")) * _spawn_k()
	else:
		fight_lv = int(round(lerpf(float(V("lv_first")), float(V("lv_last")), t)))
		to_spawn = int(V("per_room"))
		spawn_t = float(V("first_spawn"))
	p.hud.show_center("SALLE %d%s" % [i + 1, _anc_tag()], "Les portes se referment : vaincs les %s (niveau %d) pour passer." % [String(DEFS[did]["mobs"]), fight_lv], 2.5)


## Mode ancestral : délai d'apparition × dungeon.anc_spawn_mult (2/3 : plus rapide).
func _spawn_k() -> float:
	return clampf(float(AV("spawn_mult")), 0.05, 10.0) if anc else 1.0


func _room_cleared(p) -> void:
	cleared += 1
	fight = ""
	_save_run()
	_update_doors()
	p.hud.show_center("SALLE LIBÉRÉE", "La porte vers la salle suivante s'ouvre.", 2.5)
	Sfx.play("coin", -3.0, 0.9)
	if main.has_method("save_now"):
		main.save_now()


func _on_boss_slain() -> void:
	boss_dead = true
	fight = ""
	cleared = ROOMS.size()
	_set_run({})   # course terminée : la prochaine demande une clé
	for m in mobs:   # les renforts disparaissent
		if is_instance_valid(m) and not m.dead:
			if main.has_method("spawn_impact"):
				main.spawn_impact(m.global_position + Vector3(0, 0.6, 0), Vector3.UP, Color(0.4, 0.1, 0.08), 10, 1.0)
			m.queue_free()
	mobs.clear()
	_update_doors()
	var q: String = DEFS[did]["quest"]
	var extra := ""
	if q != "" and Settings.side_quests.get(q, {}).get("state", "") == "active":
		Settings.side_quests[q]["state"] = "done"
		extra = "\nRetourne à la sphère pour valider la quête."
	if did == "wolf" and NQ.wolf_boss_slain():
		extra = "\nRetourne voir la villageoise au hameau des collines."
	if did == "wolf":   # il reviendra (dg_wolf.respawn s de jeu) : minuteur au-dessus de la porte
		Settings.lair_respawn = float(V("respawn"))
		extra += "\nIl reviendra dans %s." % NQ.lair_time()
	var pos := room_center("B")
	if root:
		root.add_child(_portal(pos, theme["portal"]))
	exits.append([pos, "SORTIR : " + dname()])
	var p = main.players[0] if main and not main.players.is_empty() else null
	if p and p.hud:
		p.hud.show_center("%s EST VAINCU" % String(V("boss_name")), "Un portail de sortie s'ouvre au centre de la salle." + extra, 4.0)
	Sfx.play("coin", -2.0, 0.8)
	if main.has_method("save_now"):
		main.save_now()


## Panneau au-dessus de la porte de l'antre (quête finie) : temps avant le retour du loup, ou « il est revenu ».
var _lair_sign: Label3D = null
func _update_lair_sign() -> void:
	if main == null or main.players.is_empty() or not main.world:
		return
	var d := NQ.wolf_def()
	var show: bool = not active and not d.is_empty() and NQ.state(d["id"]) in ["done", "claimed"]
	var e := entrance("wolf")
	if show:
		show = main.players[0].global_position.distance_to(e) < 90.0
	if not show:
		if _lair_sign:
			_lair_sign.visible = false
		return
	if _lair_sign == null:
		_lair_sign = Label3D.new()
		_lair_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_lair_sign.font_size = 72
		_lair_sign.outline_size = 18
		_lair_sign.pixel_size = 0.012
		_lair_sign.outline_modulate = Color(0.02, 0.02, 0.06, 0.9)
		_lair_sign.no_depth_test = true   # lisible même derrière l'arche ou un arbre
		_lair_sign.line_spacing = 6.0
		main.add_child(_lair_sign)
	_lair_sign.visible = true
	_lair_sign.global_position = e + Vector3(0, 9.0, 0)
	if Settings.lair_respawn > 0.0:
		_lair_sign.text = "LE GRAND MÉCHANT LOUP REVIENT DANS\n%s" % NQ.lair_time()
		_lair_sign.modulate = Color(0.7, 0.8, 1.0)
	else:
		_lair_sign.text = "LE GRAND MÉCHANT LOUP EST REVENU"
		_lair_sign.modulate = Color(1.0, 0.45, 0.35)


func _process(delta: float) -> void:
	_update_lair_sign()
	if not active or main == null or main.players.is_empty() or root == null:
		return
	var p = main.players[0]
	if p.dead:
		return
	if fight == "":
		if cleared >= ROOMS.size():
			return
		var tag: String = ROOMS[cleared]
		var c := _cell_of(p.global_position.x, p.global_position.z)
		if _ch(c.x, c.y) != tag:
			return
		for dr in doors:   # bien entré (pas dans l'embrasure)
			if dr["tag"] == tag and Vector2(p.global_position.x - dr["pos"].x, p.global_position.z - dr["pos"].z).length() < 3.0:
				return
		_start_fight(tag, p)
		return
	if fight == "B":
		if not _boss_alive():
			return
		boss_t += delta
		if did == "wolf" and phase == 1:
			_wolf_phase1(p, delta)
			return
		if boss_t >= next_add and int(V("adds_max")) > 0:
			if _alive_mobs() < int(V("adds_max")):
				_spawn_in("B", add_lv, p)
				add_lv = mini(add_lv + 1, maxi(1, int(AV("boss_level")) if anc else int(V("add_lv_max"))))
				next_add += float(V("add_every")) * _spawn_k()
		return
	if to_spawn > 0:
		# salle vidée mais monstres encore à venir : le temps restant avant la vague suivante est
		# divisé par dungeon.empty_speed (3) — on attend moins dans les petits donjons (pas en salle du maître)
		spawn_t -= delta * (maxf(1.0, float(AD.V.get("dungeon.empty_speed", 3.0))) if _alive_mobs() == 0 else 1.0)
		if spawn_t <= 0.0:
			to_spawn -= _spawn_wave(fight, fight_lv, p)
			spawn_t = float(V("spawn_delay")) * _spawn_k()
	elif _alive_mobs() == 0:
		_room_cleared(p)


## Antre, 1re rencontre : les balles ne font rien ; après wq.immune_hits tirs (ou wq.enrage_time s), le loup
## enrage (il grandit, la salle rougit, il hurle) puis bondit sur le joueur : mort scénarisée, sans pénalité.
func _wolf_phase1(p, delta: float) -> void:
	if not enraged:
		if int(boss.get("immune_hits")) >= int(AD.V["wq.immune_hits"]) or boss_t >= float(AD.V["wq.enrage_time"]):
			enraged = true
			_enrage_t = float(AD.V["wq.enrage_windup"])
			p.hud.show_center("LE GRAND MÉCHANT LOUP ENRAGE", "Tes balles ne lui font rien...", 2.0)
			Sfx.play_3d("equip", boss.global_position, 6.0, 0.3)
			boss.set("state", "idle")
			var pv: Node3D = boss.get("pivot")
			if pv:
				pv.create_tween().tween_property(pv, "scale", pv.scale * 1.35, _enrage_t * 0.8).set_trans(Tween.TRANS_BACK)
			_wolf_light = OmniLight3D.new()
			_wolf_light.light_color = Color(1.0, 0.15, 0.1)
			_wolf_light.light_energy = 0.0
			_wolf_light.omni_range = 30.0
			_wolf_light.position = room_center("B") + Vector3(0, 6.0, 0)
			root.add_child(_wolf_light)
			_wolf_light.create_tween().tween_property(_wolf_light, "light_energy", 4.0, _enrage_t)
		return
	_enrage_t -= delta
	var to: Vector3 = p.global_position - boss.global_position
	to.y = 0.0
	boss.set("yaw", atan2(-to.x, -to.z))
	if _enrage_t > 0.0:
		return
	# bond : il atterrit sur le joueur
	var land: Vector3 = p.global_position - to.normalized() * 1.2
	boss.create_tween().tween_property(boss, "global_position", Vector3(land.x, boss.global_position.y, land.z), 0.25)
	Sfx.play_3d("hit", p.global_position, 4.0, 0.4)
	if main.has_method("spawn_impact"):
		main.spawn_impact(p.global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.7, 0.05, 0.05), 30, 1.6)
	main.scripted_death = true
	p.scripted_kill()
	phase = 0   # plus rien (le donjon se referme à la mort)


# ------------------------------------------------------------------ décor des thèmes

## Champignonnière : champignons lumineux au pied des murs (et quelques lumières cyan) ; antre : os ;
## bauge : flaques de boue.
func _theme_decor(rng: RandomNumberGenerator, shrooms: Array, bones: Array) -> void:
	if theme.get("shrooms", false):
		var stem := CylinderMesh.new()
		stem.top_radius = 0.09
		stem.bottom_radius = 0.13
		stem.height = 0.7
		stem.radial_segments = 6
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.85, 0.82, 0.75)
		stem.material = sm
		var cap := SphereMesh.new()
		cap.radius = 0.38
		cap.height = 0.38
		cap.is_hemisphere = true
		cap.radial_segments = 10
		cap.rings = 4
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color(0.45, 0.25, 0.7)
		cm.emission_enabled = true
		cm.emission = Color(0.35, 0.85, 1.0)
		cm.emission_energy_multiplier = 1.2
		cap.material = cm
		var sx: Array = []
		var cx: Array = []
		var lit := 0
		for e in shrooms:
			for j in 3:   # touffe de 3
				var k: float = float(e[1]) * rng.randf_range(0.5, 1.0)
				var at: Vector3 = e[0] + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7))
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k)
				sx.append(Transform3D(b, at + Vector3(0, 0.35 * k, 0)))
				cx.append(Transform3D(b, at + Vector3(0, 0.68 * k, 0)))
			if lit < 16 and rng.randf() < 0.4:
				lit += 1
				var li := OmniLight3D.new()
				li.light_color = Color(0.35, 0.85, 1.0)
				li.light_energy = 1.0
				li.omni_range = 6.0
				li.position = e[0] + Vector3(0, 1.0, 0)
				root.add_child(li)
		_mm(stem, sx)
		_mm(cap, cx)
	if theme.get("bones", false):
		var bone := CapsuleMesh.new()
		bone.radius = 0.07
		bone.height = 0.9
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.86, 0.83, 0.74)
		bone.material = bm
		var skull := SphereMesh.new()
		skull.radius = 0.2
		skull.height = 0.34
		skull.material = bm
		var bx: Array = []
		var kx: Array = []
		for at in bones:
			for j in 4:
				var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
				bx.append(Transform3D(b, at + Vector3(rng.randf_range(-0.6, 0.6), 0.07, rng.randf_range(-0.6, 0.6))))
			if rng.randf() < 0.5:
				kx.append(Transform3D(Basis(), at + Vector3(0, 0.15, 0)))
		_mm(bone, bx)
		_mm(skull, kx)
	if theme.get("mud", false):
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.04
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.16, 0.11, 0.06)
		mm.roughness = 0.15
		disc.material = mm
		var dx: Array = []
		for tag in ROOMS:
			var cs := room_cells(tag)
			for i in 3:
				var c: Vector2i = cs[rng.randi() % cs.size()]
				var k := rng.randf_range(1.2, 2.4)
				dx.append(Transform3D(Basis.from_scale(Vector3(k, 1.0, k * rng.randf_range(0.6, 1.0))).rotated(Vector3.UP, rng.randf() * TAU),
					cell_center(c.x, c.y) + Vector3(0, 0.01, 0)))
		_mm(disc, dx)


func _mm(mesh: Mesh, xs: Array) -> void:
	if xs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


# ------------------------------------------------------------------ ambiance (brouillard aux couleurs du thème)

func _set_mood(on: bool) -> void:
	if _env == null:
		var we: Array = main.find_children("*", "WorldEnvironment", true, false)
		if we.is_empty():
			return
		_env = (we[0] as WorldEnvironment).environment
	if _env == null:
		return
	var suns: Array = main.find_children("*", "DirectionalLight3D", true, false)
	if on:
		# donjon fermé : nuit noire au-dessus des murs, plus de soleil, lumière des torches
		_env_saved = {"bg": _env.background_mode, "bgc": _env.background_color, "c": _env.fog_light_color, "d": _env.fog_density,
			"fs": _env.fog_sky_affect, "as": _env.ambient_light_source, "a": _env.ambient_light_color, "ae": _env.ambient_light_energy,
			"vf": _env.volumetric_fog_enabled, "sun": suns.map(func(l): return [l, l.light_energy])}
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = theme["bg"]
		_env.fog_light_color = theme["fog"]
		_env.fog_density = 0.014
		_env.fog_sky_affect = 1.0
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = theme["amb"]
		_env.ambient_light_energy = 0.55
		_env.volumetric_fog_enabled = false
		for l in suns:
			l.light_energy = 0.06
	elif not _env_saved.is_empty():
		_env.background_mode = _env_saved["bg"]
		_env.background_color = _env_saved["bgc"]
		_env.fog_light_color = _env_saved["c"]
		_env.fog_density = _env_saved["d"]
		_env.fog_sky_affect = _env_saved["fs"]
		_env.ambient_light_source = _env_saved["as"]
		_env.ambient_light_color = _env_saved["a"]
		_env.ambient_light_energy = _env_saved["ae"]
		_env.volumetric_fog_enabled = _env_saved["vf"]
		for pair in _env_saved["sun"]:
			if is_instance_valid(pair[0]):
				pair[0].light_energy = pair[1]
		_env_saved = {}

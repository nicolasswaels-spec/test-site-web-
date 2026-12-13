extends Node
## Donjon « LE DOMAINE DE LA RONCE » (classeur, onglet « Donjon »).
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

const ORIGIN := Vector3(5000.0, 0.0, 5000.0)   # coin du plan (loin du monde : x > X_MIN)
const X_MIN := 4000.0
const FLOOR_Y := 0.0
const WALL_Y := -20.0                          # « sol » d'une case de mur (infranchissable pour les créatures)
const WALL_H := 6.0
const QUEST := "infiltrer_ronce"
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
var root: Node3D                 # le donjon construit (null dehors)
var boss: Node3D = null
var boss_dead := false
var exits: Array = []            # [position, texte] des portails de sortie
var cell: float = AD.V["dungeon.cell"]
var _env: Environment = null
var _env_saved := {}
var _boss_announced := false
const ROOMS := ["1", "2", "3", "4", "5", "B"]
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
var closed_cells := {}           # case de couloir derrière une porte fermée -> true (infranchissable)


# ------------------------------------------------------------------ plan

func _ch(cx: int, cz: int) -> String:
	if cz < 0 or cz >= PLAN.size() or cx < 0 or cx >= String(PLAN[cz]).length():
		return "#"
	return String(PLAN[cz])[cx]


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
	for cz in PLAN.size():
		for cx in String(PLAN[cz]).length():
			if _ch(cx, cz) == tag:
				out.append(Vector2i(cx, cz))
	return out


func room_center(tag: String) -> Vector3:
	var cs := room_cells(tag)
	var sum := Vector3.ZERO
	for c in cs:
		sum += cell_center(c.x, c.y)
	return sum / maxf(1.0, cs.size())


# ------------------------------------------------------------------ entrée / sortie

func entrance() -> Vector3:
	var x: float = AD.V["dungeon.entrance_x"]
	var z: float = AD.V["dungeon.entrance_z"]
	return Vector3(x, main.stream.ground_y(x, z) if main and main.stream else 0.0, z)


## Où l'on ressort (et où la sauvegarde nous remet) : devant l'arche, côté stèle.
func exit_spot() -> Vector3:
	var e := entrance()
	var away := Vector3(2.0 - e.x, 0, 2.0 - e.z).normalized()
	var p := e + away * 4.5
	p.y = main.stream.height_at(p.x, p.z) + 0.4 if main and main.stream else 0.4
	return p


## Message d'interaction (main.gd, chaque image) : entrée près de l'arche, sorties dans le donjon.
func prompt(p) -> String:
	var act: bool = Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked()
	if active:
		for ex in exits:
			if p.global_position.distance_to(ex[0]) < 3.0:
				if act:
					leave(p)
				return "[E / X] " + String(ex[1])
		return ""
	var e := entrance()
	if Vector2(p.global_position.x - e.x, p.global_position.z - e.z).length() > 4.5:
		return ""
	var keys: int = Items.count(p, "key_ronce")
	var cost := int(AD.V["dungeon.key_cost"])
	if has_run():
		var n := int(Settings.dungeon_run.get("cleared", 0))
		if act and not p.hud.confirm_panel.visible:
			p.hud.choice(String(AD.V["dungeon.name"]),
				"Ta progression est gardée : %d salle%s libérée%s sur %d.\nREPRENDRE : sans clé, là où tu t'étais arrêté.\nRECOMMENCER : tout depuis le début, contre une clé de ronce (tu en as %d)." % [n, "s" if n > 1 else "", "s" if n > 1 else "", ROOMS.size(), keys],
				"REPRENDRE (SALLE %d)" % mini(n + 1, ROOMS.size()), "RECOMMENCER (1 CLÉ)",
				func(): enter(p, true),
				func():
					if keys < maxi(1, cost):
						p.hud.show_center("IL TE FAUT UNE CLÉ", "Recommencer demande une CLÉ DE RONCE (création à la sphère).", 3.0)
					else:
						enter(p, false))
		return "[E / X] %s : REPRENDRE ou RECOMMENCER" % String(AD.V["dungeon.name"])
	if keys < maxi(1, cost):
		if act:
			p.hud.show_center("LE PASSAGE EST SCELLÉ", "Il faut une CLÉ DE RONCE (création à la sphère, ou quête de la sphère).", 3.0)
			Sfx.play("hit", -6.0, 0.6)
		return "[E / X] %s   ·   clé de ronce requise" % String(AD.V["dungeon.name"])
	if act:
		enter(p)
	return "[E / X] ENTRER : %s   (clé de ronce : %d)" % [String(AD.V["dungeon.name"]), keys]


## Course en cours (progression sauvegardée) ?
func has_run() -> bool:
	return Settings.dungeon_run.has("cleared")


## resume : reprendre la course sauvegardée (sans clé) ; sinon nouvelle course (clé consommée).
func enter(p, resume := false) -> void:
	if active:
		return
	if resume and has_run():
		cleared = clampi(int(Settings.dungeon_run["cleared"]), 0, ROOMS.size() - 1)
	else:
		var cost := int(AD.V["dungeon.key_cost"])
		if cost > 0:
			Items.add(p, "key_ronce", -cost)
		cleared = 0
	Settings.dungeon_run = {"cleared": cleared}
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
	p.hud.flash_message(("Reprise : salle %d" % (cleared + 1)) if cleared > 0 else "Les ronces se referment derrière toi...")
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
	p.hud.show_center("LE GRAND ARBRE MORT", "Tu ressors du Domaine de la ronce.", 2.5)
	if main.has_method("save_now"):
		main.save_now()


## Referme le donjon (sortie, mort).
func close() -> void:
	active = false
	if main and main.stream:
		main.stream.dungeon = null
	if root:
		root.queue_free()
	root = null
	boss = null
	exits.clear()
	doors.clear()
	closed_cells.clear()
	mobs.clear()
	fight = ""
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
	for row in PLAN:
		w = maxi(w, String(row).length())
	var size := Vector3(w * cell, 1.0, PLAN.size() * cell)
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
	for cz in PLAN.size():
		for cx in w:
			if not _is_floor(cx, cz):
				continue
			var corridor := _ch(cx, cz) == "."
			var tile := ("floor_dirt_large_rocky" if rng.randf() < 0.3 else "floor_dirt_large") if corridor \
				else ("floor_tile_large_rocks" if rng.randf() < 0.22 else "floor_tile_large")
			_put(tile, cell_center(cx, cz) + Vector3(0, -0.07, 0), rng.randi_range(0, 3) * PI * 0.5, k)
	# murs de collision : cases de mur qui touchent le sol, regroupées par rangées
	for cz in PLAN.size():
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
	var torch_i := 0
	for cz in PLAN.size():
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
				elif tag != "." and rng.randf() < 0.35:
					_put(["banner_patternA_red", "banner_thin_red", "banner_triple_red"][rng.randi() % 3], wc, yaw, k * 0.95)
				# ronces qui grimpent sur la pierre
				if rng.randf() < 0.75:
					var vc := edge - dv * 0.12 + side * rng.randf_range(-0.3, 0.3) * cell + Vector3(0, rng.randf_range(0.8, WALL_H * 0.55), 0)
					var ang := rng.randf_range(0.4, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
					var axis := (side * sin(ang) + Vector3.UP * cos(ang)).normalized()
					vine_xf.append(_thorn_xform(vc - axis * cell * 0.65, axis, 1.0))
					for t in 4:
						var tp2 := vc + axis * rng.randf_range(-2.0, 2.0) - dv * 0.2
						var out := (-dv + Vector3(0, rng.randf_range(-0.3, 0.5), 0) + side * rng.randf_range(-0.4, 0.4)).normalized()
						thorn_xf.append(_thorn_xform(tp2, out, rng.randf_range(0.35, 0.7)))
	# piliers aux sommets de la grille qui séparent deux bords de mur
	for vz in PLAN.size() + 1:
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
	m.albedo_color = Color(1.0, 0.62, 0.22)
	fl.material_override = m
	fl.position = pos + Vector3(0, -0.15, 0)
	root.add_child(fl)
	if n_lights >= MAX_TORCH_LIGHTS:
		return
	n_lights += 1
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.55, 0.25)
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
	for tag in ["E", "1", "2", "3", "4", "5", "B"]:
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
	m.albedo_color = Color(0.12, 0.04, 0.05)
	m.roughness = 0.6
	m.emission_enabled = true
	m.emission = Color(0.6, 0.06, 0.03)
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
	m.albedo_color = Color(0.2, 0.08, 0.09)
	m.roughness = 0.9
	cyl.material = m
	mm.mesh = cyl
	mm.instance_count = xs.size()
	for i in xs.size():
		var t: Transform3D = xs[i]
		mm.set_instance_transform(i, Transform3D(t.basis, t.origin + t.basis.y.normalized() * (cell * 0.65 - 0.5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)


## Lumière d'appoint rouge au centre de chaque salle (plus forte chez le maître).
func _lights() -> void:
	for tag in ["E", "1", "2", "3", "4", "5", "B"]:
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.25, 0.15) if not tag in ["E", "B"] else Color(1.0, 0.6, 0.4)
		li.light_energy = 1.3 if tag == "B" else 0.8
		li.omni_range = 26.0 if tag == "B" else 18.0
		li.position = room_center(tag) + Vector3(0, 5.0, 0)
		root.add_child(li)


## Portails de sortie : salle d'entrée (renoncer) ; salle du maître (après sa défaite).
func _portals() -> void:
	var e := room_center("E") + Vector3(-6.0, 0, 0)
	root.add_child(_portal(e, Color(1.0, 0.55, 0.3)))
	exits.append([e, "QUITTER LE DOMAINE"])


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
	if cleared >= ROOMS.size():
		return
	var bc := room_center("B") + Vector3(cell * 2.5, 0, 0)
	boss = main.stream._add_creature(root, BrambleScript, bc, {"alpha": true})
	boss.slain.connect(_on_boss_slain)
	boss.yaw = PI * 0.5   # face à l'entrée de la salle (-X)


## Un Ronceux apparaît dans la salle, à l'écart du joueur (gerbe d'épines).
func _spawn_in(tag: String, lv: int, p) -> void:
	var cs := room_cells(tag)
	cs.shuffle()
	var pick := cs[0]
	for c in cs:
		var d := cell_center(c.x, c.y).distance_to(p.global_position)
		if d > 8.0 and d < 20.0:
			pick = c
			break
	var pos := cell_center(pick.x, pick.y) + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var m: Node3D = main.stream._add_creature(root, BrambleScript, pos, {"level": lv})
	mobs.append(m)
	if main.has_method("spawn_impact"):
		main.spawn_impact(pos + Vector3(0, 0.3, 0), Vector3.UP, Color(0.75, 0.12, 0.08), 16, 1.4)
	Sfx.play_3d("hit", pos, -2.0, 0.55)


func _alive_mobs() -> int:
	var n := 0
	for m in mobs:
		if is_instance_valid(m) and not m.dead:
			n += 1
	return n


## Ronceux restants dans la salle en cours (à venir + en vie).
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
		return "Salle du maître : terrasse le Ronceux alpha"
	if fight != "":
		return "Salle %d / %d · Ronceux restants : %d" % [_room_index(fight) + 1, ROOMS.size(), monsters_left()]
	return "Salles libérées : %d / %d · avance vers la salle suivante" % [cleared, ROOMS.size()]


func _start_fight(tag: String, p) -> void:
	fight = tag
	mobs.clear()
	_update_doors()
	if tag == "B":
		boss_t = 0.0
		next_add = float(AD.V["alpha.add_first"])
		add_lv = 1
		_boss_announced = true
		p.hud.show_center(String(AD.V["alpha.name"]), "Le maître du Domaine de la ronce · les portes se referment", 2.5)
		return
	var i := _room_index(tag)
	fight_lv = int(round(lerpf(float(AD.V["dungeon.lv_first"]), float(AD.V["dungeon.lv_last"]), i / 4.0)))
	to_spawn = int(AD.V["dungeon.per_room"])
	spawn_t = float(AD.V["dungeon.first_spawn"])
	p.hud.show_center("SALLE %d" % (i + 1), "Les portes se referment : vaincs les Ronceux (niveau %d) pour passer." % fight_lv, 2.5)


func _room_cleared(p) -> void:
	cleared += 1
	fight = ""
	Settings.dungeon_run = {"cleared": cleared}
	_update_doors()
	p.hud.show_center("SALLE LIBÉRÉE", "La porte vers la salle suivante s'ouvre.", 2.5)
	Sfx.play("coin", -3.0, 0.9)
	if main.has_method("save_now"):
		main.save_now()


func _on_boss_slain() -> void:
	boss_dead = true
	fight = ""
	cleared = ROOMS.size()
	Settings.dungeon_run = {}   # course terminée : la prochaine demande une clé
	for m in mobs:   # les renforts se fanent
		if is_instance_valid(m) and not m.dead:
			if main.has_method("spawn_impact"):
				main.spawn_impact(m.global_position + Vector3(0, 0.6, 0), Vector3.UP, Color(0.4, 0.1, 0.08), 10, 1.0)
			m.queue_free()
	mobs.clear()
	_update_doors()
	if Settings.side_quests.get(QUEST, {}).get("state", "") == "active":
		Settings.side_quests[QUEST]["state"] = "done"
	var pos := room_center("B")
	if root:
		root.add_child(_portal(pos, Color(1.0, 0.75, 0.35)))
	exits.append([pos, "SORTIR DU DOMAINE"])
	var p = main.players[0] if main and not main.players.is_empty() else null
	if p and p.hud:
		p.hud.show_center("LE MAÎTRE DU DOMAINE EST VAINCU", "Un portail de sortie s'ouvre au centre de la salle." + ("\nRetourne à la sphère pour valider la quête." if Settings.side_quests.get(QUEST, {}).get("state", "") == "done" else ""), 4.0)
	Sfx.play("coin", -2.0, 0.8)
	if main.has_method("save_now"):
		main.save_now()


func _process(delta: float) -> void:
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
		if not is_instance_valid(boss) or boss.dead:
			return
		boss_t += delta
		if boss_t >= next_add:
			if _alive_mobs() < int(AD.V["alpha.adds_max"]):
				_spawn_in("B", add_lv, p)
				add_lv = mini(add_lv + 1, int(AD.V["alpha.add_lv_max"]))
				next_add += float(AD.V["alpha.add_every"])
		return
	if to_spawn > 0:
		spawn_t -= delta
		if spawn_t <= 0.0:
			_spawn_in(fight, fight_lv, p)
			to_spawn -= 1
			spawn_t = float(AD.V["dungeon.spawn_delay"])
	elif _alive_mobs() == 0:
		_room_cleared(p)


# ------------------------------------------------------------------ ambiance (brouillard rouge)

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
		_env.background_color = Color(0.025, 0.01, 0.02)
		_env.fog_light_color = Color(0.06, 0.035, 0.045)
		_env.fog_density = 0.014
		_env.fog_sky_affect = 1.0
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.42, 0.3, 0.36)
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

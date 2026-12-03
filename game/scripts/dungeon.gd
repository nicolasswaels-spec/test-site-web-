extends Node
## Donjon « LE DOMAINE DE LA RONCE » (classeur, onglet « Donjon »).
##  - Entrée : une arche de ronces au portail rouge, près du Grand Arbre Mort (pois.gd, lieu « arbre ») ;
##    on y entre avec une CLÉ DE RONCE (consommée : dungeon.key_cost).
##  - Le donjon est construit loin du monde (ORIGIN) : un plan en grille (PLAN) de salles et de couloirs,
##    fermé par des murs de ronces de WALL_H m. world_stream.ground_y() renvoie le sol du donjon (floor_y)
##    tant qu'il existe : les créatures s'y déplacent comme dehors, les murs comptent comme de l'eau profonde.
##  - 5 salles de Ronceux (dungeon.per_room chacune, niveau 1 dans la première ... 5 dans la dernière),
##    puis la salle du maître : le RONCEUX ALPHA (creature_bramble.gd, alpha = true).
##  - Le maître vaincu : quête secondaire « Infiltrer le domaine des ronces » remplie, portail de sortie
##    au centre de sa salle. Un portail de sortie existe aussi dans la salle d'entrée (on peut renoncer).
##  - Mort dans le donjon : réveil à la stèle (main.gd), le donjon se referme. Sauvegarde : devant l'entrée.

const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")
const Nature = preload("res://scripts/nature.gd")
const BrambleScript = preload("res://scripts/creature_bramble.gd")

const ORIGIN := Vector3(5000.0, 0.0, 5000.0)   # coin du plan (loin du monde : x > X_MIN)
const X_MIN := 4000.0
const FLOOR_Y := 0.0
const WALL_Y := -20.0                          # « sol » d'une case de mur (infranchissable pour les créatures)
const WALL_H := 7.0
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
	return FLOOR_Y if _is_floor(c.x, c.y) else WALL_Y


func contains(x: float, _z: float) -> bool:
	return x > X_MIN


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
	if keys < maxi(1, cost):
		if act:
			p.hud.show_center("LE PASSAGE EST SCELLÉ", "Il faut une CLÉ DE RONCE (création à la sphère, ou quête de la sphère).", 3.0)
			Sfx.play("hit", -6.0, 0.6)
		return "[E / X] %s   ·   clé de ronce requise" % String(AD.V["dungeon.name"])
	if act:
		enter(p)
	return "[E / X] ENTRER : %s   (clé de ronce : %d)" % [String(AD.V["dungeon.name"]), keys]


func enter(p) -> void:
	if active:
		return
	var cost := int(AD.V["dungeon.key_cost"])
	if cost > 0:
		Items.add(p, "key_ronce", -cost)
	_build()
	active = true
	main.stream.dungeon = self
	var start := room_center("E")
	p.global_position = start + Vector3(-3.0, 0.4, 0)
	p.velocity = Vector3.ZERO
	p.rotation.y = -PI * 0.5      # regard vers +X : le premier couloir
	_set_mood(true)
	Sfx.play("coin", -4.0, 0.5)
	p.hud.show_center(String(AD.V["dungeon.name"]), "Les ronces se referment derrière toi...", 3.0)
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
	_set_mood(false)


# ------------------------------------------------------------------ construction

func _build() -> void:
	root = Node3D.new()
	root.name = "Dungeon"
	main.add_child(root)
	boss_dead = false
	_boss_announced = false
	exits.clear()
	var body := StaticBody3D.new()
	root.add_child(body)
	var w := 0
	for row in PLAN:
		w = maxi(w, String(row).length())
	var size := Vector3(w * cell, 1.0, PLAN.size() * cell)
	# sol : un seul plateau (les murs couvrent le reste)
	var floor_cs := CollisionShape3D.new()
	var fb := BoxShape3D.new()
	fb.size = size
	floor_cs.shape = fb
	floor_cs.position = ORIGIN + Vector3(size.x * 0.5, FLOOR_Y - 0.5, size.z * 0.5)
	body.add_child(floor_cs)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x, size.z)
	floor_mi.mesh = pm
	floor_mi.material_override = _floor_mat()
	floor_mi.position = ORIGIN + Vector3(size.x * 0.5, FLOOR_Y, size.z * 0.5)
	root.add_child(floor_mi)
	# murs : cases de mur qui touchent le sol, regroupées par rangées
	var wall_mat := _wall_mat()
	var thorn_xf: Array = []
	var vine_xf: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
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
			var c := ORIGIN + Vector3((x0 + n * 0.5) * cell, FLOOR_Y + WALL_H * 0.5, (cz + 0.5) * cell)
			var bs := Vector3(n * cell, WALL_H, cell)
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = bs + Vector3(0, 6.0, 0)
			cs.shape = b
			cs.position = c + Vector3(0, 3.0, 0)
			body.add_child(cs)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = bs
			mi.mesh = bm
			mi.material_override = wall_mat
			mi.position = c
			root.add_child(mi)
		# épines sur les faces tournées vers le sol
	for cz in PLAN.size():
		for cx in w:
			if _is_floor(cx, cz):
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not _is_floor(cx + d.x, cz + d.y):
					continue
				var face := cell_center(cx, cz) + Vector3(d.x, 0, d.y) * cell * 0.5
				var side := Vector3(d.y, 0, d.x)
				# tiges de ronce tressées en travers de la face
				for i in 3:
					var vc := face + side * rng.randf_range(-0.3, 0.3) * cell + Vector3(0, rng.randf_range(1.2, WALL_H - 1.0), 0) + Vector3(d.x, 0, d.y) * 0.15
					var ang := rng.randf_range(0.5, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
					var axis := (side * sin(ang) + Vector3.UP * cos(ang)).normalized()
					vine_xf.append(_thorn_xform(vc - axis * cell * 0.65, axis, 1.0))
				for i in 9:
					var pos := face + side * rng.randf_range(-0.48, 0.48) * cell + Vector3(0, rng.randf_range(0.4, WALL_H + 0.3), 0)
					var out := Vector3(d.x, rng.randf_range(-0.25, 0.45), d.y).normalized()
					thorn_xf.append(_thorn_xform(pos, out, rng.randf_range(0.6, 1.4)))
				# ronces qui dépassent du haut des murs
				for i in 3:
					var pos2 := face + side * rng.randf_range(-0.45, 0.45) * cell + Vector3(-d.x, 0, -d.y) * rng.randf_range(0.3, 2.5) + Vector3(0, WALL_H, 0)
					thorn_xf.append(_thorn_xform(pos2, Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(-0.4, 0.4)).normalized(), rng.randf_range(1.2, 2.4)))
	_thorns(thorn_xf)
	_vines(vine_xf)
	_decor(rng, w)
	_lights()
	_portals()
	_spawn_monsters(rng)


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
	cone.bottom_radius = 0.16
	cone.height = 1.0
	cone.radial_segments = 5
	cone.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.04, 0.05)
	m.roughness = 0.7
	m.emission_enabled = true
	m.emission = Color(0.55, 0.05, 0.03)
	m.emission_energy_multiplier = 0.35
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
	cyl.top_radius = 0.22
	cyl.bottom_radius = 0.3
	cyl.height = cell * 1.3
	cyl.radial_segments = 6
	cyl.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/nature/PineTree_Bark.png")
	m.albedo_color = Color(0.16, 0.07, 0.08)
	m.roughness = 0.9
	cyl.material = m
	mm.mesh = cyl
	mm.instance_count = xs.size()
	for i in xs.size():
		var t: Transform3D = xs[i]
		# _thorn_xform place la base à l'origine : on recentre la tige (hauteur cell × 1,3)
		mm.set_instance_transform(i, Transform3D(t.basis, t.origin + t.basis.y.normalized() * (cell * 0.65 - 0.5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)


func _wall_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/nature/PineTree_Bark.png")
	m.albedo_color = Color(0.36, 0.16, 0.17)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission = Color(0.25, 0.02, 0.01)
	m.emission_energy_multiplier = 0.25
	return m


func _floor_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.12, 0.11)
	m.roughness = 1.0
	var n := FastNoiseLite.new()
	n.frequency = 0.04
	var nt := NoiseTexture2D.new()
	nt.noise = n
	nt.seamless = true
	nt.width = 256
	nt.height = 256
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.42, 0.38))
	g.set_color(1, Color(1.0, 0.85, 0.75))
	nt.color_ramp = g
	m.albedo_texture = nt
	m.uv1_scale = Vector3(30, 20, 1)
	return m


## Plantes rouges, rochers et arbres morts posés sur le sol et en haut des murs.
func _decor(rng: RandomNumberGenerator, w: int) -> void:
	var plants: Array = [Nature.red_plant(1), Nature.red_plant(2)]
	var rocks: Array = [Nature.rock(1), Nature.rock(3)]
	var dead: Array = [Nature.dead_tree(1), Nature.dead_tree(3)]
	for cz in PLAN.size():
		for cx in w:
			var c := cell_center(cx, cz)
			if _is_floor(cx, cz):
				if rng.randf() < 0.55:
					var mi := MeshInstance3D.new()
					mi.mesh = plants[rng.randi() % 2]
					mi.position = c + Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5))
					mi.rotation.y = rng.randf() * TAU
					mi.scale = Vector3.ONE * rng.randf_range(0.8, 1.6)
					root.add_child(mi)
				if rng.randf() < 0.12 and _ch(cx, cz) != ".":
					var r := MeshInstance3D.new()
					r.mesh = rocks[rng.randi() % 2]
					r.position = c + Vector3(rng.randf_range(-2.0, 2.0), -0.1, rng.randf_range(-2.0, 2.0))
					r.rotation.y = rng.randf() * TAU
					r.scale = Vector3.ONE * rng.randf_range(0.5, 0.9)
					root.add_child(r)
			elif _borders_floor(cx, cz) and rng.randf() < 0.16:
				var t := MeshInstance3D.new()
				t.mesh = dead[rng.randi() % 2]
				t.position = c + Vector3(0, WALL_H - 0.3, 0)
				t.rotation.y = rng.randf() * TAU
				t.scale = Vector3.ONE * rng.randf_range(1.1, 1.7)
				root.add_child(t)


func _lights() -> void:
	for tag in ["E", "1", "2", "3", "4", "5", "B"]:
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.3, 0.15) if tag != "E" else Color(1.0, 0.6, 0.35)
		li.light_energy = 2.2 if tag == "B" else 1.5
		li.omni_range = 30.0 if tag == "B" else 22.0
		li.position = room_center(tag) + Vector3(0, 5.5, 0)
		root.add_child(li)
		# graine de ronce rougeoyante au plafond de lumière (repère visuel)
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.35
		sm.height = 0.7
		s.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.25, 0.1)
		s.material_override = m
		s.position = li.position
		root.add_child(s)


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


func _spawn_monsters(rng: RandomNumberGenerator) -> void:
	var per := int(AD.V["dungeon.per_room"])
	var lv0 := int(AD.V["dungeon.lv_first"])
	var lv1 := int(AD.V["dungeon.lv_last"])
	for i in 5:
		var tag := str(i + 1)
		var lv := int(round(lerpf(lv0, lv1, i / 4.0)))
		var cs := room_cells(tag)
		cs.shuffle()
		for k in mini(per, cs.size()):
			var c := cell_center(cs[k].x, cs[k].y) + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
			main.stream._add_creature(root, BrambleScript, c, {"level": lv})
	# le maître, au fond de sa salle
	var bc := room_center("B") + Vector3(cell * 2.5, 0, 0)
	main.stream._add_creature(root, BrambleScript, bc, {"alpha": true})
	for ch in root.get_children():
		if ch.get("alpha"):
			boss = ch
			ch.slain.connect(_on_boss_slain)
			ch.yaw = PI * 0.5   # face à l'entrée de la salle (-X)


func monsters_left() -> int:
	var n := 0
	if root:
		for ch in root.get_children():
			if ch is BrambleScript and not ch.dead:
				n += 1
	return n


func _on_boss_slain() -> void:
	boss_dead = true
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


func _process(_d: float) -> void:
	if not active or main == null or main.players.is_empty():
		return
	var p = main.players[0]
	if not _boss_announced and is_instance_valid(boss) and not boss.dead and p.global_position.distance_to(room_center("B")) < cell * 4.0:
		_boss_announced = true
		p.hud.show_center(String(AD.V["alpha.name"]), "Le maître du Domaine de la ronce", 2.5)


# ------------------------------------------------------------------ ambiance (brouillard rouge)

func _set_mood(on: bool) -> void:
	if _env == null:
		var we: Array = main.find_children("*", "WorldEnvironment", true, false)
		if we.is_empty():
			return
		_env = (we[0] as WorldEnvironment).environment
	if _env == null:
		return
	if on:
		_env_saved = {"c": _env.fog_light_color, "d": _env.fog_density, "a": _env.ambient_light_color, "ae": _env.ambient_light_energy}
		_env.fog_light_color = Color(0.2, 0.05, 0.06)
		_env.fog_density = 0.009
		_env.ambient_light_color = Color(0.55, 0.3, 0.3)
	elif not _env_saved.is_empty():
		_env.fog_light_color = _env_saved["c"]
		_env.fog_density = _env_saved["d"]
		_env.ambient_light_color = _env_saved["a"]
		_env.ambient_light_energy = _env_saved["ae"]
		_env_saved = {}

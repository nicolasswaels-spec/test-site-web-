extends Node3D
## Près de la sphère de départ : la TABLE DE CRÉATION (craft_table.gd) et l'ENCLOS (pen_menu.gd), en bois
## (formes simples, à remplacer par des modèles plus tard). L'enclos montre les animaux qu'on y a placés
## (Settings.pen), qui flânent derrière la clôture, et un coffre (Settings.pen_chest) qui brille quand il est
## plein. Ce nœud fait produire l'enclos (Pets.pen_tick) : seulement pendant le jeu (il s'arrête en pause / menus).
## Posé par main.gd (_build_homestead) ; positions relatives à la sphère : TABLE_OFF, PEN_OFF.

const Pets = preload("res://scripts/pets.gd")
const Mats = preload("res://scripts/mats.gd")
const TABLE_OFF := Vector3(-6.5, 0, 5.0)
const PEN_OFF := Vector3(-11.0, 0, -6.0)
const PEN_HALF := Vector2(5.0, 4.0)       # demi-largeur (x), demi-profondeur (z) de l'enclos
const MODELS := {"moss": ["res://assets/creatures/moss.glb", 1.5], "fawn": ["res://assets/creatures/fawn.glb", 0.0]}

var main
var table: Node3D
var pen: Node3D
var chest_glow: OmniLight3D
var animals := {}          # id d'animal -> {node, target, t}
var _sync_t := 0.0
var _rng := RandomNumberGenerator.new()


func setup(m, orb_pos: Vector3) -> void:
	main = m
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.28, 0.16)
	wood.roughness = 0.95
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.28, 0.18, 0.1)
	dark.roughness = 0.95
	# --- table de création : plateau, pieds, quelques outils et un établi
	table = Node3D.new()
	table.position = _ground(orb_pos + TABLE_OFF)
	table.rotation.y = 0.5
	add_child(table)
	_box(table, Vector3(2.2, 0.12, 1.1), Vector3(0, 0.95, 0), wood, true)
	for x in [-0.95, 0.95]:
		for z in [-0.42, 0.42]:
			_box(table, Vector3(0.12, 0.9, 0.12), Vector3(x, 0.45, z), dark, false)
	_box(table, Vector3(0.5, 0.08, 0.3), Vector3(-0.5, 1.05, 0.1), dark, false)      # planchette
	_box(table, Vector3(0.06, 0.06, 0.45), Vector3(0.35, 1.05, -0.1), Color(0.55, 0.55, 0.6), false)   # outil
	_box(table, Vector3(0.18, 0.1, 0.1), Vector3(0.35, 1.06, 0.16), Color(0.45, 0.45, 0.5), false)
	var flask := MeshInstance3D.new()   # fiole (herboriste)
	var fm := SphereMesh.new()
	fm.radius = 0.1
	fm.height = 0.2
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.4, 0.95, 0.6, 0.8)
	fmat.emission_enabled = true
	fmat.emission = Color(0.3, 0.9, 0.5)
	fmat.emission_energy_multiplier = 0.8
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.material = fmat
	flask.mesh = fm
	flask.position = Vector3(0.8, 1.12, 0.15)
	table.add_child(flask)
	var tl := OmniLight3D.new()
	tl.light_color = Color(1.0, 0.8, 0.5)
	tl.light_energy = 0.8
	tl.omni_range = 3.5
	tl.position = Vector3(0, 1.8, 0)
	table.add_child(tl)
	# --- enclos : poteaux + deux lisses par côté (collision), coffre devant
	pen = Node3D.new()
	pen.position = _ground(orb_pos + PEN_OFF)
	add_child(pen)
	var hx := PEN_HALF.x
	var hz := PEN_HALF.y
	var posts: Array[Vector3] = []
	for i in 6:
		var f := i / 5.0
		posts.append(Vector3(lerpf(-hx, hx, f), 0, -hz))
		posts.append(Vector3(lerpf(-hx, hx, f), 0, hz))
	for i in range(1, 5):
		var f := i / 5.0
		posts.append(Vector3(-hx, 0, lerpf(-hz, hz, f)))
		posts.append(Vector3(hx, 0, lerpf(-hz, hz, f)))
	for pp in posts:
		_box(pen, Vector3(0.16, 1.2, 0.16), Vector3(pp.x, _ly(pp) + 0.6, pp.z), dark, false)
	for side in [[Vector3(0, 0, -hz), Vector3(hx * 2, 0, 0)], [Vector3(0, 0, hz), Vector3(hx * 2, 0, 0)],
			[Vector3(-hx, 0, 0), Vector3(0, 0, hz * 2)], [Vector3(hx, 0, 0), Vector3(0, 0, hz * 2)]]:
		var c: Vector3 = side[0]
		var ext: Vector3 = side[1]
		var sz := Vector3(maxf(ext.x, 0.1), 0.1, maxf(ext.z, 0.1))
		for y in [0.45, 0.95]:
			_box(pen, sz, Vector3(c.x, _ly(c) + y, c.z), wood, false)
		var body := StaticBody3D.new()   # mur invisible : on ne traverse pas la clôture
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(sz.x, 1.3, sz.z)
		cs.shape = bs
		cs.position = Vector3(c.x, _ly(c) + 0.65, c.z)
		body.add_child(cs)
		pen.add_child(body)
	# panneau
	_box(pen, Vector3(1.4, 0.5, 0.06), Vector3(0, _ly(Vector3(0, 0, hz)) + 1.5, hz + 0.05), wood, false)
	_box(pen, Vector3(0.1, 1.6, 0.1), Vector3(0, _ly(Vector3(0, 0, hz)) + 0.8, hz + 0.05), dark, false)
	# coffre (assets/chests/chest.glb) contre la clôture, côté sphère
	var cpos := Vector3(hx + 0.9, 0, hz - 1.0)
	if ResourceLoader.exists("res://assets/chests/chest.glb"):
		var ch := (load("res://assets/chests/chest.glb") as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(ch, "res://assets/chests/chest.glb")
		ch.position = Vector3(cpos.x, _ly(cpos), cpos.z)
		ch.rotation.y = -PI * 0.5
		pen.add_child(ch)
	chest_glow = OmniLight3D.new()
	chest_glow.light_color = Color(1.0, 0.85, 0.4)
	chest_glow.omni_range = 2.5
	chest_glow.light_energy = 0.0
	chest_glow.position = Vector3(cpos.x, _ly(cpos) + 1.0, cpos.z)
	pen.add_child(chest_glow)
	_sync_animals()


func _ground(p: Vector3) -> Vector3:
	var y: float = main.stream.ground_y(p.x, p.z) if main and main.get("stream") else 0.0
	return Vector3(p.x, y, p.z)


## Hauteur du sol sous un point local de l'enclos (le sol de la clairière est presque plat).
func _ly(local: Vector3) -> float:
	if main == null or main.get("stream") == null:
		return 0.0
	var w := pen.position + local
	return main.stream.ground_y(w.x, w.z) - pen.position.y


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat_or_col, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	if mat_or_col is Color:
		var m := StandardMaterial3D.new()
		m.albedo_color = mat_or_col
		m.metallic = 0.5
		bm.material = m
	else:
		bm.material = mat_or_col
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(size.x, pos.y + size.y * 0.5, size.z)
		cs.shape = bs
		cs.position = Vector3(pos.x, (pos.y + size.y * 0.5) * 0.5, pos.z)
		body.add_child(cs)
		parent.add_child(body)
	return mi


func near_table(p: Node3D) -> bool:
	return table != null and p.global_position.distance_to(table.global_position) < 2.6


func near_pen(p: Node3D) -> bool:
	if pen == null:
		return false
	var l := p.global_position - pen.global_position
	return absf(l.x) < PEN_HALF.x + 2.4 and absf(l.z) < PEN_HALF.y + 2.4 and absf(l.y) < 4.0


func table_pos() -> Vector3:
	return table.global_position if table else Vector3.ZERO


func pen_pos() -> Vector3:
	return pen.global_position if pen else Vector3.ZERO


func _process(delta: float) -> void:
	Pets.pen_tick(delta, main.hud if main else null)
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = 0.5
		_sync_animals()
		chest_glow.light_energy = 1.2 if Pets.chest_total() > 0 else 0.0
	var tm := Time.get_ticks_msec() * 0.001
	for id in animals:
		var a: Dictionary = animals[id]
		var n: Node3D = a["node"]
		a["t"] = float(a["t"]) - delta
		if float(a["t"]) <= 0.0:
			a["t"] = _rng.randf_range(2.0, 5.0)
			a["target"] = Vector3(_rng.randf_range(-PEN_HALF.x + 1.0, PEN_HALF.x - 1.0), 0, _rng.randf_range(-PEN_HALF.y + 1.0, PEN_HALF.y - 1.0))
		var to: Vector3 = a["target"] - Vector3(n.position.x, 0, n.position.z)
		to.y = 0
		if to.length() > 0.2:
			var step := to.normalized() * minf(to.length(), delta * 1.2)
			n.position.x += step.x
			n.position.z += step.z
			n.rotation.y = lerp_angle(n.rotation.y, atan2(step.x, step.z), delta * 4.0)
		n.position.y = _ly(n.position) + (absf(sin(tm * 6.0 + float(id))) * 0.12 if a["sp"] == "moss" and to.length() > 0.2 else 0.0)


## Montre exactement les animaux de Settings.pen.
func _sync_animals() -> void:
	for id in animals.keys():
		if not Settings.pen.has(id):
			(animals[id]["node"] as Node3D).queue_free()
			animals.erase(id)
	for id in Settings.pen:
		if animals.has(id):
			continue
		var pt := Pets.get_pet(id)
		if pt.is_empty() or not MODELS.has(pt["sp"]):
			continue
		var path: String = MODELS[pt["sp"]][0]
		if not ResourceLoader.exists(path):
			continue
		var holder := Node3D.new()
		var inst := (load(path) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(inst, path)
		if pt["sp"] == "moss":
			inst.rotation.y = PI
			inst.scale = Vector3.ONE * float(MODELS["moss"][1])
		else:
			inst.scale = Vector3.ONE * float(load("res://scripts/adventure_data.gd").V["fawn.scale"]) * 0.8
		holder.add_child(inst)
		var start := Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-1.5, 1.5))
		holder.position = Vector3(start.x, _ly(start), start.z)
		pen.add_child(holder)
		animals[id] = {"node": holder, "target": start, "t": 0.0, "sp": pt["sp"]}

extends Node3D
## Près de la sphère de départ : la TABLE DE CRÉATION (craft_table.gd) et l'ENCLOS (pen_menu.gd), en bois
## (établi, outils et étal : modèles CC0 KayKit). L'enclos montre les animaux qu'on y a placés
## (Settings.pen), qui flânent derrière la clôture, et un coffre (Settings.pen_chest) qui brille quand il est
## plein. Ce nœud fait produire l'enclos (Pets.pen_tick) : seulement pendant le jeu (il s'arrête en pause / menus).
## Posé par main.gd (_build_homestead) ; positions relatives à la sphère : TABLE_OFF, PEN_OFF.

const Pets = preload("res://scripts/pets.gd")
const Mats = preload("res://scripts/mats.gd")
const TABLE_OFF := Vector3(-6.5, 0, 5.0)
const PEN_OFF := Vector3(-11.0, 0, -6.0)
const MERCHANT_OFF := Vector3(8.0, 0, 3.5)   # étal du marchand (merchant_menu.gd)
const PEN_HALF := Vector2(5.0, 4.0)       # demi-largeur (x), demi-profondeur (z) de l'enclos
const BITS := "res://assets/kaykit_bits/"        # KayKit (CC0) : établi, outils, nourriture, pièces
const MED := "res://assets/kaykit_medieval/"     # KayKit Medieval Hexagon (CC0) : étal de marché, caisses, tonneaux
const MARKET_SCALE := 3.4    # boutique KayKit (1,8 × 1 × 1,3 unités) -> ~6 m de large, ~3,3 m de haut
const MARKET_ROT := 0.0
const MARKET_Z := -1.3        # boutique en retrait : le marchand se tient devant
const TABLE_TINT := Color(0.55, 0.62, 0.9)    # établi KayKit (orange vif) ramené à un bois brun

var main
var table: Node3D
var pen: Node3D
var chest_glow: OmniLight3D
var merchant: Node3D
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
	# modèles CC0 KayKit (assets/kaykit_bits : établi, outils ; licence jointe)
	_solid(table, Vector3(2.25, 0.95, 1.2), Vector3.ZERO)
	_tint(_model(table, BITS + "table_medium_long.gltf", Vector3.ZERO, Vector3(0.75, 0.95, 0.6)), TABLE_TINT)
	_model(table, BITS + "blueprint.gltf", Vector3(-0.45, 0.95, 0.05), Vector3.ONE * 0.38, 0.2)
	_model(table, BITS + "handplane.gltf", Vector3(0.05, 0.95, -0.25), Vector3.ONE * 0.4, 1.3)
	_model(table, BITS + "hammer.gltf", Vector3(0.35, 0.99, 0.2), Vector3.ONE * 0.38, 0.4, Vector3(0, 0, PI * 0.5))
	_model(table, BITS + "saw.gltf", Vector3(-0.2, 1.0, -0.35), Vector3.ONE * 0.4, 0.0, Vector3(PI * 0.5, 0, 0))
	_model(table, BITS + "lantern.gltf", Vector3(0.95, 0.95, -0.3), Vector3.ONE * 0.28)
	_model(table, BITS + "anvil.gltf", Vector3(1.85, 0, 0.35), Vector3.ONE * 0.45, -0.4)
	_model(table, BITS + "grindstone.gltf", Vector3(-1.95, 0, 0.1), Vector3.ONE * 0.42, 0.3)
	_model(table, BITS + "rope_bundle_A.gltf", Vector3(0.6, 0, 0.75), Vector3.ONE * 0.4, 0.6)
	_model(table, MED + "crate_open.gltf", Vector3(-1.1, 0, -0.95), Vector3.ONE * 2.6, 0.2)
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
	flask.position = Vector3(0.75, 1.05, 0.25)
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
	_build_merchant(orb_pos, wood, dark)
	_sync_animals()


## Étal du MARCHAND : comptoir, auvent rayé, caisses, sacs de glandors, le marchand (voyageur doré) derrière.
func _build_merchant(orb_pos: Vector3, wood: StandardMaterial3D, dark: StandardMaterial3D) -> void:
	merchant = Node3D.new()
	merchant.position = _ground(orb_pos + MERCHANT_OFF)
	merchant.rotation.y = atan2(-MERCHANT_OFF.x, -MERCHANT_OFF.z)   # face (+Z local) tournée vers la sphère
	add_child(merchant)
	# étal de marché KayKit Medieval Hexagon (CC0, assets/kaykit_medieval) + caisses, tonneaux, sacs, glandors
	_solid(merchant, Vector3(1.8, 3.0, 1.32) * Vector3(MARKET_SCALE, 1.0, MARKET_SCALE) * 0.92, Vector3(0, 0, MARKET_Z - 0.05 * MARKET_SCALE))
	_model(merchant, MED + "building_market_red.gltf", Vector3(0, 0, MARKET_Z), Vector3.ONE * MARKET_SCALE, MARKET_ROT)
	# devant la boutique : le marchand entre deux caisses (glandors, panier), tonneaux et sacs
	_solid(merchant, Vector3(0.7, 0.7, 0.7), Vector3(1.05, 0, 1.45))
	_model(merchant, MED + "crate_A_big.gltf", Vector3(1.05, 0, 1.45), Vector3.ONE * 3.2, 0.2)
	_model(merchant, BITS + "Money_Coins_Stack_Medium.gltf", Vector3(0.95, 0.67, 1.4), Vector3.ONE * 0.55)
	_model(merchant, BITS + "Money_Coins_Stack_Medium.gltf", Vector3(1.2, 0.67, 1.55), Vector3.ONE * 0.4)
	_solid(merchant, Vector3(0.7, 0.7, 0.7), Vector3(-1.05, 0, 1.45))
	_model(merchant, MED + "crate_A_big.gltf", Vector3(-1.05, 0, 1.45), Vector3.ONE * 3.2, -0.3)
	_model(merchant, BITS + "Food_Basket_A_Berries.gltf", Vector3(-1.05, 0.67, 1.45), Vector3.ONE * 0.45, 0.4)
	_model(merchant, MED + "barrel.gltf", Vector3(-2.6, 0, 1.2), Vector3.ONE * 3.2)
	_model(merchant, MED + "barrel.gltf", Vector3(-3.0, 0, 0.6), Vector3.ONE * 3.2, 0.7)
	_model(merchant, MED + "sack.gltf", Vector3(-1.8, 0, 1.9), Vector3.ONE * 3.2, 0.5)
	_model(merchant, MED + "sack.gltf", Vector3(1.9, 0, 1.9), Vector3.ONE * 3.2, -0.4)
	_model(merchant, BITS + "Food_Crate_Small_Berries.gltf", Vector3(2.6, 0, 1.3), Vector3.ONE * 0.75, -0.5)
	var path := "res://assets/characters/traveler.glb"
	if ResourceLoader.exists(path):
		var m := (load(path) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(m, path)
		m.position = Vector3(0, 0, 1.25)   # devant sa boutique, regarde vers +Z (le client)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.visible = mi.get_parent() is Skeleton3D or mi.name.ends_with("_Cape") or mi.name.ends_with("_Hat")
		load("res://scripts/variants.gd").tint(m, Color(1.0, 0.82, 0.45))
		merchant.add_child(m)
		var aps := m.find_children("*", "AnimationPlayer", true, false)
		if aps.size() > 0 and (aps[0] as AnimationPlayer).has_animation("Idle"):
			(aps[0] as AnimationPlayer).get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			(aps[0] as AnimationPlayer).play("Idle", 0.0, 0.8)
	var l := Label3D.new()
	l.text = "MARCHAND"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.003
	l.outline_size = 10
	l.modulate = Color(1.0, 0.85, 0.45)
	l.position = Vector3(0, 4.2, MARKET_Z)
	merchant.add_child(l)
	var ml := OmniLight3D.new()
	ml.light_color = Color(1.0, 0.8, 0.5)
	ml.light_energy = 0.9
	ml.omni_range = 4.0
	ml.position = Vector3(0, 2.4, 1.6)
	merchant.add_child(ml)


## Modèle glTF posé dans parent (position, échelle, rotation y, rotation supplémentaire).
func _model(parent: Node3D, path: String, pos: Vector3, scl: Vector3, rot_y := 0.0, rot := Vector3.ZERO) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation = Vector3(rot.x, rot_y + rot.y, rot.z)
	n.scale = scl
	parent.add_child(n)
	return n


## Assombrit / teinte les matériaux d'un modèle (copies : le fichier d'origine ne change pas).
func _tint(n: Node3D, c: Color) -> void:
	if n == null:
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for i in m3.mesh.get_surface_count():
			var mat := m3.get_active_material(i)
			if mat is BaseMaterial3D:
				var d := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_color = d.albedo_color * c
				m3.set_surface_override_material(i, d)


## Collision invisible (boîte posée au sol, centre pos.xz).
func _solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = Vector3(pos.x, size.y * 0.5, pos.z)
	body.add_child(cs)
	parent.add_child(body)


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


func near_merchant(p: Node3D) -> bool:
	return merchant != null and p.global_position.distance_to(merchant.global_position) < 3.0


func merchant_pos() -> Vector3:
	return merchant.global_position if merchant else Vector3.ZERO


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
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-step.x, -step.z), delta * 4.0)   # les modèles regardent vers -Z
		n.position.y = _ly(n.position) + (absf(sin(tm * 6.0 + float(id))) * 0.12 if a["sp"] in ["moss", "bunny", "owl"] and to.length() > 0.2 else 0.0)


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
		if pt.is_empty():
			continue
		var inst := Pets.make_model(pt["sp"])
		if inst == null:
			continue
		var holder := Node3D.new()
		holder.add_child(inst)
		var start := Vector3(_rng.randf_range(-2.0, 2.0), 0, _rng.randf_range(-1.5, 1.5))
		holder.position = Vector3(start.x, _ly(start), start.z)
		pen.add_child(holder)
		animals[id] = {"node": holder, "target": start, "t": 0.0, "sp": pt["sp"]}

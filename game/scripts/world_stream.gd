extends Node3D
## Forêt du monde ouvert, générée par morceaux (carrés de CHUNK m) autour des joueurs :
## seuls les morceaux proches existent (arbres, troncs solides) ; l'herbe et les plantes
## n'existent que tout près. Chaque morceau est toujours identique (graine = ses coordonnées),
## donc la forêt ne change pas quand on revient. Le monde peut ainsi être très grand sans
## charger des dizaines de milliers d'arbres d'un coup.

const Nature = preload("res://scripts/nature.gd")
const Mats = preload("res://scripts/mats.gd")

const CHUNK := 128.0
const LOAD_R := 3.2          # morceaux chargés jusqu'à cette distance (en morceaux) du joueur
const UNLOAD_R := 4.2
const DETAIL_R := 1.6        # herbe, plantes, buissons
const DETAIL_UNLOAD_R := 2.2
const DETAIL_TILE := 32.0
const TREE_TRIES := 0.0125   # essais d'arbre par m² (la moitié environ est gardée)
const CLEAR_R := 22.0        # clairière autour de la sphère de départ

var size := 3600.0
var clear_center := Vector3.ZERO
var high := true
var targets: Array = []      # nœuds autour desquels charger (les joueurs)

var _pines: Array = []
var _maples: Array = []
var _dead: Array = []
var _grass: Mesh
var _plants: Array = []
var _bushes: Array = []
var _flower: Mesh
var _flower_mat: Material
var _trunk := CylinderShape3D.new()
var _chunks := {}            # Vector2i -> Node3D
var _details := {}           # Vector2i -> Node3D


func _ready() -> void:
	_pines = Nature.pines()
	_maples = Nature.maples()
	for i in 3:
		_dead.append(Nature.dead_tree(i + 1))
	_grass = Nature.grass()
	_plants = [Nature.red_plant(1), Nature.red_plant(2)]
	_bushes = [Nature.bush(false), Nature.bush(true)]
	var f := SphereMesh.new()
	f.radius = 0.05
	f.height = 0.1
	f.radial_segments = 5
	f.rings = 3
	_flower = f
	_flower_mat = Mats.col(Color(0.9, 0.92, 1.0), 0.8, 0.6)
	_trunk.radius = 0.45
	_trunk.height = 6.0


## Charge d'un coup tout ce qui entoure un point (début de partie : pas d'arbres qui apparaissent).
func preload_around(p: Vector3) -> void:
	var c := _cell(p)
	var n := int(ceil(LOAD_R))
	for x in range(c.x - n, c.x + n + 1):
		for z in range(c.y - n, c.y + n + 1):
			var k := Vector2i(x, z)
			if _dist(k, p) <= LOAD_R and not _chunks.has(k) and _inside(k):
				_chunks[k] = _build_chunk(k)
			if _dist(k, p) <= DETAIL_R and not _details.has(k) and _inside(k):
				_details[k] = _build_details(k)


func _process(_d: float) -> void:
	if targets.is_empty():
		return
	# au plus un morceau et un détail créés par image : pas d'à-coup
	var built_chunk := false
	var built_detail := false
	for t in targets:
		if not is_instance_valid(t):
			continue
		var p: Vector3 = t.global_position
		var c := _cell(p)
		var n := int(ceil(LOAD_R))
		var best := Vector2i.ZERO
		var best_d := INF
		var best_det := Vector2i.ZERO
		var best_det_d := INF
		for x in range(c.x - n, c.x + n + 1):
			for z in range(c.y - n, c.y + n + 1):
				var k := Vector2i(x, z)
				if not _inside(k):
					continue
				var d := _dist(k, p)
				if d <= LOAD_R and not _chunks.has(k) and d < best_d:
					best_d = d
					best = k
				if d <= DETAIL_R and not _details.has(k) and d < best_det_d:
					best_det_d = d
					best_det = k
		if not built_chunk and best_d < INF:
			_chunks[best] = _build_chunk(best)
			built_chunk = true
		if not built_detail and best_det_d < INF:
			_details[best_det] = _build_details(best_det)
			built_detail = true
	# déchargement de ce qui est loin de tous les joueurs
	for k in _chunks.keys():
		if _min_dist(k) > UNLOAD_R:
			_chunks[k].queue_free()
			_chunks.erase(k)
	for k in _details.keys():
		if _min_dist(k) > DETAIL_UNLOAD_R:
			_details[k].queue_free()
			_details.erase(k)


func loaded_chunks() -> int:
	return _chunks.size()


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))


func _dist(k: Vector2i, p: Vector3) -> float:
	var c := Vector2((k.x + 0.5) * CHUNK, (k.y + 0.5) * CHUNK)
	return c.distance_to(Vector2(p.x, p.z)) / CHUNK


func _min_dist(k: Vector2i) -> float:
	var m := INF
	for t in targets:
		if is_instance_valid(t):
			m = minf(m, _dist(k, t.global_position))
	return m


func _inside(k: Vector2i) -> bool:
	var half := size * 0.5
	return k.x * CHUNK >= -half and (k.x + 1) * CHUNK <= half and k.y * CHUNK >= -half and (k.y + 1) * CHUNK <= half


func _rng(k: Vector2i, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([k.x, k.y, salt])
	return r


## Vrai si un arbre peut pousser ici (clairière de départ, sentiers sinueux, densité variable).
func tree_ok(pos: Vector3, roll: float) -> bool:
	if Vector2(pos.x - clear_center.x, pos.z - clear_center.z).length() < CLEAR_R:
		return false
	var dens := 0.5 + 0.5 * sin(pos.x * 0.011 + 1.3) * cos(pos.z * 0.013 - 0.4) + 0.35 * sin(pos.x * 0.031 + pos.z * 0.027)
	if roll > clampf(dens, 0.08, 1.0):
		return false
	return not on_path(pos, 0.0)


## Sentiers : deux grands chemins sinueux qui traversent toute la forêt (plus quelques autres).
func on_path(pos: Vector3, margin: float) -> bool:
	if absf(pos.z - 60.0 * sin(pos.x * 0.008) - 25.0 * sin(pos.x * 0.021 + 2.0)) < 5.0 + margin:
		return true
	if absf(pos.x - 70.0 * sin(pos.z * 0.007 + 1.0)) < 4.5 + margin:
		return true
	if absf(pos.z - 900.0 - 80.0 * sin(pos.x * 0.005 + 0.7)) < 4.0 + margin:
		return true
	if absf(pos.x + 1000.0 - 90.0 * sin(pos.z * 0.006 + 2.1)) < 4.0 + margin:
		return true
	return false


func _build_chunk(k: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(k.x * CHUNK, 0, k.y * CHUNK)
	add_child(root)
	var r := _rng(k, 1)
	var pine_x: Array = []
	var maple_x: Array = []
	for i in _pines.size():
		pine_x.append([])
	for i in _maples.size():
		maple_x.append([])
	var tries := int(TREE_TRIES * CHUNK * CHUNK * (1.0 if high else 0.6))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for i in tries:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var roll := r.randf()
		var sc := r.randf_range(0.85, 1.6)
		var rot := r.randf() * TAU
		var maple := r.randf() < 0.18
		var variant := r.randi()
		if not tree_ok(root.position + local, roll):
			continue
		var t := Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc, sc)), local)
		if maple:
			maple_x[variant % _maples.size()].append(t)
		else:
			pine_x[variant % _pines.size()].append(t)
		var cs := CollisionShape3D.new()
		cs.shape = _trunk
		cs.position = local + Vector3(0, 3.0, 0)
		body.add_child(cs)
	for i in _pines.size():
		_multimesh(root, _pines[i], pine_x[i], null, 0.0)
	for i in _maples.size():
		_multimesh(root, _maples[i], maple_x[i], null, 0.0)
	# quelques arbres morts
	if r.randf() < 0.45:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		if tree_ok(root.position + local, 0.0):
			var mi := MeshInstance3D.new()
			mi.mesh = _dead[r.randi() % _dead.size()]
			mi.position = local
			mi.rotation.y = r.randf() * TAU
			mi.scale = Vector3.ONE * r.randf_range(0.8, 1.4)
			root.add_child(mi)
	return root


## Herbe haute, plantes rouges, buissons et fleurs : par carrés de DETAIL_TILE m, visibles de près.
func _build_details(k: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(k.x * CHUNK, 0, k.y * CHUNK)
	add_child(root)
	var r := _rng(k, 2)
	var tiles := int(CHUNK / DETAIL_TILE)
	var grass_d := 0.9 if high else 0.4
	for tx in tiles:
		for tz in tiles:
			var o := Vector3((tx + 0.5) * DETAIL_TILE, 0, (tz + 0.5) * DETAIL_TILE)
			var tile := Node3D.new()
			tile.position = o
			root.add_child(tile)
			_scatter(tile, r, _grass, null, grass_d, 0.8, 1.3, 55.0 if high else 40.0, false, 0.0)
			_scatter(tile, r, _plants[r.randi() % 2], null, 0.018, 0.6, 1.1, 80.0, true, 0.0)
			_scatter(tile, r, _bushes[0], null, 0.015, 1.0, 2.0, 80.0, true, 0.0)
			_scatter(tile, r, _bushes[1], null, 0.01, 1.0, 1.8, 80.0, true, 0.0)
			_scatter(tile, r, _flower, _flower_mat, 0.04, 0.8, 1.4, 40.0, false, 0.55)
	return root


func _scatter(tile: Node3D, r: RandomNumberGenerator, mesh: Mesh, mat: Material, density: float, smin: float,
		smax: float, vis_end: float, clustered: bool, y_off: float) -> void:
	var h := DETAIL_TILE * 0.5
	var count := int(density * DETAIL_TILE * DETAIL_TILE)
	var centers: Array[Vector3] = []
	if clustered:
		for i in 3:
			centers.append(Vector3(r.randf_range(-h, h), 0, r.randf_range(-h, h)))
	var xs: Array = []
	var base := tile.global_position if tile.is_inside_tree() else tile.position + (tile.get_parent() as Node3D).position
	for i in count:
		var local := Vector3(r.randf_range(-h, h), 0, r.randf_range(-h, h))
		if clustered:
			local = centers[i % 3] + Vector3(r.randfn(0.0, 1.6), 0, r.randfn(0.0, 1.6))
		var s := r.randf_range(smin, smax)
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.2), s))
		var wp := base + local
		if Vector2(wp.x - clear_center.x, wp.z - clear_center.z).length() < 5.0:
			continue
		if clustered and on_path(wp, 0.5):
			continue
		xs.append(Transform3D(b, local + Vector3(0, y_off * s, 0)))
	var mmi := _multimesh(tile, mesh, xs, mat, vis_end)
	if mmi:
		mmi.visibility_range_end_margin = 8.0


func _multimesh(parent: Node3D, mesh: Mesh, xs: Array, mat: Material, vis_end: float) -> MultiMeshInstance3D:
	if xs.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat:
		mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mmi)
	return mmi

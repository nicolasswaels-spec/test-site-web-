extends RefCounted
## Lieux remarquables du monde ouvert : chacun est créé avec le morceau de terrain qui le contient
## (world_stream.gd) et annoncé à l'écran la première fois qu'on s'en approche (main.gd).
## Formes simples (boîtes, cylindres) dans les couleurs du jeu, avec collisions.

const Mats = preload("res://scripts/mats.gd")
const Nature = preload("res://scripts/nature.gd")

const LIST := [
	{"id": "lac", "name": "LE LAC DU MIROIR", "sub": "Un vieux ponton s'avance sur l'eau calme.", "pos": Vector3(185, 0, -128), "r": 26.0},
	{"id": "ruines", "name": "LES RUINES DU GUET", "sub": "Des colonnes brisées, gravées des mêmes runes que la stèle.", "pos": Vector3(-434, 0, 275), "r": 20.0},
	{"id": "tour", "name": "LA TOUR ABANDONNÉE", "sub": "Une tour de guet en bois, désertée depuis longtemps.", "pos": Vector3(661, 0, 489), "r": 14.0},
	{"id": "cercle", "name": "LE CERCLE DE PIERRES", "sub": "Au centre, une rune turquoise brille encore faiblement.", "pos": Vector3(-370, 0, -679), "r": 16.0},
	{"id": "camp", "name": "LE CAMP ABANDONNÉ", "sub": "Les braises sont encore tièdes... quelqu'un est passé ici.", "pos": Vector3(150, 0, 420), "r": 14.0},
	{"id": "arbre", "name": "LE GRAND ARBRE MORT", "sub": "Un arbre immense, foudroyé, au milieu de la forêt.", "pos": Vector3(-700, 0, -200), "r": 16.0},
	# --- lieux en bordure de zone (mêmes décors, « kind » = modèle de lieu)
	{"id": "ruines_n", "kind": "ruines", "name": "LES RUINES DU NORD", "sub": "D'autres colonnes runiques... la stèle n'était pas seule.", "pos": Vector3(398, 0, -1395), "r": 20.0},
	{"id": "tour_e", "kind": "tour", "name": "LA TOUR DE L'EST", "sub": "D'ici, on devine la lisière de la forêt.", "pos": Vector3(1457, 0, 59), "r": 14.0},
	{"id": "cercle_s", "kind": "cercle", "name": "LE CERCLE DU SUD", "sub": "Les pierres semblent toutes tournées vers la stèle.", "pos": Vector3(-174, 0, 1610), "r": 16.0},
	{"id": "camp_o", "kind": "camp", "name": "LE CAMP DE L'OUEST", "sub": "Un campement perché, abandonné à la hâte.", "pos": Vector3(-1606, 0, 484), "r": 14.0},
	{"id": "arbre_ne", "kind": "arbre", "name": "LE VIEIL ARBRE DU NORD-EST", "sub": "Foudroyé, comme son frère au cœur de la forêt.", "pos": Vector3(1445, 0, -1367), "r": 16.0},
	{"id": "ruines_so", "kind": "ruines", "name": "LES RUINES DU SUD-OUEST", "sub": "Une arche runique, seule face aux collines.", "pos": Vector3(-1262, 0, 1458), "r": 20.0},
	{"id": "tour_no", "kind": "tour", "name": "LA TOUR DU NORD-OUEST", "sub": "Une autre tour de guet, tout aussi déserte.", "pos": Vector3(-1380, 0, -1416), "r": 14.0},
	{"id": "camp_se", "kind": "camp", "name": "LE CAMP DU SUD-EST", "sub": "Des tentes déchirées... par quoi ?", "pos": Vector3(1483, 0, 1496), "r": 14.0},
	{"id": "lac_o", "kind": "lac", "lake": Vector3(-1350, 0, -300), "name": "LE LAC DE L'OUEST", "sub": "Un ponton oublié au bord d'un lac sombre.", "pos": Vector3(-1258, 0, -300), "r": 26.0},
]


## Modèle de lieu (ruines, tour, cercle, camp, arbre, lac).
static func kind_of(poi: Dictionary) -> String:
	return poi.get("kind", poi["id"])


## Vrai si la position est dans l'emprise d'un lieu (pas d'arbres ni de rochers dessus).
static func blocks(p: Vector3) -> bool:
	for poi in LIST:
		var c: Vector3 = poi["pos"]
		if Vector2(p.x - c.x, p.z - c.z).length() < poi["r"]:
			return true
	return false


static func build(poi: Dictionary, stream) -> Node3D:
	var root := Node3D.new()
	root.name = "POI_" + poi["id"]
	var c: Vector3 = poi["pos"]
	var base_h: float = stream.height_at(c.x, c.z)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	# hauteur du sol sous un point local (les éléments épousent le relief)
	var gy := func(lx: float, lz: float) -> float:
		return stream.height_at(c.x + lx, c.z + lz) - base_h
	match kind_of(poi):
		"lac":
			_dock(root, body, stream, c, base_h, poi.get("lake", Vector3(260, 0, -180)))
		"ruines":
			_ruins(root, body, gy)
		"tour":
			_tower(root, body, gy)
		"cercle":
			_circle(root, body, gy)
		"camp":
			_camp(root, body, gy)
		"arbre":
			var mi := MeshInstance3D.new()
			mi.mesh = Nature.dead_tree(2)
			mi.scale = Vector3.ONE * 4.2
			mi.rotation.y = 0.7
			root.add_child(mi)
			_solid(body, Vector3(0, 6, 0), Vector3(3.2, 12, 3.2))
	return root


## Décor Meshy (assets/props) : pied au sol, centré.
static func _prop(parent: Node3D, name: String, pos: Vector3, rot_y_deg := 0.0, k := 1.0, tilt := Vector3.ZERO) -> Node3D:
	var path := "res://assets/props/%s.glb" % name
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, path)
	inst.position = pos
	inst.rotation_degrees = Vector3(tilt.x, rot_y_deg, tilt.z)
	inst.scale = Vector3.ONE * k
	parent.add_child(inst)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 420.0
	return inst


static func _solid(body: StaticBody3D, pos: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	cs.rotation.y = rot_y
	body.add_child(cs)


static func _stone_mat(c := Color(0.30, 0.31, 0.40)) -> StandardMaterial3D:
	var m := Mats.col(c, 0.95)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return m


static func _wood_mat(c := Color(0.30, 0.20, 0.14)) -> StandardMaterial3D:
	return Mats.col(c, 0.9)


static func _rune_mat() -> StandardMaterial3D:
	return Mats.col(Color(0.2, 0.9, 0.85), 0.3, 2.2)


## Ponton : planches sur pilotis qui avancent vers le centre du lac, et une barque.
static func _dock(root: Node3D, body: StaticBody3D, stream, c: Vector3, base_h: float, lake: Vector3) -> void:
	var dir := Vector3(lake.x - c.x, 0, lake.z - c.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	var holder := Node3D.new()
	holder.rotation.y = yaw
	root.add_child(holder)
	var wood := _wood_mat()
	var deck_y: float = maxf(stream.WATER_Y + 0.6, 0.0) - base_h + 0.3
	deck_y = maxf(deck_y, 0.25)
	for i in 10:
		var z := 2.0 + i * 2.0
		Mats.box(holder, Vector3(3.0, 0.15, 1.8), wood, Vector3(0, deck_y, z))
		for sx in [-1.3, 1.3]:
			Mats.cylinder(holder, 0.12, 0.14, 3.5, wood, Vector3(sx, deck_y - 1.75, z))
	var deck := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.0, 0.3, 20.0)
	deck.shape = bs
	deck.position = Vector3(0, deck_y - 0.05, 11.0).rotated(Vector3.UP, yaw)
	deck.rotation.y = yaw
	body.add_child(deck)
	# barque amarrée au bout du ponton
	var boat := Node3D.new()
	boat.position = Vector3(2.6, stream.WATER_Y - base_h + 0.15, 18.0)
	boat.rotation.y = 0.15
	holder.add_child(boat)
	Mats.box(boat, Vector3(1.4, 0.35, 3.6), _wood_mat(Color(0.36, 0.22, 0.14)), Vector3(0, 0, 0))
	Mats.box(boat, Vector3(1.2, 0.08, 0.3), wood, Vector3(0, 0.2, 0.4))
	# lanterne éteinte au début du ponton
	Mats.cylinder(holder, 0.08, 0.08, 1.8, wood, Vector3(-1.5, deck_y + 0.9, 2.0))
	Mats.box(holder, Vector3(0.3, 0.35, 0.3), Mats.col(Color(1.0, 0.75, 0.4), 0.5, 1.4), Vector3(-1.5, deck_y + 1.9, 2.0))


## Ruines : anneau de colonnes brisées, une arche, des blocs épars et un autel runique.
static func _ruins(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var stone := _stone_mat()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 8:
		var a := TAU * i / 8.0
		var p := Vector3(cos(a) * 10.0, 0, sin(a) * 10.0)
		p.y = gy.call(p.x, p.z)
		if i == 2 or i == 6:
			# colonne tombée, couchée dans l'herbe
			_prop(root, "column", p + Vector3(0, 0.75, 0), rad_to_deg(a) + 90.0, 0.9, Vector3(0, 0, 88))
			_solid(body, p + Vector3(0, 0.7, 0), Vector3(4.0, 1.4, 1.6), -a)
			continue
		var k := rng.randf_range(0.8, 1.35)
		_prop(root, "column", p - Vector3(0, 0.1, 0), rng.randf_range(0, 360), k)
		_solid(body, p + Vector3(0, 2.0 * k, 0), Vector3(1.4 * k, 4.0 * k, 1.4 * k))
	# arche, face au centre
	var ay: float = gy.call(0.0, -15.0)
	_prop(root, "arch", Vector3(0, ay - 0.1, -15.0), 0.0, 1.0)
	for sx in [-2.3, 2.3]:
		_solid(body, Vector3(sx, ay + 3.0, -15.0), Vector3(1.4, 6.0, 2.2))
	# autel central
	Mats.box(root, Vector3(2.4, 1.0, 1.4), stone, Vector3(0, gy.call(0.0, 0.0) + 0.5, 0))
	Mats.box(root, Vector3(0.4, 0.4, 0.05), _rune_mat(), Vector3(0, gy.call(0.0, 0.0) + 0.6, 0.72), Vector3(0, 0, 45))
	_solid(body, Vector3(0, gy.call(0.0, 0.0) + 0.5, 0), Vector3(2.4, 1.0, 1.4))


## Tour de guet : quatre poteaux, une plateforme, un toit, une échelle.
static func _tower(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	_prop(root, "tower", Vector3(0, -0.2, 0), 20.0, 1.0)
	# poteaux (collision approximative, la tour fait ~4,7 x 6,6 m au sol)
	for sx in [-1.9, 1.9]:
		for sz in [-2.8, 2.8]:
			_solid(body, Vector3(sx, 4.5, sz).rotated(Vector3.UP, deg_to_rad(20.0)), Vector3(0.6, 9.0, 0.6), deg_to_rad(20.0))
	var wood := _wood_mat()
	Mats.box(root, Vector3(3.0, 0.1, 0.4), wood, Vector3(4.0, gy.call(4.0, 1.0) + 0.05, 1.0), Vector3(0, 30, 0))
	Mats.box(root, Vector3(2.4, 0.1, 0.4), wood, Vector3(-3.8, gy.call(-3.8, -1.5) + 0.05, -1.5), Vector3(0, -50, 0))


## Cercle de pierres levées avec une pierre plate runique au centre.
static func _circle(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var stone := _stone_mat(Color(0.26, 0.28, 0.36))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
		p.y = gy.call(p.x, p.z) - 0.3
		var k := rng.randf_range(0.85, 1.25)
		# face gravée tournée vers le centre
		_prop(root, "menhir", p, rad_to_deg(-a) - 90.0 + rng.randf_range(-12, 12), k, Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)))
		_solid(body, p + Vector3(0, 1.8 * k, 0), Vector3(1.3 * k, 3.6 * k, 1.2 * k), -a)
	var cy: float = gy.call(0.0, 0.0)
	Mats.cylinder(root, 2.2, 2.4, 0.5, stone, Vector3(0, cy + 0.25, 0), Vector3.ZERO, 16)
	Mats.box(root, Vector3(1.2, 0.04, 1.2), _rune_mat(), Vector3(0, cy + 0.52, 0), Vector3(0, 45, 0))
	var li := OmniLight3D.new()
	li.light_color = Color(0.3, 1.0, 0.9)
	li.light_energy = 1.2
	li.omni_range = 7.0
	li.position = Vector3(0, cy + 1.2, 0)
	root.add_child(li)


## Camp : deux tentes, un feu de camp qui rougeoie, caisses et tonneau.
static func _camp(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	for t in [[Vector3(-4.5, 0, 2.5), 150.0], [Vector3(4.0, 0, 3.5), -150.0]]:
		var p: Vector3 = t[0]
		p.y = gy.call(p.x, p.z)
		_prop(root, "tent", p - Vector3(0, 0.05, 0), t[1], 1.15)
		_solid(body, p + Vector3(0, 1.0, 0), Vector3(3.0, 2.0, 3.4), deg_to_rad(t[1]))
	var fy: float = gy.call(0.0, 0.0)
	var wood := _wood_mat()
	for i in 5:
		var a := TAU * i / 5.0
		Mats.cylinder(root, 0.12, 0.12, 1.2, wood, Vector3(cos(a) * 0.3, fy + 0.2, sin(a) * 0.3), Vector3(70, rad_to_deg(a), 0))
	Mats.sphere(root, 0.35, Mats.col(Color(1.0, 0.4, 0.1), 0.5, 3.0), Vector3(0, fy + 0.15, 0), 8)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.55, 0.25)
	li.light_energy = 2.0
	li.omni_range = 9.0
	li.position = Vector3(0, fy + 1.0, 0)
	root.add_child(li)
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a) * 1.3, 0, sin(a) * 1.3)
		Mats.sphere(root, 0.25, _stone_mat(), p + Vector3(0, gy.call(p.x, p.z) + 0.1, 0), 6)
	var crate := _wood_mat(Color(0.42, 0.30, 0.18))
	Mats.box(root, Vector3(1.0, 0.8, 0.8), crate, Vector3(-1.5, gy.call(-1.5, -4.0) + 0.4, -4.0), Vector3(0, 15, 0))
	Mats.box(root, Vector3(0.8, 0.7, 0.8), crate, Vector3(-0.6, gy.call(-0.6, -4.3) + 0.35, -4.3), Vector3(0, -10, 0))
	Mats.cylinder(root, 0.4, 0.4, 1.0, wood, Vector3(1.2, gy.call(1.2, -3.8) + 0.5, -3.8))
	_solid(body, Vector3(-1.1, gy.call(-1.1, -4.1) + 0.4, -4.1), Vector3(2.0, 0.8, 1.0))

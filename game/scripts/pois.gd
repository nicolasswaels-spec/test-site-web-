extends RefCounted
## Lieux remarquables du monde ouvert : chacun est créé avec le morceau de terrain qui le contient
## (world_stream.gd) et annoncé à l'écran la première fois qu'on s'en approche (main.gd).
## Formes simples (boîtes, cylindres) dans les couleurs du jeu, avec collisions.

const Mats = preload("res://scripts/mats.gd")
const Nature = preload("res://scripts/nature.gd")

const LIST := [
	{"id": "lac", "name": "LE LAC DU MIROIR", "sub": "Un vieux ponton s'avance sur l'eau calme.", "pos": Vector3(179, 0, -124), "r": 26.0},
	{"id": "ruines", "name": "LES RUINES DU GUET", "sub": "Des colonnes brisées, gravées des mêmes runes que la stèle.", "pos": Vector3(-434, 0, 275), "r": 20.0},
	{"id": "tour", "name": "LA TOUR ABANDONNÉE", "sub": "Une tour de guet en bois, désertée depuis longtemps.", "pos": Vector3(661, 0, 489), "r": 14.0},
	{"id": "cercle", "name": "LE CERCLE DE PIERRES", "sub": "Au centre, une rune turquoise brille encore faiblement.", "pos": Vector3(-370, 0, -679), "r": 16.0},
	{"id": "camp", "name": "LE CAMP ABANDONNÉ", "sub": "Les braises sont encore tièdes... quelqu'un est passé ici.", "pos": Vector3(150, 0, 420), "r": 14.0},
	{"id": "arbre", "name": "LE GRAND ARBRE MORT", "sub": "Un arbre immense, foudroyé, au milieu de la forêt.", "pos": Vector3(-700, 0, -200), "r": 16.0},
]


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
	match poi["id"]:
		"lac":
			_dock(root, body, stream, c, base_h)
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
static func _dock(root: Node3D, body: StaticBody3D, stream, c: Vector3, base_h: float) -> void:
	var lake := Vector3(260, 0, -180)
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
		var hgt := rng.randf_range(1.5, 6.0)
		p.y = gy.call(p.x, p.z)
		Mats.cylinder(root, 0.65, 0.75, hgt, stone, p + Vector3(0, hgt * 0.5, 0), Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)), 10)
		Mats.box(root, Vector3(1.8, 0.4, 1.8), stone, p + Vector3(0, 0.2, 0))
		_solid(body, p + Vector3(0, hgt * 0.5, 0), Vector3(1.4, hgt, 1.4))
		if rng.randf() < 0.6:
			var fall := p + Vector3(cos(a + 1.2) * 2.5, 0.4, sin(a + 1.2) * 2.5)
			Mats.cylinder(root, 0.6, 0.6, 2.4, stone, fall, Vector3(90, rad_to_deg(a), 0), 10)
	# arche
	var ay: float = gy.call(0.0, -14.0)
	for sx in [-2.2, 2.2]:
		Mats.box(root, Vector3(1.2, 6.0, 1.2), stone, Vector3(sx, ay + 3.0, -14.0))
		_solid(body, Vector3(sx, ay + 3.0, -14.0), Vector3(1.2, 6.0, 1.2))
	Mats.box(root, Vector3(6.0, 1.0, 1.4), stone, Vector3(0, ay + 6.4, -14.0))
	Mats.box(root, Vector3(0.6, 0.6, 0.15), _rune_mat(), Vector3(0, ay + 6.4, -13.28), Vector3(0, 0, 45))
	# autel central
	Mats.box(root, Vector3(2.4, 1.0, 1.4), stone, Vector3(0, gy.call(0.0, 0.0) + 0.5, 0))
	Mats.box(root, Vector3(0.4, 0.4, 0.05), _rune_mat(), Vector3(0, gy.call(0.0, 0.0) + 0.6, 0.72), Vector3(0, 0, 45))
	_solid(body, Vector3(0, gy.call(0.0, 0.0) + 0.5, 0), Vector3(2.4, 1.0, 1.4))


## Tour de guet : quatre poteaux, une plateforme, un toit, une échelle.
static func _tower(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var wood := _wood_mat()
	var plat := 9.0
	for sx in [-2.0, 2.0]:
		for sz in [-2.0, 2.0]:
			var y0: float = gy.call(sx, sz)
			Mats.cylinder(root, 0.22, 0.28, plat + 4.0 - y0, wood, Vector3(sx, y0 + (plat + 4.0 - y0) * 0.5, sz))
			_solid(body, Vector3(sx, (plat + 4.0) * 0.5, sz), Vector3(0.5, plat + 4.0, 0.5))
	Mats.box(root, Vector3(5.2, 0.3, 5.2), wood, Vector3(0, plat, 0))
	for side in 4:
		var rot := side * 90.0
		var off := Vector3(0, plat + 0.6, 2.5).rotated(Vector3.UP, deg_to_rad(rot))
		Mats.box(root, Vector3(5.2, 0.15, 0.15), wood, off, Vector3(0, rot, 0))
	var roof := Mats.cylinder(root, 0.0, 4.2, 2.4, _wood_mat(Color(0.22, 0.13, 0.10)), Vector3(0, plat + 5.2, 0), Vector3.ZERO, 4)
	roof.rotation.y = PI / 4.0
	for i in 16:
		Mats.box(root, Vector3(0.9, 0.08, 0.1), wood, Vector3(0, i * 0.6 + 0.4, 2.35))
	# planches tombées au pied de la tour
	Mats.box(root, Vector3(3.0, 0.1, 0.4), wood, Vector3(3.5, gy.call(3.5, 1.0) + 0.05, 1.0), Vector3(0, 30, 0))
	Mats.box(root, Vector3(2.4, 0.1, 0.4), wood, Vector3(-3.2, gy.call(-3.2, -1.5) + 0.05, -1.5), Vector3(0, -50, 0))


## Cercle de pierres levées avec une pierre plate runique au centre.
static func _circle(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var stone := _stone_mat(Color(0.26, 0.28, 0.36))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 9:
		var a := TAU * i / 9.0
		var p := Vector3(cos(a) * 8.0, 0, sin(a) * 8.0)
		var hgt := rng.randf_range(2.8, 4.2)
		p.y = gy.call(p.x, p.z) + hgt * 0.5 - 0.3
		Mats.box(root, Vector3(1.3, hgt, 0.7), stone, p, Vector3(rng.randf_range(-6, 6), rad_to_deg(-a) + 90.0, rng.randf_range(-5, 5)))
		_solid(body, p, Vector3(1.3, hgt, 0.9), -a + PI * 0.5)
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
	var cloth := Mats.col(Color(0.45, 0.36, 0.26), 0.95)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for t in [[Vector3(-4.0, 0, 2.0), 20.0], [Vector3(3.5, 0, 3.5), -35.0]]:
		var p: Vector3 = t[0]
		p.y = gy.call(p.x, p.z)
		var tent := Mats.cylinder(root, 0.0, 2.2, 2.2, cloth, p + Vector3(0, 1.1, 0), Vector3(0, t[1], 0), 3)
		tent.scale = Vector3(1.0, 1.0, 1.6)
		_solid(body, p + Vector3(0, 1.0, 0), Vector3(2.6, 2.0, 3.0), deg_to_rad(t[1]))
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

extends RefCounted
## Lieux remarquables du monde ouvert : chacun est créé avec le morceau de terrain qui le contient
## (world_stream.gd) et annoncé à l'écran la première fois qu'on s'en approche (main.gd).
## Formes simples (boîtes, cylindres) dans les couleurs du jeu, avec collisions.

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const Nature = preload("res://scripts/nature.gd")

## Lieux fixes ; LIST y ajoute les habitants des quêtes (npc_quests.gd) et la Faille de braise.
const BASE := [
	{"id": "lac", "name": "LE LAC DU MIROIR", "sub": "Un vieux ponton s'avance sur l'eau calme.", "pos": Vector3(185, 0, -128), "r": 26.0},
	{"id": "ruines", "name": "LES RUINES DU GUET", "sub": "Des colonnes brisées, gravées des mêmes runes que la stèle.", "pos": Vector3(-434, 0, 275), "r": 20.0},
	{"id": "tour", "name": "LA TOUR ABANDONNÉE", "sub": "Une tour de guet en bois, désertée depuis longtemps.", "pos": Vector3(661, 0, 489), "r": 14.0},
	{"id": "cercle", "name": "LE CERCLE DE PIERRES", "sub": "Au centre, une rune turquoise brille encore faiblement.", "pos": Vector3(-370, 0, -679), "r": 16.0},
	{"id": "camp", "name": "LE CAMP ABANDONNÉ", "sub": "Les braises sont encore tièdes... quelqu'un est passé ici.", "pos": Vector3(150, 0, 420), "r": 14.0},
	{"id": "arbre", "name": "LE GRAND ARBRE MORT", "sub": "Un arbre immense, foudroyé, au milieu de la forêt.", "pos": Vector3(-700, 0, -200), "r": 23.0},
	# --- lieux en bordure de zone (mêmes décors, « kind » = modèle de lieu)
	{"id": "ruines_n", "kind": "ruines", "name": "LES RUINES DU NORD", "sub": "D'autres colonnes runiques... la stèle n'était pas seule.", "pos": Vector3(398, 0, -1395), "r": 20.0},
	{"id": "tour_e", "kind": "tour", "name": "LA TOUR DE L'EST", "sub": "D'ici, on devine la lisière de la forêt.", "pos": Vector3(1457, 0, 59), "r": 14.0},
	{"id": "cercle_s", "kind": "cercle", "name": "LE CERCLE DU SUD", "sub": "Les pierres semblent toutes tournées vers la stèle.", "pos": Vector3(-174, 0, 1610), "r": 16.0},
	{"id": "camp_o", "kind": "camp", "name": "LE CAMP DE L'OUEST", "sub": "Un campement perché, abandonné à la hâte.", "pos": Vector3(-1606, 0, 484), "r": 14.0},
	{"id": "arbre_ne", "kind": "arbre", "name": "LE VIEIL ARBRE DU NORD-EST", "sub": "Foudroyé, comme son frère au cœur de la forêt.", "pos": Vector3(1445, 0, -1367), "r": 16.0},
	{"id": "ruines_so", "kind": "ruines", "name": "LES RUINES DU SUD-OUEST", "sub": "Une arche runique, seule face aux collines.", "pos": Vector3(-1262, 0, 1458), "r": 20.0},
	{"id": "tour_no", "kind": "tour", "name": "LA TOUR DU NORD-OUEST", "sub": "Une autre tour de guet, tout aussi déserte.", "pos": Vector3(-1380, 0, -1416), "r": 14.0},
	{"id": "camp_se", "kind": "camp", "name": "LE CAMP DU SUD-EST", "sub": "Des tentes déchirées... par quoi ?", "pos": Vector3(1483, 0, 1496), "r": 14.0},
	# grands lieux uniques (modèles Meshy) ; « yaw » : orientation (degrés), « guards » : Ronceux qui y rôdent,
	# « base » : hauteur imposée du terre-plein, « pond » : étang creusé [x, z local, rayon]
	{"id": "sanctuaire", "name": "LE SANCTUAIRE DE LA SPHÈRE ROUGE", "sub": "Une sphère rouge, fendue... les ronces viennent d'ici.", "pos": Vector3(921, 0, -528), "r": 21.0, "yaw": 200.0, "guards": 4},
	{"id": "fort", "name": "LE FORT DES PIONNIERS", "sub": "Une palissade, une cabane, des tours : des gens vivaient ici.", "pos": Vector3(-1172, 0, 263), "r": 22.0, "yaw": 70.0, "guards": 2},
	{"id": "moulin", "name": "LE MOULIN DE L'ÉTANG", "sub": "La roue tourne encore, mais plus personne ne moud de grain.", "pos": Vector3(648, 0, 948), "r": 15.0, "yaw": 45.0, "base": -0.9, "pond": Vector3(-1.2, 9.5, 8.0)},
	{"id": "mine", "name": "LA MINE EFFONDRÉE", "sub": "Les rails s'enfoncent dans la roche... un éboulement bloque tout.", "pos": Vector3(1386, 0, -339), "r": 11.0, "yaw": 45.0, "guards": 1},
	# quête « Un ronceux qui a du cœur » (ronceux_quest.gd, classeur rc.*) : le PNJ (rien n'apparaît dans sa clairière)
	# et le Grand Roncier (autel du cœur, Ronceux autour)
	{"id": "ronceux_pnj", "name": "LA CLAIRIÈRE DU RONCEUX", "sub": "Un Ronceux immobile... ses épines sont rentrées.", "pos": Vector3(AD.V["rc.npc_x"], 0, AD.V["rc.npc_z"]), "r": float(AD.V["rc.npc_clear"]), "bare": 7.0},
	{"id": "roncier", "name": "LE GRAND RONCIER", "sub": "Des ronces partout, à hauteur d'homme... et au milieu, un autel.", "pos": Vector3(AD.V["rc.roncier_x"], 0, AD.V["rc.roncier_z"]), "r": float(AD.V["rc.roncier_r"]), "guards": int(AD.V["rc.roncier_guards"]), "bare": 8.0},
	# entrées des donjons (dungeon.gd) : arche et portail aux couleurs du donjon ; « dungeon » = son identifiant
	{"id": "dg_boar", "kind": "dg_gate", "dungeon": "boar", "name": String(AD.V["dg_boar.name"]), "sub": "Une arche de pierre couverte de boue... ça grogne, en dessous.", "pos": Vector3(AD.V["dg_boar.entrance_x"], 0, AD.V["dg_boar.entrance_z"]), "r": 14.0, "bare": 8.0},
	{"id": "dg_champi", "kind": "dg_gate", "dungeon": "champi", "name": String(AD.V["dg_champi.name"]), "sub": "Des filaments lumineux sortent de l'arche, comme des racines.", "pos": Vector3(AD.V["dg_champi.entrance_x"], 0, AD.V["dg_champi.entrance_z"]), "r": 14.0, "bare": 8.0},
	{"id": "dg_wolf", "kind": "dg_gate", "dungeon": "wolf", "name": String(AD.V["dg_wolf.name"]), "sub": "Des os rongés devant une arche sombre. Une odeur de fauve.", "pos": Vector3(AD.V["dg_wolf.entrance_x"], 0, AD.V["dg_wolf.entrance_z"]), "r": 14.0, "bare": 8.0},
	{"id": "dg_sylvan", "kind": "dg_gate", "dungeon": "sylvan", "name": String(AD.V["dg_sylvan.name"]), "sub": "Une arche de racines noueuses ; une lueur dorée bat tout au fond.", "pos": Vector3(AD.V["dg_sylvan.entrance_x"], 0, AD.V["dg_sylvan.entrance_z"]), "r": 14.0, "bare": 8.0},
	{"id": "dg_imp", "kind": "dg_gate", "dungeon": "imp", "name": String(AD.V["dg_imp.name"]), "sub": "Une arche noircie qui sent le soufre. Des ricanements montent des profondeurs.", "pos": Vector3(AD.V["dg_imp.entrance_x"], 0, AD.V["dg_imp.entrance_z"]), "r": 14.0, "bare": 8.0},
	{"id": "lac_o", "kind": "lac", "lake": Vector3(-1350, 0, -300), "name": "LE LAC DE L'OUEST", "sub": "Un ponton oublié au bord d'un lac sombre.", "pos": Vector3(-1258, 0, -300), "r": 26.0},
	# Sphère des échos (Le chant des sphères) : la sphère elle-même est posée par main.gd (orb_echo)
	{"id": "sphere_echos", "kind": "echo_orb", "name": String(AD.V["echo.orb_name"]), "sub": "Une autre sphère, éteinte, sur un parvis de pierre envahi de mousse.", "pos": Vector3(AD.V["echo.orb_x"], 0, AD.V["echo.orb_z"]), "r": 16.0, "bare": 10.0},
]


static var LIST: Array = _all()


## Lieux fixes + un lieu par habitant qui donne une quête (« npc_quest ») + la Faille de braise (quête « zone2 »).
## « silent » : pas d'annonce ni de losange sur la carte (habitant posé près de la stèle).
static func _all() -> Array:
	var out: Array = BASE.duplicate()
	for d in AD.NPC_QUESTS:
		var pl := String(d.get("place", ""))
		out.append({"id": "npc_" + String(d["id"]), "kind": "npc_quest", "quest": d["id"], "name": pl if pl != "" else String(d["npc"]),
			"sub": "%s attend quelqu'un..." % _cap(String(d["npc"])), "pos": Vector3(float(d["x"]), 0, float(d["z"])),
			"r": float(AD.V["nq.clear_r"]), "bare": 7.0, "silent": pl == "LA STÈLE"})
		if d["type"] == "zone2":
			out.append({"id": "faille", "kind": "faille", "quest": d["id"], "name": String(d["spot_name"]),
				"sub": "Une crevasse incandescente fend la montagne. Il en sort une chaleur étouffante.",
				"pos": Vector3(float(d["spot_x"]), 0, float(d["spot_z"])), "r": 16.0, "bare": 12.0})
	return out


static func _cap(s: String) -> String:
	var l := s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)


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


## Vrai si la position est sur le sol dégagé d'un lieu (« bare » : rayon sans herbe haute, ex. autour du PNJ).
static func bare(p: Vector3) -> bool:
	for poi in LIST:
		if poi.has("bare"):
			var c: Vector3 = poi["pos"]
			if Vector2(p.x - c.x, p.z - c.z).length() < float(poi["bare"]):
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
	var yaw := deg_to_rad(poi.get("yaw", 0.0))
	root.rotation.y = yaw
	# hauteur du sol sous un point local, dans le repère tourné du lieu
	var gy := func(lx: float, lz: float) -> float:
		var w := Vector3(lx, 0, lz).rotated(Vector3.UP, yaw)
		return stream.height_at(c.x + w.x, c.z + w.z) - base_h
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
		"sanctuaire":
			_sanctuary(root, body, gy)
		"fort":
			_fort(root, body, gy)
		"moulin":
			_mill(root, body, gy)
		"mine":
			_mine(root, body, gy)
		"ronceux_pnj":
			_brambles(root, gy, 7, 6.0, float(poi["r"]) * 0.8, 5, true)
			root.add_child(load("res://scripts/npc_ronceux.gd").new())
		"roncier":
			_roncier(root, body, gy, float(poi["r"]))
		"npc_quest":
			if not poi.get("silent", false):
				_campfire(root, body, gy)
			var npc = load("res://scripts/npc_quest.gd").new()
			npc.setup(String(poi["quest"]))
			root.add_child(npc)
		"faille":
			_faille(root, body, gy)
		"echo_orb":
			_echo_plaza(root, body, gy)
		"dg_gate":
			_bramble_gate(root, body, gy, Vector3.ZERO, atan2(2.0 - c.x, 2.0 - c.z) - yaw, String(poi["dungeon"]))
		"arbre":
			var mi := MeshInstance3D.new()
			mi.mesh = Nature.dead_tree(2)
			mi.scale = Vector3.ONE * 4.2
			mi.rotation.y = 0.7
			root.add_child(mi)
			_solid(body, Vector3(0, 6, 0), Vector3(3.2, 12, 3.2))
			# entrée du Domaine de la ronce (dungeon.gd) : arche envahie de ronces, portail rouge
			var e := Vector3(float(AD.V["dungeon.entrance_x"]), 0, float(AD.V["dungeon.entrance_z"]))
			var l := (e - c).rotated(Vector3.UP, -yaw)
			_bramble_gate(root, body, gy, l, atan2(2.0 - e.x, 2.0 - e.z) - yaw)
	return root


## Arche du Domaine de la ronce : ouverture face à la stèle, portail rouge qui pulse, épines autour.
## Couleurs des arches : [voile, lumière, épines, lueur des épines].
const GATE_COLORS := {
	"ronce": [Color(0.9, 0.12, 0.06, 0.55), Color(1.0, 0.2, 0.1), Color(0.1, 0.04, 0.05), Color(0.6, 0.05, 0.03)],
	"boar": [Color(0.85, 0.5, 0.15, 0.55), Color(1.0, 0.6, 0.25), Color(0.28, 0.18, 0.09), Color(0, 0, 0)],
	"champi": [Color(0.3, 0.8, 1.0, 0.55), Color(0.35, 0.85, 1.0), Color(0.45, 0.25, 0.7), Color(0.3, 0.8, 1.0)],
	"wolf": [Color(0.35, 0.45, 0.9, 0.55), Color(0.5, 0.6, 1.0), Color(0.86, 0.83, 0.74), Color(0, 0, 0)],
	"sylvan": [Color(0.85, 0.8, 0.25, 0.55), Color(1.0, 0.85, 0.35), Color(0.3, 0.2, 0.1), Color(0.8, 0.65, 0.15)],
	"imp": [Color(0.4, 1.0, 0.3, 0.55), Color(0.45, 1.0, 0.35), Color(0.22, 0.05, 0.04), Color(0.35, 1.0, 0.25)],
}


static func _bramble_gate(root: Node3D, body: StaticBody3D, gy: Callable, l: Vector3, rot: float, dg := "ronce") -> void:
	var gc: Array = GATE_COLORS[dg]
	var g := Node3D.new()
	g.name = "BrambleGate"
	g.position = Vector3(l.x, gy.call(l.x, l.z) - 0.1, l.z)
	g.rotation.y = rot
	root.add_child(g)
	g.add_to_group("dungeon_gate")
	_prop(g, "arch", Vector3.ZERO, 0.0, 1.0)
	for sx in [-2.3, 2.3]:
		var w := Vector3(sx, 3.0, 0).rotated(Vector3.UP, rot) + g.position
		_solid(body, w, Vector3(1.4, 6.0, 2.2), rot)
	# voile rouge dans l'ouverture
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.75
	cm.bottom_radius = 1.75
	cm.height = 0.03
	cm.radial_segments = 32
	disc.mesh = cm
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, 2.3, 0)
	disc.scale = Vector3(1.0, 1.0, 1.35)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.albedo_color = gc[0]
	disc.material_override = dm
	g.add_child(disc)
	var tw := disc.create_tween().set_loops()
	tw.tween_property(dm, "albedo_color:a", 0.8, 1.2)
	tw.tween_property(dm, "albedo_color:a", 0.45, 1.2)
	var li := OmniLight3D.new()
	li.light_color = gc[1]
	li.light_energy = 2.0
	li.omni_range = 9.0
	li.position = Vector3(0, 2.3, 1.0)
	g.add_child(li)
	# épines noires qui sortent du sol et grimpent sur l'arche
	var thorn := StandardMaterial3D.new()
	thorn.albedo_color = gc[2]
	thorn.emission_enabled = gc[3] != Color(0, 0, 0)
	thorn.emission = gc[3]
	thorn.emission_energy_multiplier = 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(1.6, 3.4), rng.randf_range(0.0, 5.5) if i < 14 else 0.0, rng.randf_range(-1.4, 1.4))
		if i >= 14:
			pos = Vector3(rng.randf_range(-3.5, 3.5), 0.0, rng.randf_range(-1.5, 2.5) * (1.0 if absf(pos.x) > 1.8 else 0.0) - (rng.randf_range(1.6, 2.6) if absf(pos.x) <= 1.8 else 0.0))
		var k := rng.randf_range(0.6, 1.5)
		Mats.cylinder(g, 0.0, 0.13 * k, 1.1 * k, thorn, pos + Vector3(0, 0.5 * k, 0), Vector3(rng.randf_range(-35, 35), 0, rng.randf_range(-35, 35)), 5)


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


## Collision qui épouse un décor Meshy : enveloppe convexe de chacun de ses maillages
## (même repère que root, où le corps est posé à l'origine).
static func _mesh_solid(body: StaticBody3D, root: Node3D, inst: Node3D, concave := false) -> void:
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var n: Node = mi
		while n != root and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var cs := CollisionShape3D.new()
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		cs.shape = mesh.create_trimesh_shape() if concave else mesh.create_convex_shape(true, true)
		cs.transform = xf
		body.add_child(cs)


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
			var col := _prop(root, "column", p + Vector3(0, 0.75, 0), rad_to_deg(a) + 90.0, 0.9, Vector3(0, 0, 88))
			_mesh_solid(body, root, col)   # collision épousant la colonne couchée (on peut marcher dessus)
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


## Parvis de la Sphère des échos : dalle ronde gravée (la sphère au centre, main.gd), six piliers brisés autour,
## deux colonnes tombées.
static func _echo_plaza(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var stone := _stone_mat(Color(0.36, 0.34, 0.30))
	var cy: float = gy.call(0.0, 0.0)
	Mats.cylinder(root, 5.2, 5.6, 0.3, stone, Vector3(0, cy - 0.15, 0), Vector3.ZERO, 24)
	Mats.cylinder(root, 3.0, 3.1, 0.06, _rune_mat(), Vector3(0, cy + 0.02, 0), Vector3.ZERO, 24)
	Mats.cylinder(root, 2.7, 2.8, 0.08, stone, Vector3(0, cy + 0.04, 0), Vector3.ZERO, 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var p := Vector3(cos(a) * 9.0, 0, sin(a) * 9.0)
		p.y = gy.call(p.x, p.z)
		if i == 1 or i == 4:
			var col := _prop(root, "column", p + Vector3(0, 0.75, 0), rad_to_deg(a) + 90.0, 0.85, Vector3(0, 0, 88))
			_mesh_solid(body, root, col)
			continue
		var k := rng.randf_range(0.55, 0.9)   # piliers brisés (plus courts)
		_prop(root, "column", p - Vector3(0, 0.1, 0), rng.randf_range(0, 360), k)
		_solid(body, p + Vector3(0, 2.0 * k, 0), Vector3(1.4 * k, 4.0 * k, 1.4 * k))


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


## Petit campement d'habitant : feu de camp, caisse, rondin (le PNJ est au centre, le feu à côté).
static func _campfire(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var wood := _wood_mat()
	var c := Vector3(2.6, 0, 1.4)
	var fy: float = gy.call(c.x, c.z)
	for i in 5:
		var a := TAU * i / 5.0
		Mats.cylinder(root, 0.1, 0.1, 1.0, wood, c + Vector3(cos(a) * 0.25, fy + 0.18, sin(a) * 0.25), Vector3(70, rad_to_deg(a), 0))
	Mats.sphere(root, 0.3, Mats.col(Color(1.0, 0.4, 0.1), 0.5, 3.0), c + Vector3(0, fy + 0.12, 0), 8)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.55, 0.25)
	li.light_energy = 1.6
	li.omni_range = 7.0
	li.position = c + Vector3(0, fy + 0.9, 0)
	root.add_child(li)
	var crate := _wood_mat(Color(0.42, 0.30, 0.18))
	Mats.box(root, Vector3(0.9, 0.7, 0.7), crate, Vector3(-2.2, gy.call(-2.2, -1.8) + 0.35, -1.8), Vector3(0, 20, 0))
	_solid(body, Vector3(-2.2, gy.call(-2.2, -1.8) + 0.35, -1.8), Vector3(0.9, 0.7, 0.7))
	Mats.cylinder(root, 0.3, 0.3, 1.6, wood, Vector3(1.2, gy.call(1.2, -2.6) + 0.3, -2.6), Vector3(0, 30, 90))


## Faille de braise (quête « zone2 ») : crevasse incandescente entre des aiguilles de basalte ; le repère de
## quête (quest_spot.gd) apparaît au centre tant que la quête est en cours.
static func _faille(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var V = load("res://scripts/volcanic.gd")
	var rk: Material = V.rock_material()
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var rr := 7.5 + (i % 3) * 1.6
		var p := Vector3(cos(a) * rr, 0, sin(a) * rr)
		var mi := MeshInstance3D.new()
		mi.mesh = V.mesh(["rock_spire", "rock_crag", "rock_block"][i % 3])
		mi.material_override = rk
		mi.scale = Vector3.ONE * (2.2 + (i % 4) * 0.6)
		mi.rotation.y = a * 1.7
		mi.position = p + Vector3(0, gy.call(p.x, p.z) - 0.3, 0)
		root.add_child(mi)
		_solid(body, mi.position + Vector3(0, 1.5, 0), Vector3(2.4, 3.0, 2.4), a)
	# crevasse : lave au fond d'une fente allongée
	var lava := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.2, 9.0)
	lava.mesh = pm
	lava.material_override = V.lava_material()
	lava.position = Vector3(0, gy.call(0.0, 0.0) + 0.05, 0)
	lava.rotation.y = 0.5
	root.add_child(lava)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.45, 0.12)
	li.light_energy = 4.0
	li.omni_range = 16.0
	li.position = Vector3(0, gy.call(0.0, 0.0) + 1.5, 0)
	root.add_child(li)
	var sm := CPUParticles3D.new()
	sm.amount = 24
	sm.lifetime = 3.0
	sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sm.emission_box_extents = Vector3(0.8, 0.1, 4.0)
	sm.direction = Vector3.UP
	sm.spread = 15.0
	sm.initial_velocity_min = 1.5
	sm.initial_velocity_max = 3.0
	sm.gravity = Vector3(0, 0.3, 0)
	sm.scale_amount_min = 0.08
	sm.scale_amount_max = 0.18
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 6
	sp.rings = 3
	sm.mesh = sp
	sm.material_override = Mats.col(Color(1.0, 0.5, 0.15), 0.5, 4.0)
	sm.rotation.y = 0.5
	sm.position = Vector3(0, gy.call(0.0, 0.0) + 0.2, 0)
	root.add_child(sm)


## Point d'un lieu (repère local tourné) -> monde.
static func local_to_world(poi: Dictionary, l: Vector3) -> Vector3:
	return poi["pos"] + l.rotated(Vector3.UP, deg_to_rad(poi.get("yaw", 0.0)))


## Tourne sur lui-même (roue du moulin).
class Spinner extends Node3D:
	var speed := 0.35
	func _process(delta: float) -> void:
		rotate_object_local(Vector3.FORWARD, speed * delta)


## Sanctuaire : grand temple en ruine sur trois gradins, sous son dôme brisé un autel portant
## la sphère rouge fendue (celle qui corrompt les Ronceux), lueur rouge. On monte les marches.
static func _sanctuary(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var t := _prop(root, "temple", Vector3(0, -0.25, 0), 0.0, 1.0)
	_mesh_solid(body, root, t, true)
	var top := 4.55   # dessus du terre-plein du temple (sous le dôme)
	var alt := _prop(root, "altar_red", Vector3(0, top, 0), 20.0, 1.1)
	_mesh_solid(body, root, alt)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.15, 0.1)
	li.light_energy = 3.0
	li.omni_range = 14.0
	li.position = Vector3(0, top + 2.2, 0)
	root.add_child(li)
	# blocs tombés autour
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var stone := _stone_mat()
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(12.5, 17.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.z > 8.0 and absf(p.x) < 5.0:
			continue   # pas devant l'escalier
		var sz := Vector3(rng.randf_range(0.8, 1.8), rng.randf_range(0.5, 1.1), rng.randf_range(0.8, 1.6))
		p.y = gy.call(p.x, p.z) + sz.y * 0.4
		Mats.box(root, sz, stone, p, Vector3(rng.randf_range(-12, 12), rng.randf() * 360.0, rng.randf_range(-12, 12)))
		_solid(body, p, sz * 0.9)
	for i in 3:
		var a := 0.6 + i * 1.9
		var p := Vector3(cos(a) * 14.0, 0, sin(a) * 14.0)
		var col := _prop(root, "column", p + Vector3(0, gy.call(p.x, p.z) + 0.75, 0), rad_to_deg(a) + 90.0, 0.9, Vector3(0, 0, 88))
		_mesh_solid(body, root, col)


## Fort des pionniers : enceinte de palissades (3 par côté), porte à deux tours, cabane,
## tour de guet dans un angle, caisses et tonneaux.
static func _fort(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	const L := 8.18
	var half := L * 1.5
	# porte (côté +Z)
	var g := _prop(root, "fort_gate", Vector3(0, gy.call(0.0, half) - 0.15, half), 0.0, 1.0)
	_mesh_solid(body, root, g, true)
	for sx in [-1.0, 1.0]:
		var x: float = sx * (5.1 + L * 0.5)
		_palisade(root, body, gy, Vector3(x, 0, half), 0.0)
	for i in [-1, 0, 1]:
		_palisade(root, body, gy, Vector3(i * L, 0, -half), 180.0)
		_palisade(root, body, gy, Vector3(-half, 0, i * L), 90.0)
		_palisade(root, body, gy, Vector3(half, 0, i * L), -90.0)
	var cab := _prop(root, "cabin", Vector3(-4.5, gy.call(-4.5, -6.0) - 0.1, -6.0), 15.0, 1.0)
	_solid(body, Vector3(-4.5, gy.call(-4.5, -6.0) + 2.2, -6.5), Vector3(5.6, 4.4, 4.8), deg_to_rad(15.0))
	_prop(root, "tower", Vector3(7.2, gy.call(7.2, -7.2) - 0.2, -7.2), -20.0, 0.9)
	for sx in [-1.7, 1.7]:
		for sz in [-2.5, 2.5]:
			_solid(body, Vector3(7.2, 4.0, -7.2) + Vector3(sx, 0, sz).rotated(Vector3.UP, deg_to_rad(-20.0)), Vector3(0.6, 8.0, 0.6), deg_to_rad(-20.0))
	var crate := _wood_mat(Color(0.42, 0.30, 0.18))
	for t in [[Vector3(5.0, 0, 3.0), 10.0, 1.0], [Vector3(5.9, 0, 3.6), -25.0, 0.8], [Vector3(5.3, 0, 4.4), 40.0, 0.7]]:
		var p: Vector3 = t[0]
		var k: float = t[2]
		Mats.box(root, Vector3.ONE * k, crate, p + Vector3(0, gy.call(p.x, p.z) + k * 0.5, 0), Vector3(0, t[1], 0))
		_solid(body, p + Vector3(0, gy.call(p.x, p.z) + k * 0.5, 0), Vector3.ONE * k, deg_to_rad(t[1]))
	var wood := _wood_mat()
	for p in [Vector3(-1.0, 0, -2.0), Vector3(-0.2, 0, -2.6)]:
		Mats.cylinder(root, 0.4, 0.4, 1.0, wood, p + Vector3(0, gy.call(p.x, p.z) + 0.5, 0))
		_solid(body, p + Vector3(0, gy.call(p.x, p.z) + 0.5, 0), Vector3(0.8, 1.0, 0.8))


static func _palisade(root: Node3D, body: StaticBody3D, gy: Callable, p: Vector3, rot: float) -> void:
	p.y = minf(gy.call(p.x, p.z), minf(gy.call(p.x + 4.0, p.z), gy.call(p.x - 4.0, p.z))) - 0.3
	_prop(root, "palisade", p, rot, 1.0)
	_solid(body, p + Vector3(0, 2.4, 0), Vector3(8.2, 4.8, 0.9).rotated(Vector3.UP, 0.0), deg_to_rad(rot))


## Moulin : maison sur le terre-plein, étang creusé devant (world_stream « pond »),
## grande roue qui tourne en trempant dans l'eau.
static func _mill(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var m := _prop(root, "mill", Vector3(0, -0.15, 0), 0.0, 1.0)
	_mesh_solid(body, root, m, true)
	var wheel := Spinner.new()
	wheel.position = Vector3(-1.2, 1.6, 4.5)
	root.add_child(wheel)
	_prop(wheel, "mill_wheel", Vector3(0, -3.0, 0), 0.0, 1.0)
	var wood := _wood_mat()
	Mats.cylinder(root, 0.22, 0.22, 1.6, wood, Vector3(-1.2, 1.6, 3.8), Vector3(90, 0, 0))   # axe


## Mine effondrée : entrée dans la roche adossée à la colline, rails qui en sortent, wagonnet,
## lanternes.
static func _mine(root: Node3D, body: StaticBody3D, gy: Callable) -> void:
	var m := _prop(root, "mine", Vector3(0, -1.5, -5.0), 0.0, 1.4)
	_mesh_solid(body, root, m, true)
	var iron := Mats.col(Color(0.22, 0.2, 0.22), 0.6)
	var wood := _wood_mat(Color(0.35, 0.24, 0.15))
	for i in 9:
		var z := 2.2 + i * 1.1
		Mats.box(root, Vector3(1.6, 0.12, 0.3), wood, Vector3(0, gy.call(0.0, z) + 0.06, z))
	for sx in [-0.55, 0.55]:
		Mats.box(root, Vector3(0.08, 0.1, 10.0), iron, Vector3(sx, gy.call(0.0, 6.6) + 0.17, 6.6))
	var cart := _prop(root, "mine_cart", Vector3(0, gy.call(0.0, 8.0) + 0.15, 8.0), 90.0, 1.0)
	_solid(body, Vector3(0, gy.call(0.0, 8.0) + 0.9, 8.0), Vector3(1.4, 1.7, 2.0))
	for sx in [-3.2, 3.2]:
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.7, 0.35)
		li.light_energy = 1.6
		li.omni_range = 7.0
		li.position = Vector3(sx, gy.call(sx, 1.5) + 2.6, 1.5)
		root.add_child(li)
		Mats.sphere(root, 0.16, Mats.col(Color(1.0, 0.75, 0.4), 0.3, 3.0), li.position, 6)
		Mats.cylinder(root, 0.08, 0.08, 2.6, wood, Vector3(sx, gy.call(sx, 1.5) + 1.3, 1.5))


## Buissons de ronces (sphères aplaties sombres, épines, mûres) en MultiMesh : n buissons entre r0 et r1 m du
## centre. berries_on : mûres visibles d'office (sinon nœud « Berries » caché, montré par l'autel).
static func _brambles(root: Node3D, gy: Callable, n: int, r0: float, r1: float, seed_: int, berries_on: bool, k := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bush_x := []
	var thorn_x := []
	var berry_x := []
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(r0 * r0, r1 * r1))
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = gy.call(p.x, p.z)
		var sz := rng.randf_range(1.0, 2.2) * k
		bush_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sz * 1.3, sz * 0.8, sz * 1.2)), p + Vector3(0, sz * 0.35, 0)))
		for j in 14:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1.0), rng.randf_range(-1, 1)).normalized()
			var b := Basis(Quaternion(Vector3.UP, d)).scaled(Vector3.ONE * sz * rng.randf_range(0.5, 0.9))
			thorn_x.append(Transform3D(b, p + Vector3(0, sz * 0.35, 0) + Vector3(d.x * sz * 1.0, d.y * sz * 0.55, d.z * sz * 0.95)))
		for j in 6:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 1.0), rng.randf_range(-1, 1)).normalized()
			berry_x.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), p + Vector3(0, sz * 0.35, 0) + Vector3(d.x * sz * 1.25, d.y * sz * 0.8, d.z * sz * 1.15)))
	var bush_m := SphereMesh.new()
	bush_m.radius = 1.0
	bush_m.height = 2.0
	bush_m.radial_segments = 10
	bush_m.rings = 6
	bush_m.material = Mats.col(Color(0.12, 0.22, 0.1), 0.95)
	var thorn_m := CylinderMesh.new()
	thorn_m.top_radius = 0.0
	thorn_m.bottom_radius = 0.09
	thorn_m.height = 0.9
	thorn_m.radial_segments = 5
	var tm := Mats.col(Color(0.1, 0.05, 0.05), 0.8)
	tm.emission_enabled = true
	tm.emission = Color(0.25, 0.03, 0.02)
	tm.emission_energy_multiplier = 0.3
	thorn_m.material = tm
	var berry_m := SphereMesh.new()
	berry_m.radius = 0.11
	berry_m.height = 0.22
	berry_m.radial_segments = 8
	berry_m.rings = 4
	berry_m.material = Mats.col(Color(0.16, 0.04, 0.2), 0.25)
	for pair in [[bush_m, bush_x, ""], [thorn_m, thorn_x, ""], [berry_m, berry_x, "Berries"]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = pair[1].size()
		for i in pair[1].size():
			mm.set_instance_transform(i, pair[1][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = 300.0
		if pair[2] != "":
			mmi.name = pair[2]
			mmi.visible = berries_on
		root.add_child(mmi)


## Grand Roncier : clairière envahie de buissons de ronces (dont un anneau serré, une seule trouée vers le sud-est),
## arches d'épines géantes, et au centre l'autel du cœur (roncier_altar.gd) sur un socle de pierre.
static func _roncier(root: Node3D, body: StaticBody3D, gy: Callable, r: float) -> void:
	_brambles(root, gy, 70, 6.5, r * 1.15, 31, false, 0.75)
	# anneau serré autour de l'autel, ouvert d'un côté
	var ring := Node3D.new()
	root.add_child(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var thorn := Mats.col(Color(0.1, 0.04, 0.05), 0.8)
	thorn.emission_enabled = true
	thorn.emission = Color(0.3, 0.04, 0.03)
	thorn.emission_energy_multiplier = 0.15
	for i in 16:
		var a := TAU * i / 16.0
		if absf(wrapf(a - PI * 0.25, -PI, PI)) < 0.45:
			continue   # trouée (vers +x +z)
		var p := Vector3(cos(a) * 5.2, 0, sin(a) * 5.2)
		p.y = gy.call(p.x, p.z)
		var h := rng.randf_range(1.6, 3.0)
		Mats.cylinder(ring, 0.0, 0.22, h, thorn, p + Vector3(0, h * 0.5, 0), Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-25, 25)), 6)
		_solid(body, p + Vector3(0, 0.9, 0), Vector3(1.4, 1.8, 1.4), a)
	# grandes épines noires plantées dans le sol, penchées vers l'extérieur
	for i in 22:
		var a := TAU * i / 22.0 + rng.randf_range(-0.12, 0.12)
		var rr := rng.randf_range(r * 0.55, r * 1.05)
		var p := Vector3(cos(a) * rr, 0, sin(a) * rr)
		p.y = gy.call(p.x, p.z)
		var h := rng.randf_range(2.5, 5.0)
		var tilt := rng.randf_range(12.0, 30.0)
		var t := Node3D.new()
		t.position = p
		t.rotation = Vector3(0, -a + PI * 0.5, 0)
		ring.add_child(t)
		Mats.cylinder(t, 0.0, 0.28, h, thorn, Vector3(0, h * 0.45, 0), Vector3(-tilt, 0, 0), 6)
	# autel : socle de pierre, nid de ronces, creux au centre
	var stone := _stone_mat(Color(0.28, 0.3, 0.27))
	var y0: float = gy.call(0.0, 0.0)
	Mats.cylinder(root, 1.1, 1.35, 0.9, stone, Vector3(0, y0 + 0.45, 0), Vector3.ZERO, 10)
	_solid(body, Vector3(0, y0 + 0.45, 0), Vector3(2.4, 0.9, 2.4))
	for i in 10:
		var a := TAU * i / 10.0
		Mats.cylinder(root, 0.0, 0.08, 0.8, thorn, Vector3(cos(a) * 0.75, y0 + 1.15, sin(a) * 0.75), Vector3(cos(a) * 40.0, 0, -sin(a) * 40.0), 5)
	var alt: Node3D = load("res://scripts/roncier_altar.gd").new()
	alt.position = Vector3(0, y0, 0)
	root.add_child(alt)

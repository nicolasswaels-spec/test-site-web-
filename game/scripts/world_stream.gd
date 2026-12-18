extends Node3D
## Monde ouvert, généré par morceaux (carrés de CHUNK m) autour des joueurs :
##  - relief (collines, quelques montagnes, cuvettes) avec son terrain solide (HeightMapShape3D) ;
##  - lacs (eau à WATER_Y, peu profonde : on peut y marcher) ;
##  - forêt (arbres + troncs solides), rochers, et de près l'herbe et les plantes ;
##  - lieux remarquables (pois.gd), créés avec le morceau qui les contient.
## Chaque morceau est toujours identique (graine = ses coordonnées) : rien ne change quand on revient.
## Seuls les morceaux proches existent, le monde peut donc être très grand.

const Nature = preload("res://scripts/nature.gd")
const Mats = preload("res://scripts/mats.gd")
const Pois = preload("res://scripts/pois.gd")
const MossScript = preload("res://scripts/creature_moss.gd")
const FawnScript = preload("res://scripts/creature_fawn.gd")
const CritterScript = preload("res://scripts/creature_critter.gd")   # lapin-luciole, hibou-boule
const BrambleScript = preload("res://scripts/creature_bramble.gd")
const AD = preload("res://scripts/adventure_data.gd")
const CreatureLevel = preload("res://scripts/creature_level.gd")
const ChampiScript = preload("res://scripts/creature_champignard.gd")
const BeastScript = preload("res://scripts/creature_beast.gd")
const EdgeScript = preload("res://scripts/creature_edge.gd")   # arbre ancien, diablotin, spectre (bords de la zone 1)
const Zones = preload("res://scripts/zones.gd")
const HarvestScript = preload("res://scripts/harvest_node.gd")
const ChestScript = preload("res://scripts/world_chest.gd")
const Z2Script = preload("res://scripts/creature_z2.gd")
const Volcanic = preload("res://scripts/volcanic.gd")
const Overpop = preload("res://scripts/overpop.gd")   # surpopulation des zones nommées
const ZoneMood = preload("res://scripts/zone_mood.gd")   # ambiances : forêt dense (loups), arbres morts, champignons géants

## ZONE 2 (volcanique) : région à part, loin à l'est de la forêt (on y va par la sphère, pas à pied).
## Bornes alignées sur les morceaux de 128 m ; murailles de roche sur les bords ; volcan au nord.
const Z2_X0 := 7040.0
const Z2_X1 := 8576.0
const Z2_Z0 := -768.0
const Z2_Z1 := 768.0
const Z2_ORB := Vector3(7808, 0, 450)        # sphère de la zone 2 (arrivée)
const Z2_VOLCANO := Vector2(7808, -330)      # sommet du volcan (cratère)
# apparitions : classeur de l'aventure (onglets « Monstres » et « Créatures pacifiques »)
const BRAMBLE_CHANCE: float = AD.V["bramble.spawn_chance"]   # Ronceux : chance par morceau (forêt dense, loin de l'eau)
const BRAMBLE_COUNT := Vector2i(int(AD.V["bramble.count_min"]), int(AD.V["bramble.count_max"]))   # nombre par morceau
const BRAMBLE_SAFE_R: float = AD.V["bramble.safe_r"]          # jamais près de la stèle
const BRAMBLE_MAX_DIST: float = AD.V["bramble.max_dist"]
const BRAMBLE_DENSITY: float = AD.V["bramble.min_density"]    # forêt assez dense
const BRAMBLE_WATER: float = AD.V["bramble.water_margin"]     # hauteur mini au-dessus de l'eau
const MOSS_HOME_R: float = AD.V["moss.home_r"]                # près de la stèle : plus de chats mousse (de quoi faire des potions)
const MOSS_PER_CHUNK := Vector2i(int(AD.V["moss.group_min"]), int(AD.V["moss.group_max"]))   # chats mousse par groupe
const MOSS_SECOND: float = AD.V["moss.second_group"]          # chance d'un 2e groupe (hors abords de la stèle)
const MOSS_HOME_GROUPS: int = int(AD.V["moss.home_groups"])   # abords de la stèle : groupes par morceau
const MOSS_HOME_MIN: int = int(AD.V["moss.home_group_min"])   # abords de la stèle : chats par groupe (min)
const MOSS_ALT_FULL: float = AD.V["moss.alt_full"]            # en dessous : tous les chats mousse prévus apparaissent
const MOSS_ALT_MAX: float = AD.V["moss.alt_max"]              # au-dessus : presque plus aucun
const FAWN_CHANCE: float = AD.V["fawn.chance"]                # faon lunaire, loin de l'eau
const FAWN_CHANCE_SHORE: float = AD.V["fawn.chance_shore"]    # faon lunaire, morceau avec des berges
const FAWN_MIN_DIST: float = AD.V["fawn.min_dist"]

const CHUNK := 128.0
const GRID := 4.0            # pas du maillage de terrain (m)
const LOAD_R := 3.2          # morceaux chargés jusqu'à cette distance (en morceaux) du joueur
const UNLOAD_R := 4.2
const DETAIL_R := 1.6        # herbe, plantes, buissons
const DETAIL_UNLOAD_R := 2.2
const DETAIL_TILE := 32.0
const TREE_TRIES := 0.0125   # essais d'arbre par m² (la moitié environ est gardée)
const CLEAR_R := 22.0        # clairière autour de la sphère de départ
const FLAT_R := 40.0         # le sol est plat jusque-là autour de la sphère...
const FLAT_BLEND := 170.0    # ...puis le relief monte progressivement
const WATER_Y := -2.0
const MAX_DEPTH := 1.3       # profondeur max des lacs (on y marche, la caméra reste hors de l'eau)

## Lacs placés à la main (x, z, rayon) ; d'autres petites mares naissent dans les creux du relief.
const LAKES := [Vector3(260, -180, 90), Vector3(-900, 900, 140), Vector3(1100, -800, 75),
	Vector3(-520, -1100, 110), Vector3(700, 1000, 60), Vector3(-1350, -300, 90)]

var size := 3600.0
var dungeon = null           # donjon ouvert (dungeon.gd) : son sol remplace le relief au-delà de X_MIN
var clear_center := Vector3.ZERO
var high := true
var targets: Array = []      # nœuds autour desquels charger (les joueurs)
var ground_mat: Material     # matériau du sol (celui de main.gd)

var _pines: Array = []
var _maples: Array = []
var _dead: Array = []
var _rocks: Array = []
var _grass: Mesh
var _plants: Array = []
var _bushes: Array = []
var _flower: Mesh
var _flower_mat: Material
var _trunk := CylinderShape3D.new()
var _chunks := {}            # Vector2i -> Node3D
var _details := {}           # Vector2i -> Node3D
var _hcache := {}            # Vector2i -> hauteurs de la grille du morceau (avec bordure)
var _hills := FastNoiseLite.new()
var _mount := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var water: MeshInstance3D
var _lava_noise := FastNoiseLite.new()
var _water_mat: Material
var _in_z2_water := false


func _init() -> void:
	_hills.seed = 7
	_hills.frequency = 0.0042
	_hills.fractal_octaves = 4
	_mount.seed = 21
	_mount.frequency = 0.0011
	_mount.fractal_octaves = 3
	_fine.seed = 3
	_fine.frequency = 0.03
	_fine.fractal_octaves = 2
	_lava_noise.seed = 55
	_lava_noise.frequency = 0.0035
	_lava_noise.fractal_octaves = 2


func _ready() -> void:
	_pines = Nature.pines()
	_maples = Nature.maples()
	for i in 3:
		_dead.append(Nature.dead_tree(i + 1))
	for i in 5:
		_rocks.append(Nature.rock(i + 1))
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
	_build_water()


# ------------------------------------------------------------------ relief

## Hauteur du sol en (x, z). Fonction pure : le terrain, les arbres, les lieux et le joueur s'y fient.
func height_at(x: float, z: float) -> float:
	if dungeon != null and dungeon.contains(x, z):
		return dungeon.floor_y(x, z)
	var h := _raw_height(x, z)
	# lieux remarquables : terre-plein à la hauteur de leur centre (sauf le ponton, au bord du lac)
	for poi in Pois.LIST:
		if Pois.kind_of(poi) == "lac":
			continue
		var c: Vector3 = poi["pos"]
		var d := Vector2(x - c.x, z - c.z).length()
		var r: float = poi["r"]
		if d < r * 1.6:
			h = lerpf(_poi_base(poi), h, smoothstep(r * 0.9, r * 1.6, d))
		# étang creusé (moulin) : sous le niveau de l'eau, bords en pente douce
		if poi.has("pond") and d < r * 2.0:
			var pd: Vector3 = poi["pond"]
			var pc := Vector3(pd.x, 0, pd.y).rotated(Vector3.UP, deg_to_rad(poi.get("yaw", 0.0)))
			var dp := Vector2(x - c.x - pc.x, z - c.z - pc.z).length()
			if dp < pd.z:
				h = lerpf(WATER_Y - 1.0, h, smoothstep(pd.z * 0.55, pd.z, dp))
	return h


var _poi_h := {}
func _poi_base(poi: Dictionary) -> float:
	if not _poi_h.has(poi["id"]):
		var c: Vector3 = poi["pos"]
		_poi_h[poi["id"]] = poi["base"] if poi.has("base") else maxf(_raw_height(c.x, c.z), WATER_Y + 1.0)
	return _poi_h[poi["id"]]


## Vrai dans la région de la zone 2 (tout ce qui est loin à l'est).
static func in_zone2(x: float) -> bool:
	return x > Z2_X0 - 400.0


## Relief de la zone 2 : basalte bosselé, volcan à cratère, coulées de lave (creux sous le niveau de la lave),
## murailles sur les bords, replat autour de la sphère.
func _z2_height(x: float, z: float) -> float:
	var h := _hills.get_noise_2d(x * 1.3, z * 1.3) * 9.0 + 4.0
	h += _fine.get_noise_2d(x, z) * 1.4
	var dv := Vector2(x - Z2_VOLCANO.x, z - Z2_VOLCANO.y).length()
	h += 95.0 * exp(-pow(dv / 170.0, 2.0))
	if dv < 46.0:
		h -= (46.0 - dv) / 46.0 * 38.0   # cratère
	var ds := Vector2(x - Z2_ORB.x, z - Z2_ORB.z).length()
	# coulées de lave : lignes sinueuses (bruit), loin de la sphère et du cratère
	var ln := absf(_lava_noise.get_noise_2d(x, z))
	# interrompues par endroits (passages de roche : on circule sans traverser la lave)
	var gap := _hills.get_noise_2d(x * 1.3 + 911.0, z * 1.3 - 377.0)
	if ds > 120.0 and dv > 150.0 and ln < 0.05 and gap > -0.12:
		var k := smoothstep(-0.12, 0.0, gap)
		h = lerpf(h, WATER_Y - 1.0, k * (1.0 - smoothstep(0.02, 0.05, ln)))
	# murailles sur les bords (on ne sort pas de la zone)
	var e := minf(minf(x - Z2_X0, Z2_X1 - x), minf(z - Z2_Z0, Z2_Z1 - z))
	h += smoothstep(150.0, 0.0, e) * 75.0
	return lerpf(2.0, h, smoothstep(30.0, 110.0, ds))


func _raw_height(x: float, z: float) -> float:
	if in_zone2(x):
		return _z2_height(x, z)
	var h := _hills.get_noise_2d(x, z) * 20.0 + 4.5   # +4,5 : seuls les creux profonds deviennent des mares
	h += maxf(0.0, _mount.get_noise_2d(x, z) - 0.06) * 170.0          # quelques vraies montagnes
	h += _fine.get_noise_2d(x, z) * 0.8
	for l in LAKES:
		var d := Vector2(x - l.x, z - l.y).length()
		if d < l.z * 1.6:
			h = lerpf(h, WATER_Y - MAX_DEPTH, smoothstep(l.z * 1.5, l.z * 0.75, d))
	# sentiers : légèrement aplanis (pente douce sous les pieds)
	if on_path(Vector3(x, 0, z), 1.5):
		h *= 0.85
	# fonds peu profonds : on marche dans l'eau sans que la caméra plonge
	if h < WATER_Y:
		h = WATER_Y - minf(MAX_DEPTH, (WATER_Y - h) * 0.3)
	# clairière de départ : plate autour de la sphère
	var ds := Vector2(x - clear_center.x, z - clear_center.z).length()
	return lerpf(0.0, h, smoothstep(FLAT_R, FLAT_BLEND, ds))


## Pente (0 = plat, 1 = 45°) estimée sur 2 m.
func slope_at(x: float, z: float) -> float:
	var dx := height_at(x + 1.0, z) - height_at(x - 1.0, z)
	var dz := height_at(x, z + 1.0) - height_at(x, z - 1.0)
	return Vector2(dx, dz).length() * 0.5


## Hauteur rapide : interpolée dans la grille du morceau déjà calculé (sinon calcul complet).
func ground_y(x: float, z: float) -> float:
	if dungeon != null and dungeon.contains(x, z):
		return dungeon.floor_y(x, z)
	var k := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	if not _hcache.has(k):
		return height_at(x, z)
	var hs: PackedFloat32Array = _hcache[k]
	var n := int(CHUNK / GRID) + 1
	var fx := (x - k.x * CHUNK) / GRID
	var fz := (z - k.y * CHUNK) / GRID
	var i := clampi(int(fx), 0, n - 2)
	var j := clampi(int(fz), 0, n - 2)
	var tx := fx - i
	var tz := fz - j
	var w := n + 2
	var h00 := hs[(j + 1) * w + i + 1]
	var h10 := hs[(j + 1) * w + i + 2]
	var h01 := hs[(j + 2) * w + i + 1]
	var h11 := hs[(j + 2) * w + i + 2]
	# même triangulation que le maillage (diagonale de (i+1, j) à (i, j+1))
	if tx + tz <= 1.0:
		return h00 + (h10 - h00) * tx + (h01 - h00) * tz
	return h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)


## Pente rapide (grille du morceau).
func ground_slope(x: float, z: float) -> float:
	var dx := ground_y(x + GRID, z) - ground_y(x - GRID, z)
	var dz := ground_y(x, z + GRID) - ground_y(x, z - GRID)
	return Vector2(dx, dz).length() / (2.0 * GRID)


func is_water(x: float, z: float) -> bool:
	return height_at(x, z) < WATER_Y + 0.15


## Eau : un grand plan à WATER_Y qui suit le joueur (le relief décide où elle se voit).
func _build_water() -> void:
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	water.mesh = pm
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0, WATER_Y, 0)
	add_child(water)


const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz * 0.15;
	float n1 = noise(uv + vec2(TIME * 0.12, TIME * 0.05));
	float n2 = noise(uv * 2.3 - vec2(TIME * 0.08, TIME * 0.15));
	float w = n1 * 0.6 + n2 * 0.4;
	NORMAL_MAP = normalize(vec3(n1 - 0.5, n2 - 0.5, 1.6)) * 0.5 + 0.5;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 deep = vec3(0.03, 0.10, 0.16);
	vec3 shallow = vec3(0.10, 0.32, 0.36);
	ALBEDO = mix(deep, shallow, w) + vec3(0.35, 0.3, 0.5) * fres * 0.5;
	ALPHA = 0.78 + fres * 0.2;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
"""


# ------------------------------------------------------------------ chargement par morceaux

## Charge d'un coup tout ce qui entoure un point (début de partie : rien qui apparaît sous les yeux).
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
	var first: Node3D = null
	for t in targets:
		if is_instance_valid(t):
			first = t
			break
	if first and water:
		# l'eau suit le joueur (par pas de 64 m : le motif reste fixe dans le monde)
		water.position = Vector3(snappedf(first.global_position.x, 64.0), WATER_Y, snappedf(first.global_position.z, 64.0))
		var z2 := in_zone2(first.global_position.x)
		if z2 != _in_z2_water:   # zone 2 : le plan d'eau devient une nappe de lave
			_in_z2_water = z2
			if _water_mat == null:
				_water_mat = water.material_override
			water.material_override = Volcanic.lava_material() if z2 else _water_mat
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
				if d <= DETAIL_R and not _details.has(k) and _chunks.has(k) and d < best_det_d:
					best_det_d = d
					best_det = k
		if not built_chunk and best_d < INF:
			_chunks[best] = _build_chunk(best)
			built_chunk = true
		if not built_detail and best_det_d < INF:
			_details[best_det] = _build_details(best_det)
			built_detail = true
	for k in _chunks.keys():
		if _min_dist(k) > UNLOAD_R:
			_chunks[k].queue_free()
			_chunks.erase(k)
			_hcache.erase(k)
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
	if k.x * CHUNK >= Z2_X0 - 1.0:
		return (k.x + 1) * CHUNK <= Z2_X1 + 1.0 and k.y * CHUNK >= Z2_Z0 - 1.0 and (k.y + 1) * CHUNK <= Z2_Z1 + 1.0
	var half := size * 0.5
	return k.x * CHUNK >= -half and (k.x + 1) * CHUNK <= half and k.y * CHUNK >= -half and (k.y + 1) * CHUNK <= half


func _rng(k: Vector2i, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([k.x, k.y, salt])
	return r


## Vrai si un arbre peut pousser ici (clairière, sentiers, eau, pentes raides, lieux, densité variable).
func tree_ok(pos: Vector3, roll: float) -> bool:
	if Vector2(pos.x - clear_center.x, pos.z - clear_center.z).length() < CLEAR_R:
		return false
	var dens := 0.5 + 0.5 * sin(pos.x * 0.011 + 1.3) * cos(pos.z * 0.013 - 0.4) + 0.35 * sin(pos.x * 0.031 + pos.z * 0.027)
	if roll > clampf(dens, 0.08, 1.0):
		return false
	if on_path(pos, 0.0) or Pois.blocks(pos):
		return false
	return true


## Sentiers : quatre grands chemins sinueux qui traversent la forêt.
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
	_build_terrain(root, k)
	if in_zone2(root.position.x):
		_build_z2_chunk(root, k)
		return root
	var r := _rng(k, 1)
	var pine_x: Array = []
	var maple_x: Array = []
	for i in _pines.size():
		pine_x.append([])
	for i in _maples.size():
		maple_x.append([])
	var rock_x: Array = []
	for i in _rocks.size():
		rock_x.append([])
	# ambiances de zone (zone_mood.gd), au centre du morceau
	var cc := root.position + Vector3(CHUNK * 0.5, 0, CHUNK * 0.5)
	var wolf_w := ZoneMood.weight("wolf_den", cc.x, cc.z)
	var dense := 1.0 + ZoneMood.v("mood.wolf_den.trees", 2.0) * wolf_w   # Combe des loups : forêt plus dense
	# zone aux champignons : les arbres laissent la place aux champignons géants (poids calculé arbre par arbre)
	var shroom_zone := ZoneMood.signed_dist("mushroom_zone", cc.x, cc.z) > -(ZoneMood.v("mood.fade_out", 120.0) + CHUNK)
	var giants: Array = [[], []]       # transformations des champignons géants (2 couleurs)
	var shroom_cut := ZoneMood.v("mood.mushroom_zone.replace", 0.92)
	var shroom_share := ZoneMood.v("mood.mushroom_zone.giant_share", 0.35)
	var tries := int(TREE_TRIES * CHUNK * CHUNK * (1.0 if high else 0.6) * dense)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for i in tries:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var roll := r.randf()
		var sc := r.randf_range(0.85, 1.6)
		var rot := r.randf() * TAU
		var maple := r.randf() < 0.18 * (1.0 - wolf_w)    # Combe des loups : seulement des sapins sombres
		var variant := r.randi()
		var swap := r.randf()
		var wp := root.position + local
		if not tree_ok(wp, roll / dense):
			continue
		if shroom_zone:
			var mw := ZoneMood.weight("mushroom_zone", wp.x, wp.z)
			if swap < mw * shroom_cut:
				if swap < mw * shroom_cut * shroom_share and ground_slope(wp.x, wp.z) < 0.6 and ground_y(wp.x, wp.z) > WATER_Y + 0.6:
					var gs := r.randf_range(3.0, 11.0) * (0.7 + 0.3 * mw)
					var tilt := Basis(Vector3(1, 0, 0), r.randf_range(-0.08, 0.08)) * Basis(Vector3(0, 0, 1), r.randf_range(-0.08, 0.08))
					giants[variant % 2].append(Transform3D((tilt * Basis(Vector3.UP, rot)).scaled(Vector3.ONE * gs), Vector3(local.x, ground_y(wp.x, wp.z) - 0.2, local.z)))
				continue
		var h := ground_y(wp.x, wp.z)
		if h < WATER_Y + 0.4 or ground_slope(wp.x, wp.z) > 0.75:
			continue
		local.y = h - 0.15
		var t := Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc, sc)), local)
		if maple:
			maple_x[variant % _maples.size()].append(t)
		else:
			pine_x[variant % _pines.size()].append(t)
		var cs := CollisionShape3D.new()
		cs.shape = _trunk
		cs.position = local + Vector3(0, 3.0, 0)
		body.add_child(cs)
	# rochers : plus nombreux sur les pentes et en montagne
	for i in 14:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var wp := root.position + local
		var sl := ground_slope(wp.x, wp.z)
		var want := r.randf()
		var vi := r.randi() % _rocks.size()
		var sc := r.randf_range(0.6, 2.4)
		var rot := r.randf() * TAU
		if want > 0.12 + sl * 0.9 or Pois.blocks(wp) or on_path(wp, 1.0):
			continue
		if Vector2(wp.x - clear_center.x, wp.z - clear_center.z).length() < CLEAR_R + 6.0:
			continue
		local.y = ground_y(wp.x, wp.z) - 0.3 * sc
		rock_x[vi].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc, sc)), local))
		if sc > 1.2:
			var rs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = 0.9 * sc
			rs.shape = sp
			rs.position = local + Vector3(0, 0.5 * sc, 0)
			body.add_child(rs)
	for i in _pines.size():
		_multimesh(root, _pines[i], pine_x[i], null, 0.0)
	for i in _maples.size():
		_multimesh(root, _maples[i], maple_x[i], null, 0.0)
	for i in _rocks.size():
		_multimesh(root, _rocks[i], rock_x[i], null, 0.0)
	# quelques arbres morts
	if r.randf() < 0.45:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var wp := root.position + local
		if tree_ok(wp, 0.0) and ground_y(wp.x, wp.z) > WATER_Y + 0.4:
			var mi := MeshInstance3D.new()
			mi.mesh = _dead[r.randi() % _dead.size()]
			mi.position = local + Vector3(0, ground_y(wp.x, wp.z) - 0.1, 0)
			mi.rotation.y = r.randf() * TAU
			mi.scale = Vector3.ONE * r.randf_range(0.8, 1.4)
			root.add_child(mi)
	_mood_decor(root, k, body, giants)
	_spawn_creatures(root, k)
	_spawn_harvest(root, k)
	_spawn_chest(root, k)
	# lieux remarquables de ce morceau
	for poi in Pois.LIST:
		var pp: Vector3 = poi["pos"]
		if _cell(pp) == k:
			var node := Pois.build(poi, self)
			node.position = Vector3(pp.x, height_at(pp.x, pp.z), pp.z) - root.position
			root.add_child(node)
			# Ronceux qui rôdent autour du lieu (niveau selon la distance, comme les autres)
			var gr := _rng(k, 9)
			for i in int(poi.get("guards", 0)):
				var a := TAU * i / maxf(1.0, poi["guards"]) + gr.randf_range(-0.4, 0.4)
				var q := pp + Vector3(cos(a), 0, sin(a)) * float(poi["r"]) * gr.randf_range(1.05, 1.5)
				if ground_y(q.x, q.z) < WATER_Y + 0.5:
					continue
				var lv := CreatureLevel.roll("bramble", Vector2(q.x - clear_center.x, q.z - clear_center.z).length(), BrambleScript.WORLD_MAX, gr.randf())
				_add_creature(root, BrambleScript, q, {"level": lv})
	return root


## Créatures de la forêt :
##  - chats mousse : en petits groupes, surtout en plaine, en forêt basse et près de l'eau ;
##    de plus en plus rares quand on monte (presque aucun au-dessus de MOSS_ALT_MAX m) ;
##  - faon lunaire : peu commun, et nettement plus souvent au bord de l'eau.
func _spawn_creatures(root: Node3D, k: Vector2i) -> void:
	var r := _rng(k, 3)
	var center := Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)
	# près du départ : deux chats mousse garantis, au bord de la clairière
	if _cell(clear_center) == k:
		for i in 2:
			var a := 0.6 + i * 2.4
			_add_creature(root, MossScript, clear_center + Vector3(cos(a), 0, sin(a)) * 16.0)
	# berges du morceau (points juste au-dessus de l'eau)
	var shores: Array[Vector3] = []
	for i in 28:
		var q := Vector3(k.x * CHUNK + r.randf() * CHUNK, 0, k.y * CHUNK + r.randf() * CHUNK)
		var gy := ground_y(q.x, q.z)
		if gy > WATER_Y + 0.3 and gy < WATER_Y + 2.2:
			shores.append(q)
	# chats mousse : 2 groupes au plus, chacun de MOSS_PER_CHUNK chats, acceptés selon l'altitude
	var near_home := Vector2(center.x - clear_center.x, center.z - clear_center.z).length() < MOSS_HOME_R
	for g in (MOSS_HOME_GROUPS if near_home else 2):
		# abords de la stèle : 1er groupe sûr, puis 95 %, 85 %, 75 %... ; ailleurs : 2e groupe de temps en temps
		if g > 0 and r.randf() > ((1.05 - 0.1 * g) if near_home else MOSS_SECOND):
			break
		var group := center + Vector3(r.randf_range(-48, 48), 0, r.randf_range(-48, 48))
		if not shores.is_empty() and r.randf() < 0.5:
			group = shores[r.randi() % shores.size()]   # souvent près de l'eau
		var n := r.randi_range(maxi(MOSS_HOME_MIN, MOSS_PER_CHUNK.x) if near_home else MOSS_PER_CHUNK.x, MOSS_PER_CHUNK.y)
		for i in n:
			var p := group + Vector3(r.randf_range(-9, 9), 0, r.randf_range(-9, 9))
			var gy := ground_y(p.x, p.z)
			var keep := clampf(1.0 - (gy - MOSS_ALT_FULL) / (MOSS_ALT_MAX - MOSS_ALT_FULL), 0.03, 1.0)
			if gy > WATER_Y + 0.4 and r.randf() < keep and not Pois.blocks(p) and ground_slope(p.x, p.z) < 0.5:
				_add_creature(root, MossScript, p)
	# Ronceux : au cœur des forêts denses, loin de l'eau et de la stèle
	var c_dist := Vector2(center.x - clear_center.x, center.z - clear_center.z).length()
	var b_chance := BRAMBLE_CHANCE
	var in_reduced := false
	for rz in String(AD.V.get("bramble.reduced_zone", "")).split(","):
		if rz.strip_edges() != "" and Zones.contains(rz.strip_edges(), center.x, center.z):
			in_reduced = true
	if in_reduced:
		b_chance *= float(AD.V["bramble.reduced_mult"])   # zone aux champignons : moins de Ronceux
	if c_dist > BRAMBLE_SAFE_R and c_dist < BRAMBLE_MAX_DIST and r.randf() < b_chance:
		var n_b := r.randi_range(BRAMBLE_COUNT.x, BRAMBLE_COUNT.y)
		for i in n_b:
			var best := Vector3.ZERO
			var best_d := -1.0
			for tries in 10:
				var q := center + Vector3(r.randf_range(-56, 56), 0, r.randf_range(-56, 56))
				var gy := ground_y(q.x, q.z)
				if gy < WATER_Y + BRAMBLE_WATER or ground_slope(q.x, q.z) > 0.5 or Pois.blocks(q) or on_path(q, 4.0):
					continue
				var dens := 0.5 + 0.5 * sin(q.x * 0.011 + 1.3) * cos(q.z * 0.013 - 0.4) + 0.35 * sin(q.x * 0.031 + q.z * 0.027)
				if dens > best_d:
					best_d = dens
					best = q
			if best_d > BRAMBLE_DENSITY and Vector2(best.x - clear_center.x, best.z - clear_center.z).length() > BRAMBLE_SAFE_R:
				# niveau 1 à 5 selon la distance à la stèle (tirage reproductible : même morceau, même niveau)
				var dist := Vector2(best.x - clear_center.x, best.z - clear_center.z).length()
				var lv := CreatureLevel.roll("bramble", dist, BrambleScript.WORLD_MAX, r.randf())
				_add_creature(root, BrambleScript, best, {"level": lv})
	_spawn_zone_monsters(root, k, r)
	# faon lunaire
	if Vector2(center.x - clear_center.x, center.z - clear_center.z).length() > FAWN_MIN_DIST:
		var chance := FAWN_CHANCE_SHORE if not shores.is_empty() else FAWN_CHANCE
		if r.randf() < chance:
			var p: Vector3 = shores[r.randi() % shores.size()] if not shores.is_empty() \
				else center + Vector3(r.randf_range(-50, 50), 0, r.randf_range(-50, 50))
			if ground_y(p.x, p.z) > WATER_Y + 0.4:
				_add_creature(root, FawnScript, p)
	# lapins-lucioles (plaines, 1 à 2) et hibou-boule (seul) : classeur, onglet « Créatures pacifiques »
	var home_d := Vector2(center.x - clear_center.x, center.z - clear_center.z).length()
	for sp in ["bunny", "owl"]:
		if home_d < float(AD.V["%s.min_dist" % sp]) or r.randf() >= float(AD.V["%s.chance" % sp]):
			continue
		var gc := center + Vector3(r.randf_range(-48, 48), 0, r.randf_range(-48, 48))
		for i in (r.randi_range(1, 2) if sp == "bunny" else 1):
			var p := gc + Vector3(r.randf_range(-6, 6), 0, r.randf_range(-6, 6))
			var gy := ground_y(p.x, p.z)
			if gy > WATER_Y + 0.4 and gy < MOSS_ALT_MAX and ground_slope(p.x, p.z) < 0.5 and not Pois.blocks(p):
				_add_creature(root, CritterScript, p, {"species": sp})


## Monstres des zones (classeur, onglet Zones, tableau « Qui apparaît où » : AD.ZONE_SPAWNS) : pour chaque ligne
## dont la zone touche ce morceau, un groupe (chance) de min à max monstres, niveau = min + (max − min) ×
## avancement vers le sommet de la zone (zones.gd level_t), ± 1. Champignards en bande, loups-garous seuls,
## sangliers seuls ou à deux.
func _spawn_zone_monsters(root: Node3D, k: Vector2i, r: RandomNumberGenerator) -> void:
	var center := Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)
	for sp in AD.ZONE_SPAWNS:
		# chance au-delà de 100 % : partie entière = groupes sûrs, reste = chance d'un groupe de plus (1,8 → 1 ou 2)
		# surpopulation de la zone (overpop.gd) : × 0,5 à 0 %, × 3 à 100 % (classeur)
		var ch := float(sp["chance"]) * Overpop.mult(String(sp["zone"]))
		var groups := int(floor(ch)) + (1 if r.randf() < ch - floor(ch) else 0)
		for g in groups:
			_spawn_zone_group(root, center, sp, r)


func _spawn_zone_group(root: Node3D, center: Vector3, sp: Dictionary, r: RandomNumberGenerator) -> void:
	var zone: String = sp["zone"]
	var gc := Vector3.INF
	for tries in 12:
		var q := center + Vector3(r.randf_range(-58, 58), 0, r.randf_range(-58, 58))
		if not Zones.contains(zone, q.x, q.z):
			continue
		if ground_y(q.x, q.z) < WATER_Y + 1.0 or ground_slope(q.x, q.z) > 0.55 or Pois.blocks(q) or on_path(q, 3.0):
			continue
		gc = q
		break
	if gc == Vector3.INF:
		return
	var base_t := Zones.level_t(zone, gc.x, gc.z)
	var lv_min := int(sp["lv_min"])
	var lv_max := int(sp["lv_max"])
	var grp := {}
	var n := r.randi_range(int(sp["min"]), int(sp["max"]))
	for i in n:
		for tries in 6:
			var p := gc + Vector3(r.randf_range(-6, 6), 0, r.randf_range(-6, 6)) * (1.0 if i > 0 else 0.0)
			if ground_y(p.x, p.z) < WATER_Y + 0.6 or not Zones.contains(zone, p.x, p.z):
				continue
			var lv := clampi(int(round(lv_min + (lv_max - lv_min) * base_t)) + r.randi_range(-1, 1), lv_min, lv_max)
			if base_t >= 0.999:
				lv = lv_max
			match String(sp["monster"]):
				"champignard":
					_add_creature(root, ChampiScript, p, {"level": lv, "group": grp})
				"wolf", "boar":
					_add_creature(root, BeastScript, p, {"kind": sp["monster"], "level": lv, "group": grp})
				"sylvan", "imp", "wraith":   # bords de la zone 1 (haut niveau)
					_add_creature(root, EdgeScript, p, {"kind": sp["monster"], "level": lv, "group": grp})
			break


## Décors d'ambiance (zone_mood.gd) : arbres morts tordus et sombres du Bois tortueux, champignons géants
## lumineux de la zone aux champignons. Nombre × poids de l'ambiance au centre du morceau.
var _dark_wood: StandardMaterial3D
var _giant: Node3D
func _mood_decor(root: Node3D, k: Vector2i, body: StaticBody3D, giants: Array) -> void:
	var r := _rng(k, 53)
	var cc := root.position + Vector3(CHUNK * 0.5, 0, CHUNK * 0.5)
	_giant_mushrooms(root, body, giants)
	var tw := ZoneMood.weight("twisted_wood", cc.x, cc.z)
	var n := int(round(ZoneMood.v("mood.twisted_wood.dead", 6) * tw))
	if n > 0 and _dark_wood == null:
		_dark_wood = StandardMaterial3D.new()
		_dark_wood.albedo_color = Color(0.2, 0.17, 0.16)
		_dark_wood.roughness = 1.0
		_dark_wood.emission_enabled = true
		_dark_wood.emission = Color(0.15, 0.3, 0.12)
		_dark_wood.emission_energy_multiplier = 0.15
	for i in n:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var wp := root.position + local
		var sc := r.randf_range(0.9, 1.8)
		var rot := r.randf() * TAU
		if on_path(wp, 1.5) or Pois.blocks(wp) or ground_y(wp.x, wp.z) < WATER_Y + 0.4:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _dead[r.randi() % _dead.size()]
		mi.material_override = _dark_wood
		mi.position = local + Vector3(0, ground_y(wp.x, wp.z) - 0.1, 0)
		mi.rotation = Vector3(r.randf_range(-0.12, 0.12), rot, r.randf_range(-0.12, 0.12))   # penchés
		mi.scale = Vector3.ONE * sc
		mi.visibility_range_end = 260.0
		root.add_child(mi)


## Champignons géants (zone aux champignons, à la place des arbres) : MultiMesh par pièce (pied pâle,
## lamelles lumineuses, chapeau violet ou turquoise, points lumineux), collision du pied, une lueur pour
## les deux plus grands du morceau. Hauteur 1 avant mise à l'échelle.
static var _giant_parts := {}
func _giant_mushrooms(root: Node3D, body: StaticBody3D, giants: Array) -> void:
	if _giant_parts.is_empty():
		var stem := CylinderMesh.new()
		stem.top_radius = 0.07
		stem.bottom_radius = 0.12
		stem.height = 1.0
		stem.radial_segments = 10
		var cap := SphereMesh.new()
		cap.radius = 0.42
		cap.height = 0.42
		cap.is_hemisphere = true
		cap.radial_segments = 20
		var gills := CylinderMesh.new()
		gills.top_radius = 0.4
		gills.bottom_radius = 0.1
		gills.height = 0.06
		var dot := SphereMesh.new()
		dot.radius = 0.035
		dot.height = 0.05
		dot.radial_segments = 8
		dot.rings = 4
		var stem_m := StandardMaterial3D.new()
		stem_m.albedo_color = Color(0.86, 0.84, 0.78)
		stem_m.roughness = 0.8
		var mats := []
		for c in [[Color(0.38, 0.12, 0.6), Color(0.85, 0.4, 1.0)], [Color(0.06, 0.32, 0.45), Color(0.4, 1.0, 0.95)]]:
			var cm := StandardMaterial3D.new()
			cm.albedo_color = c[0]
			cm.emission_enabled = true
			cm.emission = c[0]
			cm.emission_energy_multiplier = 0.6
			var gm := StandardMaterial3D.new()
			gm.albedo_color = c[1]
			gm.emission_enabled = true
			gm.emission = c[1]
			gm.emission_energy_multiplier = 1.8
			var dm := StandardMaterial3D.new()
			dm.albedo_color = c[1]
			dm.emission_enabled = true
			dm.emission = c[1]
			dm.emission_energy_multiplier = 4.0
			mats.append([cm, gm, dm])
		var dots := []
		for i in 10:
			var a := TAU * i / 10.0 + float(i % 3) * 0.4
			var rd := 0.14 + 0.18 * float((i * 7) % 5) / 4.0
			var yy := sqrt(maxf(0.0, 0.42 * 0.42 - rd * rd)) * 0.7 + 0.99
			dots.append(Transform3D(Basis().scaled(Vector3.ONE * (1.0 + 0.6 * float(i % 2))), Vector3(cos(a) * rd, yy, sin(a) * rd)))
		_giant_parts = {"stem": stem, "cap": cap, "gills": gills, "dot": dot, "stem_m": stem_m, "mats": mats, "dots": dots,
			"t_stem": Transform3D(Basis(), Vector3(0, 0.5, 0)), "t_gills": Transform3D(Basis(), Vector3(0, 0.98, 0)),
			"t_cap": Transform3D(Basis().scaled(Vector3(1, 0.7, 1)), Vector3(0, 0.99, 0))}
	var P := _giant_parts
	var biggest: Array = []
	for ci in 2:
		var xs: Array = giants[ci]
		if xs.is_empty():
			continue
		var st: Array = []
		var gl: Array = []
		var cp: Array = []
		var dt: Array = []
		for t in xs:
			st.append(t * P["t_stem"])
			gl.append(t * P["t_gills"])
			cp.append(t * P["t_cap"])
			for d in P["dots"]:
				dt.append(t * d)
			var sc: float = (t as Transform3D).basis.get_scale().y
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = 0.11 * sc
			cy.height = sc
			cs.shape = cy
			cs.position = t.origin + Vector3(0, 0.5 * sc, 0)
			body.add_child(cs)
			biggest.append([sc, t.origin, (P["mats"][ci][1] as StandardMaterial3D).albedo_color])
		var m: Array = P["mats"][ci]
		for part in [[P["stem"], st, P["stem_m"], true], [P["gills"], gl, m[1], false], [P["cap"], cp, m[0], true], [P["dot"], dt, m[2], false]]:
			var mmi := _multimesh(root, part[0], part[1], part[2], 380.0)
			if mmi and part[3]:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# lueur sous le chapeau des deux plus grands (lumières coûteuses : pas plus)
	biggest.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(2, biggest.size()):
		var l := OmniLight3D.new()
		l.light_color = biggest[i][2]
		l.light_energy = 1.2
		l.omni_range = 1.4 * float(biggest[i][0])
		l.position = biggest[i][1] + Vector3(0, 0.75 * float(biggest[i][0]), 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 80.0
		l.distance_fade_length = 20.0
		root.add_child(l)


## Éléments récoltables (harvest_node.gd) : quelques-uns seulement, au dessin particulier.
##  - bouleau lunaire : en forêt, au sec ;  - rocher de braise : pentes et hauteurs ;
##  - buisson d'aurore : bords de l'eau et plaines.
func _spawn_harvest(root: Node3D, k: Vector2i) -> void:
	var r := _rng(k, 21)
	var center := Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)
	for hd in AD.HARVEST:
		var kind: String = hd["id"]
		if not HarvestScript.KINDS.has(kind) or r.randf() >= float(hd["chance"]):
			continue
		var n := 1 if kind != "flower" or r.randf() > 0.25 else 2
		for j in n:
			var best := Vector3.ZERO
			var bs := -INF
			for t in 12:
				var q := center + Vector3(r.randf_range(-58, 58), 0, r.randf_range(-58, 58))
				var gy := ground_y(q.x, q.z)
				var sl := ground_slope(q.x, q.z)
				if gy < WATER_Y + 0.5 or Pois.blocks(q) or on_path(q, 3.0) or sl > 0.75:
					continue
				if Vector2(q.x - clear_center.x, q.z - clear_center.z).length() < CLEAR_R + 6.0:
					continue
				if String(hd.get("zone", "")) != "" and not Zones.contains(hd["zone"], q.x, q.z):
					continue
				var sc := 0.0
				match kind:
					"bark":
						if gy < WATER_Y + 1.5 or sl > 0.45:
							continue
						sc = 0.5 + 0.5 * sin(q.x * 0.011 + 1.3) * cos(q.z * 0.013 - 0.4) + 0.35 * sin(q.x * 0.031 + q.z * 0.027)
					"ore":
						sc = sl * 2.0 + clampf(gy, 0.0, 40.0) * 0.03
					"flower":
						if sl > 0.35:
							continue
						sc = -absf(gy - (WATER_Y + 1.2)) * 0.3 - sl
					"resin":
						if gy < WATER_Y + 1.5 or sl > 0.5:
							continue
						sc = 0.5 + 0.5 * cos(q.x * 0.012 - 0.7) * sin(q.z * 0.01 + 2.1) + sl * 0.4
					"mushroom":
						if sl > 0.4:
							continue
						sc = -absf(gy - (WATER_Y + 2.0)) * 0.25 + 0.3 * sin(q.x * 0.05) * cos(q.z * 0.05)
					"berry":
						if sl > 0.3:
							continue
						sc = -sl * 2.0 - absf(gy - (WATER_Y + 5.0)) * 0.05
					"quartz":
						sc = clampf(gy, 0.0, 60.0) * 0.06 + sl
					"truffle", "moongrass":
						if sl > 0.4:
							continue
						sc = -sl * 2.0 + 0.3 * sin(q.x * 0.04 + 1.0) * cos(q.z * 0.04)
					"knotwood":
						if gy < WATER_Y + 1.5 or sl > 0.5:
							continue
						sc = -sl + 0.4 * cos(q.x * 0.02) * sin(q.z * 0.023 + 0.6)
				if sc > bs:
					bs = sc
					best = q
			if bs > -INF:
				_add_creature(root, HarvestScript, best, {"kind": kind})


## Coffres (world_chest.gd) : rares (chest.chance par morceau), au sec, hors chemins et clairière de la stèle.
func _spawn_chest(root: Node3D, k: Vector2i) -> void:
	var r := _rng(k, 37)
	if r.randf() >= float(AD.V["chest.chance"]):
		return
	var rarity := ChestScript.pick_rarity(r.randf())
	var center := Vector3((k.x + 0.5) * CHUNK, 0, (k.y + 0.5) * CHUNK)
	for t in 16:
		var q := center + Vector3(r.randf_range(-56, 56), 0, r.randf_range(-56, 56))
		var gy := ground_y(q.x, q.z)
		if gy < WATER_Y + 0.8 or Pois.blocks(q) or on_path(q, 3.0) or ground_slope(q.x, q.z) > 0.4:
			continue
		if Vector2(q.x - clear_center.x, q.z - clear_center.z).length() < CLEAR_R + 10.0:
			continue
		_add_creature(root, ChestScript, q, {"rarity": rarity})
		return


# ------------------------------------------------------------------ zone 2 (volcanique)

var _z2_rocks: Array = []
var _z2_tree: Mesh


## Décor d'un morceau de la zone 2 : rochers de basalte, arbres calcinés, braises du cratère, monstres.
func _build_z2_chunk(root: Node3D, k: Vector2i) -> void:
	if _z2_rocks.is_empty():
		_z2_rocks = [Volcanic.mesh("meshy_rock")]
		_z2_tree = Volcanic.mesh("meshy_tree")
	var r := _rng(k, 71)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var rock_x: Array = []
	var tree_x: Array = []
	for i in 22:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var wp := root.position + local
		var sc := r.randf_range(0.8, 4.5)
		var rot := r.randf() * TAU
		var gy := ground_y(wp.x, wp.z)
		if gy < WATER_Y + 0.3 or Vector2(wp.x - Z2_ORB.x, wp.z - Z2_ORB.z).length() < 26.0:
			continue
		local.y = gy - 0.25 * sc
		rock_x.append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(sc, sc * r.randf_range(0.8, 1.6), sc)), local))
		if sc > 1.8:
			var rs := CollisionShape3D.new()
			var sp := SphereShape3D.new()
			sp.radius = 0.45 * sc
			rs.shape = sp
			rs.position = local + Vector3(0, 0.4 * sc, 0)
			body.add_child(rs)
	for i in 10:
		var local := Vector3(r.randf() * CHUNK, 0, r.randf() * CHUNK)
		var wp := root.position + local
		var gy := ground_y(wp.x, wp.z)
		if gy < WATER_Y + 0.6 or ground_slope(wp.x, wp.z) > 0.6 or Vector2(wp.x - Z2_ORB.x, wp.z - Z2_ORB.z).length() < 30.0:
			continue
		var sc := r.randf_range(6.0, 11.0)
		local.y = gy - 0.2
		tree_x.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc, sc)), local))
		var cs := CollisionShape3D.new()
		cs.shape = _trunk
		cs.position = local + Vector3(0, 3.0, 0)
		body.add_child(cs)
	for mmi in [_multimesh(root, _z2_rocks[0], rock_x, null, 0.0), _multimesh(root, _z2_tree, tree_x, null, 0.0)]:
		if mmi:
			(mmi as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# cratère : lac de lave et lueur
	var cc := Vector3(Z2_VOLCANO.x, 0, Z2_VOLCANO.y)
	if cc.x >= root.position.x and cc.x < root.position.x + CHUNK and cc.z >= root.position.z and cc.z < root.position.z + CHUNK:
		var lake := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 30.0
		cy.bottom_radius = 30.0
		cy.height = 0.4
		lake.mesh = cy
		lake.material_override = Volcanic.lava_material()
		lake.position = cc - root.position + Vector3(0, height_at(cc.x, cc.z) + 2.5, 0)
		root.add_child(lake)
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.42, 0.1)
		gl.light_energy = 8.0
		gl.omni_range = 70.0
		gl.position = lake.position + Vector3(0, 10, 0)
		root.add_child(gl)
	_spawn_z2_monsters(root, k, r)


## Niveau d'un monstre de la zone 2 : monte avec la distance à la sphère de la zone 2.
func z2_level(p: Vector3, r: RandomNumberGenerator) -> int:
	var t := clampf(Vector2(p.x - Z2_ORB.x, p.z - Z2_ORB.z).length() / float(AD.V["z2.lv_dist"]), 0.0, 1.0)
	var lv := int(round(lerpf(float(AD.V["z2.lv_min"]), float(AD.V["z2.lv_max"]), t))) + r.randi_range(-1, 1)
	return clampi(lv, 1, 40)


func _spawn_z2_monsters(root: Node3D, k: Vector2i, r: RandomNumberGenerator) -> void:
	var kinds := ["lavaslime", "limule", "charred", "magmadrake"]
	for g in int(AD.V["z2.groups"]):
		if r.randf() >= float(AD.V["z2.spawn_chance"]) * (1.0 if g == 0 else 0.5):
			continue
		var tot := 0.0
		for kd in kinds:
			tot += float(AD.V["z2.w." + kd])
		var x := r.randf() * tot
		var kind: String = kinds[kinds.size() - 1]
		for kd in kinds:
			x -= float(AD.V["z2.w." + kd])
			if x <= 0.0:
				kind = kd
				break
		var n := 1
		if kind == "lavaslime":
			n = r.randi_range(1, int(AD.V["z2.slime_group"]))
		elif kind == "limule":
			n = r.randi_range(1, 2)
		var c := root.position + Vector3(r.randf_range(16, CHUNK - 16), 0, r.randf_range(16, CHUNK - 16))
		if ground_y(c.x, c.z) < WATER_Y + 0.6 or ground_slope(c.x, c.z) > 0.6:
			continue
		if Vector2(c.x - Z2_ORB.x, c.z - Z2_ORB.z).length() < float(AD.V["z2.safe_r"]):
			continue
		var grp := {}
		var lv := z2_level(c, r)
		for i in n:
			var q := c + Vector3(r.randf_range(-5, 5), 0, r.randf_range(-5, 5))
			if ground_y(q.x, q.z) < WATER_Y + 0.4:
				q = c
			_add_creature(root, Z2Script, q, {"kind": kind, "level": lv, "group": grp})


func _add_creature(root: Node3D, script: GDScript, p: Vector3, props := {}) -> Node3D:
	var c: Node3D = script.new()
	c.stream = self
	c.home = Vector3(p.x, 0, p.z)
	for k in props:
		c.set(k, props[k])
	root.add_child(c)
	c.global_position = Vector3(p.x, ground_y(p.x, p.z), p.z)
	return c


## Maillage du sol (pas de GRID m) et sa forme de collision (même grille).
func _build_terrain(root: Node3D, k: Vector2i) -> void:
	var n := int(CHUNK / GRID) + 1
	var heights := PackedFloat32Array()
	heights.resize((n + 2) * (n + 2))   # bordure d'un point pour les normales
	for j in n + 2:
		for i in n + 2:
			heights[j * (n + 2) + i] = height_at(root.position.x + (i - 1) * GRID, root.position.z + (j - 1) * GRID)
	_hcache[k] = heights
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(n * n)
	norms.resize(n * n)
	var col := PackedFloat32Array()
	col.resize(n * n)
	for j in n:
		for i in n:
			var h := heights[(j + 1) * (n + 2) + i + 1]
			verts[j * n + i] = Vector3(i * GRID, h, j * GRID)
			var hl := heights[(j + 1) * (n + 2) + i]
			var hr := heights[(j + 1) * (n + 2) + i + 2]
			var hd := heights[j * (n + 2) + i + 1]
			var hu := heights[(j + 2) * (n + 2) + i + 1]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * GRID, hd - hu).normalized()
			col[j * n + i] = h / GRID
	var idx := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	# collision : carte de hauteurs (1 point par GRID m, mise à l'échelle uniforme GRID)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("terrain")   # le joueur peut l'escalader un peu (player.gd, move.climb_*)
	root.add_child(body)
	var hm := HeightMapShape3D.new()
	hm.map_width = n
	hm.map_depth = n
	hm.map_data = col
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * GRID
	cs.position = Vector3(CHUNK * 0.5, 0, CHUNK * 0.5)
	body.add_child(cs)


## Herbe haute, plantes rouges, buissons et fleurs : par carrés de DETAIL_TILE m, visibles de près.
func _build_details(k: Vector2i) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(k.x * CHUNK, 0, k.y * CHUNK)
	add_child(root)
	if in_zone2(root.position.x):
		return root   # zone 2 : ni herbe ni fleurs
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
	var base := tile.global_position
	for i in count:
		var local := Vector3(r.randf_range(-h, h), 0, r.randf_range(-h, h))
		if clustered:
			local = centers[i % 3] + Vector3(r.randfn(0.0, 1.6), 0, r.randfn(0.0, 1.6))
		var s := r.randf_range(smin, smax)
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.8, 1.2), s))
		var wp := base + local
		if Vector2(wp.x - clear_center.x, wp.z - clear_center.z).length() < 5.0:
			continue
		if clustered and (on_path(wp, 0.5) or Pois.blocks(wp)):
			continue
		if not clustered and Pois.bare(wp):
			continue
		var gy := ground_y(wp.x, wp.z)
		if gy < WATER_Y + 0.1:
			continue
		xs.append(Transform3D(b, local + Vector3(0, gy + y_off * s, 0)))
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

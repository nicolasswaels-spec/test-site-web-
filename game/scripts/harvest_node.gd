extends Node3D
## Élément récoltable de la forêt (aventure) : quelques arbres, rochers et buissons au dessin bien
## particulier, posés par world_stream.gd (pas tous : réglages dans le classeur, onglet
## « Créations & ressources »).
##  - bouleau lunaire  -> écorce lunaire   (écorce argentée qui pèle, sève turquoise)
##  - rocher de braise -> minerai de braise (veines orange luisantes)
##  - buisson d'aurore -> fleur d'aurore    (grosses fleurs roses et dorées)
##  - pin à résine     -> résine d'ambre    (pin de la forêt + coulures d'ambre luisantes)
##  - champignons      -> champignon luminescent (cercle de champignons bleu nuit piquetés de lumière)
##  - buisson à baies  -> baies de crépuscule (buisson de la forêt + grappes violettes)
##  - rocher de quartz -> quartz lunaire    (rocher de la forêt + prismes laiteux bleutés)
##  - terrier à truffes -> truffe noire     (souille des sangliers : butte de terre + truffes)
##  - herbe de lune    -> herbe de lune     (antre du loup : touffe de brins argentés)
##  - souche tordue    -> bois noueux       (bois tordu : souche vrillée + nœuds violets luisants)
## Les quatre derniers sont construits en code (modèles de nature.gd + formes simples). Ce qui se cueille
## (ambre, chapeaux, baies, prismes) disparaît une fois récolté.
## Taux d'obtention (AD.HARVEST, « drop ») × CHANCE ; au-delà de 100 % : sûr + chance d'un de plus.
## Tant qu'il est récoltable : petites lueurs qui montent et une lumière douce. On s'approche,
## la touche d'action s'affiche (E / X) ; récolté, il s'éteint (et le buisson se referme) jusqu'à
## ce que le délai de repousse soit écoulé (main.harvested : clé de l'élément -> heure de repousse,
## en temps réel, enregistrée par save_game.gd).

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const Nature = preload("res://scripts/nature.gd")
const Prog = preload("res://scripts/progression.gd")
const Jobs = preload("res://scripts/jobs.gd")
const KINDS := {
	"bark": {"model": "res://assets/props/moon_birch.glb", "res": "bark", "reach": 3.2, "light": Color(0.4, 1.0, 0.9),
		"verb": "PRÉLEVER DE L'ÉCORCE", "rot": true},
	"ore": {"model": "res://assets/props/ember_rock.glb", "res": "ore", "reach": 2.9, "light": Color(1.0, 0.55, 0.2),
		"verb": "EXTRAIRE DU MINERAI", "rot": true},
	"flower": {"model": "res://assets/props/dawn_bush.glb", "res": "flower", "reach": 2.4, "light": Color(1.0, 0.6, 0.75),
		"verb": "CUEILLIR DES FLEURS", "rot": true},
	"resin": {"model": "", "res": "resin", "reach": 3.0, "light": Color(1.0, 0.7, 0.25), "verb": "RÉCOLTER LA RÉSINE"},
	"mushroom": {"model": "", "res": "mushroom", "reach": 2.4, "light": Color(0.35, 0.6, 1.0), "verb": "CUEILLIR DES CHAMPIGNONS"},
	"berry": {"model": "", "res": "berry", "reach": 2.6, "light": Color(0.75, 0.4, 1.0), "verb": "CUEILLIR DES BAIES"},
	"quartz": {"model": "", "res": "quartz", "reach": 2.9, "light": Color(0.6, 0.8, 1.0), "verb": "EXTRAIRE DU QUARTZ"},
	# ressources propres à une zone (colonne « Zone » du classeur)
	"truffle": {"model": "", "res": "truffle", "reach": 2.4, "light": Color(1.0, 0.8, 0.45), "verb": "DÉTERRER DES TRUFFES"},
	"moongrass": {"model": "", "res": "moongrass", "reach": 2.4, "light": Color(0.7, 0.85, 1.0), "verb": "CUEILLIR L'HERBE DE LUNE"},
	"knotwood": {"model": "", "res": "knotwood", "reach": 3.0, "light": Color(0.75, 0.4, 1.0), "verb": "TAILLER DU BOIS NOUEUX"},
}


## Réglages du classeur (AD.HARVEST) pour un élément.
static func hdef(k: String) -> Dictionary:
	for h in AD.HARVEST:
		if h["id"] == k:
			return h
	return {}

var stream
var kind := "bark"
var home := Vector3.ZERO
var key := ""             # identifiant stable (même endroit à chaque génération)
var model: Node3D
var meshes: Array[MeshInstance3D] = []
var spent_mats := {}      # maillage -> matériau « éteint »
var sparkle: CPUParticles3D
var glow: OmniLight3D
var ready_now := true
var pick_nodes: Array[Node3D] = []   # ce qui se cueille (caché une fois récolté)


func _ready() -> void:
	var d: Dictionary = KINDS[kind]
	key = "%s:%d:%d" % [kind, int(round(home.x)), int(round(home.z))]
	add_to_group("harvest")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	if d["model"] == "":
		model = _build_model(kind, rng)
		model.rotation.y = rng.randf() * TAU
		add_child(model)
	elif ResourceLoader.exists(d["model"]):
		model = (load(d["model"]) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, d["model"])
		model.rotation.y = rng.randf() * TAU
		model.scale = Vector3.ONE * rng.randf_range(0.9, 1.12)
		add_child(model)
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			meshes.append(mi)
			(mi as MeshInstance3D).visibility_range_end = 220.0
	# collisions (arbre : tronc ; rocher : sa forme ; buisson : on le traverse)
	if kind in ["bark", "ore", "resin", "quartz", "knotwood"]:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		var cs := CollisionShape3D.new()
		if kind in ["bark", "resin", "knotwood"]:
			var cap := CylinderShape3D.new()
			cap.radius = 0.6
			cap.height = 6.0
			cs.shape = cap
			cs.position.y = 3.0
		else:
			var bx := BoxShape3D.new()
			bx.size = Vector3(1.8, 1.4, 1.8) * (model.scale.x if model else 1.0)
			cs.shape = bx
			cs.position.y = 0.6
		body.add_child(cs)
	# lueurs « récoltable »
	glow = OmniLight3D.new()
	glow.light_color = d["light"]
	glow.light_energy = 1.1
	glow.omni_range = 4.5
	glow.position.y = 1.2
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 50.0
	glow.distance_fade_length = 20.0
	add_child(glow)
	sparkle = CPUParticles3D.new()
	sparkle.amount = 14
	sparkle.lifetime = 2.2
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 0.9 if kind != "bark" else 1.4
	sparkle.direction = Vector3.UP
	sparkle.spread = 25.0
	sparkle.gravity = Vector3(0, 0.25, 0)
	sparkle.initial_velocity_min = 0.1
	sparkle.initial_velocity_max = 0.35
	sparkle.scale_amount_min = 0.6
	sparkle.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = (d["light"] as Color).lightened(0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	sparkle.mesh = q
	sparkle.position.y = 1.0 if kind != "bark" else 2.0
	sparkle.visibility_range_end = 60.0
	add_child(sparkle)
	_set_ready(is_ready(), true)


func _main():
	return stream.get_parent() if stream else null


## Récoltable maintenant ? (délai de repousse écoulé)
func is_ready() -> bool:
	var main = _main()
	if main == null or main.get("harvested") == null:
		return true
	return Time.get_unix_time_from_system() >= float(main.harvested.get(key, 0.0))


func reach() -> float:
	return KINDS[kind]["reach"]


func verb() -> String:
	var res: String = hdef(kind).get("item", KINDS[kind]["res"])
	if not Jobs.can_harvest(res):   # métier de RÉCOLTE pas assez haut
		return "%s (RÉCOLTE NIV. %d)" % [KINDS[kind]["verb"], Jobs.harvest_unlock(res)]
	return KINDS[kind]["verb"]


var _check_t := 0.0

func _process(delta: float) -> void:
	# repousse (vérifiée de temps en temps)
	if ready_now:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.5
		if is_ready():
			_set_ready(true)


## Récolte : ressource ajoutée au joueur, l'élément s'éteint jusqu'à la repousse.
func harvest(by: Node3D) -> void:
	if not ready_now:
		return
	var h := hdef(kind)
	var res: String = h.get("item", KINDS[kind]["res"])
	if not Jobs.can_harvest(res):   # métier de RÉCOLTE : ressource pas encore débloquée
		if by.get("hud") and by.hud:
			by.hud.flash_message("Métier RÉCOLTE niveau %d requis (tu es niveau %d)" % [Jobs.harvest_unlock(res), Jobs.level("harvest")])
		return
	# taux du classeur + bonus du métier de RÉCOLTE, × CHANCE
	var n := Prog.roll_drops(Prog.drop_rate(float(h.get("drop", 1.0)) + Jobs.harvest_bonus(res)))
	var got: int = by.add_resource(res, n) if n > 0 and by.has_method("add_resource") else 0
	# ressource rare (« ascendante ») : chance de base × (1 + bonus du métier) × CHANCE
	var rare_id := Jobs.harvest_rare(res)
	var kr := Jobs.roll_harvest_rare(res) if by.has_method("add_resource") else 0
	var got_r: int = by.add_resource(rare_id, kr) if kr > 0 else 0
	var main = _main()
	if main:
		main.harvested[key] = Time.get_unix_time_from_system() + float(h.get("regrow", 600.0))
	_set_ready(false)
	if by.has_method("add_resource"):
		Jobs.on_harvest(res, n, kr, by.get("hud"))   # XP selon les quantités tirées (même sac plein)
	if by.get("hud") and by.hud:
		if got_r > 0:
			by.hud.loot_toast(rare_id, got_r, "RÉCOLTE · RARE")
		if got > 0:
			by.hud.loot_toast(res, got, "RÉCOLTE")
			load("res://scripts/equipment.gd").on_event("harvest", by.hud)   # panoplie du Faon lunaire
		elif n > 0:
			by.hud.flash_message("Sac plein")
		else:
			by.hud.flash_message("Rien cette fois...")
	var soft := kind in ["flower", "mushroom", "berry", "truffle", "moongrass"]
	Sfx.play_3d("equip" if soft else "hit", global_position, -4.0, 1.5 if soft else 0.9)
	# petit nuage de particules
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 22
	burst.lifetime = 0.9
	burst.explosiveness = 1.0
	burst.spread = 80.0
	burst.direction = Vector3.UP
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 3.0
	burst.gravity = Vector3(0, -4.0, 0)
	burst.mesh = sparkle.mesh
	burst.position = Vector3(0, 1.4, 0) if kind in ["bark", "resin", "knotwood"] else Vector3(0, 0.8, 0)
	add_child(burst)
	get_tree().create_timer(1.5).timeout.connect(burst.queue_free)


func _set_ready(r: bool, first := false) -> void:
	ready_now = r
	glow.visible = r
	sparkle.emitting = r
	for pn in pick_nodes:
		pn.visible = r
	for mi in meshes:
		if r:
			mi.material_override = null
		else:
			if not spent_mats.has(mi):
				var src := mi.get_active_material(0)
				var dm: Material = src.duplicate() if src else StandardMaterial3D.new()
				if dm is StandardMaterial3D:
					var sm := dm as StandardMaterial3D
					sm.emission_enabled = false
					sm.albedo_color = sm.albedo_color * Color(0.55, 0.55, 0.6)
				spent_mats[mi] = dm
			mi.material_override = spent_mats[mi]
	if model and kind == "flower":
		# buisson cueilli : il se referme un peu
		var k := 1.0 if r else 0.78
		if first:
			model.scale.y = model.scale.x * k
		else:
			create_tween().tween_property(model, "scale:y", model.scale.x * k, 0.4)


# ------------------------------------------------------------------ modèles construits en code

static func _emissive(c: Color, e: float, rough := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	mi.visibility_range_end = 220.0
	parent.add_child(mi)
	return mi


func _build_model(k: String, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var pick := Node3D.new()      # partie cueillie
	match k:
		"resin":
			var pines := Nature.pines()
			var tree := MeshInstance3D.new()
			tree.mesh = pines[rng.randi() % pines.size()]
			tree.visibility_range_end = 400.0
			root.add_child(tree)
			var amber := _emissive(Color(1.0, 0.62, 0.15), 1.6, 0.15)
			amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			amber.albedo_color.a = 0.85
			var drop := SphereMesh.new()
			drop.radius = 0.13
			drop.height = 0.42
			for i in 9:
				var a := TAU * i / 9.0 + rng.randf_range(-0.3, 0.3)
				var y := rng.randf_range(0.8, 2.2)
				_mesh(pick, drop, amber, Vector3(cos(a) * 0.36, y, sin(a) * 0.36), Vector3(0, 0, 0), Vector3.ONE * rng.randf_range(0.9, 1.5))
		"mushroom":
			var stem_m := StandardMaterial3D.new()
			stem_m.albedo_color = Color(0.85, 0.85, 0.78)
			stem_m.roughness = 0.8
			var cap_m := _emissive(Color(0.06, 0.1, 0.32), 0.5, 0.5)
			var dot_m := _emissive(Color(0.55, 0.95, 1.0), 5.0)
			var stem := CylinderMesh.new()
			stem.top_radius = 0.05
			stem.bottom_radius = 0.07
			stem.height = 1.0
			var cap := SphereMesh.new()
			cap.radius = 0.22
			cap.height = 0.22
			cap.is_hemisphere = true
			var dot := SphereMesh.new()
			dot.radius = 0.035
			dot.height = 0.05
			var n := rng.randi_range(6, 9)
			for i in n:
				var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
				var rr := rng.randf_range(0.5, 0.9) if i > 1 else rng.randf_range(0.0, 0.25)
				var h := rng.randf_range(0.18, 0.42) * (1.4 if i < 2 else 1.0)
				var base := Vector3(cos(a) * rr, 0, sin(a) * rr)
				_mesh(root, stem, stem_m, base + Vector3(0, h * 0.5, 0), Vector3.ZERO, Vector3(1, h, 1))
				var cs := rng.randf_range(0.7, 1.2) * (1.4 if i < 2 else 1.0)
				var capn := Node3D.new()
				capn.position = base + Vector3(0, h, 0)
				pick.add_child(capn)
				_mesh(capn, cap, cap_m, Vector3.ZERO, Vector3.ZERO, Vector3(cs, cs * 0.75, cs))
				for j in 6:
					var b := rng.randf() * TAU
					var rd := rng.randf_range(0.05, 0.16)
					var yy := sqrt(maxf(0.0, 0.22 * 0.22 - rd * rd)) * 0.75 + 0.005
					_mesh(capn, dot, dot_m, Vector3(cos(b) * rd * cs, yy * cs, sin(b) * rd * cs))
		"berry":
			var bush := MeshInstance3D.new()
			bush.mesh = Nature.bush(false)
			bush.visibility_range_end = 220.0
			root.add_child(bush)
			var bb := bush.mesh.get_aabb()
			var berry_m := _emissive(Color(0.45, 0.15, 0.7), 0.9, 0.3)
			var br := maxf(bb.size.x, bb.size.z) * 0.028
			var berry := SphereMesh.new()
			berry.radius = br
			berry.height = br * 2.0
			for g in 9:
				var a := rng.randf() * TAU
				var el := rng.randf_range(0.15, 1.1)
				var c := bb.get_center() + Vector3(cos(a) * cos(el) * bb.size.x * 0.45, sin(el) * bb.size.y * 0.42, sin(a) * cos(el) * bb.size.z * 0.45)
				for i in 5:
					_mesh(pick, berry, berry_m, c + Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(-1.6, 0.8), rng.randf_range(-1.4, 1.4)) * br)
		"quartz":
			var rock := MeshInstance3D.new()
			rock.mesh = Nature.rock(rng.randi_range(1, 5))
			rock.visibility_range_end = 300.0
			var rb := rock.mesh.get_aabb()
			var ks := 1.7 / maxf(maxf(rb.size.x, rb.size.z), rb.size.y * 0.8)
			rock.scale = Vector3.ONE * ks
			root.add_child(rock)
			var top := rb.end.y * ks
			var q_m := _emissive(Color(0.6, 0.78, 1.0), 2.2, 0.1)
			q_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			q_m.albedo_color.a = 0.8
			var prism := CylinderMesh.new()
			prism.radial_segments = 6
			prism.top_radius = 0.03
			prism.bottom_radius = 0.16
			prism.height = 1.0
			for i in rng.randi_range(6, 9):
				var a := rng.randf() * TAU
				var rr := rng.randf_range(0.0, 0.5)
				var tilt := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
				var sc := rng.randf_range(0.6, 1.4)
				_mesh(pick, prism, q_m, Vector3(cos(a) * rr, top * 0.85 + 0.25 * sc, sin(a) * rr), tilt, Vector3.ONE * sc)
		"truffle":
			var earth := StandardMaterial3D.new()
			earth.albedo_color = Color(0.3, 0.2, 0.13)
			earth.roughness = 1.0
			var mound := SphereMesh.new()
			mound.radius = 0.8
			mound.height = 0.8
			mound.is_hemisphere = true
			_mesh(root, mound, earth, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.85))
			var clod := SphereMesh.new()
			clod.radius = 0.16
			clod.height = 0.22
			for i in 7:
				var a := rng.randf() * TAU
				_mesh(root, clod, earth, Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 1.15), Vector3.ZERO, Vector3.ONE * rng.randf_range(0.6, 1.3))
			var tr_m := StandardMaterial3D.new()
			tr_m.albedo_color = Color(0.09, 0.07, 0.07)
			tr_m.roughness = 0.95
			var spot := _emissive(Color(1.0, 0.78, 0.35), 2.5)
			var tru := SphereMesh.new()
			tru.radius = 0.15
			tru.height = 0.26
			var spk := SphereMesh.new()
			spk.radius = 0.02
			spk.height = 0.03
			for i in rng.randi_range(4, 6):
				var a := TAU * i / 5.0 + rng.randf_range(-0.4, 0.4)
				var rr := rng.randf_range(0.15, 0.6)
				var pos := Vector3(cos(a) * rr, sqrt(maxf(0.0, 0.64 - rr * rr)) * 0.8 + 0.06, sin(a) * rr * 0.85)
				var sc := rng.randf_range(1.0, 1.5)
				var tn := Node3D.new()
				tn.position = pos
				pick.add_child(tn)
				_mesh(tn, tru, tr_m, Vector3.ZERO, Vector3(rng.randf(), rng.randf(), 0), Vector3(1.0, 0.85, 0.95) * sc)
				for j in 3:
					var b := rng.randf() * TAU
					_mesh(tn, spk, spot, Vector3(cos(b) * 0.12, rng.randf_range(0.0, 0.1), sin(b) * 0.12) * sc)
		"moongrass":
			var base_m := StandardMaterial3D.new()
			base_m.albedo_color = Color(0.14, 0.2, 0.16)
			base_m.roughness = 0.9
			var tuft := SphereMesh.new()
			tuft.radius = 0.45
			tuft.height = 0.16
			tuft.is_hemisphere = true
			_mesh(root, tuft, base_m, Vector3.ZERO)
			var blade_m := _emissive(Color(0.55, 0.66, 0.8), 0.35, 0.35)
			var tip_m := _emissive(Color(0.45, 0.75, 1.0), 2.5)
			var blade := CylinderMesh.new()
			blade.top_radius = 0.004
			blade.bottom_radius = 0.035
			blade.height = 1.0
			blade.radial_segments = 4
			var tip := SphereMesh.new()
			tip.radius = 0.035
			tip.height = 0.07
			for i in 34:
				var a := rng.randf() * TAU
				var rr := rng.randf_range(0.0, 0.42)
				var h := rng.randf_range(0.6, 1.25) * (1.0 - rr * 0.6)
				var lean := Vector3(sin(a) * rng.randf_range(0.15, 0.55), 0, -cos(a) * rng.randf_range(0.15, 0.55))
				var bn := Node3D.new()
				bn.position = Vector3(cos(a) * rr, 0.05, sin(a) * rr)
				bn.rotation = Vector3(lean.z, 0, lean.x)
				pick.add_child(bn)
				_mesh(bn, blade, blade_m, Vector3(0, h * 0.5, 0), Vector3.ZERO, Vector3(1, h, 1))
				if i % 3 == 0:
					_mesh(bn, tip, tip_m, Vector3(0, h, 0))
		"knotwood":
			# souche tordue : tronçons empilés qui vrillent, racines, deux moignons de branches
			var bark_m := StandardMaterial3D.new()
			bark_m.albedo_color = Color(0.3, 0.21, 0.26)
			bark_m.roughness = 0.95
			var knot_m := _emissive(Color(0.62, 0.25, 0.95), 2.2, 0.3)
			var seg := CylinderMesh.new()
			seg.radial_segments = 9
			seg.height = 1.0
			var knot := SphereMesh.new()
			knot.radius = 0.13
			knot.height = 0.22
			var y := 0.0
			var off := Vector3.ZERO
			var tw := rng.randf() * TAU
			var rads := [0.62, 0.52, 0.45, 0.4, 0.34]
			for i in rads.size():
				var hh := rng.randf_range(0.45, 0.6)
				var rb: float = rads[i]
				var rt: float = rads[i + 1] if i + 1 < rads.size() else rb * 0.7
				var cm := seg.duplicate() as CylinderMesh
				cm.bottom_radius = rb
				cm.top_radius = rt
				cm.height = hh
				var lean := Vector3(cos(tw), 0, sin(tw)) * 0.12
				_mesh(root, cm, bark_m, off + Vector3(0, y + hh * 0.5, 0), Vector3(lean.z, tw, -lean.x))
				# nœud luisant à la surface du tronçon
				var a := tw + PI * 0.6 * i
				var kr := (rb + rt) * 0.5
				_mesh(pick, knot, knot_m, off + Vector3(cos(a) * kr * 0.92, y + hh * 0.5, sin(a) * kr * 0.92), Vector3.ZERO, Vector3(1.2, 1.0, 1.2) * rng.randf_range(0.9, 1.4))
				off += Vector3(cos(tw), 0, sin(tw)) * 0.08
				y += hh * 0.92
				tw += rng.randf_range(0.5, 0.9)
			var root_m := seg.duplicate() as CylinderMesh
			root_m.top_radius = 0.18
			root_m.bottom_radius = 0.05
			root_m.height = 1.1
			for i in 4:
				var a := TAU * i / 4.0 + rng.randf_range(-0.4, 0.4)
				_mesh(root, root_m, bark_m, Vector3(cos(a) * 0.7, 0.12, sin(a) * 0.7), Vector3(sin(a) * 1.25, 0, -cos(a) * 1.25))
			var br := seg.duplicate() as CylinderMesh
			br.top_radius = 0.06
			br.bottom_radius = 0.15
			br.height = 0.9
			for i in 2:
				var a := tw + PI * i + rng.randf_range(-0.5, 0.5)
				_mesh(root, br, bark_m, off + Vector3(cos(a) * 0.35, y - 0.2 - 0.5 * i, sin(a) * 0.35), Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9))
	root.add_child(pick)
	pick_nodes.append(pick)
	if k == "berry":
		root.scale = Vector3.ONE * 2.4     # au-dessus des hautes herbes
	elif k == "quartz":
		root.scale = Vector3.ONE * 1.3
	elif k == "knotwood":
		Nature.glow_halo(pick, Color(0.7, 0.35, 1.0), 1.4, Vector3(0, 1.2, 0))
	elif k == "moongrass":
		root.scale = Vector3.ONE * 1.4
	elif k == "resin":
		# halo doré autour des coulures, visible de loin
		Nature.glow_halo(pick, Color(1.0, 0.65, 0.2), 1.6, Vector3(0, 1.5, 0))
	return root

extends Node3D
## Ressources déposées au sol (bois, pierre ou pièces). N'importe quel joueur peut les ramasser.

const Mats = preload("res://scripts/mats.gd")
const Items = preload("res://scripts/items.gd")
const NAMES := {"wood": "BOIS", "stone": "PIERRE", "coins": "PIÈCES", "magic_wood": "BOIS MAGIQUE", "magic_stone": "PIERRE MAGIQUE",
	"cloud": "NUAGE", "magic_cloud": "NUAGE MAGIQUE", "bone": "OS", "big_bone": "OS IMPOSANT", "arrow_bone": "OS EN FLÈCHE", "bone_pile": "TAS D'OS IMPOSANT",
	"moss_leaf": "FEUILLE DE CHAT MOUSSE"}

var main
var kind := "wood"
var amount := 0
var dropper = null      # le joueur qui a déposé ne peut pas le reprendre tout de suite
var age := 0.0
var t := 0.0
var model: Node3D
var label: Label3D


func _ready() -> void:
	add_to_group("resource_drop")
	model = Node3D.new()
	add_child(model)
	match kind:
		"wood":
			var w := Mats.col(Color(0.55, 0.33, 0.18))
			var end := Mats.col(Color(0.85, 0.68, 0.45))
			for i in 3:
				var y := 0.12 + (0.2 if i == 2 else 0.0)
				var x := (-0.12 if i == 0 else 0.12) if i < 2 else 0.0
				Mats.cylinder(model, 0.1, 0.1, 0.7, w, Vector3(x, y, 0), Vector3(90, 0, 0), 8)
				Mats.cylinder(model, 0.09, 0.09, 0.71, end, Vector3(x, y, 0), Vector3(90, 0, 0), 8).scale = Vector3(1, 1.0, 1)
		"stone":
			var st := Mats.col(Color(0.5, 0.5, 0.6), 0.9)
			Mats.sphere(model, 0.18, st, Vector3(-0.12, 0.15, 0), 6)
			Mats.sphere(model, 0.15, st, Vector3(0.14, 0.13, 0.05), 6)
			Mats.sphere(model, 0.13, st, Vector3(0.0, 0.32, -0.02), 6)
		"bone", "big_bone", "arrow_bone", "bone_pile":
			_bone_model()
		"moss_leaf":
			# feuille duveteuse vert mousse, petites taches turquoise
			var leaf := Mats.col(Color(0.30, 0.55, 0.32), 0.9)
			var dot := Mats.col(Color(0.25, 0.95, 0.85), 0.4, 1.5)
			var l := Mats.sphere(model, 0.2, leaf, Vector3(0, 0.15, 0), 10)
			l.scale = Vector3(1.0, 0.25, 1.6)
			Mats.cylinder(model, 0.015, 0.015, 0.18, Mats.col(Color(0.25, 0.35, 0.2)), Vector3(0, 0.15, -0.38), Vector3(90, 0, 0), 5)
			for i in 3:
				Mats.sphere(model, 0.025, dot, Vector3(-0.06 + i * 0.06, 0.2, -0.1 + i * 0.1), 5)
			var gl := OmniLight3D.new()
			gl.light_color = Color(0.4, 1.0, 0.8)
			gl.light_energy = 0.8
			gl.omni_range = 1.8
			gl.position.y = 0.4
			model.add_child(gl)
		"cloud", "magic_cloud":
			var cm := Mats.col(Color(0.95, 0.97, 1.0) if kind == "cloud" else Color(1.0, 0.9, 0.6), 1.0, 0.4)
			for i in 3:
				Mats.sphere(model, 0.2, cm, Vector3(-0.15 + i * 0.15, 0.2 + (0.08 if i == 1 else 0.0), 0), 8)
		_:
			if Items.LIST.has(kind):
				_item_model()
				label = Label3D.new()
				_finish_label()
				return
			var sack := Mats.col(Color(0.55, 0.42, 0.25))
			var gold := Mats.col(Color(0.85, 0.65, 0.3), 0.3, 0.5)
			Mats.sphere(model, 0.22, sack, Vector3(0, 0.2, 0), 10)
			Mats.cylinder(model, 0.07, 0.1, 0.12, sack, Vector3(0, 0.44, 0), Vector3.ZERO, 8)
			Mats.cylinder(model, 0.08, 0.08, 0.02, gold, Vector3(0.12, 0.05, 0.2), Vector3(70, 0, 0), 10)
	label = Label3D.new()
	_finish_label()


func _finish_label() -> void:
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.pixel_size = 0.0008
	label.font_size = 40
	label.outline_size = 10
	label.no_depth_test = true
	label.position = Vector3(0, 0.95, 0)
	add_child(label)
	_update_label()


## Objets de l'aventure (butin...) : leur icône en panneau face à la caméra ; rare : lueur dorée.
func _item_model() -> void:
		# objets de l'aventure (butin...) : leur icône en panneau face à la caméra ; rare : lueur dorée
		var sp := Sprite3D.new()
		sp.texture = load(Items.LIST[kind]["icon"])
		sp.pixel_size = 0.0022
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.position.y = 0.35
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		model.add_child(sp)
		var rare: bool = Items.LIST[kind].get("rare", false)
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.8, 0.35) if rare else Color(0.9, 0.85, 0.75)
		gl.light_energy = 2.2 if rare else 0.7
		gl.omni_range = 3.0 if rare else 1.6
		gl.position.y = 0.5
		model.add_child(gl)
		if rare:
			var sparks := CPUParticles3D.new()
			sparks.amount = 16
			sparks.lifetime = 1.4
			sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			sparks.emission_sphere_radius = 0.35
			sparks.direction = Vector3.UP
			sparks.gravity = Vector3(0, 0.6, 0)
			sparks.initial_velocity_min = 0.1
			sparks.initial_velocity_max = 0.4
			var q := QuadMesh.new()
			q.size = Vector2(0.05, 0.05)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			m.albedo_color = Color(1.0, 0.85, 0.45)
			q.material = m
			sparks.mesh = q
			sparks.position.y = 0.35
			model.add_child(sparks)


## Os au sol : petits os blancs (plus gros / en tas selon le type), légère lueur pour les repérer.
func _bone_model() -> void:
	var bone := Mats.col(Color(0.93, 0.89, 0.78), 0.6, 0.25)
	var sc: float = {"bone": 1.0, "big_bone": 1.7, "arrow_bone": 1.0, "bone_pile": 1.3}[kind]
	var n := 4 if kind == "bone_pile" else 1
	for i in n:
		var a := i * 1.3
		var b := Node3D.new()
		var off := 0.18 if i > 0 else 0.0
		b.position = Vector3(cos(a) * off, 0.12 + i * 0.08, sin(a) * off)
		b.rotation = Vector3(0, a, PI * 0.5)
		b.scale = Vector3.ONE * sc
		model.add_child(b)
		Mats.cylinder(b, 0.045, 0.045, 0.5, bone, Vector3.ZERO, Vector3.ZERO, 6)
		for y in [-0.25, 0.25]:
			for x in [-0.04, 0.04]:
				Mats.sphere(b, 0.06, bone, Vector3(x, y, 0), 6)
		if kind == "arrow_bone":
			Mats.cylinder(b, 0.0, 0.07, 0.16, bone, Vector3(0, 0.33, 0), Vector3.ZERO, 4)
	if kind == "bone_pile":
		Mats.sphere(model, 0.2, bone, Vector3(0, 0.45, 0), 10)
	if kind == "bone" or kind == "arrow_bone":
		return   # pas de lumière pour les petits os (il peut y en avoir beaucoup)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.6)
	l.light_energy = 1.6
	l.omni_range = 2.5
	l.position.y = 0.6
	model.add_child(l)


func _name() -> String:
	if NAMES.has(kind):
		return NAMES[kind]
	return Items.LIST[kind]["name"] if Items.LIST.has(kind) else kind.to_upper()


func _update_label() -> void:
	label.text = "%s × %d" % [_name(), amount]
	label.visible = not kind.ends_with("bone") and kind != "bone_pile"   # os : pas d'étiquette au sol


func _process(delta: float) -> void:
	t += delta
	age += delta
	model.position.y = 0.1 + sin(t * 2.0) * 0.05
	model.rotation.y += delta * 0.8
	if main == null:
		return
	for p in main.players:
		if p.dead or (p == dropper and age < 2.5) or age < 0.6:
			continue
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d < 1.4 and absf(p.global_position.y - global_position.y) < 2.0:
			var taken: int = p.add_resource(kind, amount)
			if taken > 0:
				amount -= taken
				# os ramassés (pas ceux qu'on avait soi-même déposés) : statistique de la compétence
				# CHAROGNARD, puis son effet (25 % de chance d'un os de plus)
				if kind in ["bone", "big_bone", "arrow_bone", "bone_pile"] and p != dropper:
					p.add_stat("bones", taken)
					if p.has_skill("F9") and randf() < (0.75 if p.has_skill("F12") else 0.25):
						taken += p.add_resource(kind, 1)
				Sfx.play("coin", -4.0, 0.8)
				if p.hud:
					p.hud.flash_message("+%d %s" % [taken, _name().to_lower()])
			if amount <= 0:
				queue_free()
				return
			_update_label()

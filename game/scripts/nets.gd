extends Node3D
## Filet de capture lancé (player.throw_net) : vole en cloche depuis la caméra ; au premier contact avec le sol,
## un décor ou un animal capturable (groupe « capturable » : animaux et tous les monstres hors boss et donjons), il retombe. Tout animal
## à moins de nets.radius est tenté : chance nets.<filet>.<espèce> (classeur, onglet Animaux). Réussi : l'animal
## disparaît dans un éclat et rejoint Settings.pets au niveau 1 (pets.gd) ; +XP AMI DES ANIMAUX. Raté : il s'enfuit.

const AD = preload("res://scripts/adventure_data.gd")
const Pets = preload("res://scripts/pets.gd")
const Jobs = preload("res://scripts/jobs.gd")

var by          # joueur qui a lancé
var net_id := "net_basic"
var vel := Vector3.ZERO
var life := 0.0
var done := false
var mesh: MeshInstance3D


## Chance de capture : nets.<filet>.<espèce> (le palier de l'espèce), puis × (1 − nets.level_pen × (niveau −
## niveau de référence de l'espèce)), jamais sous nets.level_min (arbre ancien niveau 55 : 3 % × 0,5 = 1,5 %).
static func chance(net: String, sp: String, lvl := 1) -> float:
	var c := float(AD.V.get("nets.%s.%s" % [net, sp], 0.0))
	var ref := int(AD.PETS.get(sp, {}).get("ref_lv", 1))
	if lvl > ref:   # monstres : plus il est haut niveau, plus il est dur à capturer
		c *= maxf(float(AD.V["nets.level_min"]), 1.0 - float(AD.V["nets.level_pen"]) * (lvl - ref))
	return c


## Petit filet visible (en main et en vol) : un carré de mailles (deux grilles de barres fines) + bordure.
static func make_mesh(net: String) -> Node3D:
	var root := Node3D.new()
	var m := StandardMaterial3D.new()
	var fine := net == "net_fine"
	m.albedo_color = Color(0.72, 0.62, 0.92) if fine else Color(0.55, 0.4, 0.24)
	if fine:
		m.emission_enabled = true
		m.emission = Color(0.25, 0.9, 0.85)
		m.emission_energy_multiplier = 0.6
	m.roughness = 0.9
	var bar := BoxMesh.new()
	bar.size = Vector3(0.6, 0.012, 0.012)
	bar.material = m
	for i in 6:
		var a := MeshInstance3D.new()
		a.mesh = bar
		a.position = Vector3(0, 0, -0.3 + i * 0.12)
		root.add_child(a)
		var b := MeshInstance3D.new()
		b.mesh = bar
		b.rotation.y = PI * 0.5
		b.position = Vector3(-0.3 + i * 0.12, 0, 0)
		root.add_child(b)
	var sm := SphereMesh.new()   # petits poids aux coins
	sm.radius = 0.03
	sm.height = 0.06
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.45, 0.45, 0.48)
	sm.material = wm
	for c in [Vector3(-0.3, 0, -0.3), Vector3(0.3, 0, -0.3), Vector3(-0.3, 0, 0.3), Vector3(0.3, 0, 0.3)]:
		var w := MeshInstance3D.new()
		w.mesh = sm
		w.position = c
		root.add_child(w)
	return root


func _ready() -> void:
	top_level = true
	var vis := make_mesh(net_id)
	add_child(vis)
	life = float(AD.V["nets.life"])


func _physics_process(delta: float) -> void:
	if done:
		return
	life -= delta
	var from := global_position
	vel.y -= 9.8 * delta
	var to := from + vel * delta
	rotation.y += delta * 6.0
	scale = Vector3.ONE * minf(1.6, scale.x + delta * 2.0)   # le filet s'ouvre en vol
	# animal touché en vol
	var rad := float(AD.V["nets.radius"])
	for c in get_tree().get_nodes_in_group("capturable"):
		var cp: Vector3 = (c as Node3D).global_position + Vector3(0, 0.5, 0)
		if Geometry3D.get_closest_point_to_segment(cp, from, to).distance_to(cp) < rad:
			_land(Geometry3D.get_closest_point_to_segment(cp, from, to))
			return
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var gy: float = by.main.stream.ground_y(to.x, to.z) if by and by.get("main") and by.main.get("stream") else -INF
	if not r.is_empty():
		_land(r.position)
	elif to.y <= gy:
		_land(Vector3(to.x, gy, to.z))
	elif life <= 0.0:
		_land(to)
	else:
		global_position = to


func _land(at: Vector3) -> void:
	done = true
	global_position = at
	var rad := float(AD.V["nets.radius"])
	var target: Node3D = null
	var bd := INF
	for c in get_tree().get_nodes_in_group("capturable"):
		var d := (c as Node3D).global_position.distance_to(at)
		if d < rad + 0.6 and d < bd and c.get("dead") != true:
			bd = d
			target = c
	var hud = by.get("hud") if by else null
	if target:
		var sp: String = target.get("species")
		if Pets.full():
			if hud:
				hud.flash_message("Plus de place pour un animal (%d / %d) : relâches-en un (inventaire, ANIMAUX)" % [Settings.pets.size(), Pets.slots()])
		elif randf() < chance(net_id, sp, int(target.get("level")) if target.get("level") != null else 1):
			_capture(target, sp, hud)
		else:
			if hud:
				hud.flash_message("%s s'est échappé du filet !" % Pets.species_name(sp).capitalize())
			Sfx.play_3d("hit", at, -6.0, 1.5)
			if target.has_method("escape_net"):
				target.escape_net(by)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(queue_free)


func _capture(target: Node3D, sp: String, hud) -> void:
	var pt := Pets.capture(sp)
	Jobs.on_capture(hud, sp)
	Sfx.play("coin", -2.0, 1.2)
	if by and by.get("main"):
		by.main.spawn_impact(target.global_position + Vector3(0, 0.6, 0), Vector3.UP, Color(0.45, 1.0, 0.75), 26, 1.4)
	if hud:
		var pen := "" if Jobs.can_pen(sp) else " · enclos : AMI DES ANIMAUX niveau %d" % Jobs.pen_unlock(sp)
		hud.show_center("%s CAPTURÉ !" % Pets.species_name(sp), "Niveau 1 · inventaire, onglet ANIMAUX (%d / %d) : donne-lui un nom, équipe-le en compagnon%s" % [Settings.pets.size(), Pets.slots(), pen], 3.0)
	if target.has_method("captured"):
		target.captured()
	else:
		target.queue_free()
	Settings.captures[sp] = int(Settings.captures.get(sp, 0)) + (0 if pt.is_empty() else 1)   # quête : capture d'un chat mousse

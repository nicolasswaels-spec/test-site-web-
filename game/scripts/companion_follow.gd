extends Node3D
## Le COMPAGNON équipé (Settings.companion) marche à côté du joueur 1 dans l'aventure : purement visuel (pas de
## collision, pas de groupe, pas de PV : rien ne peut le viser ni le toucher). Il se place à droite, un peu
## devant (pets.follow.side / ahead), rattrape le joueur (pets.follow.speed) et réapparaît à côté de lui s'il est
## trop loin (pets.follow.teleport : voyage, donjon, chute). Son nom (Pets.display_name) flotte au-dessus de lui.
## Posé par main._start_world ; suit l'équipement en direct (changement, retrait, enclos, relâché).

const AD = preload("res://scripts/adventure_data.gd")
const Pets = preload("res://scripts/pets.gd")

var main
var cur_id := -2           # animal affiché (-1 : aucun)
var sp := ""
var model: Node3D
var label: Label3D
var yaw := 0.0
var moving := 0.0          # 0..1 : sert au petit bond du chat mousse
var _t := 0.0


func _ready() -> void:
	top_level = true
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.font_size = 40
	label.pixel_size = 0.0024
	label.outline_size = 10
	label.modulate = Color(1.0, 0.92, 0.65)
	label.outline_modulate = Color(0.05, 0.04, 0.02, 0.9)
	add_child(label)
	visible = false


func _player() -> Node3D:
	if main == null or main.players.is_empty():
		return null
	return main.players[0]


func _process(delta: float) -> void:
	_t += delta
	var p := _player()
	var pt := Pets.companion()
	var id := int(pt["id"]) if not pt.is_empty() else -1
	if id != cur_id:
		_rebuild(pt)
	if model == null or p == null:
		visible = false
		return
	visible = not p.get("dead")
	label.text = "%s  ·  niv. %d" % [Pets.display_name(pt), int(pt["lv"])]
	var b := p.global_transform.basis
	var fwd := -b.z
	fwd.y = 0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0, fwd.x)
	var want: Vector3 = p.global_position + right * float(AD.V["pets.follow.side"]) + fwd * float(AD.V["pets.follow.ahead"])
	var flat := Vector3(want.x - global_position.x, 0, want.z - global_position.z)
	if global_position.distance_to(want) > float(AD.V["pets.follow.teleport"]):
		global_position = want
		flat = Vector3.ZERO
		yaw = atan2(-fwd.x, -fwd.z)
	var step := flat * clampf(delta * float(AD.V["pets.follow.speed"]), 0.0, 1.0)
	var spd := step.length() / maxf(delta, 0.0001)
	moving = move_toward(moving, 1.0 if spd > 0.6 else 0.0, delta * 4.0)
	global_position += step
	# regarde où il va, sinon dans la même direction que le joueur
	var face := atan2(-step.x, -step.z) if spd > 0.6 else atan2(-fwd.x, -fwd.z)
	yaw = lerp_angle(yaw, face, clampf(delta * 6.0, 0.0, 1.0))
	global_position.y = _ground(global_position, p)
	model.rotation.y = yaw
	model.position.y = absf(sin(_t * 9.0)) * (0.2 if sp == "bunny" else 0.14) * moving if sp in ["moss", "bunny", "owl"] else 0.0
	label.position = Vector3(0, 1.05 if sp in ["moss", "bunny", "owl"] else 1.6, 0)


## Sol sous le compagnon : rayon vers le bas (monde, donjon), sinon hauteur du joueur.
func _ground(at: Vector3, p: Node3D) -> float:
	var top := Vector3(at.x, p.global_position.y + 2.0, at.z)
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 8.0, 1)
	if p is CollisionObject3D:
		q.exclude = [(p as CollisionObject3D).get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		return r.position.y
	if main and main.get("stream") and not (main.get("dungeon_ctl") and main.dungeon_ctl.active):
		return main.stream.ground_y(at.x, at.z)
	return p.global_position.y


func _rebuild(pt: Dictionary) -> void:
	cur_id = int(pt["id"]) if not pt.is_empty() else -1
	if model:
		model.queue_free()
		model = null
	if pt.is_empty():
		return
	sp = pt["sp"]
	var inst := Pets.make_model(sp)
	if inst == null:
		return
	model = Node3D.new()
	model.add_child(inst)
	add_child(model)
	var p := _player()
	if p:   # apparaît directement à côté du joueur
		global_position = p.global_position + p.global_transform.basis.x * float(AD.V["pets.follow.side"])
		global_position.y = _ground(global_position, p)

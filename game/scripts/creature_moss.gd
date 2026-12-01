extends Node3D
## Boule de mousse : petite créature ronde et inoffensive de la forêt du monde ouvert.
## Elle vit autour de son « nid » : sautille d'un point à l'autre, s'arrête, regarde autour d'elle,
## fait parfois une sieste. Quand un joueur approche, elle se tourne vers lui, curieuse ;
## on peut la caresser (E / X) : elle saute de joie (petits cœurs) et suit le joueur un moment.
## Créée par world_stream.gd avec le morceau de terrain où elle vit.

const MODEL := "res://assets/creatures/moss.glb"
const Mats = preload("res://scripts/mats.gd")
const WANDER_R := 14.0
const HOP_SPEED := 1.7
const FOLLOW_TIME := 9.0

var stream          # world_stream.gd (sol, eau, joueurs)
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var body: Node3D    # modèle (rebondit, s'écrase)
var state := "idle"
var t := 0.0         # temps restant dans l'état
var target := Vector3.ZERO
var phase := 0.0
var yaw := 0.0
var size_k := 1.0
var follow_t := 0.0
var joy_t := 0.0
var near_player: Node3D = null


func _ready() -> void:
	if not ResourceLoader.exists(MODEL):
		queue_free()   # modèle pas encore présent
		return
	add_to_group("creature_pet")
	rng.seed = hash(home)
	size_k = rng.randf_range(1.4, 1.9)   # ~0,8 à 1 m : visible au-dessus des hautes herbes
	body = Node3D.new()
	add_child(body)
	var inst := (load(MODEL) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, MODEL)
	inst.rotation.y = PI     # le modèle Meshy regarde vers +Z : on le tourne vers l'avant (-Z)
	body.add_child(inst)
	body.scale = Vector3.ONE * size_k
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 90.0
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yaw = rng.randf() * TAU
	t = rng.randf_range(0.5, 4.0)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _pick_target() -> void:
	for i in 8:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.0, WANDER_R)
		var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
		if _ground(p) > stream.WATER_Y + 0.3 and stream.ground_slope(p.x, p.z) < 0.5:
			target = p
			return
	target = home


func _closest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in stream.targets:
		if is_instance_valid(p):
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = p
	return best


func pet(by: Node3D) -> void:
	joy_t = 1.6
	follow_t = FOLLOW_TIME
	near_player = by
	state = "joy"
	_hearts()
	Sfx.play("equip", -4.0, 1.6)


func _hearts() -> void:
	for i in 4:
		var h := Label3D.new()
		h.text = "♥"
		h.font_size = 96
		h.pixel_size = 0.004
		h.modulate = Color(1.0, 0.45, 0.6)
		h.outline_modulate = Color(0.4, 0.05, 0.15)
		h.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		h.no_depth_test = true
		h.position = Vector3(rng.randf_range(-0.25, 0.25), 0.6 * size_k, rng.randf_range(-0.25, 0.25))
		add_child(h)
		var tw := create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_property(h, "position:y", h.position.y + 1.0, 1.1)
		tw.parallel().tween_property(h, "modulate:a", 0.0, 1.1)
		tw.tween_callback(h.queue_free)


func _process(delta: float) -> void:
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 110.0:
		return   # trop loin : en pause (économie)
	phase += delta
	t -= delta
	follow_t = maxf(follow_t - delta, 0.0)
	var moving := false
	var squash := 0.0
	match state:
		"idle":
			if pd < 5.0 and pl:
				_face(pl.global_position, delta, 4.0)
			if t <= 0.0:
				var r := rng.randf()
				if follow_t > 0.0 and pl:
					state = "hop"
					target = pl.global_position + (global_position - pl.global_position).normalized() * 1.6
					t = 6.0
				elif r < 0.6:
					state = "hop"
					_pick_target()
					t = 12.0
				elif r < 0.75:
					state = "sleep"
					t = rng.randf_range(6.0, 14.0)
				else:
					t = rng.randf_range(1.5, 4.0)
					yaw += rng.randf_range(-1.5, 1.5)
		"hop":
			var to := target - global_position
			to.y = 0.0
			if to.length() < 0.4 or t <= 0.0:
				state = "idle"
				t = rng.randf_range(1.0, 5.0) if follow_t <= 0.0 else 0.6
			else:
				var dir := to.normalized()
				var step := dir * HOP_SPEED * delta * (1.4 if follow_t > 0.0 else 1.0)
				var np := global_position + step
				if _ground(np) < stream.WATER_Y + 0.25:
					state = "idle"
					t = 1.0
				else:
					global_position.x = np.x
					global_position.z = np.z
					_face(global_position + dir, delta, 8.0)
					moving = true
		"sleep":
			if t <= 0.0 or pd < 2.5:
				state = "idle"
				t = 1.0
		"joy":
			joy_t -= delta
			if pl:
				_face(pl.global_position, delta, 10.0)
			if joy_t <= 0.0:
				state = "idle"
				t = 0.5
	# sol + animation (sauts, écrasement, respiration)
	var gy := _ground(global_position)
	var hop_h := 0.0
	if moving:
		var s := absf(sin(phase * 7.0))
		hop_h = s * 0.28 * size_k
		squash = (1.0 - s) * 0.22
	elif state == "joy":
		var s := absf(sin(phase * 11.0))
		hop_h = s * 0.55 * size_k
		squash = (1.0 - s) * 0.3
	elif state == "sleep":
		squash = 0.08 + sin(phase * 1.6) * 0.04
	else:
		squash = sin(phase * 2.4) * 0.03
	global_position.y = gy + hop_h
	body.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * size_k
	body.rotation.y = yaw
	if state == "sleep":
		body.rotation.x = lerpf(body.rotation.x, 0.12, delta * 2.0)
	else:
		body.rotation.x = lerpf(body.rotation.x, 0.0, delta * 4.0)


func _face(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var want := atan2(-d.x, -d.z)
	yaw = lerp_angle(yaw, want, clampf(delta * speed, 0.0, 1.0))

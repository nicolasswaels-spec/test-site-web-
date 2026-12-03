extends Node3D
## Bêtes corrompues de l'aventure : LOUP-GAROU (kind « wolf », toujours seul) et SANGLIER-RACINE (« boar »,
## seul ou à deux). Réglages : classeur, onglet Monstres (wolf.* / boar.*), niveaux AD.BEAST_LEVELS[kind]
## (1 à 40), apparitions par zone (onglet Zones, AD.ZONE_SPAWNS).
## Beaucoup de vie, corps à corps seulement :
##  - Griffes / coup de défenses : au contact ;
##  - Ruée / charge : il s'accroupit (loup) ou gratte le sol tête baissée (sanglier) pendant rush_windup — on le
##    voit venir — puis fonce tout droit sur rush_dist à rush_speed ; touché pendant la ruée = rush_dmg.
## Il court un peu moins vite que notre sprint. Il chasse aussi les chats mousse (comme les autres monstres).
## Modèle Meshy sans squelette : animation faite en code (foulée, accroupi, élan).

const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const MODEL_YAW := PI      # modèle Meshy tourné vers +Z

var kind := "wolf"
var display_name := ""
var hostile := true
var level := 1
var max_hp := 100.0
var hp := 100.0
var dead := false

var stream
var home := Vector3.ZERO
var group: Dictionary = {}
var rng := RandomNumberGenerator.new()
var size := 2.0
var dmg_k := 1.0
var spd_k := 1.0
var pivot: Node3D
var model: Node3D
var body: StaticBody3D
var state := "idle"
var t := 0.0
var anim_t := 0.0
var yaw := 0.0
var speed := 0.0
var target := Vector3.ZERO
var foe: Node3D = null
var hit_done := false
var rush_cd := 3.0
var rush_dir := Vector3.ZERO
var rush_left := 0.0
var hunting := false
var hunt_check := 0.0


func P(key: String) -> float:
	return float(AD.V["%s.%s" % [kind, key]])


func _ready() -> void:
	add_to_group("creature_hostile")
	rng.seed = hash(home) + 91
	display_name = String(AD.V[kind + ".name"])
	var levels: Array = AD.BEAST_LEVELS[kind]
	level = clampi(level, 1, levels.size())
	var lv: Dictionary = levels[level - 1]
	max_hp = float(lv["hp"])
	hp = max_hp
	dmg_k = float(lv["dmg"])
	spd_k = float(lv["speed"])
	size = float(lv["size"]) * rng.randf_range(0.95, 1.05)
	pivot = Node3D.new()
	add_child(pivot)
	var path := "res://assets/creatures/%s.glb" % kind
	if ResourceLoader.exists(path):
		model = (load(path) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, path)
		model.rotation.y = MODEL_YAW
		pivot.add_child(model)
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = 140.0
	pivot.scale = Vector3.ONE * size
	yaw = rng.randf() * TAU
	body = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	if kind == "wolf":   # debout : capsule (la tête en haut)
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3 * size
		cap.height = 1.0 * size
		cs.shape = cap
		cs.position.y = 0.5 * size
	else:                # à quatre pattes : boîte longue
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.6, 0.95, 1.4) * size
		cs.shape = bx
		cs.position.y = 0.48 * size
	body.add_child(cs)
	add_child(body)
	t = rng.randf_range(0.5, 3.0)
	if not group.has("members"):
		group["members"] = []
	(group["members"] as Array).append(self)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _closest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in stream.targets:
		if is_instance_valid(p) and not p.dead:
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = p
	return best


## Le compagnon (sanglier à deux) rejoint l'attaque.
func _alert(pl: Node3D) -> void:
	for m in group.get("members", []):
		if is_instance_valid(m) and not m.dead and m.state in ["idle", "wander"]:
			m.foe = pl
			m.hunting = false
			m.state = "chase"
	foe = pl
	hunting = false
	if state in ["idle", "wander"]:
		state = "chase"


func shot(by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	hp -= dmg
	if hp <= 0.0:
		_die(by)
		return
	if by and by.has_method("add_resource"):
		_alert(by)


func _die(by: Node3D = null) -> void:
	dead = true
	var lv: Dictionary = AD.BEAST_LEVELS[kind][level - 1]
	_give_loot(by)
	var rep := Prog.add_rep(int(lv["rep"]))
	var xp := Prog.add_xp(int(lv["xp"]))
	if by and by.get("hud") and by.hud:
		var parts: Array[String] = []
		if rep > 0:
			parts.append("+%d réputation" % rep)
		if xp > 0:
			parts.append("+%d XP" % xp)
		by.hud.flash_message("%s vaincu%s" % [display_name, ("  ·  " + "  ·  ".join(parts)) if not parts.is_empty() else ""])
	if by and by.has_method("add_resource"):
		load("res://scripts/equipment.gd").on_event("kill_" + kind, by.get("hud"))
	body.queue_free()
	Sfx.play_3d("hit", global_position, -2.0, 0.6)
	var tw := create_tween()
	tw.tween_property(pivot, "rotation:z", PI * 0.5, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_interval(2.5)
	tw.tween_property(pivot, "position:y", -1.5 * size, 1.2)
	tw.tween_callback(queue_free)


func _give_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	var It = load("res://scripts/items.gd")
	for e in AD.LOOT.get(kind, []):
		if It.LIST.get(e["item"], {}).get("equip", false) and It.count(by, e["item"]) > 0:
			continue
		var k := Prog.roll_drops(Prog.drop_rate(float(e["chance"])))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


func _find_prey() -> Node3D:
	var best: Node3D = null
	var bd: float = float(AD.V["monsters.hunt_r"])
	for c in get_tree().get_nodes_in_group("moss_cat"):
		if is_instance_valid(c) and not c.dead:
			var d: float = (c as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = c
	return best


func _hurt(amount: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	if foe.has_method("take_damage"):
		foe.take_damage(amount, self)
	elif foe.has_method("shot"):
		foe.shot(self, amount)


func _foe_ok() -> bool:
	if foe == null or not is_instance_valid(foe) or foe.dead:
		hunting = false
		state = "wander"
		_pick_wander()
		return false
	return true


func _pick_wander() -> void:
	t = 12.0
	for i in 8:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 16.0)
		if _ground(p) > stream.WATER_Y + 0.5:
			target = p
			return
	target = home


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


func _reach() -> float:
	return P("claw_range") * (size / (2.0 if kind == "wolf" else 1.0))


func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 150.0:
		return
	t -= delta
	anim_t += delta
	rush_cd -= delta
	var want := 0.0
	var anim := "idle"
	match state:
		"idle", "wander":
			hunt_check -= delta
			if pl and pd < P("aggro_r"):
				_alert(pl)
				Sfx.play_3d("equip", global_position, -2.0, 0.4)
			elif hunt_check <= 0.0:
				hunt_check = 0.5
				var prey := _find_prey()
				if prey:
					foe = prey
					hunting = true
					state = "chase"
			elif state == "idle":
				if t <= 0.0:
					state = "wander"
					_pick_wander()
			else:
				var to := target - global_position
				to.y = 0.0
				if to.length() < 0.8 or t <= 0.0:
					state = "idle"
					t = rng.randf_range(2.0, 6.0)
				else:
					want = P("walk") * spd_k
					anim = "walk"
					_face(target, delta, 3.0)
		"chase":
			if not _foe_ok():
				return
			if hunting and pl and pd < P("aggro_r"):
				_alert(pl)
			var fd := foe.global_position.distance_to(global_position)
			if fd > P("leash_r") or home.distance_to(global_position) > P("leash_r") * 1.5:
				state = "wander"
				target = home
				t = 15.0
				hunting = false
				return
			_face(foe.global_position, delta, 7.0)
			if not hunting and rush_cd <= 0.0 and fd > P("rush_min") and fd < P("rush_max") and rng.randf() < 0.05:
				state = "windup"
				t = P("rush_windup")
				Sfx.play_3d("equip", global_position, 0.0, 0.35 if kind == "wolf" else 0.5)
			elif fd < _reach():
				state = "claw"
				t = 0.6
				hit_done = false
			else:
				want = P("run") * spd_k
				anim = "run"
		"claw":
			anim = "claw"
			if _foe_ok():
				_face(foe.global_position, delta, 8.0)
				if not hit_done and t < 0.3:
					hit_done = true
					if foe.global_position.distance_to(global_position) < _reach() + 0.4:
						_hurt(P("claw_dmg") * dmg_k)
						Sfx.play_3d("hit", global_position, -4.0, 0.8)
			if t <= 0.0:
				state = "recover"   # souffle entre deux coups (sinon les griffes s'enchaînent)
				t = rng.randf_range(0.8, 1.2) if kind == "wolf" else rng.randf_range(0.6, 1.0)
		"windup":
			anim = "crouch"
			if _foe_ok():
				_face(foe.global_position, delta, 10.0)
			if t <= 0.0:
				state = "rush"
				hit_done = false
				rush_dir = Vector3(-sin(yaw), 0, -cos(yaw))
				rush_left = P("rush_dist")
		"rush":
			anim = "rush"
			var step := P("rush_speed") * delta
			var np := global_position + rush_dir * step
			rush_left -= step
			if _ground(np) > stream.WATER_Y + 0.2:
				global_position.x = np.x
				global_position.z = np.z
			else:
				rush_left = 0.0
			if not hit_done and _foe_ok() and foe.global_position.distance_to(global_position) < _reach() + 0.6:
				hit_done = true
				_hurt(P("rush_dmg") * dmg_k)
				Sfx.play_3d("hit", global_position, 0.0, 0.6)
			if rush_left <= 0.0:
				state = "recover"
				t = rng.randf_range(0.7, 1.1)
				rush_cd = P("rush_cd") + rng.randf_range(0.0, 3.0)
		"recover":
			anim = "idle"
			if t <= 0.0:
				state = "chase" if foe else "wander"
	speed = lerpf(speed, want, clampf(delta * 5.0, 0.0, 1.0))
	if speed > 0.05 and state not in ["rush"]:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var np := global_position + fwd * speed * delta
		if _ground(np) > stream.WATER_Y + 0.2:
			global_position.x = np.x
			global_position.z = np.z
	global_position.y = _ground(global_position)
	rotation.y = yaw
	_animate(anim, delta)


## Animation en code : foulée, griffes, accroupi avant la ruée, élan pendant la ruée.
func _animate(anim: String, delta: float) -> void:
	var sq := Vector3.ONE
	var tilt := Vector3.ZERO
	var lift := 0.0
	var f := 7.0 / sqrt(maxf(size, 0.5))
	match anim:
		"walk", "run":
			var k := 1.0 if anim == "run" else 0.5
			tilt.z = sin(anim_t * f * (1.6 if anim == "run" else 1.0)) * 0.07 * k
			tilt.x = -0.15 * k
			lift = absf(sin(anim_t * f * (1.6 if anim == "run" else 1.0))) * 0.06 * k
		"claw":
			var k2 := 1.0 - clampf(t / 0.6, 0.0, 1.0)
			tilt.x = -0.45 * sin(k2 * PI)
			tilt.y = 0.3 * sin(k2 * PI * 2.0)
		"crouch":   # accroupi (loup) / tête baissée qui gratte le sol (sanglier) : on le voit venir
			sq = Vector3(1.1, 0.72, 1.1) if kind == "wolf" else Vector3(1.05, 0.88, 1.05)
			tilt.x = -0.35 if kind == "wolf" else -0.2
			tilt.z = sin(anim_t * 30.0) * (0.03 if kind == "wolf" else 0.06)
		"rush":
			sq = Vector3(0.92, 1.0, 1.15)
			tilt.x = -0.55 if kind == "wolf" else -0.12
			lift = absf(sin(anim_t * 18.0)) * 0.08
		_:
			sq = Vector3(1.0, 1.0 + 0.02 * sin(anim_t * 2.0), 1.0)
	var cur := pivot.scale / size
	pivot.scale = cur.lerp(sq, clampf(delta * 12.0, 0.0, 1.0)) * size
	pivot.rotation = pivot.rotation.lerp(tilt, clampf(delta * 12.0, 0.0, 1.0))
	pivot.position.y = lerpf(pivot.position.y, lift * size, clampf(delta * 12.0, 0.0, 1.0))

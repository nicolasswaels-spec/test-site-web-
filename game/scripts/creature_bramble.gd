extends Node3D
## Ronceux : gobelin de ronces corrompu par la sphère rouge (premier ennemi de l'aventure).
## Il erre dans les forêts denses. Quand un joueur approche, il attaque de trois façons :
##  - GRIFFE (5 dégâts) : fonce, frappe, puis s'éloigne en courant (harcèlement) ;
##  - CAILLOU (5 dégâts) : ramasse et lance une pierre en cloche, assez lente pour être esquivée ;
##  - BOND D'ÉPINES (10 dégâts, plus rare) : s'accroupit en rougeoyant (on le voit venir),
##    puis bondit sur le joueur et retombe avec une onde d'épines.
## Touché par les tirs (corps sur la couche 4) ; meurt en tombant à la renverse, puis disparaît.
## Modèle Meshy squeletté + animations : tools/blender/assemble_creature.py -> assets/creatures/bramble.glb.

const MODEL := "res://assets/creatures/bramble.glb"
const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Variants = preload("res://scripts/variants.gd")
# valeurs du niveau 1 : classeur de l'aventure, onglet « Monstres » (multipliées par le niveau)
const AGGRO_R: float = AD.V["bramble.aggro_r"]
const LEASH_R: float = AD.V["bramble.leash_r"]   # trop loin de son territoire : il abandonne
const WALK: float = AD.V["bramble.walk"]
const RUN: float = AD.V["bramble.run"]
const CLAW_DMG: float = AD.V["bramble.claw_dmg"]
const CLAW_RANGE: float = AD.V["bramble.claw_range"]
const ROCK_DMG: float = AD.V["bramble.rock_dmg"]
const ROCK_SPEED: float = AD.V["bramble.rock_speed"]   # m/s : visible et esquivable
const ROCK_MIN: float = AD.V["bramble.rock_min"]
const ROCK_MAX: float = AD.V["bramble.rock_max"]
const LEAP_DMG: float = AD.V["bramble.leap_dmg"]
const LEAP_RADIUS: float = AD.V["bramble.leap_radius"]
const LEAP_CD: float = AD.V["bramble.leap_cd"]
const SCALE: float = AD.V["bramble.scale"]
const MAX_LEVEL: int = AD.BRAMBLE_MAX_LEVEL
const WORLD_MAX: int = int(AD.V["bramble.world_max_level"])   # niveaux au-delà : Domaine de la ronce

## Le Ronceux alpha (maître du Domaine de la ronce) : bien plus gros, plus lent, butin doublé,
## et deux attaques à lui (onglet Monstres, « Ronceux alpha ») :
##  - ONDE DE RONCES : plante ses griffes en rougeoyant, puis un anneau d'épines s'étend au sol (sauter par-dessus) ;
##  - ÉPINES SURGISSANTES : des cercles rouges sous le joueur et autour, d'où jaillissent des épines peu après.
signal slain
var alpha := false
var variant := 0          # 1 RONCEUX (griffe, caillou, bond) · 2 ÉPINEUX (volée d'épines, épines surgissantes) · 3 ÉCARLATE (double griffe, onde) ; 0 = tirée à l'apparition
var combo := false        # 2e coup de griffe en cours (écarlate)
var wave_cd := 4.0
var spike_cd := 7.0

## Fiche affichée quand on le vise (hud.gd) : nom, niveau, barre rouge.
var display_name: String = AD.V["bramble.name"]
var hostile := true
var species := "bramble"   # capture au filet (nets.gd, pets.gd) : un seul « Ronceux », quelle que soit la variante
var loot_k := 1.0               # donjon ancestral : chance de base du butin × (dungeon.anc_loot_mult)
var alpha_level := 0            # donjon ancestral : niveau imposé au maître (0 : alpha.level)
var level := 1                  # choisi par world_stream.gd (distance à la stèle) avant l'ajout
var max_hp := 100.0
var dmg_k := 1.0
var spd_k := 1.0

var stream
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var model: Node3D
var anim: AnimationPlayer
var hp := 100.0
var dead := false
var state := "wander"
var t := 0.0
var target := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var foe: Node3D = null
var hit_done := false
var leap_cd := 6.0
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var glow: OmniLight3D
var cur_anim := ""
var hunting := false     # poursuit un chat mousse (pas un joueur)
var hunt_check := 0.0
var size := 1.0          # × taille (alpha)


func _ready() -> void:
	if not ResourceLoader.exists(MODEL):
		queue_free()
		return
	add_to_group("creature_hostile")   # aide à la visée
	rng.seed = hash(home) + 13
	if not alpha:
		add_to_group("capturable")   # filet de capture (nets.gd) : tout Ronceux sauf le boss
	if alpha:
		level = alpha_level if alpha_level > 0 else int(AD.V["alpha.level"])
		display_name = AD.V["alpha.name"]
		add_to_group("boss")
	if alpha:
		variant = 1
	elif variant <= 0:
		variant = Variants.pick("bramble", rng)
	if not alpha:
		display_name = Variants.vname("bramble", variant)
	var lv: Dictionary = AD.BRAMBLE_LEVELS[clampi(level, 1, MAX_LEVEL) - 1]
	level = clampi(level, 1, MAX_LEVEL)
	max_hp = lv["hp"] * (float(AD.V["alpha.hp_mult"]) if alpha else 1.0)
	hp = max_hp
	dmg_k = lv["dmg"]
	spd_k = lv["speed"] * (float(AD.V["alpha.speed"]) if alpha else 1.0)
	size = float(AD.V["alpha.scale"]) if alpha else 1.0
	model = (load(MODEL) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(model, MODEL)
	model.scale = Vector3.ONE * SCALE * float(lv["scale"]) * size   # ~1,5 m au niveau 1 : lisible au-dessus des hautes herbes
	model.rotation.y = PI   # le modèle Meshy regarde vers +Z : on le tourne vers l'avant (-Z), face au joueur
	add_child(model)
	if not alpha:
		Variants.tint(model, Variants.color("bramble", variant))
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		anim = found[0]
		for n in ["Idle", "Walk", "Run"]:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 120.0
	# corps touchable
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42 * size
	cap.height = 1.55 * size
	cs.shape = cap
	cs.position.y = 0.78 * size
	body.add_child(cs)
	add_child(body)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.15, 0.08)
	glow.light_energy = 0.0
	glow.omni_range = 3.5 * size
	glow.position.y = 0.8 * size
	add_child(glow)
	yaw = rng.randf() * TAU
	_play("Idle")


func _play(n: String, blend := 0.2, spd := 1.0) -> void:
	if anim == null or not anim.has_animation(n):
		return
	if n == cur_anim and anim.is_playing():
		return
	cur_anim = n
	anim.play(n, blend, spd)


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


## Touché par un tir.
func shot(_by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	hp -= dmg
	if hp <= 0.0:
		_die(_by)
		return
	if state in ["wander", "idle"]:
		state = "chase"   # on l'a provoqué
		foe = _by
	if state in ["chase", "retreat"] and rng.randf() < (0.08 if alpha else 0.5):
		_play("Hit", 0.05)
		# durée FIXE : t contenait encore le minuteur de l'état précédent (promenade 12 s, retour au gîte 15 s,
		# repli 2,4 s) → il restait figé sur la dernière image de « Hit » jusqu'à 15 s (« Ronceux figés »)
		t = 0.35
		state = "stagger"


## Butin (classeur, onglet Monstres) : chaque ressource tirée indépendamment (commune, rare),
## mise directement dans l'inventaire du joueur, avec une notification (icône) à droite de l'écran.
func _give_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	for e in AD.LOOT.get("bramble", []) + ([] if alpha else Variants.loot("bramble", variant)):
		if _is_owned_equip(by, e["item"]):
			continue   # équipement déjà possédé : un seul exemplaire
		# taux × CHANCE ; au-delà de 100 % : obtention sûre + chance d'une de plus (Prog.roll_drops)
		var k := Prog.roll_drops(Prog.drop_rate(loot_k * float(e["chance"]) * (float(AD.V["alpha.loot_mult"]) if alpha else 1.0)))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


## Ressource propre au Ronceux alpha (onglet Monstres, butin « bramble_alpha » : taux fixe, non doublé).
func _give_alpha_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	for e in AD.LOOT.get("bramble_alpha", []):
		var k := Prog.roll_drops(Prog.drop_rate(loot_k * float(e["chance"])))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


## Vaincu : réputation et expérience de son niveau (classeur, onglet Monstres) pour le joueur.
func _die(by: Node3D = null) -> void:
	dead = true
	remove_from_group("capturable")
	var lv: Dictionary = AD.BRAMBLE_LEVELS[level - 1]
	Settings.bramble_kills += 1   # quête, défis
	load("res://scripts/challenges.gd").on_kill("alpha" if alpha else "bramble", 0 if alpha else variant)
	if by and by.has_method("add_resource"):   # objectif des équipements portés (panoplie de la Ronce Noire)
		load("res://scripts/equipment.gd").on_event("kill_bramble", by.get("hud"))
	_give_loot(by)
	if alpha:
		_give_alpha_loot(by)
	var rep := Prog.add_rep(int(AD.V["alpha.rep"]) if alpha else int(lv["rep"]))
	var xp := Prog.add_xp(Prog.kill_xp("alpha", level) if alpha else Prog.kill_xp("bramble", level))
	slain.emit()
	if by and by.get("hud") and by.hud:
		var parts: Array[String] = []
		if rep > 0:
			parts.append("+%d réputation" % rep)
		if xp > 0:
			parts.append("+%d XP" % xp)
		by.hud.flash_message("%s vaincu%s" % [display_name, ("  ·  " + "  ·  ".join(parts)) if not parts.is_empty() else ""])
	glow.light_energy = 0.0
	for c in get_children():
		if c is StaticBody3D:
			c.queue_free()
	_play("Death", 0.1)
	Sfx.play_3d("hit", global_position, -2.0, 0.7)
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(model, "position:y", -1.5, 1.5)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 140.0:
		return
	t -= delta
	leap_cd -= delta
	wave_cd -= delta
	spike_cd -= delta
	var want := 0.0
	match state:
		"wander", "idle":
			hunt_check -= delta
			if pl and pd < AGGRO_R:
				foe = pl
				hunting = false
				state = "chase"
				Sfx.play_3d("equip", global_position, -4.0, 0.5)
			elif hunt_check <= 0.0 and _find_prey() != null:
				foe = _find_prey()
				hunting = true
				state = "chase"
			elif state == "idle":
				hunt_check = hunt_check if hunt_check > 0.0 else 0.5
				_play("Idle")
				if t <= 0.0:
					state = "wander"
					_pick_wander()
			else:
				var to := target - global_position
				to.y = 0.0
				if to.length() < 0.8 or t <= 0.0:
					state = "idle"
					t = rng.randf_range(2.0, 5.0)
				else:
					want = WALK * spd_k
					_face(target, delta, 3.0)
					_play("Walk")
		"chase":
			if not _foe_ok():
				return
			var fd := foe.global_position.distance_to(global_position)
			if fd > LEASH_R or home.distance_to(global_position) > LEASH_R * 1.5:
				state = "wander"
				target = home
				t = 15.0
				return
			# en chasse : le joueur qui approche redevient la cible
			if hunting and pl and pd < AGGRO_R:
				foe = pl
				hunting = false
				fd = pd
			_face(foe.global_position, delta, 7.0)
			# choix de l'attaque (contre un chat : la griffe seulement)
			if alpha and wave_cd <= 0.0 and fd < float(AD.V["alpha.wave_radius"]) * 0.8 and rng.randf() < 0.05:
				state = "wave_charge"
				t = float(AD.V["alpha.wave_windup"])
				wave_cd = float(AD.V["alpha.wave_cd"]) + rng.randf_range(0.0, 3.0)
				spike_cd = maxf(spike_cd, 2.5)
				_play("Idle", 0.1)
				Sfx.play_3d("equip", global_position, 2.0, 0.3)
			elif alpha and spike_cd <= 0.0 and fd > 4.0 and fd < 26.0 and rng.randf() < 0.05:
				state = "spike_cast"
				t = 0.9
				spike_cd = float(AD.V["alpha.spike_cd"]) + rng.randf_range(0.0, 3.0)
				wave_cd = maxf(wave_cd, 2.5)
				_play("Throw", 0.1, 0.8)
				_cast_spikes()
			elif not alpha and not hunting and variant == 1 and leap_cd <= 0.0 and fd > 4.0 and fd < 11.0 and rng.randf() < 0.35:
				_start_leap()
			elif not alpha and not hunting and variant == 2 and spike_cd <= 0.0 and fd > 3.0 and fd < 20.0 and rng.randf() < 0.04:
				state = "spike_cast"   # épines surgissantes sous le joueur
				t = 0.9
				spike_cd = V("bramble.v2.spike_cd") + rng.randf_range(0.0, 3.0)
				_play("Throw", 0.1, 0.8)
				_cast_spikes()
			elif not alpha and not hunting and variant == 3 and wave_cd <= 0.0 and fd < V("bramble.v3.wave_radius") * 0.8 and rng.randf() < 0.05:
				state = "wave_charge"   # onde de ronces (petite)
				t = V("bramble.v3.wave_windup")
				wave_cd = V("bramble.v3.wave_cd") + rng.randf_range(0.0, 3.0)
				_play("Idle", 0.1)
				Sfx.play_3d("equip", global_position, 0.0, 0.4)
			elif not hunting and variant != 3 and fd > ROCK_MIN and fd < ROCK_MAX and rng.randf() < 0.012:
				state = "throw"
				t = 1.6
				hit_done = false
				_play("Throw", 0.1)
			elif fd < (float(AD.V["alpha.claw_range"]) - 0.6 if alpha else 1.8):
				state = "claw"
				t = 0.9
				hit_done = false
				combo = false
				_play("Claw", 0.08)
			else:
				want = RUN * spd_k
				_play("Run")
		"claw":
			if _foe_ok():
				_face(foe.global_position, delta, 8.0)
				if not hit_done and t < 0.5:
					hit_done = true
					if foe.global_position.distance_to(global_position) < (float(AD.V["alpha.claw_range"]) if alpha else CLAW_RANGE):
						_hurt(CLAW_DMG * dmg_k)
			if t <= 0.0 and variant == 3 and not alpha and not combo and _foe_ok() and rng.randf() < V("bramble.v3.combo_chance"):
				combo = true   # écarlate : 2e coup de griffe enchaîné
				t = 0.7
				hit_done = false
				_play("Claw", 0.05, 1.3)
			elif t <= 0.0:
				# griffe donnée : il repart en courant avant de revenir (l'alpha, lui, souffle un instant)
				state = "retreat"
				t = rng.randf_range(0.5, 0.9) if alpha else rng.randf_range(1.4, 2.4)
		"retreat":
			if alpha:
				_play("Idle")
				if t <= 0.0:
					state = "chase"
				_settle(delta)
				return
			want = RUN * spd_k
			_play("Run")
			if _foe_ok():
				_face(global_position + (global_position - foe.global_position), delta, 6.0)
			if t <= 0.0:
				state = "chase"
		"throw":
			if _foe_ok():
				_face(foe.global_position, delta, 6.0)
				if not hit_done and t < 0.75:
					hit_done = true
					_throw_rock()
			if t <= 0.0:
				state = "chase"
				_play("Idle")
		"leap_charge":
			# préparation visible : il s'accroupit et rougeoie
			glow.light_energy = lerpf(glow.light_energy, 3.0, delta * 4.0)
			if _foe_ok():
				_face(foe.global_position, delta, 8.0)
			if t <= 0.0:
				state = "leap"
				t = 0.7
				leap_from = global_position
				leap_to = foe.global_position if _foe_ok() else global_position
				_play("Leap", 0.05)
		"leap":
			var k := 1.0 - clampf(t / 0.7, 0.0, 1.0)
			var p := leap_from.lerp(leap_to, k)
			global_position.x = p.x
			global_position.z = p.z
			global_position.y = _ground(p) + sin(k * PI) * 2.2
			if t <= 0.0:
				_land()
			return
		"stagger":
			if t <= 0.0 or t > 0.5:   # sécurité : jamais plus d'une demi-seconde
				state = "chase"
		"wave_charge":
			# griffes plantées au sol, il rougeoie de plus en plus : l'onde part à la fin
			glow.light_energy = lerpf(glow.light_energy, 6.0, delta * 3.0)
			model.position.y = -0.15 * size * (1.0 - clampf(t, 0.0, 1.0))
			if t <= 0.0:
				model.position.y = 0.0
				state = "retreat"
				t = 1.2
				_release_wave()
		"spike_cast":
			if _foe_ok():
				_face(foe.global_position, delta, 6.0)
			if t <= 0.0:
				state = "chase"
	# l'alpha garde une lueur rouge (on le repère dans la pénombre du donjon)
	glow.light_energy = lerpf(glow.light_energy, 1.2 if alpha else 0.0, delta * 3.0) if not state in ["leap_charge", "wave_charge"] else glow.light_energy
	speed = lerpf(speed, want, clampf(delta * 6.0, 0.0, 1.0))
	if speed > 0.05:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var step := fwd * speed * delta
		# bloqué (eau, mur de ronces du donjon) : il glisse le long de l'obstacle
		for st in [step, Vector3(step.x, 0, 0), Vector3(0, 0, step.z)]:
			var np: Vector3 = global_position + st * (1.0 if st == step else 1.4)
			if _ground(np) > stream.WATER_Y + 0.2 and _ground(np + st.normalized() * 0.5 * size) > stream.WATER_Y + 0.2:
				global_position.x = np.x
				global_position.z = np.z
				break
	_settle(delta)


func _settle(_delta: float) -> void:
	global_position.y = _ground(global_position)
	rotation.y = yaw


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
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 16.0)
		if _ground(p) > stream.WATER_Y + 0.5:
			target = p
			return
	target = home


func _start_leap() -> void:
	state = "leap_charge"
	t = 0.7
	leap_cd = LEAP_CD + rng.randf_range(0.0, 5.0)
	_play("Idle", 0.1)
	Sfx.play_3d("equip", global_position, -2.0, 0.4)


## Retombée du bond : LEAP_DMG (× niveau) si le joueur est encore à portée, onde d'épines.
func _land() -> void:
	global_position.y = _ground(global_position)
	state = "retreat"
	t = 1.5
	if _foe_ok() and foe.global_position.distance_to(global_position) < LEAP_RADIUS:
		foe.take_damage(LEAP_DMG * dmg_k, self)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.35
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.9, 0.2, 0.1, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	stream.add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.1, 0)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(8, 1, 8), 0.35)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)
	Sfx.play_3d("hit", global_position, 0.0, 0.5)


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


func V(key: String) -> float:
	return float(AD.V[key])


## Caillou lancé en cloche vers la position du joueur (sans anticipation : on peut l'esquiver).
## Ronceux épineux : volée d'épines en éventail (plus rapides, plus tendues).
func _throw_rock() -> void:
	if variant == 2 and not alpha:
		var n := int(V("bramble.v2.thorn_count"))
		for i in n:
			_launch(foe.global_position + Vector3(0, 1.0, 0), (i - (n - 1) * 0.5) * V("bramble.v2.thorn_spread"), V("bramble.v2.thorn_dmg") * dmg_k, V("bramble.v2.thorn_speed"), true)
		return
	_launch(foe.global_position + Vector3(0, 1.0, 0), 0.0, ROCK_DMG * dmg_k, ROCK_SPEED, false)


func _launch(to: Vector3, ang: float, dmg: float, spd: float, thorn: bool) -> void:
	var from := global_position + Vector3(0, 1.3, 0)
	if ang != 0.0:
		to = from + (to - from).rotated(Vector3.UP, ang)
	var rock := Rock.new()
	rock.thorn = thorn
	rock.stream = stream
	rock.foe = foe
	rock.dmg = dmg          # déjà × dégâts du niveau
	rock.src = self
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var ft := maxf(flat / spd, 0.35)
	rock.vel = Vector3((to.x - from.x) / ft, (to.y - from.y + 0.5 * 9.8 * ft * ft) / ft, (to.z - from.z) / ft)
	stream.add_child(rock)
	rock.global_position = from


# ------------------------------------------------------------------ chasse aux chats mousse
## Un chat mousse à portée (monsters.hunt_r), s'il n'y a pas de joueur à attaquer.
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


## Dégâts à la cible : le joueur (take_damage) ou un chat mousse (shot).
func _hurt(amount: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	if foe.has_method("take_damage"):
		foe.take_damage(amount, self)
	elif foe.has_method("shot"):
		foe.shot(self, amount)


# ------------------------------------------------------------------ attaques de l'alpha
func _release_wave() -> void:
	var w := Wave.new()
	w.stream = stream
	w.foe = foe if _foe_ok() else null
	w.src = self
	w.dmg = float(AD.V["alpha.wave_dmg"]) if alpha else V("bramble.v3.wave_dmg") * dmg_k
	w.max_r = float(AD.V["alpha.wave_radius"]) if alpha else V("bramble.v3.wave_radius")
	w.speed = float(AD.V["alpha.wave_speed"]) if alpha else V("bramble.v3.wave_speed")
	stream.add_child(w)
	w.global_position = Vector3(global_position.x, _ground(global_position) + 0.05, global_position.z)
	Sfx.play_3d("hit", global_position, 3.0, 0.4)


func _cast_spikes() -> void:
	if not _foe_ok():
		return
	var n := int(AD.V["alpha.spike_count"]) if alpha else 1
	for i in n:
		var c: Vector3 = foe.global_position
		if i > 0:
			var a := TAU * i / float(n - 1) + rng.randf_range(-0.5, 0.5)
			c += Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.6, 4.2)
		if _ground(c) < stream.WATER_Y + 0.2:
			continue
		var s := Spikes.new()
		s.stream = stream
		s.foe = foe
		s.src = self
		s.dmg = float(AD.V["alpha.spike_dmg"]) if alpha else V("bramble.v2.spike_dmg") * dmg_k
		s.radius = float(AD.V["alpha.spike_radius"]) if alpha else V("bramble.v2.spike_radius")
		s.delay = (float(AD.V["alpha.spike_delay"]) if alpha else V("bramble.v2.spike_delay")) + i * 0.08
		stream.add_child(s)
		s.global_position = Vector3(c.x, _ground(c) + 0.04, c.z)


## Onde de ronces : anneau d'épines qui s'étend au sol ; on l'évite en sautant au bon moment.
class Wave extends Node3D:
	var stream
	var foe: Node3D
	var src: Node
	var dmg := 18.0
	var max_r := 14.0
	var speed := 9.0
	var r := 0.6
	var hit := false
	var mm: MultiMeshInstance3D
	const N := 56
	func _ready() -> void:
		mm = MultiMeshInstance3D.new()
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.22
		cone.height = 1.1
		cone.radial_segments = 5
		cone.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.16, 0.05, 0.05)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.15, 0.05)
		mat.emission_energy_multiplier = 1.4
		cone.material = mat
		m.mesh = cone
		m.instance_count = N
		mm.multimesh = m
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)
		mm.top_level = true
	func _process(delta: float) -> void:
		r += speed * delta
		var c := global_position
		for i in N:
			var a := TAU * i / N
			var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
			var gy: float = stream.ground_y(p.x, p.z)
			var h := 0.6 + 0.4 * sin(i * 2.3)
			var low: bool = gy < stream.WATER_Y + 0.2
			mm.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (0.0 if low else h)), Vector3(p.x, gy + 0.45 * h, p.z)))
		if not hit and is_instance_valid(foe) and not foe.dead:
			var d := Vector2(foe.global_position.x - c.x, foe.global_position.z - c.z).length()
			var air: bool = foe.has_method("is_on_floor") and not foe.is_on_floor() and foe.global_position.y - stream.ground_y(foe.global_position.x, foe.global_position.z) > 0.45
			if absf(d - r) < 0.7 and not air:
				hit = true
				foe.take_damage(dmg, src)
		if r >= max_r:
			queue_free()


## Épines surgissantes : cercle rouge au sol (avertissement), puis des épines jaillissent.
class Spikes extends Node3D:
	var stream
	var foe: Node3D
	var src: Node
	var dmg := 20.0
	var radius := 1.8
	var delay := 1.1
	var no_spikes := false   # simple cercle d'avertissement (pluie de spores du champignard rouille)
	var t := 0.0
	var fired := false
	var disc: MeshInstance3D
	var dmat: StandardMaterial3D
	var spikes: Node3D
	func _ready() -> void:
		disc = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius
		cm.bottom_radius = radius
		cm.height = 0.04
		cm.radial_segments = 28
		disc.mesh = cm
		dmat = StandardMaterial3D.new()
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.albedo_color = Color(1.0, 0.12, 0.05, 0.25)
		disc.material_override = dmat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
	func _process(delta: float) -> void:
		t += delta
		if not fired:
			var k := clampf(t / delay, 0.0, 1.0)
			dmat.albedo_color.a = 0.2 + 0.45 * k + 0.15 * sin(t * 18.0)
			if t >= delay:
				_fire()
			return
		var e := t - delay
		spikes.scale = Vector3.ONE * clampf(e / 0.08, 0.05, 1.0) * (1.0 if e < 0.6 else maxf(0.01, 1.0 - (e - 0.6) / 0.3))
		dmat.albedo_color.a = maxf(0.0, 0.6 - e)
		if e > 0.9:
			queue_free()
	func _fire() -> void:
		fired = true
		spikes = Node3D.new()
		add_child(spikes)
		if no_spikes:
			return
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.14, 0.05, 0.05)
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.1, 0.04)
		mat.emission_energy_multiplier = 1.0
		for i in 9:
			var mi := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.2
			cone.height = 1.7
			cone.radial_segments = 5
			cone.rings = 1
			mi.mesh = cone
			mi.material_override = mat
			var a := TAU * i / 9.0
			var rr := 0.0 if i == 0 else radius * 0.6
			mi.position = Vector3(cos(a) * rr, 0.8, sin(a) * rr)
			mi.rotation = Vector3(sin(a) * 0.3 * (1 if i else 0), 0, cos(a) * 0.3 * (1 if i else 0))
			spikes.add_child(mi)
		Sfx.play_3d("hit", global_position, -2.0, 0.6)
		if is_instance_valid(foe) and not foe.dead:
			var d := Vector2(foe.global_position.x - global_position.x, foe.global_position.z - global_position.z).length()
			if d < radius + 0.3:
				foe.take_damage(dmg, src)


class Rock extends Node3D:
	var stream
	var foe: Node3D
	var vel := Vector3.ZERO
	var dmg := 5.0
	var src: Node = null
	var life := 4.0
	var thorn := false     # épine (ronceux épineux) au lieu d'un caillou
	func _ready() -> void:
		if thorn:
			var ti := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.07
			cone.height = 0.55
			cone.radial_segments = 5
			cone.rings = 1
			ti.mesh = cone
			ti.rotation.x = -PI * 0.5
			var tm := StandardMaterial3D.new()
			tm.albedo_color = Color(0.3, 0.15, 0.45)
			tm.emission_enabled = true
			tm.emission = Color(0.6, 0.3, 1.0)
			tm.emission_energy_multiplier = 1.2
			ti.material_override = tm
			add_child(ti)
			return
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.24
		sm.radial_segments = 7
		sm.rings = 4
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.33, 0.38)
		m.roughness = 1.0
		mi.material_override = m
		add_child(mi)
	func _process(delta: float) -> void:
		life -= delta
		vel.y -= 9.8 * delta
		global_position += vel * delta
		if thorn:
			if vel.length() > 0.1:
				look_at(global_position + vel, Vector3.UP)
		else:
			rotate_x(delta * 9.0)
		if is_instance_valid(foe) and not foe.dead and foe.global_position.distance_to(global_position - Vector3(0, 1.0, 0)) < 0.9:
			foe.take_damage(dmg, src)
			queue_free()
			return
		if life <= 0.0 or global_position.y < stream.ground_y(global_position.x, global_position.z):
			queue_free()


## Équipement déjà possédé (il ne tombe qu'une fois).
func _is_owned_equip(_by: Node, _item: String) -> bool:
	return false   # plusieurs exemplaires autorisés (chacun son niveau)


## Pris au filet (nets.gd) : pas de butin ni d'expérience ; il rapetisse et disparaît.
func captured() -> void:
	if dead:
		return
	dead = true
	remove_from_group("capturable")
	remove_from_group("creature_hostile")
	if glow:
		glow.light_energy = 0.0
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)

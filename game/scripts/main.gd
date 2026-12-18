extends Node3D
## Scène de jeu : construit la plaine, les arbres, la sphère, et gère les 10 vagues.

const Mats = preload("res://scripts/mats.gd")
const Chal = preload("res://scripts/challenges.gd")
const Nature = preload("res://scripts/nature.gd")
const Volcanic = preload("res://scripts/volcanic.gd")
const PlayerScript = preload("res://scripts/player.gd")
const ZombieScript = preload("res://scripts/zombie.gd")
const TreeScript = preload("res://scripts/tree.gd")
const OrbScript = preload("res://scripts/orb.gd")
const StructureScript = preload("res://scripts/structure.gd")
const RockScript = preload("res://scripts/rock.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const HudScript = preload("res://scripts/hud.gd")
const HudGroup = preload("res://scripts/hud_group.gd")
const RouterScript = preload("res://scripts/input_router.gd")
const DropScript = preload("res://scripts/resource_drop.gd")
const ChestScript = preload("res://scripts/chest.gd")
const TitanScript = preload("res://scripts/titan.gd")
const SkyTitanScript = preload("res://scripts/sky_titan.gd")
const CloudResScript = preload("res://scripts/cloud_res.gd")
const CHESTS_PER_ZONE := 2

const MAP_RADIUS := 70.0
## Monde ouvert (mode aventure) : grande forêt carrée de 3,6 km de côté (9 fois la surface de la
## v1), générée par morceaux autour des joueurs (world_stream.gd).
const WORLD_SIZE := 3600.0
const WORLD_RADIUS := 1760.0
const WorldStream = preload("res://scripts/world_stream.gd")
const Pois = preload("res://scripts/pois.gd")
var stream: Node3D
var ground_mat: Material
var book: Node3D                 # livre posé devant la stèle (monde ouvert)
var homestead: Node3D            # table de création + enclos près de la sphère (homestead.gd)
var companion_follow: Node3D     # compagnon équipé qui suit le joueur 1 (companion_follow.gd)
var discovered := {}             # lieux déjà annoncés
var waypoint = null              # aventure : repère posé sur la carte (Vector3) ou null
var harvested := {}              # aventure : élément récolté (harvest_node.gd key) -> heure de repousse (temps réel)
var waypoint_node: Node = null
var guide_node   # guide.gd (SUIVI + des quêtes)
var petting := {}                # joueur -> {c : chat mousse, t : temps écoulé}
const AD = preload("res://scripts/adventure_data.gd")   # classeur de l'aventure
const PET_TIME: float = AD.V["player.pet_time"]            # durée d'une caresse (s)
const WORLD_RESPAWN_TIME: float = AD.V["player.respawn_time"]  # aventure : délai avant le réveil à la stèle
const SaveGame = preload("res://scripts/save_game.gd")
const QuestScript = preload("res://scripts/quest.gd")
const JobsS = preload("res://scripts/jobs.gd")
var quest: Node = null
var scripted_death := false   # mort scénarisée (antre du loup, 1re rencontre) : ni potion ni pénalité
var dungeon_ctl: Node = null   # donjon « Domaine de la ronce » (dungeon.gd)
var autosave_t := 0.0
const LECTERN_YAW := 0.0         # orientation du lutrin (le livre face au joueur qui arrive)
var world := false
const SPAWN_RADIUS := 63.0
const TOTAL_WAVES := 10
## Équilibrage des vagues, des temps et des zones : classeur d'équilibrage (onglets « Vagues et temps »,
## « Squelettes », « Zones et récolte »), via balance_data.gd.
const Bal = preload("res://scripts/balance_data.gd")
const WV: Dictionary = Bal.DATA["waves"]
const EN: Dictionary = Bal.DATA["enemies"]
const ZN: Dictionary = Bal.DATA["zones"]
const RESPAWN_TIME := 5.0
const TREE_COUNT := 140
# Zone 2 (biome des érables), débloquée après les 10 vagues de la 1re sphère
const ZONE2_CENTER := Vector3(0, 0, -160)
const ZONE2_RADIUS := 58.0
const CORRIDOR_HALF := 7.0
const CORRIDOR_Z := Vector2(-104.0, -66.0)   # z min / z max du couloir
const ZONE2_TREE_COUNT := 95
const PICKUPS_PER_ZONE := 30
# Zone volcanique (à l'ouest de la zone 2) : titan de lave, puis 3e sphère au même endroit
const ZONE3_CENTER := Vector3(-170, 0, -160)
const ZONE3_RADIUS := 58.0
const CORRIDOR2_HALF := 7.0
const CORRIDOR2_X := Vector2(-116.0, -54.0)   # x min / x max du couloir zone 2 -> zone 3 (le long de z = -160)
const ZONE3_TREE_COUNT := 60
const BOSS_TRAVEL_TIME: float = WV["boss_travel_time"]              # temps pour rejoindre le titan (zone 2 -> volcan) ou le colosse (volcan -> nuages)
const ZONE4_TIME: float = WV["zone4_time"]                    # titan vaincu -> défense de la 3e sphère
# Zone céleste (après la 3e sphère) : île de nuages en hauteur, au nord du volcan, reliée par
# un escalier de nuages en spirale puis une passerelle. 4e sphère au centre.
const SKY_Y := 32.0                         # sol de l'île (multiple de 4 : grille de construction)
const SKY_CENTER := Vector3(-170, 32, -290)
const SKY_RADIUS := 50.0
const STAIR_CENTER := Vector3(-170, 0, -205) # axe de l'escalier en spirale (dans la zone volcanique)
const STAIR_RADIUS := 9.0
const BRIDGE_Z := Vector2(-246.0, -212.0)    # passerelle : z min / z max (x = -170)
const BRIDGE_HALF := 2.5
const SKY_TIME: float = WV["sky_time"]                      # colosse vaincu -> défense de la 4e sphère (3 min)
const CLOUD_GROUND: int = int(ZN["clouds"]["ground"])
const CLOUD_AIR: int = int(ZN["clouds"]["air"])
const MAGIC_PER_ZONE := 4                    # arbres magiques et rochers magiques par zone
const LAVA_DPS := 16.0
## Les sphères sont au centre d'une case de construction (grille de 4 m) :
## un sol posé au pied de la sphère la centre, et 4 murs suffisent à l'entourer.
const ORB_OFFSET := Vector3(2, 0, 2)


## Centre de la case de construction (grille de 4 m, cases centrées sur 2 + 4k) la plus proche d'un point
## décalé de ORB_OFFSET : la sphère est toujours au milieu d'un sol, jamais au croisement de murs.
static func orb_cell(center: Vector3) -> Vector3:
	var p := center + ORB_OFFSET
	return Vector3((floorf(p.x / 4.0) + 0.5) * 4.0, p.y, (floorf(p.z / 4.0) + 0.5) * 4.0)

const GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D ash_tex : source_color, filter_linear_mipmap, repeat_enable;   // sol de cendre (OpenArt)
uniform bool world_mode = false;   // monde ouvert : forêt partout (pas de zone 2 ni de volcan)
uniform float z2_x0 = 1e9;         // monde ouvert : au-delà (x), terres de braise de la zone 2 (sol volcanique)
varying vec3 wpos;
varying vec3 wnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// monde ouvert : distance aux sentiers (mêmes courbes que world_stream.gd)
float path_dist(vec3 p) {
	float d = abs(p.z - 60.0 * sin(p.x * 0.008) - 25.0 * sin(p.x * 0.021 + 2.0)) - 3.2;
	d = min(d, abs(p.x - 70.0 * sin(p.z * 0.007 + 1.0)) - 2.8);
	d = min(d, abs(p.z - 900.0 - 80.0 * sin(p.x * 0.005 + 0.7)) - 2.5);
	d = min(d, abs(p.x + 1000.0 - 90.0 * sin(p.z * 0.006 + 2.1)) - 2.5);
	return d;
}
void fragment() {
	float n = noise(wpos.xz * 0.05) * 0.55 + noise(wpos.xz * 0.3) * 0.3 + noise(wpos.xz * 2.0) * 0.15;
	vec3 grass = mix(vec3(0.03, 0.10, 0.10), vec3(0.08, 0.22, 0.18), n);
	float r = length(wpos.xz);
	float dirt_n = noise(wpos.xz * 0.8) * 1.5;
	vec3 dirt = mix(vec3(0.14, 0.11, 0.15), vec3(0.22, 0.17, 0.20), noise(wpos.xz * 3.0));
	// biome 2 (érables) : sol mauve autour de la 2e sphère
	vec2 c2 = vec2(0.0, -160.0);
	float r2 = length(wpos.xz - c2);
	float b2 = world_mode ? 0.0 : smoothstep(72.0, 58.0, r2 + noise(wpos.xz * 0.1) * 8.0);
	vec3 grass2 = mix(vec3(0.12, 0.04, 0.10), vec3(0.26, 0.10, 0.20), n);
	grass = mix(grass, grass2, b2);
	// biome 3 (volcan) : basalte sombre parcouru de fissures de lave
	vec2 c3 = vec2(-170.0, -160.0);
	float r3 = length(wpos.xz - c3);
	float b3 = world_mode ? step(z2_x0, wpos.x) : smoothstep(74.0, 56.0, r3 + noise(wpos.xz * 0.1) * 8.0);
	// cendre volcanique peinte (texture OpenArt), deux échelles mélangées pour casser la répétition
	vec3 ash_a = texture(ash_tex, wpos.xz / 9.0).rgb;
	vec3 ash_b = texture(ash_tex, wpos.zx / 23.0 + vec2(0.37, 0.61)).rgb;
	vec3 basalt = mix(ash_a, ash_b, 0.35 * smoothstep(0.3, 0.7, noise(wpos.xz * 0.04)));
	float ash_glow = smoothstep(0.25, 0.45, ash_a.r - ash_a.b);   // cendre volcanique gris-violet
	float crack = smoothstep(0.008, 0.0, abs(noise(wpos.xz * 0.32) - 0.5)) * smoothstep(0.55, 0.75, noise(wpos.xz * 0.07));
	grass = mix(grass, basalt, b3);
	dirt = mix(dirt, basalt * 0.85, b3);
	r = min(min(r, r2), r3);
	ALBEDO = mix(dirt, grass, smoothstep(4.5, 7.0, r + dirt_n));
	if (world_mode && wpos.x > z2_x0) {
		// zone 2 : roche plus sombre sur les pentes raides
		float slope2 = 1.0 - clamp(normalize(wnrm).y, 0.0, 1.0);
		ALBEDO = mix(ALBEDO, vec3(0.06, 0.05, 0.055), smoothstep(0.3, 0.5, slope2) * 0.7);
	} else if (world_mode) {
		// sentiers de terre battue
		float pd = path_dist(wpos) + (noise(wpos.xz * 0.6) - 0.5) * 1.6;
		ALBEDO = mix(dirt * 1.1, ALBEDO, smoothstep(-0.5, 1.2, pd));
		// roche sur les pentes raides et en montagne
		float slope = 1.0 - clamp(normalize(wnrm).y, 0.0, 1.0);
		vec3 rock = mix(vec3(0.15, 0.14, 0.21), vec3(0.30, 0.28, 0.38), noise(wpos.xz * 0.4 + wpos.y * 0.2));
		float rk = smoothstep(0.22, 0.38, slope + (noise(wpos.xz * 0.2) - 0.5) * 0.12);
		rk = max(rk, smoothstep(26.0, 40.0, wpos.y + noise(wpos.xz * 0.05) * 8.0) * 0.8);
		ALBEDO = mix(ALBEDO, rock, rk);
		// berges : vase sombre au bord de l'eau
		float shore = smoothstep(-1.2, -2.1, wpos.y + (noise(wpos.xz * 0.5) - 0.5) * 0.3);
		ALBEDO = mix(ALBEDO, vec3(0.10, 0.09, 0.08), shore * 0.85);
	}
	// volcan : petites fissures incandescentes de la texture
	EMISSION = vec3(1.0, 0.35, 0.05) * ash_glow * b3 * (0.9 + 0.4 * sin(TIME * 1.7 + wpos.x * 0.3));
	ROUGHNESS = 1.0;
}
"""

const LAVA_SHADER_OLD := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wp.xz * 0.8 + vec2(TIME * 0.15, TIME * 0.1)) * 0.6 + noise(wp.xz * 2.2 - TIME * 0.2) * 0.4;
	vec3 c = mix(vec3(0.55, 0.06, 0.0), vec3(1.0, 0.55, 0.08), smoothstep(0.3, 0.8, n));
	ALBEDO = c * 1.6;
}
"""

const CLOUD_GROUND_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
// « hauteur » du nuage : gros bourrelets arrondis + petites boules, qui dérivent lentement
float puffy(vec2 p) {
	vec2 w = vec2(fbm(p * 0.6 + TIME * 0.015), fbm(p * 0.6 + vec2(5.2, 1.3) - TIME * 0.012));
	float big = fbm(p * 0.55 + w * 1.4);
	float balls = 1.0 - abs(noise(p * 2.2 + w * 2.0) * 2.0 - 1.0);
	return big * 0.75 + balls * balls * 0.35;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * 0.16;
	float h = puffy(p);
	float e = 0.05;
	float hx = puffy(p + vec2(e, 0.0));
	float hz = puffy(p + vec2(0.0, e));
	// relief simulé : la normale suit les bosses du nuage
	vec3 n = normalize(vec3(-(hx - h) / e * 0.9, 1.0, -(hz - h) / e * 0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 hollow = vec3(0.52, 0.58, 0.82);   // creux bleutés / lavande
	vec3 top = vec3(0.98, 0.97, 1.0);
	vec3 c = mix(hollow, top, smoothstep(0.32, 0.78, h));
	c = mix(c, vec3(1.0, 0.95, 0.9), smoothstep(0.7, 0.95, h) * 0.35);   // reflets chauds sur les sommets
	ALBEDO = c;
	EMISSION = vec3(0.06, 0.07, 0.11) * (0.5 + h);
	ROUGHNESS = 1.0;
}
"""

const SKY_SHADER := """
shader_type sky;
uniform vec3 top_col : source_color = vec3(0.07, 0.07, 0.22);
uniform vec3 mid_col : source_color = vec3(0.38, 0.26, 0.55);
uniform vec3 hor_col : source_color = vec3(1.0, 0.60, 0.42);
uniform vec3 glow_col : source_color = vec3(1.0, 0.72, 0.42);
uniform float night = 0.0;   // Combe des loups (zone_mood.gd) : plus d'étoiles, lune
uniform float sun_halo = 1.0;   // halo autour du soleil (classeur light.sun_halo : moins = moins aveuglant)
uniform float sun_disc = 1.0;   // disque du soleil (classeur light.sun_disc)
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c = mix(hor_col, mid_col, smoothstep(0.0, 0.22, y));
	c = mix(c, top_col, smoothstep(0.18, 0.65, y));
	if (y < 0.0) {
		c = mix(hor_col * 0.7, vec3(0.06, 0.06, 0.16), smoothstep(0.0, -0.25, y));
	}
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += glow_col * ((pow(sd, 6.0) * 0.5 + pow(sd, 60.0) * 0.8) * sun_halo + pow(sd, 900.0) * 6.0 * sun_disc);
	if (!AT_CUBEMAP_PASS) {
		vec3 cell = floor(d * 260.0);
		float h = hash(cell);
		float star = step(0.9965 - 0.006 * night, h) * smoothstep(0.12 - 0.1 * night, 0.5 - 0.3 * night, y);
		c += vec3(0.9, 0.9, 1.0) * star * (0.5 + 0.5 * sin(TIME * 2.0 + h * 80.0)) * (1.0 + 1.5 * night);
		// lune : disque pâle haut dans le ciel, à l'opposé du soleil couchant
		vec3 md = normalize(vec3(0.35, 0.55, 0.75));
		float mdot = dot(d, md);
		c += vec3(0.85, 0.9, 1.0) * night * (smoothstep(0.9985, 0.9989, mdot) * 1.6 + pow(max(mdot, 0.0), 40.0) * 0.25);
	}
	COLOR = c;
}
"""

const STORM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(0.25, 0.55, 1.0, 1.0);
uniform float gap = 0.0;   // ouverture du couloir vers la zone 2
uniform float gap2 = 0.0;  // ouverture du couloir zone 2 -> zone volcanique
varying float h;
varying vec3 wp;
void vertex() { h = VERTEX.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (gap > 0.0 && abs(wp.x) < gap && wp.z < -60.0 && wp.z > -108.0) { discard; }
	if (gap2 > 0.0 && abs(wp.z + 160.0) < gap2 && wp.x < -50.0 && wp.x > -120.0) { discard; }
	float stripes = 0.5 + 0.5 * sin(UV.x * 500.0 + h * 1.5 - TIME * 2.0);
	float fade = smoothstep(6.0, -15.0, h);
	ALBEDO = color.rgb * (0.08 + 0.12 * stripes) * fade;
	ALPHA = fade;
}
"""

var player                 # joueur 1 (raccourci)
var players: Array = []    # joueurs (1 ou 2, écran scindé)
var huds: Array = []
var views: Array = []      # par joueur : {container, viewport, camera}
var view_root: Control
var router
var orb
var hud
var structures := {}
var obstacle_pos: Array[Vector3] = []
var obstacle_rad: Array[float] = []
var zombie_cache: Array[Node] = []
var rocks: Array[Node3D] = []
var zone := 1                 # sphère défendue : 1 puis 2
var zone2_unlocked := false
var orb1
var orb2
var orb_z2: Node3D              # monde ouvert : sphère de la zone 2 (terres de braise)
var orb_echo: Node3D            # monde ouvert : Sphère des échos (forêt, Le chant des sphères ; endormie avant l'éveil)
const EchoQ = preload("res://scripts/echo_quest.gd")
var orb2_beacon: Node3D   # colonne de lumière vers l'objectif suivant
var orb3
var zone3_unlocked := false
var zone3_blockers: Array[Node] = []
var titan
var lava_pools: Array = []   # [position, rayon]
var world_env: Environment
var sun_light: DirectionalLight3D
var embers: CPUParticles3D
var ash: CPUParticles3D
var sky_unlocked := false
var orb4
var angels_left := 0   # anges squelettes (4e sphère seulement, 3 maximum)
# défense sans fin (après la 4e sphère)
const ENDLESS_PREP := 60.0
const ENDLESS_START_LEVEL: int = int(WV["endless"]["start_level"])
const ENDLESS_LEVEL_EVERY: float = WV["endless"]["level_every"]
var endless_t := 0.0                 # temps tenu
var defense_t := 0.0                 # temps depuis le début du mini-jeu (défi hebdo « 4 défenses en moins de X min »)
var _endless_noted := 0              # paliers de 5 min déjà notés pour les défis hebdomadaires
var endless_spawn_t := 0.0
var endless_boss_t := 0.0
var endless_dir_t := 0.0
var storm_mats: Array[ShaderMaterial] = []
var zone2_blockers: Array[Node] = []   # forêt et pics qui occupent la zone 2 avant son ouverture
var spires: Array[Node3D] = []
var fireflies: CPUParticles3D
var high := true
var tracer_mat: StandardMaterial3D

var state := "idle"   # idle, break, wave, explore (sphère suivante), to_boss, boss, free (tout fini), lost
var wave := 0
var to_spawn := 0
var bosses_left := 0
var archers_left := 0   # archers (3e sphère seulement)
var wave_levels: Array = []   # niveaux des squelettes restant à faire apparaître
var spawn_timer := 0.0
var spawn_interval := 1.0
var countdown := 0.0
var carry_time := 0.0   # temps de préparation non utilisé, reporté à la pause suivante
const START_TIME: float = WV["start_time"]      # mode classique : la défense démarre seule au bout de 3 min
const ZONE2_TIME: float = WV["zone2_time"]      # temps entre les 2 sphères (+ report éventuel)
const CARRY_RATIO: float = WV["carry_ratio"]       # part du temps restant reportée quand on lance la vague en avance
const REVIVE_INVULN := 5.0
const OUT_WAIT_BASE: float = WV["out_wait_base"]     # sans vie : attente de base, +2 s à chaque nouvelle mort
const OUT_WAIT_STEP: float = WV["out_wait_step"]
const OUT_RESPAWN_DIST := 25.0
var rifle_craftable := false
var respawn_t := 0.0
var spawn_angles: Array[float] = []
var spawn_markers: Array[Node3D] = []
var orb_alert_t := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	get_tree().paused = false
	high = Settings.high_quality
	world = Settings.world_mode
	tracer_mat = StandardMaterial3D.new()
	tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer_mat.albedo_color = Color(1.0, 0.9, 0.5)
	tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_build_environment()
	_build_ground()
	if world:
		_build_world_forest()
	else:
		_build_storm_wall()
		_build_scenery()
		_spawn_trees()
		rebuild_obstacles()
		# Rochers (récoltables à partir de la vague 5), placés à l'écart des arbres
		for i in 34:
			spawn_rock(_random_free_spot(12.0))
			rebuild_obstacles()
		_spawn_magic(1)

	orb = OrbScript.new()
	orb.position = ORB_OFFSET
	add_child(orb)
	orb.damaged.connect(_on_orb_damaged)
	orb.destroyed.connect(_on_orb_destroyed)
	orb1 = orb

	# Rendu par « vues » (une par joueur) qui partagent le même monde 3D ;
	# la fenêtre principale n'affiche plus la 3D elle-même.
	process_priority = 100       # après les joueurs : caméras synchronisées sans décalage
	get_viewport().disable_3d = true
	GameInput.set_builtin_ui_nav(false)
	hud = HudGroup.new()
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	view_root = Control.new()
	view_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view_root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(view_root)
	if Settings.coop:
		var pads := Input.get_connected_joypads()
		if pads.size() >= 2:
			add_player(true, pads[0])
			add_player(false, pads[1])
		elif pads.size() == 1:
			add_player(true, -1)
			add_player(false, pads[0])
		else:
			add_player(true, -2)
			hud.show_notice("Branche une manette pour le joueur 2,\npuis appuie sur Start pour le faire entrer.", 6.0)
	else:
		add_player(true, -2)
	player = players[0]
	router = RouterScript.new()
	router.main = self
	add_child(router)

	if world:
		_start_world()
		return
	for i in PICKUPS_PER_ZONE:
		spawn_pickup(1)
	for i in CHESTS_PER_ZONE:
		_spawn_chest(Vector3.ZERO, MAP_RADIUS, false, 1)

	refresh_mouse()
	countdown = START_TIME
	Music.play_region("game", music_region())
	if Settings.test_mode:
		hud.show_notice("MODE TEST : toutes les armes (inventaire pour choisir les 2 équipées)\net ressources illimitées.", 6.0)
	hud.show_center("ZONE ZÉRO", "Coupe du bois (2), construis (3), puis active la sphère (E)", 4.0)


# ------------------------------------------------------------------ monde ouvert

## Grande forêt du monde ouvert : bois denses, clairières, sentiers dégagés, quelques arbres morts
## bleutés et des pics rocheux à l'horizon. Rien d'autre pour l'instant (ni ennemis, ni coffres).
func _build_world_forest() -> void:
	stream = WorldStream.new()
	stream.size = WORLD_SIZE
	stream.high = high
	stream.clear_center = ORB_OFFSET
	stream.ground_mat = ground_mat
	add_child(stream)
	stream.preload_around(ORB_OFFSET)
	_build_fireflies_only()


## Le Livre des Sphères : posé ouvert sur un lutrin de pierre devant la stèle, avec une lueur douce.
func _build_book() -> void:
	book = Node3D.new()
	book.position = orb.global_position + Vector3(0, 0, 3.4)
	add_child(book)
	# lutrin de pierre runique et livre ouvert (modèle Meshy, assets/props/lectern.glb)
	Pois._prop(book, "lectern", Vector3.ZERO, LECTERN_YAW, 1.0)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.85, 0.55)
	li.light_energy = 1.0
	li.omni_range = 3.0
	li.position = Vector3(0, 1.6, 0.3)
	book.add_child(li)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	book.add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, 1.1, 0.6)
	cs.shape = bs
	cs.position.y = 0.55
	body.add_child(cs)


## Monde ouvert : annonce chaque lieu remarquable la première fois qu'on s'en approche.
## PNJ ou autel (groupe npc_talk) à portée de ce joueur, le plus proche ; null sinon.
func _npc_near(p) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for n in get_tree().get_nodes_in_group("npc_talk"):
		var d: float = (n as Node3D).global_position.distance_to(p.global_position)
		if d < float(n.reach()) and d < bd:
			bd = d
			best = n
	return best


func _check_discoveries() -> void:
	for poi in Pois.LIST:
		if discovered.has(poi["id"]) or poi.get("silent", false):
			continue
		var c: Vector3 = poi["pos"]
		for p in players:
			if Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length() < poi["r"] + 18.0:
				discovered[poi["id"]] = true
				hud.show_center(poi["name"], poi["sub"], 4.0)
				Sfx.play("equip", -6.0)
				break


## Quêtes des habitants : un repère lumineux (quest_spot.gd) par lieu à examiner tant que la quête est en cours.
var _quest_spots := {}
var _quest_spot_t := 0.0
func _update_quest_spots(delta: float) -> void:
	_quest_spot_t -= delta
	if _quest_spot_t > 0.0:
		return
	_quest_spot_t = 0.5
	var NQ = load("res://scripts/npc_quests.gd")
	var want := {}
	for s in NQ.active_spots():
		if s["type"] != "lair" and s["type"] != "echo_orb":   # l'antre a sa porte, la Sphère des échos est là : repère seulement sur la carte
			want[s["id"]] = s
	for id in _quest_spots.keys():
		if not want.has(id) or not is_instance_valid(_quest_spots[id]):
			if is_instance_valid(_quest_spots[id]):
				_quest_spots[id].queue_free()
			_quest_spots.erase(id)
	for id in want:
		if _quest_spots.has(id):
			continue
		var s: Dictionary = want[id]
		var pos: Vector3 = s["pos"]
		var n: Node3D = load("res://scripts/quest_spot.gd").new()
		n.setup(id, String(s["type"]))
		add_child(n)
		n.global_position = Vector3(pos.x, stream.height_at(pos.x, pos.z), pos.z)
		_quest_spots[id] = n


# ------------------------------------------------------------------ zone 2 (terres de braise)

## Vrai si la position est dans la zone 2 (monde ouvert).
func in_zone2(pos: Vector3) -> bool:
	return world and stream != null and WorldStream.in_zone2(pos.x)


## E / X sur la Sphère des échos endormie : message, ou éveil (étape 3 du Chant des sphères).
func _touch_echo_orb(p) -> void:
	var txt := EchoQ.touch_dormant_orb()
	if Settings.echo_awake:
		orb_echo.dormant = false
		orb = orb_echo
		Sfx.play("orb_hit", -2.0, 0.6)
		Sfx.play("coin", -2.0, 0.9)
		spawn_impact(orb_echo.global_position + Vector3.UP * 1.8, Vector3.UP, Color(1.0, 0.8, 0.35), 40, 2.5)
		p.hud.show_center(EchoQ.orb_name(), txt + "\n\nProchaine étape : forger l'ONDE DE CHOC (E / X sur la sphère).", 9.0)
		SaveGame.save(self)
	else:
		p.hud.show_center(EchoQ.orb_name(), txt, 5.0)


## Voyage d'une zone à l'autre (bouton VOYAGER de la sphère, ou la FAILLE DE BRAISE de la quête).
## Tous les joueurs suivent ; la sphère « courante » (réapparition, menu) devient celle de la zone d'arrivée.
func travel_zone(z: int, p, via_quest := false) -> void:
	if not world or (z == 2 and not via_quest and not Settings.zone2_unlocked):
		return
	if z == 3 and (orb_echo == null or not Settings.echo_awake):
		return
	var o: Node3D = orb_z2 if z == 2 else (orb_echo if z == 3 else orb1)
	stream.preload_around(o.global_position)
	for i in players.size():
		var pl = players[i]
		var spot: Vector3 = o.global_position + Vector3(1.2 + i * 1.5, 0.0, 6.0)
		pl.global_position = Vector3(spot.x, stream.height_at(spot.x, spot.z) + 0.3, spot.z)
		pl.velocity = Vector3.ZERO
		pl.rotation.y = atan2(pl.global_position.x - o.global_position.x, pl.global_position.z - o.global_position.z)
	orb = o
	Sfx.play("equip", -4.0)
	if z == 2 and via_quest:
		load("res://scripts/npc_quests.gd").arrived_zone2(p)
		hud.show_center("LES TERRES DE BRAISE", "Quête terminée : L'APPEL DE LA BRAISE\nLa sphère peut désormais te faire voyager entre la forêt et la zone 2 (VOYAGER).", 7.0)
	elif z == 2:
		hud.show_center("LES TERRES DE BRAISE", "Zone 2 · monstres de niveau %d à %d" % [int(AD.V["z2.lv_min"]), int(AD.V["z2.lv_max"])], 4.0)
	elif z == 3:
		hud.show_center(EchoQ.orb_name(), "Tu arrives à la Sphère des échos", 3.0)
	else:
		hud.show_center("LA FORÊT", "Retour à la sphère de la forêt", 3.0)
	Music.play_region("game", "volcano" if z == 2 else "")
	SaveGame.save(self)


var _z2_now := false
var _lava_t := 0.0
## Chaque image (monde ouvert) : sphère courante selon la zone du joueur 1, ambiance volcanique, dégâts de la lave.
func _update_zone2(delta: float) -> void:
	if orb_z2 == null:
		return
	var z2 := in_zone2(player.global_position)
	var want: Node3D = orb_z2 if z2 else orb1
	if orb_echo:   # forêt : la sphère courante est la plus proche (Sphère des échos une fois éveillée)
		orb_echo.dormant = not Settings.echo_awake
		if not z2 and Settings.echo_awake and player.global_position.distance_to(orb_echo.global_position) < player.global_position.distance_to(orb1.global_position):
			want = orb_echo
	if orb != want:
		orb = want
	if z2 != _z2_now:
		_z2_now = z2
		Music.play_region("game", "volcano" if z2 else "")
	_world_biome(z2, delta)
	_lava_t -= delta
	if _lava_t > 0.0:
		return
	_lava_t = 0.5
	for pl in players:
		if pl.dead or not in_zone2(pl.global_position):
			continue
		if stream.ground_y(pl.global_position.x, pl.global_position.z) < WorldStream.WATER_Y + 0.05 \
				and pl.global_position.y < WorldStream.WATER_Y + 0.8:
			pl.take_damage(float(AD.V["z2.lava_dps"]) * 0.5)


## Ambiance de la zone 2 : brouillard rougeoyant, braises et cendres autour du joueur (au lieu des lucioles).
## Forêt : ambiances propres à certaines zones (zone_mood.gd) : nuit de la Combe des loups, brume du Bois
## tortueux, lumière violette de la zone aux champignons ; mélangées selon la distance aux bordures.
var _biome_base := {}
var _mood_w := {}          # poids lissés des ambiances de zone
var _mood_t := 0.0
var _mood_goal := {}
var mood_fx := {}          # particules d'ambiance : "wisps" (Bois tortueux), "spores" (champignons)
const ZoneMood = preload("res://scripts/zone_mood.gd")
func _world_biome(z2: bool, delta: float) -> void:
	if world_env == null or (dungeon_ctl and dungeon_ctl.active):
		return   # donjon : son ambiance (dungeon.gd _set_mood) ne doit pas être écrasée
	var skm: ShaderMaterial = world_env.sky.sky_material if world_env.sky else null
	if _biome_base.is_empty():
		_biome_base = {"fog": world_env.fog_light_color, "amb": world_env.ambient_light_color, "dens": world_env.fog_density,
			"amb_e": world_env.ambient_light_energy, "exposure": world_env.tonemap_exposure, "sat": world_env.adjustment_saturation,
			"sun": sun_light.light_energy if sun_light else 1.6, "sun_col": sun_light.light_color if sun_light else Color.WHITE}
		# couleurs par défaut du shader du ciel (SKY_SHADER ; get_shader_parameter ne les renvoie pas)
		_biome_base.merge({"sky_top": Color(0.07, 0.07, 0.22), "sky_mid": Color(0.38, 0.26, 0.55), "sky_hor": Color(1.0, 0.6, 0.42),
			"sky_glow": Color(1.0, 0.72, 0.42), "sky_aff": world_env.fog_sky_affect})
	# poids visés (recalculés 4 fois par seconde), puis lissés
	_mood_t -= delta
	if _mood_t <= 0.0:
		_mood_t = 0.25
		_mood_goal = {} if z2 else ZoneMood.weights(player.global_position.x, player.global_position.z)
	for zid in ZoneMood.IDS:
		var w := move_toward(float(_mood_w.get(zid, 0.0)), float(_mood_goal.get(zid, 0.0)), delta * 0.35)
		_mood_w[zid] = w
	var fog: Color = _biome_base["fog"]
	var amb: Color = _biome_base["amb"]
	var dens: float = _biome_base["dens"]
	var amb_e: float = _biome_base["amb_e"]
	var expo: float = _biome_base["exposure"]
	var sat: float = _biome_base["sat"]
	var sun_e: float = _biome_base["sun"]
	var sun_c: Color = _biome_base["sun_col"]
	var sky := {}
	for u in ["sky_top", "sky_mid", "sky_hor", "sky_glow"]:
		if _biome_base.has(u) and _biome_base[u] != null:
			sky[u] = _biome_base[u]
	var sky_aff: float = _biome_base["sky_aff"]
	var night := 0.0
	for zid in ZoneMood.IDS:
		var w: float = _mood_w[zid]
		if w <= 0.0:
			continue
		var md: Dictionary = ZoneMood.MOODS[zid]
		if zid == "wolf_den":
			w *= clampf(ZoneMood.v("mood.wolf_den.night", 1.0), 0.0, 1.0)
			night = maxf(night, w)
		fog = fog.lerp(md["fog"], w)
		amb = amb.lerp(md["amb"], w)
		var dm: float = md["dens"] if float(md["dens"]) > 0.0 else ZoneMood.v("mood.twisted_wood.fog", 3.5)
		dens = lerpf(dens, float(_biome_base["dens"]) * dm, w)
		amb_e = lerpf(amb_e, ZoneMood.v("mood.%s.ambient" % zid, md["amb_e"]), w)   # classeur : lumière dans l'ombre
		expo = lerpf(expo, ZoneMood.v("mood.%s.exposure" % zid, md["exposure"]), w)
		sat = lerpf(sat, md["sat"], w)
		sun_e = lerpf(sun_e, md["sun"], w)
		sun_c = sun_c.lerp(md["sun_col"], w)
		sky_aff = lerpf(sky_aff, md["sky_aff"], w)
		for u in sky:
			sky[u] = (sky[u] as Color).lerp(md[u], w)
	# zone 2 par-dessus
	var cur: float = get_meta("z2_k", 0.0)
	cur = move_toward(cur, 1.0 if z2 else 0.0, delta * 0.8)
	set_meta("z2_k", cur)
	world_env.fog_light_color = fog.lerp(Color(0.32, 0.14, 0.12), cur)
	world_env.ambient_light_color = amb.lerp(Color(0.42, 0.26, 0.28), cur)
	world_env.fog_density = lerpf(dens, float(_biome_base["dens"]) * 1.4, cur)
	world_env.ambient_light_energy = amb_e
	world_env.tonemap_exposure = expo
	world_env.adjustment_saturation = sat
	world_env.fog_sky_affect = sky_aff
	if sun_light:
		sun_light.light_energy = sun_e * _lv("light.sun_energy", 1.0)
		sun_light.light_color = sun_c
	if skm:
		for u in sky:
			skm.set_shader_parameter(u.trim_prefix("sky_") + "_col", sky[u])
		skm.set_shader_parameter("night", night)
	if embers == null:
		_build_world_embers()
	embers.emitting = cur > 0.3
	ash.emitting = cur > 0.3
	if fireflies:
		fireflies.emitting = cur < 0.7
	embers.global_position = player.global_position + Vector3(0, 1.5, 0)
	ash.global_position = player.global_position + Vector3(0, 4.0, 0)
	# particules d'ambiance des zones
	for fx in [["wisps", "twisted_wood"], ["spores", "mushroom_zone"]]:
		var w: float = _mood_w.get(fx[1], 0.0)
		if w > 0.05 and not mood_fx.has(fx[0]):
			mood_fx[fx[0]] = _mood_particles(fx[0])
		if mood_fx.has(fx[0]):
			var pt: CPUParticles3D = mood_fx[fx[0]]
			pt.emitting = w > 0.25
			pt.global_position = player.global_position + Vector3(0, 1.5, 0)


## Particules d'ambiance autour du joueur : feux follets verdâtres (Bois tortueux), spores lumineuses (champignons).
func _mood_particles(kind: String) -> CPUParticles3D:
	var pt := CPUParticles3D.new()
	var spores := kind == "spores"
	pt.amount = (180 if high else 80) if spores else (40 if high else 20)
	pt.lifetime = 9.0 if spores else 7.0
	pt.preprocess = 4.0
	pt.local_coords = false
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pt.emission_box_extents = Vector3(26, 4.0, 26) if spores else Vector3(30, 2.0, 30)
	pt.direction = Vector3.UP
	pt.spread = 180.0
	pt.gravity = Vector3(0.05, 0.12, 0.0) if spores else Vector3(0, 0.02, 0)
	pt.initial_velocity_min = 0.05
	pt.initial_velocity_max = 0.3 if spores else 0.6
	pt.scale_amount_min = 0.5
	pt.scale_amount_max = 1.4 if spores else 2.2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Volcanic.soft_dot()
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09) if spores else Vector2(0.35, 0.35)
	q.material = m
	pt.mesh = q
	var g := Gradient.new()
	if spores:
		g.set_color(0, Color(0.4, 0.95, 1.0, 0.0))
		g.add_point(0.2, Color(0.55, 0.9, 1.0, 0.9))
		g.add_point(0.7, Color(0.85, 0.5, 1.0, 0.8))
		g.set_color(g.get_point_count() - 1, Color(0.9, 0.4, 1.0, 0.0))
	else:
		g.set_color(0, Color(0.6, 1.0, 0.5, 0.0))
		g.add_point(0.3, Color(0.65, 1.0, 0.55, 0.7))
		g.set_color(g.get_point_count() - 1, Color(0.5, 0.9, 0.6, 0.0))
	pt.color_ramp = g
	pt.emitting = false
	add_child(pt)
	return pt


func _build_world_embers() -> void:
	embers = CPUParticles3D.new()
	embers.amount = 150 if high else 70
	embers.lifetime = 6.0
	embers.local_coords = false
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(24, 5, 24)
	embers.direction = Vector3.UP
	embers.spread = 180.0
	embers.gravity = Vector3(0.25, 0.55, 0.1)
	embers.initial_velocity_min = 0.3
	embers.initial_velocity_max = 1.4
	embers.scale_amount_min = 0.4
	embers.scale_amount_max = 1.3
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	em.albedo_color = Color(1.0, 0.55, 0.18)
	em.albedo_texture = Volcanic.soft_dot()
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var eq := QuadMesh.new()
	eq.size = Vector2(0.11, 0.11)
	eq.material = em
	embers.mesh = eq
	embers.emitting = false
	add_child(embers)
	ash = CPUParticles3D.new()
	ash.amount = 160 if high else 70
	ash.lifetime = 8.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(24, 6, 24)
	ash.direction = Vector3.DOWN
	ash.spread = 40.0
	ash.gravity = Vector3(0.2, -0.35, 0)
	ash.initial_velocity_min = 0.1
	ash.initial_velocity_max = 0.4
	var am := em.duplicate() as StandardMaterial3D
	am.albedo_color = Color(0.55, 0.52, 0.5, 0.8)
	am.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	var aq := QuadMesh.new()
	aq.size = Vector2(0.06, 0.06)
	aq.material = am
	ash.mesh = aq
	ash.emitting = false
	add_child(ash)


## Lucioles et braises (créées par _build_scenery en mode défense).
func _build_fireflies_only() -> void:
	fireflies = CPUParticles3D.new()
	fireflies.amount = 140 if high else 60
	fireflies.lifetime = 7.0
	fireflies.preprocess = 7.0
	fireflies.local_coords = false
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(26, 2.5, 26)
	fireflies.direction = Vector3.UP
	fireflies.spread = 180.0
	fireflies.gravity = Vector3(0, 0.05, 0)
	fireflies.initial_velocity_min = 0.1
	fireflies.initial_velocity_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color(1.0, 0.9, 0.45)
	q.material = fm
	fireflies.mesh = q
	add_child(fireflies)


## Début de l'aventure : le joueur se réveille près de la sphère, pistolet en main, rien d'autre.
func _start_world() -> void:
	state = "world"
	_build_book()
	homestead = load("res://scripts/homestead.gd").new()
	add_child(homestead)
	homestead.setup(self, orb.global_position)
	orb_z2 = OrbScript.new()
	add_child(orb_z2)
	orb_z2.global_position = Vector3(WorldStream.Z2_ORB.x, stream.height_at(WorldStream.Z2_ORB.x, WorldStream.Z2_ORB.z), WorldStream.Z2_ORB.z)
	orb_echo = OrbScript.new()   # Sphère des échos : dorée, endormie tant que la quête ne l'a pas éveillée
	orb_echo.hue = 0.11
	orb_echo.tint = Color(1.0, 0.78, 0.42)
	orb_echo.glow = Color(0.65, 0.42, 0.08)
	orb_echo.dormant = not Settings.echo_awake
	add_child(orb_echo)
	var ep := EchoQ.orb_pos()
	orb_echo.global_position = Vector3(ep.x, stream.height_at(ep.x, ep.z) + 0.12, ep.z)
	companion_follow = load("res://scripts/companion_follow.gd").new()
	companion_follow.main = self
	add_child(companion_follow)
	for p in players:
		p.global_position = orb.global_position + Vector3(1.2, 0.3, 8.0)
		p.rotation.y = atan2(p.global_position.x - orb.global_position.x, p.global_position.z - orb.global_position.z)
		p.set_explore()
	stream.targets = players
	for h in hud.huds:
		h.orb_bar.get_parent().visible = false   # pas de barre de vie de sphère en exploration
	refresh_mouse()
	Music.play_region("game", "")
	waypoint_node = load("res://scripts/waypoint.gd").new()
	waypoint_node.main = self
	waypoint_node.p = players[0]
	add_child(waypoint_node)
	guide_node = load("res://scripts/guide.gd").new()   # SUIVI + : chemin doré vers l'objectif de la quête choisie
	guide_node.main = self
	guide_node.p = players[0]
	add_child(guide_node)
	var mv: Node = load("res://scripts/mob_voices.gd").new()   # pas, voix et apparitions des monstres
	mv.name = "MobVoices"
	mv.main = self
	add_child(mv)
	quest = QuestScript.new()
	quest.main = self
	dungeon_ctl = load("res://scripts/dungeon.gd").new()
	dungeon_ctl.main = self
	add_child(dungeon_ctl)
	if Settings.load_save and SaveGame.apply(self):
		hud.show_center("REPRISE", "Te revoilà, voyageur.", 3.0)
	Settings.load_save = false
	add_child(quest)       # nouvelle partie : titre « CHAPITRE 1 », puis suivi de quête à droite


# ------------------------------------------------------------------ décor

## Réglage de lumière du classeur (light.*), avec sa valeur par défaut.
func _lv(key: String, def: float) -> float:
	return float(AD.V.get(key, def))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sm.shader = sh
	# éblouissement face au soleil réglable (classeur, onglet Zones, « Lumière ») : halo, disque, bloom
	sm.set_shader_parameter("sun_halo", _lv("light.sun_halo", 0.55))
	sm.set_shader_parameter("sun_disc", _lv("light.sun_disc", 0.45))
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.ambient_light_color = Color(0.22, 0.24, 0.5)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = _lv("light.glow", 0.6)
	env.glow_bloom = _lv("light.bloom", 0.04)
	env.glow_hdr_threshold = _lv("light.glow_threshold", 1.1)
	env.ssao_enabled = false
	env.ssao_intensity = 1.2
	# Brouillard coloré : bleu-violet dans l'ombre, orangé face au soleil
	env.fog_enabled = true
	env.fog_light_color = Color(0.17, 0.17, 0.38)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = _lv("light.fog_scatter", 0.15)   # voile lumineux face au soleil
	env.fog_density = 0.011
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.25
	env.fog_height = 1.5
	env.fog_height_density = 0.0
	# Brouillard volumétrique : rayons de lumière entre les arbres
	if high:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.005
		env.volumetric_fog_albedo = Color(0.85, 0.85, 1.0)
		env.volumetric_fog_emission = Color(0.05, 0.04, 0.12)
		env.volumetric_fog_emission_energy = 0.3
		env.volumetric_fog_anisotropy = _lv("light.vol_aniso", 0.45)   # rayons : moins concentrés face au soleil
		env.volumetric_fog_length = 70.0
		env.volumetric_fog_ambient_inject = 0.1
		env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	world_env = env
	add_child(we)

	# Soleil couchant, bas sur l'horizon
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-14, 150, 0)
	sun.light_energy = 1.6 * _lv("light.sun_energy", 1.0)
	sun.light_color = Color(1.0, 0.68, 0.42)
	sun.light_volumetric_fog_energy = _lv("light.sun_vol", 1.5)
	sun_light = sun
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0 if high else 40.0
	add_child(sun)
	# Lumière de remplissage froide (ciel)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-60, -30, 0)
	fill.light_energy = 0.25
	fill.light_color = Color(0.45, 0.5, 1.0)
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)


func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GROUND_SHADER
	mat.shader = sh
	mat.set_shader_parameter("ash_tex", load("res://assets/nature/volcanic/tex_ash.jpg"))
	mat.set_shader_parameter("world_mode", world)
	mat.set_shader_parameter("z2_x0", WorldStream.Z2_X0 - 400.0 if world else 1e9)
	ground_mat = mat
	if world:
		return   # monde ouvert : sol en relief, collisions, herbe et plantes par morceaux (world_stream.gd)
	var ground := StaticBody3D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	add_child(ground)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(500, 500)
	mi.mesh = pm
	mi.material_override = mat
	ground.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(500, 2, 500)
	cs.shape = bs
	cs.position.y = -1.0
	ground.add_child(cs)

	# Herbe haute (par morceaux de 16 m pour que le moteur n'affiche que ce qui est proche)
	_scatter_chunks(Nature.grass(), null, 1.3 if high else 0.55, MAP_RADIUS + 12.0, 5.0, 0.8, 1.3, 60.0 if high else 40.0)
	# Plantes rouges et buissons bleu nuit, en petits groupes
	for v in [1, 2]:
		_scatter_chunks(Nature.red_plant(v), null, 0.018, MAP_RADIUS + 12.0, 7.0, 0.6, 1.1, 80.0, true)
	_scatter_chunks(Nature.bush(false), null, 0.015, MAP_RADIUS + 12.0, 7.0, 1.0, 2.0, 80.0, true)
	_scatter_chunks(Nature.bush(true), null, 0.01, MAP_RADIUS + 12.0, 7.0, 1.0, 1.8, 80.0, true)
	var flower := SphereMesh.new()
	flower.radius = 0.05
	flower.height = 0.1
	flower.radial_segments = 5
	flower.rings = 3
	_scatter_chunks(flower, Mats.col(Color(0.9, 0.92, 1.0), 0.8, 0.6), 0.05, MAP_RADIUS, 6.0, 0.8, 1.4, 45.0, false, 0.55)


func _scatter_chunks(mesh: Mesh, mat: Material, density: float, radius: float, clear_r: float, smin: float, smax: float, vis_end: float, clustered := false, y_off := 0.0, center := Vector3.ZERO, filter := Callable()) -> void:
	var chunk := 16.0
	var n := int(ceil(radius / chunk))
	for cx in range(-n, n):
		for cz in range(-n, n):
			var origin := center + Vector3((cx + 0.5) * chunk, 0.0, (cz + 0.5) * chunk)
			var xforms: Array[Transform3D] = []
			var count := int(density * chunk * chunk)
			var centers: Array[Vector3] = []
			if clustered:
				for k in 3:
					centers.append(Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)))
			for i in count:
				var local := Vector3(rng.randf_range(-8, 8), 0.0, rng.randf_range(-8, 8))
				if clustered:
					local = centers[i % 3] + Vector3(rng.randfn(0.0, 1.6), 0.0, rng.randfn(0.0, 1.6))
				var world := origin + local
				var r := Vector2(world.x - center.x, world.z - center.z).length()
				if r > radius or r < clear_r:
					continue
				if filter.is_valid() and not filter.call(world):
					continue
				var s := rng.randf_range(smin, smax)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s))
				xforms.append(Transform3D(b, local + Vector3(0, y_off * s, 0)))
			if xforms.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = xforms.size()
			for i in xforms.size():
				mm.set_instance_transform(i, xforms[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			if mat:
				mmi.material_override = mat
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = vis_end
			mmi.visibility_range_end_margin = 8.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mmi.position = origin
			add_child(mmi)


func _build_storm_wall() -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = MAP_RADIUS
	cm.bottom_radius = MAP_RADIUS
	cm.height = 30.0
	cm.radial_segments = 128
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = STORM_SHADER
	mat.shader = sh
	mi.material_override = mat
	mi.position.y = 15.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	storm_mats.append(mat)


func _build_scenery() -> void:
	# Forêt dense autour de la zone (non interactive, une MultiMesh par variante)
	# Les arbres qui se trouvent sur la future zone 2 / le couloir vont dans des MultiMesh
	# à part, supprimées à l'ouverture de la zone 2.
	var variants := Nature.pines()
	var keep: Array = []
	var block: Array = []
	for i in 620:
		var a := rng.randf() * TAU
		var r := MAP_RADIUS + 3.0 + pow(rng.randf(), 0.8) * 95.0
		var s := rng.randf_range(0.9, 1.7) * (1.0 + (r - MAP_RADIUS) / 120.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var entry := [rng.randi() % variants.size(), Transform3D(b, pos)]
		if _in_zone2_footprint(pos, 6.0):
			block.append(entry)
		else:
			keep.append(entry)
	_add_forest(variants, keep)
	zone2_blockers.append_array(_add_forest(variants, block))

	# Quelques arbres morts bleu pâle, comme dans les références
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(25.0, MAP_RADIUS + 15.0)
		var mi := MeshInstance3D.new()
		mi.mesh = Nature.dead_tree(1 + i % 3)
		mi.position = Vector3(cos(a) * r, 0, sin(a) * r)
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
		add_child(mi)

	# Pics rocheux lointains (silhouettes dans le brouillard)
	var spire_mat := Mats.col(Color(0.20, 0.17, 0.30), 1.0)
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(190.0, 240.0)
		var hgt := rng.randf_range(45.0, 110.0)
		var m := Mats.cylinder(self, rng.randf_range(1.0, 6.0), hgt * 0.32, hgt, spire_mat, Vector3(cos(a) * r, hgt * 0.5 - 4.0, sin(a) * r), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)), 5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if Vector2(m.position.x - ZONE2_CENTER.x, m.position.z - ZONE2_CENTER.z).length() < ZONE2_RADIUS + 40.0:
			zone2_blockers.append(m)
		elif _in_zone3_footprint(m.position, 30.0):
			zone3_blockers.append(m)

	# Lucioles autour du joueur
	fireflies = CPUParticles3D.new()
	fireflies.amount = 140 if high else 60
	fireflies.lifetime = 7.0
	fireflies.preprocess = 7.0
	fireflies.local_coords = false
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(26, 2.5, 26)
	fireflies.direction = Vector3.UP
	fireflies.spread = 180.0
	fireflies.gravity = Vector3(0, 0.05, 0)
	fireflies.initial_velocity_min = 0.1
	fireflies.initial_velocity_max = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.vertex_color_use_as_albedo = true
	fm.albedo_color = Color(1.0, 0.9, 0.45)
	q.material = fm
	fireflies.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 1))
	ramp.add_point(0.7, Color(1, 1, 1, 1))
	fireflies.color_ramp = ramp
	add_child(fireflies)
	# braises de la zone volcanique (actives seulement là-bas)
	# braises orange qui montent en tourbillonnant, lumineuses (mélange additif)
	embers = fireflies.duplicate()
	embers.amount = 150 if high else 70
	embers.lifetime = 6.0
	embers.preprocess = 6.0
	embers.emission_box_extents = Vector3(24, 5, 24)
	var em := fm.duplicate() as StandardMaterial3D
	em.albedo_color = Color(1.0, 0.55, 0.18)
	em.albedo_texture = Volcanic.soft_dot()
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var eq := q.duplicate() as QuadMesh
	eq.size = Vector2(0.11, 0.11)
	eq.material = em
	embers.mesh = eq
	embers.gravity = Vector3(0.25, 0.55, 0.1)
	embers.initial_velocity_min = 0.3
	embers.initial_velocity_max = 1.4
	embers.scale_amount_min = 0.4
	embers.scale_amount_max = 1.3
	embers.hue_variation_min = -0.03
	embers.hue_variation_max = 0.03
	embers.emitting = false
	add_child(embers)
	# cendres grises qui tombent doucement
	ash = fireflies.duplicate()
	ash.amount = 160 if high else 70
	ash.lifetime = 8.0
	ash.preprocess = 8.0
	ash.emission_box_extents = Vector3(24, 6, 24)
	var am := fm.duplicate() as StandardMaterial3D
	am.albedo_color = Color(0.55, 0.52, 0.5, 0.8)
	am.albedo_texture = Volcanic.soft_dot()
	var aq := q.duplicate() as QuadMesh
	aq.size = Vector2(0.06, 0.06)
	aq.material = am
	ash.mesh = aq
	ash.direction = Vector3.DOWN
	ash.spread = 40.0
	ash.gravity = Vector3(0.2, -0.35, 0)
	ash.initial_velocity_min = 0.1
	ash.initial_velocity_max = 0.4
	ash.emitting = false
	add_child(ash)


func _spawn_trees() -> void:
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < TREE_COUNT and tries < 5000:
		tries += 1
		var r := sqrt(rng.randf_range(0.02, 1.0)) * (MAP_RADIUS - 5.0)
		if r < 11.0:
			continue
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var ok := true
		for q in placed:
			if q.distance_to(p) < 4.5:
				ok = false
				break
		if not ok:
			continue
		placed.append(p)
		var t := TreeScript.new()
		t.kind = rng.randi() % 5
		t.tree_scale = rng.randf_range(0.8, 1.25)
		t.main = self
		t.position = p
		add_child(t)


func _add_forest(variants: Array, entries: Array) -> Array[Node]:
	var created: Array[Node] = []
	for vi in variants.size():
		var arr: Array = []
		for e in entries:
			if e[0] == vi:
				arr.append(e[1])
		if arr.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = variants[vi]
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, arr[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		created.append(mmi)
	return created


## Vrai si la position est sur la zone 2 ou le couloir (marge en mètres).
func _in_zone2_footprint(p: Vector3, margin: float) -> bool:
	if Vector2(p.x - ZONE2_CENTER.x, p.z - ZONE2_CENTER.z).length() < ZONE2_RADIUS + margin:
		return true
	return absf(p.x) < CORRIDOR_HALF + margin and p.z > CORRIDOR_Z.x - margin and p.z < CORRIDOR_Z.y + margin


## Vrai si la position est sur la zone volcanique ou son couloir (marge en mètres).
func _in_zone3_footprint(p: Vector3, margin: float) -> bool:
	if Vector2(p.x - ZONE3_CENTER.x, p.z - ZONE3_CENTER.z).length() < ZONE3_RADIUS + margin:
		return true
	return absf(p.z - ZONE2_CENTER.z) < CORRIDOR2_HALF + margin and p.x > CORRIDOR2_X.x - margin and p.x < CORRIDOR2_X.y + margin


## Centre et rayon de chaque zone (3 = volcan, où se trouve aussi la 3e sphère : zone 4).
func zone_center(z: int) -> Vector3:
	match z:
		1: return Vector3.ZERO
		2: return ZONE2_CENTER
		5: return SKY_CENTER
	return ZONE3_CENTER


func zone_radius(z: int) -> float:
	if world:
		return WORLD_RADIUS
	match z:
		1: return MAP_RADIUS
		2: return ZONE2_RADIUS
		5: return SKY_RADIUS
	return ZONE3_RADIUS


## Ce que la mini-carte montre comme objectif : la sphère défendue, ou le titan.
func objective_pos() -> Vector3:
	if (zone == 3 or (zone == 5 and orb4 == null)) and titan and is_instance_valid(titan):
		return titan.global_position
	return orb.global_position


## Ramène une position dans la zone jouable (zones et couloirs débloqués).
func clamp_to_area(p: Vector3) -> Vector3:
	if world:
		if dungeon_ctl and dungeon_ctl.active:
			return p   # donjon : ses murs de ronces arrêtent le joueur
		if WorldStream.in_zone2(p.x):   # zone 2 : ses murailles, puis le bord de la région
			return Vector3(clampf(p.x, WorldStream.Z2_X0 + 20.0, WorldStream.Z2_X1 - 20.0), p.y,
					clampf(p.z, WorldStream.Z2_Z0 + 20.0, WorldStream.Z2_Z1 - 20.0))
		var lim := WORLD_SIZE * 0.5 - 30.0   # monde ouvert : seul le bord du monde arrête
		return Vector3(clampf(p.x, -lim, lim), p.y, clampf(p.z, -lim, lim))
	if sky_unlocked and p.y > SKY_Y - 6.0:
		# en hauteur : île de nuages ou passerelle (l'escalier lui-même est dans la zone volcanique)
		var sc := Vector2(SKY_CENTER.x, SKY_CENTER.z)
		var f := Vector2(p.x, p.z)
		var bx := clampf(p.x, SKY_CENTER.x - BRIDGE_HALF + 0.4, SKY_CENTER.x + BRIDGE_HALF - 0.4)
		var bz := clampf(p.z, BRIDGE_Z.x, BRIDGE_Z.y)
		if (f - sc).length() <= SKY_RADIUS - 1.5:
			return p
		if bx == p.x and bz == p.z:
			return p
		if f.distance_to(Vector2(STAIR_CENTER.x, STAIR_CENTER.z)) < STAIR_RADIUS + 4.0:
			return p
		var c1 := sc + (f - sc).normalized() * (SKY_RADIUS - 1.5)
		var c2 := Vector2(bx, bz)
		var best := c1 if c1.distance_to(f) < c2.distance_to(f) else c2
		return Vector3(best.x, p.y, best.y)
	var lim1 := MAP_RADIUS - 1.5
	var f1 := Vector2(p.x, p.z)
	if f1.length() <= lim1:
		return p
	var cands: Array[Vector2] = [f1.normalized() * lim1]
	if zone2_unlocked:
		var cor_x := clampf(p.x, -CORRIDOR_HALF + 0.5, CORRIDOR_HALF - 0.5)
		var cor_z := clampf(p.z, CORRIDOR_Z.x, CORRIDOR_Z.y + 6.0)
		if cor_x == p.x and cor_z == p.z:
			return p
		var c2 := Vector2(ZONE2_CENTER.x, ZONE2_CENTER.z)
		var d2 := f1 - c2
		if d2.length() <= ZONE2_RADIUS - 1.5:
			return p
		cands.append(Vector2(cor_x, cor_z))
		cands.append(c2 + d2.normalized() * (ZONE2_RADIUS - 1.5))
	if zone3_unlocked:
		var zc := ZONE2_CENTER.z
		var c2x := clampf(p.x, CORRIDOR2_X.x - 6.0, CORRIDOR2_X.y + 6.0)
		var c2z := clampf(p.z, zc - CORRIDOR2_HALF + 0.5, zc + CORRIDOR2_HALF - 0.5)
		if c2x == p.x and c2z == p.z:
			return p
		var c3 := Vector2(ZONE3_CENTER.x, ZONE3_CENTER.z)
		var d3 := f1 - c3
		if d3.length() <= ZONE3_RADIUS - 1.5:
			return p
		cands.append(Vector2(c2x, c2z))
		cands.append(c3 + d3.normalized() * (ZONE3_RADIUS - 1.5))
	var best: Vector2 = cands[0]
	for c in cands:
		if c.distance_to(f1) < best.distance_to(f1):
			best = c
	return Vector3(best.x, p.y, best.y)


func spawn_pickup(z: int) -> void:
	var pk := PickupScript.new()
	pk.main = self
	pk.zone = z
	pk.position = _random_free_spot(6.0, zone_center(z), zone_radius(z))
	add_child(pk)


func on_pickup_collected(pk: Node) -> void:
	var z: int = pk.zone
	get_tree().create_timer(45.0, false).timeout.connect(func(): spawn_pickup(z))


func _random_free_spot(min_r: float, center := Vector3.ZERO, radius := MAP_RADIUS) -> Vector3:
	for attempt in 30:
		var a := rng.randf() * TAU
		var r := rng.randf_range(min_r, radius - 5.0)
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		var ok := true
		for i in obstacle_pos.size():
			if p.distance_to(obstacle_pos[i]) < obstacle_rad[i] + 1.5:
				ok = false
				break
		if ok:
			return p
	var a2 := rng.randf() * TAU
	return center + Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(min_r, radius - 5.0)


## Coffre au trésor + gardiens squelettes immobiles qui chargent quand on approche ou qu'on les attaque.
func _spawn_chest(center: Vector3, radius: float, gold: bool, z: int) -> void:
	var pos := center
	for attempt in 40:
		pos = _random_free_spot(25.0, center, radius)
		var ok := true
		for other in get_tree().get_nodes_in_group("chest"):
			if other.global_position.distance_to(pos) < 25.0:
				ok = false
				break
		if ok:
			break
	var ch := ChestScript.new()
	ch.main = self
	ch.gold = gold
	ch.zone = z
	ch.position = pos
	ch.rotation.y = rng.randf() * TAU
	add_child(ch)
	var n := rng.randi_range(5, 8)
	for i in n:
		var g := ZombieScript.new()
		g.guard = true
		g.guard_group = ch
		var gd: Dictionary = EN["guards"][z - 1]
		g.set_level(int(gd["level"]))
		g.max_hp = gd["hp"]
		g.hp = g.max_hp
		g.speed = gd["speed"]
		g.main = self
		g.orb = orb
		var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
		g.position = pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 6.0) + Vector3(0, 0.05, 0)
		g.rotation.y = a + PI * 0.5
		add_child(g)
	call_deferred("rebuild_obstacles")


## Un gardien a été touché : tout son groupe charge le joueur à vitesse maximale.
func alert_guards(group) -> void:
	for g in get_tree().get_nodes_in_group("zombie"):
		if g.guard and g.guard_group == group and not g.dead:
			g.charge()


func spawn_rock(pos: Vector3, z := 1, magic := false) -> void:
	var rk := RockScript.new()
	rk.set_meta("zone", z)
	rk.volcanic = z == 3
	rk.magic = magic
	rk.variant = 1 + rng.randi() % 5
	rk.rock_scale = rng.randf_range(1.5, 3.0)
	rk.main = self
	rk.position = pos
	rk.rotation.y = rng.randf() * TAU
	add_child(rk)
	rocks.append(rk)
	call_deferred("rebuild_obstacles")


func on_rock_broken(rk: Node3D) -> void:
	rocks.erase(rk)
	rebuild_obstacles()
	# un nouveau rocher apparaît ailleurs un peu plus tard
	var z: int = rk.get_meta("zone", 1)
	get_tree().create_timer(40.0, false).timeout.connect(func():
		spawn_rock(_random_free_spot(12.0, zone_center(z), zone_radius(z)), z))


## Arbres et rochers magiques d'une zone (4 de chaque) : lueur, ressources ×2 et 1 bois / pierre magique.
func _spawn_magic(z: int) -> void:
	var c := zone_center(z)
	var rad := zone_radius(z)
	for i in MAGIC_PER_ZONE:
		var t := TreeScript.new()
		t.magic = true
		t.species = [0, 1, 3][z - 1]
		t.kind = rng.randi() % 4
		t.tree_scale = rng.randf_range(1.0, 1.2)
		t.main = self
		t.position = _random_free_spot(16.0, c, rad)
		add_child(t)
		rebuild_obstacles()
	for i in MAGIC_PER_ZONE:
		spawn_rock(_random_free_spot(16.0, c, rad), z, true)
		rebuild_obstacles()


func rebuild_obstacles() -> void:
	obstacle_pos.clear()
	obstacle_rad.clear()
	for t in get_tree().get_nodes_in_group("tree"):
		obstacle_pos.append(t.global_position)
		obstacle_rad.append(t.trunk_radius + 1.4)
	for ch in get_tree().get_nodes_in_group("chest"):
		obstacle_pos.append(ch.global_position)
		obstacle_rad.append(2.4)
	for r in rocks:
		if is_instance_valid(r) and r.is_inside_tree():
			obstacle_pos.append(r.global_position)
			obstacle_rad.append(r.radius + 1.2)


const ROUTE_DETOUR_COST := 12.0   # « coût » d'un mètre de détour, en PV de barricade
var base_radius := 0.0
var base_radius_t := 0.0


## Choisit par où un squelette approche la sphère : il compare le chemin direct et des
## chemins qui contournent (points autour de la base). Coût = PV des constructions à
## traverser + détour. Un peu de hasard pour qu'ils ne s'agglutinent pas tous au même endroit.
## Renvoie un point de passage, ou la position de la sphère pour aller tout droit.
func choose_route(from: Vector3, to: Vector3, noise: float) -> Vector3:
	if structures.is_empty() or base_radius <= 0.0:
		return to
	var rel := Vector2(from.x - to.x, from.z - to.z)
	var dist := rel.length()
	var ring := base_radius + 4.0
	if dist <= ring + 1.0:
		return to
	var bearing := atan2(rel.y, rel.x)
	var best_cost := INF
	var best := to
	var offsets := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]
	for i in offsets.size():
		var off: float = offsets[i]
		var a := bearing + off
		var wp := to + Vector3(cos(a), 0, sin(a)) * ring
		var cost := _blocking_hp(wp, to)
		if off != 0.0:
			cost += _blocking_hp(from, wp)
			cost += (from.distance_to(wp) + ring - dist) * ROUTE_DETOUR_COST
		else:
			cost += _blocking_hp(from, wp)
		# préférence, pas obligation : ±20 % de hasard propre à chaque squelette
		cost *= 1.0 + 0.4 * (fmod(noise * 7.13 + i * 0.618, 1.0) - 0.5)
		if cost < best_cost:
			best_cost = cost
			best = to if off == 0.0 else wp
	return best


## Somme des PV des constructions traversées par un segment (à hauteur de squelette).
func _blocking_hp(a: Vector3, b: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var from := Vector3(a.x, 0.5, a.z)
	var to := Vector3(b.x, 0.5, b.z)
	var exclude: Array[RID] = []
	var total := 0.0
	for k in 6:
		var q := PhysicsRayQueryParameters3D.create(from, to, 8 | 64)
		q.exclude = exclude
		var r := space.intersect_ray(q)
		if r.is_empty():
			break
		var c = r.collider
		exclude.append(r.rid)
		if c.has_meta("structure"):
			c = c.get_meta("structure")
			if is_instance_valid(c):
				exclude.append(c.get_rid())
		if is_instance_valid(c) and c.is_in_group("structure"):
			total += c.hp
	return total


func _update_base_radius(delta: float) -> void:
	base_radius_t -= delta
	if base_radius_t > 0.0:
		return
	base_radius_t = 1.0
	base_radius = 0.0
	if orb == null:
		return
	for st in structures.values():
		if is_instance_valid(st):
			var d := Vector2(st.global_position.x - orb.global_position.x, st.global_position.z - orb.global_position.z).length()
			if d < 35.0:
				base_radius = maxf(base_radius, d + 2.0)


## Force de répulsion pour que les zombies contournent arbres, rochers et congénères.
func avoidance(z: Node3D) -> Vector3:
	var push := Vector3.ZERO
	var p := z.global_position
	for i in obstacle_pos.size():
		var d := p - obstacle_pos[i]
		d.y = 0.0
		var l := d.length()
		var rad: float = obstacle_rad[i] + (z.size_mult - 1.0) * 0.9
		if l < rad and l > 0.01:
			var n := d / l
			var tangent := Vector3(-n.z, 0.0, n.x)
			push += (n + tangent * 0.9) * (rad - l) / rad * 1.6
	for o in zombie_cache:
		if o == z or not is_instance_valid(o):
			continue
		var d: Vector3 = p - (o as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		if l < 1.1 and l > 0.01:
			push += d / l * (1.1 - l) * 1.2
	return push


# ------------------------------------------------------------------ effets

func spawn_impact(pos: Vector3, normal: Vector3, color: Color, amount := 8, size := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.07 * size
	m.material = Mats.col(color, 0.7, 0.3)
	p.mesh = m
	p.direction = normal if normal.length() > 0.1 else Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 2.0 * size
	p.initial_velocity_max = 5.0 * size
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)


func spawn_tracer(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, length)
	mi.mesh = bm
	mi.material_override = tracer_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = (a + b) * 0.5
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.look_at(b, up)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 0.1, 1.0), 0.06)
	tw.tween_callback(mi.queue_free)


func place_structure(piece: int, xform: Transform3D, key: String, mat_type := 0) -> void:
	var s := StructureScript.new()
	s.piece = piece
	s.material_type = mat_type
	s.key = key
	s.main = self
	s.transform = xform
	add_child(s)
	structures[key] = s
	Sfx.play("build", -6.0)


# ------------------------------------------------------------------ boucle de jeu

func _physics_process(delta: float) -> void:
	zombie_cache = get_tree().get_nodes_in_group("zombie")
	_update_base_radius(delta)


func _process(delta: float) -> void:
	_sync_views()
	if not Settings.world_mode and state not in ["won", "lost"]:
		defense_t += delta
	fireflies.global_position = player.global_position + Vector3(0, 1.5, 0)
	for i in players.size():
		huds[i].update_player(players[i])
	if (state == "boss" or state == "to_boss") and titan and is_instance_valid(titan) and titan.awake:
		hud.set_orb(titan.hp, titan.max_hp, "COLOSSE" if zone == 5 else "TITAN")
	else:
		hud.set_orb(orb.hp, orb.max_hp)
	_update_biome(delta)
	if world:
		# temps de jeu : surpopulation des zones (hors donjon) et retour du Grand méchant loup
		if not (dungeon_ctl and dungeon_ctl.get("active") == true):
			load("res://scripts/overpop.gd").tick(delta)
		if Settings.lair_respawn > 0.0:
			Settings.lair_respawn = maxf(0.0, Settings.lair_respawn - delta)

	# un joueur près de la sphère peut lancer la suite (E / X)
	# E / X près de la sphère : ouvre le menu de la sphère (lancer la vague, création d'arme)
	var near_orb := false
	var near_book := false
	var near_pet := false
	var near_pet_node: Node3D = null
	var petting_now := false
	var near_harvest: Node3D = null
	var near_table := false
	var near_pen := false
	var near_merchant := false
	var near_echo := false   # Sphère des échos endormie (Le chant des sphères)
	var near_npc: Node3D = null   # PNJ / autel (groupe npc_talk : reach(), verb(p), interact(p))
	for p in players:
		p.near_interact = false
		if p.dead:
			continue
		var d_orb: float = p.global_position.distance_to(orb.global_position)
		# monde ouvert : le livre devant la stèle passe avant la sphère quand on en est plus près
		if book and p.global_position.distance_to(book.global_position) < 2.6 \
				and p.global_position.distance_to(book.global_position) < d_orb:
			near_book = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				p.hud.open_book(p)
		elif homestead and homestead.near_table(p):
			near_table = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				p.hud.open_craft_table(p)
		elif homestead and homestead.near_merchant(p):
			near_merchant = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				p.hud.open_merchant(p)
		elif homestead and homestead.near_pen(p) and d_orb >= 5.5:
			near_pen = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				p.hud.open_pen(p)
		elif orb_echo and not Settings.echo_awake and p.global_position.distance_to(orb_echo.global_position) < 5.5:
			near_echo = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				_touch_echo_orb(p)
		elif world and _npc_near(p) != null:
			var npc := _npc_near(p)
			near_npc = npc
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				npc.interact(p)
		elif d_orb < 5.5:
			near_orb = true
			p.near_interact = true
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				p.hud.open_orb_menu(p)
		elif world:
			# chat mousse : E / X lance une caresse de PET_TIME s (barre) ; une seule fois par chat mousse
			var st = petting.get(p)
			if st != null:
				var c = st["c"]
				if not is_instance_valid(c) or c.dead:
					petting.erase(p)
					p.move_lock = false
				elif Input.is_action_just_pressed(p.a("fire")) and not p.input_blocked():
					# TIR : la caresse s'arrête (sans tirer), on est libre ; la prochaine repart de zéro
					if c.has_method("cancel_petting"):
						c.cancel_petting()
					petting.erase(p)
					p.move_lock = false
					p.hold_fire = true
				else:
					# joueur et créature immobiles pendant toute la caresse
					st["t"] += delta
					petting_now = true
					p.near_interact = true
					if st["t"] >= PET_TIME:
						c.pet(p)
						petting.erase(p)
						p.move_lock = false
			else:
				var pet: Node3D = null
				var pdist := 3.0
				for c in get_tree().get_nodes_in_group("creature_pet"):
					var dd: float = (c as Node3D).global_position.distance_to(p.global_position)
					if dd < float(c.get("pet_reach") if c.get("pet_reach") != null else 2.4) and dd < pdist:
						pdist = dd
						pet = c
				# élément récoltable (bouleau lunaire, rocher de braise, buisson d'aurore)
				var hv: Node3D = null
				var hbest := INF
				for h in get_tree().get_nodes_in_group("harvest"):
					if not h.ready_now:
						continue
					var hd := Vector2(h.global_position.x - p.global_position.x, h.global_position.z - p.global_position.z).length()
					if hd < h.reach() and hd < hbest:
						hbest = hd
						hv = h
				p.near_interact = pet != null or hv != null
				if pet and (hv == null or pdist <= hbest):
					near_pet = true
					near_pet_node = pet
					var psp = pet.get("species")
					var pet_ok: bool = psp == null or JobsS.can_pet(String(psp))
					if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked() and not pet_ok:
						if p.hud:
							p.hud.show_notice("Caresser cet animal demande RÉCOLTE niveau %d." % JobsS.pet_unlock(String(psp)), 2.5)
						Sfx.play("lose", -8.0)
					elif Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
						petting[p] = {"c": pet, "t": 0.0}
						pet.start_petting(p)
						p.move_lock = true
						p.velocity = Vector3.ZERO
				elif hv:
					near_harvest = hv
					if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
						hv.harvest(p)
		if p.hud:
			var stp = petting.get(p)
			p.hud.set_progress(stp["t"] / PET_TIME if stp != null else -1.0)
	var prompt := ""
	match state:
		"world":
			hud.set_wave("", "")
			# bord du monde : on ne sort pas de la forêt
			var lim := WORLD_SIZE * 0.5 - 30.0
			if not (dungeon_ctl and dungeon_ctl.active):   # donjon : loin du monde, ses murs suffisent
				for pl in players:
					if in_zone2(pl.global_position):   # zone 2 : ses propres bords (clamp_to_area)
						var c2 := clamp_to_area(pl.global_position)
						pl.global_position.x = c2.x
						pl.global_position.z = c2.z
						continue
					pl.global_position.x = clampf(pl.global_position.x, -lim, lim)
					pl.global_position.z = clampf(pl.global_position.z, -lim, lim)
			# filet de sécurité : jamais sous le sol (ex. téléportation avant que le terrain n'existe)
			for pl in players:
				var gyv: float = stream.ground_y(pl.global_position.x, pl.global_position.z)
				if pl.global_position.y < gyv - 1.0:
					pl.global_position.y = gyv + 0.5
					pl.velocity = Vector3.ZERO
			# touche d'action dessinée (E au clavier, X à la manette) + ce qu'elle fait
			var act := ""
			if near_book:
				act = "LIRE LE LIVRE"
			elif near_orb:
				act = "SPHÈRE"
			elif near_table:
				act = "TABLE DE CRÉATION"
			elif near_pen:
				act = "ENCLOS"
			elif near_merchant:
				act = "MARCHAND"
			elif near_echo:
				act = "ÉVEILLER LA SPHÈRE" if EchoQ.state() == "active" and EchoQ.step() == 3 else "EXAMINER LA SPHÈRE"
			elif near_npc:
				act = String(near_npc.verb(players[0]))
			elif petting_now:
				prompt = "CARESSE..."
			elif near_pet:
				act = String(near_pet_node.get("pet_verb")) if near_pet_node and near_pet_node.get("pet_verb") != null else "CARESSER LE CHAT MOUSSE"
				var nsp = near_pet_node.get("species") if near_pet_node else null
				if nsp != null and not JobsS.can_pet(String(nsp)):
					act += " (RÉCOLTE NIV. %d)" % JobsS.pet_unlock(String(nsp))
			elif near_harvest:
				act = near_harvest.verb()
			hud.set_action(act, "X" if GameInput.last_kind == "pad" else "E")
			for pl in players:   # titre de la zone (zones.gd) : en grand en y entrant, puis en haut à gauche
				if pl.hud and (quest == null or quest.intro_done):
					pl.hud.update_zone(pl.global_position, delta)
			_check_discoveries()
			_update_quest_spots(delta)
			_update_zone2(delta)
			autosave_t += delta
			if autosave_t >= SaveGame.AUTOSAVE:
				autosave_t = 0.0
				SaveGame.save(self)
		"idle":
			if Settings.test_mode:
				hud.set_wave("PRÉPARATION", "Approche-toi de la sphère et appuie sur E pour lancer le combat")
			else:
				# mode classique : la défense se lance seule au bout de 3 min
				countdown -= delta
				hud.set_wave("DÉFENSE DANS %d s" % int(ceil(countdown)), "Coupe du bois, construis autour de la sphère (E pour lancer plus tôt)")
				if countdown <= 0.0:
					_start_wave(1)
			if near_orb and state == "idle":
				prompt = "[E / X] SPHÈRE"
		"break":
			countdown -= delta
			hud.set_wave("%sVAGUE %d/%d DANS %d s" % [_sphere_prefix(), wave + 1, TOTAL_WAVES, int(ceil(countdown))], "Coupe du bois et renforce tes défenses !")
			if near_orb:
				prompt = "[E / X] SPHÈRE"
			if countdown <= 0.0:
				_start_wave(wave + 1)
		"wave":
			_update_spawning(delta)
			var alive := 0
			for zz in get_tree().get_nodes_in_group("zombie"):
				if not zz.guard:
					alive += 1
			var remaining := alive + to_spawn + bosses_left + archers_left + angels_left
			hud.set_wave("%sVAGUE %d/%d" % [_sphere_prefix(), wave, TOTAL_WAVES], "Squelettes restants : %d" % remaining)
			if remaining == 0:
				_end_wave()
		"explore":
			var go := false
			var sn := 2 if zone <= 2 else (3 if zone <= 4 else 4)
			var hint: String = {2: "La forêt s'est ouverte au nord : rejoins la 2e sphère (suis la lumière)",
				3: "Construis autour de la 3e sphère, là où se tenait le titan",
				4: "Monte l'escalier de nuages au nord du volcan : la 4e sphère flotte dans le ciel"}[sn]
			if Settings.test_mode:
				hud.set_wave("EXPLORATION", hint)
			else:
				countdown -= delta
				hud.set_wave("%de SPHÈRE : DÉFENSE DANS %d s" % [sn, int(ceil(countdown))], hint)
				go = countdown <= 0.0 and zone2_unlocked and (zone == 2 or zone == 4 or zone == 5)
			if near_orb and (zone == 2 or zone == 4 or zone == 5):
				prompt = "[E / X] SPHÈRE"
			if go:
				if orb2_beacon:
					orb2_beacon.queue_free()
					orb2_beacon = null
				_start_wave(1)
		"to_boss":
			var sky_boss := zone == 5
			var bname := "COLOSSE DES NUÉES" if sky_boss else "TITAN DE LAVE"
			var bhint := "Monte l'escalier de nuages au nord du volcan, puis la passerelle" if sky_boss else "Rejoins la zone volcanique, à l'ouest de la 2e sphère (suis la lueur rouge)"
			if Settings.test_mode:
				hud.set_wave(bname, bhint + " : approche-toi pour le réveiller")
			else:
				countdown -= delta
				hud.set_wave("%s SE RÉVEILLE DANS %d s" % ["LE COLOSSE" if sky_boss else "LE TITAN", int(ceil(countdown))], bhint)
			# le boss se réveille à la fin du compte à rebours (ou plus tôt avec E / X près de lui, voir
			# plus bas) ; s'approcher ne le réveille plus (sauf en mode test). À la fin du compte à
			# rebours, les joueurs restés loin sont téléportés dans sa zone.
			var wake := zone3_unlocked and not Settings.test_mode and countdown <= 0.0
			if zone3_unlocked and titan and is_instance_valid(titan):
				if Settings.test_mode:
					for p in players:
						if not p.dead and p.global_position.distance_to(titan.global_position) < 40.0:
							wake = true
				if titan.awake or boss_launch:
					wake = true
			boss_launch = false
			if wake:
				if countdown <= 0.0:
					_bring_players_to_boss()
				_start_boss()
		"boss":
			if zone == 5:
				hud.set_wave("COLOSSE DES NUÉES", "Grêle : décale-toi · Cercles bleus : bouge · Bourrasque : abrite-toi derrière un mur")
			else:
				hud.set_wave("TITAN DE LAVE", "Boules de feu : abrite-toi · Onde de choc : saute · Cercles rouges : bouge !")
		"pre_endless":
			countdown -= delta
			hud.set_wave("DÉFENSE SANS FIN DANS %d s" % int(ceil(countdown)), "Renforce tes défenses autour de la 4e sphère")
			if near_orb:
				prompt = "[E / X] SPHÈRE"
			if countdown <= 0.0:
				_start_endless()
		"endless":
			_update_endless(delta)
			var best := _best_endless()
			hud.set_wave("SANS FIN  %s" % _fmt_time(endless_t), "Niveau des squelettes : %d%s" % [max_level(), ("   ·   record : %s" % _fmt_time(best)) if best > 0.0 else ""])
		"free":
			hud.set_wave("FORÊT LIBÉRÉE", "Les quatre sphères sont sauves. Explore librement !")

	for i in players.size():
		var p = players[i]
		var pr := prompt if (not p.dead and p.global_position.distance_to(orb.global_position) < 5.5) else ""
		# coffres
		if not p.dead:
			for ch in get_tree().get_nodes_in_group("chest"):
				if not ch.opened and p.global_position.distance_to(ch.global_position) < 2.8:
					pr = "[E / X] OUVRIR LE COFFRE"
					if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
						ch.open(p)
					break
			if dungeon_ctl:
				var dpr: String = dungeon_ctl.prompt(p)
				if dpr != "":
					pr = dpr
		if p.dead and state != "lost":
			if p.can_revive:
				# il reste des vies : retour immédiat sur place (X / E)
				pr = "[E / X] REVENIR ICI   (%d vie%s)" % [p.lives, "s" if p.lives > 1 else ""]
				if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
					p.lives -= 1
					p.add_stat("revives")
					var spot: Vector3 = p.global_position
					var strong: bool = p.has_skill("D8")   # RENAISSANCE : 10 s d'invulnérabilité
					p.respawn(Vector3(spot.x, maxf(spot.y, 0.0) + 0.3, spot.z), 10.0 if strong else REVIVE_INVULN)
					knockback_around(spot, 10.0 if strong else 7.0, 16.0 if strong else 10.0)
					p.hud.show_center("DE RETOUR !", ("Invulnérable 10 s" if strong else "Invulnérable 5 s") + " · %d vie%s restante%s" % [p.lives, "s" if p.lives > 1 else "", "s" if p.lives > 1 else ""], 2.0)
			else:
				p.respawn_t -= delta
				pr = ("Réveil à la stèle dans %d..." if world else "Plus de vie · réapparition dans %d...") % int(ceil(p.respawn_t))
				if p.respawn_t <= 0.0:
					var spot := respawn_anchor()
					if world:
						if dungeon_ctl and dungeon_ctl.active:
							dungeon_ctl.close()   # mort dans le donjon : il se referme
							stream.preload_around(orb.global_position)
						# devant la stèle, avec un seul point de vie
						spot = orb.global_position + Vector3(1.2, 0.0, 6.0)
						p.respawn(Vector3(spot.x, stream.ground_y(spot.x, spot.z) + 0.5, spot.z))
						p.hp = AD.V["player.respawn_hp"]
						p.rotation.y = atan2(p.global_position.x - orb.global_position.x, p.global_position.z - orb.global_position.z)
						p.hud.show_center("LA STÈLE", "Tu reprends tes esprits... %d PV" % int(p.hp), 3.0)
						continue
					p.respawn(Vector3(spot.x, spot.y + 0.5, spot.z))
		if state == "to_boss" and not p.dead and titan and is_instance_valid(titan) and p.global_position.distance_to(titan.global_position) < 30.0:
			pr = "[E / X] RÉVEILLER %s" % ("LE COLOSSE" if zone == 5 else "LE TITAN")
			if Input.is_action_just_pressed(p.a("interact")) and not p.input_blocked():
				boss_launch = true
		huds[i].set_prompt(pr)
		_lava_damage(p, delta)
		# tombé dans le vide (bord de l'escalier, de la passerelle...) : retour sur l'île / dans la zone
		if not p.dead and p.global_position.y < -15.0:
			var spot := respawn_anchor()
			p.global_position = Vector3(spot.x, spot.y + 0.6, spot.z)
			p.velocity = Vector3.ZERO

	orb_alert_t -= delta
	hud.set_alert("⚠ LA SPHÈRE EST ATTAQUÉE !" if orb_alert_t > 0.0 and fmod(orb_alert_t, 0.5) > 0.2 else "")


## Niveau de difficulté : vague 1 de la sphère 2 = vague 8 de la sphère 1, et ça continue de monter.
func difficulty() -> int:
	return int(sphere_data()["difficulty"]) + wave - 1


## Réglages de la sphère en cours (classeur, onglet « Vagues et temps », tableau « Sphères »).
func sphere_data() -> Dictionary:
	match zone:
		2: return WV["spheres"][1]
		4: return WV["spheres"][2]
		5: return WV["spheres"][3]
	return WV["spheres"][0]


## 0 à la difficulté 1, 1 à la difficulté max : sert au rythme d'apparition des vagues.
func _spawn_ramp() -> float:
	var sp: Dictionary = WV["spawn"]
	return clampf((difficulty() - 1.0) / maxf(sp["difficulty_max"] - 1.0, 1.0), 0.0, 1.0)


## Nombre de squelettes vivants (hors gardiens des coffres).
func _alive_count() -> int:
	var n := 0
	for z in zombie_cache:
		if is_instance_valid(z) and not z.guard and not z.dead:
			n += 1
	return n


func _sphere_prefix() -> String:
	match zone:
		2: return "SPHÈRE 2 · "
		4: return "SPHÈRE 3 · "
		5: return "SPHÈRE 4 · "
	return ""


func _spawn_center() -> Vector3:
	return zone_center(zone)


func _spawn_radius() -> float:
	return SPAWN_RADIUS if zone == 1 else zone_radius(zone) - 5.0


## Région musicale de la zone en cours : forêt (« »), volcan (titan + 3e sphère), ciel (colosse + 4e sphère).
func music_region() -> String:
	if zone == 3 or zone == 4:
		return "volcano"
	if zone >= 5:
		return "sky"
	return ""


func _start_wave(n: int) -> void:
	wave = n
	state = "wave"
	Music.play_region("battle", music_region())
	var d := difficulty()
	# zone 1 (au pistolet) : beaucoup moins de squelettes ; sphères 2 et 3 : 1/3 de moins qu'avant
	var sd := sphere_data()
	to_spawn = int(round((sd["count_base"] + sd["count_step"] * (d - 1)) * sd["count_mult"]))
	bosses_left = n / maxi(1, int(WV["spawn"]["boss_every"]))   # 1 boss à la vague 5, 2 à la vague 10
	archers_left = int(sd["archers_base"] + sd["archers_step"] * n)
	angels_left = mini(int(sd["angels_max"]), int(sd["angels_base"] + sd["angels_step"] * n))
	wave_levels = _wave_levels(to_spawn)
	spawn_interval = lerpf(WV["spawn"]["interval_first"], WV["spawn"]["interval_last"], _spawn_ramp())
	spawn_timer = WV["spawn"]["first_delay"]

	# Directions d'arrivée (1 à 3 selon la difficulté), bien espacées
	spawn_angles.clear()
	var dirs := 1 if d <= 2 else (2 if d <= 6 else 3)
	var base := rng.randf() * TAU
	for i in dirs:
		var a := base + TAU * i / dirs + rng.randf_range(-0.3, 0.3)
		if zone == 2 or zone == 4 or zone == 5:
			# pas d'apparition côté couloir (+Z depuis la 2e sphère, +X depuis la 3e, +Z / passerelle pour l'île)
			var diff := wrapf(a - (0.0 if zone == 4 else PI * 0.5), -PI, PI)
			if absf(diff) < 0.6:
				a += 1.2 * (1.0 if diff >= 0.0 else -1.0)
		spawn_angles.append(a)
	for a in spawn_angles:
		var marker := _make_spawn_marker()
		marker.position = _spawn_center() + Vector3(cos(a), 0, sin(a)) * _spawn_radius()
		add_child(marker)
		spawn_markers.append(marker)

	Sfx.play("horn", -2.0)
	var sub := "Protège la sphère !"
	if bosses_left > 0:
		sub = "Attention : %s en approche !" % ("un BOSS" if bosses_left == 1 else "deux BOSS")
	hud.show_center("VAGUE %d" % n, sub, 2.5)


func _make_spawn_marker() -> Node3D:
	var n := Node3D.new()
	var beam := Mats.cylinder(n, 0.9, 0.9, 90.0, null, Vector3(0, 45, 0), Vector3.ZERO, 12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.15, 0.1, 0.55)
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.2, 0.1)
	l.light_energy = 3.0
	l.omni_range = 10.0
	l.position.y = 1.5
	n.add_child(l)
	return n


func _update_spawning(delta: float) -> void:
	if to_spawn <= 0 and bosses_left <= 0 and archers_left <= 0 and angels_left <= 0:
		return
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	# pas plus de N squelettes en même temps : on attend qu'il en tombe (un par un, pas en masse)
	var cap := roundi(lerpf(WV["spawn"]["alive_first"], WV["spawn"]["alive_last"], _spawn_ramp()))
	if _alive_count() >= cap:
		return
	spawn_timer = spawn_interval
	if angels_left > 0 and (to_spawn <= 0 or rng.randf() < 0.15):
		angels_left -= 1
		_spawn_zombie(false, true, true)
	elif archers_left > 0 and (to_spawn <= 0 or rng.randf() < 0.3):
		archers_left -= 1
		_spawn_zombie(false, true)
	elif to_spawn > 0:
		to_spawn -= 1
		_spawn_zombie(false)
	else:
		bosses_left -= 1
		_spawn_zombie(true)


func _spawn_zombie(boss: bool, archer := false, angel := false) -> void:
	var z := ZombieScript.new()
	z.archer = archer
	z.angel = angel
	# niveau : les boss sont au niveau maximum de la vague ; les autres suivent la liste de la vague
	var lvl := max_level()
	if not boss:
		lvl = wave_levels.pop_back() if not archer and not wave_levels.is_empty() else _roll_level()
	z.set_level(lvl)
	if angel:
		z.max_hp *= EN["angel_hp"]      # anges : beaucoup de PV (mais très vulnérables à la tête)
	elif archer:
		z.max_hp *= EN["archer_hp"]
	if boss:
		z.is_boss = true
		z.size_mult = 1.9
		z.max_hp *= EN["boss_hp"]
		z.speed *= EN["boss_speed"]
		z.damage *= EN["boss_damage"]
	z.hp = z.max_hp
	z.main = self
	z.orb = orb
	z.player = nearest_player(z.position)
	var a: float = spawn_angles[rng.randi() % spawn_angles.size()] + rng.randf_range(-0.18, 0.18)
	var r := _spawn_radius() + rng.randf_range(-2.5, 2.5)
	z.position = _spawn_center() + Vector3(cos(a) * r, 0.05 + (6.0 if angel else 0.0), sin(a) * r)
	add_child(z)
	if boss:
		hud.flash_message("UN BOSS EST APPARU !")


## Niveau MAXIMUM des squelettes d'une vague (1 ou 2 squelettes l'ont forcément, les autres
## sont nettement plus bas). Il monte à chaque vague et redescend au début de chaque nouvelle sphère :
##   zone 1 : 1, 3, 4, 5, 7, 8, 9, 10, 12, 13 ; 2e sphère : 12 à 21 ; 3e sphère : 21 à 30.
func max_level() -> int:
	if state == "endless":
		return ENDLESS_START_LEVEL + int(endless_t / ENDLESS_LEVEL_EVERY)
	var sd := sphere_data()
	return maxi(1, roundi(sd["level_first"] + sd["level_step"] * (wave - 1)))


## Niveaux de tous les squelettes d'une vague (hors boss et archers), mélangés.
func _wave_levels(count: int) -> Array:
	var m := max_level()
	var out := []
	var forced := 2 if count >= 15 else 1
	for i in count:
		out.append(m if i < forced else _roll_level(count >= 20))
	out.shuffle()
	return out


## Niveau d'un squelette sous le maximum : grosse disparité (souvent 1 à 6 niveaux de moins,
## parfois bien plus) ; dans les grosses vagues, de très rares niveaux 1-2.
func _roll_level(big_wave := false) -> int:
	var m := max_level()
	if big_wave and rng.randf() < 0.015:
		return rng.randi_range(1, 2)
	var r := rng.randf()
	var below := 1
	if r < 0.20:
		below = 1
	elif r < 0.40:
		below = 2
	elif r < 0.58:
		below = 3
	elif r < 0.73:
		below = 4
	elif r < 0.85:
		below = 5
	elif r < 0.93:
		below = 6
	else:
		below = rng.randi_range(7, 10)
	return clampi(m - below, 1, m)


func _end_wave() -> void:
	# compétences : 1 jeton par vague terminée (et une vague survécue de plus)
	for p in players:
		p.gain_tokens(int(p.PB["tokens_per_wave"]))
		p.add_stat("waves")
	for m in spawn_markers:
		m.queue_free()
	spawn_markers.clear()
	if wave >= TOTAL_WAVES:
		if zone == 1:
			_complete_zone1()
		elif zone == 2:
			_complete_zone2()
		elif zone == 4:
			_complete_zone4()
		else:
			# 4e sphère sauvée : 1 min (+ report) puis la défense sans fin
			Chal.record_def("sky")      # défis hebdomadaires
			Chal.record_speed(defense_t)
			state = "pre_endless"
			countdown = ENDLESS_PREP + carry_time
			carry_time = 0.0
			Music.play_region("game", music_region())
			Sfx.play("win")
			for p in players:
				p.gain_tokens(1)
				if not p.dead:
					p.hp = p.max_hp()
			hud.show_center("VICTOIRE !", "Les quatre sphères sont sauves... mais ils arrivent sans fin.", 5.0)
			hud.show_notice("DÉFENSE SANS FIN dans 1 min : les squelettes arrivent en continu, de plus en plus forts\n(boss, archers, anges...). Tiens le plus longtemps possible : un chronomètre mesure ton record.", 9.0)
		return
	state = "break"
	Music.play_region("game", music_region())
	countdown = break_time(wave) * _break_mult() + carry_time
	carry_time = 0.0
	for p in players:
		p.wood = mini(p.wood + int(p.PB["wood_per_wave"]), p.WOOD_STONE_MAX)
		if not p.dead:
			p.hp = p.max_hp()
	orb.repair(150.0)
	hud.show_center("VAGUE %d TERMINÉE" % wave, "+50 bois · vie restaurée · sphère réparée (+150)", 3.0)


# ------------------------------------------------------------------ zone 2

func _complete_zone1() -> void:
	Chal.record_def("zone1")   # défis hebdomadaires
	state = "explore"
	countdown = ZONE2_TIME + carry_time
	carry_time = 0.0
	Music.play_region("game", music_region())
	Sfx.play("win")
	for p in players:
		p.wood = mini(p.wood + int(p.PB["wood_zone1"]), p.WOOD_STONE_MAX)   # fin de la défense de la zone 1
		if not p.dead:
			p.hp = p.max_hp()
	hud.show_center("VICTOIRE !", "La 1re sphère est sauve... mais la forêt s'ouvre au nord !", 5.0)
	rifle_craftable = true
	get_tree().create_timer(1.0, false).timeout.connect(_unlock_zone2)
	get_tree().create_timer(3.0, false).timeout.connect(func():
		if not player.has_rifle:
			hud.confirm("NOUVELLE ARME", "Tu peux maintenant fabriquer le FUSIL D'ASSAUT\n(30 balles, tir automatique, munitions illimitées).\n\nLe fabriquer maintenant ?", craft_rifle))


func _unlock_zone2() -> void:
	if zone2_unlocked:
		return
	zone2_unlocked = true
	for n in zone2_blockers:
		if is_instance_valid(n):
			n.queue_free()
	zone2_blockers.clear()
	for m in storm_mats:
		m.set_shader_parameter("gap", CORRIDOR_HALF)
	_build_zone2()
	# la 2e sphère devient la seule cible des squelettes
	orb2 = OrbScript.new()
	orb2.position = ZONE2_CENTER + ORB_OFFSET
	add_child(orb2)
	orb2.damaged.connect(_on_orb_damaged)
	orb2.destroyed.connect(_on_orb_destroyed)
	orb1.damaged.disconnect(_on_orb_damaged)
	orb1.destroyed.disconnect(_on_orb_destroyed)
	orb = orb2
	zone = 2
	wave = 0
	orb2_beacon = _make_beacon()
	orb2_beacon.position = ZONE2_CENTER + ORB_OFFSET
	add_child(orb2_beacon)
	rebuild_obstacles()
	hud.show_notice("NOUVELLE ZONE : la forêt d'érables pourpres.\nUne 2e sphère t'attend au nord (suis la colonne de lumière).\nLes vagues démarrent seules au bout de 3 min (ou plus tôt avec E / X).\nLes squelettes n'attaqueront plus que cette sphère.", 10.0)


func craft_rifle() -> void:
	if player.has_rifle:
		return
	for p in players:
		p.unlock_rifle()
	Sfx.play("build", 0.0, 0.7)
	hud.show_center("FUSIL D'ASSAUT", "Fabriqué ! Touche 2 / LB-RB pour l'équiper", 3.0)


func _make_beacon(color := Color(0.3, 0.9, 1.0, 0.45)) -> Node3D:
	var n := Node3D.new()
	var beam := Mats.cylinder(n, 1.2, 1.2, 120.0, null, Vector3(0, 60, 0), Vector3.ZERO, 16)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _build_zone2() -> void:
	var c := ZONE2_CENTER
	# Mur de tempête autour de la zone 2 et le long du couloir
	var sh := Shader.new()
	sh.code = STORM_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("gap", CORRIDOR_HALF)
	storm_mats.append(mat)
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = ZONE2_RADIUS
	cm.bottom_radius = ZONE2_RADIUS
	cm.height = 30.0
	cm.radial_segments = 128
	cm.cap_top = false
	cm.cap_bottom = false
	wall.mesh = cm
	wall.material_override = mat
	wall.position = c + Vector3(0, 15, 0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	var side_mat := ShaderMaterial.new()
	side_mat.shader = sh
	for x in [-CORRIDOR_HALF, CORRIDOR_HALF]:
		var sw := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 30.0, CORRIDOR_Z.y - CORRIDOR_Z.x + 4.0)
		sw.mesh = bm
		sw.material_override = side_mat
		sw.position = Vector3(x, 15.0, (CORRIDOR_Z.x + CORRIDOR_Z.y) * 0.5)
		sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sw)

	# Forêt de fond autour de la zone 2 (érables et bouleaux)
	var all: Array = []
	all.append_array(Nature.maples())
	all.append_array(Nature.birches())
	var entries: Array = []
	var blocked3: Array = []
	for i in 420:
		var a := rng.randf() * TAU
		var r := ZONE2_RADIUS + 3.0 + pow(rng.randf(), 0.8) * 70.0
		var pos := c + Vector3(cos(a) * r, 0, sin(a) * r)
		if Vector2(pos.x, pos.z).length() < MAP_RADIUS + 25.0:
			continue
		if absf(pos.x) < CORRIDOR_HALF + 3.0 and pos.z > CORRIDOR_Z.x - 4.0:
			continue
		var sc := rng.randf_range(0.9, 1.5)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		if _in_zone3_footprint(pos, 6.0):
			blocked3.append([rng.randi() % all.size(), Transform3D(b, pos)])
		else:
			entries.append([rng.randi() % all.size(), Transform3D(b, pos)])
	_add_forest(all, entries)
	if not zone3_unlocked:
		zone3_blockers.append_array(_add_forest(all, blocked3))
	# Haies de sapins le long du couloir
	var pines := Nature.pines()
	var cor: Array = []
	for i in 70:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * (CORRIDOR_HALF + rng.randf_range(2.5, 14.0)), 0, rng.randf_range(CORRIDOR_Z.x - 2.0, CORRIDOR_Z.y + 2.0))
		var sc := rng.randf_range(0.9, 1.4)
		cor.append([rng.randi() % pines.size(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc)), pos)])
	_add_forest(pines, cor)

	# Arbres coupables
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < ZONE2_TREE_COUNT and tries < 4000:
		tries += 1
		var r := sqrt(rng.randf_range(0.02, 1.0)) * (ZONE2_RADIUS - 5.0)
		if r < 11.0:
			continue
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.x) < CORRIDOR_HALF + 2.0 and p.z > c.z + ZONE2_RADIUS - 14.0:
			continue   # garder l'entrée du couloir dégagée
		var ok := true
		for q in placed:
			if q.distance_to(p) < 5.0:
				ok = false
				break
		if not ok:
			continue
		placed.append(p)
		var t := TreeScript.new()
		t.species = 1 if rng.randf() < 0.65 else 2
		t.kind = rng.randi() % 4
		t.tree_scale = rng.randf_range(0.8, 1.2)
		t.main = self
		t.position = p
		add_child(t)
	rebuild_obstacles()
	for i in 22:
		spawn_rock(_random_free_spot(12.0, c, ZONE2_RADIUS), 2)
		rebuild_obstacles()
	for i in PICKUPS_PER_ZONE:
		spawn_pickup(2)
	for i in CHESTS_PER_ZONE:
		_spawn_chest(c, ZONE2_RADIUS, true, 2)
	_spawn_magic(2)

	# Végétation : herbe mauve, plantes dorées, buissons violets (zone 2) + herbe du couloir
	var grass2 := Nature.grass_material(Color(0.04, 0.01, 0.05), Color(0.40, 0.14, 0.34), Color(0.55, 0.22, 0.30))
	var not_zone1 := func(w: Vector3) -> bool: return Vector2(w.x, w.z).length() > MAP_RADIUS + 2.0
	_scatter_chunks(Nature.grass(), grass2, 1.3 if high else 0.55, ZONE2_RADIUS + 12.0, 5.0, 0.8, 1.3, 60.0 if high else 40.0, false, 0.0, c, not_zone1)
	var in_corridor := func(w: Vector3) -> bool: return absf(w.x) < CORRIDOR_HALF + 10.0 and Vector2(w.x, w.z).length() > MAP_RADIUS + 10.0
	_scatter_chunks(Nature.grass(), null, 1.3 if high else 0.55, 24.0, 0.0, 0.8, 1.3, 60.0 if high else 40.0, false, 0.0, Vector3(0, 0, (CORRIDOR_Z.x + CORRIDOR_Z.y) * 0.5), in_corridor)
	var gold := Nature.leaf_material("Flowers.png", Color(0.30, 0.14, 0.02), Color(1.0, 0.70, 0.20), 0.8, 0.05)
	var violet := Nature.leaf_material("Bush_Leaves.png", Color(0.06, 0.01, 0.08), Color(0.45, 0.18, 0.55), 1.2, 0.04)
	for v in [1, 2]:
		_scatter_chunks(Nature.red_plant(v), gold, 0.02, ZONE2_RADIUS + 12.0, 7.0, 0.6, 1.1, 80.0, true, 0.0, c, not_zone1)
	_scatter_chunks(Nature.bush(false), violet, 0.02, ZONE2_RADIUS + 12.0, 7.0, 1.0, 2.0, 80.0, true, 0.0, c, not_zone1)


# ------------------------------------------------------------------ zone volcanique (titan puis 3e sphère)

func _complete_zone2() -> void:
	Chal.record_def("zone2")   # défis hebdomadaires
	state = "to_boss"
	countdown = BOSS_TRAVEL_TIME   # le report éventuel (carry_time) est gardé pour la 3e sphère
	Music.play_region("game", "volcano")   # en route vers le volcan
	Sfx.play("win")
	for p in players:
		p.wood = mini(p.wood + 100, p.WOOD_STONE_MAX)
		if not p.dead:
			p.hp = p.max_hp()
	hud.show_center("VICTOIRE !", "La 2e sphère est sauve... mais la terre gronde à l'ouest !", 5.0)
	get_tree().create_timer(1.0, false).timeout.connect(_unlock_zone3)


func _unlock_zone3() -> void:
	if zone3_unlocked:
		return
	zone3_unlocked = true
	for n in zone3_blockers:
		if is_instance_valid(n):
			n.queue_free()
	zone3_blockers.clear()
	for m in storm_mats:
		m.set_shader_parameter("gap2", CORRIDOR2_HALF)
	_build_zone3()
	zone = 3
	wave = 0
	if orb2_beacon and is_instance_valid(orb2_beacon):
		orb2_beacon.queue_free()
	orb2_beacon = _make_beacon(Color(1.0, 0.35, 0.1, 0.45))
	orb2_beacon.position = ZONE3_CENTER
	add_child(orb2_beacon)
	rebuild_obstacles()
	hud.show_notice("NOUVELLE ZONE : le volcan, à l'ouest de la 2e sphère (suis la lueur rouge).\nUn TITAN DE LAVE s'y dresse : il se réveille dans 3 min, ou plus tôt avec E / X près de lui.\nAucune sphère à défendre ici, mais chaque mort te coûte une vie.\nUne fois vaincu, une 3e sphère apparaîtra à sa place.", 11.0)


func _build_zone3() -> void:
	var c := ZONE3_CENTER
	var sh := Shader.new()
	sh.code = STORM_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("gap2", CORRIDOR2_HALF)
	mat.set_shader_parameter("color", Color(1.0, 0.35, 0.12, 1.0))
	storm_mats.append(mat)
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = ZONE3_RADIUS
	cm.bottom_radius = ZONE3_RADIUS
	cm.height = 30.0
	cm.radial_segments = 128
	cm.cap_top = false
	cm.cap_bottom = false
	wall.mesh = cm
	wall.material_override = mat
	wall.position = c + Vector3(0, 15, 0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	var side_mat := ShaderMaterial.new()
	side_mat.shader = sh
	side_mat.set_shader_parameter("color", Color(1.0, 0.35, 0.12, 1.0))
	for dz in [-CORRIDOR2_HALF, CORRIDOR2_HALF]:
		var sw := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(CORRIDOR2_X.y - CORRIDOR2_X.x + 4.0, 30.0, 0.05)
		sw.mesh = bm
		sw.material_override = side_mat
		sw.position = Vector3((CORRIDOR2_X.x + CORRIDOR2_X.y) * 0.5, 15.0, ZONE2_CENTER.z + dz)
		sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sw)

	# Décor de fond : arbres calcinés, colonnes de basalte, volcans au loin
	var burnt: Array = [Volcanic.mesh("meshy_tree")]
	var entries: Array = []
	for i in 260:
		var a := rng.randf() * TAU
		var r := ZONE3_RADIUS + 3.0 + pow(rng.randf(), 0.8) * 60.0
		var pos := c + Vector3(cos(a) * r, 0, sin(a) * r)
		if Vector2(pos.x - ZONE2_CENTER.x, pos.z - ZONE2_CENTER.z).length() < ZONE2_RADIUS + 6.0:
			continue
		if absf(pos.z - ZONE2_CENTER.z) < CORRIDOR2_HALF + 3.0 and pos.x > c.x:
			continue
		var sc := rng.randf_range(0.9, 1.6)
		entries.append([0, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc) * 8.0), pos)])   # arbre Meshy : hauteur 1 m -> 7 à 13 m
	_add_forest(burnt, entries)
	# Rochers de basalte (modèles Blender + shader à fissures de lave) : éperons autour de la zone,
	# petits blocs à l'intérieur (sans collision, assez bas pour ne gêner personne)
	var rock_entries: Array = []
	for i in 70:
		var a := rng.randf() * TAU
		var r := ZONE3_RADIUS + rng.randf_range(3.0, 45.0)
		var pos := c + Vector3(cos(a) * r, -0.2, sin(a) * r)
		if _in_zone2_footprint(pos, 8.0) or (absf(pos.z - ZONE2_CENTER.z) < CORRIDOR2_HALF + 4.0 and pos.x > c.x):
			continue
		var sc := rng.randf_range(2.0, 6.5)
		rock_entries.append([rng.randi() % 4, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.5), sc)), pos)])
	for i in 45:
		var a := rng.randf() * TAU
		var r := rng.randf_range(18.0, ZONE3_RADIUS - 3.0)
		var pos := c + Vector3(cos(a) * r, -0.05, sin(a) * r)
		if absf(pos.z - c.z) < CORRIDOR2_HALF + 2.0 and pos.x > c.x:
			continue
		var sc := rng.randf_range(0.25, 0.6)
		rock_entries.append([[0, 2, 3][rng.randi() % 3], Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.7, sc)), pos)])
	for e in rock_entries:
		e[0] = 0
	for mmi in _add_forest([Volcanic.mesh("meshy_rock")], rock_entries):
		(mmi as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Volcans au loin : cônes à cratère, coulées qui descendent des flancs, panache de fumée
	for v in [[Vector3(-330, 0, -120), 75.0], [Vector3(-300, 0, -260), 95.0], [Vector3(-260, 0, -40), 60.0]]:
		var vp: Vector3 = v[0]
		var vh: float = v[1]
		var cone := MeshInstance3D.new()
		cone.mesh = Volcanic.mesh("volcano")
		cone.material_override = Volcanic.volcano_material()
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(vh * 1.1, vh, vh * 1.1)), vp + Vector3(0, -2.0, 0))
		add_child(cone)
		var gl := OmniLight3D.new()
		gl.light_color = Color(1.0, 0.4, 0.1)
		gl.light_energy = 6.0
		gl.omni_range = vh * 0.6
		gl.position = vp + Vector3(0, vh + 4.0, 0)
		add_child(gl)
		var smoke := CPUParticles3D.new()
		smoke.amount = 24
		smoke.lifetime = 9.0
		smoke.preprocess = 9.0
		smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		smoke.emission_sphere_radius = vh * 0.08
		smoke.direction = Vector3.UP
		smoke.spread = 12.0
		smoke.gravity = Vector3(1.5, 2.0, 0)
		smoke.initial_velocity_min = 3.0
		smoke.initial_velocity_max = 5.0
		smoke.scale_amount_min = vh * 0.12
		smoke.scale_amount_max = vh * 0.22
		var sq := QuadMesh.new()
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.vertex_color_use_as_albedo = true
		smat.albedo_texture = Volcanic.soft_dot()
		sq.material = smat
		smoke.mesh = sq
		var sramp := Gradient.new()
		sramp.set_color(0, Color(0.9, 0.35, 0.1, 0.0))
		sramp.add_point(0.15, Color(0.6, 0.25, 0.12, 0.45))
		sramp.set_color(sramp.get_point_count() - 1, Color(0.12, 0.08, 0.08, 0.0))
		smoke.color_ramp = sramp
		smoke.position = vp + Vector3(0, vh - 2.0, 0)
		add_child(smoke)

	# Colonnes de fumée grise qui montent du sol (fissures)
	for i in 7:
		var a := rng.randf() * TAU
		var r := rng.randf_range(20.0, ZONE3_RADIUS + 20.0)
		var smk_p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		var smk := CPUParticles3D.new()
		smk.amount = 16
		smk.lifetime = 7.0
		smk.preprocess = 7.0
		smk.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		smk.emission_sphere_radius = 0.4
		smk.direction = Vector3.UP
		smk.spread = 6.0
		smk.gravity = Vector3(0.35, 0.6, 0.1)
		smk.initial_velocity_min = 1.2
		smk.initial_velocity_max = 1.8
		smk.scale_amount_min = 1.2
		smk.scale_amount_max = 2.6
		var smk_q := QuadMesh.new()
		var smk_m := StandardMaterial3D.new()
		smk_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smk_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smk_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smk_m.vertex_color_use_as_albedo = true
		smk_m.albedo_texture = Volcanic.soft_dot()
		smk_q.material = smk_m
		smk.mesh = smk_q
		var smk_r := Gradient.new()
		smk_r.set_color(0, Color(0.55, 0.5, 0.55, 0.0))
		smk_r.add_point(0.2, Color(0.55, 0.5, 0.55, 0.35))
		smk_r.set_color(smk_r.get_point_count() - 1, Color(0.4, 0.38, 0.45, 0.0))
		smk.color_ramp = smk_r
		smk.position = smk_p
		add_child(smk)

	# Coulées de lave qui serpentent dans la zone (brûlent les joueurs qui marchent dedans) ;
	# le centre (titan puis 3e sphère) et le couloir d'arrivée restent dégagés
	lava_pools.clear()
	var flows := 0
	var guard := 0
	while flows < 6 and guard < 80:
		guard += 1
		var a0 := rng.randf() * TAU
		var p := c + Vector3(cos(a0) * (ZONE3_RADIUS - 4.0), 0, sin(a0) * (ZONE3_RADIUS - 4.0))
		if absf(p.z - c.z) < CORRIDOR2_HALF + 8.0 and p.x > c.x:
			continue
		var heading := atan2(c.z - p.z, c.x - p.x) + rng.randf_range(-0.7, 0.7)
		var pts := PackedVector3Array()
		var half := PackedFloat32Array()
		var n := rng.randi_range(22, 36)
		var base_w := rng.randf_range(1.3, 2.3)
		for i in n:
			pts.append(p)
			var tt := float(i) / (n - 1)
			# s'affine à la source, s'élargit en bas de coulée (petit lac)
			half.append(base_w * (0.55 + 0.45 * minf(tt * 4.0, 1.0)) * (1.0 + 0.6 * smoothstep(0.75, 1.0, tt)) * (0.85 + 0.3 * rng.randf()))
			heading += rng.randf_range(-0.28, 0.28)
			p += Vector3(cos(heading), 0, sin(heading)) * 1.8
			var dc := Vector2(p.x - c.x, p.z - c.z).length()
			if dc < 22.0 or dc > ZONE3_RADIUS - 2.0 or (absf(p.z - c.z) < CORRIDOR2_HALF + 3.0 and p.x > c.x):
				break
		if pts.size() < 12:
			continue
		var ok := true
		for lp in lava_pools:
			for q in pts:
				if (lp[0] as Vector3).distance_to(q) < lp[1] + 5.0:
					ok = false
		if not ok:
			continue
		lava_pools.append_array(Volcanic.build_flow(self, pts, half))
		flows += 1

	# Sapins calcinés à couper (le centre reste dégagé pour le titan puis la 3e sphère)
	var placed: Array[Vector3] = []
	var tries := 0
	while placed.size() < ZONE3_TREE_COUNT and tries < 4000:
		tries += 1
		var r := sqrt(rng.randf_range(0.02, 1.0)) * (ZONE3_RADIUS - 5.0)
		if r < 16.0:
			continue
		var a := rng.randf() * TAU
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.z - c.z) < CORRIDOR2_HALF + 2.0 and p.x > c.x + ZONE3_RADIUS - 14.0:
			continue
		var ok := true
		for q in placed:
			if q.distance_to(p) < 5.0:
				ok = false
				break
		for lp in lava_pools:
			if (lp[0] as Vector3).distance_to(p) < lp[1] + 2.5:
				ok = false
		if not ok:
			continue
		placed.append(p)
		var t := TreeScript.new()
		t.species = 3
		t.kind = rng.randi() % 5
		t.tree_scale = rng.randf_range(0.8, 1.2)
		t.main = self
		t.position = p
		add_child(t)
	# le titan, au centre
	titan = TitanScript.new()
	titan.main = self
	titan.position = c
	if players.size() > 1:
		titan.max_hp *= TitanScript.COOP_HP_MULT
		titan.hp = titan.max_hp
	add_child(titan)
	titan.defeated.connect(_on_titan_defeated)
	rebuild_obstacles()
	for i in 22:
		spawn_rock(_random_free_spot(14.0, c, ZONE3_RADIUS), 3)
		rebuild_obstacles()
	for i in PICKUPS_PER_ZONE:
		spawn_pickup(3)
	_spawn_magic(3)


var boss_launch := false


## Fin du compte à rebours : les joueurs hors de la zone du boss y sont amenés (à distance de lui).
func _bring_players_to_boss() -> void:
	if titan == null or not is_instance_valid(titan):
		return
	var c: Vector3 = titan.global_position
	var r := zone_radius(zone)
	var k := 0
	for p in players:
		if p.dead:
			continue
		if Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length() < r:
			continue
		var a := -0.6 + 0.4 * k
		var d := minf(32.0, r * 0.55)
		var pos := c + Vector3(sin(a), 0, cos(a)) * d
		pos.y = (SKY_Y if zone == 5 else 0.0) + 0.5
		p.global_position = pos
		p.velocity = Vector3.ZERO
		var to := c - pos
		p.rotation.y = atan2(-to.x, -to.z)
		k += 1
		if p.hud:
			p.hud.show_center("TÉLÉPORTATION", "Le combat commence !", 2.0)


func _start_boss() -> void:
	state = "boss"
	if titan and is_instance_valid(titan):
		titan.wake()
	Music.play_region("boss", music_region())
	if zone == 5:
		hud.show_center("COLOSSE DES NUÉES", "Il ne bouge pas, mais la foudre et le vent lui obéissent.", 3.5)
	else:
		hud.show_center("TITAN DE LAVE", "Il ne bouge pas, mais il frappe fort et de loin.", 3.5)


func _on_titan_defeated() -> void:
	state = "titan_down"
	var sky_boss := zone == 5
	var title := "COLOSSE VAINCU !" if sky_boss else "TITAN VAINCU !"
	hud.set_wave(title, ("Une 4e sphère va apparaître à sa place..." if sky_boss else "Une 3e sphère va apparaître à sa place..."))
	hud.show_center(title, "+300 bois · +150 pierre · +3 jetons de compétence" + (" · 3 tas d'os" if sky_boss else ""), 4.0)
	for p in players:
		p.gain_tokens(3)
	Music.play_region("game", music_region())
	for p in players:
		p.wood = mini(p.wood + 300, p.WOOD_STONE_MAX)
		p.stone = mini(p.stone + 150, p.WOOD_STONE_MAX)
		if not p.dead:
			p.hp = p.max_hp()
	get_tree().create_timer(4.5, false).timeout.connect(_start_sky_defense if sky_boss else _start_zone4)


## 3e sphère, à l'emplacement du titan : 3 min (+ report éventuel) avant la 1re vague.
func _start_zone4() -> void:
	if zone >= 4:
		return
	orb3 = OrbScript.new()
	orb3.position = orb_cell(ZONE3_CENTER)
	add_child(orb3)
	orb3.damaged.connect(_on_orb_damaged)
	orb3.destroyed.connect(_on_orb_destroyed)
	if orb.damaged.is_connected(_on_orb_damaged):
		orb.damaged.disconnect(_on_orb_damaged)
		orb.destroyed.disconnect(_on_orb_destroyed)
	orb = orb3
	zone = 4
	wave = 0
	state = "explore"
	countdown = ZONE4_TIME + carry_time
	carry_time = 0.0
	if orb2_beacon and is_instance_valid(orb2_beacon):
		orb2_beacon.queue_free()
	orb2_beacon = _make_beacon()
	orb2_beacon.position = orb_cell(ZONE3_CENTER)
	add_child(orb2_beacon)
	for i in CHESTS_PER_ZONE:
		_spawn_chest(ZONE3_CENTER, ZONE3_RADIUS, true, 3)
	rebuild_obstacles()
	hud.show_notice("3e SPHÈRE : défends-la contre 10 nouvelles vagues.\nLa défense commence dans 3 min (ou plus tôt avec E / X près de la sphère).\nDeux coffres gardés sont apparus dans la zone volcanique.", 9.0)


# ------------------------------------------------------------------ zone céleste (4e sphère)

func _complete_zone4() -> void:
	Chal.record_def("zone3")   # défis hebdomadaires
	state = "to_boss"
	countdown = BOSS_TRAVEL_TIME   # le report éventuel est gardé pour la 4e sphère
	Music.play_region("game", "sky")   # l'escalier de nuages apparaît
	Sfx.play("win")
	for p in players:
		p.wood = mini(p.wood + 200, p.WOOD_STONE_MAX)
		if not p.dead:
			p.hp = p.max_hp()
	hud.show_center("VICTOIRE !", "La 3e sphère est sauve... un escalier de nuages s'élève vers le ciel !", 5.0)
	_unlock_sky()


func _unlock_sky() -> void:
	if sky_unlocked:
		return
	sky_unlocked = true
	_build_sky()
	zone = 5
	wave = 0
	# le colosse des nuées, au centre de l'île (la 4e sphère apparaîtra à sa place)
	titan = SkyTitanScript.new()
	titan.main = self
	titan.position = SKY_CENTER
	if players.size() > 1:
		titan.max_hp *= TitanScript.COOP_HP_MULT
		titan.hp = titan.max_hp
	add_child(titan)
	titan.defeated.connect(_on_titan_defeated)
	if orb2_beacon and is_instance_valid(orb2_beacon):
		orb2_beacon.queue_free()
	orb2_beacon = _make_beacon(Color(0.7, 0.85, 1.0, 0.4))
	orb2_beacon.position = SKY_CENTER
	add_child(orb2_beacon)
	rebuild_obstacles()
	hud.show_notice("NOUVELLE ZONE : l'île de nuages, dans le ciel au nord du volcan.\nMonte l'escalier de nuages, puis la passerelle. Le COLOSSE DES NUÉES s'y dresse :\nil se réveille dans 3 min, ou plus tôt avec E / X près de lui. La 4e sphère apparaîtra à sa place.\nNouvelle ressource : les NUAGES (petits nuages à briser à la hache, on passe au travers).", 12.0)


## Colosse vaincu : la 4e sphère apparaît au centre de l'île ; défense dans 3 min (+ report).
func _start_sky_defense() -> void:
	if orb4 != null:
		return
	orb4 = OrbScript.new()
	orb4.position = orb_cell(SKY_CENTER)
	add_child(orb4)
	orb4.damaged.connect(_on_orb_damaged)
	orb4.destroyed.connect(_on_orb_destroyed)
	if orb.damaged.is_connected(_on_orb_damaged):
		orb.damaged.disconnect(_on_orb_damaged)
		orb.destroyed.disconnect(_on_orb_destroyed)
	orb = orb4
	wave = 0
	state = "explore"
	countdown = SKY_TIME + carry_time
	carry_time = 0.0
	if orb2_beacon and is_instance_valid(orb2_beacon):
		orb2_beacon.queue_free()
	orb2_beacon = _make_beacon(Color(0.8, 0.9, 1.0, 0.4))
	orb2_beacon.position = orb_cell(SKY_CENTER)
	add_child(orb2_beacon)
	rebuild_obstacles()
	hud.show_notice("4e SPHÈRE : défends-la contre 10 vagues, dont des anges squelettes volants.\nLa défense commence dans 3 min (ou plus tôt depuis le menu de la sphère).\nMurs en nuage : 3× plus solides que la pierre.", 9.0)


func _cloud_material(alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.88, 0.97, alpha)
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.45, 0.5, 0.68)
	m.emission_energy_multiplier = 0.15
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _build_sky() -> void:
	var cmat := _cloud_material()
	# --- escalier en spirale (1,25 tour) puis passerelle jusqu'à l'île
	var stairs := StaticBody3D.new()
	stairs.collision_layer = 1
	stairs.collision_mask = 0
	add_child(stairs)
	# arbres / rochers qui gêneraient l'escalier : retirés
	for n in get_tree().get_nodes_in_group("tree") + get_tree().get_nodes_in_group("rock"):
		if Vector2(n.global_position.x - STAIR_CENTER.x, n.global_position.z - STAIR_CENTER.z).length() < STAIR_RADIUS + 6.0:
			if n.is_in_group("rock"):
				rocks.erase(n)
			n.queue_free()
	var segs := 44
	var a_end := -PI * 0.5                  # le haut de l'escalier pointe vers le nord (vers l'île)
	var a_start := a_end - TAU * 1.25
	var prev := Vector3.ZERO
	for i in segs + 1:
		var t := float(i) / segs
		var a := lerpf(a_start, a_end, t)
		var pt := STAIR_CENTER + Vector3(cos(a) * STAIR_RADIUS, t * SKY_Y, sin(a) * STAIR_RADIUS)
		if i > 0:
			var mid := (prev + pt) * 0.5
			var dir := pt - prev
			var len := dir.length()
			var basis := Basis.looking_at(dir.normalized(), Vector3.UP)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(3.6, 0.5, len + 0.5)
			cs.shape = bs
			cs.transform = Transform3D(basis, mid - basis.y * 0.25)
			stairs.add_child(cs)
			# nuages qui forment les marches (apparaissent un à un)
			var step := Node3D.new()
			step.position = mid
			stairs.add_child(step)
			for k in 3:
				var off := basis.x * (k - 1) * 1.1
				Mats.sphere(step, rng.randf_range(0.75, 1.0), cmat, off + Vector3(0, -0.45, 0), 10).scale = Vector3(1.0, 0.55, 1.0)
			step.scale = Vector3.ONE * 0.01
			var tw := step.create_tween()
			tw.tween_interval(i * 0.06)
			tw.tween_property(step, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		prev = pt
	# passerelle droite (au-dessus du mur de tempête du volcan)
	var bridge_len := BRIDGE_Z.y - BRIDGE_Z.x
	var bcs := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(BRIDGE_HALF * 2.0, 0.6, bridge_len)
	bcs.shape = bbs
	bcs.position = Vector3(SKY_CENTER.x, SKY_Y - 0.3, (BRIDGE_Z.x + BRIDGE_Z.y) * 0.5)
	stairs.add_child(bcs)
	for i in int(bridge_len / 1.6):
		var z := BRIDGE_Z.y - i * 1.6
		for side in [-1.0, 0.0, 1.0]:
			Mats.sphere(stairs, rng.randf_range(0.8, 1.05), cmat, Vector3(SKY_CENTER.x + side * 1.3, SKY_Y - 0.55, z), 10).scale = Vector3(1, 0.55, 1)

	# --- l'île : grand disque de nuage (sol à SKY_Y), bord en gros « moutons »
	var island := StaticBody3D.new()
	island.collision_layer = 1
	island.collision_mask = 0
	add_child(island)
	var ics := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = SKY_RADIUS + 2.0
	cyl.height = 2.0
	ics.shape = cyl
	ics.position = SKY_CENTER + Vector3(0, -1.0, 0)
	island.add_child(ics)
	var floor_mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = SKY_RADIUS + 2.0
	cm.bottom_radius = SKY_RADIUS - 6.0
	cm.height = 6.0
	cm.radial_segments = 64
	floor_mi.mesh = cm
	var fm := ShaderMaterial.new()
	var fsh := Shader.new()
	fsh.code = CLOUD_GROUND_SHADER
	fm.shader = fsh
	floor_mi.material_override = fm
	floor_mi.position = SKY_CENTER + Vector3(0, -3.0, 0)
	island.add_child(floor_mi)
	for i in 70:
		var a := TAU * i / 70.0 + rng.randf_range(-0.04, 0.04)
		var r := SKY_RADIUS + rng.randf_range(-1.0, 2.5)
		var sz := rng.randf_range(2.0, 3.8)
		Mats.sphere(island, sz, cmat, SKY_CENTER + Vector3(cos(a) * r, rng.randf_range(-2.5, 0.2), sin(a) * r), 10).scale = Vector3(1, 0.65, 1)
	# petits « moutons » posés sur le sol (décor, sans collision)
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 12
	puff.rings = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	var xf: Array[Transform3D] = []
	for i in 260:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(0.0, 1.0)) * (SKY_RADIUS - 2.0)
		if r < 9.0:
			continue   # dégagé autour de la sphère
		var sc := rng.randf_range(0.5, 1.4)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * rng.randf_range(1.0, 1.8), sc * 0.45, sc))
		xf.append(Transform3D(b, SKY_CENTER + Vector3(cos(a) * r, -0.15, sin(a) * r)))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = cmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	island.add_child(mmi)
	for i in 26:   # dessous bombé
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, SKY_RADIUS - 8.0)
		Mats.sphere(island, rng.randf_range(5.0, 9.0), cmat, SKY_CENTER + Vector3(cos(a) * r, rng.randf_range(-8.0, -5.0), sin(a) * r), 10).scale = Vector3(1, 0.5, 1)
	# bancs de nuages lointains, sous et autour de l'île
	var far := _cloud_material(0.85)
	for i in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(SKY_RADIUS + 20.0, SKY_RADIUS + 90.0)
		var c := Mats.sphere(self, rng.randf_range(8.0, 16.0), far, SKY_CENTER + Vector3(cos(a) * r, rng.randf_range(-20.0, 6.0), sin(a) * r), 10)
		c.scale = Vector3(1.6, 0.5, 1.0)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# bord : muret de lumière blanche (limite de la zone)
	var sh := Shader.new()
	sh.code = STORM_SHADER
	var wm := ShaderMaterial.new()
	wm.shader = sh
	wm.set_shader_parameter("color", Color(0.75, 0.85, 1.0, 1.0))
	var wall := MeshInstance3D.new()
	var wcm := CylinderMesh.new()
	wcm.top_radius = SKY_RADIUS
	wcm.bottom_radius = SKY_RADIUS
	wcm.height = 16.0
	wcm.radial_segments = 96
	wcm.cap_top = false
	wcm.cap_bottom = false
	wall.mesh = wcm
	wall.material_override = wm
	wall.position = SKY_CENTER + Vector3(0, 8.0, 0)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	var sun := OmniLight3D.new()
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 0.8
	sun.omni_range = 70.0
	sun.position = SKY_CENTER + Vector3(0, 25, 0)
	add_child(sun)
	# petits nuages à récolter (au sol et en l'air)
	for i in CLOUD_GROUND:
		spawn_cloud(false)
	for i in CLOUD_AIR:
		spawn_cloud(true)


## Petit nuage à récolter : au sol ou en l'air ; 6 % de chance d'être magique, 1 % d'être super magique.
func spawn_cloud(air: bool) -> void:
	var c := CloudResScript.new()
	c.main = self
	c.floating = air
	var roll := rng.randf()
	c.super_magic = roll < CloudResScript.SUPER_CHANCE
	c.magic = not c.super_magic and roll < CloudResScript.SUPER_CHANCE + CloudResScript.MAGIC_CHANCE
	var a := rng.randf() * TAU
	var r := sqrt(rng.randf_range(0.04, 1.0)) * (SKY_RADIUS - 4.0)
	if r < 8.0:
		r += 8.0   # pas sur la sphère
	var h := rng.randf_range(2.2, 4.5) if air else 0.0
	c.position = SKY_CENTER + Vector3(cos(a) * r, h, sin(a) * r)
	add_child(c)


func on_cloud_harvested(c: Node) -> void:
	var air: bool = c.floating
	get_tree().create_timer(rng.randf_range(12.0, 25.0), false).timeout.connect(func(): spawn_cloud(air))


# ------------------------------------------------------------------ défense sans fin

func _start_endless() -> void:
	if state == "endless":
		return
	state = "endless"
	endless_t = 0.0
	endless_spawn_t = 2.0
	endless_boss_t = WV["endless"]["boss_first"]
	endless_dir_t = 0.0
	Music.play_any(["endless", "sky_battle", "battle"])
	Sfx.play("horn", -2.0)
	hud.show_center("DÉFENSE SANS FIN", "Tiens le plus longtemps possible !", 3.0)


func _update_endless(delta: float) -> void:
	endless_t += delta
	if int(endless_t / 300.0) > _endless_noted:   # défis hebdomadaires : noté toutes les 5 min tenues
		_endless_noted = int(endless_t / 300.0)
		Chal.record_endless(endless_t)
	# directions d'arrivée renouvelées régulièrement
	endless_dir_t -= delta
	if endless_dir_t <= 0.0:
		endless_dir_t = 25.0
		for m in spawn_markers:
			m.queue_free()
		spawn_markers.clear()
		spawn_angles.clear()
		var base := rng.randf() * TAU
		for i in 3:
			var a := base + TAU * i / 3.0 + rng.randf_range(-0.3, 0.3)
			var diff := wrapf(a - PI * 0.5, -PI, PI)
			if absf(diff) < 0.6:
				a += 1.2 * (1.0 if diff >= 0.0 else -1.0)
			spawn_angles.append(a)
			var marker := _make_spawn_marker()
			marker.position = _spawn_center() + Vector3(cos(a), 0, sin(a)) * _spawn_radius()
			add_child(marker)
			spawn_markers.append(marker)
	# flux continu, limité en nombre en même temps (la limite monte doucement)
	var en: Dictionary = WV["endless"]
	var alive := 0
	var angels := 0
	for z in zombie_cache:
		if is_instance_valid(z) and not z.guard and not z.dead:
			alive += 1
			if z.get("angel"):
				angels += 1
	var cap := mini(int(en["alive_max"]), int(en["alive_start"]) + int(endless_t / en["alive_every"]))
	endless_spawn_t -= delta
	endless_boss_t -= delta
	if endless_spawn_t > 0.0 or alive >= cap:
		return
	endless_spawn_t = maxf(en["interval_min"], en["interval_start"] - (en["interval_start"] - en["interval_min"]) * endless_t / en["interval_time"])
	if endless_boss_t <= 0.0:
		endless_boss_t = maxf(en["boss_min"], en["boss_start"] - endless_t / en["boss_every"])
		_spawn_zombie(true)
		return
	var r := rng.randf()
	if r < en["angels"] and angels < int(en["angels_max"]):
		_spawn_zombie(false, true, true)
	elif r < en["angels"] + en["archers"]:
		_spawn_zombie(false, true)
	else:
		_spawn_zombie(false)


func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


func _best_endless() -> float:
	var cf := ConfigFile.new()
	if cf.load("user://records.cfg") != OK:
		return 0.0
	return float(cf.get_value("sans_fin", "meilleur", 0.0))


func _save_best_endless(t: float) -> void:
	var cf := ConfigFile.new()
	cf.load("user://records.cfg")
	cf.set_value("sans_fin", "meilleur", t)
	cf.save("user://records.cfg")


## Où réapparaît un joueur qui n'a plus de vie : loin de la sphère, ou à l'entrée de l'arène du titan.
func respawn_anchor() -> Vector3:
	if zone == 5:
		var a := rng.randf_range(0.3, PI - 0.3)
		return SKY_CENTER + Vector3(cos(a), 0, sin(a)) * 22.0
	if zone == 3:
		return ZONE3_CENTER + Vector3(ZONE3_RADIUS - 6.0, 0, rng.randf_range(-4.0, 4.0))
	var a := rng.randf() * TAU
	return clamp_to_area(orb.global_position + Vector3(cos(a), 0, sin(a)) * OUT_RESPAWN_DIST)


func _lava_damage(p, delta: float) -> void:
	if p.dead or lava_pools.is_empty() or p.global_position.y > 0.6:
		return
	for lp in lava_pools:
		var d := Vector2(p.global_position.x - lp[0].x, p.global_position.z - lp[0].z).length()
		if d < lp[1]:
			var t: float = p.get_meta("lava_t", 0.0) - delta
			if t <= 0.0:
				t = 0.5
				p.take_damage(LAVA_DPS * 0.5)
			p.set_meta("lava_t", t)
			return


## Ambiance : brouillard rougeoyant et braises quand le joueur 1 est dans la zone volcanique.
func _update_biome(delta: float) -> void:
	if not zone3_unlocked or world_env == null:
		return
	# dans le ciel : brouillard clair et bleuté, ni braises ni lucioles
	var sky_k := clampf((player.global_position.y - (SKY_Y - 12.0)) / 10.0, 0.0, 1.0) if sky_unlocked else 0.0
	var d := Vector2(player.global_position.x - ZONE3_CENTER.x, player.global_position.z - ZONE3_CENTER.z).length()
	var k := clampf((ZONE3_RADIUS + 20.0 - d) / 30.0, 0.0, 1.0)
	var cur: float = get_meta("biome_k", 0.0)
	cur = move_toward(cur, k, delta * 0.5)
	set_meta("biome_k", cur)
	var sk: float = get_meta("sky_k", 0.0)
	sk = move_toward(sk, sky_k, delta * 0.5)
	set_meta("sky_k", sk)
	world_env.fog_light_color = Color(0.17, 0.17, 0.38).lerp(Color(0.24, 0.15, 0.22), cur).lerp(Color(0.42, 0.48, 0.72), sk)
	world_env.ambient_light_color = Color(0.22, 0.24, 0.5).lerp(Color(0.38, 0.27, 0.36), cur).lerp(Color(0.6, 0.65, 0.85), sk)
	world_env.ambient_light_energy = lerpf(0.35, 0.45, sk)
	world_env.fog_density = lerpf(lerpf(0.011, 0.016, cur), 0.006, sk)
	# volcan : air enfumé, moins de reflets roses du ciel couchant dans le brouillard
	world_env.fog_aerial_perspective = lerpf(0.35, 0.05, cur * (1.0 - sk))
	world_env.fog_sun_scatter = lerpf(0.35, 0.08, cur * (1.0 - sk))
	world_env.fog_sky_affect = lerpf(0.25, 0.1, cur * (1.0 - sk))
	if sun_light:
		sun_light.light_volumetric_fog_energy = lerpf(2.5, 0.7, cur * (1.0 - sk))   # moins de rayons roses dans la fumée
	if world_env.volumetric_fog_enabled:
		world_env.volumetric_fog_albedo = Color(0.85, 0.85, 1.0).lerp(Color(0.6, 0.5, 0.58), cur * (1.0 - sk))
		world_env.volumetric_fog_emission = Color(0.05, 0.04, 0.12).lerp(Color(0.1, 0.04, 0.05), cur * (1.0 - sk))
	embers.emitting = cur > 0.3 and sk < 0.5
	fireflies.emitting = cur < 0.7 and sk < 0.5
	embers.global_position = player.global_position + Vector3(0, 1.5, 0)
	ash.emitting = embers.emitting
	ash.global_position = player.global_position + Vector3(0, 4.0, 0)


## MODE TEST : passe directement à l'étape suivante (zone 1 → zone 2 → titan → 3e sphère → fin).
func skip_zone() -> void:
	if state == "won" or state == "lost":
		return
	for z in get_tree().get_nodes_in_group("zombie"):
		if not z.guard and z != titan:
			z.queue_free()
	for m in spawn_markers:
		m.queue_free()
	spawn_markers.clear()
	to_spawn = 0
	bosses_left = 0
	archers_left = 0
	angels_left = 0
	match zone:
		1:
			if state != "explore":
				wave = TOTAL_WAVES
				_complete_zone1()
			_unlock_zone2()
			_teleport_players(ZONE2_CENTER + ORB_OFFSET + Vector3(0, 0.5, 10))
		2:
			if state != "to_boss":
				wave = TOTAL_WAVES
				_complete_zone2()
			_unlock_zone3()
			_teleport_players(ZONE3_CENTER + Vector3(ZONE3_RADIUS - 8.0, 0.5, 0))
		3:
			if titan and is_instance_valid(titan) and not titan.dead:
				titan.die()
			_teleport_players(ZONE3_CENTER + Vector3(16.0, 0.5, 0))
		4:
			wave = TOTAL_WAVES
			state = "wave"
			_end_wave()
			_teleport_players(SKY_CENTER + Vector3(0, 0.6, 20))
		5:
			if orb4 == null:
				if titan and is_instance_valid(titan) and not titan.dead:
					titan.die()
				_teleport_players(SKY_CENTER + Vector3(0, 0.6, 16))
				return
			if state == "pre_endless":
				_start_endless()
				return
			if state == "endless":
				endless_t += 300.0   # mode test : avance de 5 minutes (niveaux +25)
				return
			wave = TOTAL_WAVES
			state = "wave"
			_end_wave()
	hud.flash_message("MODE TEST : zone suivante")


func _teleport_players(pos: Vector3) -> void:
	for i in players.size():
		var p = players[i]
		if p.dead:
			p.respawn(pos + Vector3(i * 2.0, 0, 0))
		else:
			p.global_position = pos + Vector3(i * 2.0, 0, 0)
			p.velocity = Vector3.ZERO


func _on_orb_damaged(_amount: float) -> void:
	orb_alert_t = 2.0


func _on_orb_destroyed() -> void:
	_finish(false)


func _on_player_died(p) -> void:
	if world and scripted_death:
		# antre du loup, 1re rencontre : la quête avance, aucune réputation perdue, pas de potion de résurrection
		scripted_death = false
		p.can_revive = false
		p.respawn_t = WORLD_RESPAWN_TIME
		load("res://scripts/npc_quests.gd").wolf_defeated()
		p.hud.show_center("LE GRAND MÉCHANT LOUP T'A TERRASSÉ", "Tes balles ne lui ont rien fait... La stèle te ramène à elle.\n(Aucune réputation perdue.) Retourne voir la villageoise.", 4.5)
		return
	if world:
		# potion de résurrection activée (inventaire) : on revit sur place, sans pénalité
		var ItemsR = load("res://scripts/items.gd")
		if Settings.revive_on and ItemsR.count(p, "potion_revive") > 0:
			p.can_revive = false
			p.respawn_t = 999.0     # pas de réveil à la stèle pendant la résurrection
			p.hud.show_center("RÉSURRECTION", "La potion de résurrection te relève...", 1.6)
			get_tree().create_timer(1.4).timeout.connect(func(): _revive_with_potion(p))
			return
		# aventure : on se réveille à la stèle avec 1 PV (pas de vies)
		p.can_revive = false
		p.respawn_t = WORLD_RESPAWN_TIME
		if petting.has(p):
			petting.erase(p)
			p.move_lock = false
		# mort : on perd une part de la réputation du rang en cours (classeur, onglet Réputation)
		var lost: int = load("res://scripts/progression.gd").death_penalty()
		p.hud.show_center("TU T'ES EFFONDRÉ", "La stèle te ramène à elle..." + ("   −%d réputation" % lost if lost > 0 else ""), 3.0)
		return
	if p.lives > 0:
		p.can_revive = true
		p.hud.show_center("ÉLIMINÉ", "Appuie sur E / X pour revenir ici (%d vie%s)" % [p.lives, "s" if p.lives > 1 else ""], 2.5)
	else:
		p.can_revive = false
		p.respawn_t = OUT_WAIT_BASE + OUT_WAIT_STEP * p.out_deaths
		p.out_deaths += 1
		p.hud.show_center("ÉLIMINÉ", "Plus de vie : réapparition plus loin dans %d s" % int(p.respawn_t), 2.5)


## Potion de résurrection : consommée, on revit sur place avec items.potion_revive.hp de la vie max.
func _revive_with_potion(p) -> void:
	if not is_instance_valid(p) or not p.dead:
		return
	var ItemsR = load("res://scripts/items.gd")
	var ADr = load("res://scripts/adventure_data.gd")
	ItemsR.add(p, "potion_revive", -1)
	var spot: Vector3 = p.global_position
	p.respawn(Vector3(spot.x, maxf(spot.y, 0.0) + 0.3, spot.z), float(ADr.V["items.potion_revive.invuln"]))
	p.hp = maxf(1.0, p.max_hp() * float(ADr.V["items.potion_revive.hp"]))
	p.respawn_t = 0.0
	knockback_around(spot, 6.0, 9.0)
	spawn_impact(spot + Vector3(0, 1.0, 0), Vector3.UP, Color(1.0, 0.85, 0.4), 30, 1.6)
	Sfx.play("win", -4.0, 1.2)
	var left: int = ItemsR.count(p, "potion_revive")
	p.hud.show_center("DE RETOUR !", "%d %% de vie · invulnérable %d s · potions de résurrection : %d" % [int(round(float(ADr.V["items.potion_revive.hp"]) * 100)), int(ADr.V["items.potion_revive.invuln"]), left], 2.5)


## Potion de sphère : "" si on peut la boire, sinon la raison (affichée dans la fiche de l'inventaire).
func orb_potion_block(p) -> String:
	if not world or orb == null or not is_instance_valid(orb):
		return "Seulement dans l'aventure."
	if p.dead:
		return "Impossible pendant que tu es à terre."
	if p.get_meta("orb_tp", false):
		return "Téléportation déjà en cours..."
	if not (dungeon_ctl and dungeon_ctl.active) and p.global_position.distance_to(orb.global_position) < float(AD.V["items.potion_orb.min_dist"]):
		return "Tu es déjà près de la sphère."
	return ""


## Potion de sphère (bue dans l'inventaire, déjà consommée) : lueur turquoise pendant items.potion_orb.cast s,
## puis on réapparaît devant la sphère, PV conservés (le donjon se referme si on y était).
func orb_potion_teleport(p) -> void:
	p.set_meta("orb_tp", true)
	var cast: float = float(AD.V["items.potion_orb.cast"])
	spawn_impact(p.global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.3, 0.95, 0.9), 24, 1.2)
	Sfx.play("equip", -3.0, 0.7)
	p.hud.show_center("POTION DE SPHÈRE", "La sphère t'appelle...", maxf(cast, 0.8))
	get_tree().create_timer(cast).timeout.connect(func():
		p.set_meta("orb_tp", false)
		if not is_instance_valid(p) or p.dead:
			return
		var was_dg: bool = dungeon_ctl != null and dungeon_ctl.active
		if was_dg:
			dungeon_ctl.close()   # Settings.dungeon_run (salles franchies) est gardé : REPRENDRE à l'arche
		stream.preload_around(orb.global_position)
		var spot: Vector3 = orb.global_position + Vector3(1.2, 0.0, 6.0)
		p.global_position = Vector3(spot.x, stream.ground_y(spot.x, spot.z) + 0.5, spot.z)
		p.velocity = Vector3.ZERO
		p.rotation.y = atan2(p.global_position.x - orb.global_position.x, p.global_position.z - orb.global_position.z)
		spawn_impact(p.global_position + Vector3(0, 1.0, 0), Vector3.UP, Color(0.3, 0.95, 0.9), 30, 1.6)
		Sfx.play("win", -6.0, 1.4)
		p.hud.show_center("LA SPHÈRE", "Te voilà de retour auprès de la sphère." + ("  Donjon sauvegardé : tu pourras reprendre." if was_dg else ""), 2.5)
		save_now())


## Lancer la vague en avance : la moitié du temps restant est reportée à la pause suivante.
## Texte du bouton de lancement du menu de la sphère ("" = rien à lancer maintenant).
func orb_launch_text() -> String:
	match state:
		"world":
			return "DÉFENSE DES SPHÈRES (MINI-JEU)"
		"idle":
			return "LANCER LE COMBAT"
		"break":
			return "LANCER LA VAGUE %d" % (wave + 1)
		"explore":
			if zone == 2 or zone == 4 or zone == 5:
				return "LANCER LE COMBAT (%de SPHÈRE)" % {2: 2, 4: 3, 5: 4}[zone]
		"pre_endless":
			return "LANCER LA DÉFENSE SANS FIN"
	return ""


## Pause après la manche « done » : 1 min après les manches 1-2, 1 min 20 après 3-4,
## 1 min 40 après 5-6, puis 2 min.
func break_time(done: int) -> float:
	var b: Array = WV["breaks"]
	return b[clampi(done - 1, 0, b.size() - 1)]


## Bonus de récolte selon la zone où se trouve l'arbre / le rocher (classeur, « Zones et récolte ») :
## zone 2 bois +50 % ; zone volcanique bois +100 % et pierre +50 % (pas cumulés).
func zone_harvest_mult(pos: Vector3, kind: String) -> float:
	var hv: Array = ZN["harvest"]   # bonus en plus : 0,5 = +50 %
	var z := 0
	if zone3_unlocked and _in_zone3_footprint(pos, 0.0):
		z = 2
	elif _in_zone2_footprint(pos, 0.0):
		z = 1
	return 1.0 + float(hv[z]["stone" if kind == "stone" else "wood"])


## PRESSÉ (+20 %) / PRESSÉ + (+50 %) : pause entre deux vagues plus longue (meilleur des joueurs).
func _break_mult() -> float:
	var m := 1.0
	for p in players:
		if p.has_skill("D13"):
			m = maxf(m, 1.5)
		elif p.has_skill("D12"):
			m = maxf(m, 1.2)
	return m


## Bouton « lancer » du menu de la sphère : le temps restant est en partie reporté (50 %).
func orb_launch() -> void:
	if state == "world":
		# monde ouvert : la sphère lance le mini-jeu de défense (l'aventure est sauvegardée avant)
		SaveGame.save(self)
		Settings.world_mode = false
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn")
		return
	# PRESSÉ / PRESSÉ + : lancer soi-même la manche avec au moins 50 s / 60 s au compteur
	if state in ["idle", "break", "explore", "pre_endless"] and not Settings.test_mode:
		for p in players:
			if countdown >= 50.0:
				p.add_stat("launch_50")
			if countdown >= 60.0:
				p.add_stat("launch_60")
	match state:
		"pre_endless":
			_start_endless()
		"idle":
			if not Settings.test_mode:
				_carry_over(countdown)
			_start_wave(1)
		"break":
			_carry_over(countdown)
			_start_wave(wave + 1)
		"explore":
			if zone == 2 or zone == 4 or zone == 5:
				if not Settings.test_mode:
					_carry_over(countdown)
				if orb2_beacon and is_instance_valid(orb2_beacon):
					orb2_beacon.queue_free()
					orb2_beacon = null
				_start_wave(1)


## La création d'arme se débloque à la 2e sphère.
func crafting_unlocked() -> bool:
	return zone >= 2


func _carry_over(remaining: float) -> void:
	carry_time = remaining * CARRY_RATIO
	if carry_time > 1.0:
		hud.flash_message("%d s de préparation reportées à la prochaine pause" % int(carry_time))


## Repousse les squelettes autour d'un point (retour d'un joueur).
func knockback_around(pos: Vector3, radius: float, strength: float) -> void:
	for z in get_tree().get_nodes_in_group("zombie"):
		var d: Vector3 = z.global_position - pos
		d.y = 0.0
		if d.length() < radius:
			var dir := d.normalized() if d.length() > 0.1 else Vector3(1, 0, 0)
			z.knockback(dir * strength * (1.0 - d.length() / radius * 0.5))
	spawn_impact(pos + Vector3.UP, Vector3.UP, Color(0.6, 0.9, 1.0), 30, 2.5)
	Sfx.play_3d("break", pos, 2.0, 1.4)


# ------------------------------------------------------------------ joueurs et écran scindé

## Ajoute un joueur avec ses périphériques, sa vue (caméra) et son interface.
func add_player(use_kbm: bool, pad_id: int) -> Node:
	var idx := players.size()
	GameInput.setup_player(idx, use_kbm, pad_id)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_PASS
	# toujours actif : sinon, jeu en pause (menus), les clics souris n'atteignent plus l'interface
	container.process_mode = Node.PROCESS_MODE_ALWAYS
	view_root.add_child(container)
	var sv := SubViewport.new()
	sv.world_3d = get_viewport().world_3d
	sv.msaa_3d = Viewport.MSAA_2X
	sv.audio_listener_enable_3d = idx == 0
	sv.handle_input_locally = false
	container.add_child(sv)
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.far = 500.0
	# copiée à chaque image depuis la caméra du joueur (_sync_views) : PAS d'interpolation physique, sinon
	# elle est rendue en retard et par à-coups (pas physiques) alors que l'arme et les bras, sous la caméra
	# du joueur, sont exacts → l'arme semblait trembler d'avant en arrière en marchant
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sv.add_child(cam)
	cam.current = true
	var h = HudScript.new()
	sv.add_child(h)
	h.main = self
	h.minimap.main = self
	h.menu_pressed.connect(_to_menu)
	h.retry_pressed.connect(_retry)
	var p = PlayerScript.new()
	p.index = idx
	p.kbm = use_kbm
	p.pad = pad_id
	p.main = self
	p.hud = h
	h.player = p
	h.minimap.player = p
	p.position = orb.global_position + Vector3(idx * 2.0, 0.2, 8)
	add_child(p)
	p.died.connect(_on_player_died.bind(p))
	if Settings.test_mode:
		_apply_test_mode(p)
	players.append(p)
	huds.append(h)
	hud.huds = huds
	views.append({"container": container, "viewport": sv, "camera": cam})
	# ce que chaque caméra voit : pas son propre corps, pas l'arme en main de l'autre
	for i in players.size():
		var mask := 0xFFFFF
		for q in players:
			if q.index == i:
				mask &= ~q.body_layer()
			else:
				mask &= ~q.view_layer() & ~q.arms_layer()
		views[i]["camera"].cull_mask = mask
	_layout_views()
	if router and is_instance_valid(router):
		move_child(router, get_child_count() - 1)
	return p


## Mode test : toutes les armes, ressources illimitées, pierre débloquée.
func _apply_test_mode(p) -> void:
	p.test_mode = true
	rifle_craftable = true
	p.unlock_rifle()
	p.unlock_cryo()
	p.unlock_shock()
	p.unlock_sniper()
	p.unlock_zeus()
	p.set_loadout(0, p.W.PISTOL)
	p.set_loadout(1, p.W.RIFLE)
	p._select_weapon(p.W.PISTOL)


func _layout_views() -> void:
	var n := views.size()
	for i in n:
		var c: SubViewportContainer = views[i]["container"]
		c.anchor_top = 0.0
		c.anchor_bottom = 1.0
		c.anchor_left = float(i) / n
		c.anchor_right = float(i + 1) / n
		c.offset_left = 2.0 if i > 0 else 0.0
		c.offset_right = -2.0 if i < n - 1 else 0.0
		c.offset_top = 0.0
		c.offset_bottom = 0.0


## Caméras des vues = caméras des joueurs ; en écran scindé, l'interface est dessinée
## sur une toile un peu plus grande puis réduite pour tenir dans la moitié d'écran.
func _sync_views() -> void:
	for i in players.size():
		var v: Dictionary = views[i]
		var pc: Camera3D = players[i].cam
		var vc: Camera3D = v["camera"]
		vc.global_transform = pc.global_transform
		vc.fov = pc.fov
		vc.h_offset = pc.h_offset
		vc.v_offset = pc.v_offset
		var sv: SubViewport = v["viewport"]
		var want := Vector2i.ZERO
		if players.size() > 1:
			want = Vector2i(int(sv.size.x * 1.3), int(sv.size.y * 1.3))
		if sv.size_2d_override != want:
			sv.size_2d_override = want
			sv.size_2d_override_stretch = want != Vector2i.ZERO


## Arrivée du joueur 2 en cours de partie : Start sur une manette libre,
## ou Entrée au clavier si le joueur 1 joue à la manette.
func try_join(ev: InputEvent) -> bool:
	var p1 = players[0]
	if ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START:
		var p1_pad: int = GameInput.prev_pad if GameInput.prev_kind == "pad" else -1
		if GameInput.prev_kind == "pad" and ev.device == p1_pad:
			return false   # c'est le joueur 1 qui veut mettre pause
		_reassign_p1(true, p1_pad if p1_pad != ev.device else -1)
		add_player(false, ev.device)
		_announce_join()
		return true
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.physical_keycode == KEY_ENTER or ev.physical_keycode == KEY_KP_ENTER):
		if GameInput.prev_kind == "pad" or (p1.pad >= 0 and not p1.kbm):
			_reassign_p1(false, GameInput.prev_pad if GameInput.prev_pad >= 0 else 0)
			add_player(true, -1)
			_announce_join()
			return true
	return false


## Donne une manette à un joueur (en gardant son clavier/souris s'il en avait un).
func assign_pad(index: int, pad_id: int) -> void:
	var p = players[index]
	p.pad = pad_id
	GameInput.setup_player(index, p.kbm, pad_id)
	p.hud.flash_message("Manette connectée au joueur %d" % (index + 1))


func _reassign_p1(use_kbm: bool, pad_id: int) -> void:
	var p1 = players[0]
	p1.kbm = use_kbm
	p1.pad = pad_id
	GameInput.setup_player(0, use_kbm, pad_id)


func _announce_join() -> void:
	var p2 = players[1]
	p2.wood = 60
	hud.show_center("JOUEUR 2 !", "Écran scindé : chacun ses ressources, son inventaire et ses armes.", 3.0)
	refresh_mouse()


func nearest_player(pos: Vector3):
	var best = null
	var bd := INF
	for p in players:
		if p.dead:
			continue
		var d: float = p.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = p
	return best if best else players[0]


## Plus haut niveau d'amélioration des barbelés parmi les joueurs.
func wire_level(branch: String) -> int:
	var lvl := 0
	for p in players:
		lvl = maxi(lvl, p.upgrades["wire"][branch])
	return lvl


## Os laissés par un squelette : 50 % de chance d'un os ; boss de vague : os imposant ;
## archer : os en flèche. (Le titan laisse un tas d'os imposant.)
const BONE_CHANCE := 0.5
func drop_bones(z) -> void:
	var kind := ""
	if z.is_boss:
		kind = "big_bone"
	elif z.archer:
		kind = "arrow_bone"
	elif rng.randf() < BONE_CHANCE:
		kind = "bone"
	if kind != "":
		spawn_resource_drop(kind, 1, z.global_position, null)


func spawn_resource_drop(kind: String, amount: int, pos: Vector3, from_player) -> void:
	var d := DropScript.new()
	d.main = self
	d.kind = kind
	d.amount = amount
	d.dropper = from_player
	d.position = Vector3(pos.x, _floor_y(pos) + 0.05, pos.z)
	add_child(d)


## Hauteur du sol sous un point (île de nuages, constructions, terrain).
func _floor_y(pos: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 1.5, pos + Vector3.DOWN * 80.0, 1 | 8)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if not r.is_empty() else 0.0


## Souris visible si le joueur clavier/souris a un menu ouvert, ou si le jeu est en pause.
func refresh_mouse() -> void:
	var visible := get_tree().paused
	for p in players:
		if p.kbm and p.hud and p.hud.menu_open():
			visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED


func on_pause_changed(from_hud, paused: bool) -> void:
	for h in huds:
		if h != from_hud:
			if paused:
				h.show_center("PAUSE", "Un joueur a mis le jeu en pause", 600.0)
			else:
				h.show_center("", "", 0.01)


func _finish(victory: bool) -> void:
	if state == "won" or state == "lost":
		return
	state = "won" if victory else "lost"
	if endless_t > 0.0:
		Chal.record_endless(endless_t)
	if victory:
		Sfx.play("win")
		hud.show_end("VICTOIRE !", "Les 10 vagues ont été repoussées. La sphère est sauve.")
	elif endless_t > 0.0:
		Sfx.play("lose")
		var best := _best_endless()
		var record := endless_t > best
		if record:
			_save_best_endless(endless_t)
		hud.show_end("FIN DE LA DÉFENSE", "Tu as tenu %s (niveau %d atteint).%s" % [_fmt_time(endless_t), ENDLESS_START_LEVEL + int(endless_t / ENDLESS_LEVEL_EVERY),
			"\nNOUVEAU RECORD !" if record else "\nRecord : %s" % _fmt_time(best)])
	else:
		Sfx.play("lose")
		hud.show_end("DÉFAITE", "La sphère a été détruite à la vague %d." % wave)
	get_tree().paused = true


func save_now() -> void:
	if world and state == "world":
		SaveGame.save(self)


## Fermeture de la fenêtre : on sauvegarde l'aventure.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and world and state == "world":
		SaveGame.save(self)


func _retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	if world and state == "world":
		SaveGame.save(self)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

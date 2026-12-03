extends Control
## Barre d'expérience de l'aventure, en bas de l'écran : cadre peint (bois sculpté, liseré doré, runes ;
## assets/ui/xp_frame.png, généré sur OpenArt) avec le niveau dans le médaillon de gauche ; remplissage
## vert-turquoise dans la rainure, reflet qui défile ; éclat et « +5 XP » quand on gagne de l'expérience.

const Prog = preload("res://scripts/progression.gd")

var shown := 0.0        # remplissage affiché (rattrape le vrai en douceur)
var gain_t := 0.0       # éclat après un gain
var gain_txt := ""
var _t := 0.0
var _last_xp := -1
var _last_level := -1
const AD = preload("res://scripts/adventure_data.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	gain_t = maxf(gain_t - delta, 0.0)
	var info := Prog.level_info()
	var ratio: float = 0.0 if int(info[2]) <= 0 else float(info[1]) / float(info[2])
	if _last_xp >= 0 and Settings.xp > _last_xp:
		gain_txt = "+%d XP" % (Settings.xp - _last_xp)
		gain_t = 1.8
	_last_xp = Settings.xp
	# niveau gagné : annonce + points de caractéristiques
	var lv: int = info[0]
	if _last_level > 0 and lv > _last_level:
		var h = get_parent()
		while h and not h.has_method("show_center"):
			h = h.get_parent()
		if h:
			h.show_center("NIVEAU %d !" % lv, "+%d points de caractéristiques · +%d PV maximum · inventaire, onglet PERSONNAGE" % [(lv - _last_level) * int(AD.V["stats.points_per_level"]), (lv - _last_level) * int(AD.V.get("stats.hp_per_level", 0))], 3.5)
			var pl = h.get("player")   # les PV maximum gagnés s'ajoutent aussi aux PV actuels
			if pl and pl.has_method("max_hp"):
				pl.hp = minf(pl.max_hp(), pl.hp + (lv - _last_level) * float(AD.V.get("stats.hp_per_level", 0)))
		Sfx.play("coin", 0.0, 1.5)
	_last_level = lv
	shown = move_toward(shown, ratio, delta * 0.8) if absf(shown - ratio) > 0.002 else ratio
	queue_redraw()


const FRAME := "res://assets/ui/xp_frame.png"   # cadre peint (OpenArt) : 1100 × 157
const GROOVE := Rect2(177, 54, 864, 50)          # rainure (transparente) dans le cadre
const MED_C := Vector2(109, 78.5)                # médaillon du niveau
const MED_R := 53.0
var frame_tex: Texture2D


func _draw() -> void:
	var info := Prog.level_info()
	var font := ThemeDB.fallback_font
	if frame_tex == null and ResourceLoader.exists(FRAME):
		frame_tex = load(FRAME)
	var k := size.x / 1100.0
	var fh := 157.0 * k
	var y0 := size.y - fh
	var bar := Rect2(Vector2(GROOVE.position.x * k, y0 + GROOVE.position.y * k), GROOVE.size * k)
	var glow := gain_t / 1.8
	# fond de la rainure, puis remplissage vert mousse -> turquoise avec reflet et vague lumineuse
	draw_rect(bar.grow(2.0), Color(0.03, 0.04, 0.05))
	var w := bar.size.x
	var h := bar.size.y
	var fw := w * clampf(shown, 0.0, 1.0)
	if fw > 1.0:
		var steps := 32
		for i in steps:
			var a := float(i) / steps
			if a * w >= fw:
				break
			var seg := Rect2(bar.position.x + a * w, bar.position.y, minf(w / steps + 1.0, fw - a * w), h)
			draw_rect(seg, Color(0.3, 0.7, 0.34).lerp(Color(0.32, 0.95, 0.85), a).lerp(Color(1, 1, 0.8), glow * 0.35))
		draw_rect(Rect2(bar.position + Vector2(0, h * 0.12), Vector2(fw, h * 0.22)), Color(1, 1, 1, 0.25))
		draw_rect(Rect2(bar.position + Vector2(0, h * 0.75), Vector2(fw, h * 0.25)), Color(0, 0, 0, 0.18))
		var sx := fposmod(_t * 180.0, w + 140.0) - 70.0
		for j in 10:
			var xx := sx + j * 4.0
			if xx > 0.0 and xx < fw:
				draw_rect(Rect2(bar.position.x + xx, bar.position.y, 4.0, h), Color(1, 1, 1, 0.13 * sin(PI * j / 10.0)))
	# médaillon : fond sombre
	var mc := Vector2(MED_C.x * k, y0 + MED_C.y * k)
	draw_circle(mc, MED_R * k + 1.0, Color(0.06, 0.12, 0.1).lerp(Color(0.25, 0.4, 0.3), glow))
	# cadre peint par-dessus
	if frame_tex:
		draw_texture_rect(frame_tex, Rect2(0, y0, size.x, fh), false, Color(1, 1, 1).lerp(Color(1.25, 1.2, 1.0), glow))
	# niveau dans le médaillon
	var lv := str(info[0])
	var lw := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	_outlined(font, mc + Vector2(-lw * 0.5, 10.0), lv, 26, Color(1.0, 0.92, 0.6))
	var nw := font.get_string_size("NIV", HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_outlined(font, mc + Vector2(-nw * 0.5, -10.0), "NIV", 10, Color(0.85, 0.8, 0.6))
	# texte dans la barre
	var txt := "%d / %d XP" % [info[1], info[2]]
	if info[3]:
		txt += "  ·  niveau maximum pour l'instant"
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_outlined(font, Vector2(bar.position.x + (w - tw) * 0.5, bar.position.y + h * 0.5 + 5.0), txt, 14, Color(0.97, 0.95, 0.86))
	if gain_t > 0.0:
		var gw := font.get_string_size(gain_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_outlined(font, Vector2(bar.position.x + w - gw, bar.position.y - 12.0 - (1.0 - glow) * 12.0), gain_txt, 20, Color(0.6, 1.0, 0.7, glow))


func _rounded(r: Rect2, c: Color, rad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, r)


func _outlined(font: Font, at: Vector2, t: String, sz: int, c: Color) -> void:
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, at + o * 1.5, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.06, 0.04, 0.03, c.a))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

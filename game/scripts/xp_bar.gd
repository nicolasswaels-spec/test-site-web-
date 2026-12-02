extends Control
## Barre d'expérience de l'aventure, en bas de l'écran : médaillon du niveau (bois et or) à gauche,
## longue barre gravée (cadre d'écorce, liseré doré, crans tous les 10 %), remplissage vert-turquoise
## avec un reflet qui défile ; la barre s'anime quand on gagne de l'expérience (« +5 XP »).

const Prog = preload("res://scripts/progression.gd")

var shown := 0.0        # remplissage affiché (rattrape le vrai en douceur)
var gain_t := 0.0       # éclat après un gain
var gain_txt := ""
var _t := 0.0
var _last_xp := -1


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
	shown = move_toward(shown, ratio, delta * 0.8) if absf(shown - ratio) > 0.002 else ratio
	queue_redraw()


func _draw() -> void:
	var info := Prog.level_info()
	var font := ThemeDB.fallback_font
	var h := 16.0
	var med_r := 22.0
	var x0 := med_r * 2.0 + 6.0
	var y0 := size.y - h - 8.0
	var w := size.x - x0 - 6.0
	var bar := Rect2(x0, y0, w, h)
	var glow := gain_t / 1.8
	# cadre : écorce sombre, liseré doré, ombre
	_rounded(bar.grow(6.0), Color(0, 0, 0, 0.45), 10.0)
	_rounded(bar.grow(5.0), Color(0.22, 0.13, 0.07), 9.0)
	_rounded(bar.grow(3.0), Color(0.78, 0.6, 0.28).lerp(Color(1, 0.9, 0.5), glow), 7.0)
	_rounded(bar.grow(1.5), Color(0.12, 0.07, 0.04), 6.0)
	_rounded(bar, Color(0.05, 0.07, 0.06), 5.0)
	# remplissage : dégradé vert mousse -> turquoise, reflet en haut, vague lumineuse
	var fw := w * clampf(shown, 0.0, 1.0)
	if fw > 1.0:
		var steps := 24
		for i in steps:
			var a := float(i) / steps
			var b := float(i + 1) / steps
			if a * w >= fw:
				break
			var seg := Rect2(x0 + a * w, y0, minf((b - a) * w, fw - a * w), h)
			draw_rect(seg, Color(0.32, 0.72, 0.36).lerp(Color(0.3, 0.95, 0.85), a).lerp(Color(1, 1, 0.8), glow * 0.35))
		draw_rect(Rect2(x0, y0 + 2.0, fw, 3.0), Color(1, 1, 1, 0.28))
		var sx := fposmod(_t * 160.0, w + 120.0) - 60.0
		if sx < fw:
			for k in 8:
				var xx := sx + k * 4.0
				if xx > 0.0 and xx < fw:
					draw_rect(Rect2(x0 + xx, y0, 4.0, h), Color(1, 1, 1, 0.12 * sin(PI * k / 8.0)))
	# crans gravés tous les 10 %
	for i in range(1, 10):
		var xx := x0 + w * i / 10.0
		draw_line(Vector2(xx, y0 + 3), Vector2(xx, y0 + h - 3), Color(0, 0, 0, 0.35), 1.5)
		draw_line(Vector2(xx + 1, y0 + 3), Vector2(xx + 1, y0 + h - 3), Color(1, 0.9, 0.6, 0.12), 1.0)
	# texte au-dessus de la barre
	var txt := "%d / %d XP" % [info[1], info[2]]
	if info[3]:
		txt += "   ·   niveau maximum pour l'instant"
	_outlined(font, Vector2(x0 + 4.0, y0 - 9.0), txt, 15, Color(0.95, 0.92, 0.8))
	if gain_t > 0.0:
		var gw := font.get_string_size(gain_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_outlined(font, Vector2(x0 + w - gw - 4.0, y0 - 9.0 - (1.0 - glow) * 10.0), gain_txt, 18, Color(0.6, 1.0, 0.7, glow))
	# médaillon du niveau
	var mc := Vector2(med_r + 2.0, y0 + h * 0.5 - 4.0)
	draw_circle(mc + Vector2(0, 2), med_r + 3.0, Color(0, 0, 0, 0.45))
	draw_circle(mc, med_r + 2.0, Color(0.22, 0.13, 0.07))
	draw_circle(mc, med_r, Color(0.85, 0.66, 0.3).lerp(Color(1, 0.92, 0.55), glow))
	draw_circle(mc, med_r - 3.0, Color(0.16, 0.1, 0.06))
	draw_circle(mc, med_r - 5.0, Color(0.1, 0.22, 0.16))
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		draw_circle(mc + Vector2(cos(a), sin(a)) * (med_r - 1.5), 1.6, Color(0.35, 0.22, 0.1))
	var lv := str(info[0])
	var lw := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_outlined(font, mc + Vector2(-lw * 0.5, 8.0), lv, 22, Color(1.0, 0.92, 0.6))
	var nv := "NIV"
	var nw := font.get_string_size(nv, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_outlined(font, mc + Vector2(-nw * 0.5, -8.0), nv, 10, Color(0.85, 0.8, 0.6))


func _rounded(r: Rect2, c: Color, rad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, r)


func _outlined(font: Font, at: Vector2, t: String, sz: int, c: Color) -> void:
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, at + o * 1.5, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.06, 0.04, 0.03, c.a))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

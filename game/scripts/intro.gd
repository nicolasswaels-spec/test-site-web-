extends Control
## Cinématique d'introduction (vidéo générée avec OpenArt, montée en un seul fichier Ogg Theora),
## avec les sous-titres des répliques. Échap / Entrée / Start / clic : passer. À la fin : le monde ouvert.

const VIDEO := "res://assets/cinematics/intro.ogv"
## Sous-titres : [début (s), fin (s), texte]. Les temps suivent le montage (voir tools/assemble_intro.py).
const SUBS_FILE := "res://assets/cinematics/intro_subs.json"
const NEXT := "res://scenes/main.tscn"

var player: VideoStreamPlayer
var sub: Label
var subs: Array = []
var done := false


func _ready() -> void:
	Settings.world_mode = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if not ResourceLoader.exists(VIDEO):
		_finish()
		return
	player = VideoStreamPlayer.new()
	player.stream = load(VIDEO)
	player.expand = true
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.volume_db = -2.0
	add_child(player)
	player.finished.connect(_finish)
	player.play()
	if FileAccess.file_exists(SUBS_FILE):
		subs = JSON.parse_string(FileAccess.get_file_as_string(SUBS_FILE))
	sub = Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	sub.add_theme_constant_override("outline_size", 10)
	sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub.offset_left = -700
	sub.offset_right = 700
	sub.offset_top = -150
	sub.offset_bottom = -70
	add_child(sub)
	var hint := Label.new()
	hint.text = "Échap / Start : passer"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.offset_left = -260
	hint.offset_top = 20
	hint.offset_right = -24
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)


func _process(_d: float) -> void:
	if player == null or sub == null:
		return
	var t := player.stream_position
	var txt := ""
	for s in subs:
		if t >= s[0] and t < s[1]:
			txt = s[2]
	sub.text = txt


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("ui_accept") \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START) \
			or (ev is InputEventMouseButton and ev.pressed):
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	if player:
		player.stop()
	get_tree().change_scene_to_file.call_deferred(NEXT)

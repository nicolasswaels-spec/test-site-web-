extends Node
## Navigation au stick gauche dans les menus « natifs » (menu principal...) : les mouvements bruts du
## stick arrivaient en rafale et sautaient plusieurs boutons d'un coup (ils sont retirés des actions ui_*
## dans input_setup.gd) ; ici on envoie une seule action ui_* quand on pousse, puis une répétition
## régulière si on maintient.

var _dir := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return
	var v := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y))
	var d := Vector2.ZERO
	if v.length() > 0.55:
		d = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
	if d == Vector2.ZERO:
		_dir = d
		return
	if d != _dir:
		_dir = d
		_t = 0.38
		_send(d)
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.13
		_send(d)


func _send(d: Vector2) -> void:
	var name := "ui_down"
	if d.y < 0:
		name = "ui_up"
	elif d.x < 0:
		name = "ui_left"
	elif d.x > 0:
		name = "ui_right"
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = name
		e.pressed = pressed
		Input.parse_input_event(e)

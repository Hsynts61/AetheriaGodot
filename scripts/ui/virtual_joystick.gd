class_name VirtualJoystick
extends Control
## Mobil 360° Analog Dokunmatik Joystick (Başparmak Bölgesi)

signal vector_changed(vec: Vector2)

var output := Vector2.ZERO
var _touch_idx := -1
var _knob_offset := Vector2.ZERO
const MAX_RADIUS := 44.0

func _ready() -> void:
	custom_minimum_size = Vector2(132, 132)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed and _touch_idx == -1:
			_touch_idx = ev.index
			_update_knob(ev.position)
		elif not ev.pressed and ev.index == _touch_idx:
			_reset_knob()
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _touch_idx:
			_update_knob(ev.position)
	elif event is InputEventMouseButton:
		var ev := event as InputEventMouseButton
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_touch_idx = 99
				_update_knob(ev.position)
			else:
				_reset_knob()
	elif event is InputEventMouseMotion and _touch_idx == 99:
		_update_knob((event as InputEventMouseMotion).position)

func _update_knob(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	if delta.length() > MAX_RADIUS:
		delta = delta.normalized() * MAX_RADIUS
	_knob_offset = delta
	output = delta / MAX_RADIUS
	vector_changed.emit(output)
	queue_redraw()

func _reset_knob() -> void:
	_touch_idx = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	vector_changed.emit(output)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var base_r := minf(size.x, size.y) * 0.46
	draw_circle(center, base_r, Color(0.04, 0.06, 0.11, 0.65))
	draw_arc(center, base_r, 0.0, TAU, 48, Color("#eab308", 0.55), 2.5, true)
	draw_arc(center, base_r * 0.66, 0.0, TAU, 36, Color(1, 1, 1, 0.18), 1.2, true)
	var knob_pos := center + _knob_offset
	draw_circle(knob_pos, 24.0, Color("#294A85"))
	draw_arc(knob_pos, 24.0, 0.0, TAU, 32, Color("#facc15"), 2.5, true)

extends Control
class_name AlphaJoystick

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_center: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
@export var max_radius: float = 64.0
@export var deadzone: float = 0.12

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_visuals()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_reset_visuals()

func _reset_visuals() -> void:
	_base_center = size * 0.5
	_knob_pos = _base_center
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed:
			if _touch_index == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
				_touch_index = event.index
				_update_knob(local_pos)
				get_viewport().set_input_as_handled()
		else:
			if event.index == _touch_index:
				_touch_index = -1
				output = Vector2.ZERO
				_knob_pos = _base_center
				queue_redraw()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		_update_knob(local_pos)
		get_viewport().set_input_as_handled()

func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _base_center
	var dist := delta.length()
	if dist > max_radius:
		delta = delta.normalized() * max_radius
	_knob_pos = _base_center + delta
	var norm := delta / max_radius
	if norm.length() < deadzone:
		output = Vector2.ZERO
	else:
		output = norm
	queue_redraw()

func _draw() -> void:
	draw_circle(_base_center, max_radius, Color(0.08, 0.09, 0.08, 0.38))
	draw_arc(_base_center, max_radius, 0.0, TAU, 36, Color(0.76, 0.72, 0.62, 0.42), 2.5)
	draw_circle(_knob_pos, max_radius * 0.42, Color(0.78, 0.74, 0.65, 0.48))
	draw_arc(_knob_pos, max_radius * 0.42, 0.0, TAU, 24, Color(0.92, 0.88, 0.78, 0.65), 2.0)

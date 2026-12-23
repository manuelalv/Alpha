extends Node3D
class_name InteractiveDoor

@export var door_label: String = "Puerta"
@export var is_locked: bool = false
@export var permanently_sealed: bool = false
@export var required_key_id: String = ""
@export var locked_message: String = "El cerrojo está atascado desde adentro. No logra abrirse."
@export var open_angle_deg: float = 92.0

var is_open: bool = false
var _busy: bool = false
var _pivot: Node3D
var _leaf_body: StaticBody3D
var _sfx_creak: AudioStreamPlayer3D
var _sfx_locked: AudioStreamPlayer3D

func _ready() -> void:
	var frame_sc: PackedScene = load("res://assets/models/door_frame.glb")
	if frame_sc:
		add_child(frame_sc.instantiate())

	_pivot = Node3D.new()
	_pivot.position = Vector3(-0.54, 0, 0)
	add_child(_pivot)

	var leaf_sc: PackedScene = load("res://assets/models/door_leaf.glb")
	if leaf_sc:
		_pivot.add_child(leaf_sc.instantiate())

	# Colisionador sólido en la hoja de la puerta
	_leaf_body = StaticBody3D.new()
	_leaf_body.collision_layer = 1
	_leaf_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.08, 2.22, 0.14)
	cs.shape = box
	cs.position = Vector3(0.54, 1.11, 0)
	_leaf_body.add_child(cs)
	_pivot.add_child(_leaf_body)

	_sfx_creak = AudioStreamPlayer3D.new()
	_sfx_creak.stream = load("res://assets/audio/door_creak.wav")
	_sfx_creak.volume_db = -3.0
	add_child(_sfx_creak)

	_sfx_locked = AudioStreamPlayer3D.new()
	_sfx_locked.stream = load("res://assets/audio/door_locked.wav")
	_sfx_locked.volume_db = -2.0
	add_child(_sfx_locked)

func get_prompt() -> String:
	if is_open:
		return "Cerrar %s" % door_label
	return "Abrir %s" % door_label

func interact(owned_keys: Dictionary) -> String:
	if _busy:
		return ""
	if permanently_sealed:
		_play_rattle()
		return locked_message

	if is_locked:
		if not required_key_id.is_empty() and owned_keys.get(required_key_id, false):
			is_locked = false
			_toggle_open()
			return "Usaste la llave para desbloquear %s." % door_label
		_play_rattle()
		return locked_message

	_toggle_open()
	return ""

func _play_rattle() -> void:
	_busy = true
	if _sfx_locked.stream:
		_sfx_locked.play()
	var tw := create_tween()
	tw.tween_property(_pivot, "rotation_degrees:y", 3.8, 0.06)
	tw.tween_property(_pivot, "rotation_degrees:y", -1.2, 0.06)
	tw.tween_property(_pivot, "rotation_degrees:y", 3.0, 0.07)
	tw.tween_property(_pivot, "rotation_degrees:y", 0.0, 0.09)
	tw.tween_callback(func(): _busy = false)

func _toggle_open() -> void:
	_busy = true
	is_open = not is_open
	if _sfx_creak.stream:
		_sfx_creak.pitch_scale = randf_range(0.92, 1.08)
		_sfx_creak.play()
	# Desactiva colisión al abrir para permitir el paso limpio al interior
	_leaf_body.collision_layer = 0 if is_open else 1
	var target_deg := open_angle_deg if is_open else 0.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_pivot, "rotation_degrees:y", target_deg, 0.65)
	tw.tween_callback(func(): _busy = false)

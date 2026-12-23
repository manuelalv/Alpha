extends Node3D
class_name InteractiveLocker

@export var locker_label: String = "Casillero"
@export var is_jammed: bool = false
@export var jammed_message: String = "La puerta está atascada por el óxido. No logras abrir el casillero."
@export var empty_message: String = "El casillero está vacío, solo polvo y humedad."
@export var hidden_item_id: String = ""

var is_open: bool = false
var item_taken: bool = false
var _busy: bool = false
var _pivot: Node3D
var _hidden_visual: Node3D
var _sfx_open: AudioStreamPlayer3D
var _sfx_jammed: AudioStreamPlayer3D

func _ready() -> void:
	var frame_sc: PackedScene = load("res://assets/models/locker_frame.glb")
	if frame_sc:
		add_child(frame_sc.instantiate())

	# Colisionador del cuerpo del casillero
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.62, 2.02, 0.54)
	cs.shape = box
	cs.position = Vector3(0, 1.01, 0)
	sb.add_child(cs)
	add_child(sb)

	# Puerta montada en su bisagra izquierda frontal
	_pivot = Node3D.new()
	_pivot.position = Vector3(-0.26, 0, -0.25)
	add_child(_pivot)

	var door_sc: PackedScene = load("res://assets/models/locker_door.glb")
	if door_sc:
		_pivot.add_child(door_sc.instantiate())

	# Si hay un objeto oculto dentro, lo colocamos discretamente en el estante interior (invisible hasta abrir)
	if not hidden_item_id.is_empty():
		var k_sc: PackedScene = load("res://assets/models/key_item.glb")
		if k_sc:
			_hidden_visual = k_sc.instantiate()
			_hidden_visual.position = Vector3(0.02, 1.01, 0.04)
			_hidden_visual.rotation_degrees = Vector3(85, 22, 0)
			_hidden_visual.scale = Vector3(0.85, 0.85, 0.85)
			_hidden_visual.visible = false
			add_child(_hidden_visual)

	_sfx_open = AudioStreamPlayer3D.new()
	_sfx_open.stream = load("res://assets/audio/locker_open.wav")
	_sfx_open.volume_db = -3.0
	add_child(_sfx_open)

	_sfx_jammed = AudioStreamPlayer3D.new()
	_sfx_jammed.stream = load("res://assets/audio/door_locked.wav")
	_sfx_jammed.volume_db = -2.0
	add_child(_sfx_jammed)

func get_prompt() -> String:
	if not is_open:
		return "Abrir %s" % locker_label
	if not hidden_item_id.is_empty() and not item_taken:
		return "Inspeccionar objeto dentro de %s" % locker_label
	return "Cerrar %s" % locker_label

# Devuelve un Dictionary: {"action": "jammed"|"opened"|"closed"|"take_item"|"busy", "message": String, "item_id": String}
func interact() -> Dictionary:
	if _busy:
		return {"action": "busy", "message": "", "item_id": ""}

	if is_jammed:
		_play_jammed_anim()
		return {"action": "jammed", "message": jammed_message, "item_id": ""}

	if not is_open:
		_open_locker()
		var msg := "Algo metálico brilla en el estante interior..." if (not hidden_item_id.is_empty() and not item_taken) else empty_message
		return {"action": "opened", "message": msg, "item_id": ""}

	if not hidden_item_id.is_empty() and not item_taken:
		item_taken = true
		if _hidden_visual:
			_hidden_visual.visible = false
		return {"action": "take_item", "message": "", "item_id": hidden_item_id}

	_close_locker()
	return {"action": "closed", "message": "", "item_id": ""}

func _play_jammed_anim() -> void:
	_busy = true
	if _sfx_jammed.stream:
		_sfx_jammed.pitch_scale = randf_range(0.95, 1.12)
		_sfx_jammed.play()
	# Animación visible de forcejeo: la puerta intenta abrirse un poco y rebota cerrada dos veces
	var tw := create_tween()
	tw.tween_property(_pivot, "rotation_degrees:y", -6.5, 0.07)
	tw.tween_property(_pivot, "rotation_degrees:y", 0.0, 0.06)
	tw.tween_property(_pivot, "rotation_degrees:y", -4.5, 0.07)
	tw.tween_property(_pivot, "rotation_degrees:y", 0.0, 0.08)
	tw.tween_callback(func(): _busy = false)

func _open_locker() -> void:
	_busy = true
	is_open = true
	if _hidden_visual and not item_taken:
		_hidden_visual.visible = true
	if _sfx_open.stream:
		_sfx_open.pitch_scale = randf_range(0.92, 1.08)
		_sfx_open.play()
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "rotation_degrees:y", -104.0, 0.55)
	tw.tween_callback(func(): _busy = false)

func _close_locker() -> void:
	_busy = true
	is_open = false
	if _sfx_open.stream:
		_sfx_open.pitch_scale = 0.85
		_sfx_open.play()
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_pivot, "rotation_degrees:y", 0.0, 0.42)
	tw.tween_callback(func():
		if _hidden_visual:
			_hidden_visual.visible = false
		_busy = false
	)

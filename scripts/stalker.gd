extends Node3D
class_name StalkerEntity

signal caught_player

@export var patrol_speed: float = 1.45
@export var chase_speed: float = 2.15
@export var detection_range: float = 7.2
@export var catch_distance: float = 1.15

var waypoints: Array[Vector3] = []
var current_wp: int = 0
var player: Node3D = null
var active: bool = true
var sway_time: float = 0.0
var model: Node3D = null

func _ready() -> void:
	var scene: PackedScene = load("res://assets/models/stalker_entity.glb")
	if scene:
		model = scene.instantiate()
		model.scale = Vector3(1.05, 1.05, 1.05)
		add_child(model)

func get_distance_to_player() -> float:
	if player == null:
		return 999.0
	return global_position.distance_to(player.global_position)

func _process(delta: float) -> void:
	if not active or player == null:
		return

	sway_time += delta
	if model:
		model.rotation.z = sin(sway_time * 2.1) * 0.06
		model.position.y = abs(sin(sway_time * 3.4)) * 0.035

	var dist := get_distance_to_player()
	if dist <= catch_distance:
		active = false
		caught_player.emit()
		return

	var target := global_position
	var speed := patrol_speed
	if dist < detection_range:
		# Persecución tensa en la niebla (lenta estilo Silent Hill)
		target = Vector3(player.global_position.x, global_position.y, player.global_position.z)
		speed = chase_speed
	elif waypoints.size() > 0:
		target = waypoints[current_wp]
		if global_position.distance_to(target) < 0.65:
			current_wp = (current_wp + 1) % waypoints.size()
			target = waypoints[current_wp]

	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() > 0.05:
		var dir := to_target.normalized()
		global_position += dir * speed * delta
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, delta * 3.8)

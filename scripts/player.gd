extends CharacterBody3D
class_name PlayerController

signal interact_pressed
signal flashlight_toggled(is_on: bool)

@export var walk_speed: float = 3.2
@export var sprint_speed: float = 5.4
@export var mouse_sensitivity: float = 0.0028
@export var touch_look_sensitivity: float = 0.0055

var yaw: float = 0.0
var pitch: float = 0.0
var flashlight_on: bool = true
var sprinting: bool = false
var locked_input: bool = false
var bob_timer: float = 0.0
var step_timer: float = 0.0
var _look_touch_id: int = -1

var virtual_joystick: AlphaJoystick = null
var camera: Camera3D
var flashlight: SpotLight3D
var sfx_click: AudioStreamPlayer
var sfx_step: AudioStreamPlayer

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.68
	col.shape = cap
	col.position = Vector3(0, 0.84, 0)
	add_child(col)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.56, 0)
	camera.fov = 66.0
	camera.near = 0.08
	camera.far = 42.0
	add_child(camera)

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.18, -0.14, -0.12)
	flashlight.light_color = Color(1.0, 0.94, 0.80)
	flashlight.light_energy = 5.8
	flashlight.spot_range = 17.5
	flashlight.spot_angle = 30.0
	flashlight.spot_attenuation = 1.15
	flashlight.shadow_enabled = true
	camera.add_child(flashlight)

	sfx_click = AudioStreamPlayer.new()
	sfx_click.stream = load("res://assets/audio/flashlight_click.wav")
	sfx_click.volume_db = -3.0
	add_child(sfx_click)

	sfx_step = AudioStreamPlayer.new()
	sfx_step.stream = load("res://assets/audio/footstep.wav")
	sfx_step.volume_db = -8.0
	add_child(sfx_step)

	yaw = rotation.y
	camera.rotation.x = pitch

func set_look_enabled(enabled: bool) -> void:
	locked_input = not enabled
	if locked_input:
		_look_touch_id = -1

func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	if sfx_click.stream:
		sfx_click.play()
	flashlight_toggled.emit(flashlight_on)

func set_sprinting(active: bool) -> void:
	sprinting = active

func trigger_interact() -> void:
	if not locked_input:
		interact_pressed.emit()

func _input(event: InputEvent) -> void:
	if locked_input:
		return

	# Desktop mouse look (when captured)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -1.12, 1.05)
		rotation.y = yaw
		camera.rotation.x = pitch

	# Keyboard shortcuts
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			toggle_flashlight()
		elif event.keycode == KEY_E:
			interact_pressed.emit()

	# Mobile touch look on right side of screen
	var vp_w := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		if event.pressed:
			if _look_touch_id == -1 and event.position.x > vp_w * 0.36:
				_look_touch_id = event.index
		else:
			if event.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_id:
		yaw -= event.relative.x * touch_look_sensitivity
		pitch = clamp(pitch - event.relative.y * touch_look_sensitivity, -1.12, 1.05)
		rotation.y = yaw
		camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	if locked_input:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return

	var input_vec := Vector2.ZERO
	if virtual_joystick != null:
		input_vec += virtual_joystick.output

	# Keyboard WASD / Arrow fallback
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0

	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()

	var is_run := sprinting or Input.is_key_pressed(KEY_SHIFT)
	var speed := sprint_speed if is_run else walk_speed
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var move_dir := (right * input_vec.x - forward * input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	move_and_slide()

	# Head bob, flashlight sway & damp footsteps
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.35 and is_on_floor():
		bob_timer += delta * (10.5 if is_run else 7.2)
		camera.position.y = 1.56 + sin(bob_timer) * (0.055 if is_run else 0.032)
		flashlight.position.x = 0.18 + cos(bob_timer * 0.5) * 0.022
		flashlight.position.y = -0.14 + sin(bob_timer) * 0.018

		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.33 if is_run else 0.52
			if sfx_step.stream:
				sfx_step.pitch_scale = randf_range(0.84, 1.12)
				sfx_step.play()
	else:
		camera.position.y = lerp(camera.position.y, 1.56, delta * 6.0)
		flashlight.position.x = lerp(flashlight.position.x, 0.18, delta * 5.0)
		flashlight.position.y = lerp(flashlight.position.y, -0.14, delta * 5.0)
		step_timer = 0.12

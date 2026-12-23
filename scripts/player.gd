extends CharacterBody3D
class_name PlayerController

signal interact_pressed
signal flashlight_toggled(is_on: bool)

@export var walk_speed: float = 3.0
@export var sprint_speed: float = 5.1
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
var flashlight_spill: SpotLight3D
var beam_mesh: MeshInstance3D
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
	camera.fov = 64.0
	camera.near = 0.08
	camera.far = 48.0
	add_child(camera)

	# Linterna PC-grade de doble cono (núcleo concentrado suave + halo ambiental)
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.16, -0.14, -0.12)
	flashlight.light_color = Color(1.0, 0.95, 0.84)
	flashlight.light_energy = 5.2
	flashlight.spot_range = 19.0
	flashlight.spot_angle = 24.0
	flashlight.spot_angle_attenuation = 2.6
	flashlight.spot_attenuation = 1.45
	GraphicsSettings.apply_to_flashlight(flashlight)
	camera.add_child(flashlight)

	flashlight_spill = SpotLight3D.new()
	flashlight_spill.position = Vector3(0.16, -0.14, -0.12)
	flashlight_spill.light_color = Color(0.92, 0.90, 0.82)
	flashlight_spill.light_energy = 1.45
	flashlight_spill.spot_range = 14.5
	flashlight_spill.spot_angle = 48.0
	flashlight_spill.spot_angle_attenuation = 2.8
	flashlight_spill.spot_attenuation = 1.9
	flashlight_spill.shadow_enabled = false
	camera.add_child(flashlight_spill)

	# Haz volumétrico sutil en la niebla
	beam_mesh = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 1.15
	cone.height = 4.6
	cone.radial_segments = 16
	cone.cap_top = false
	cone.cap_bottom = false
	beam_mesh.mesh = cone
	beam_mesh.position = Vector3(0.16, -0.14, -2.42)
	beam_mesh.rotation_degrees = Vector3(90, 0, 0)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.95, 0.92, 0.82, 0.035)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam_mesh.material_override = bm
	camera.add_child(beam_mesh)

	GraphicsSettings.settings_changed.connect(_on_graphics_changed)

	sfx_click = AudioStreamPlayer.new()
	sfx_click.stream = load("res://assets/audio/flashlight_click.wav")
	sfx_click.volume_db = -3.0
	add_child(sfx_click)

	sfx_step = AudioStreamPlayer.new()
	sfx_step.stream = load("res://assets/audio/footstep.wav")
	sfx_step.volume_db = -9.0
	add_child(sfx_step)

	yaw = rotation.y
	camera.rotation.x = pitch

func _on_graphics_changed() -> void:
	GraphicsSettings.apply_to_flashlight(flashlight)
	if beam_mesh:
		beam_mesh.visible = flashlight_on and GraphicsSettings.post_process_level >= 1

func set_look_enabled(enabled: bool) -> void:
	locked_input = not enabled
	if locked_input:
		_look_touch_id = -1

func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	flashlight.visible = flashlight_on
	flashlight_spill.visible = flashlight_on
	if beam_mesh:
		beam_mesh.visible = flashlight_on and GraphicsSettings.post_process_level >= 1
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

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -1.12, 1.05)
		rotation.y = yaw
		camera.rotation.x = pitch

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			toggle_flashlight()
		elif event.keycode == KEY_E:
			interact_pressed.emit()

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

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.35 and is_on_floor():
		bob_timer += delta * (9.8 if is_run else 6.8)
		camera.position.y = 1.56 + sin(bob_timer) * (0.048 if is_run else 0.028)
		var sway_x := 0.16 + cos(bob_timer * 0.5) * 0.020
		var sway_y := -0.14 + sin(bob_timer) * 0.015
		flashlight.position.x = sway_x
		flashlight.position.y = sway_y
		flashlight_spill.position.x = sway_x
		flashlight_spill.position.y = sway_y
		beam_mesh.position.x = sway_x
		beam_mesh.position.y = sway_y

		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.34 if is_run else 0.54
			if sfx_step.stream:
				sfx_step.pitch_scale = randf_range(0.84, 1.10)
				sfx_step.play()
	else:
		camera.position.y = lerp(camera.position.y, 1.56, delta * 6.0)
		flashlight.position.x = lerp(flashlight.position.x, 0.16, delta * 5.0)
		flashlight.position.y = lerp(flashlight.position.y, -0.14, delta * 5.0)
		flashlight_spill.position.x = flashlight.position.x
		flashlight_spill.position.y = flashlight.position.y
		beam_mesh.position.x = flashlight.position.x
		beam_mesh.position.y = flashlight.position.y
		step_timer = 0.12

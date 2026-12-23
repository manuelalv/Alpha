extends Node3D

const TOTAL_KEYS := 2

var player: PlayerController
var stalker: StalkerEntity
var keys_collected: int = 0
var interactables: Array[Dictionary] = []
var flicker_lights: Array[Dictionary] = []
var current_interactable: Dictionary = {}
var is_paused: bool = false
var is_ended: bool = false
var siren_timer: float = 28.0
var note_open: bool = false

# Materials
var mat_floor: StandardMaterial3D
var mat_wall: StandardMaterial3D
var mat_wall_rust: StandardMaterial3D
var mat_ceiling: StandardMaterial3D

# Audio
var audio_drone: AudioStreamPlayer
var audio_static: AudioStreamPlayer
var audio_pickup: AudioStreamPlayer
var audio_siren: AudioStreamPlayer

# UI
var overlay_mat: ShaderMaterial
var obj_label: Label
var hint_label: Label
var radio_badge: Label
var interact_btn: Button
var sprint_btn: Button
var flashlight_btn: Button
var note_panel: PanelContainer
var note_text: Label
var modal_panel: PanelContainer
var modal_title: Label
var modal_body: Label
var modal_primary_btn: Button
var modal_menu_btn: Button
var joystick: AlphaJoystick

func _ready() -> void:
	_setup_materials()
	_setup_environment()
	_build_level()
	_spawn_entities()
	_setup_audio()
	_build_hud()

	player.interact_pressed.connect(_on_interact_pressed)
	player.flashlight_toggled.connect(_on_flashlight_toggled)

	if OS.get_name() != "Android":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	_show_temporary_hint("Explora la niebla. Encuentra las 2 llaves oxidadas.", 4.5)

func _setup_materials() -> void:
	mat_floor = StandardMaterial3D.new()
	mat_floor.albedo_color = Color(0.18, 0.19, 0.17)
	mat_floor.roughness = 0.88
	mat_floor.metallic = 0.08

	mat_wall = StandardMaterial3D.new()
	mat_wall.albedo_color = Color(0.28, 0.30, 0.27)
	mat_wall.roughness = 0.94

	mat_wall_rust = StandardMaterial3D.new()
	mat_wall_rust.albedo_color = Color(0.27, 0.14, 0.10)
	mat_wall_rust.roughness = 0.92
	mat_wall_rust.metallic = 0.25

	mat_ceiling = StandardMaterial3D.new()
	mat_ceiling.albedo_color = Color(0.14, 0.15, 0.14)
	mat_ceiling.roughness = 0.96

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Silent Hill pale lilac-grey / ash fog world tone
	env.background_color = Color(0.12, 0.13, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.24, 0.23)
	env.ambient_light_energy = 0.42

	# Non-volumetric Depth Fog (works smoothly on GL Compatibility / Android!)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.24, 0.26, 0.25)
	env.fog_density = 0.085
	env.fog_sky_affect = 0.8

	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	we.environment = env
	add_child(we)

func _add_box(pos: Vector3, size: Vector3, mat: Material, with_collision := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _spawn_glb(path: String, pos: Vector3, rot_y_deg := 0.0, scl := Vector3.ONE, collide_size := Vector3.ZERO) -> Node3D:
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees = Vector3(0, rot_y_deg, 0)
	inst.scale = scl
	add_child(inst)
	if collide_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = collide_size
		cs.shape = box
		cs.position = Vector3(0, collide_size.y * 0.5, 0)
		sb.add_child(cs)
		inst.add_child(sb)
	return inst

func _add_flicker_light(pos: Vector3, color: Color, energy: float, light_range: float, flicker_strength: float) -> void:
	var omni := OmniLight3D.new()
	omni.position = pos
	omni.light_color = color
	omni.light_energy = energy
	omni.omni_range = light_range
	omni.omni_attenuation = 1.4
	omni.shadow_enabled = false
	add_child(omni)
	flicker_lights.append({
		"light": omni,
		"base": energy,
		"strength": flicker_strength,
		"seed": randf() * 100.0
	})

func _build_level() -> void:
	var H := 3.2
	# === Pasillo principal (Eje Z: de +12 a -22, ancho 4.4m) ===
	_add_box(Vector3(0, -0.1, -5), Vector3(4.6, 0.2, 34.0), mat_floor)
	_add_box(Vector3(0, H + 0.1, -5), Vector3(4.6, 0.2, 34.0), mat_ceiling, false)

	# Pared sur (detrás del jugador)
	_add_box(Vector3(0, H * 0.5, 12.1), Vector3(4.6, H, 0.25), mat_wall)
	# Pared norte (detrás de la reja de salida)
	_add_box(Vector3(0, H * 0.5, -22.1), Vector3(4.6, H, 0.25), mat_wall_rust)

	# Pared oeste del pasillo principal (con abertura a la sala de archivos en Z: +2 a -2)
	_add_box(Vector3(-2.3, H * 0.5, 7.1), Vector3(0.25, H, 10.2), mat_wall)
	_add_box(Vector3(-2.3, H * 0.5, -12.1), Vector3(0.25, H, 20.2), mat_wall)

	# Pared este del pasillo principal (con abertura al sector "Otherworld" en Z: -8 a -12)
	_add_box(Vector3(2.3, H * 0.5, 2.1), Vector3(0.25, H, 20.2), mat_wall)
	_add_box(Vector3(2.3, H * 0.5, -17.1), Vector3(0.25, H, 10.2), mat_wall)

	# === Sala oeste: Archivos / Casilleros (X: -2.3 a -9.3, Z: +3 a -3) ===
	_add_box(Vector3(-5.8, -0.1, 0), Vector3(7.2, 0.2, 6.4), mat_floor)
	_add_box(Vector3(-5.8, H + 0.1, 0), Vector3(7.2, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(-9.3, H * 0.5, 0), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, 3.1), Vector3(7.2, H, 0.25), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -3.1), Vector3(7.2, H, 0.25), mat_wall)

	# === Sala este: Alcoba "Otherworld" oxidada (X: +2.3 a +9.8, Z: -7 a -13) ===
	_add_box(Vector3(6.05, -0.1, -10), Vector3(7.6, 0.2, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H + 0.1, -10), Vector3(7.6, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(9.8, H * 0.5, -10), Vector3(0.25, H, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -6.9), Vector3(7.6, H, 0.25), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -13.1), Vector3(7.6, H, 0.25), mat_wall_rust)

	# === Assets 3D de Blender ===
	# Casilleros oxidados a lo largo del pasillo y sala oeste
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 5.2), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 4.4), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 2.4), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 1.6), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -1.6), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -0.8), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, 0.0), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))

	# Puertas de hospital decorativas
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(0, 0, 11.95), 0.0, Vector3.ONE)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(-2.18, 0, -6.5), 90.0, Vector3.ONE)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(2.18, 0, -3.2), -90.0, Vector3.ONE)

	# Barriles oxidados y radio de bolsillo en la sala Otherworld
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(7.6, 0, -10.8), 0.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(8.5, 0, -8.3), 25.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(-4.2, 0, 2.2), 10.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	var radio_node := _spawn_glb("res://assets/models/pocket_radio.glb", Vector3(7.6, 0.93, -10.8), -120.0, Vector3(1.1, 1.1, 1.1))
	if radio_node:
		interactables.append({
			"type": "note",
			"node": radio_node,
			"pos": Vector3(7.6, 1.1, -10.8),
			"prompt": "[Radio] Escuchar transmisión",
			"text": "«...si alguien escucha esto en el Sector 01, la niebla no se disipa. Encuentra las dos llaves oxidadas y cruza la reja del norte. Cuando la estática suba, no te detengas.»"
		})

	# Rejas industriales de cadena (salida al final del pasillo + decoración Otherworld)
	var gate_node := _spawn_glb("res://assets/models/chainlink_fence.glb", Vector3(0, 0, -18.5), 0.0, Vector3(1.65, 1.2, 1.0), Vector3(4.2, 3.0, 0.25))
	if gate_node:
		interactables.append({
			"type": "gate",
			"node": gate_node,
			"pos": Vector3(0, 1.2, -18.0),
			"prompt": "Abrir Reja de Salida (0/2 llaves)",
			"text": ""
		})
	_spawn_glb("res://assets/models/chainlink_fence.glb", Vector3(9.45, 0, -10.0), 90.0, Vector3(1.8, 1.2, 1.0))

	# Lámparas fluorescentes en el techo (límite móvil respetado: pocas OmniLight3D)
	for z in [6.0, -2.0, -11.0, -17.5]:
		_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(0, H - 0.08, z), 90.0, Vector3.ONE)
	_add_flicker_light(Vector3(0, H - 0.4, 6.0), Color(0.84, 0.90, 0.72), 1.4, 9.5, 0.25)
	_add_flicker_light(Vector3(0, H - 0.4, -2.0), Color(0.80, 0.88, 0.70), 1.1, 9.5, 0.65)
	_add_flicker_light(Vector3(0, H - 0.4, -17.5), Color(0.95, 0.62, 0.34), 1.8, 9.0, 0.35)
	_add_flicker_light(Vector3(-6.2, H - 0.4, 0.0), Color(0.75, 0.82, 0.76), 1.2, 8.5, 0.4)
	_add_flicker_light(Vector3(7.4, H - 0.4, -10.0), Color(0.96, 0.40, 0.20), 2.1, 10.0, 0.55)

	# === Llaves Oxidadas (Objetivo v0.1.0) ===
	var k1 := _spawn_glb("res://assets/models/key_item.glb", Vector3(-6.9, 1.05, -0.4), 30.0, Vector3(1.4, 1.4, 1.4))
	if k1:
		interactables.append({
			"type": "key",
			"node": k1,
			"pos": Vector3(-6.9, 1.05, -0.4),
			"prompt": "Recoger Llave Oxidada (Archivos)",
			"collected": false
		})

	var k2 := _spawn_glb("res://assets/models/key_item.glb", Vector3(8.5, 1.18, -8.3), -40.0, Vector3(1.4, 1.4, 1.4))
	if k2:
		interactables.append({
			"type": "key",
			"node": k2,
			"pos": Vector3(8.5, 1.18, -8.3),
			"prompt": "Recoger Llave Oxidada (Sector Este)",
			"collected": false
		})

	# === Partículas de ceniza flotante estilo Silent Hill (CPUParticles3D para móvil) ===
	var ash := CPUParticles3D.new()
	ash.position = Vector3(0, 2.2, -5.0)
	ash.amount = 65
	ash.lifetime = 6.5
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(10.0, 2.2, 16.0)
	ash.direction = Vector3(0.2, -1.0, 0.1)
	ash.spread = 28.0
	ash.gravity = Vector3(0, -0.05, 0)
	ash.initial_velocity_min = 0.08
	ash.initial_velocity_max = 0.22
	ash.scale_amount_min = 0.02
	ash.scale_amount_max = 0.045
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(1, 1, 1)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.82, 0.80, 0.76, 0.65)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = pmat
	ash.mesh = pmesh
	add_child(ash)

func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 9.2)
	add_child(player)

	stalker = StalkerEntity.new()
	stalker.position = Vector3(0, 0.0, -14.0)
	stalker.player = player
	stalker.waypoints = [
		Vector3(0, 0, -14.0),
		Vector3(0, 0, -4.0),
		Vector3(-5.0, 0, 0.0),
		Vector3(0, 0, -4.0),
		Vector3(0, 0, -10.0),
		Vector3(5.6, 0, -10.0),
		Vector3(0, 0, -10.0)
	]
	stalker.caught_player.connect(_on_player_caught)
	add_child(stalker)

func _setup_audio() -> void:
	audio_drone = AudioStreamPlayer.new()
	var s_drone: AudioStream = load("res://assets/audio/ambient_drone.wav")
	if s_drone is AudioStreamWAV:
		s_drone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio_drone.stream = s_drone
	audio_drone.volume_db = -11.0
	add_child(audio_drone)
	audio_drone.play()

	audio_static = AudioStreamPlayer.new()
	var s_static: AudioStream = load("res://assets/audio/radio_static.wav")
	if s_static is AudioStreamWAV:
		s_static.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio_static.stream = s_static
	audio_static.volume_db = -60.0
	add_child(audio_static)
	audio_static.play()

	audio_pickup = AudioStreamPlayer.new()
	audio_pickup.stream = load("res://assets/audio/key_pickup.wav")
	audio_pickup.volume_db = -4.0
	add_child(audio_pickup)

	audio_siren = AudioStreamPlayer.new()
	audio_siren.stream = load("res://assets/audio/siren_distant.wav")
	audio_siren.volume_db = -15.0
	add_child(audio_siren)

func _style_touch_btn(btn: Button, bg := Color(0.08, 0.09, 0.08, 0.56)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.76, 0.72, 0.62, 0.52)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", sb)
	var sb_p := sb.duplicate()
	sb_p.bg_color = Color(0.28, 0.24, 0.18, 0.78)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	btn.add_theme_font_size_override("font_size", 15)

func _build_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	# Shader de grano + viñeta + pulso de peligro
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = load("res://shaders/horror_overlay.gdshader")
	overlay.material = overlay_mat
	cl.add_child(overlay)

	# Punto central sutil (crosshair)
	var dot := ColorRect.new()
	dot.color = Color(0.92, 0.88, 0.78, 0.45)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(dot)

	# Barra superior izquierda: objetivo y versión
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(22, 16)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(top_left)

	obj_label = Label.new()
	obj_label.text = "Llaves: 0 / %d" % TOTAL_KEYS
	obj_label.add_theme_font_size_override("font_size", 19)
	obj_label.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78, 0.90))
	top_left.add_child(obj_label)

	radio_badge = Label.new()
	radio_badge.text = "● RADIO: SILENCIO"
	radio_badge.add_theme_font_size_override("font_size", 14)
	radio_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.66, 0.75))
	top_left.add_child(radio_badge)

	# Botón de pausa arriba a la derecha
	var pause_btn := Button.new()
	pause_btn.text = "❚❚"
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -68
	pause_btn.offset_top = 16
	pause_btn.offset_right = -18
	pause_btn.offset_bottom = 60
	_style_touch_btn(pause_btn)
	pause_btn.pressed.connect(_toggle_pause)
	cl.add_child(pause_btn)

	# Mensaje contextual centrado abajo
	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.offset_left = -280
	hint_label.offset_right = 280
	hint_label.offset_top = -105
	hint_label.offset_bottom = -68
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 17)
	hint_label.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80, 0.92))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hint_label)

	# Joystick virtual (abajo izquierda)
	joystick = AlphaJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 36
	joystick.offset_top = -196
	joystick.offset_right = 196
	joystick.offset_bottom = -36
	cl.add_child(joystick)
	player.virtual_joystick = joystick

	# Botones táctiles (abajo derecha)
	interact_btn = Button.new()
	interact_btn.text = "USAR"
	interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact_btn.offset_left = -196
	interact_btn.offset_top = -172
	interact_btn.offset_right = -96
	interact_btn.offset_bottom = -114
	interact_btn.visible = false
	_style_touch_btn(interact_btn, Color(0.32, 0.22, 0.10, 0.78))
	interact_btn.pressed.connect(func(): player.trigger_interact())
	cl.add_child(interact_btn)

	flashlight_btn = Button.new()
	flashlight_btn.text = "LUZ: ON"
	flashlight_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flashlight_btn.offset_left = -132
	flashlight_btn.offset_top = -98
	flashlight_btn.offset_right = -24
	flashlight_btn.offset_bottom = -42
	_style_touch_btn(flashlight_btn)
	flashlight_btn.pressed.connect(func(): player.toggle_flashlight())
	cl.add_child(flashlight_btn)

	sprint_btn = Button.new()
	sprint_btn.text = "CORRER"
	sprint_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_btn.offset_left = -252
	sprint_btn.offset_top = -98
	sprint_btn.offset_right = -146
	sprint_btn.offset_bottom = -42
	_style_touch_btn(sprint_btn)
	sprint_btn.button_down.connect(func(): player.set_sprinting(true))
	sprint_btn.button_up.connect(func(): player.set_sprinting(false))
	cl.add_child(sprint_btn)

	# Panel de nota / radio
	note_panel = PanelContainer.new()
	note_panel.visible = false
	note_panel.set_anchors_preset(Control.PRESET_CENTER)
	note_panel.offset_left = -250
	note_panel.offset_top = -100
	note_panel.offset_right = 250
	note_panel.offset_bottom = 100
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.06, 0.065, 0.062, 0.92)
	nsb.border_color = Color(0.68, 0.56, 0.36, 0.78)
	nsb.set_border_width_all(2)
	nsb.set_corner_radius_all(10)
	nsb.set_content_margin_all(20)
	note_panel.add_theme_stylebox_override("panel", nsb)
	cl.add_child(note_panel)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 14)
	note_panel.add_child(nv)

	note_text = Label.new()
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.add_theme_font_size_override("font_size", 16)
	note_text.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))
	nv.add_child(note_text)

	var close_note := Button.new()
	close_note.text = "CERRAR"
	_style_touch_btn(close_note)
	close_note.pressed.connect(_close_note)
	nv.add_child(close_note)

	# Panel modal (Pausa / Game Over / Victoria)
	modal_panel = PanelContainer.new()
	modal_panel.visible = false
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -210
	modal_panel.offset_top = -125
	modal_panel.offset_right = 210
	modal_panel.offset_bottom = 125
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.05, 0.055, 0.052, 0.94)
	msb.border_color = Color(0.55, 0.16, 0.14, 0.80)
	msb.set_border_width_all(2)
	msb.set_corner_radius_all(12)
	msb.set_content_margin_all(22)
	modal_panel.add_theme_stylebox_override("panel", msb)
	cl.add_child(modal_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_panel.add_child(mv)

	modal_title = Label.new()
	modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_title.add_theme_font_size_override("font_size", 24)
	modal_title.add_theme_color_override("font_color", Color(0.93, 0.89, 0.82))
	mv.add_child(modal_title)

	modal_body = Label.new()
	modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_theme_font_size_override("font_size", 15)
	modal_body.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68))
	mv.add_child(modal_body)

	modal_primary_btn = Button.new()
	modal_primary_btn.text = "REINICIAR"
	_style_touch_btn(modal_primary_btn)
	mv.add_child(modal_primary_btn)

	modal_menu_btn = Button.new()
	modal_menu_btn.text = "MENÚ PRINCIPAL"
	_style_touch_btn(modal_menu_btn)
	modal_menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	mv.add_child(modal_menu_btn)

func _show_temporary_hint(text: String, duration := 3.0) -> void:
	hint_label.text = text
	var tw := create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func():
		if current_interactable.is_empty() and hint_label.text == text:
			hint_label.text = ""
	)

func _on_flashlight_toggled(is_on: bool) -> void:
	if flashlight_btn:
		flashlight_btn.text = "LUZ: ON" if is_on else "LUZ: OFF"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if note_open:
			_close_note()
		elif not is_ended:
			_toggle_pause()

func _process(delta: float) -> void:
	# Flicker de luces fluorescentes y de emergencia
	var t := Time.get_ticks_msec() / 1000.0
	for item in flicker_lights:
		var l: OmniLight3D = item["light"]
		var base: float = item["base"]
		var st: float = item["strength"]
		var sd: float = item["seed"]
		var wave := sin(t * 17.0 + sd) * sin(t * 5.3 + sd * 2.0)
		var drop := 0.25 if wave > 0.72 else 1.0
		l.light_energy = max(0.15, base * (1.0 - st * 0.25 * abs(wave)) * drop)

	if is_paused or is_ended:
		return

	# Sirena distante periódica
	siren_timer -= delta
	if siren_timer <= 0.0:
		siren_timer = randf_range(34.0, 52.0)
		if audio_siren.stream:
			audio_siren.play()

	# Estática de radio proporcional a la cercanía de la entidad
	var dist := stalker.get_distance_to_player()
	var danger: float = clamp(1.0 - (dist - 1.5) / 9.5, 0.0, 1.0)
	audio_static.volume_db = lerp(-60.0, -5.0, pow(danger, 0.85))
	audio_static.pitch_scale = 0.88 + danger * 0.42
	overlay_mat.set_shader_parameter("danger_pulse", danger)
	if danger > 0.55:
		radio_badge.text = "▲ RADIO: ¡ESTÁTICA ALTA!"
		radio_badge.add_theme_color_override("font_color", Color(0.95, 0.26, 0.22, 0.96))
	elif danger > 0.12:
		radio_badge.text = "● RADIO: INTERFERENCIA"
		radio_badge.add_theme_color_override("font_color", Color(0.92, 0.68, 0.26, 0.90))
	else:
		radio_badge.text = "● RADIO: SILENCIO"
		radio_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.66, 0.75))

	# Detectar objetos interactuables cercanos y hacer flotar las llaves
	current_interactable = {}
	var best_d := 2.65
	for it in interactables:
		if it.get("collected", false):
			continue
		if it["type"] == "key" and is_instance_valid(it["node"]):
			it["node"].rotation.y += delta * 1.4
		var d := player.global_position.distance_to(it["pos"])
		if d < best_d:
			best_d = d
			current_interactable = it

	if not current_interactable.is_empty():
		var prompt: String = current_interactable["prompt"]
		if current_interactable["type"] == "gate":
			prompt = "Abrir Reja de Salida (%d/%d llaves)" % [keys_collected, TOTAL_KEYS]
		hint_label.text = prompt
		interact_btn.visible = true
	else:
		interact_btn.visible = false

func _on_interact_pressed() -> void:
	if note_open:
		_close_note()
		return
	if is_paused or is_ended or current_interactable.is_empty():
		return

	var it := current_interactable
	match it["type"]:
		"key":
			it["collected"] = true
			if is_instance_valid(it["node"]):
				it["node"].visible = false
			keys_collected += 1
			obj_label.text = "Llaves: %d / %d" % [keys_collected, TOTAL_KEYS]
			if audio_pickup.stream:
				audio_pickup.play()
			if keys_collected >= TOTAL_KEYS:
				_show_temporary_hint("Tienes todas las llaves. Ve a la Reja Norte.", 4.0)
			else:
				_show_temporary_hint("Llave oxidada obtenida (%d/%d)." % [keys_collected, TOTAL_KEYS], 3.0)
		"note":
			note_open = true
			note_text.text = it["text"]
			note_panel.visible = true
			player.set_look_enabled(false)
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		"gate":
			if keys_collected >= TOTAL_KEYS:
				_on_victory()
			else:
				_show_temporary_hint("Está cerrada con candado oxidado. Faltan llaves.", 2.6)

func _close_note() -> void:
	note_open = false
	note_panel.visible = false
	if not is_paused and not is_ended:
		player.set_look_enabled(true)
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _toggle_pause() -> void:
	is_paused = not is_paused
	modal_panel.visible = is_paused
	stalker.active = not is_paused and not is_ended
	player.set_look_enabled(not is_paused)
	if is_paused:
		modal_title.text = "PAUSA"
		modal_body.text = "Alpha v%s — %s" % [VersionInfo.VERSION, VersionInfo.CODENAME]
		modal_primary_btn.text = "CONTINUAR"
		for c in modal_primary_btn.pressed.get_connections():
			modal_primary_btn.pressed.disconnect(c["callable"])
		modal_primary_btn.pressed.connect(_toggle_pause)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_player_caught() -> void:
	is_ended = true
	player.set_look_enabled(false)
	overlay_mat.set_shader_parameter("danger_pulse", 1.0)
	audio_static.volume_db = -2.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	modal_title.text = "FIN DE LA TRANSMISIÓN"
	modal_body.text = "La entidad te alcanzó entre la niebla.\nLlaves encontradas: %d / %d" % [keys_collected, TOTAL_KEYS]
	modal_primary_btn.text = "REINTENTAR"
	for c in modal_primary_btn.pressed.get_connections():
		modal_primary_btn.pressed.disconnect(c["callable"])
	modal_primary_btn.pressed.connect(func(): get_tree().reload_current_scene())
	modal_panel.visible = true

func _on_victory() -> void:
	is_ended = true
	stalker.active = false
	player.set_look_enabled(false)
	audio_static.volume_db = -60.0
	if audio_pickup.stream:
		audio_pickup.play()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	modal_title.text = "SECTOR 01 COMPLETADO"
	modal_body.text = "Has cruzado la reja oxidada.\nGracias por probar Alpha v%s.\nPróximamente: Sector 02." % VersionInfo.VERSION
	modal_primary_btn.text = "JUGAR DE NUEVO"
	for c in modal_primary_btn.pressed.get_connections():
		modal_primary_btn.pressed.disconnect(c["callable"])
	modal_primary_btn.pressed.connect(func(): get_tree().reload_current_scene())
	modal_panel.visible = true

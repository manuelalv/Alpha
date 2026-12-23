extends Node3D

const TOTAL_KEYS := 2

var player: PlayerController
var stalker: StalkerEntity
var world_env: Environment
var keys_collected: int = 0
var clues_found: int = 0
var otherworld_triggered: bool = false
var interactables: Array[Dictionary] = []
var flicker_lights: Array[Dictionary] = []
var current_interactable: Dictionary = {}
var is_paused: bool = false
var is_ended: bool = false
var siren_timer: float = 34.0
var note_open: bool = false

# Materials PBR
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
var sub_obj_label: Label
var hint_label: Label
var radio_badge: Label
var interact_btn: Button
var sprint_btn: Button
var flashlight_btn: Button
var note_panel: PanelContainer
var note_title: Label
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

	_show_temporary_hint("Pabellón Alpha — Revisa el escritorio de recepción.", 5.0)

func _make_pbr_mat(albedo_path: String, normal_path: String, tint: Color, roughness: float, metallic: float, triplanar_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(albedo_path)
	if not normal_path.is_empty():
		m.normal_enabled = true
		m.normal_texture = load(normal_path)
		m.normal_scale = 1.15
	m.roughness = roughness
	m.metallic = metallic
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = triplanar_scale
	return m

func _setup_materials() -> void:
	mat_floor = _make_pbr_mat(
		"res://assets/textures/floor_tile_albedo.png",
		"res://assets/textures/floor_tile_normal.png",
		Color(0.92, 0.94, 0.90), 0.78, 0.08, Vector3(0.45, 0.45, 0.45)
	)
	mat_wall = _make_pbr_mat(
		"res://assets/textures/wall_hospital_albedo.png",
		"res://assets/textures/wall_hospital_normal.png",
		Color(0.95, 0.96, 0.92), 0.90, 0.04, Vector3(0.32, 0.315, 0.32)
	)
	mat_wall_rust = _make_pbr_mat(
		"res://assets/textures/otherworld_rust_albedo.png",
		"res://assets/textures/otherworld_rust_normal.png",
		Color(0.96, 0.88, 0.84), 0.86, 0.38, Vector3(0.50, 0.50, 0.50)
	)
	mat_ceiling = _make_pbr_mat(
		"res://assets/textures/ceiling_concrete_albedo.png",
		"res://assets/textures/ceiling_concrete_normal.png",
		Color(0.88, 0.90, 0.88), 0.95, 0.02, Vector3(0.35, 0.35, 0.35)
	)

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	world_env = Environment.new()
	world_env.background_mode = Environment.BG_COLOR
	world_env.background_color = Color(0.11, 0.12, 0.12)
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.22, 0.24, 0.23)
	world_env.ambient_light_energy = 0.40

	# Niebla de profundidad exponencial estilo Silent Hill (GL Compatibility Android)
	world_env.fog_enabled = true
	world_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	world_env.fog_light_color = Color(0.23, 0.25, 0.24)
	world_env.fog_density = 0.088
	world_env.fog_sky_affect = 0.8

	world_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.tonemap_exposure = 1.08
	we.environment = world_env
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

	_add_box(Vector3(0, H * 0.5, 12.1), Vector3(4.6, H, 0.25), mat_wall)
	_add_box(Vector3(0, H * 0.5, -22.1), Vector3(4.6, H, 0.25), mat_wall_rust)

	# Pared oeste (abertura a Sala de Archivos en Z: +2 a -2)
	_add_box(Vector3(-2.3, H * 0.5, 7.1), Vector3(0.25, H, 10.2), mat_wall)
	_add_box(Vector3(-2.3, H * 0.5, -12.1), Vector3(0.25, H, 20.2), mat_wall)

	# Pared este (abertura a Aislamiento Otherworld en Z: -8 a -12)
	_add_box(Vector3(2.3, H * 0.5, 2.1), Vector3(0.25, H, 20.2), mat_wall)
	_add_box(Vector3(2.3, H * 0.5, -17.1), Vector3(0.25, H, 10.2), mat_wall)

	# === Sala oeste: Archivos Clínicos (X: -2.3 a -9.3, Z: +3 a -3) ===
	_add_box(Vector3(-5.8, -0.1, 0), Vector3(7.2, 0.2, 6.4), mat_floor)
	_add_box(Vector3(-5.8, H + 0.1, 0), Vector3(7.2, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(-9.3, H * 0.5, 0), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, 3.1), Vector3(7.2, H, 0.25), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -3.1), Vector3(7.2, H, 0.25), mat_wall)

	# === Sala este: Aislamiento "Otherworld" (X: +2.3 a +9.8, Z: -7 a -13) ===
	_add_box(Vector3(6.05, -0.1, -10), Vector3(7.6, 0.2, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H + 0.1, -10), Vector3(7.6, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(9.8, H * 0.5, -10), Vector3(0.25, H, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -6.9), Vector3(7.6, H, 0.25), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -13.1), Vector3(7.6, H, 0.25), mat_wall_rust)

	# === Tuberías oxidadas a lo largo de las paredes (rompen superficies lisas) ===
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, 7.6), 90.0, Vector3.ONE)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, -9.5), 90.0, Vector3.ONE)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, 5.0), -90.0, Vector3.ONE)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, -15.5), -90.0, Vector3.ONE)

	# === Escritorio de Recepción (Nota 1 — Expediente #407 de Clara) ===
	var desk_rec := _spawn_glb("res://assets/models/wooden_desk.glb", Vector3(-1.35, 0, 7.2), 90.0, Vector3.ONE, Vector3(0.85, 0.85, 1.4))
	if desk_rec:
		interactables.append({
			"type": "note",
			"id": "note_reception",
			"read": false,
			"node": desk_rec,
			"pos": Vector3(-1.1, 0.9, 7.2),
			"prompt": "Leer Registro de Ingreso #407",
			"title": "REGISTRO DE INGRESO — EXPEDIENTE #407",
			"text": "Paciente: CLARA REYES.\nEstado: Trasladada de urgencia al Ala Este (Aislamiento) la noche del 19 de octubre.\n\nNota de enfermería:\n«Sellamos la Reja Norte con dos llaves maestras. Una quedó en Archivos (Oeste) y la otra en el sector de Aislamiento (Este). Nadie debe bajar al patio hasta que cese la sirena.»"
		})

	# === Silla de ruedas clínica en medio de la niebla (Silent Hill motif) ===
	_spawn_glb("res://assets/models/wheelchair.glb", Vector3(0.95, 0, -5.4), -135.0, Vector3.ONE, Vector3(0.7, 1.0, 0.7))

	# === Camillas hospitalarias oxidadas ===
	_spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(-1.62, 0, -13.2), 6.0, Vector3.ONE, Vector3(0.85, 1.0, 1.9))
	_spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(5.6, 0, -7.8), 88.0, Vector3.ONE, Vector3(1.9, 1.0, 0.85))

	# === Casilleros oxidados (puerta entreabierta, detalle interior) ===
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 4.4), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 3.6), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 2.4), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 1.6), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -1.6), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -0.8), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, 0.0), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))

	# === Escritorio en Sala de Archivos (Nota 2 — Informe del Dr. Valdés) ===
	var desk_arch := _spawn_glb("res://assets/models/wooden_desk.glb", Vector3(-6.0, 0, 2.3), 180.0, Vector3.ONE, Vector3(1.4, 0.85, 0.85))
	if desk_arch:
		interactables.append({
			"type": "note",
			"id": "note_doctor",
			"read": false,
			"node": desk_arch,
			"pos": Vector3(-6.0, 0.9, 2.0),
			"prompt": "Leer Informe del Dr. Valdés",
			"title": "INFORME CLÍNICO — DR. VALDÉS",
			"text": "«El paciente que el personal llama 'El Vigía' escapó de contención cuando fallaron los generadores. No ve bien entre la niebla, pero reacciona a los pasos cercanos.\n\nSi llevas una radio portátil, la estática te avisará antes de que puedas verlo. Dejé la Llave de Archivos junto a los casilleros del fondo.»"
		})

	# Puertas de hospital con ventanilla y barra antipánico
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(0, 0, 11.95), 0.0, Vector3.ONE)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(-2.18, 0, -6.5), 90.0, Vector3.ONE)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(2.18, 0, -3.2), -90.0, Vector3.ONE)

	# Barriles oxidados y Radio de Bolsillo (Transmisión de Clara)
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(7.6, 0, -10.8), 0.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(8.5, 0, -8.3), 25.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(-4.2, 0, -2.3), 10.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	var radio_node := _spawn_glb("res://assets/models/pocket_radio.glb", Vector3(7.6, 0.93, -10.8), -120.0, Vector3(1.1, 1.1, 1.1))
	if radio_node:
		interactables.append({
			"type": "note",
			"id": "note_radio",
			"read": false,
			"node": radio_node,
			"pos": Vector3(7.6, 1.1, -10.8),
			"prompt": "[Radio 88.7] Escuchar voz de Clara",
			"title": "TRANSMISIÓN INTERCEPTADA — FRECUENCIA 88.7",
			"text": "«...Mateo... ¿eres tú? Sabía que vendrías al Pabellón Alpha...\n\nLa segunda llave está aquí mismo, sobre el barril del rincón. Cuando la tomes, la sirena volverá a sonar y todo cambiará. Corre hacia la Reja Norte... te espero al otro lado, en el Patio de Ceniza...»"
		})

	# Rejas industriales con malla romboidal y alambre de púas
	var gate_node := _spawn_glb("res://assets/models/chainlink_fence.glb", Vector3(0, 0, -18.5), 0.0, Vector3(1.65, 1.2, 1.0), Vector3(4.2, 3.0, 0.25))
	if gate_node:
		interactables.append({
			"type": "gate",
			"node": gate_node,
			"pos": Vector3(0, 1.2, -18.0),
			"prompt": "Abrir Reja Norte (0/2 llaves)",
			"text": ""
		})
	_spawn_glb("res://assets/models/chainlink_fence.glb", Vector3(9.45, 0, -10.0), 90.0, Vector3(1.8, 1.2, 1.0))

	# Lámparas fluorescentes colgantes
	for z in [6.0, -2.0, -11.0, -17.5]:
		_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(0, H - 0.14, z), 90.0, Vector3.ONE)
	_add_flicker_light(Vector3(0, H - 0.45, 6.0), Color(0.84, 0.90, 0.72), 1.45, 9.5, 0.25)
	_add_flicker_light(Vector3(0, H - 0.45, -2.0), Color(0.80, 0.88, 0.70), 1.15, 9.5, 0.65)
	_add_flicker_light(Vector3(0, H - 0.45, -17.5), Color(0.95, 0.56, 0.30), 1.85, 9.5, 0.35)
	_add_flicker_light(Vector3(-6.2, H - 0.45, 0.0), Color(0.75, 0.82, 0.76), 1.25, 8.5, 0.40)
	_add_flicker_light(Vector3(7.4, H - 0.45, -10.0), Color(0.96, 0.36, 0.18), 2.2, 10.0, 0.55)

	# === Llaves Maestras Oxidadas ===
	var k1 := _spawn_glb("res://assets/models/key_item.glb", Vector3(-7.6, 1.05, -0.4), 30.0, Vector3(1.4, 1.4, 1.4))
	if k1:
		interactables.append({
			"type": "key",
			"node": k1,
			"pos": Vector3(-7.6, 1.05, -0.4),
			"prompt": "Recoger Llave Maestra (Archivos)",
			"key_name": "Llave de Archivos",
			"collected": false
		})

	var k2 := _spawn_glb("res://assets/models/key_item.glb", Vector3(8.5, 1.18, -8.3), -40.0, Vector3(1.4, 1.4, 1.4))
	if k2:
		interactables.append({
			"type": "key",
			"node": k2,
			"pos": Vector3(8.5, 1.18, -8.3),
			"prompt": "Recoger Llave Maestra (Aislamiento)",
			"key_name": "Llave de Aislamiento",
			"collected": false
		})

	# === Partículas de ceniza flotante ===
	var ash := CPUParticles3D.new()
	ash.position = Vector3(0, 2.2, -5.0)
	ash.amount = 75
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
	pmat.albedo_color = Color(0.84, 0.80, 0.74, 0.65)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = pmat
	ash.mesh = pmesh
	add_child(ash)

func _spawn_entities() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 9.6)
	add_child(player)

	stalker = StalkerEntity.new()
	stalker.position = Vector3(0, 0.0, -14.5)
	stalker.player = player
	stalker.waypoints = [
		Vector3(0, 0, -14.5),
		Vector3(0, 0, -4.0),
		Vector3(-4.8, 0, 0.0),
		Vector3(0, 0, -4.0),
		Vector3(0, 0, -10.0),
		Vector3(5.2, 0, -10.0),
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
	audio_siren.volume_db = -12.0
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

	# Punto central sutil
	var dot := ColorRect.new()
	dot.color = Color(0.92, 0.88, 0.78, 0.45)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(dot)

	# HUD superior izquierdo: objetivo narrativo + estado de radio
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(24, 16)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(top_left)

	obj_label = Label.new()
	obj_label.text = "Llaves Maestras: 0 / %d" % TOTAL_KEYS
	obj_label.add_theme_font_size_override("font_size", 18)
	obj_label.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78, 0.92))
	top_left.add_child(obj_label)

	sub_obj_label = Label.new()
	sub_obj_label.text = "Objetivo: Busca pistas sobre Clara (#407)"
	sub_obj_label.add_theme_font_size_override("font_size", 13)
	sub_obj_label.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64, 0.78))
	top_left.add_child(sub_obj_label)

	radio_badge = Label.new()
	radio_badge.text = "● RADIO: SILENCIO"
	radio_badge.add_theme_font_size_override("font_size", 13)
	radio_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.66, 0.75))
	top_left.add_child(radio_badge)

	# Botón de pausa arriba a la derecha
	var pause_btn := Button.new()
	pause_btn.text = "❚❚"
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -74
	pause_btn.offset_top = 16
	pause_btn.offset_right = -24
	pause_btn.offset_bottom = 60
	_style_touch_btn(pause_btn)
	pause_btn.pressed.connect(_toggle_pause)
	cl.add_child(pause_btn)

	# Mensaje contextual centrado abajo
	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.offset_left = -300
	hint_label.offset_right = 300
	hint_label.offset_top = -108
	hint_label.offset_bottom = -70
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 17)
	hint_label.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80, 0.92))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hint_label)

	# Joystick virtual desplazado a la derecha para mejor ergonomía en pantallas 20:9
	joystick = AlphaJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 104
	joystick.offset_top = -204
	joystick.offset_right = 264
	joystick.offset_bottom = -44
	cl.add_child(joystick)
	player.virtual_joystick = joystick

	# Botones táctiles (abajo derecha)
	interact_btn = Button.new()
	interact_btn.text = "USAR"
	interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact_btn.offset_left = -206
	interact_btn.offset_top = -176
	interact_btn.offset_right = -102
	interact_btn.offset_bottom = -118
	interact_btn.visible = false
	_style_touch_btn(interact_btn, Color(0.36, 0.22, 0.10, 0.82))
	interact_btn.pressed.connect(func(): player.trigger_interact())
	cl.add_child(interact_btn)

	flashlight_btn = Button.new()
	flashlight_btn.text = "LUZ: ON"
	flashlight_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flashlight_btn.offset_left = -138
	flashlight_btn.offset_top = -102
	flashlight_btn.offset_right = -30
	flashlight_btn.offset_bottom = -46
	_style_touch_btn(flashlight_btn)
	flashlight_btn.pressed.connect(func(): player.toggle_flashlight())
	cl.add_child(flashlight_btn)

	sprint_btn = Button.new()
	sprint_btn.text = "CORRER"
	sprint_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_btn.offset_left = -258
	sprint_btn.offset_top = -102
	sprint_btn.offset_right = -152
	sprint_btn.offset_bottom = -46
	_style_touch_btn(sprint_btn)
	sprint_btn.button_down.connect(func(): player.set_sprinting(true))
	sprint_btn.button_up.connect(func(): player.set_sprinting(false))
	cl.add_child(sprint_btn)

	# Panel de documentos / notas clínicas
	note_panel = PanelContainer.new()
	note_panel.visible = false
	note_panel.set_anchors_preset(Control.PRESET_CENTER)
	note_panel.offset_left = -290
	note_panel.offset_top = -140
	note_panel.offset_right = 290
	note_panel.offset_bottom = 140
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.055, 0.06, 0.058, 0.94)
	nsb.border_color = Color(0.70, 0.56, 0.36, 0.82)
	nsb.set_border_width_all(2)
	nsb.set_corner_radius_all(10)
	nsb.set_content_margin_all(22)
	note_panel.add_theme_stylebox_override("panel", nsb)
	cl.add_child(note_panel)

	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 12)
	note_panel.add_child(nv)

	note_title = Label.new()
	note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_title.add_theme_font_size_override("font_size", 16)
	note_title.add_theme_color_override("font_color", Color(0.86, 0.34, 0.26, 0.96))
	nv.add_child(note_title)

	note_text = Label.new()
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.add_theme_font_size_override("font_size", 15)
	note_text.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))
	nv.add_child(note_text)

	var close_note := Button.new()
	close_note.text = "CERRAR DOCUMENTO"
	_style_touch_btn(close_note)
	close_note.pressed.connect(_close_note)
	nv.add_child(close_note)

	# Panel modal (Pausa / Game Over / Fin de Capítulo 1)
	modal_panel = PanelContainer.new()
	modal_panel.visible = false
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -245
	modal_panel.offset_top = -145
	modal_panel.offset_right = 245
	modal_panel.offset_bottom = 145
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.05, 0.055, 0.052, 0.95)
	msb.border_color = Color(0.58, 0.16, 0.14, 0.82)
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
	modal_title.add_theme_font_size_override("font_size", 23)
	modal_title.add_theme_color_override("font_color", Color(0.93, 0.89, 0.82))
	mv.add_child(modal_title)

	modal_body = Label.new()
	modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_theme_font_size_override("font_size", 15)
	modal_body.add_theme_color_override("font_color", Color(0.78, 0.75, 0.68))
	mv.add_child(modal_body)

	modal_primary_btn = Button.new()
	modal_primary_btn.text = "REINTENTAR"
	_style_touch_btn(modal_primary_btn)
	mv.add_child(modal_primary_btn)

	modal_menu_btn = Button.new()
	modal_menu_btn.text = "MENÚ PRINCIPAL"
	_style_touch_btn(modal_menu_btn)
	modal_menu_btn.pressed.connect(func():
		SceneLoader.transition_to("res://scenes/main_menu.tscn", "ALPHA", "«La niebla permanece en Santa Clara.»")
	)
	mv.add_child(modal_menu_btn)

func _show_temporary_hint(text: String, duration := 3.5) -> void:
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

func _trigger_otherworld_shift() -> void:
	if otherworld_triggered:
		return
	otherworld_triggered = true
	if audio_siren.stream:
		audio_siren.volume_db = -5.0
		audio_siren.play()
	# La niebla se oscurece con un tinte rojizo-ceniza y El Vigía se vuelve más agresivo
	var tw := create_tween()
	tw.tween_property(world_env, "fog_light_color", Color(0.24, 0.13, 0.11), 2.5)
	tw.parallel().tween_property(world_env, "fog_density", 0.105, 2.5)
	stalker.detection_range = 10.5
	stalker.chase_speed = 2.45
	sub_obj_label.text = "Objetivo: ¡Corre hacia la Reja Norte!"
	_show_temporary_hint("¡La sirena suena! Corre hacia la Reja Norte antes de que te alcance.", 5.0)

func _process(delta: float) -> void:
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

	siren_timer -= delta
	if siren_timer <= 0.0:
		siren_timer = randf_range(38.0, 56.0)
		if audio_siren.stream and not audio_siren.playing:
			audio_siren.volume_db = -14.0
			audio_siren.play()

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

	current_interactable = {}
	var best_d := 2.7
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
			prompt = "Abrir Reja Norte (%d/%d llaves)" % [keys_collected, TOTAL_KEYS]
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
			obj_label.text = "Llaves Maestras: %d / %d" % [keys_collected, TOTAL_KEYS]
			if audio_pickup.stream:
				audio_pickup.play()
			if keys_collected >= TOTAL_KEYS:
				_trigger_otherworld_shift()
			else:
				sub_obj_label.text = "Objetivo: Busca la 2.ª llave en el Ala Este"
				_show_temporary_hint("%s obtenida (%d/%d)." % [it.get("key_name", "Llave"), keys_collected, TOTAL_KEYS], 3.5)
		"note":
			if not it.get("read", false):
				it["read"] = true
				clues_found += 1
				if it.get("id", "") == "note_reception" and keys_collected == 0:
					sub_obj_label.text = "Objetivo: Archivos (Oeste) y Aislamiento (Este)"
			note_open = true
			note_title.text = it.get("title", "DOCUMENTO")
			note_text.text = it["text"]
			note_panel.visible = true
			player.set_look_enabled(false)
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		"gate":
			if keys_collected >= TOTAL_KEYS:
				_on_victory()
			else:
				_show_temporary_hint("Sellada con dos candados oxidados. Faltan llaves maestras.", 2.8)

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
		modal_body.text = "Alpha v%s — %s\nPistas leídas: %d / 3 · Llaves: %d / %d" % [VersionInfo.VERSION, VersionInfo.CODENAME, clues_found, keys_collected, TOTAL_KEYS]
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
	modal_body.text = "El Vigía te alcanzó entre la niebla.\nLlaves encontradas: %d / %d · Pistas: %d / 3" % [keys_collected, TOTAL_KEYS, clues_found]
	modal_primary_btn.text = "REINTENTAR"
	for c in modal_primary_btn.pressed.get_connections():
		modal_primary_btn.pressed.disconnect(c["callable"])
	modal_primary_btn.pressed.connect(func():
		SceneLoader.transition_to("res://scenes/world.tscn", "CAPÍTULO 1 — PABELLÓN DE ADMISIÓN")
	)
	modal_panel.visible = true

func _on_victory() -> void:
	is_ended = true
	stalker.active = false
	player.set_look_enabled(false)
	audio_static.volume_db = -60.0
	if audio_pickup.stream:
		audio_pickup.play()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	modal_title.text = "CAPÍTULO 1 COMPLETADO"
	modal_body.text = "Cruzas la Reja Norte mientras la sirena se apaga en la distancia.\nAl frente, la ceniza cae sobre un patio silencioso...\nLa voz de Clara vuelve a sonar en tu radio.\n\nPistas halladas: %d / 3 · Próximamente: Capítulo 2 — El Patio de Ceniza (v0.3.0)." % clues_found
	modal_primary_btn.text = "REJUGAR CAPÍTULO 1"
	for c in modal_primary_btn.pressed.get_connections():
		modal_primary_btn.pressed.disconnect(c["callable"])
	modal_primary_btn.pressed.connect(func():
		SceneLoader.transition_to("res://scenes/world.tscn", "CAPÍTULO 1 — PABELLÓN DE ADMISIÓN")
	)
	modal_panel.visible = true

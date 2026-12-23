extends Node3D

const TOTAL_KEYS := 2
const TOTAL_CLUES := 4

var player: PlayerController
var world_env: Environment
var keys_collected: int = 0
var has_key_archives: bool = false
var has_key_isolation: bool = false
var clues_found: int = 0
var clues_read: Dictionary = {}
var collected_docs: Array[Dictionary] = []
var visited_rooms: Dictionary = {"corridor": true, "archives": false, "isolation": false}
var otherworld_triggered: bool = false

var interactables: Array[Dictionary] = []
var flicker_lights: Array[Dictionary] = []
var reflection_probes: Array[ReflectionProbe] = []
var bounce_lights: Array[OmniLight3D] = []
var fog_cards: Array[MeshInstance3D] = []
var anomaly_points: Array[Vector3] = []
var ash_particles: CPUParticles3D
var current_interactable: Dictionary = {}

var is_paused: bool = false
var is_ended: bool = false
var note_open: bool = false
var _temp_hint_timer: float = 0.0

# Timers de terror psicológico sutil
var drip_timer: float = 7.0
var thud_timer: float = 22.0
var siren_timer: float = 48.0
var _time: float = 0.0

# Materials PBR PC-grade + Height Maps (POM Ray-Marching)
var mat_floor: StandardMaterial3D
var mat_wall: StandardMaterial3D
var mat_wall_rust: StandardMaterial3D
var mat_ceiling: StandardMaterial3D
var h_floor: Texture2D
var h_wall: Texture2D
var h_rust: Texture2D

# Audio
var audio_drone: AudioStreamPlayer
var audio_static: AudioStreamPlayer
var audio_pickup: AudioStreamPlayer
var audio_siren: AudioStreamPlayer
var audio_thud: AudioStreamPlayer
var audio_drip: AudioStreamPlayer

# UI
var overlay_mat: ShaderMaterial
var obj_label: Label
var sub_obj_label: Label
var hint_label: Label
var radio_badge: Label
var fps_label: Label
var interact_btn: Button
var sprint_btn: Button
var flashlight_btn: Button
var note_panel: PanelContainer
var note_title: Label
var note_text: Label
var inventory_menu: InventoryMenu
var victory_panel: PanelContainer
var victory_body: Label
var joystick: AlphaJoystick

func _ready() -> void:
	_setup_materials()
	_setup_environment()
	_build_level()
	_spawn_player()
	_setup_audio()
	_build_hud()

	player.interact_pressed.connect(_on_interact_pressed)
	player.flashlight_toggled.connect(_on_flashlight_toggled)
	GraphicsSettings.settings_changed.connect(_on_graphics_changed)
	_on_graphics_changed()

	if OS.get_name() != "Android":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	_show_temporary_hint("Pabellón Alpha — Pulsa ❚❚ para abrir tu maletín y el mapa del edificio.", 5.5)

func _make_pbr_mat(albedo_p: String, normal_p: String, rough_p: String, ao_p: String, tint: Color, metallic: float, tri_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(albedo_p)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if not normal_p.is_empty():
		m.normal_enabled = true
		m.normal_texture = load(normal_p)
		m.normal_scale = 1.45
	if not rough_p.is_empty():
		m.roughness_texture = load(rough_p)
		m.roughness = 1.0
	else:
		m.roughness = 0.88
	if not ao_p.is_empty():
		m.ao_enabled = true
		m.ao_texture = load(ao_p)
		m.ao_light_affect = 0.72
	m.metallic = metallic
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = tri_scale
	return m

func _setup_materials() -> void:
	h_floor = load("res://assets/textures/floor_tile_height.png")
	h_wall = load("res://assets/textures/wall_hospital_height.png")
	h_rust = load("res://assets/textures/otherworld_rust_height.png")

	mat_floor = _make_pbr_mat(
		"res://assets/textures/floor_tile_albedo.png",
		"res://assets/textures/floor_tile_normal.png",
		"res://assets/textures/floor_tile_roughness.png",
		"res://assets/textures/floor_tile_ao.png",
		Color(0.96, 0.97, 0.93), 0.10, Vector3(0.45, 0.45, 0.45)
	)
	mat_wall = _make_pbr_mat(
		"res://assets/textures/wall_hospital_albedo.png",
		"res://assets/textures/wall_hospital_normal.png",
		"res://assets/textures/wall_hospital_roughness.png",
		"res://assets/textures/wall_hospital_ao.png",
		Color(0.96, 0.97, 0.94), 0.06, Vector3(0.32, 0.315, 0.32)
	)
	mat_wall_rust = _make_pbr_mat(
		"res://assets/textures/otherworld_rust_albedo.png",
		"res://assets/textures/otherworld_rust_normal.png",
		"res://assets/textures/otherworld_rust_roughness.png",
		"res://assets/textures/otherworld_rust_ao.png",
		Color(0.96, 0.88, 0.84), 0.48, Vector3(0.50, 0.50, 0.50)
	)
	mat_ceiling = _make_pbr_mat(
		"res://assets/textures/ceiling_concrete_albedo.png",
		"res://assets/textures/ceiling_concrete_normal.png",
		"res://assets/textures/ceiling_concrete_roughness.png",
		"res://assets/textures/ceiling_concrete_ao.png",
		Color(0.88, 0.90, 0.88), 0.02, Vector3(0.35, 0.35, 0.35)
	)

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	world_env = Environment.new()
	world_env.background_mode = Environment.BG_COLOR
	world_env.background_color = Color(0.09, 0.10, 0.10)
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color(0.18, 0.20, 0.19)
	world_env.ambient_light_energy = 0.36

	world_env.fog_enabled = true
	world_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	world_env.fog_light_color = Color(0.21, 0.23, 0.22)
	world_env.fog_density = 0.088
	world_env.fog_sky_affect = 0.82

	GraphicsSettings.apply_to_environment(world_env)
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
	omni.omni_attenuation = 1.6
	omni.shadow_enabled = false
	add_child(omni)
	flicker_lights.append({
		"light": omni,
		"base": energy,
		"strength": flicker_strength,
		"seed": randf() * 100.0
	})

func _add_reflection_probe(pos: Vector3, sz: Vector3, tint: Color) -> void:
	var rp := ReflectionProbe.new()
	rp.position = pos
	rp.size = sz
	rp.box_projection = true
	rp.interior = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = tint
	rp.ambient_color_energy = 0.25
	rp.intensity = 1.15
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(rp)
	reflection_probes.append(rp)

func _add_bounce_light(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var b := OmniLight3D.new()
	b.position = pos
	b.light_color = color
	b.light_energy = energy
	b.omni_range = light_range
	b.omni_attenuation = 2.0
	b.shadow_enabled = false
	add_child(b)
	bounce_lights.append(b)

func _add_fog_card(pos: Vector3, sz: Vector2, alpha: float) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = sz
	mi.mesh = qm
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = load("res://assets/textures/fog_wisp.png")
	fm.albedo_color = Color(0.70, 0.74, 0.72, alpha)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = fm
	mi.position = pos
	add_child(mi)
	fog_cards.append(mi)

func _build_level() -> void:
	var H := 3.2
	# === Pasillo principal ===
	_add_box(Vector3(0, -0.1, -5), Vector3(4.6, 0.2, 34.0), mat_floor)
	_add_box(Vector3(0, H + 0.1, -5), Vector3(4.6, 0.2, 34.0), mat_ceiling, false)
	_add_box(Vector3(0, H * 0.5, 12.1), Vector3(4.6, H, 0.25), mat_wall)
	_add_box(Vector3(0, H * 0.5, -22.1), Vector3(4.6, H, 0.25), mat_wall_rust)

	_add_box(Vector3(-2.3, H * 0.5, 7.1), Vector3(0.25, H, 10.2), mat_wall)
	_add_box(Vector3(-2.3, H * 0.5, -12.1), Vector3(0.25, H, 20.2), mat_wall)
	_add_box(Vector3(2.3, H * 0.5, 2.1), Vector3(0.25, H, 20.2), mat_wall)
	_add_box(Vector3(2.3, H * 0.5, -17.1), Vector3(0.25, H, 10.2), mat_wall)

	# === Sala oeste: Archivos Clínicos ===
	_add_box(Vector3(-5.8, -0.1, 0), Vector3(7.2, 0.2, 6.4), mat_floor)
	_add_box(Vector3(-5.8, H + 0.1, 0), Vector3(7.2, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(-9.3, H * 0.5, 0), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, 3.1), Vector3(7.2, H, 0.25), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -3.1), Vector3(7.2, H, 0.25), mat_wall)

	# === Sala este: Aislamiento "Otherworld" ===
	_add_box(Vector3(6.05, -0.1, -10), Vector3(7.6, 0.2, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H + 0.1, -10), Vector3(7.6, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(9.8, H * 0.5, -10), Vector3(0.25, H, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -6.9), Vector3(7.6, H, 0.25), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -13.1), Vector3(7.6, H, 0.25), mat_wall_rust)

	# === Sondas de reflejo + rebote indirecto (Trazado de Rayos simulado) ===
	_add_reflection_probe(Vector3(0, 1.6, -3.0), Vector3(5.4, 3.8, 34.0), Color(0.22, 0.25, 0.23))
	_add_reflection_probe(Vector3(-5.8, 1.6, 0.0), Vector3(8.0, 3.8, 7.2), Color(0.20, 0.24, 0.22))
	_add_reflection_probe(Vector3(6.0, 1.6, -10.0), Vector3(8.2, 3.8, 7.2), Color(0.32, 0.14, 0.10))

	_add_bounce_light(Vector3(0, 0.45, 5.8), Color(0.55, 0.62, 0.50), 0.38, 6.5)
	_add_bounce_light(Vector3(-6.2, 0.45, 0.0), Color(0.48, 0.56, 0.52), 0.34, 6.0)
	_add_bounce_light(Vector3(7.0, 0.45, -10.0), Color(0.78, 0.26, 0.14), 0.55, 7.0)

	# === Relieve arquitectónico: pilastras, vigas y tuberías ===
	for pz in [9.2, 3.0, -3.5, -13.0]:
		_spawn_glb("res://assets/models/wall_pillar.glb", Vector3(-2.12, 0, pz), 90.0)
		_spawn_glb("res://assets/models/wall_pillar.glb", Vector3(2.12, 0, pz), -90.0)
		_spawn_glb("res://assets/models/ceiling_beam.glb", Vector3(0, H - 0.14, pz), 0.0)

	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, 7.6), 90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, -9.5), 90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, 5.0), -90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, -15.5), -90.0)

	# === Pista 1: Escritorio de Recepción ===
	var desk_rec := _spawn_glb("res://assets/models/wooden_desk.glb", Vector3(-1.35, 0, 7.2), 90.0, Vector3.ONE, Vector3(0.85, 0.85, 1.4))
	if desk_rec:
		interactables.append({
			"type": "note",
			"id": "note_reception",
			"read": false,
			"node": desk_rec,
			"pos": Vector3(-1.1, 0.9, 7.2),
			"prompt": "Examinar Registro de Ingreso #407",
			"title": "REGISTRO DE INGRESO — EXPEDIENTE #407",
			"text": "Paciente: CLARA REYES — Edad: 19 años.\nFecha de ingreso: 19 de octubre, 03:17.\nResponsable que autoriza el traslado a Aislamiento: [tinta corrida... iniciales 'M. R.'].\n\nNota al margen:\n«La Reja Norte fue sellada con dos llaves maestras ocultas por seguridad: una fue escondida dentro de los casilleros de Archivos (Oeste) y la otra en el Ala de Aislamiento (Este). Usa tu mapa (❚❚) para orientarte.»"
		})

	# === Pista 2: Silla de ruedas solitaria ===
	var chair := _spawn_glb("res://assets/models/wheelchair.glb", Vector3(0.95, 0, -5.4), -135.0, Vector3.ONE, Vector3(0.7, 1.0, 0.7))
	if chair:
		anomaly_points.append(Vector3(0.95, 1.0, -5.4))
		interactables.append({
			"type": "note",
			"id": "note_chair",
			"read": false,
			"node": chair,
			"pos": Vector3(0.95, 0.9, -5.4),
			"prompt": "Inspeccionar etiqueta en la silla de ruedas",
			"title": "ETIQUETA RASGADA — HABITACIÓN 407",
			"text": "Atada al descansabrazos oxidado hay una pulsera hospitalaria rota.\nEn el reverso alguien escribió con pulso tembloroso:\n\n«Prometiste volver al amanecer, Mateo. La niebla no se levantó nunca. Si no recuerdas por qué cerraste la puerta, el Pabellón te obligará a recordarlo.»"
		})

	# === Camillas hospitalarias (LLAVE #2 ESCONDIDA bajo el colchón rasgado de la camilla del Ala Este!) ===
	_spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(-1.62, 0, -13.8), 6.0, Vector3.ONE, Vector3(0.85, 1.0, 1.9))
	var gurney_east := _spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(5.6, 0, -7.8), 88.0, Vector3.ONE, Vector3(1.9, 1.0, 0.85))
	if gurney_east:
		interactables.append({
			"type": "hidden_key_isolation",
			"node": gurney_east,
			"pos": Vector3(5.6, 0.9, -8.1),
			"prompt": "Revisar colchón rasgado de la camilla",
			"collected": false
		})

	# === Casilleros en pasillo + Sala de Archivos (LLAVE #1 ESCONDIDA en el fondo falso del Casillero #02!) ===
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 4.4), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-1.92, 0, 3.6), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 2.4), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	_spawn_glb("res://assets/models/rusty_locker.glb", Vector3(1.92, 0, 1.6), -90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))

	var lk1 := _spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -1.6), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	var lk2 := _spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, -0.8), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	var lk3 := _spawn_glb("res://assets/models/rusty_locker.glb", Vector3(-8.8, 0, 0.0), 90.0, Vector3.ONE, Vector3(0.6, 2.0, 0.55))
	if lk1:
		interactables.append({
			"type": "inspect",
			"pos": Vector3(-8.2, 1.1, -1.6),
			"prompt": "Revisar Casillero #01",
			"message": "Casillero #01: solo batas manchadas de humedad y expedientes ilegibles."
		})
	if lk2:
		interactables.append({
			"type": "hidden_key_archives",
			"node": lk2,
			"pos": Vector3(-8.2, 1.1, -0.8),
			"prompt": "Registrar Casillero #02",
			"collected": false
		})
	if lk3:
		interactables.append({
			"type": "inspect",
			"pos": Vector3(-8.2, 1.1, 0.0),
			"prompt": "Revisar Casillero #03",
			"message": "Casillero #03: en la puerta interior alguien rayó: «Fondo falso en el casillero central»."
		})

	# === Pista 3: Informe privado del Dr. Valdés (Archivos) ===
	var desk_arch := _spawn_glb("res://assets/models/wooden_desk.glb", Vector3(-6.0, 0, 2.3), 180.0, Vector3.ONE, Vector3(1.4, 0.85, 0.85))
	if desk_arch:
		interactables.append({
			"type": "note",
			"id": "note_doctor",
			"read": false,
			"node": desk_arch,
			"pos": Vector3(-6.0, 0.9, 2.0),
			"prompt": "Leer Informe Privado del Dr. Valdés",
			"title": "INFORME CONFIDENCIAL — DR. VALDÉS",
			"text": "«El cierre del Sanatorio Santa Clara no se debió a un incendio. Desde la noche del 19 de octubre, varios pacientes reportaron un silencio absoluto fuera de los muros y voces surgiendo de radios sin baterías.\n\nPor precaución oculté la Llave Maestra de Archivos en el fondo falso del casillero central (#02) al fondo de esta sala.»"
		})

	# Puertas y barriles
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(0, 0, 11.95), 0.0)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(-2.18, 0, -6.5), 90.0)
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(2.18, 0, -3.2), -90.0)

	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(7.6, 0, -10.8), 0.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(8.5, 0, -8.3), 25.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(-4.2, 0, -2.3), 10.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))

	# === Pista 4: Radio de Bolsillo en Ala Este (da la pista de la llave escondida bajo el colchón!) ===
	anomaly_points.append(Vector3(7.6, 1.1, -10.8))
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
			"text": "«...Mateo... no tengas miedo del silencio. Aquí nadie te persigue todavía... solo tu memoria.\n\nNo dejé la llave a la vista. La escondí debajo del colchón rasgado de la camilla en esta misma sala para que no pudieran quitármela. Tómala y cruza la Reja Norte...»"
		})

	# Reja Norte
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
		_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(0, H - 0.14, z), 90.0)
	_add_flicker_light(Vector3(0, H - 0.48, 6.0), Color(0.84, 0.92, 0.76), 1.45, 9.2, 0.22)
	_add_flicker_light(Vector3(0, H - 0.48, -2.0), Color(0.78, 0.88, 0.72), 1.12, 9.0, 0.65)
	_add_flicker_light(Vector3(0, H - 0.48, -17.5), Color(0.95, 0.54, 0.28), 1.90, 9.5, 0.35)
	_add_flicker_light(Vector3(-6.2, H - 0.48, 0.0), Color(0.76, 0.84, 0.78), 1.25, 8.8, 0.38)
	_add_flicker_light(Vector3(7.4, H - 0.48, -10.0), Color(0.96, 0.34, 0.16), 2.25, 10.0, 0.52)

	# Capas suaves de niebla flotante
	_add_fog_card(Vector3(0.0, 1.1, 1.5), Vector2(4.2, 2.2), 0.14)
	_add_fog_card(Vector3(-0.3, 1.0, -7.2), Vector2(4.5, 2.4), 0.16)
	_add_fog_card(Vector3(0.2, 1.1, -15.5), Vector2(4.6, 2.5), 0.18)
	_add_fog_card(Vector3(6.2, 1.0, -10.0), Vector2(4.2, 2.2), 0.15)

	# Ceniza flotante
	ash_particles = CPUParticles3D.new()
	ash_particles.position = Vector3(0, 2.2, -5.0)
	ash_particles.amount = GraphicsSettings.get_particle_amount(85)
	ash_particles.lifetime = 6.5
	ash_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash_particles.emission_box_extents = Vector3(10.0, 2.2, 16.0)
	ash_particles.direction = Vector3(0.2, -1.0, 0.1)
	ash_particles.spread = 28.0
	ash_particles.gravity = Vector3(0, -0.04, 0)
	ash_particles.initial_velocity_min = 0.06
	ash_particles.initial_velocity_max = 0.18
	ash_particles.scale_amount_min = 0.015
	ash_particles.scale_amount_max = 0.032
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3.ONE
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.84, 0.80, 0.74, 0.56)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = pmat
	ash_particles.mesh = pmesh
	add_child(ash_particles)

func _spawn_player() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.05, 9.6)
	add_child(player)

func _setup_audio() -> void:
	audio_drone = AudioStreamPlayer.new()
	var s_drone: AudioStream = load("res://assets/audio/ambient_drone.wav")
	if s_drone is AudioStreamWAV:
		s_drone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio_drone.stream = s_drone
	audio_drone.volume_db = -14.0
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

	audio_thud = AudioStreamPlayer.new()
	audio_thud.stream = load("res://assets/audio/distant_thud.wav")
	audio_thud.volume_db = -13.0
	add_child(audio_thud)

	audio_drip = AudioStreamPlayer.new()
	audio_drip.stream = load("res://assets/audio/water_drip.wav")
	audio_drip.volume_db = -15.0
	add_child(audio_drip)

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

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = load("res://shaders/horror_overlay.gdshader")
	overlay.material = overlay_mat
	cl.add_child(overlay)

	var dot := ColorRect.new()
	dot.color = Color(0.92, 0.88, 0.78, 0.45)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(dot)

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
	sub_obj_label.text = "Objetivo: Examina la recepción (#407)"
	sub_obj_label.add_theme_font_size_override("font_size", 13)
	sub_obj_label.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64, 0.78))
	top_left.add_child(sub_obj_label)

	radio_badge = Label.new()
	radio_badge.text = "● RADIO 88.7: SILENCIO"
	radio_badge.add_theme_font_size_override("font_size", 13)
	radio_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.66, 0.75))
	top_left.add_child(radio_badge)

	fps_label = Label.new()
	fps_label.text = "60 FPS"
	fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fps_label.offset_left = -168
	fps_label.offset_top = 24
	fps_label.offset_right = -90
	fps_label.offset_bottom = 52
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 14)
	fps_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.72, 0.85))
	fps_label.visible = GraphicsSettings.show_fps
	cl.add_child(fps_label)

	# Botón de Pausa -> abre directamente el Inventario estilo RE4
	var pause_btn := Button.new()
	pause_btn.text = "❚❚"
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -78
	pause_btn.offset_top = 16
	pause_btn.offset_right = -24
	pause_btn.offset_bottom = 60
	_style_touch_btn(pause_btn)
	pause_btn.pressed.connect(_toggle_inventory_pause)
	cl.add_child(pause_btn)

	hint_label = Label.new()
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.offset_left = -330
	hint_label.offset_right = 330
	hint_label.offset_top = -110
	hint_label.offset_bottom = -68
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 16)
	hint_label.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80, 0.94))
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hint_label)

	# Joystick virtual ergonómico
	joystick = AlphaJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 104
	joystick.offset_top = -204
	joystick.offset_right = 264
	joystick.offset_bottom = -44
	cl.add_child(joystick)
	player.virtual_joystick = joystick

	interact_btn = Button.new()
	interact_btn.text = "USAR"
	interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact_btn.offset_left = -206
	interact_btn.offset_top = -176
	interact_btn.offset_right = -102
	interact_btn.offset_bottom = -118
	interact_btn.visible = false
	_style_touch_btn(interact_btn, Color(0.36, 0.22, 0.10, 0.84))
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

	# Panel de documentos / lectura rápida
	note_panel = PanelContainer.new()
	note_panel.visible = false
	note_panel.set_anchors_preset(Control.PRESET_CENTER)
	note_panel.offset_left = -305
	note_panel.offset_top = -155
	note_panel.offset_right = 305
	note_panel.offset_bottom = 155
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.055, 0.06, 0.058, 0.95)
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
	close_note.text = "GUARDAR EN ARCHIVO Y CERRAR"
	_style_touch_btn(close_note)
	close_note.pressed.connect(_close_note)
	nv.add_child(close_note)

	# === MENÚ DE PAUSA = INVENTARIO ESTILO RESIDENT EVIL 4 + MAPA SILENT HILL ===
	inventory_menu = InventoryMenu.new()
	inventory_menu.visible = false
	inventory_menu.resumed.connect(_toggle_inventory_pause)
	inventory_menu.return_to_main_menu.connect(func():
		SceneLoader.transition_to("res://scenes/main_menu.tscn", "ALPHA", "«La niebla permanece en Santa Clara.»")
	)
	inventory_menu.toggle_flashlight_requested.connect(func():
		player.toggle_flashlight()
		inventory_menu.refresh_inventory(_build_inventory_state())
	)
	cl.add_child(inventory_menu)

	# Panel de Victoria (Fin de Capítulo 1)
	victory_panel = PanelContainer.new()
	victory_panel.visible = false
	victory_panel.set_anchors_preset(Control.PRESET_CENTER)
	victory_panel.offset_left = -265
	victory_panel.offset_top = -155
	victory_panel.offset_right = 265
	victory_panel.offset_bottom = 155
	var vsb := StyleBoxFlat.new()
	vsb.bg_color = Color(0.05, 0.055, 0.052, 0.96)
	vsb.border_color = Color(0.62, 0.18, 0.15, 0.85)
	vsb.set_border_width_all(2)
	vsb.set_corner_radius_all(12)
	vsb.set_content_margin_all(22)
	victory_panel.add_theme_stylebox_override("panel", vsb)
	cl.add_child(victory_panel)

	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 12)
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	victory_panel.add_child(vv)

	var vtitle := Label.new()
	vtitle.text = "CAPÍTULO 1 COMPLETADO"
	vtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vtitle.add_theme_font_size_override("font_size", 22)
	vtitle.add_theme_color_override("font_color", Color(0.93, 0.89, 0.82))
	vv.add_child(vtitle)

	victory_body = Label.new()
	victory_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	victory_body.add_theme_font_size_override("font_size", 14)
	victory_body.add_theme_color_override("font_color", Color(0.80, 0.76, 0.68))
	vv.add_child(victory_body)

	var v_replay := Button.new()
	v_replay.text = "REJUGAR CAPÍTULO 1"
	_style_touch_btn(v_replay)
	v_replay.pressed.connect(func():
		SceneLoader.transition_to("res://scenes/world.tscn", "CAPÍTULO 1 — PABELLÓN DE ADMISIÓN")
	)
	vv.add_child(v_replay)

	var v_menu := Button.new()
	v_menu.text = "MENÚ PRINCIPAL"
	_style_touch_btn(v_menu)
	v_menu.pressed.connect(func():
		SceneLoader.transition_to("res://scenes/main_menu.tscn", "ALPHA", "«La niebla permanece en Santa Clara.»")
	)
	vv.add_child(v_menu)

func _build_inventory_state() -> Dictionary:
	return {
		"otherworld": otherworld_triggered,
		"flashlight_on": player.flashlight_on,
		"key_archives": has_key_archives,
		"key_isolation": has_key_isolation,
		"documents": collected_docs,
		"player_pos": player.global_position,
		"player_yaw": player.yaw,
		"visited": visited_rooms,
		"clues_read": clues_read,
		"objective": sub_obj_label.text
	}

func _on_graphics_changed() -> void:
	GraphicsSettings.apply_to_environment(world_env)
	GraphicsSettings.apply_to_overlay(overlay_mat)
	GraphicsSettings.apply_to_pbr_material(mat_wall, h_wall, 0.032)
	GraphicsSettings.apply_to_pbr_material(mat_floor, h_floor, 0.026)
	GraphicsSettings.apply_to_pbr_material(mat_wall_rust, h_rust, 0.055)
	for rp in reflection_probes:
		rp.visible = GraphicsSettings.ray_tracing_level >= 2
	for bl in bounce_lights:
		bl.visible = GraphicsSettings.ray_tracing_level >= 1
	if ash_particles:
		ash_particles.amount = GraphicsSettings.get_particle_amount(85)
	for fc in fog_cards:
		fc.visible = GraphicsSettings.particles_level >= 1
	if fps_label:
		fps_label.visible = GraphicsSettings.show_fps

func _show_temporary_hint(text: String, duration := 3.8) -> void:
	hint_label.text = text
	_temp_hint_timer = duration

func _on_flashlight_toggled(is_on: bool) -> void:
	if flashlight_btn:
		flashlight_btn.text = "LUZ: ON" if is_on else "LUZ: OFF"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_TAB, KEY_I]:
			if note_open:
				_close_note()
			elif not is_ended:
				_toggle_inventory_pause()

func _trigger_otherworld_shift() -> void:
	if otherworld_triggered:
		return
	otherworld_triggered = true
	if audio_siren.stream:
		audio_siren.volume_db = -6.0
		audio_siren.play()
	var tw := create_tween()
	tw.tween_property(world_env, "fog_light_color", Color(0.24, 0.13, 0.11), 3.0)
	tw.parallel().tween_property(world_env, "fog_density", 0.112, 3.0)
	sub_obj_label.text = "Objetivo: Cruza la Reja Norte hacia el patio"
	_show_temporary_hint("La sirena vuelve a sonar... lleva ambas llaves a la Reja Norte.", 5.0)

func _update_visited_rooms() -> void:
	var px := player.global_position.x
	var pz := player.global_position.z
	if px < -2.4 and pz > -3.2 and pz < 3.2:
		visited_rooms["archives"] = true
	elif px > 2.4 and pz < -6.8 and pz > -13.2:
		visited_rooms["isolation"] = true

func _process(delta: float) -> void:
	_time += delta
	if fps_label and fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	for item in flicker_lights:
		var l: OmniLight3D = item["light"]
		var base: float = item["base"]
		var st: float = item["strength"]
		var sd: float = item["seed"]
		var wave := sin(_time * 16.0 + sd) * sin(_time * 4.8 + sd * 2.0)
		var drop := 0.28 if wave > 0.74 else 1.0
		l.light_energy = max(0.15, base * (1.0 - st * 0.24 * abs(wave)) * drop)

	for i in range(fog_cards.size()):
		fog_cards[i].position.x += sin(_time * 0.3 + i * 1.4) * 0.06 * delta

	if is_paused or is_ended:
		return

	_update_visited_rooms()

	if _temp_hint_timer > 0.0:
		_temp_hint_timer = maxf(0.0, _temp_hint_timer - delta)

	drip_timer -= delta
	if drip_timer <= 0.0:
		drip_timer = randf_range(7.5, 15.0)
		if audio_drip.stream:
			audio_drip.pitch_scale = randf_range(0.88, 1.15)
			audio_drip.play()

	thud_timer -= delta
	if thud_timer <= 0.0:
		thud_timer = randf_range(24.0, 42.0)
		if audio_thud.stream:
			audio_thud.pitch_scale = randf_range(0.85, 1.05)
			audio_thud.play()

	siren_timer -= delta
	if siren_timer <= 0.0:
		siren_timer = randf_range(48.0, 72.0)
		if audio_siren.stream and not audio_siren.playing:
			audio_siren.volume_db = -17.0
			audio_siren.play()

	var best_anomaly := 999.0
	for pt in anomaly_points:
		best_anomaly = minf(best_anomaly, player.global_position.distance_to(pt))
	var interference: float = clamp(1.0 - (best_anomaly - 1.2) / 5.5, 0.0, 0.72)
	if otherworld_triggered:
		interference = maxf(interference, 0.34 + 0.12 * sin(_time * 2.4))

	audio_static.volume_db = lerp(-60.0, -14.0, pow(interference, 0.9))
	audio_static.pitch_scale = 0.90 + interference * 0.28
	overlay_mat.set_shader_parameter("danger_pulse", interference * 0.45)

	if otherworld_triggered:
		radio_badge.text = "▲ RADIO 88.7: TRANSMISIÓN ACTIVA"
		radio_badge.add_theme_color_override("font_color", Color(0.92, 0.32, 0.24, 0.94))
	elif interference > 0.16:
		radio_badge.text = "● RADIO 88.7: INTERFERENCIA"
		radio_badge.add_theme_color_override("font_color", Color(0.90, 0.70, 0.30, 0.88))
	else:
		radio_badge.text = "● RADIO 88.7: SILENCIO"
		radio_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.66, 0.75))

	# Detección limpia de interactuables (corrige el texto pegado!)
	current_interactable = {}
	var best_d := 2.45
	for it in interactables:
		if it.get("collected", false):
			continue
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
		if _temp_hint_timer <= 0.0:
			hint_label.text = ""

func _on_interact_pressed() -> void:
	if note_open:
		_close_note()
		return
	if is_paused or is_ended or current_interactable.is_empty():
		return

	var it := current_interactable
	match it["type"]:
		"inspect":
			_show_temporary_hint(it["message"], 4.2)
		"hidden_key_archives":
			it["collected"] = true
			has_key_archives = true
			keys_collected += 1
			obj_label.text = "Llaves Maestras: %d / %d" % [keys_collected, TOTAL_KEYS]
			if audio_pickup.stream:
				audio_pickup.play()
			if keys_collected >= TOTAL_KEYS:
				_trigger_otherworld_shift()
			else:
				sub_obj_label.text = "Objetivo: Registra el Ala de Aislamiento (Este)"
				_show_temporary_hint("¡Encontraste la Llave de Archivos oculta en el fondo falso! (Guardada en el maletín)", 4.8)
		"hidden_key_isolation":
			it["collected"] = true
			has_key_isolation = true
			keys_collected += 1
			obj_label.text = "Llaves Maestras: %d / %d" % [keys_collected, TOTAL_KEYS]
			if audio_pickup.stream:
				audio_pickup.play()
			if keys_collected >= TOTAL_KEYS:
				_trigger_otherworld_shift()
			else:
				sub_obj_label.text = "Objetivo: Busca la llave oculta en Archivos (Oeste)"
				_show_temporary_hint("¡Sacaste la Llave de Aislamiento de debajo del colchón! (Guardada en el maletín)", 4.8)
		"note":
			var nid: String = it.get("id", "")
			if not it.get("read", false):
				it["read"] = true
				clues_found += 1
				clues_read[nid] = true
				collected_docs.append({"title": it.get("title", "DOCUMENTO"), "text": it["text"]})
				if nid == "note_reception" and keys_collected == 0:
					sub_obj_label.text = "Objetivo: Busca llaves ocultas (Archivos / Aislamiento)"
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
				_show_temporary_hint("Sellada con dos candados oxidados. Faltan llaves maestras.", 3.0)

func _close_note() -> void:
	note_open = false
	note_panel.visible = false
	if not is_paused and not is_ended:
		player.set_look_enabled(true)
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _toggle_inventory_pause() -> void:
	is_paused = not is_paused
	player.set_look_enabled(not is_paused)
	if is_paused:
		inventory_menu.open_on_inventory(_build_inventory_state())
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		inventory_menu.visible = false
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_victory() -> void:
	is_ended = true
	player.set_look_enabled(false)
	audio_static.volume_db = -60.0
	if audio_pickup.stream:
		audio_pickup.play()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	victory_body.text = "Los candados ceden con un chirrido seco.\nAl cruzar la Reja Norte, el cielo del Patio de Ceniza está cubierto por una niebla inmóvil.\n\nEn el bolsillo, tu radio vuelve a encenderse sola...\nPistas archivadas: %d / %d · Próximamente: Capítulo 2 — El Patio de Ceniza." % [clues_found, TOTAL_CLUES]
	victory_panel.visible = true

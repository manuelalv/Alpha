extends Node3D

const TOTAL_MASTER_KEYS := 2
const TOTAL_CLUES := 5

var player: PlayerController
var world_env: Environment
var master_keys_collected: int = 0
var owned_keys: Dictionary = {"key_407": false, "key_archives": false, "key_isolation": false}
var doors_unlocked: Dictionary = {"room407": false}
var clues_found: int = 0
var clues_read: Dictionary = {}
var collected_docs: Array[Dictionary] = []
var visited_rooms: Dictionary = {
	"corridor": true,
	"infirmary": false,
	"archives": false,
	"room407": false,
	"isolation": false
}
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
var is_inspecting: bool = false
var _inspect_came_from_inventory: bool = false
var is_ended: bool = false
var note_open: bool = false
var _temp_hint_timer: float = 0.0

var drip_timer: float = 7.0
var thud_timer: float = 22.0
var siren_timer: float = 48.0
var _time: float = 0.0

# Materials PBR PC-grade + Height Maps (POM)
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
var hud_gameplay: Control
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
var inspect_modal: InspectModal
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

	_show_temporary_hint("Pabellón Alpha — Explora las puertas interiores y registra los casilleros.", 5.5)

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
	world_env.fog_density = 0.086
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

func _spawn_door(pos: Vector3, rot_y_deg: float, label: String, locked := false, sealed := false, req_key := "", lock_msg := "", door_id := "") -> InteractiveDoor:
	var d := InteractiveDoor.new()
	d.position = pos
	d.rotation_degrees = Vector3(0, rot_y_deg, 0)
	d.door_label = label
	d.is_locked = locked
	d.permanently_sealed = sealed
	d.required_key_id = req_key
	if not lock_msg.is_empty():
		d.locked_message = lock_msg
	add_child(d)
	interactables.append({
		"type": "door",
		"node": d,
		"door_id": door_id,
		"pos": pos + Vector3(0, 1.1, 0),
		"prompt": d.get_prompt()
	})
	return d

func _spawn_locker(pos: Vector3, rot_y_deg: float, label: String, jammed := false, hidden_item := "", empty_msg := "") -> InteractiveLocker:
	var lk := InteractiveLocker.new()
	lk.position = pos
	lk.rotation_degrees = Vector3(0, rot_y_deg, 0)
	lk.locker_label = label
	lk.is_jammed = jammed
	lk.hidden_item_id = hidden_item
	if not empty_msg.is_empty():
		lk.empty_message = empty_msg
	add_child(lk)
	# Posición de interacción ligeramente frente al casillero
	var fwd := Vector3(sin(deg_to_rad(rot_y_deg)), 0, cos(deg_to_rad(rot_y_deg))) * 0.55
	interactables.append({
		"type": "locker",
		"node": lk,
		"pos": pos + fwd + Vector3(0, 1.1, 0),
		"prompt": lk.get_prompt()
	})
	return lk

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

func _build_wall_with_doorway(x_pos: float, z_start: float, z_end: float, door_z: float, mat: Material) -> void:
	"""Construye una pared a lo largo del eje Z con un hueco real de 1.25m + dintel para una puerta abrible."""
	var H := 3.2
	var door_half := 0.62
	var d_a := door_z - door_half
	var d_b := door_z + door_half
	if d_a > z_start + 0.05:
		var len1 := d_a - z_start
		_add_box(Vector3(x_pos, H * 0.5, z_start + len1 * 0.5), Vector3(0.25, H, len1), mat)
	if z_end > d_b + 0.05:
		var len2 := z_end - d_b
		_add_box(Vector3(x_pos, H * 0.5, d_b + len2 * 0.5), Vector3(0.25, H, len2), mat)
	# Dintel sobre la puerta (de 2.32m a 3.20m)
	_add_box(Vector3(x_pos, 2.76, door_z), Vector3(0.25, 0.88, door_half * 2.0), mat)

func _build_level() -> void:
	var H := 3.2
	# === 1. PASILLO CENTRAL (Z: -22.1 a +12.1, X: -2.3 a +2.3) ===
	_add_box(Vector3(0, -0.1, -5), Vector3(4.6, 0.2, 34.4), mat_floor)
	_add_box(Vector3(0, H + 0.1, -5), Vector3(4.6, 0.2, 34.4), mat_ceiling, false)
	_add_box(Vector3(0, H * 0.5, 12.1), Vector3(4.6, H, 0.25), mat_wall)
	_add_box(Vector3(0, H * 0.5, -22.1), Vector3(4.6, H, 0.25), mat_wall_rust)

	# Pared Oeste del pasillo con DOS puertas reales:
	#   - Archivos en Z = 0.0
	#   - Habitación 407 (Cuarto de Clara) en Z = -10.4
	_build_wall_with_doorway(-2.3, -22.1, -5.0, -10.4, mat_wall)
	_build_wall_with_doorway(-2.3, -5.0, 12.1, 0.0, mat_wall)

	# Pared Este del pasillo con DOS puertas reales:
	#   - Enfermería en Z = +7.1
	#   - Ala de Aislamiento (Otherworld) en Z = -10.0
	_build_wall_with_doorway(2.3, -22.1, -2.0, -10.0, mat_wall)
	_build_wall_with_doorway(2.3, -2.0, 12.1, 7.1, mat_wall)

	# === 2. SALA ESTE SUR: ENFERMERÍA (X: +2.3 a +9.2, Z: +4.0 a +10.2) ===
	_add_box(Vector3(5.75, -0.1, 7.1), Vector3(7.1, 0.2, 6.4), mat_floor)
	_add_box(Vector3(5.75, H + 0.1, 7.1), Vector3(7.1, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(9.2, H * 0.5, 7.1), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(5.75, H * 0.5, 10.2), Vector3(7.1, H, 0.25), mat_wall)
	_add_box(Vector3(5.75, H * 0.5, 4.0), Vector3(7.1, H, 0.25), mat_wall)

	# === 3. SALA OESTE CENTRO: ARCHIVOS CLÍNICOS (X: -9.3 a -2.3, Z: -3.1 a +3.1) ===
	_add_box(Vector3(-5.8, -0.1, 0), Vector3(7.2, 0.2, 6.4), mat_floor)
	_add_box(Vector3(-5.8, H + 0.1, 0), Vector3(7.2, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(-9.3, H * 0.5, 0), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, 3.1), Vector3(7.2, H, 0.25), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -3.1), Vector3(7.2, H, 0.25), mat_wall)

	# === 4. SALA OESTE NORTE: HABITACIÓN 407 — CUARTO DE CLARA (X: -9.3 a -2.3, Z: -13.5 a -7.3) ===
	_add_box(Vector3(-5.8, -0.1, -10.4), Vector3(7.2, 0.2, 6.4), mat_floor)
	_add_box(Vector3(-5.8, H + 0.1, -10.4), Vector3(7.2, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(-9.3, H * 0.5, -10.4), Vector3(0.25, H, 6.4), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -7.3), Vector3(7.2, H, 0.25), mat_wall)
	_add_box(Vector3(-5.8, H * 0.5, -13.5), Vector3(7.2, H, 0.25), mat_wall)

	# === 5. SALA ESTE NORTE: AISLAMIENTO "OTHERWORLD" (X: +2.3 a +9.8, Z: -13.1 a -6.9) ===
	_add_box(Vector3(6.05, -0.1, -10), Vector3(7.6, 0.2, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H + 0.1, -10), Vector3(7.6, 0.2, 6.4), mat_ceiling, false)
	_add_box(Vector3(9.8, H * 0.5, -10), Vector3(0.25, H, 6.4), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -6.9), Vector3(7.6, H, 0.25), mat_wall_rust)
	_add_box(Vector3(6.05, H * 0.5, -13.1), Vector3(7.6, H, 0.25), mat_wall_rust)

	# === PUERTAS INTERACTIVAS REALES (se abren al interior o traquetean si están cerradas) ===
	_spawn_door(Vector3(2.3, 0, 7.1), -90.0, "Puerta de Enfermería", false, false, "", "", "infirmary")
	_spawn_door(Vector3(-2.3, 0, 0.0), 90.0, "Puerta de Archivos", false, false, "", "", "archives")
	_spawn_door(Vector3(2.3, 0, -10.0), -90.0, "Puerta de Aislamiento", false, false, "", "", "isolation")
	_spawn_door(
		Vector3(-2.3, 0, -10.4), 90.0, "Habitación 407 (Clara)", true, false,
		"key_407", "Cerrada con llave. Requiere la Llave de la Habitación 407 (busca en Enfermería).", "room407"
	)
	# Puerta de acceso sur (sellada permanentemente -> animación de forcejeo!)
	_spawn_door(
		Vector3(0, 0, 11.95), 0.0, "Acceso Sur", true, true,
		"", "El cerrojo de acero se selló desde afuera. No puedes volver atrás.", "south_exit"
	)

	# === SONDAS DE REFLEJO + REBOTE INDIRECTO (RT SIMULADO) ===
	_add_reflection_probe(Vector3(0, 1.6, -3.0), Vector3(5.4, 3.8, 34.0), Color(0.22, 0.25, 0.23))
	_add_reflection_probe(Vector3(-5.8, 1.6, 0.0), Vector3(8.0, 3.8, 7.2), Color(0.20, 0.24, 0.22))
	_add_reflection_probe(Vector3(6.0, 1.6, -10.0), Vector3(8.2, 3.8, 7.2), Color(0.32, 0.14, 0.10))

	_add_bounce_light(Vector3(0, 0.45, 5.8), Color(0.55, 0.62, 0.50), 0.36, 6.5)
	_add_bounce_light(Vector3(6.0, 0.45, 7.1), Color(0.54, 0.64, 0.58), 0.34, 6.0)
	_add_bounce_light(Vector3(-6.0, 0.45, -10.4), Color(0.56, 0.52, 0.44), 0.36, 6.2)
	_add_bounce_light(Vector3(7.0, 0.45, -10.0), Color(0.78, 0.26, 0.14), 0.55, 7.0)

	# === RELIEVE ARQUITECTÓNICO ===
	for pz in [9.4, 3.4, -3.5, -13.6]:
		_spawn_glb("res://assets/models/wall_pillar.glb", Vector3(-2.12, 0, pz), 90.0)
		_spawn_glb("res://assets/models/wall_pillar.glb", Vector3(2.12, 0, pz), -90.0)
		_spawn_glb("res://assets/models/ceiling_beam.glb", Vector3(0, H - 0.14, pz), 0.0)

	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, 7.6), 90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(-2.14, 0, -5.8), 90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, 1.5), -90.0)
	_spawn_glb("res://assets/models/wall_pipes.glb", Vector3(2.14, 0, -15.5), -90.0)

	# === CASILLEROS INTERACTIVOS (algunos se abren, otros se atascan con animación de tirón!) ===
	# Pasillo principal: 2 casilleros oxidados que NO logran abrirse (animación de forcejeo)
	_spawn_locker(Vector3(-1.92, 0, 4.4), 90.0, "Casillero del Pasillo #1", true)
	_spawn_locker(Vector3(-1.92, 0, 3.6), 90.0, "Casillero del Pasillo #2", true)

	# ENFERMERÍA (Este Sur): 3 casilleros -> #E1 atascado, #E2 se abre y oculta la LLAVE 407, #E3 atascado!
	_spawn_locker(Vector3(8.75, 0, 5.5), -90.0, "Casillero Enfermería #01", true)
	_spawn_locker(Vector3(8.75, 0, 6.3), -90.0, "Casillero Enfermería #02", false, "key_407")
	_spawn_locker(Vector3(8.75, 0, 7.1), -90.0, "Casillero Enfermería #03", true)
	_spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(5.6, 0, 9.2), 90.0, Vector3.ONE, Vector3(1.9, 1.0, 0.85))
	var desk_inf := _spawn_glb("res://assets/models/wooden_desk.glb", Vector3(5.2, 0, 4.9), 0.0, Vector3.ONE, Vector3(1.4, 0.85, 0.85))
	if desk_inf:
		interactables.append({
			"type": "note",
			"id": "note_infirmary",
			"read": false,
			"node": desk_inf,
			"pos": Vector3(5.2, 0.9, 5.2),
			"prompt": "Leer Nota de Enfermería",
			"title": "BITÁCORA DE ENFERMERÍA — TURNO NOCTURNO",
			"text": "«La mayoría de los casilleros metálicos se soldaron por la humedad. Solo el casillero central de esta sala sigue abriendo.\n\nDejamos ahí la Llave de la Habitación 407 por si el hermano de la paciente Clara Reyes regresa a buscar sus pertenencias.»"
		})

	# ARCHIVOS (Oeste Centro): 3 casilleros -> #A1 atascado, #A2 se abre y oculta LLAVE MAESTRA DE ARCHIVOS, #A3 se abre vacío!
	_spawn_locker(Vector3(-8.8, 0, -1.6), 90.0, "Casillero Archivos #01", true)
	_spawn_locker(Vector3(-8.8, 0, -0.8), 90.0, "Casillero Archivos #02", false, "key_archives")
	_spawn_locker(Vector3(-8.8, 0, 0.0), 90.0, "Casillero Archivos #03", false, "", "Casillero #03 vacío. En el interior alguien rayó: «El central no está trabado».")

	# HABITACIÓN 407 — CUARTO DE CLARA (Oeste Norte, desbloqueado con Llave 407!)
	_spawn_glb("res://assets/models/bedroom_bed.glb", Vector3(-7.6, 0, -11.6), 90.0, Vector3.ONE, Vector3(2.0, 0.9, 1.4))
	var ns_407 := _spawn_glb("res://assets/models/nightstand.glb", Vector3(-8.4, 0, -9.2), 90.0, Vector3.ONE, Vector3(0.6, 0.7, 0.6))
	_spawn_glb("res://assets/models/wheelchair.glb", Vector3(-4.8, 0, -12.2), 35.0, Vector3.ONE, Vector3(0.7, 1.0, 0.7))
	anomaly_points.append(Vector3(-7.5, 1.0, -10.4))
	if ns_407:
		interactables.append({
			"type": "note",
			"id": "note_clara_diary",
			"read": false,
			"node": ns_407,
			"pos": Vector3(-7.8, 0.9, -9.2),
			"prompt": "Leer Diario de Clara (Cuarto 407)",
			"title": "DIARIO DE CLARA REYES — 19 DE OCTUBRE",
			"text": "«Mateo firmó mi traslado a Aislamiento pensando que así estaría a salvo... pero la niebla entró por las ventanas a las 03:17.\n\nAntes de que nos llevaran, escondí la segunda Llave Maestra debajo del colchón rasgado de la camilla en el Ala Este (Aislamiento). Si alguna vez entras a mi cuarto, Mateo, prométeme que abrirás la Reja Norte.»"
		})

	# === RECEPCIÓN + SILLA DE RUEDAS + ARCHIVOS + AISLAMIENTO ===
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
			"text": "Paciente: CLARA REYES — Habitación 407 (Ala Oeste Norte).\nResponsable que autoriza el ingreso: [iniciales 'M. R.'].\n\nNota al margen:\n«Todas las habitaciones tienen puertas pesadas. Revisa la Enfermería (Este Sur), los Archivos (Oeste) y abre el Cuarto 407 para encontrar las dos Llaves Maestras hacia la Reja Norte.»"
		})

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
			"text": "Pulsera hospitalaria rota atada al descansabrazos:\n\n«Prometiste volver al amanecer, Mateo. La niebla no se levantó nunca.»"
		})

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
			"text": "«Desde la noche del 19 de octubre, varias puertas y casilleros se han trabado solos por el óxido. Oculté la primera Llave Maestra dentro del Casillero #02 al fondo de Archivos.»"
		})

	# AISLAMIENTO (Este Norte — Otherworld): camilla ocultando Llave Maestra II + radio de Clara + casillero trabado
	_spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(-1.62, 0, -14.8), 6.0, Vector3.ONE, Vector3(0.85, 1.0, 1.9))
	_spawn_locker(Vector3(9.35, 0, -12.0), -90.0, "Casillero Aislamiento", true)
	var gurney_east := _spawn_glb("res://assets/models/hospital_gurney.glb", Vector3(5.6, 0, -7.8), 88.0, Vector3.ONE, Vector3(1.9, 1.0, 0.85))
	if gurney_east:
		interactables.append({
			"type": "hidden_key_isolation",
			"node": gurney_east,
			"pos": Vector3(5.6, 0.9, -8.1),
			"prompt": "Revisar colchón rasgado de la camilla",
			"collected": false
		})

	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(7.6, 0, -10.8), 0.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(8.5, 0, -8.3), 25.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))
	_spawn_glb("res://assets/models/old_barrel.glb", Vector3(-4.2, 0, -2.3), 10.0, Vector3.ONE, Vector3(0.65, 0.95, 0.65))

	anomaly_points.append(Vector3(7.6, 1.1, -10.8))
	var radio_node := _spawn_glb("res://assets/models/pocket_radio.glb", Vector3(7.6, 0.93, -10.8), -120.0, Vector3(1.1, 1.1, 1.1))
	if radio_node:
		interactables.append({
			"type": "note",
			"id": "note_radio",
			"read": false,
			"node": radio_node,
			"pos": Vector3(7.6, 1.1, -10.8),
			"prompt": "[Radio 88.7] Escuchar transmisión de Clara",
			"title": "TRANSMISIÓN INTERCEPTADA — FRECUENCIA 88.7",
			"text": "«...Mateo... revisa mi cuarto primero si necesitas respuestas... y busca bajo el colchón rasgado de la camilla en esta sala. Cuando tengas ambas llaves maestras, cruza la Reja Norte...»"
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

	# Lámparas fluorescentes en pasillo y habitaciones interiores
	for z in [6.0, -2.0, -11.0, -17.5]:
		_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(0, H - 0.14, z), 90.0)
	_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(5.8, H - 0.14, 7.1), 0.0)
	_spawn_glb("res://assets/models/fluorescent_fixture.glb", Vector3(-5.8, H - 0.14, -10.4), 0.0)

	_add_flicker_light(Vector3(0, H - 0.48, 6.0), Color(0.84, 0.92, 0.76), 1.45, 9.2, 0.22)
	_add_flicker_light(Vector3(0, H - 0.48, -2.0), Color(0.78, 0.88, 0.72), 1.12, 9.0, 0.65)
	_add_flicker_light(Vector3(0, H - 0.48, -17.5), Color(0.95, 0.54, 0.28), 1.90, 9.5, 0.35)
	_add_flicker_light(Vector3(5.8, H - 0.48, 7.1), Color(0.80, 0.90, 0.84), 1.35, 8.8, 0.30)
	_add_flicker_light(Vector3(-6.2, H - 0.48, 0.0), Color(0.76, 0.84, 0.78), 1.25, 8.8, 0.38)
	_add_flicker_light(Vector3(-5.8, H - 0.48, -10.4), Color(0.88, 0.78, 0.64), 1.25, 8.5, 0.45)
	_add_flicker_light(Vector3(7.4, H - 0.48, -10.0), Color(0.96, 0.34, 0.16), 2.25, 10.0, 0.52)

	_polish_environment()

	# Capas de niebla + ceniza
	_add_fog_card(Vector3(0.0, 1.1, 1.5), Vector2(4.2, 2.2), 0.14)
	_add_fog_card(Vector3(-0.3, 1.0, -7.2), Vector2(4.5, 2.4), 0.16)
	_add_fog_card(Vector3(0.2, 1.1, -15.5), Vector2(4.6, 2.5), 0.18)
	_add_fog_card(Vector3(6.2, 1.0, -10.0), Vector2(4.2, 2.2), 0.15)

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
	# Capa 10: HUD de gameplay (se oculta por completo al abrir Inventario o Inspección!)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_mat = ShaderMaterial.new()
	overlay_mat.shader = load("res://shaders/horror_overlay.gdshader")
	overlay.material = overlay_mat
	cl.add_child(overlay)

	hud_gameplay = Control.new()
	hud_gameplay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_gameplay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hud_gameplay)

	var dot := ColorRect.new()
	dot.color = Color(0.92, 0.88, 0.78, 0.45)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_gameplay.add_child(dot)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(24, 16)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_gameplay.add_child(top_left)

	obj_label = Label.new()
	obj_label.text = "Llaves Maestras: 0 / %d" % TOTAL_MASTER_KEYS
	obj_label.add_theme_font_size_override("font_size", 18)
	obj_label.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78, 0.92))
	top_left.add_child(obj_label)

	sub_obj_label = Label.new()
	sub_obj_label.text = "Objetivo: Explora Enfermería y Archivos"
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
	hud_gameplay.add_child(fps_label)

	var pause_btn := Button.new()
	pause_btn.text = "❚❚"
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -78
	pause_btn.offset_top = 16
	pause_btn.offset_right = -24
	pause_btn.offset_bottom = 60
	_style_touch_btn(pause_btn)
	pause_btn.pressed.connect(_toggle_inventory_pause)
	hud_gameplay.add_child(pause_btn)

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
	hud_gameplay.add_child(hint_label)

	joystick = AlphaJoystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 104
	joystick.offset_top = -204
	joystick.offset_right = 264
	joystick.offset_bottom = -44
	hud_gameplay.add_child(joystick)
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
	hud_gameplay.add_child(interact_btn)

	flashlight_btn = Button.new()
	flashlight_btn.text = "LUZ: ON"
	flashlight_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	flashlight_btn.offset_left = -138
	flashlight_btn.offset_top = -102
	flashlight_btn.offset_right = -30
	flashlight_btn.offset_bottom = -46
	_style_touch_btn(flashlight_btn)
	flashlight_btn.pressed.connect(func(): player.toggle_flashlight())
	hud_gameplay.add_child(flashlight_btn)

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
	hud_gameplay.add_child(sprint_btn)

	# Panel de documentos
	note_panel = PanelContainer.new()
	note_panel.visible = false
	note_panel.set_anchors_preset(Control.PRESET_CENTER)
	note_panel.offset_left = -310
	note_panel.offset_top = -160
	note_panel.offset_right = 310
	note_panel.offset_bottom = 160
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.055, 0.06, 0.058, 0.96)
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

	# === CAPA 20: INVENTARIO PANTALLA COMPLETA (100% EDGE-TO-EDGE) ===
	var cl_inv := CanvasLayer.new()
	cl_inv.layer = 20
	add_child(cl_inv)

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
	inventory_menu.inspect_item_requested.connect(_on_inspect_from_inventory)
	cl_inv.add_child(inventory_menu)

	# === CAPA 30: VISOR 3D DE INSPECCIÓN ESTILO RESIDENT EVIL ===
	var cl_insp := CanvasLayer.new()
	cl_insp.layer = 30
	add_child(cl_insp)

	inspect_modal = InspectModal.new()
	inspect_modal.visible = false
	inspect_modal.closed.connect(_on_inspect_closed)
	cl_insp.add_child(inspect_modal)

	# Panel de Victoria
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
	cl_inv.add_child(victory_panel)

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
		"owned_keys": owned_keys,
		"doors_unlocked": doors_unlocked,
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
			if is_inspecting:
				inspect_modal.visible = false
				_on_inspect_closed()
			elif note_open:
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
	tw.parallel().tween_property(world_env, "fog_density", 0.110, 3.0)
	sub_obj_label.text = "Objetivo: Cruza la Reja Norte hacia el patio"
	_show_temporary_hint("La sirena vuelve a sonar... lleva ambas llaves maestras a la Reja Norte.", 5.0)

func _update_visited_rooms() -> void:
	var px := player.global_position.x
	var pz := player.global_position.z
	if px > 2.4 and pz > 4.0 and pz < 10.2:
		visited_rooms["infirmary"] = true
	elif px < -2.4 and pz > -3.2 and pz < 3.2:
		visited_rooms["archives"] = true
	elif px < -2.4 and pz < -7.2 and pz > -13.6:
		visited_rooms["room407"] = true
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

	if is_paused or is_inspecting or is_ended:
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

	# Detección de interactuable más cercano
	current_interactable = {}
	var best_d := 2.35
	for it in interactables:
		if it.get("collected", false):
			continue
		var d := player.global_position.distance_to(it["pos"])
		if d < best_d:
			best_d = d
			current_interactable = it

	if not current_interactable.is_empty():
		var prompt: String = current_interactable.get("prompt", "")
		if current_interactable["type"] == "door":
			prompt = (current_interactable["node"] as InteractiveDoor).get_prompt()
		elif current_interactable["type"] == "locker":
			prompt = (current_interactable["node"] as InteractiveLocker).get_prompt()
		elif current_interactable["type"] == "gate":
			prompt = "Abrir Reja Norte (%d/%d llaves)" % [master_keys_collected, TOTAL_MASTER_KEYS]
		hint_label.text = prompt
		interact_btn.visible = true
	else:
		interact_btn.visible = false
		if _temp_hint_timer <= 0.0:
			hint_label.text = ""

func _open_3d_inspect(title: String, desc: String, model_path: String, model_scale: float, secret: String, from_inventory: bool) -> void:
	is_inspecting = true
	_inspect_came_from_inventory = from_inventory
	hud_gameplay.visible = false
	inventory_menu.visible = false
	player.set_look_enabled(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	inspect_modal.open_item(title, desc, model_path, model_scale, secret)

func _on_inspect_from_inventory(item: Dictionary) -> void:
	_open_3d_inspect(
		item.get("name", "Objeto"),
		item.get("desc", ""),
		item.get("model", "res://assets/models/key_item.glb"),
		float(item.get("scale", 1.1)),
		item.get("secret", ""),
		true
	)

func _on_inspect_closed() -> void:
	is_inspecting = false
	if _inspect_came_from_inventory:
		inventory_menu.visible = true
		inventory_menu.refresh_inventory(_build_inventory_state())
	else:
		hud_gameplay.visible = true
		player.set_look_enabled(true)
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _grant_key_with_inspect(key_id: String) -> void:
	if owned_keys.get(key_id, false):
		return
	owned_keys[key_id] = true
	if audio_pickup.stream:
		audio_pickup.play()

	match key_id:
		"key_407":
			sub_obj_label.text = "Objetivo: Abre la Habitación 407 (Ala Oeste Norte)"
			_open_3d_inspect(
				"Llave Habitación 407",
				"Una llave hospitalaria fría con una etiqueta metálica. Gírala para examinarla.",
				"res://assets/models/key_item.glb", 1.25,
				"Grabado en la etiqueta: 'CUARTO 407 — CLARA REYES (ALA OESTE NORTE)'.",
				false
			)
		"key_archives":
			master_keys_collected += 1
			obj_label.text = "Llaves Maestras: %d / %d" % [master_keys_collected, TOTAL_MASTER_KEYS]
			if master_keys_collected >= TOTAL_MASTER_KEYS:
				_trigger_otherworld_shift()
			_open_3d_inspect(
				"Llave Maestra — Archivos",
				"Primera llave maestra de latón viejo. Oculta en el Casillero #02.",
				"res://assets/models/key_item.glb", 1.25,
				"Muesca en el reverso: 'REJA NORTE — CANDADO I'.",
				false
			)
		"key_isolation":
			master_keys_collected += 1
			obj_label.text = "Llaves Maestras: %d / %d" % [master_keys_collected, TOTAL_MASTER_KEYS]
			if master_keys_collected >= TOTAL_MASTER_KEYS:
				_trigger_otherworld_shift()
			_open_3d_inspect(
				"Llave Maestra — Aislamiento",
				"Segunda llave maestra cubierta de óxido oscuro, escondida bajo el colchón de la camilla.",
				"res://assets/models/key_item.glb", 1.25,
				"Grabado oxidado: 'REJA NORTE — CANDADO II'.",
				false
			)

func _on_interact_pressed() -> void:
	if note_open:
		_close_note()
		return
	if is_paused or is_inspecting or is_ended or current_interactable.is_empty():
		return

	var it := current_interactable
	match it["type"]:
		"door":
			var d: InteractiveDoor = it["node"]
			var msg := d.interact(owned_keys)
			if not d.is_locked and it.get("door_id", "") == "room407":
				doors_unlocked["room407"] = true
			if not msg.is_empty():
				_show_temporary_hint(msg, 4.0)
		"locker":
			var lk: InteractiveLocker = it["node"]
			var res := lk.interact()
			if res["action"] == "take_item":
				_grant_key_with_inspect(res["item_id"])
			elif not res["message"].is_empty():
				_show_temporary_hint(res["message"], 3.8)
		"hidden_key_isolation":
			if not clues_read.get("note_clara_diary", false) and not clues_read.get("note_radio", false):
				_show_temporary_hint("Un colchón viejo y manchado... quizá alguna pista indique si esconde algo.", 3.8)
				return
			it["collected"] = true
			_grant_key_with_inspect("key_isolation")
		"note":
			var nid: String = it.get("id", "")
			if not it.get("read", false):
				it["read"] = true
				clues_found += 1
				clues_read[nid] = true
				collected_docs.append({"title": it.get("title", "DOCUMENTO"), "text": it["text"]})
			note_open = true
			note_title.text = it.get("title", "DOCUMENTO")
			note_text.text = it["text"]
			note_panel.visible = true
			player.set_look_enabled(false)
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		"gate":
			if master_keys_collected >= TOTAL_MASTER_KEYS:
				_on_victory()
			else:
				_show_temporary_hint("Sellada con dos candados oxidados. Faltan llaves maestras.", 3.2)

func _close_note() -> void:
	note_open = false
	note_panel.visible = false
	if not is_paused and not is_inspecting and not is_ended:
		player.set_look_enabled(true)
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _toggle_inventory_pause() -> void:
	is_paused = not is_paused
	player.set_look_enabled(not is_paused)
	hud_gameplay.visible = not is_paused
	if is_paused:
		inventory_menu.open_on_inventory(_build_inventory_state())
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		inventory_menu.visible = false
		if OS.get_name() != "Android":
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_victory() -> void:
	is_ended = true
	hud_gameplay.visible = false
	player.set_look_enabled(false)
	audio_static.volume_db = -60.0
	if audio_pickup.stream:
		audio_pickup.play()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	victory_body.text = "Los candados ceden con un chirrido seco.\nAl cruzar la Reja Norte, el cielo del Patio de Ceniza está cubierto por una niebla inmóvil.\n\nEn el bolsillo, tu radio vuelve a encenderse sola...\nDocumentos archivados: %d / %d · Próximamente: Capítulo 2 — El Patio de Ceniza." % [clues_found, TOTAL_CLUES]
	victory_panel.visible = true

# ============================================================================
# v0.6.0 — PULIDO DE ENTORNO (molduras, zócalos, mugre, charcos, carteles)
# ============================================================================
var _mat_trim: StandardMaterial3D
var _mat_dado: StandardMaterial3D
var _mat_cap: StandardMaterial3D

func _decal_mat(tex_path: String, rough := 0.9, spec := 0.3, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = rough
	m.metallic_specular = spec
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	m.render_priority = 2
	return m

func _add_decal(tex_path: String, pos: Vector3, rot_deg: Vector3, sz: Vector2, rough := 0.9, spec := 0.3, tint := Color.WHITE) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	mi.material_override = _decal_mat(tex_path, rough, spec, tint)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _trim_run(is_x_wall: bool, face: float, a: float, b: float, dir: float, gaps: Array, with_dado := true) -> void:
	# is_x_wall=true: la pared es plano X=face y recorre Z de a..b. dir=+1 mira hacia +X/+Z.
	var segs: Array = [[a, b]]
	for g in gaps:
		var ns: Array = []
		for s in segs:
			if g + 0.78 <= s[0] or g - 0.78 >= s[1]:
				ns.append(s)
				continue
			if g - 0.78 > s[0]:
				ns.append([s[0], g - 0.78])
			if g + 0.78 < s[1]:
				ns.append([g + 0.78, s[1]])
		segs = ns
	var H := 3.2
	for s in segs:
		var len: float = s[1] - s[0]
		var mid: float = (s[0] + s[1]) * 0.5
		var layers := [
			[0.05, 0.16, 0.08, _mat_trim],      # zócalo
			[0.035, 0.98, 0.65, _mat_dado] if with_dado else null,
			[0.07, 0.055, 1.17, _mat_cap] if with_dado else null,
			[0.07, 0.12, H - 0.06, _mat_trim],   # moldura de techo
		]
		for L in layers:
			if L == null:
				continue
			var th: float = L[0]
			var off: float = face + dir * th * 0.5
			var sz := Vector3(th, L[1], len) if is_x_wall else Vector3(len, L[1], th)
			var p := Vector3(off, L[2], mid) if is_x_wall else Vector3(mid, L[2], off)
			if L[1] > 0.9:
				p.y = 0.16 + L[1] * 0.5
			_add_box(p, sz, L[3], false)

func _polish_environment() -> void:
	_mat_trim = StandardMaterial3D.new()
	_mat_trim.albedo_color = Color(0.10, 0.105, 0.095)
	_mat_trim.roughness = 0.78
	_mat_trim.metallic = 0.12
	_mat_dado = _make_pbr_mat(
		"res://assets/textures/wall_hospital_albedo.png",
		"res://assets/textures/wall_hospital_normal.png",
		"res://assets/textures/wall_hospital_roughness.png",
		"res://assets/textures/wall_hospital_ao.png",
		Color(0.46, 0.60, 0.50), 0.05, Vector3(0.9, 0.9, 0.9))
	_mat_cap = StandardMaterial3D.new()
	_mat_cap.albedo_color = Color(0.34, 0.33, 0.29)
	_mat_cap.roughness = 0.6
	_mat_cap.metallic = 0.25

	# --- Pasillo principal ---
	_trim_run(true, -2.175, -22.0, 12.0, 1.0, [0.0, -10.4])
	_trim_run(true, 2.175, -22.0, 12.0, -1.0, [7.1, -10.0])
	_trim_run(false, 12.0, -2.17, 2.17, -1.0, [], false)
	# --- Lado interior de las paredes del pasillo (dentro de cada sala) ---
	_trim_run(true, -2.425, -3.0, 3.0, -1.0, [0.0])
	_trim_run(true, -2.425, -13.4, -7.4, -1.0, [-10.4])
	_trim_run(true, 2.425, 4.1, 10.1, 1.0, [7.1])
	_trim_run(true, 2.425, -13.0, -7.0, 1.0, [-10.0], false)
	# --- Enfermería ---
	_trim_run(true, 9.075, 4.1, 10.1, -1.0, [])
	_trim_run(false, 4.125, 2.45, 9.1, 1.0, [])
	_trim_run(false, 10.075, 2.45, 9.1, -1.0, [])
	# --- Archivos ---
	_trim_run(true, -9.175, -3.0, 3.0, 1.0, [])
	_trim_run(false, -2.975, -9.2, -2.45, 1.0, [])
	_trim_run(false, 2.975, -9.2, -2.45, -1.0, [])
	# --- Habitación 407 ---
	_trim_run(true, -9.175, -13.4, -7.4, 1.0, [])
	_trim_run(false, -7.425, -9.2, -2.45, -1.0, [])
	_trim_run(false, -13.375, -9.2, -2.45, 1.0, [])
	# --- Aislamiento (sin azulejo, solo zócalo oxidado) ---
	_trim_run(true, 9.675, -13.0, -7.0, -1.0, [], false)
	_trim_run(false, -7.025, 2.45, 9.7, -1.0, [], false)
	_trim_run(false, -12.975, 2.45, 9.7, 1.0, [], false)

	# --- Charcos reflectantes (reflejan sondas y linterna) ---
	var puddles := [
		[Vector3(0.6, 0.006, -4.0), 1.5], [Vector3(-0.8, 0.006, 3.0), 1.2], [Vector3(0.9, 0.006, -14.0), 1.7],
		[Vector3(-0.4, 0.006, -19.5), 1.4], [Vector3(6.0, 0.006, 8.2), 1.6], [Vector3(-5.0, 0.006, 1.4), 1.2],
		[Vector3(6.5, 0.006, -10.5), 2.0], [Vector3(-6.0, 0.006, -9.0), 1.3], [Vector3(-0.3, 0.006, 9.0), 1.0],
	]
	for pd in puddles:
		var sz: float = pd[1]
		_add_decal("res://assets/textures/decal_puddle.png", pd[0], Vector3(-90, randf_range(0, 360), 0), Vector2(sz, sz * 0.8), 0.04, 1.0)
	# --- Manchas de humedad en el techo y suelo ---
	for sp in [Vector3(-0.5, 3.19, 5.0), Vector3(0.7, 3.19, -6.0), Vector3(0.0, 3.19, -16.0), Vector3(6.0, 3.19, 7.5), Vector3(-5.5, 3.19, -9.5), Vector3(-6.0, 3.19, 1.0)]:
		_add_decal("res://assets/textures/decal_stain.png", sp, Vector3(90, randf_range(0, 360), 0), Vector2(2.4, 2.0))
	for sp in [Vector3(-0.9, 0.007, 6.0), Vector3(1.0, 0.007, -1.0), Vector3(-0.5, 0.007, -8.0), Vector3(5.0, 0.007, 6.0), Vector3(-7.0, 0.007, -1.5)]:
		_add_decal("res://assets/textures/decal_stain.png", sp, Vector3(-90, randf_range(0, 360), 0), Vector2(1.7, 1.5))
	# --- Vetas de mugre en las paredes ---
	for z in [8.5, 1.8, -5.0, -12.0, -18.0]:
		_add_decal("res://assets/textures/decal_streaks.png", Vector3(-2.165, 1.9, z), Vector3(0, 90, 0), Vector2(1.8, 2.5))
		_add_decal("res://assets/textures/decal_streaks.png", Vector3(2.165, 1.9, z - 1.3), Vector3(0, -90, 0), Vector2(1.6, 2.4))
	# --- Sangre seca ---
	_add_decal("res://assets/textures/decal_blood.png", Vector3(0.3, 0.008, -17.2), Vector3(-90, 20, 0), Vector2(1.6, 2.2), 0.35, 0.6)
	_add_decal("res://assets/textures/decal_blood.png", Vector3(-6.2, 0.008, -10.8), Vector3(-90, 75, 0), Vector2(1.3, 1.6), 0.35, 0.6)
	_add_decal("res://assets/textures/decal_blood.png", Vector3(9.665, 1.0, -9.6), Vector3(0, -90, 0), Vector2(1.5, 1.8), 0.4, 0.5)
	# --- Papeles esparcidos ---
	var paper_spots := [Vector3(0.4, 0.009, 7.6), Vector3(-0.7, 0.009, 6.8), Vector3(0.1, 0.009, 2.2), Vector3(-5.2, 0.009, 0.6), Vector3(-4.6, 0.009, -0.4), Vector3(5.5, 0.009, 6.4), Vector3(-7.0, 0.009, -11.6)]
	for ps in paper_spots:
		_add_decal("res://assets/textures/decal_paper.png", ps, Vector3(-90, randf_range(0, 360), 0), Vector2(0.24, 0.31), 0.85, 0.2)

	# --- Carteles de sala (emisivos suaves) ---
	var plates := [
		["ENFERMERÍA", Vector3(2.15, 2.62, 7.1), -90.0],
		["ARCHIVOS", Vector3(-2.15, 2.62, 0.0), 90.0],
		["HAB. 407", Vector3(-2.15, 2.62, -10.4), 90.0],
		["AISLAMIENTO", Vector3(2.15, 2.62, -10.0), -90.0],
		["PABELLÓN ALPHA  →", Vector3(0.0, 2.7, -21.9), 0.0],
	]
	for pl in plates:
		var lb := Label3D.new()
		lb.text = pl[0]
		lb.font_size = 56
		lb.pixel_size = 0.0042
		lb.modulate = Color(0.86, 0.80, 0.62)
		lb.outline_modulate = Color(0.04, 0.04, 0.03)
		lb.outline_size = 10
		lb.shaded = false
		lb.double_sided = false
		lb.position = pl[1]
		lb.rotation_degrees = Vector3(0, pl[2], 0)
		add_child(lb)
	# --- Cables colgantes en el techo del pasillo ---
	for cz in [8.0, -1.0, -12.0]:
		var cab := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.012
		cm.height = 4.0
		cab.mesh = cm
		cab.material_override = _mat_trim
		cab.position = Vector3(-1.5, 3.0, cz)
		cab.rotation_degrees = Vector3(90, 0, 8)
		cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cab)

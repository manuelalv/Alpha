extends Node3D

var _cam: Camera3D
var _env: Environment
var _overlay_mat: ShaderMaterial
var _top_bar: ColorRect
var _bot_bar: ColorRect
var _eyelid_top: ColorRect
var _eyelid_bot: ColorRect
var _fade_rect: ColorRect
var _sub_label: Label
var _loc_label: Label
var _audio_silence: AudioStreamPlayer
var _audio_thud: AudioStreamPlayer
var _audio_static: AudioStreamPlayer
var _audio_siren: AudioStreamPlayer
var _time: float = 0.0
var _stage: int = 0
var _skipping: bool = false
var _fog_cards: Array[MeshInstance3D] = []

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_setup_environment()
	_build_bedroom()
	_setup_audio()
	_build_ui()
	_run_cinematic()

func _make_mat(albedo_p: String, normal_p: String, rough_p: String, tint: Color, roughness: float, tri_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if not albedo_p.is_empty():
		m.albedo_texture = load(albedo_p)
	if not normal_p.is_empty():
		m.normal_enabled = true
		m.normal_texture = load(normal_p)
		m.normal_scale = 1.0
	if not rough_p.is_empty():
		m.roughness_texture = load(rough_p)
		m.roughness = 1.0
	else:
		m.roughness = roughness
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = tri_scale
	return m

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.16, 0.175, 0.17)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.28, 0.31, 0.30)
	_env.ambient_light_energy = 0.38

	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_env.fog_light_color = Color(0.32, 0.35, 0.34)
	_env.fog_density = 0.095
	GraphicsSettings.apply_to_environment(_env)
	we.environment = _env
	add_child(we)

func _add_box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func _spawn_glb(path: String, pos: Vector3, rot_y := 0.0, scl := Vector3.ONE) -> Node3D:
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation_degrees = Vector3(0, rot_y, 0)
	inst.scale = scl
	add_child(inst)
	return inst

func _build_bedroom() -> void:
	var mat_wall := _make_mat(
		"res://assets/textures/bedroom_wall_albedo.png",
		"res://assets/textures/bedroom_wall_normal.png", "",
		Color(0.88, 0.87, 0.84), 0.92, Vector3(0.45, 0.45, 0.45)
	)
	var mat_floor := _make_mat(
		"res://assets/textures/bedroom_wood_albedo.png",
		"res://assets/textures/bedroom_wood_normal.png",
		"res://assets/textures/bedroom_wood_roughness.png",
		Color(0.86, 0.82, 0.78), 0.72, Vector3(0.55, 0.55, 0.55)
	)
	var mat_ceil := _make_mat(
		"res://assets/textures/ceiling_concrete_albedo.png",
		"res://assets/textures/ceiling_concrete_normal.png", "",
		Color(0.75, 0.76, 0.74), 0.95, Vector3(0.4, 0.4, 0.4)
	)

	# Habitación de Mateo (5.2m x 5.2m x 2.9m)
	var H := 2.9
	_add_box(Vector3(0, -0.05, 0), Vector3(5.4, 0.1, 5.4), mat_floor)
	_add_box(Vector3(0, H + 0.05, 0), Vector3(5.4, 0.1, 5.4), mat_ceil)
	_add_box(Vector3(0, H * 0.5, -2.65), Vector3(5.4, H, 0.15), mat_wall) # Norte (ventana)
	_add_box(Vector3(0, H * 0.5, 2.65), Vector3(5.4, H, 0.15), mat_wall)  # Sur (cabecera cama)
	_add_box(Vector3(-2.65, H * 0.5, 0), Vector3(0.15, H, 5.4), mat_wall) # Oeste (puerta)
	_add_box(Vector3(2.65, H * 0.5, 0), Vector3(0.15, H, 5.4), mat_wall)  # Este

	# Muebles de Blender 4.0
	_spawn_glb("res://assets/models/bedroom_bed.glb", Vector3(0.4, 0, 1.45), 180.0)
	_spawn_glb("res://assets/models/nightstand.glb", Vector3(1.55, 0, 1.95), 180.0)
	_spawn_glb("res://assets/models/pocket_radio.glb", Vector3(1.72, 0.63, 2.02), -145.0, Vector3(0.68, 0.68, 0.68))
	_spawn_glb("res://assets/models/bedroom_window.glb", Vector3(0.1, 1.55, -2.52), 0.0, Vector3(1.15, 1.05, 1.0))
	_spawn_glb("res://assets/models/hospital_door.glb", Vector3(-2.52, 0, -0.4), 90.0)
	_spawn_glb("res://assets/models/wooden_desk.glb", Vector3(1.85, 0, -1.3), -90.0, Vector3(0.95, 0.95, 0.95))

	# Luz fría difusa entrando por la ventana cubierta de niebla
	var win_light := SpotLight3D.new()
	win_light.position = Vector3(0.1, 1.95, -2.25)
	win_light.rotation_degrees = Vector3(-18, 180, 0)
	win_light.light_color = Color(0.76, 0.83, 0.80)
	win_light.light_energy = 4.2
	win_light.spot_range = 9.0
	win_light.spot_angle = 58.0
	win_light.spot_attenuation = 1.4
	win_light.shadow_enabled = GraphicsSettings.shadow_quality > 0
	add_child(win_light)

	# Brillo rojo sutil del reloj digital detenido (03:17)
	var clock_light := OmniLight3D.new()
	clock_light.position = Vector3(1.45, 0.82, 1.75)
	clock_light.light_color = Color(0.95, 0.22, 0.16)
	clock_light.light_energy = 0.55
	clock_light.omni_range = 2.2
	add_child(clock_light)

	# Resplandor enfermizo verdoso-hospital filtrándose por la puerta oeste
	var door_light := OmniLight3D.new()
	door_light.position = Vector3(-2.25, 1.4, -0.4)
	door_light.light_color = Color(0.62, 0.78, 0.60)
	door_light.light_energy = 1.35
	door_light.omni_range = 4.5
	add_child(door_light)

	# Capas suaves de niebla entrando por la ventana
	var fog_tex: Texture2D = load("res://assets/textures/fog_wisp.png")
	for i in range(4):
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.6 + i * 0.4, 1.7)
		mi.mesh = qm
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = fog_tex
		fm.albedo_color = Color(0.76, 0.80, 0.78, 0.16)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = fm
		mi.position = Vector3(-0.6 + i * 0.5, 0.85 + (i % 2) * 0.35, -1.8 + i * 0.6)
		add_child(mi)
		_fog_cards.append(mi)

	# Ceniza flotante lenta en la habitación silenciosa
	var ash := CPUParticles3D.new()
	ash.position = Vector3(0, 1.5, -0.5)
	ash.amount = GraphicsSettings.get_particle_amount(55)
	ash.lifetime = 7.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(2.4, 1.2, 2.4)
	ash.direction = Vector3(0.15, -0.6, 0.1)
	ash.spread = 35.0
	ash.gravity = Vector3(0, -0.02, 0)
	ash.initial_velocity_min = 0.04
	ash.initial_velocity_max = 0.12
	ash.scale_amount_min = 0.014
	ash.scale_amount_max = 0.030
	var pm := BoxMesh.new()
	pm.size = Vector3.ONE
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.86, 0.85, 0.80, 0.55)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = pmat
	ash.mesh = pm
	add_child(ash)

	# Cámara cinematográfica (arranca acostado sobre la almohada)
	_cam = Camera3D.new()
	_cam.fov = 56.0
	_cam.position = Vector3(0.45, 0.84, 1.98)
	_cam.rotation_degrees = Vector3(6.0, 12.0, -14.0)
	add_child(_cam)

func _setup_audio() -> void:
	_audio_silence = AudioStreamPlayer.new()
	var s_sil: AudioStream = load("res://assets/audio/room_silence.wav")
	if s_sil is AudioStreamWAV:
		s_sil.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_audio_silence.stream = s_sil
	_audio_silence.volume_db = -14.0
	add_child(_audio_silence)
	_audio_silence.play()

	_audio_thud = AudioStreamPlayer.new()
	_audio_thud.stream = load("res://assets/audio/distant_thud.wav")
	_audio_thud.volume_db = -10.0
	add_child(_audio_thud)

	_audio_static = AudioStreamPlayer.new()
	_audio_static.stream = load("res://assets/audio/radio_static.wav")
	_audio_static.volume_db = -24.0
	add_child(_audio_static)

	_audio_siren = AudioStreamPlayer.new()
	_audio_siren.stream = load("res://assets/audio/siren_distant.wav")
	_audio_siren.volume_db = -18.0
	add_child(_audio_siren)

func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_mat = ShaderMaterial.new()
	_overlay_mat.shader = load("res://shaders/horror_overlay.gdshader")
	GraphicsSettings.apply_to_overlay(_overlay_mat)
	overlay.material = _overlay_mat
	cl.add_child(overlay)

	# Barras letterbox de cine
	_top_bar = ColorRect.new()
	_top_bar.color = Color(0, 0, 0, 1)
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = 52
	cl.add_child(_top_bar)

	_bot_bar = ColorRect.new()
	_bot_bar.color = Color(0, 0, 0, 1)
	_bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bot_bar.offset_top = -68
	cl.add_child(_bot_bar)

	# Párpados abriéndose al despertar
	_eyelid_top = ColorRect.new()
	_eyelid_top.color = Color(0, 0, 0, 1)
	_eyelid_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyelid_top.anchor_bottom = 0.52
	_eyelid_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_eyelid_top)

	_eyelid_bot = ColorRect.new()
	_eyelid_bot.color = Color(0, 0, 0, 1)
	_eyelid_bot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eyelid_bot.anchor_top = 0.48
	_eyelid_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_eyelid_bot)

	# Etiqueta de fecha/lugar
	_loc_label = Label.new()
	_loc_label.text = "APARTAMENTO 3B — 03:17"
	_loc_label.position = Vector2(28, 15)
	_loc_label.add_theme_font_size_override("font_size", 14)
	_loc_label.add_theme_color_override("font_color", Color(0.80, 0.76, 0.68, 0.85))
	cl.add_child(_loc_label)

	# Subtítulos cinematográficos
	_sub_label = Label.new()
	_sub_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub_label.offset_left = 70
	_sub_label.offset_right = -70
	_sub_label.offset_top = -58
	_sub_label.offset_bottom = -10
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.add_theme_font_size_override("font_size", 18)
	_sub_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82, 0.96))
	cl.add_child(_sub_label)

	# Botón Omitir discreto arriba a la derecha
	var skip_btn := Button.new()
	skip_btn.text = "OMITIR ▸"
	skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_btn.offset_left = -124
	skip_btn.offset_top = 10
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = 42
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.08, 0.65)
	sb.border_color = Color(0.75, 0.70, 0.60, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	skip_btn.add_theme_stylebox_override("normal", sb)
	skip_btn.add_theme_color_override("font_color", Color(0.86, 0.82, 0.75))
	skip_btn.add_theme_font_size_override("font_size", 13)
	skip_btn.pressed.connect(_finish_cinematic)
	cl.add_child(skip_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_fade_rect)

func _set_sub(text: String) -> void:
	_sub_label.modulate.a = 0.0
	_sub_label.text = text
	var tw := create_tween()
	tw.tween_property(_sub_label, "modulate:a", 1.0, 0.55)

func _run_cinematic() -> void:
	# 1. Despertar en la cama: los párpados se entreabren despacio ante la niebla en la ventana
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_eyelid_top, "anchor_bottom", 0.25, 1.3)
	tw.parallel().tween_property(_eyelid_bot, "anchor_top", 0.75, 1.3)
	tw.tween_property(_eyelid_top, "anchor_bottom", 0.42, 0.45)
	tw.parallel().tween_property(_eyelid_bot, "anchor_top", 0.58, 0.45)
	tw.tween_property(_eyelid_top, "anchor_bottom", 0.0, 1.4)
	tw.parallel().tween_property(_eyelid_bot, "anchor_top", 1.0, 1.4)

	tw.tween_callback(func(): _set_sub("¿Qué hora es...? No se escucha ni un solo ruido afuera."))
	# 2. Sentarse lentamente en la cama y girar hacia la mesa de noche (reloj detenido + sobre #407)
	tw.tween_property(_cam, "position", Vector3(0.65, 1.15, 1.68), 3.6)
	tw.parallel().tween_property(_cam, "rotation_degrees", Vector3(-16.0, -56.0, 0.0), 3.6)

	tw.tween_callback(func(): _set_sub("El reloj se detuvo a las 3:17. Y el sobre del Sanatorio Santa Clara sigue ahí..."))
	tw.tween_interval(3.4)

	# 3. Levantarse y caminar hacia la ventana cubierta de niebla silenciosa
	tw.tween_callback(func(): _set_sub("Toda la calle desapareció bajo la niebla. Ni autos. Ni voces. Solo silencio."))
	tw.tween_property(_cam, "position", Vector3(0.15, 1.56, -0.85), 4.2)
	tw.parallel().tween_property(_cam, "rotation_degrees", Vector3(-2.0, 0.0, 0.0), 4.2)
	tw.tween_interval(1.6)

	# 4. Pequeña interferencia de radio + golpe metálico lejano: voltear hacia la puerta del dormitorio
	tw.tween_callback(func():
		if _audio_thud.stream:
			_audio_thud.play()
		if _audio_static.stream:
			_audio_static.play()
		_set_sub("...¿Y esa luz detrás de la puerta? Eso no es el pasillo de mi apartamento.")
	)
	tw.tween_property(_cam, "rotation_degrees", Vector3(-4.0, 88.0, 0.0), 3.2)
	tw.tween_interval(1.4)

	# 5. Avanzar lentamente hacia la puerta que da paso al Pabellón Alpha
	tw.tween_callback(func():
		if _audio_siren.stream:
			_audio_siren.play()
		_set_sub("«Mateo... Expediente #407... te estoy esperando.» — Clara...")
	)
	tw.tween_property(_cam, "position", Vector3(-1.75, 1.56, -0.45), 3.4)
	tw.parallel().tween_property(_fade_rect, "color:a", 1.0, 2.2).set_delay(1.4)
	tw.tween_callback(_finish_cinematic)

func _process(delta: float) -> void:
	_time += delta
	for i in range(_fog_cards.size()):
		var c := _fog_cards[i]
		c.position.x += sin(_time * 0.35 + i) * 0.08 * delta

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_finish_cinematic()

func _finish_cinematic() -> void:
	if _skipping:
		return
	_skipping = true
	SceneLoader.transition_to(
		"res://scenes/world.tscn",
		"CAPÍTULO 1 — PABELLÓN DE ADMISIÓN",
		"«Un silencio antinatural cubre el Sanatorio Santa Clara. Examina la recepción para encontrar respuestas.»"
	)

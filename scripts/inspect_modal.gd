extends Control
class_name InspectModal

signal closed

var _pivot: Node3D
var _cam: Camera3D
var _title_lbl: Label
var _desc_lbl: Label
var _secret_lbl: Label
var _zoom_btn: Button
var _sfx_pickup: AudioStreamPlayer

var _dragging: bool = false
var _rot_x: float = 0.25
var _rot_y: float = -0.4
var _zoomed: bool = false
var _secret_text: String = ""
var _secret_found: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_sync_fullscreen)
	_sync_fullscreen()
	_build_ui()

func _sync_fullscreen() -> void:
	var vp := get_viewport()
	if vp:
		position = Vector2.ZERO
		size = vp.get_visible_rect().size

func _style_btn(btn: Button, bg := Color(0.10, 0.11, 0.105, 0.90)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.76, 0.70, 0.58, 0.62)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.26, 0.16, 0.12, 0.94)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
	btn.add_theme_font_size_override("font_size", 14)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.024, 0.022, 0.96)
	add_child(bg)

	# SubViewport 3D a pantalla completa para inspeccionar el objeto en 360° estilo Resident Evil
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.gui_input.connect(_on_drag_input)
	add_child(svc)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.023)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.30, 0.28)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	sv.add_child(we)

	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.position = Vector3(0, 0.02, 0.82)
	sv.add_child(_cam)

	var l1 := DirectionalLight3D.new()
	l1.rotation_degrees = Vector3(-30, 35, 0)
	l1.light_color = Color(1.0, 0.95, 0.86)
	l1.light_energy = 2.1
	sv.add_child(l1)

	var l2 := DirectionalLight3D.new()
	l2.rotation_degrees = Vector3(20, -140, 0)
	l2.light_color = Color(0.58, 0.74, 0.70)
	l2.light_energy = 1.4
	sv.add_child(l2)

	_pivot = Node3D.new()
	sv.add_child(_pivot)

	# Encabezado superior estilo Resident Evil
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 28
	top_bar.offset_top = 18
	top_bar.offset_right = -28
	top_bar.offset_bottom = 58
	add_child(top_bar)

	var badge := Label.new()
	badge.text = "INSPECCIONAR OBJETO  —  ARRASTRA PARA GIRAR 360°"
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", Color(0.84, 0.34, 0.26, 0.95))
	top_bar.add_child(badge)

	_zoom_btn = Button.new()
	_zoom_btn.text = "ACERCAR +"
	_zoom_btn.custom_minimum_size = Vector2(126, 36)
	_style_btn(_zoom_btn)
	_zoom_btn.pressed.connect(_toggle_zoom)
	top_bar.add_child(_zoom_btn)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 0)
	top_bar.add_child(sp)

	var close_btn := Button.new()
	close_btn.text = "GUARDAR / CERRAR"
	close_btn.custom_minimum_size = Vector2(168, 36)
	_style_btn(close_btn, Color(0.22, 0.14, 0.12, 0.92))
	close_btn.pressed.connect(_close)
	top_bar.add_child(close_btn)

	# Barra inferior con nombre, descripción y pista oculta al girar el objeto
	var bot_panel := PanelContainer.new()
	bot_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_panel.offset_left = 36
	bot_panel.offset_right = -36
	bot_panel.offset_top = -132
	bot_panel.offset_bottom = -18
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.055, 0.052, 0.88)
	bsb.border_color = Color(0.66, 0.58, 0.44, 0.52)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(8)
	bsb.set_content_margin_all(14)
	bot_panel.add_theme_stylebox_override("panel", bsb)
	add_child(bot_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	bot_panel.add_child(bv)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
	bv.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 14)
	_desc_lbl.add_theme_color_override("font_color", Color(0.82, 0.79, 0.72))
	bv.add_child(_desc_lbl)

	_secret_lbl = Label.new()
	_secret_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_secret_lbl.add_theme_font_size_override("font_size", 13)
	_secret_lbl.add_theme_color_override("font_color", Color(0.94, 0.66, 0.30))
	_secret_lbl.visible = false
	bv.add_child(_secret_lbl)

	_sfx_pickup = AudioStreamPlayer.new()
	_sfx_pickup.stream = load("res://assets/audio/key_pickup.wav")
	_sfx_pickup.volume_db = -5.0
	add_child(_sfx_pickup)

func open_item(title: String, desc: String, model_path: String, model_scale := 1.0, secret_hint := "") -> void:
	visible = true
	_title_lbl.text = title
	_desc_lbl.text = desc
	_secret_text = secret_hint
	_secret_found = false
	_secret_lbl.visible = false
	_zoomed = false
	_zoom_btn.text = "ACERCAR +"
	_cam.position = Vector3(0, 0.02, 0.82)

	for ch in _pivot.get_children():
		ch.queue_free()

	var packed: PackedScene = load(model_path)
	if packed:
		var inst: Node3D = packed.instantiate()
		inst.scale = Vector3.ONE * model_scale
		_pivot.add_child(inst)

	# Animación de entrada estilo Resident Evil (zoom-in + giro suave al levantar el objeto)
	_rot_x = 0.22
	_rot_y = -1.6
	_pivot.scale = Vector3.ONE * 0.42
	_pivot.rotation = Vector3(_rot_x, _rot_y, 0)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "scale", Vector3.ONE, 0.45)
	tw.parallel().tween_method(_set_intro_yaw, -1.6, -0.35, 0.55)

func _set_intro_yaw(val: float) -> void:
	_rot_y = val
	_pivot.rotation = Vector3(_rot_x, _rot_y, 0)

func _toggle_zoom() -> void:
	_zoomed = not _zoomed
	_zoom_btn.text = "ALEJAR -" if _zoomed else "ACERCAR +"
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "position:z", 0.52 if _zoomed else 0.82, 0.28)

func _on_drag_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_apply_drag(event.relative)
	elif event is InputEventScreenDrag:
		_apply_drag(event.relative)

func _apply_drag(rel: Vector2) -> void:
	_rot_y += rel.x * 0.014
	_rot_x = clampf(_rot_x + rel.y * 0.014, -1.35, 1.35)
	_pivot.rotation = Vector3(_rot_x, _rot_y, 0)
	# Si el jugador gira el objeto para ver el reverso, revela el detalle oculto (como en RE2/RE4!)
	if not _secret_found and not _secret_text.is_empty():
		var abs_y := absf(fmod(_rot_y, TAU))
		if abs_y > 2.2 and abs_y < 4.1:
			_secret_found = true
			_secret_lbl.text = "★ DETALLE OCULTO: " + _secret_text
			_secret_lbl.visible = true
			if _sfx_pickup.stream:
				_sfx_pickup.play()

func _close() -> void:
	visible = false
	closed.emit()

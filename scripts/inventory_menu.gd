extends Control
class_name InventoryMenu

signal resumed
signal return_to_main_menu
signal toggle_flashlight_requested
signal inspect_item_requested(item_data: Dictionary)

var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _current_tab: int = 0

# Live 3D Mateo preview (organically sculpted)
var _mateo_pivot: Node3D
var _mateo_rot_y: float = -0.32
var _dragging_mateo: bool = false
var _ecg_canvas: Control
var _status_label: Label
var _objective_label: Label

# RE4 Attaché Case grid (6x4)
const GRID_COLS := 6
const GRID_ROWS := 4
const CELL_SIZE := 68
var _grid_holder: Control
var _item_title: Label
var _item_desc: Label
var _item_inspect_btn: Button
var _item_action_btn: Button
var _selected_item_id: String = "flashlight"
var _items_data: Array[Dictionary] = []

# Map, Docs, Graphics tabs
var _map_canvas: BuildingMapCanvas
var _docs_list: VBoxContainer
var _doc_reader_title: Label
var _doc_reader_body: Label
var _graphics_panel: GraphicsMenuPanel

var _otherworld_active: bool = false
var _flashlight_is_on: bool = true

func _ready() -> void:
	# Garantiza pantalla completa 100% edge-to-edge en cualquier proporción (16:9, 20:9, 21:9)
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

func _style_btn(btn: Button, bg := Color(0.09, 0.10, 0.095, 0.90), border := Color(0.68, 0.63, 0.54, 0.55)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.25, 0.14, 0.11, 0.94)
	sbh.border_color = Color(0.88, 0.36, 0.26, 0.88)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82))
	btn.add_theme_font_size_override("font_size", 14)

func _build_ui() -> void:
	# Fondo sólido cinematográfico a pantalla completa 100% edge-to-edge (estilo RE4 Remake)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.028, 0.033, 0.031, 0.985)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# === BARRA SUPERIOR DE PESTAÑAS (100% ANCHO, ESTILO RE4 REMAKE) ===
	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("separation", 8)
	root.add_child(top_bar)

	var brand := Label.new()
	brand.text = "ALPHA"
	brand.add_theme_font_size_override("font_size", 20)
	brand.add_theme_color_override("font_color", Color(0.88, 0.32, 0.24, 0.96))
	top_bar.add_child(brand)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(14, 0)
	top_bar.add_child(sp)

	var tab_names := ["MALETÍN", "MAPA", "DOCUMENTOS", "GRÁFICOS"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.custom_minimum_size = Vector2(124, 38)
		_style_btn(tb)
		var idx := i
		tb.pressed.connect(func(): _select_tab(idx))
		top_bar.add_child(tb)
		_tab_buttons.append(tb)

	var grow_sp := Control.new()
	grow_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(grow_sp)

	var btn_resume := Button.new()
	btn_resume.text = "VOLVER AL JUEGO"
	btn_resume.custom_minimum_size = Vector2(162, 38)
	_style_btn(btn_resume, Color(0.14, 0.22, 0.15, 0.92), Color(0.54, 0.78, 0.54, 0.68))
	btn_resume.pressed.connect(func(): resumed.emit())
	top_bar.add_child(btn_resume)

	var btn_menu := Button.new()
	btn_menu.text = "MENÚ"
	btn_menu.custom_minimum_size = Vector2(88, 38)
	_style_btn(btn_menu, Color(0.20, 0.09, 0.09, 0.90), Color(0.76, 0.32, 0.28, 0.65))
	btn_menu.pressed.connect(func(): return_to_main_menu.emit())
	top_bar.add_child(btn_menu)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.72, 0.66, 0.56, 0.32)
	root.add_child(sep)

	# === CONTENEDOR DE PÁGINAS A PANTALLA COMPLETA ===
	var pages_holder := Control.new()
	pages_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pages_holder)

	_tab_pages.append(_build_attache_page())
	_tab_pages.append(_build_map_page())
	_tab_pages.append(_build_docs_page())
	_tab_pages.append(_build_graphics_page())

	for p in _tab_pages:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pages_holder.add_child(p)

	_select_tab(0)

func _build_attache_page() -> Control:
	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 18)

	# --- COLUMNA IZQUIERDA (36%): VISOR 3D ORGÁNICO DE MATEO REYES + ECG ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.36
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.042, 0.048, 0.046, 0.96)
	lsb.border_color = Color(0.56, 0.52, 0.44, 0.45)
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(6)
	lsb.set_content_margin_all(12)
	left_panel.add_theme_stylebox_override("panel", lsb)
	hbox.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_panel.add_child(lv)

	var name_lbl := Label.new()
	name_lbl.text = "MATEO REYES  •  ARRASTRA PARA GIRAR"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 0.88))
	lv.add_child(name_lbl)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_on_mateo_drag)
	lv.add_child(svc)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = false
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.036, 0.042, 0.040)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.26)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	sv.add_child(env_node)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.look_at_from_position(Vector3(0, 1.06, 2.55), Vector3(0, 0.96, 0), Vector3.UP)
	sv.add_child(cam)

	# Iluminación dramática de estudio de 3 puntos (estilo menú RE4 Remake)
	var key_light := SpotLight3D.new()
	key_light.position = Vector3(1.4, 2.2, 1.9)
	key_light.look_at_from_position(Vector3(1.4, 2.2, 1.9), Vector3(0, 1.1, 0), Vector3.UP)
	key_light.light_color = Color(1.0, 0.93, 0.82)
	key_light.light_energy = 5.5
	key_light.spot_range = 8.0
	key_light.spot_angle = 45.0
	sv.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-18, -142, 0)
	rim_light.light_color = Color(0.48, 0.72, 0.68)
	rim_light.light_energy = 1.65
	sv.add_child(rim_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(10, -55, 0)
	fill_light.light_color = Color(0.75, 0.56, 0.42)
	fill_light.light_energy = 0.45
	sv.add_child(fill_light)

	_mateo_pivot = Node3D.new()
	sv.add_child(_mateo_pivot)

	var mateo_packed: PackedScene = load("res://assets/models/mateo_character.glb")
	if mateo_packed:
		_mateo_pivot.add_child(mateo_packed.instantiate())

	var ped := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.48
	pcyl.bottom_radius = 0.54
	pcyl.height = 0.05
	ped.mesh = pcyl
	ped.position = Vector3(0, -0.025, 0)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.11, 0.12, 0.11)
	pm.metallic = 0.72
	pm.roughness = 0.42
	ped.material_override = pm
	_mateo_pivot.add_child(ped)

	_ecg_canvas = Control.new()
	_ecg_canvas.custom_minimum_size = Vector2(0, 38)
	_ecg_canvas.draw.connect(_draw_ecg)
	lv.add_child(_ecg_canvas)

	_status_label = Label.new()
	_status_label.text = "ESTADO: ESTABLE  |  PULSO: 72 BPM"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.44, 0.86, 0.50))
	lv.add_child(_status_label)

	_objective_label = Label.new()
	_objective_label.text = "Pabellón Alpha — Planta 1"
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.add_theme_font_size_override("font_size", 11)
	_objective_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65, 0.84))
	lv.add_child(_objective_label)

	# --- COLUMNA DERECHA (64%): MALETÍN RE4 + INSPECTOR CON BOTÓN INSPECCIONAR 3D ---
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_stretch_ratio = 0.64
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 12)
	hbox.add_child(right_v)

	var case_panel := PanelContainer.new()
	case_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	case_panel.size_flags_stretch_ratio = 0.68
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.056, 0.054, 0.96)
	csb.border_color = Color(0.62, 0.56, 0.46, 0.55)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(6)
	csb.set_content_margin_all(14)
	case_panel.add_theme_stylebox_override("panel", csb)
	right_v.add_child(case_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	case_panel.add_child(cv)

	var case_hdr := Label.new()
	case_hdr.text = "MALETÍN TÁCTICO  (6 × 4)  —  SELECCIONA UN OBJETO"
	case_hdr.add_theme_font_size_override("font_size", 13)
	case_hdr.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68, 0.90))
	cv.add_child(case_hdr)

	var center_grid := CenterContainer.new()
	center_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(center_grid)

	_grid_holder = Control.new()
	_grid_holder.custom_minimum_size = Vector2(GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE)
	_grid_holder.draw.connect(_draw_attache_grid)
	center_grid.add_child(_grid_holder)

	# Panel Inspector inferior
	var insp_panel := PanelContainer.new()
	insp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_panel.size_flags_stretch_ratio = 0.32
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.045, 0.05, 0.048, 0.96)
	isb.border_color = Color(0.56, 0.50, 0.42, 0.48)
	isb.set_border_width_all(1)
	isb.set_corner_radius_all(6)
	isb.set_content_margin_all(14)
	insp_panel.add_theme_stylebox_override("panel", isb)
	right_v.add_child(insp_panel)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 8)
	insp_panel.add_child(iv)

	var top_insp := HBoxContainer.new()
	top_insp.add_theme_constant_override("separation", 8)
	iv.add_child(top_insp)

	_item_title = Label.new()
	_item_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_title.add_theme_font_size_override("font_size", 17)
	_item_title.add_theme_color_override("font_color", Color(0.94, 0.88, 0.74))
	top_insp.add_child(_item_title)

	_item_inspect_btn = Button.new()
	_item_inspect_btn.text = "INSPECCIONAR 3D"
	_item_inspect_btn.custom_minimum_size = Vector2(158, 34)
	_style_btn(_item_inspect_btn, Color(0.18, 0.19, 0.24, 0.92), Color(0.62, 0.72, 0.88, 0.72))
	_item_inspect_btn.pressed.connect(_on_inspect_pressed)
	top_insp.add_child(_item_inspect_btn)

	_item_action_btn = Button.new()
	_item_action_btn.custom_minimum_size = Vector2(148, 34)
	_style_btn(_item_action_btn, Color(0.24, 0.16, 0.11, 0.92))
	_item_action_btn.pressed.connect(_on_item_action)
	top_insp.add_child(_item_action_btn)

	_item_desc = Label.new()
	_item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_desc.add_theme_font_size_override("font_size", 14)
	_item_desc.add_theme_color_override("font_color", Color(0.82, 0.79, 0.72, 0.94))
	iv.add_child(_item_desc)

	return hbox

func _build_map_page() -> Control:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.048, 0.96)
	sb.border_color = Color(0.62, 0.56, 0.46, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)

	_map_canvas = BuildingMapCanvas.new()
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(_map_canvas)
	return panel

func _build_docs_page() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)

	var left_p := PanelContainer.new()
	left_p.custom_minimum_size = Vector2(300, 0)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.048, 0.052, 0.050, 0.95)
	lsb.border_color = Color(0.55, 0.50, 0.42, 0.45)
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(6)
	lsb.set_content_margin_all(12)
	left_p.add_theme_stylebox_override("panel", lsb)
	hbox.add_child(left_p)

	_docs_list = VBoxContainer.new()
	_docs_list.add_theme_constant_override("separation", 8)
	left_p.add_child(_docs_list)

	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.add_theme_stylebox_override("panel", lsb.duplicate())
	hbox.add_child(right_p)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right_p.add_child(rv)

	_doc_reader_title = Label.new()
	_doc_reader_title.text = "ARCHIVO DE DOCUMENTOS"
	_doc_reader_title.add_theme_font_size_override("font_size", 18)
	_doc_reader_title.add_theme_color_override("font_color", Color(0.88, 0.34, 0.26))
	rv.add_child(_doc_reader_title)

	_doc_reader_body = Label.new()
	_doc_reader_body.text = "Selecciona un documento recuperado para volver a leerlo."
	_doc_reader_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_doc_reader_body.add_theme_font_size_override("font_size", 15)
	_doc_reader_body.add_theme_color_override("font_color", Color(0.88, 0.85, 0.78))
	rv.add_child(_doc_reader_body)

	return hbox

func _build_graphics_page() -> Control:
	_graphics_panel = GraphicsMenuPanel.new()
	_graphics_panel.embedded_mode = true
	return _graphics_panel

func _select_tab(idx: int) -> void:
	_current_tab = idx
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == idx)
		var is_sel := (i == idx)
		_style_btn(
			_tab_buttons[i],
			Color(0.26, 0.14, 0.12, 0.96) if is_sel else Color(0.08, 0.09, 0.085, 0.84),
			Color(0.90, 0.36, 0.26, 0.92) if is_sel else Color(0.60, 0.56, 0.48, 0.45)
		)

func _on_mateo_drag(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging_mateo = event.pressed
	elif event is InputEventMouseMotion and _dragging_mateo:
		_mateo_rot_y += event.relative.x * 0.012
	elif event is InputEventScreenDrag:
		_mateo_rot_y += event.relative.x * 0.012

func _process(delta: float) -> void:
	if not visible:
		return
	if _mateo_pivot:
		if not _dragging_mateo:
			_mateo_rot_y += delta * 0.20
		_mateo_pivot.rotation.y = _mateo_rot_y
		_mateo_pivot.position.y = sin(Time.get_ticks_msec() * 0.0022) * 0.010
	if _ecg_canvas and _current_tab == 0:
		_ecg_canvas.queue_redraw()

func _draw_ecg() -> void:
	var s := _ecg_canvas.size
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.036, 0.028, 0.96), true)
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.32, 0.48, 0.36, 0.45), false, 1.0)
	var col := Color(0.94, 0.48, 0.20, 0.95) if _otherworld_active else Color(0.32, 0.88, 0.46, 0.92)
	var pts := PackedVector2Array()
	var t := Time.get_ticks_msec() * 0.001 * (1.8 if _otherworld_active else 1.0)
	var steps := 64
	for i in range(steps):
		var nx := float(i) / float(steps - 1)
		var ph := fposmod(nx * 2.2 - t, 1.0)
		var y_off := 0.0
		if ph > 0.42 and ph < 0.46:
			y_off = -5.0
		elif ph >= 0.46 and ph < 0.50:
			y_off = 12.0
		elif ph >= 0.50 and ph < 0.54:
			y_off = -14.0
		elif ph >= 0.54 and ph < 0.59:
			y_off = 6.0
		pts.append(Vector2(nx * s.x, s.y * 0.52 + y_off))
	_ecg_canvas.draw_polyline(pts, col, 2.0)

func _draw_attache_grid() -> void:
	var total := Vector2(GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE)
	_grid_holder.draw_rect(Rect2(Vector2.ZERO, total), Color(0.032, 0.038, 0.036, 0.98), true)
	var line_c := Color(0.46, 0.44, 0.39, 0.32)
	for c in range(GRID_COLS + 1):
		var x := float(c * CELL_SIZE)
		_grid_holder.draw_line(Vector2(x, 0), Vector2(x, total.y), line_c, 1.0)
	for r in range(GRID_ROWS + 1):
		var y := float(r * CELL_SIZE)
		_grid_holder.draw_line(Vector2(0, y), Vector2(total.x, y), line_c, 1.0)

func refresh_inventory(state: Dictionary) -> void:
	_otherworld_active = bool(state.get("otherworld", false))
	_flashlight_is_on = bool(state.get("flashlight_on", true))
	var keys: Dictionary = state.get("owned_keys", {})
	var docs: Array = state.get("documents", [])

	if _otherworld_active:
		_status_label.text = "ESTADO: ALERTA  |  PULSO: 108 BPM"
		_status_label.add_theme_color_override("font_color", Color(0.95, 0.56, 0.24))
	else:
		_status_label.text = "ESTADO: ESTABLE  |  PULSO: 72 BPM"
		_status_label.add_theme_color_override("font_color", Color(0.42, 0.86, 0.50))

	_objective_label.text = state.get("objective", "Pabellón Alpha — Planta 1")

	_items_data = [
		{
			"id": "flashlight", "name": "Linterna Táctica", "gx": 0, "gy": 0, "gw": 2, "gh": 1,
			"icon": "res://assets/icons/items/item_flashlight.png",
			"model": "res://assets/models/inspect_flashlight.glb", "scale": 1.1,
			"secret": "Grabado desgastado en el mango: 'PROPIEDAD SANATORIO SANTA CLARA'.",
			"desc": "Linterna táctica sujeta a tu chaqueta. Estado actual: %s." % ("ENCENDIDA" if _flashlight_is_on else "APAGADA"),
			"action": "APAGAR LINTERNA" if _flashlight_is_on else "ENCENDER LINTERNA"
		},
		{
			"id": "radio", "name": "Radio Portátil 88.7", "gx": 2, "gy": 0, "gw": 1, "gh": 2,
			"icon": "res://assets/icons/items/item_radio.png",
			"model": "res://assets/models/pocket_radio.glb", "scale": 0.95,
			"secret": "La tapa trasera está vacía: NO tiene baterías y aun así sigue sintonizando 88.7.",
			"desc": "Vieja radio transistor acoplada al cinturón. Emite estática cerca de ecos del pasado.",
			"action": ""
		},
		{
			"id": "slip407", "name": "Talón de Ingreso #407", "gx": 3, "gy": 0, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_slip407.png",
			"model": "res://assets/models/inspect_slip407.glb", "scale": 1.05,
			"secret": "Al reverso hay un sello rojo tenue: 'LLAVE 407 GUARDADA EN ENFERMERÍA'.",
			"desc": "Apareció bajo tu puerta cubierto de ceniza. Gíralo al inspeccionarlo para revisar el reverso.",
			"action": ""
		},
		{
			"id": "map", "name": "Plano del Pabellón Alpha", "gx": 4, "gy": 0, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_map.png",
			"model": "res://assets/models/inspect_slip407.glb", "scale": 1.0,
			"secret": "Muestra las 5 salas reales de la Planta 1, incluida la Habitación 407 de Clara.",
			"desc": "Plano arquitectónico de la Planta 1 con anotaciones a bolígrafo rojo.",
			"action": "ABRIR MAPA"
		}
	]

	if keys.get("key_407", false):
		_items_data.append({
			"id": "key_407", "name": "Llave Habitación 407", "gx": 0, "gy": 2, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_key_407.png",
			"model": "res://assets/models/key_item.glb", "scale": 1.25,
			"secret": "La etiqueta metálica dice: 'CUARTO 407 — CLARA REYES (ALA OESTE NORTE)'.",
			"desc": "Encontrada dentro de un casillero en la Enfermería. Abre la puerta cerrada del Cuarto 407.",
			"action": ""
		})
	if keys.get("key_archives", false):
		_items_data.append({
			"id": "key_archives", "name": "Llave Maestra — Archivos", "gx": 1, "gy": 2, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_key_archives.png",
			"model": "res://assets/models/key_item.glb", "scale": 1.25,
			"secret": "Muesca grabada en el metal: 'REJA NORTE — CANDADO I'.",
			"desc": "Oculta en el Casillero #02 de Archivos. Abre el primer candado de la Reja Norte.",
			"action": ""
		})
	if keys.get("key_isolation", false):
		_items_data.append({
			"id": "key_isolation", "name": "Llave Maestra — Aislamiento", "gx": 2, "gy": 2, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_key_isolation.png",
			"model": "res://assets/models/key_item.glb", "scale": 1.25,
			"secret": "Manchada de óxido carmesí: 'REJA NORTE — CANDADO II'.",
			"desc": "Escondida bajo el colchón rasgado de la camilla del Ala Este. Abre el segundo candado.",
			"action": ""
		})

	for ch in _grid_holder.get_children():
		ch.queue_free()
	for it in _items_data:
		var btn := Button.new()
		btn.position = Vector2(it["gx"] * CELL_SIZE + 3, it["gy"] * CELL_SIZE + 3)
		btn.size = Vector2(it["gw"] * CELL_SIZE - 6, it["gh"] * CELL_SIZE - 6)
		var is_sel: bool = (it["id"] == _selected_item_id)
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(0.22, 0.16, 0.12, 0.92) if is_sel else Color(0.10, 0.12, 0.11, 0.88)
		isb.border_color = Color(0.94, 0.70, 0.34, 0.96) if is_sel else Color(0.54, 0.52, 0.46, 0.55)
		isb.set_border_width_all(2 if is_sel else 1)
		isb.set_corner_radius_all(4)
		btn.add_theme_stylebox_override("normal", isb)
		btn.add_theme_stylebox_override("hover", isb)
		btn.add_theme_stylebox_override("pressed", isb)

		var tex := TextureRect.new()
		tex.texture = load(it["icon"])
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.offset_left = 5
		tex.offset_top = 5
		tex.offset_right = -5
		tex.offset_bottom = -5
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tex)

		var item_id: String = it["id"]
		btn.pressed.connect(func():
			_selected_item_id = item_id
			refresh_inventory(state)
		)
		_grid_holder.add_child(btn)

	_update_inspector()

	_map_canvas.update_state(
		state.get("player_pos", Vector3.ZERO),
		float(state.get("player_yaw", 0.0)),
		state.get("visited", {}),
		keys,
		state.get("doors_unlocked", {}),
		state.get("clues_read", {})
	)

	for ch in _docs_list.get_children():
		ch.queue_free()
	if docs.is_empty():
		var empty := Label.new()
		empty.text = "Aún no has recuperado documentos.\nExplora la recepción, la enfermería y las salas."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", Color(0.68, 0.65, 0.58))
		_docs_list.add_child(empty)
	else:
		for d in docs:
			var db := Button.new()
			db.text = d["title"]
			db.custom_minimum_size = Vector2(0, 38)
			db.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_style_btn(db)
			var doc_copy: Dictionary = d
			db.pressed.connect(func():
				_doc_reader_title.text = doc_copy["title"]
				_doc_reader_body.text = doc_copy["text"]
			)
			_docs_list.add_child(db)

func _get_selected_item() -> Dictionary:
	for it in _items_data:
		if it["id"] == _selected_item_id:
			return it
	return {}

func _update_inspector() -> void:
	var it := _get_selected_item()
	if it.is_empty():
		return
	_item_title.text = it["name"]
	_item_desc.text = it["desc"]
	var act: String = it["action"]
	_item_action_btn.visible = not act.is_empty()
	_item_action_btn.text = act

func _on_inspect_pressed() -> void:
	var it := _get_selected_item()
	if not it.is_empty():
		inspect_item_requested.emit(it)

func _on_item_action() -> void:
	if _selected_item_id == "map":
		_select_tab(1)
	elif _selected_item_id == "flashlight":
		toggle_flashlight_requested.emit()

func open_on_inventory(state: Dictionary) -> void:
	visible = true
	refresh_inventory(state)
	_select_tab(0)

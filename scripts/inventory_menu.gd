extends Control
class_name InventoryMenu

signal resumed
signal return_to_main_menu
signal toggle_flashlight_requested

var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _current_tab: int = 0

# Live 3D Mateo preview
var _mateo_pivot: Node3D
var _mateo_rot_y: float = -0.35
var _dragging_mateo: bool = false
var _viewport_container: SubViewportContainer
var _ecg_canvas: Control
var _status_label: Label
var _objective_label: Label

# RE4 Attaché Case grid (6x4)
const GRID_COLS := 6
const GRID_ROWS := 4
const CELL_SIZE := 62
var _grid_holder: Control
var _item_title: Label
var _item_desc: Label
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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _style_btn(btn: Button, bg := Color(0.09, 0.10, 0.095, 0.88), border := Color(0.68, 0.63, 0.54, 0.55)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.24, 0.15, 0.12, 0.92)
	sbh.border_color = Color(0.86, 0.36, 0.26, 0.85)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	btn.add_theme_font_size_override("font_size", 14)

func _build_ui() -> void:
	# Fondo táctico oscuro translúcido estilo Resident Evil 4
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.036, 0.034, 0.93)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# === BARRA SUPERIOR DE PESTAÑAS (ESTILO RE4) ===
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root.add_child(top_bar)

	var brand := Label.new()
	brand.text = "ALPHA // INVENTARIO"
	brand.add_theme_font_size_override("font_size", 17)
	brand.add_theme_color_override("font_color", Color(0.86, 0.32, 0.24, 0.95))
	top_bar.add_child(brand)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(18, 0)
	top_bar.add_child(sp)

	var tab_names := ["MALETÍN", "MAPA", "DOCUMENTOS", "GRÁFICOS"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.custom_minimum_size = Vector2(126, 36)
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
	btn_resume.custom_minimum_size = Vector2(158, 36)
	_style_btn(btn_resume, Color(0.16, 0.24, 0.16, 0.90), Color(0.55, 0.78, 0.55, 0.65))
	btn_resume.pressed.connect(func(): resumed.emit())
	top_bar.add_child(btn_resume)

	var btn_menu := Button.new()
	btn_menu.text = "MENÚ"
	btn_menu.custom_minimum_size = Vector2(84, 36)
	_style_btn(btn_menu, Color(0.20, 0.09, 0.09, 0.88), Color(0.75, 0.32, 0.28, 0.65))
	btn_menu.pressed.connect(func(): return_to_main_menu.emit())
	top_bar.add_child(btn_menu)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.72, 0.66, 0.56, 0.32)
	root.add_child(sep)

	# === CONTENEDOR DE PÁGINAS ===
	var pages_holder := Control.new()
	pages_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pages_holder)

	_tab_pages.append(_build_attache_page())
	_tab_pages.append(_build_map_page())
	_tab_pages.append(_build_docs_page())
	_tab_pages.append(_build_graphics_page())

	for p in _tab_pages:
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		pages_holder.add_child(p)

	_select_tab(0)

func _build_attache_page() -> Control:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)

	# --- COLUMNA IZQUIERDA: DISEÑO 3D DE MATEO REYES + ESTADO ECG (ESTILO RE4) ---
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(310, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.055, 0.062, 0.058, 0.92)
	lsb.border_color = Color(0.56, 0.52, 0.44, 0.48)
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(8)
	lsb.set_content_margin_all(12)
	left_panel.add_theme_stylebox_override("panel", lsb)
	hbox.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left_panel.add_child(lv)

	var name_lbl := Label.new()
	name_lbl.text = "MATEO REYES  [ARRASTRA PARA GIRAR]"
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 0.88))
	lv.add_child(name_lbl)

	# SubViewport 3D con Mateo Reyes en vivo
	_viewport_container = SubViewportContainer.new()
	_viewport_container.stretch = true
	_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_viewport_container.gui_input.connect(_on_mateo_drag)
	lv.add_child(_viewport_container)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = false
	sv.msaa_3d = Viewport.MSAA_2X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport_container.add_child(sv)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.058)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.32, 0.30)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	sv.add_child(env_node)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.05, 2.35)
	cam.fov = 38.0
	cam.look_at_from_position(Vector3(0, 1.05, 2.35), Vector3(0, 0.96, 0), Vector3.UP)
	sv.add_child(cam)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-28, 32, 0)
	key_light.light_color = Color(1.0, 0.94, 0.84)
	key_light.light_energy = 1.85
	sv.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-16, -145, 0)
	rim_light.light_color = Color(0.55, 0.72, 0.68)
	rim_light.light_energy = 1.4
	sv.add_child(rim_light)

	_mateo_pivot = Node3D.new()
	sv.add_child(_mateo_pivot)

	var mateo_packed: PackedScene = load("res://assets/models/mateo_character.glb")
	if mateo_packed:
		var m_inst: Node3D = mateo_packed.instantiate()
		_mateo_pivot.add_child(m_inst)

	# Pedestal metálico sutil bajo los pies de Mateo
	var ped := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.48
	pcyl.bottom_radius = 0.52
	pcyl.height = 0.05
	ped.mesh = pcyl
	ped.position = Vector3(0, -0.025, 0)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.14, 0.15, 0.14)
	pm.metallic = 0.7
	pm.roughness = 0.45
	ped.material_override = pm
	_mateo_pivot.add_child(ped)

	# Monitor ECG de pulso estilo Resident Evil
	_ecg_canvas = Control.new()
	_ecg_canvas.custom_minimum_size = Vector2(0, 40)
	_ecg_canvas.draw.connect(_draw_ecg)
	lv.add_child(_ecg_canvas)

	_status_label = Label.new()
	_status_label.text = "ESTADO: ESTABLE  |  PULSO: 72 BPM"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.45, 0.86, 0.52))
	lv.add_child(_status_label)

	_objective_label = Label.new()
	_objective_label.text = "Pabellón Alpha — Planta 1"
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.add_theme_font_size_override("font_size", 11)
	_objective_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65, 0.8))
	lv.add_child(_objective_label)

	# --- COLUMNA DERECHA: MALETÍN RE4 (GRID 6x4) + INSPECTOR DE OBJETO ---
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 12)
	hbox.add_child(right_v)

	var case_panel := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.065, 0.062, 0.94)
	csb.border_color = Color(0.62, 0.56, 0.46, 0.58)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(8)
	csb.set_content_margin_all(14)
	case_panel.add_theme_stylebox_override("panel", csb)
	right_v.add_child(case_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	case_panel.add_child(cv)

	var case_hdr := Label.new()
	case_hdr.text = "MALETÍN TÁCTICO  (6 × 4)"
	case_hdr.add_theme_font_size_override("font_size", 13)
	case_hdr.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68, 0.90))
	cv.add_child(case_hdr)

	var center_grid := CenterContainer.new()
	cv.add_child(center_grid)

	_grid_holder = Control.new()
	_grid_holder.custom_minimum_size = Vector2(GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE)
	_grid_holder.draw.connect(_draw_attache_grid)
	center_grid.add_child(_grid_holder)

	# Inspector del objeto seleccionado
	var insp_panel := PanelContainer.new()
	insp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.05, 0.055, 0.052, 0.92)
	isb.border_color = Color(0.55, 0.50, 0.42, 0.48)
	isb.set_border_width_all(1)
	isb.set_corner_radius_all(8)
	isb.set_content_margin_all(14)
	insp_panel.add_theme_stylebox_override("panel", isb)
	right_v.add_child(insp_panel)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	insp_panel.add_child(iv)

	var top_insp := HBoxContainer.new()
	iv.add_child(top_insp)

	_item_title = Label.new()
	_item_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_item_title.add_theme_font_size_override("font_size", 16)
	_item_title.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	top_insp.add_child(_item_title)

	_item_action_btn = Button.new()
	_item_action_btn.custom_minimum_size = Vector2(150, 32)
	_style_btn(_item_action_btn, Color(0.24, 0.16, 0.11, 0.9))
	_item_action_btn.pressed.connect(_on_item_action)
	top_insp.add_child(_item_action_btn)

	_item_desc = Label.new()
	_item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_desc.add_theme_font_size_override("font_size", 13)
	_item_desc.add_theme_color_override("font_color", Color(0.80, 0.77, 0.70, 0.92))
	iv.add_child(_item_desc)

	return hbox

func _build_map_page() -> Control:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.055, 0.92)
	sb.border_color = Color(0.62, 0.56, 0.46, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(12)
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
	left_p.custom_minimum_size = Vector2(280, 0)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.055, 0.06, 0.058, 0.92)
	lsb.border_color = Color(0.55, 0.50, 0.42, 0.45)
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(8)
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
	_doc_reader_title.add_theme_font_size_override("font_size", 17)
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
			Color(0.26, 0.14, 0.12, 0.94) if is_sel else Color(0.08, 0.09, 0.085, 0.82),
			Color(0.88, 0.36, 0.26, 0.90) if is_sel else Color(0.60, 0.56, 0.48, 0.45)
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
			_mateo_rot_y += delta * 0.22
		_mateo_pivot.rotation.y = _mateo_rot_y
		_mateo_pivot.position.y = sin(Time.get_ticks_msec() * 0.0022) * 0.012
	if _ecg_canvas and _current_tab == 0:
		_ecg_canvas.queue_redraw()

func _draw_ecg() -> void:
	var s := _ecg_canvas.size
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.025, 0.04, 0.032, 0.95), true)
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.32, 0.48, 0.36, 0.45), false, 1.0)
	var col := Color(0.92, 0.48, 0.20, 0.95) if _otherworld_active else Color(0.32, 0.86, 0.46, 0.92)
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
			y_off = 13.0
		elif ph >= 0.50 and ph < 0.54:
			y_off = -15.0
		elif ph >= 0.54 and ph < 0.59:
			y_off = 6.0
		pts.append(Vector2(nx * s.x, s.y * 0.52 + y_off))
	_ecg_canvas.draw_polyline(pts, col, 2.0)

func _draw_attache_grid() -> void:
	var total := Vector2(GRID_COLS * CELL_SIZE, GRID_ROWS * CELL_SIZE)
	_grid_holder.draw_rect(Rect2(Vector2.ZERO, total), Color(0.035, 0.04, 0.038, 0.96), true)
	var line_c := Color(0.45, 0.43, 0.38, 0.32)
	for c in range(GRID_COLS + 1):
		var x := float(c * CELL_SIZE)
		_grid_holder.draw_line(Vector2(x, 0), Vector2(x, total.y), line_c, 1.0)
	for r in range(GRID_ROWS + 1):
		var y := float(r * CELL_SIZE)
		_grid_holder.draw_line(Vector2(0, y), Vector2(total.x, y), line_c, 1.0)

func refresh_inventory(state: Dictionary) -> void:
	_otherworld_active = bool(state.get("otherworld", false))
	_flashlight_is_on = bool(state.get("flashlight_on", true))
	var has_k1 := bool(state.get("key_archives", false))
	var has_k2 := bool(state.get("key_isolation", false))
	var docs: Array = state.get("documents", [])

	if _otherworld_active:
		_status_label.text = "ESTADO: ALERTA  |  PULSO: 108 BPM"
		_status_label.add_theme_color_override("font_color", Color(0.95, 0.56, 0.24))
	else:
		_status_label.text = "ESTADO: ESTABLE  |  PULSO: 72 BPM"
		_status_label.add_theme_color_override("font_color", Color(0.42, 0.86, 0.50))

	_objective_label.text = state.get("objective", "Pabellón Alpha — Planta 1")

	# Poblar maletín RE4 con tamaños de celdas reales
	_items_data = [
		{
			"id": "flashlight", "name": "Linterna Táctica", "gx": 0, "gy": 0, "gw": 2, "gh": 1,
			"icon": "res://assets/icons/items/item_flashlight.png",
			"desc": "Linterna de bolsillo sujeta a la chaqueta. Estado actual: %s." % ("ENCENDIDA" if _flashlight_is_on else "APAGADA"),
			"action": "APAGAR LINTERNA" if _flashlight_is_on else "ENCENDER LINTERNA"
		},
		{
			"id": "radio", "name": "Radio Portátil 88.7", "gx": 2, "gy": 0, "gw": 1, "gh": 2,
			"icon": "res://assets/icons/items/item_radio.png",
			"desc": "Vieja radio transistor sin baterías nuevas que, aun así, emite estática cuando te acercas a ecos del pasado.",
			"action": ""
		},
		{
			"id": "slip407", "name": "Talón de Ingreso #407", "gx": 3, "gy": 0, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_slip407.png",
			"desc": "Apareció bajo la puerta de tu apartamento cubierto de ceniza. Tiene el nombre de Clara Reyes en tinta roja.",
			"action": ""
		},
		{
			"id": "map", "name": "Plano del Pabellón Alpha", "gx": 4, "gy": 0, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_map.png",
			"desc": "Plano de evacuación de la Planta 1 del Sanatorio Santa Clara con anotaciones a bolígrafo rojo.",
			"action": "ABRIR MAPA"
		}
	]
	if has_k1:
		_items_data.append({
			"id": "key_archives", "name": "Llave Maestra — Archivos", "gx": 0, "gy": 2, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_key_archives.png",
			"desc": "Oculta bajo el fondo falso del Casillero #02 en Archivos. Abre el primer candado de la Reja Norte.",
			"action": ""
		})
	if has_k2:
		_items_data.append({
			"id": "key_isolation", "name": "Llave Maestra — Aislamiento", "gx": 1, "gy": 2, "gw": 1, "gh": 1,
			"icon": "res://assets/icons/items/item_key_isolation.png",
			"desc": "Escondida bajo el colchón rasgado de la camilla del Ala Este. Abre el segundo candado de la Reja Norte.",
			"action": ""
		})

	# Reconstruir botones visuales dentro del grid del maletín
	for ch in _grid_holder.get_children():
		ch.queue_free()
	for it in _items_data:
		var btn := Button.new()
		btn.position = Vector2(it["gx"] * CELL_SIZE + 3, it["gy"] * CELL_SIZE + 3)
		btn.size = Vector2(it["gw"] * CELL_SIZE - 6, it["gh"] * CELL_SIZE - 6)
		var is_sel: bool = (it["id"] == _selected_item_id)
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(0.22, 0.16, 0.12, 0.90) if is_sel else Color(0.11, 0.13, 0.12, 0.85)
		isb.border_color = Color(0.92, 0.68, 0.34, 0.95) if is_sel else Color(0.54, 0.52, 0.46, 0.55)
		isb.set_border_width_all(2 if is_sel else 1)
		isb.set_corner_radius_all(4)
		btn.add_theme_stylebox_override("normal", isb)
		btn.add_theme_stylebox_override("hover", isb)
		btn.add_theme_stylebox_override("pressed", isb)

		var tex := TextureRect.new()
		tex.texture = load(it["icon"])
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.offset_left = 4
		tex.offset_top = 4
		tex.offset_right = -4
		tex.offset_bottom = -4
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

	# Actualizar mapa del edificio
	_map_canvas.update_state(
		state.get("player_pos", Vector3.ZERO),
		float(state.get("player_yaw", 0.0)),
		state.get("visited", {}),
		has_k1, has_k2,
		has_k1 and has_k2,
		state.get("clues_read", {})
	)

	# Actualizar pestaña de documentos
	for ch in _docs_list.get_children():
		ch.queue_free()
	if docs.is_empty():
		var empty := Label.new()
		empty.text = "Aún no has recuperado documentos.\nExplora la recepción y las salas."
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

func _update_inspector() -> void:
	for it in _items_data:
		if it["id"] == _selected_item_id:
			_item_title.text = it["name"]
			_item_desc.text = it["desc"]
			var act: String = it["action"]
			_item_action_btn.visible = not act.is_empty()
			_item_action_btn.text = act
			return

func _on_item_action() -> void:
	if _selected_item_id == "map":
		_select_tab(1)
	elif _selected_item_id == "flashlight":
		toggle_flashlight_requested.emit()

func open_on_inventory(state: Dictionary) -> void:
	visible = true
	refresh_inventory(state)
	_select_tab(0)

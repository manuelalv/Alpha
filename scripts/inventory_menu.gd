extends Control
class_name InventoryMenu

signal resumed
signal return_to_main_menu
signal toggle_flashlight_requested
signal inspect_item_requested(item_data: Dictionary)

# Navegación superior
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _current_tab: int = 0

# Visor 3D de Mateo Reyes
var _mateo_pivot: Node3D
var _mateo_rot_y: float = -0.28
var _dragging_mateo: bool = false
var _ecg_canvas: Control
var _status_label: Label
var _objective_label: Label

# Maletín táctico estilo Resident Evil 4 Remake (7 x 4)
const GRID_COLS := 7
const GRID_ROWS := 4
var _cell: float = 68.0
var _case_body := Rect2()
var _grid_rect := Rect2()
var _grid_holder: Control
var _item_btns: Dictionary = {}
var _item_title: Label
var _item_desc: Label
var _selected_item_id: String = "flashlight"
var _items_data: Array[Dictionary] = []
var _last_state: Dictionary = {}
var _ctx_menu: PanelContainer
var _ctx_vbox: VBoxContainer
var _menu_open: bool = false
var _sel_style: StyleBoxFlat

# Otras pestañas
var _map_canvas: BuildingMapCanvas
var _docs_list: VBoxContainer
var _doc_reader_title: Label
var _doc_reader_body: Label
var _graphics_panel: GraphicsMenuPanel

var _otherworld_active: bool = false
var _flashlight_is_on: bool = true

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

func _style_btn(btn: Button, bg := Color(0.09, 0.10, 0.10, 0.85), border := Color(0.68, 0.65, 0.58, 0.42)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.24, 0.25, 0.24, 0.92)
	sbh.border_color = Color(0.92, 0.88, 0.78, 0.85)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_color_override("font_color", Color(0.93, 0.91, 0.86))
	btn.add_theme_font_size_override("font_size", 13)

func _build_ui() -> void:
	# Fondo cinematográfico a pantalla completa con viñeta suave y grano fílmico (RE4R)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bsh := Shader.new()
	bsh.code = """shader_type canvas_item;
void fragment() {
	vec2 uv = UV - vec2(0.60, 0.44);
	float d = length(uv * vec2(1.0, 1.28));
	vec3 center_col = vec3(0.095, 0.108, 0.106);
	vec3 edge_col = vec3(0.008, 0.010, 0.011);
	vec3 c = mix(center_col, edge_col, smoothstep(0.04, 0.82, d));
	// Sutil resplandor lateral frío sobre Mateo
	float dm = length((UV - vec2(0.16, 0.45)) * vec2(1.9, 1.1));
	c += vec3(0.028, 0.036, 0.034) * (1.0 - smoothstep(0.0, 0.65, dm));
	float n = fract(sin(dot(UV * vec2(1920.0, 1080.0) + TIME * 11.0, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * 0.022;
	COLOR = vec4(c, 1.0);
}"""
	var bmat := ShaderMaterial.new()
	bmat.shader = bsh
	bg.material = bmat
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	# === BARRA SUPERIOR LIMPIA ESTILO RE4 REMAKE ===
	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_theme_constant_override("separation", 6)
	root.add_child(top_bar)

	var brand := Label.new()
	brand.text = "ALPHA"
	brand.add_theme_font_size_override("font_size", 18)
	brand.add_theme_color_override("font_color", Color(0.88, 0.34, 0.26, 0.96))
	top_bar.add_child(brand)

	var left_grow := Control.new()
	left_grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(left_grow)

	var tab_names := ["MALETÍN", "MAPA", "DOCUMENTOS", "GRÁFICOS"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(118, 34)
		var idx := i
		tb.pressed.connect(func(): _select_tab(idx))
		top_bar.add_child(tb)
		_tab_buttons.append(tb)

	var right_grow := Control.new()
	right_grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(right_grow)

	var btn_resume := Button.new()
	btn_resume.text = "VOLVER"
	btn_resume.focus_mode = Control.FOCUS_NONE
	btn_resume.custom_minimum_size = Vector2(96, 34)
	_style_btn(btn_resume, Color(0.11, 0.17, 0.13, 0.90), Color(0.56, 0.78, 0.56, 0.62))
	btn_resume.pressed.connect(func(): resumed.emit())
	top_bar.add_child(btn_resume)

	var btn_menu := Button.new()
	btn_menu.text = "MENÚ"
	btn_menu.focus_mode = Control.FOCUS_NONE
	btn_menu.custom_minimum_size = Vector2(82, 34)
	_style_btn(btn_menu, Color(0.19, 0.09, 0.09, 0.88), Color(0.76, 0.34, 0.28, 0.62))
	btn_menu.pressed.connect(func(): return_to_main_menu.emit())
	top_bar.add_child(btn_menu)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.78, 0.74, 0.66, 0.22)
	root.add_child(sep)

	# === CONTENEDOR DE PÁGINAS ===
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
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# --- IZQUIERDA (30%): Mateo Reyes 3D flotando sobre el fondo (sin marco) ---
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.anchor_left = 0.0
	svc.anchor_right = 0.30
	svc.anchor_top = 0.0
	svc.anchor_bottom = 0.83
	svc.gui_input.connect(_on_mateo_drag)
	page.add_child(svc)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.32, 0.31)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	sv.add_child(env_node)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.look_at_from_position(Vector3(0, 1.04, 3.35), Vector3(0, 0.94, 0), Vector3.UP)
	sv.add_child(cam)

	var key_light := SpotLight3D.new()
	key_light.look_at_from_position(Vector3(1.6, 2.5, 2.3), Vector3(0, 1.08, 0), Vector3.UP)
	key_light.light_color = Color(1.0, 0.93, 0.82)
	key_light.light_energy = 7.2
	key_light.spot_range = 9.0
	key_light.spot_angle = 44.0
	sv.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-18, -142, 0)
	rim_light.light_color = Color(0.48, 0.76, 0.72)
	rim_light.light_energy = 2.0
	sv.add_child(rim_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(10, -52, 0)
	fill_light.light_color = Color(0.76, 0.58, 0.44)
	fill_light.light_energy = 0.65
	sv.add_child(fill_light)

	_mateo_pivot = Node3D.new()
	sv.add_child(_mateo_pivot)

	var mateo_packed: PackedScene = load("res://assets/models/mateo_character.glb")
	if mateo_packed:
		_mateo_pivot.add_child(mateo_packed.instantiate())

	# Sutil disco metálico en los pies
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.46
	cm.height = 0.025
	disc.mesh = cm
	disc.position = Vector3(0, -0.012, 0)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.08, 0.09, 0.09)
	dm.metallic = 0.80
	dm.roughness = 0.36
	disc.material_override = dm
	_mateo_pivot.add_child(disc)

	# Etiqueta discreta arriba de Mateo
	var name_lbl := Label.new()
	name_lbl.text = "MATEO REYES · GIRA 360°"
	name_lbl.anchor_left = 0.01
	name_lbl.anchor_right = 0.29
	name_lbl.anchor_top = 0.005
	name_lbl.anchor_bottom = 0.06
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", Color(0.74, 0.72, 0.66, 0.68))
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(name_lbl)

	# --- ABAJO-IZQUIERDA: ECG + estado + objetivo ---
	var lv := VBoxContainer.new()
	lv.anchor_left = 0.01
	lv.anchor_right = 0.29
	lv.anchor_top = 0.84
	lv.anchor_bottom = 0.995
	lv.add_theme_constant_override("separation", 3)
	page.add_child(lv)

	_ecg_canvas = Control.new()
	_ecg_canvas.custom_minimum_size = Vector2(0, 32)
	_ecg_canvas.draw.connect(_draw_ecg)
	lv.add_child(_ecg_canvas)

	_status_label = Label.new()
	_status_label.text = "ESTADO: ESTABLE  |  PULSO: 72 BPM"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.add_theme_color_override("font_color", Color(0.44, 0.86, 0.50))
	lv.add_child(_status_label)

	_objective_label = Label.new()
	_objective_label.text = "Pabellón Alpha — Planta 1"
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 11)
	_objective_label.add_theme_color_override("font_color", Color(0.76, 0.73, 0.66, 0.80))
	lv.add_child(_objective_label)

	# --- CENTRO/DERECHA: Maletín de aluminio abierto estilo RE4 Remake ---
	_grid_holder = Control.new()
	_grid_holder.anchor_left = 0.31
	_grid_holder.anchor_right = 0.988
	_grid_holder.anchor_top = 0.01
	_grid_holder.anchor_bottom = 0.77
	_grid_holder.draw.connect(_draw_attache_case)
	_grid_holder.resized.connect(_layout_case)
	_grid_holder.gui_input.connect(_on_case_input)
	page.add_child(_grid_holder)

	# Título + separador + descripción flotando debajo del maletín (como RE4R)
	var tv := VBoxContainer.new()
	tv.anchor_left = 0.34
	tv.anchor_right = 0.955
	tv.anchor_top = 0.785
	tv.anchor_bottom = 1.0
	tv.add_theme_constant_override("separation", 4)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(tv)

	_item_title = Label.new()
	_item_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_title.add_theme_font_size_override("font_size", 20)
	_item_title.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	tv.add_child(_item_title)

	var div_h := CenterContainer.new()
	div_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(div_h)
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(220, 1)
	div.color = Color(0.82, 0.78, 0.68, 0.36)
	div_h.add_child(div)

	_item_desc = Label.new()
	_item_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_desc.add_theme_font_size_override("font_size", 13)
	_item_desc.add_theme_color_override("font_color", Color(0.84, 0.82, 0.76, 0.92))
	tv.add_child(_item_desc)

	# Menú contextual flotante estilo RE4R
	_ctx_menu = PanelContainer.new()
	var cmsb := StyleBoxFlat.new()
	cmsb.bg_color = Color(0.025, 0.028, 0.028, 0.93)
	cmsb.border_color = Color(0.88, 0.85, 0.78, 0.42)
	cmsb.set_border_width_all(1)
	cmsb.border_width_left = 3
	cmsb.set_content_margin_all(4)
	_ctx_menu.add_theme_stylebox_override("panel", cmsb)
	_ctx_menu.visible = false
	_ctx_menu.z_index = 20
	_ctx_vbox = VBoxContainer.new()
	_ctx_vbox.add_theme_constant_override("separation", 2)
	_ctx_menu.add_child(_ctx_vbox)
	_grid_holder.add_child(_ctx_menu)

	return page

func _on_case_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_menu_open = false
		_place_menu()

func _layout_case() -> void:
	if _grid_holder == null:
		return
	var s := _grid_holder.size
	if s.x < 40 or s.y < 40:
		return
	_case_body = Rect2(6, 4, s.x - 12, s.y - 32)
	var avail := Vector2(_case_body.size.x - 42, _case_body.size.y - 44)
	_cell = floor(maxf(28.0, minf(avail.x / GRID_COLS, avail.y / GRID_ROWS)))
	var gs := Vector2(_cell * GRID_COLS, _cell * GRID_ROWS)
	_grid_rect = Rect2(
		Vector2(
			_case_body.position.x + (_case_body.size.x - gs.x) * 0.5,
			_case_body.position.y + 32 + (avail.y - gs.y) * 0.5
		),
		gs
	)
	_place_item_buttons()
	_grid_holder.queue_redraw()

func _draw_attache_case() -> void:
	var s := _grid_holder.size
	var body := _case_body
	if body.size.x <= 20:
		return

	# Cierres metálicos superiores (como bisagras/pestillos del maletín RE4R)
	for frac in [0.22, 0.78]:
		var latch := Rect2(body.position.x + body.size.x * frac - 26, body.position.y - 4, 52, 8)
		_grid_holder.draw_rect(latch, Color(0.56, 0.57, 0.56, 0.96), true)
		_grid_holder.draw_rect(latch, Color(0.10, 0.10, 0.10, 0.8), false, 1.0)

	# Asa inferior moldeada
	var hw := s.x * 0.25
	var handle := Rect2(s.x * 0.5 - hw * 0.5, body.end.y - 5, hw, 28)
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.055, 0.058, 0.058)
	hsb.border_color = Color(0.46, 0.47, 0.46)
	hsb.set_border_width_all(3)
	hsb.set_corner_radius_all(8)
	_grid_holder.draw_style_box(hsb, handle)
	_grid_holder.draw_rect(Rect2(handle.position + Vector2(12, 9), handle.size - Vector2(24, 15)), Color(0.008, 0.01, 0.011, 0.96), true)

	# Sombra proyectada
	_grid_holder.draw_rect(Rect2(body.position + Vector2(6, 10), body.size), Color(0, 0, 0, 0.52), true)

	# Carcasa exterior de aluminio cepillado
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.10, 0.105, 0.105)
	osb.border_color = Color(0.62, 0.63, 0.62)
	osb.set_border_width_all(5)
	osb.set_corner_radius_all(10)
	_grid_holder.draw_style_box(osb, body)

	# Bisel especular en borde superior e izquierdo (brillo metálico)
	_grid_holder.draw_line(body.position + Vector2(12, 2), Vector2(body.end.x - 12, body.position.y + 2), Color(0.95, 0.96, 0.95, 0.72), 2.0)
	_grid_holder.draw_line(body.position + Vector2(2, 12), Vector2(body.position.x + 2, body.end.y - 12), Color(0.86, 0.87, 0.86, 0.42), 2.0)
	_grid_holder.draw_line(Vector2(body.position.x + 12, body.end.y - 2), Vector2(body.end.x - 12, body.end.y - 2), Color(0.0, 0.0, 0.0, 0.72), 2.0)

	# Interior oscuro acolchado
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.020, 0.022, 0.023)
	isb.border_color = Color(0.0, 0.0, 0.0)
	isb.set_border_width_all(2)
	isb.set_corner_radius_all(4)
	var inner := Rect2(body.position + Vector2(10, 10), body.size - Vector2(20, 20))
	_grid_holder.draw_style_box(isb, inner)

	# Cabecera "ITEMS" al estilo RE4R
	var font := ThemeDB.fallback_font
	var title := "OBJETOS"
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_grid_holder.draw_string(font, Vector2(s.x * 0.5 - tw * 0.5, body.position.y + 25), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.86, 0.85, 0.80, 0.92))
	_grid_holder.draw_line(Vector2(inner.position.x + 14, body.position.y + 30), Vector2(inner.end.x - 14, body.position.y + 30), Color(0.62, 0.62, 0.58, 0.28), 1.0)

	# Casillas empotradas con micro-bisel
	for r in range(GRID_ROWS):
		for c in range(GRID_COLS):
			var cr := Rect2(_grid_rect.position + Vector2(c * _cell, r * _cell), Vector2(_cell, _cell)).grow(-1.5)
			_grid_holder.draw_rect(cr, Color(0.072, 0.078, 0.080, 0.96), true)
			_grid_holder.draw_line(cr.position, Vector2(cr.end.x, cr.position.y), Color(0.24, 0.26, 0.26, 0.52), 1.0)
			_grid_holder.draw_line(cr.position, Vector2(cr.position.x, cr.end.y), Color(0.18, 0.20, 0.20, 0.44), 1.0)
			_grid_holder.draw_line(Vector2(cr.position.x, cr.end.y), cr.end, Color(0.01, 0.01, 0.01, 0.72), 1.0)

	# Remaches de esquina metálicos
	for p in [Vector2(10, 10), Vector2(body.size.x - 10, 10), Vector2(10, body.size.y - 10), Vector2(body.size.x - 10, body.size.y - 10)]:
		_grid_holder.draw_circle(body.position + p, 3.6, Color(0.64, 0.65, 0.64))
		_grid_holder.draw_circle(body.position + p - Vector2(1.0, 1.0), 1.4, Color(0.96, 0.96, 0.96, 0.75))

	# Brillo diagonal sutil sobre el interior del maletín
	var gl := PackedVector2Array([
		inner.position,
		inner.position + Vector2(inner.size.x * 0.40, 0),
		inner.position + Vector2(inner.size.x * 0.14, inner.size.y),
		inner.position + Vector2(0, inner.size.y)
	])
	_grid_holder.draw_polygon(gl, PackedColorArray([
		Color(1, 1, 1, 0.045),
		Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.020)
	]))

func _cat_color(id: String) -> Color:
	if id.begins_with("key_"):
		return Color(0.24, 0.19, 0.09, 0.92)
	if id == "flashlight" or id == "radio":
		return Color(0.11, 0.15, 0.18, 0.92)
	return Color(0.18, 0.12, 0.11, 0.92)

func _build_item_buttons() -> void:
	for ch in _grid_holder.get_children():
		if ch != _ctx_menu:
			ch.queue_free()
	_item_btns.clear()

	for it in _items_data:
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		var id: String = it["id"]

		var tex := TextureRect.new()
		var rp := "res://assets/icons/items/r_%s.png" % id
		tex.texture = load(rp) if ResourceLoader.exists(rp) else load(it["icon"])
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.offset_left = 4
		tex.offset_top = 4
		tex.offset_right = -4
		tex.offset_bottom = -4
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tex)

		# Indicador pequeño de estado equipado/llave (estilo RE4R esquina superior/inferior)
		if id == "flashlight" and _flashlight_is_on:
			var badge := Label.new()
			badge.text = "ON"
			badge.anchor_left = 1.0
			badge.anchor_right = 1.0
			badge.anchor_top = 1.0
			badge.anchor_bottom = 1.0
			badge.offset_left = -28
			badge.offset_top = -18
			badge.offset_right = -4
			badge.offset_bottom = -2
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			badge.add_theme_font_size_override("font_size", 10)
			badge.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(badge)
		elif id.begins_with("key_"):
			var dot := ColorRect.new()
			dot.color = Color(0.95, 0.78, 0.34, 0.92)
			dot.position = Vector2(5, 5)
			dot.size = Vector2(6, 6)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(dot)

		btn.pressed.connect(func():
			_selected_item_id = id
			_menu_open = true
			_restyle_items()
			_update_inspector()
		)
		_grid_holder.add_child(btn)
		_item_btns[id] = btn

	_grid_holder.move_child(_ctx_menu, _grid_holder.get_child_count() - 1)
	_restyle_items()
	_place_item_buttons()

func _restyle_items() -> void:
	_sel_style = null
	for it in _items_data:
		var btn: Button = _item_btns.get(it["id"])
		if btn == null:
			continue
		var is_sel: bool = (it["id"] == _selected_item_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = _cat_color(it["id"]).lightened(0.22) if is_sel else _cat_color(it["id"])
		sb.border_color = Color(0.98, 0.94, 0.84, 1.0) if is_sel else Color(0.32, 0.33, 0.32, 0.55)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.set_corner_radius_all(2)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		if is_sel:
			_sel_style = sb

func _place_item_buttons() -> void:
	for it in _items_data:
		var btn: Button = _item_btns.get(it["id"])
		if btn == null:
			continue
		btn.position = _grid_rect.position + Vector2(it["gx"] * _cell, it["gy"] * _cell) + Vector2(2, 2)
		btn.size = Vector2(it["gw"] * _cell, it["gh"] * _cell) - Vector2(4, 4)
	_place_menu()

func _place_menu() -> void:
	if _ctx_menu == null:
		return
	_ctx_menu.visible = _menu_open and _item_btns.has(_selected_item_id)
	if not _ctx_menu.visible:
		return
	var btn: Button = _item_btns[_selected_item_id]
	_ctx_menu.reset_size()
	var w := maxf(_ctx_menu.size.x, 186.0)
	var px := btn.position.x + btn.size.x + 6
	if px + w > _grid_holder.size.x - 10:
		px = btn.position.x - w - 6
	px = clampf(px, 8.0, maxf(8.0, _grid_holder.size.x - w - 8.0))
	var py := clampf(btn.position.y, 38.0, maxf(38.0, _grid_holder.size.y - _ctx_menu.size.y - 36.0))
	_ctx_menu.position = Vector2(px, py)
	_ctx_menu.custom_minimum_size.x = w

func _rebuild_ctx_menu(it: Dictionary) -> void:
	for ch in _ctx_vbox.get_children():
		ch.queue_free()
	var act: String = it.get("action", "")
	var entries: Array = []
	if not act.is_empty():
		entries.append([act, "act"])
	entries.append(["Inspeccionar 3D", "inspect"])
	entries.append(["Cerrar", "close"])

	for i in range(entries.size()):
		var e: Array = entries[i]
		var b := Button.new()
		b.text = "  " + str(e[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(180, 34)
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
		var n := StyleBoxFlat.new()
		n.bg_color = Color(0.92, 0.90, 0.84, 0.24) if i == 0 else Color(0, 0, 0, 0)
		var h := StyleBoxFlat.new()
		h.bg_color = Color(0.95, 0.92, 0.84, 0.34)
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		b.add_theme_stylebox_override("focus", n)
		var kind: String = e[1]
		b.pressed.connect(func():
			if kind == "act":
				_on_item_action()
			elif kind == "inspect":
				_on_inspect_pressed()
			_menu_open = false
			_place_menu()
		)
		_ctx_vbox.add_child(b)

func _build_map_page() -> Control:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.045, 0.045, 0.94)
	sb.border_color = Color(0.62, 0.58, 0.50, 0.48)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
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
	lsb.bg_color = Color(0.042, 0.046, 0.046, 0.94)
	lsb.border_color = Color(0.55, 0.52, 0.46, 0.42)
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(4)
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
	if idx != 0:
		_menu_open = false
		_place_menu()
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == idx)
		var is_sel := (i == idx)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.92, 0.90, 0.84, 0.14) if is_sel else Color(0, 0, 0, 0)
		sb.border_color = Color(0.96, 0.92, 0.82, 0.95) if is_sel else Color(0.60, 0.58, 0.52, 0.0)
		sb.border_width_bottom = 2 if is_sel else 0
		var sbh := sb.duplicate()
		sbh.bg_color = Color(0.92, 0.90, 0.84, 0.10)
		_tab_buttons[i].add_theme_stylebox_override("normal", sb)
		_tab_buttons[i].add_theme_stylebox_override("hover", sbh)
		_tab_buttons[i].add_theme_stylebox_override("pressed", sbh)
		_tab_buttons[i].add_theme_stylebox_override("focus", sb)
		_tab_buttons[i].add_theme_color_override("font_color", Color(0.98, 0.96, 0.90) if is_sel else Color(0.72, 0.70, 0.65, 0.72))
		_tab_buttons[i].add_theme_font_size_override("font_size", 14)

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
			_mateo_rot_y += delta * 0.18
		_mateo_pivot.rotation.y = _mateo_rot_y
		_mateo_pivot.position.y = sin(Time.get_ticks_msec() * 0.0022) * 0.008
	if _sel_style:
		_sel_style.border_color = Color(0.98, 0.92, 0.76, 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.006))
	if _ecg_canvas and _current_tab == 0:
		_ecg_canvas.queue_redraw()

func _draw_ecg() -> void:
	var s := _ecg_canvas.size
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.018, 0.032, 0.025, 0.90), true)
	_ecg_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.32, 0.48, 0.36, 0.38), false, 1.0)
	var col := Color(0.94, 0.48, 0.20, 0.95) if _otherworld_active else Color(0.34, 0.88, 0.48, 0.92)
	var pts := PackedVector2Array()
	var t := Time.get_ticks_msec() * 0.001 * (1.8 if _otherworld_active else 1.0)
	var steps := 64
	for i in range(steps):
		var nx := float(i) / float(steps - 1)
		var ph := fposmod(nx * 2.2 - t, 1.0)
		var y_off := 0.0
		if ph > 0.42 and ph < 0.46:
			y_off = -4.0
		elif ph >= 0.46 and ph < 0.50:
			y_off = 10.0
		elif ph >= 0.50 and ph < 0.54:
			y_off = -12.0
		elif ph >= 0.54 and ph < 0.59:
			y_off = 5.0
		pts.append(Vector2(nx * s.x, s.y * 0.52 + y_off))
	_ecg_canvas.draw_polyline(pts, col, 2.0)

func refresh_inventory(state: Dictionary) -> void:
	_last_state = state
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
			"action": "Apagar linterna" if _flashlight_is_on else "Encender linterna"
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
			"action": "Abrir mapa"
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

	if _get_selected_item().is_empty() and not _items_data.is_empty():
		_selected_item_id = _items_data[0]["id"]

	_build_item_buttons()
	_layout_case()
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
	_rebuild_ctx_menu(it)
	_place_menu()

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
	_menu_open = false
	visible = true
	refresh_inventory(state)
	_select_tab(0)

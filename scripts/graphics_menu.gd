extends PanelContainer
class_name GraphicsMenuPanel

signal closed

@export var embedded_mode: bool = false

var _btn_preset: Button
var _btn_rt: Button
var _btn_res: Button
var _btn_shadows: Button
var _btn_msaa: Button
var _btn_bloom: Button
var _btn_post: Button
var _btn_particles: Button
var _btn_fps: Button
var _close_btn: Button

const PRESET_NAMES := ["BAJO", "MEDIO", "ALTO", "ULTRA (PC)"]
const RT_NAMES := ["DESACTIVADO", "MEDIO (POM)", "ALTO (RT + POM)"]
const RES_VALUES := [0.70, 0.85, 1.0, 1.15]
const RES_NAMES := ["70%", "85%", "100%", "115%"]
const SHADOW_NAMES := ["DESACTIVADAS", "MEDIAS", "ALTAS"]
const MSAA_NAMES := ["OFF", "2x MSAA", "4x MSAA"]
const POST_NAMES := ["BAJO", "MEDIO", "CINEMÁTICO"]
const PARTICLE_NAMES := ["BAJO", "MEDIO", "ALTO"]

func _ready() -> void:
	if not embedded_mode:
		set_anchors_preset(Control.PRESET_CENTER)
		offset_left = -320
		offset_top = -235
		offset_right = 320
		offset_bottom = 235

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.05, 0.048, 0.94 if not embedded_mode else 0.72)
	sb.border_color = Color(0.68, 0.58, 0.42, 0.72 if not embedded_mode else 0.35)
	sb.set_border_width_all(2 if not embedded_mode else 1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(20)
	add_theme_stylebox_override("panel", sb)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	add_child(root)

	if not embedded_mode:
		var title := Label.new()
		title.text = "OPCIONES DE GRÁFICOS"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 20)
		title.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
		root.add_child(title)

		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 1)
		sep.color = Color(0.75, 0.68, 0.56, 0.30)
		root.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	_btn_preset = _add_row(list, "Calidad General", _cycle_preset)
	_btn_rt = _add_row(list, "Trazado de Rayos (Reflejos + Relieve POM)", _cycle_rt)
	_btn_res = _add_row(list, "Escala de Resolución 3D", _cycle_res)
	_btn_shadows = _add_row(list, "Sombras Dinámicas", _cycle_shadows)
	_btn_msaa = _add_row(list, "Antialiasing (MSAA)", _cycle_msaa)
	_btn_bloom = _add_row(list, "Brillo Cinemático (Bloom)", _toggle_bloom)
	_btn_post = _add_row(list, "Post-Procesado y Grano", _cycle_post)
	_btn_particles = _add_row(list, "Densidad de Niebla / Ceniza", _cycle_particles)
	_btn_fps = _add_row(list, "Contador de FPS", _toggle_fps)

	if not embedded_mode:
		_close_btn = Button.new()
		_close_btn.text = "APLICAR Y VOLVER"
		_close_btn.custom_minimum_size = Vector2(220, 40)
		_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_style_btn(_close_btn, Color(0.24, 0.14, 0.12, 0.85))
		_close_btn.pressed.connect(func():
			visible = false
			closed.emit()
		)
		root.add_child(_close_btn)

	_refresh_labels()

func _style_btn(btn: Button, bg := Color(0.11, 0.12, 0.11, 0.82)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.72, 0.67, 0.58, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(0.28, 0.23, 0.17, 0.90)
	btn.add_theme_stylebox_override("pressed", sbp)
	btn.add_theme_stylebox_override("hover", sbp)
	btn.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	btn.add_theme_font_size_override("font_size", 14)

func _add_row(parent: VBoxContainer, label_text: String, cb: Callable) -> Button:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.86, 0.83, 0.76))
	row.add_child(lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(185, 34)
	_style_btn(btn)
	btn.pressed.connect(cb)
	row.add_child(btn)
	return btn

func _refresh_labels() -> void:
	_btn_preset.text = PRESET_NAMES[clampi(GraphicsSettings.preset, 0, PRESET_NAMES.size() - 1)]
	_btn_rt.text = RT_NAMES[clampi(GraphicsSettings.ray_tracing_level, 0, RT_NAMES.size() - 1)]
	var r_idx := 2
	for i in range(RES_VALUES.size()):
		if absf(GraphicsSettings.resolution_scale - RES_VALUES[i]) < 0.03:
			r_idx = i
			break
	_btn_res.text = RES_NAMES[r_idx]
	_btn_shadows.text = SHADOW_NAMES[clampi(GraphicsSettings.shadow_quality, 0, SHADOW_NAMES.size() - 1)]
	_btn_msaa.text = MSAA_NAMES[clampi(GraphicsSettings.msaa_level, 0, MSAA_NAMES.size() - 1)]
	_btn_bloom.text = "ACTIVADO" if GraphicsSettings.bloom_enabled else "DESACTIVADO"
	_btn_post.text = POST_NAMES[clampi(GraphicsSettings.post_process_level, 0, POST_NAMES.size() - 1)]
	_btn_particles.text = PARTICLE_NAMES[clampi(GraphicsSettings.particles_level, 0, PARTICLE_NAMES.size() - 1)]
	_btn_fps.text = "ACTIVADO" if GraphicsSettings.show_fps else "DESACTIVADO"

func _cycle_preset() -> void:
	GraphicsSettings.apply_preset((GraphicsSettings.preset + 1) % PRESET_NAMES.size())
	_refresh_labels()

func _cycle_rt() -> void:
	GraphicsSettings.ray_tracing_level = (GraphicsSettings.ray_tracing_level + 1) % RT_NAMES.size()
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _cycle_res() -> void:
	var idx := 2
	for i in range(RES_VALUES.size()):
		if absf(GraphicsSettings.resolution_scale - RES_VALUES[i]) < 0.03:
			idx = i
			break
	GraphicsSettings.resolution_scale = RES_VALUES[(idx + 1) % RES_VALUES.size()]
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _cycle_shadows() -> void:
	GraphicsSettings.shadow_quality = (GraphicsSettings.shadow_quality + 1) % SHADOW_NAMES.size()
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _cycle_msaa() -> void:
	GraphicsSettings.msaa_level = (GraphicsSettings.msaa_level + 1) % MSAA_NAMES.size()
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _toggle_bloom() -> void:
	GraphicsSettings.bloom_enabled = not GraphicsSettings.bloom_enabled
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _cycle_post() -> void:
	GraphicsSettings.post_process_level = (GraphicsSettings.post_process_level + 1) % POST_NAMES.size()
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _cycle_particles() -> void:
	GraphicsSettings.particles_level = (GraphicsSettings.particles_level + 1) % PARTICLE_NAMES.size()
	GraphicsSettings.notify_changed()
	_refresh_labels()

func _toggle_fps() -> void:
	GraphicsSettings.show_fps = not GraphicsSettings.show_fps
	GraphicsSettings.notify_changed()
	_refresh_labels()

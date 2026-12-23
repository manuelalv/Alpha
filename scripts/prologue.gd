extends Control

const SLIDES: Array[Dictionary] = [
	{
		"heading": "SANATORIO SANTA CLARA — 19 DE OCTUBRE",
		"body": "El sanatorio cerró hace tres años tras una evacuación que nadie quiso explicar.\n\nAyer apareció bajo mi puerta un talón de ingreso manchado de ceniza.\nEl nombre escrito en tinta roja era el de mi hermana: Clara Reyes — Expediente #407."
	},
	{
		"heading": "CINTA DE RADIO — FRECUENCIA 88.7",
		"body": "Junto al papel venía una grabación de estática.\nEntre el ruido metálico, su voz apenas lograba distinguirse:\n\n«Mateo... Pabellón Alpha... si la radio empieza a chillar, no te detengas.»"
	},
	{
		"heading": "CAPÍTULO 1 — PABELLÓN DE ADMISIÓN",
		"body": "Al cruzar la puerta principal, el cerrojo de acero se cerró detrás de mí.\nUna niebla espesa cubre el pasillo y el olor a óxido lo inunda todo.\n\nTengo que encontrar el registro de Clara y abrir la Reja Norte."
	}
]

var _slide_idx: int = 0
var _heading_lbl: Label
var _body_lbl: Label
var _hint_lbl: Label
var _fade_rect: ColorRect
var _transitioning: bool = false
var _siren: AudioStreamPlayer

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_ui()

	_siren = AudioStreamPlayer.new()
	_siren.stream = load("res://assets/audio/siren_distant.wav")
	_siren.volume_db = -14.0
	add_child(_siren)
	_siren.play()

	_show_slide(0)

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = load("res://assets/images/corridor.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.03, 0.035, 0.033, 0.80)
	add_child(tint)

	var grain := ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/horror_overlay.gdshader")
	mat.set_shader_parameter("grain_amount", 0.07)
	mat.set_shader_parameter("vignette_strength", 0.90)
	grain.material = mat
	add_child(grain)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(780, 0)
	box.add_theme_constant_override("separation", 20)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	_heading_lbl = Label.new()
	_heading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading_lbl.add_theme_font_size_override("font_size", 20)
	_heading_lbl.add_theme_color_override("font_color", Color(0.86, 0.30, 0.24, 0.95))
	box.add_child(_heading_lbl)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 21)
	_body_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82, 0.94))
	box.add_child(_body_lbl)

	# Botones inferiores: Continuar y Omitir
	_hint_lbl = Label.new()
	_hint_lbl.text = "Toca la pantalla para continuar"
	_hint_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_lbl.offset_left = -220
	_hint_lbl.offset_right = 220
	_hint_lbl.offset_top = -62
	_hint_lbl.offset_bottom = -28
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 15)
	_hint_lbl.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66, 0.75))
	add_child(_hint_lbl)

	var skip_btn := Button.new()
	skip_btn.text = "OMITIR ▸"
	skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_btn.offset_left = -132
	skip_btn.offset_top = 20
	skip_btn.offset_right = -24
	skip_btn.offset_bottom = 60
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.08, 0.62)
	sb.border_color = Color(0.76, 0.72, 0.62, 0.48)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	skip_btn.add_theme_stylebox_override("normal", sb)
	skip_btn.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78))
	skip_btn.pressed.connect(_finish_prologue)
	add_child(skip_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

func _show_slide(idx: int) -> void:
	_slide_idx = idx
	_heading_lbl.text = SLIDES[idx]["heading"]
	_body_lbl.text = SLIDES[idx]["body"]
	_heading_lbl.modulate.a = 0.0
	_body_lbl.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(_heading_lbl, "modulate:a", 1.0, 0.6)
	tw.tween_property(_body_lbl, "modulate:a", 1.0, 0.75)

func _gui_input(event: InputEvent) -> void:
	if _transitioning:
		return
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if pressed:
		_advance()

func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			_advance()
		elif event.keycode == KEY_ESCAPE:
			_finish_prologue()

func _advance() -> void:
	if _slide_idx + 1 < SLIDES.size():
		_transitioning = true
		var tw := create_tween()
		tw.tween_property(_fade_rect, "color:a", 1.0, 0.3)
		tw.tween_callback(func():
			_transitioning = false
			_show_slide(_slide_idx + 1)
		)
	else:
		_finish_prologue()

func _finish_prologue() -> void:
	if _transitioning:
		return
	_transitioning = true
	SceneLoader.transition_to(
		"res://scenes/world.tscn",
		"CAPÍTULO 1 — PABELLÓN DE ADMISIÓN",
		"«Revisa el escritorio de recepción para hallar pistas sobre Clara y busca las dos llaves maestras.»"
	)

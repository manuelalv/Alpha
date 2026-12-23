extends Control

var _target_path: String = ""
var _elapsed: float = 0.0
var _min_duration: float = 2.4
var _switching: bool = false

var _title_label: Label
var _quote_label: Label
var _status_label: Label
var _fade_rect: ColorRect
var _hum_audio: AudioStreamPlayer

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_target_path = SceneLoader.next_scene_path
	_build_ui()

	_hum_audio = AudioStreamPlayer.new()
	var s: AudioStream = load("res://assets/audio/ambient_drone.wav")
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hum_audio.stream = s
	_hum_audio.volume_db = -16.0
	add_child(_hum_audio)
	_hum_audio.play()

	if not _target_path.is_empty():
		ResourceLoader.load_threaded_request(_target_path)

	# Fade-in inicial desde negro
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.45)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.035, 0.038, 0.036, 1.0)
	add_child(bg)

	# Canvas animado (ceniza, emblema giratorio Silent Hill, onda de radio)
	var anim_canvas := Control.new()
	anim_canvas.set_script(load("res://scripts/loading_canvas.gd"))
	anim_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(anim_canvas)

	# Shader de grano + viñeta
	var grain := ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/horror_overlay.gdshader")
	mat.set_shader_parameter("grain_amount", 0.075)
	mat.set_shader_parameter("vignette_strength", 0.92)
	mat.set_shader_parameter("danger_pulse", 0.12)
	grain.material = mat
	add_child(grain)

	# Centro: título del capítulo y cita psicológica
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(720, 0)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = SceneLoader.loading_title
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", Color(0.84, 0.24, 0.20, 0.92))
	vbox.add_child(_title_label)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(180, 2)
	sep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.65, 0.58, 0.48, 0.35)
	vbox.add_child(sep)

	_quote_label = Label.new()
	_quote_label.text = SceneLoader.loading_quote
	_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote_label.add_theme_font_size_override("font_size", 18)
	_quote_label.add_theme_color_override("font_color", Color(0.86, 0.83, 0.76, 0.88))
	vbox.add_child(_quote_label)

	# Etiqueta parpadeante "CARGANDO..." abajo a la izquierda junto a la onda
	_status_label = Label.new()
	_status_label.text = "SINTONIZANDO..."
	_status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_status_label.offset_left = 46
	_status_label.offset_top = -110
	_status_label.offset_right = 320
	_status_label.offset_bottom = -82
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.72, 0.64, 0.78))
	add_child(_status_label)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

func _process(delta: float) -> void:
	_elapsed += delta
	var dots := ".".repeat(int(_elapsed * 2.5) % 4)
	_status_label.text = "CARGANDO" + dots
	_status_label.modulate.a = 0.55 + 0.45 * abs(sin(_elapsed * 3.0))

	if _switching or _target_path.is_empty():
		return

	var status := ResourceLoader.load_threaded_get_status(_target_path)
	if _elapsed >= _min_duration and (status == ResourceLoader.THREAD_LOAD_LOADED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE):
		_switching = true
		var packed: PackedScene = null
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			packed = ResourceLoader.load_threaded_get(_target_path)
		var tw := create_tween()
		tw.tween_property(_fade_rect, "color:a", 1.0, 0.45)
		tw.tween_callback(func():
			if packed != null:
				get_tree().change_scene_to_packed(packed)
			else:
				get_tree().change_scene_to_file(_target_path)
		)

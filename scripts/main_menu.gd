extends Control

@onready var version_label: Label = $BottomBar/VersionLabel
@onready var play_button: Button = $CenterPanel/VBox/PlayButton
@onready var graphics_button: Button = $CenterPanel/VBox/GraphicsButton
@onready var center_panel: CenterContainer = $CenterPanel
@onready var grain_overlay: ColorRect = $GrainOverlay

var _graphics_panel: GraphicsMenuPanel

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	version_label.text = "v%s — %s" % [VersionInfo.VERSION, VersionInfo.CODENAME]

	_style_menu_btn(play_button, true)
	_style_menu_btn(graphics_button, false)

	play_button.pressed.connect(_on_play_pressed)
	graphics_button.pressed.connect(_on_graphics_pressed)

	_graphics_panel = GraphicsMenuPanel.new()
	_graphics_panel.visible = false
	_graphics_panel.closed.connect(_on_graphics_closed)
	add_child(_graphics_panel)

	GraphicsSettings.settings_changed.connect(_apply_post_fx)
	_apply_post_fx()

func _style_menu_btn(btn: Button, primary: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.085, 0.08, 0.72) if primary else Color(0.06, 0.065, 0.062, 0.62)
	sb.border_color = Color(0.80, 0.74, 0.62, 0.58) if primary else Color(0.68, 0.64, 0.56, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.24, 0.14, 0.12, 0.85)
	sbh.border_color = Color(0.88, 0.34, 0.26, 0.80)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)

func _apply_post_fx() -> void:
	if grain_overlay and grain_overlay.material is ShaderMaterial:
		GraphicsSettings.apply_to_overlay(grain_overlay.material)

func _on_play_pressed() -> void:
	SceneLoader.transition_to(
		"res://scenes/intro_cinematic.tscn",
		"19 DE OCTUBRE — 03:17",
		"«En el silencio de la niebla, hasta los recuerdos dejan de esconderse.»"
	)

func _on_graphics_pressed() -> void:
	center_panel.visible = false
	_graphics_panel.visible = true

func _on_graphics_closed() -> void:
	center_panel.visible = true

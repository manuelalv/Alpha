extends Control

@onready var version_label: Label = $BottomBar/VersionLabel
@onready var play_button: Button = $CenterPanel/VBox/PlayButton

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	version_label.text = "v%s — %s" % [VersionInfo.VERSION, VersionInfo.CODENAME]
	play_button.pressed.connect(_on_play_pressed)

func _on_play_pressed() -> void:
	SceneLoader.transition_to(
		"res://scenes/prologue.tscn",
		"SANATORIO SANTA CLARA",
		"«La niebla no oculta lo que hay afuera... oculta lo que trajiste contigo.»"
	)

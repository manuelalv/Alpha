extends Control

@onready var version_label: Label = $BottomBar/VersionLabel
@onready var play_button: Button = $CenterPanel/VBox/PlayButton

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	version_label.text = "v%s — %s" % [VersionInfo.VERSION, VersionInfo.CODENAME]
	play_button.pressed.connect(_on_play_pressed)

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/world.tscn")

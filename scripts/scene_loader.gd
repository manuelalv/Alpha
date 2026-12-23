extends Node

const QUOTES: Array[String] = [
	"«La niebla no oculta lo que hay afuera... oculta lo que trajiste contigo.»",
	"«Cuando la radio de bolsillo comience a crepitar, ya no estás solo.»",
	"«Expediente #407 — Paciente trasladada al Ala Este tras la evacuación.»",
	"«Algunas puertas del Pabellón Alpha no se cerraron para protegerte, sino para contenerlo.»",
	"«No sigas la sirena. Sigue el silencio.»"
]

var next_scene_path: String = "res://scenes/world.tscn"
var loading_title: String = "PABELLÓN ALPHA"
var loading_quote: String = ""

func transition_to(scene_path: String, title := "PABELLÓN ALPHA", quote := "") -> void:
	next_scene_path = scene_path
	loading_title = title
	if quote.is_empty():
		loading_quote = QUOTES[randi() % QUOTES.size()]
	else:
		loading_quote = quote
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")

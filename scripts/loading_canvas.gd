extends Control

var _time: float = 0.0
var _motes: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(28):
		_motes.append({
			"x": randf(),
			"y": randf(),
			"r": randf_range(1.2, 3.0),
			"vx": randf_range(-0.015, 0.02),
			"vy": randf_range(0.02, 0.06),
			"a": randf_range(0.18, 0.55)
		})

func _process(delta: float) -> void:
	_time += delta
	for m in _motes:
		m["x"] = fposmod(m["x"] + m["vx"] * delta, 1.0)
		m["y"] = fposmod(m["y"] + m["vy"] * delta, 1.0)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y

	# Partículas de ceniza flotante
	for m in _motes:
		draw_circle(Vector2(m["x"] * w, m["y"] * h), m["r"], Color(0.84, 0.80, 0.74, m["a"]))

	# Emblema giratorio estilo Silent Hill (esquina inferior derecha)
	var center := Vector2(w - 92.0, h - 86.0)
	var pulse := 0.72 + 0.28 * sin(_time * 4.2)
	var red_col := Color(0.76, 0.16, 0.13, 0.82 * pulse)
	var amber_col := Color(0.84, 0.66, 0.36, 0.65 * pulse)

	# Aro exterior segmentado girando en sentido horario
	var outer_r := 34.0
	for i in range(3):
		var a0 := _time * 0.85 + i * (TAU / 3.0)
		draw_arc(center, outer_r, a0, a0 + 1.55, 24, red_col, 2.4)

	# Aro interior girando en sentido antihorario
	var inner_r := 22.0
	for i in range(4):
		var a1 := -_time * 1.45 + i * (TAU / 4.0)
		draw_arc(center, inner_r, a1, a1 + 0.95, 16, amber_col, 1.8)

	# Triángulo / sello interno
	var pts := PackedVector2Array()
	for i in range(4):
		var ang := _time * 0.55 + i * (TAU / 3.0)
		pts.append(center + Vector2(cos(ang), sin(ang)) * 12.0)
	draw_polyline(pts, red_col, 1.6)
	draw_circle(center, 3.2, Color(0.92, 0.25, 0.20, pulse))

	# Onda de estática de radio (parte inferior izquierda)
	var wave_x := 46.0
	var wave_y := h - 68.0
	var wave_w := 170.0
	var wave_pts := PackedVector2Array()
	for i in range(36):
		var t_norm := float(i) / 35.0
		var amp := sin(t_norm * PI) * (6.0 + 7.0 * abs(sin(_time * 6.5 + i * 0.7)))
		var jitter := sin(_time * 28.0 + i * 2.3) * amp
		wave_pts.append(Vector2(wave_x + t_norm * wave_w, wave_y + jitter))
	draw_polyline(wave_pts, Color(0.76, 0.72, 0.62, 0.52), 1.6)

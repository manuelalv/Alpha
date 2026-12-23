extends Control
class_name BuildingMapCanvas

var player_pos: Vector3 = Vector3(0, 0, 9.6)
var player_yaw: float = 0.0
var visited_rooms: Dictionary = {}
var owned_keys: Dictionary = {}
var doors_unlocked: Dictionary = {}
var clues_read: Dictionary = {}

var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func update_state(pos: Vector3, yaw: float, visited: Dictionary, keys: Dictionary, doors: Dictionary, clues: Dictionary) -> void:
	player_pos = pos
	player_yaw = yaw
	visited_rooms = visited
	owned_keys = keys
	doors_unlocked = doors
	clues_read = clues
	queue_redraw()

func _world_to_map(wx: float, wz: float, origin: Vector2, sc: float) -> Vector2:
	return origin + Vector2(wx * sc, (wz + 5.0) * sc)

func _draw_room(x1: float, z1: float, x2: float, z2: float, origin: Vector2, sc: float, fill: Color, border: Color, label: String, sub := "") -> void:
	var p1 := _world_to_map(x1, z1, origin, sc)
	var p2 := _world_to_map(x2, z2, origin, sc)
	var rect := Rect2(Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y)), Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y)))
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 2.2)
	if not label.is_empty():
		var cx := rect.position.x + rect.size.x * 0.5
		var cy := rect.position.y + rect.size.y * 0.5
		draw_string(_font, Vector2(cx - label.length() * 3.7, cy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.18, 0.16, 0.14, 0.95))
		if not sub.is_empty():
			draw_string(_font, Vector2(cx - sub.length() * 2.9, cy + 14), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.46, 0.16, 0.14, 0.88))

func _draw_door_mark(wx: float, wz: float, vertical: bool, origin: Vector2, sc: float, col: Color) -> void:
	var c := _world_to_map(wx, wz, origin, sc)
	if vertical:
		draw_line(c + Vector2(0, -8), c + Vector2(0, 8), col, 4.5)
	else:
		draw_line(c + Vector2(-8, 0), c + Vector2(8, 0), col, 4.5)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	# Plano arquitectónico envejecido estilo Silent Hill 2 a pantalla completa
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.82, 0.78, 0.69, 0.98), true)
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color(0.30, 0.26, 0.22, 0.68), false, 2.0)

	var grid_col := Color(0.55, 0.51, 0.43, 0.25)
	var gx := 28.0
	while gx < w - 12.0:
		draw_line(Vector2(gx, 10), Vector2(gx, h - 10), grid_col, 1.0)
		gx += 28.0
	var gy := 28.0
	while gy < h - 12.0:
		draw_line(Vector2(10, gy), Vector2(w - 10, gy), grid_col, 1.0)
		gy += 28.0

	draw_string(_font, Vector2(22, 32), "SANATORIO SANTA CLARA — PABELLÓN ALPHA (PLANTA 1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.16, 0.14, 0.12, 0.96))
	draw_string(_font, Vector2(22, 50), "PLANO ARQUITECTÓNICO DE INTERIORES  |  ESCALA 1:100", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.36, 0.32, 0.26, 0.88))

	var sc := minf((w - 180.0) / 23.5, (h - 110.0) / 38.0)
	var origin := Vector2(w * 0.46, h * 0.54)

	var col_visited := Color(0.91, 0.87, 0.79, 0.95)
	var col_unvisited := Color(0.69, 0.65, 0.57, 0.76)
	var col_otherworld := Color(0.79, 0.60, 0.53, 0.88) if visited_rooms.get("isolation", false) else col_unvisited
	var wall_col := Color(0.16, 0.14, 0.12, 0.96)
	var red_pen := Color(0.76, 0.13, 0.11, 0.94)
	var green_pen := Color(0.14, 0.48, 0.24, 0.94)
	var amber_pen := Color(0.72, 0.44, 0.10, 0.92)

	# Silueta exterior del edificio
	var outer_p1 := _world_to_map(-10.2, -22.8, origin, sc)
	var outer_p2 := _world_to_map(10.6, 12.8, origin, sc)
	draw_rect(Rect2(outer_p1, outer_p2 - outer_p1), Color(0.60, 0.56, 0.48, 0.22), true)
	draw_rect(Rect2(outer_p1, outer_p2 - outer_p1), Color(0.34, 0.30, 0.25, 0.58), false, 1.8)

	# 5 salas reales explorables 1:1
	_draw_room(-2.3, -22.1, 2.3, 12.1, origin, sc, col_visited, wall_col, "PASILLO", "RECEPCIÓN")
	_draw_room(2.3, 4.0, 9.2, 10.2, origin, sc, col_visited if visited_rooms.get("infirmary", false) else col_unvisited, wall_col, "ENFERMERÍA", "CASILLEROS")
	_draw_room(-9.3, -3.1, -2.3, 3.1, origin, sc, col_visited if visited_rooms.get("archives", false) else col_unvisited, wall_col, "ARCHIVOS", "CASILLEROS")
	_draw_room(-9.3, -13.5, -2.3, -7.3, origin, sc, col_visited if visited_rooms.get("room407", false) else col_unvisited, wall_col, "CUARTO 407", "CLARA REYES")
	_draw_room(2.3, -13.1, 9.8, -6.9, origin, sc, col_otherworld, wall_col, "AISLAMIENTO", "ALA ESTE")

	# Puertas reales interactivas marcadas en verde (accesible/abierta) o rojo (cerrada con llave)
	_draw_door_mark(2.3, 7.1, true, origin, sc, green_pen)  # Enfermería
	_draw_door_mark(-2.3, 0.0, true, origin, sc, green_pen) # Archivos
	_draw_door_mark(2.3, -10.0, true, origin, sc, amber_pen) # Aislamiento
	var r407_open: bool = doors_unlocked.get("room407", false) or owned_keys.get("key_407", false)
	_draw_door_mark(-2.3, -10.4, true, origin, sc, green_pen if r407_open else red_pen)

	# Reja Norte (salida)
	var both_master: bool = owned_keys.get("key_archives", false) and owned_keys.get("key_isolation", false)
	var g_l := _world_to_map(-2.2, -18.5, origin, sc)
	var g_r := _world_to_map(2.2, -18.5, origin, sc)
	var gate_col := green_pen if both_master else red_pen
	draw_line(g_l, g_r, gate_col, 4.0)
	draw_arc((g_l + g_r) * 0.5, 13.0, 0.0, TAU, 24, gate_col, 2.0)
	draw_string(_font, _world_to_map(2.8, -18.3, origin, sc), "REJA NORTE (LISTA)" if both_master else "REJA NORTE [2 LLAVES]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, gate_col)

	# Entrada Sur sellada
	var s_l := _world_to_map(-1.6, 12.1, origin, sc)
	var s_r := _world_to_map(1.6, 12.1, origin, sc)
	draw_line(s_l, s_r, red_pen, 3.5)
	draw_string(_font, _world_to_map(-2.2, 13.8, origin, sc), "ACCESO SUR (SELLADO)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, red_pen)

	# Marcas de llaves encontradas
	if owned_keys.get("key_407", false):
		var p := _world_to_map(8.4, 7.1, origin, sc)
		draw_string(_font, p + Vector2(-46, 22), "✓ Llave 407", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, green_pen)
	if owned_keys.get("key_archives", false):
		var p := _world_to_map(-8.4, -0.8, origin, sc)
		draw_string(_font, p + Vector2(6, 22), "✓ Llave Arch.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, green_pen)
	if owned_keys.get("key_isolation", false):
		var p := _world_to_map(5.6, -7.8, origin, sc)
		draw_string(_font, p + Vector2(-12, -14), "✓ Llave Aisl.", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, green_pen)

	# Posición actual de Mateo + cono de visión
	var p_map := _world_to_map(player_pos.x, player_pos.z, origin, sc)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw)).normalized()
	var right_v := Vector2(-fwd.y, fwd.x)

	var cone_pts := PackedVector2Array([
		p_map,
		p_map + fwd * 24.0 + right_v * 12.0,
		p_map + fwd * 24.0 - right_v * 12.0
	])
	draw_colored_polygon(cone_pts, Color(0.76, 0.16, 0.14, 0.30))

	var arrow_pts := PackedVector2Array([
		p_map + fwd * 10.0,
		p_map - fwd * 6.5 + right_v * 6.5,
		p_map - fwd * 2.5,
		p_map - fwd * 6.5 - right_v * 6.5
	])
	draw_colored_polygon(arrow_pts, red_pen)
	draw_circle(p_map, 3.0, Color(0.96, 0.94, 0.88))

	# Brújula y leyenda
	var comp := Vector2(w - 50.0, 48.0)
	draw_arc(comp, 18.0, 0.0, TAU, 24, wall_col, 1.5)
	draw_line(comp + Vector2(0, 14), comp + Vector2(0, -14), red_pen, 2.0)
	draw_string(_font, comp + Vector2(-4, -22), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, red_pen)

	var lx := w - 208.0
	var ly := h - 78.0
	draw_rect(Rect2(lx - 10, ly - 16, 198, 78), Color(0.86, 0.82, 0.74, 0.94), true)
	draw_rect(Rect2(lx - 10, ly - 16, 198, 78), wall_col, false, 1.2)
	draw_circle(Vector2(lx + 4, ly - 4), 4.0, red_pen)
	draw_string(_font, Vector2(lx + 14, ly), "Tu posición / Puerta cerrada", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)
	draw_circle(Vector2(lx + 4, ly + 15), 4.0, green_pen)
	draw_string(_font, Vector2(lx + 14, ly + 19), "Puerta abierta / Llave hallada", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)
	draw_rect(Rect2(lx, ly + 30, 10, 10), col_unvisited, true)
	draw_string(_font, Vector2(lx + 14, ly + 39), "Interior sin explorar", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)

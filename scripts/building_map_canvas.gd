extends Control
class_name BuildingMapCanvas

var player_pos: Vector3 = Vector3(0, 0, 9.6)
var player_yaw: float = 0.0
var visited_rooms: Dictionary = {"corridor": true, "archives": false, "isolation": false}
var has_key_archives: bool = false
var has_key_isolation: bool = false
var gate_unlocked: bool = false
var clues_read: Dictionary = {}

var _font: Font

func _ready() -> void:
	_font = ThemeDB.fallback_font
	custom_minimum_size = Vector2(560, 360)

func update_state(pos: Vector3, yaw: float, visited: Dictionary, k_arch: bool, k_iso: bool, unlocked: bool, clues: Dictionary) -> void:
	player_pos = pos
	player_yaw = yaw
	visited_rooms = visited
	has_key_archives = k_arch
	has_key_isolation = k_iso
	gate_unlocked = unlocked
	clues_read = clues
	queue_redraw()

func _world_to_map(wx: float, wz: float, origin: Vector2, sc: float) -> Vector2:
	# Mundo: X en [-10, +10.5], Z en [-22.5, +12.5] (Norte = -Z arriba)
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
		draw_string(_font, Vector2(cx - label.length() * 3.8, cy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.22, 0.20, 0.17, 0.92))
		if not sub.is_empty():
			draw_string(_font, Vector2(cx - sub.length() * 3.0, cy + 15), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.42, 0.16, 0.14, 0.85))

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	# Fondo de plano arquitectónico envejecido estilo Silent Hill 2
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.82, 0.78, 0.69, 0.96), true)
	draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color(0.32, 0.28, 0.23, 0.65), false, 2.0)

	# Cuadrícula tenue de plano técnico
	var grid_col := Color(0.55, 0.51, 0.43, 0.28)
	var gx := 28.0
	while gx < w - 12.0:
		draw_line(Vector2(gx, 10), Vector2(gx, h - 10), grid_col, 1.0)
		gx += 28.0
	var gy := 28.0
	while gy < h - 12.0:
		draw_line(Vector2(10, gy), Vector2(w - 10, gy), grid_col, 1.0)
		gy += 28.0

	# Encabezado del edificio (Plano arquitectónico)
	draw_string(_font, Vector2(20, 30), "SANATORIO SANTA CLARA — PABELLÓN ALPHA (PLANTA 1)", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.18, 0.16, 0.14, 0.95))
	draw_string(_font, Vector2(20, 47), "ESCALA 1:100  |  REGISTRO ARQUITECTÓNICO DE EVACUACIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.38, 0.34, 0.28, 0.85))

	# Escala dinámica centrada
	var sc := minf((w - 120.0) / 23.0, (h - 110.0) / 37.0)
	var origin := Vector2(w * 0.46, h * 0.54)

	var col_visited := Color(0.90, 0.86, 0.77, 0.92)
	var col_unvisited := Color(0.70, 0.66, 0.58, 0.72)
	var col_otherworld := Color(0.78, 0.60, 0.54, 0.85) if visited_rooms.get("isolation", false) else col_unvisited
	var wall_col := Color(0.18, 0.16, 0.14, 0.95)
	var red_pen := Color(0.74, 0.13, 0.11, 0.92)
	var green_pen := Color(0.16, 0.46, 0.24, 0.92)

	# 1. Silueta exterior del edificio (muros gruesos y anexos cerrados)
	var outer_p1 := _world_to_map(-10.2, -22.8, origin, sc)
	var outer_p2 := _world_to_map(10.6, 12.8, origin, sc)
	draw_rect(Rect2(outer_p1, outer_p2 - outer_p1), Color(0.62, 0.58, 0.50, 0.22), true)
	draw_rect(Rect2(outer_p1, outer_p2 - outer_p1), Color(0.35, 0.31, 0.26, 0.55), false, 1.5)

	# Anexos cerrados (contexto del edificio)
	_draw_room(-9.3, -17.5, -2.5, -4.0, origin, sc, Color(0.64, 0.60, 0.53, 0.42), Color(0.45, 0.40, 0.34, 0.5), "CUARTOS 401-406", "(SELLADOS)")
	_draw_room(2.5, 4.0, 9.8, 12.0, origin, sc, Color(0.64, 0.60, 0.53, 0.42), Color(0.45, 0.40, 0.34, 0.5), "ENFERMERÍA", "(BLOQUEADA)")

	# 2. Salas jugables exactas 1:1
	_draw_room(-2.3, -22.1, 2.3, 12.1, origin, sc, col_visited, wall_col, "PASILLO", "CENTRAL")
	_draw_room(-9.3, -3.1, -2.3, 3.1, origin, sc, col_visited if visited_rooms.get("archives", false) else col_unvisited, wall_col, "ARCHIVOS", "CASILLEROS #1-3")
	_draw_room(2.3, -13.1, 9.8, -6.9, origin, sc, col_otherworld, wall_col, "AISLAMIENTO", "ALA ESTE")

	# Borrar línea de puerta en las aberturas reales (Archivos y Aislamiento)
	var door_arch_a := _world_to_map(-2.3, -1.9, origin, sc)
	var door_arch_b := _world_to_map(-2.3, 1.9, origin, sc)
	draw_line(door_arch_a, door_arch_b, col_visited, 3.5)

	var door_iso_a := _world_to_map(2.3, -11.9, origin, sc)
	var door_iso_b := _world_to_map(2.3, -8.1, origin, sc)
	draw_line(door_iso_a, door_iso_b, col_visited, 3.5)

	# 3. Anotaciones con bolígrafo rojo estilo Silent Hill 2
	# Reja Norte (círculo rojo + línea doble)
	var g_l := _world_to_map(-2.2, -18.5, origin, sc)
	var g_r := _world_to_map(2.2, -18.5, origin, sc)
	var gate_col := green_pen if gate_unlocked else red_pen
	draw_line(g_l, g_r, gate_col, 4.0)
	draw_arc((g_l + g_r) * 0.5, 14.0, 0.0, TAU, 24, gate_col, 2.0)
	draw_string(_font, _world_to_map(2.8, -18.3, origin, sc), "REJA NORTE (PATIO)" if gate_unlocked else "REJA NORTE [2 LLAVES]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, gate_col)

	# Entrada Sur sellada
	var s_l := _world_to_map(-1.6, 12.1, origin, sc)
	var s_r := _world_to_map(1.6, 12.1, origin, sc)
	draw_line(s_l, s_r, red_pen, 3.5)
	draw_string(_font, _world_to_map(-2.2, 13.8, origin, sc), "ENTRADA SUR (CERRADA)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, red_pen)

	# Recepción (#407)
	var rec_p := _world_to_map(-1.35, 7.2, origin, sc)
	draw_circle(rec_p, 4.5, green_pen if clues_read.get("note_reception", false) else red_pen)
	draw_string(_font, rec_p + Vector2(-78, 4), "Recepción", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.22, 0.18, 0.15))

	# Marcas de llaves encontradas (bolígrafo rojo/verde)
	if has_key_archives:
		var ka := _world_to_map(-8.6, -0.8, origin, sc)
		draw_circle(ka, 5.0, green_pen)
		draw_string(_font, ka + Vector2(7, 4), "✓ Llave", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, green_pen)
	if has_key_isolation:
		var ki := _world_to_map(5.6, -7.8, origin, sc)
		draw_circle(ki, 5.0, green_pen)
		draw_string(_font, ki + Vector2(7, 4), "✓ Llave", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, green_pen)

	# 4. Posición actual de Mateo + cono de dirección en vivo
	var p_map := _world_to_map(player_pos.x, player_pos.z, origin, sc)
	# En Godot forward = (-sin(yaw), -cos(yaw)) en XZ
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw)).normalized()
	var right_v := Vector2(-fwd.y, fwd.x)

	# Cono de visión tenue
	var cone_pts := PackedVector2Array([
		p_map,
		p_map + fwd * 22.0 + right_v * 11.0,
		p_map + fwd * 22.0 - right_v * 11.0
	])
	draw_colored_polygon(cone_pts, Color(0.76, 0.16, 0.14, 0.28))

	# Flecha del jugador
	var arrow_pts := PackedVector2Array([
		p_map + fwd * 9.5,
		p_map - fwd * 6.0 + right_v * 6.0,
		p_map - fwd * 2.5,
		p_map - fwd * 6.0 - right_v * 6.0
	])
	draw_colored_polygon(arrow_pts, red_pen)
	draw_circle(p_map, 3.0, Color(0.96, 0.94, 0.88))

	# 5. Rosa de los vientos (arriba derecha) + Leyenda (abajo derecha)
	var comp := Vector2(w - 46.0, 44.0)
	draw_arc(comp, 18.0, 0.0, TAU, 24, wall_col, 1.5)
	draw_line(comp + Vector2(0, 14), comp + Vector2(0, -14), red_pen, 2.0)
	draw_string(_font, comp + Vector2(-4, -22), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, red_pen)

	var lx := w - 188.0
	var ly := h - 68.0
	draw_rect(Rect2(lx - 8, ly - 16, 180, 68), Color(0.86, 0.82, 0.74, 0.9), true)
	draw_rect(Rect2(lx - 8, ly - 16, 180, 68), wall_col, false, 1.2)
	draw_circle(Vector2(lx + 4, ly - 4), 4.0, red_pen)
	draw_string(_font, Vector2(lx + 14, ly), "Tu posición / Bloqueado", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)
	draw_circle(Vector2(lx + 4, ly + 14), 4.0, green_pen)
	draw_string(_font, Vector2(lx + 14, ly + 18), "Registrado / Desbloqueado", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)
	draw_rect(Rect2(lx, ly + 28, 10, 10), col_unvisited, true)
	draw_string(_font, Vector2(lx + 14, ly + 37), "Zona sin explorar", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, wall_col)

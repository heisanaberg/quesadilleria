extends Node2D
## Fondos dibujados con polígonos planos (sin arte).
## kind: order | grill | build | serve_back | serve_front

const W := 1280.0
const H := 656.0
const INK := Color(0.2, 0.12, 0.06)

var kind := "order"


func _draw() -> void:
	match kind:
		"order":
			_order()
		"grill":
			_grill()
		"build":
			_build()
		"serve_back":
			_serve_back()
		"serve_front":
			_serve_front()


func _txt(pos: Vector2, s: String, size: int = 14, col: Color = INK, width: float = -1.0) -> void:
	draw_string(ThemeDB.fallback_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT if width < 0.0 else HORIZONTAL_ALIGNMENT_CENTER, width, size, col)


func _checker(rect: Rect2, tile: float, c1: Color, c2: Color) -> void:
	var cols := int(ceil(rect.size.x / tile))
	var rows := int(ceil(rect.size.y / tile))
	for ry in rows:
		for cx in cols:
			var tr := Rect2(rect.position + Vector2(cx * tile, ry * tile), Vector2(tile, tile)).intersection(rect)
			draw_rect(tr, c1 if (ry + cx) % 2 == 0 else c2)


func _rrect(rect: Rect2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var centers := [
		Vector2(rect.end.x - rad, rect.position.y + rad), Vector2(rect.end.x - rad, rect.end.y - rad),
		Vector2(rect.position.x + rad, rect.end.y - rad), Vector2(rect.position.x + rad, rect.position.y + rad),
	]
	for ci in 4:
		for k in 7:
			var a := -PI / 2.0 + ci * PI / 2.0 + k * (PI / 2.0) / 6.0
			pts.append((centers[ci] as Vector2) + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)


# ------------------------------------------------------------ Comanda
func _order() -> void:
	draw_rect(Rect2(0, 0, W, 330), Color(0.96, 0.84, 0.66))
	draw_rect(Rect2(0, 250, W, 80), Color(0.38, 0.58, 0.42))
	draw_rect(Rect2(0, 244, W, 8), Color(0.55, 0.36, 0.2))
	# riel de tickets
	draw_rect(Rect2(0, 0, 410, 14), Color(0.3, 0.3, 0.33))
	# pizarras de menú
	for k in 2:
		var x := 440.0 + k * 150.0
		draw_rect(Rect2(x, 30, 130, 100), Color(0.4, 0.25, 0.12))
		draw_rect(Rect2(x + 6, 36, 118, 88), Color(0.98, 0.82, 0.3))
		_txt(Vector2(x + 6, 78), "[PLACEHOLDER:", 12, INK, 118.0)
		_txt(Vector2(x + 6, 94), "Menú]", 12, INK, 118.0)
	# mostrador
	draw_rect(Rect2(0, 326, 880, 22), Color(0.85, 0.7, 0.45))
	draw_rect(Rect2(0, 348, 880, 76), Color(0.3, 0.5, 0.34))
	for k in range(1, 8):
		draw_line(Vector2(k * 110.0, 354), Vector2(k * 110.0, 418), Color(0, 0, 0, 0.18), 3.0)
	# caja registradora
	draw_rect(Rect2(690, 282, 92, 44), Color(0.25, 0.25, 0.28))
	draw_rect(Rect2(700, 290, 42, 16), Color(0.5, 0.85, 0.9))
	draw_rect(Rect2(748, 290, 26, 28), Color(0.4, 0.4, 0.44))
	_txt(Vector2(690, 276), "[PLACEHOLDER: Caja]", 11, INK, 92.0)
	# piso
	_checker(Rect2(0, 424, W, H - 424), 46.0, Color(0.66, 0.82, 0.54), Color(0.58, 0.74, 0.46))
	# tapete
	draw_rect(Rect2(220, 484, 660, 150), Color(0.55, 0.15, 0.12))
	draw_rect(Rect2(232, 496, 636, 126), Color(0.42, 0.1, 0.1))
	# cartel OPEN
	draw_rect(Rect2(40, 568, 150, 60), Color(0.12, 0.3, 0.2))
	draw_rect(Rect2(40, 568, 150, 60), Color.WHITE, false, 3.0)
	_txt(Vector2(40, 610), "OPEN", 38, Color.WHITE, 150.0)


# ------------------------------------------------------------ Comal
func _grill() -> void:
	_checker(Rect2(0, 0, W, 360), 40.0, Color(0.92, 0.92, 0.88), Color(0.86, 0.86, 0.82))
	draw_rect(Rect2(0, 360, W, H - 360), Color(0.55, 0.57, 0.6))
	# campana
	draw_colored_polygon(PackedVector2Array([Vector2(330, 0), Vector2(1250, 0), Vector2(1200, 62), Vector2(380, 62)]), Color(0.45, 0.47, 0.5))
	_txt(Vector2(330, 40), "[PLACEHOLDER: Campana]", 13, Color.WHITE, 920.0)
	# comal
	_rrect(Rect2(305, 84, 935, 440), 40.0, Color(0.12, 0.12, 0.14))
	_rrect(Rect2(320, 98, 905, 412), 32.0, Color(0.24, 0.23, 0.24))
	_txt(Vector2(320, 120), "[PLACEHOLDER: Comal]", 13, Color(0.8, 0.8, 0.8), 905.0)
	# perillas
	for k in 4:
		var c := Vector2(430.0 + k * 230.0, 580)
		draw_circle(c, 22.0, Color(0.15, 0.15, 0.17))
		draw_circle(c, 15.0, Color(0.85, 0.25, 0.2))
		draw_line(c, c + Vector2(0, -13), Color.WHITE, 3.0)
	# panel de controles (izquierda)
	draw_rect(Rect2(0, 0, 295, H), Color(0.78, 0.7, 0.58))
	draw_rect(Rect2(292, 0, 6, H), Color(0.4, 0.3, 0.2))


# ------------------------------------------------------------ Barra de salsas
func _build() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.72, 0.52, 0.32))
	for k in range(1, 9):
		draw_line(Vector2(0, k * 74.0), Vector2(W, k * 74.0), Color(0, 0, 0, 0.12), 3.0)
	draw_rect(Rect2(0, 0, 410, H), Color(0.5, 0.36, 0.22))
	draw_rect(Rect2(860, 0, 420, H), Color(0.5, 0.36, 0.22))


# ------------------------------------------------------------ Entrega
func _serve_back() -> void:
	draw_rect(Rect2(0, 0, W, 330), Color(0.96, 0.84, 0.66))
	draw_rect(Rect2(0, 250, W, 80), Color(0.38, 0.58, 0.42))
	draw_rect(Rect2(0, 244, W, 8), Color(0.55, 0.36, 0.2))
	_checker(Rect2(0, 330, W, H - 330), 46.0, Color(0.66, 0.82, 0.54), Color(0.58, 0.74, 0.46))
	# ventana de pase
	draw_rect(Rect2(700, 40, 220, 120), Color(0.55, 0.36, 0.2))
	draw_rect(Rect2(710, 50, 200, 100), Color(0.7, 0.88, 0.96))
	_txt(Vector2(710, 106), "[PLACEHOLDER: Ventana]", 12, INK, 200.0)
	# panel izquierdo para las listas
	draw_rect(Rect2(0, 0, 630, H), Color(0.3, 0.2, 0.14))
	draw_rect(Rect2(630, 0, 6, H), Color(0.15, 0.1, 0.07))


func _serve_front() -> void:
	draw_rect(Rect2(636, 440, W - 636, 60), Color(0.85, 0.7, 0.45))
	draw_rect(Rect2(636, 500, W - 636, H - 500), Color(0.3, 0.5, 0.34))
	for k in range(1, 6):
		draw_line(Vector2(636.0 + k * 110.0, 510), Vector2(636.0 + k * 110.0, H - 8), Color(0, 0, 0, 0.18), 3.0)
	# campanita
	draw_circle(Vector2(1210, 436), 20.0, Color(0.9, 0.75, 0.2))
	draw_rect(Rect2(1190, 434, 40, 8), Color(0.7, 0.55, 0.1))

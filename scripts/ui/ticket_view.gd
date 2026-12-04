extends Node2D
## Ticket pequeño colgado en el riel de la comanda (64x92, origen arriba-izquierda).

var number := 0
var order: Dictionary = {}


func setup(n: int, o: Dictionary) -> void:
	number = n
	order = o
	queue_redraw()


func _draw() -> void:
	if order.is_empty():
		return
	var ink := Color(0.12, 0.08, 0.05)
	draw_rect(Rect2(3, 3, 64, 92), Color(0, 0, 0, 0.15))
	draw_rect(Rect2(0, 0, 64, 92), Color(1, 0.98, 0.88))
	draw_rect(Rect2(0, 0, 64, 92), ink, false, 2.0)
	draw_circle(Vector2(32, 6), 5.0, Color(0.85, 0.2, 0.2))
	draw_string(ThemeDB.fallback_font, Vector2(0, 30), "#%d" % number, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 18, ink)
	var tc: Color = GameManager.TORTILLAS[order["tortilla"]]["color"]
	draw_rect(Rect2(8, 38, 14, 14), tc)
	draw_rect(Rect2(8, 38, 14, 14), ink, false, 1.0)
	if order["cheese"]:
		draw_rect(Rect2(25, 38, 14, 14), GameManager.CHEESE["color"])
	draw_rect(Rect2(25, 38, 14, 14), ink, false, 1.0)
	if order["filling"] != "":
		draw_rect(Rect2(42, 38, 14, 14), GameManager.FILLINGS[order["filling"]]["color"])
	draw_rect(Rect2(42, 38, 14, 14), ink, false, 1.0)
	var tops: Array = order["toppings"]
	for i in tops.size():
		var c: Color = GameManager.TOPPINGS[tops[i]]["color"]
		var p := Vector2(14.0 + (i % 4) * 14.0, 64.0 + (i / 4) * 14.0)
		draw_circle(p, 5.0, c)
		draw_arc(p, 5.0, 0.0, TAU, 12, ink, 1.0)

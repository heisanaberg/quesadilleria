extends RefCounted
## Helpers para construir placeholders geométricos (sin arte).
## Uso: const Ph = preload("res://scripts/ui/ph.gd")

const INK := Color(0.12, 0.08, 0.05)


## Rectángulo de color plano con una etiqueta centrada. Ej: "[PLACEHOLDER: Cliente]".
static func box(text: String, color: Color, min_size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = min_size
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", INK)
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	r.add_child(l)
	return r


## Ticket de pedido: rectángulo crema con texto alineado arriba a la izquierda.
static func ticket(title: String, body: String, min_size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(1.0, 0.98, 0.85)
	r.custom_minimum_size = min_size
	var l := Label.new()
	l.text = "%s\n%s" % [title, body]
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.add_theme_color_override("font_color", INK)
	l.anchor_right = 1.0
	l.anchor_bottom = 1.0
	l.offset_left = 8.0
	l.offset_top = 8.0
	l.offset_right = -8.0
	l.offset_bottom = -8.0
	r.add_child(l)
	return r


static func label(text: String, font_size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	return l


static func button(text: String, min_size: Vector2 = Vector2(0, 36)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


## Botón con el color plano del ingrediente (esquinas redondeadas).
static func styled_button(text: String, color: Color, min_size: Vector2 = Vector2(0, 40), font_size: int = -1) -> Button:
	var b := button(text, min_size)
	if font_size > 0:
		b.add_theme_font_size_override("font_size", font_size)
	var states := {"normal": color, "hover": color.lightened(0.18), "pressed": color.darkened(0.2), "disabled": color.darkened(0.3)}
	for st: String in states:
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[st]
		sb.set_corner_radius_all(10)
		sb.set_border_width_all(2)
		sb.border_color = INK
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(fc, INK if color.get_luminance() > 0.45 else Color.WHITE)
	return b


## Área de contenido de una estación (debajo del título de fondo).
static func content(station: Control) -> Control:
	var c := Control.new()
	c.name = "Content"
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 20.0
	c.offset_top = 44.0
	c.offset_right = -20.0
	c.offset_bottom = -12.0
	station.add_child(c)
	return c


static func clear(node: Node) -> void:
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()

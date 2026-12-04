extends Control
## Estación 2 - Comal: la tortilla cae, se llena, se dobla y se cocina con humo y anillo de cocción.

const Ph = preload("res://scripts/ui/ph.gd")
const Decor = preload("res://scripts/ui/decor.gd")
const QView = preload("res://scripts/ui/quesadilla_view.gd")

const SLOT_POS := [Vector2(435, 290), Vector2(665, 290), Vector2(895, 290), Vector2(1125, 290)]

var selected := 0
var _world: Node2D
var _views: Array = []      ## QView por espacio
var _labels: Array = []
var _btns: Array = []
var _had: Array = []
var _last: Array = []
var _styled := -1
var _msg: Label


func _ready() -> void:
	var decor := Decor.new()
	decor.kind = "grill"
	add_child(decor)
	move_child(decor, 1)

	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	for i in GameManager.COMAL_SLOTS:
		var q := QView.new()
		q.name = "Quesadilla_%d" % (i + 1)
		q.position = SLOT_POS[i]
		q.show_ring = true
		q.steam_enabled = true
		_world.add_child(q)
		_views.append(q)
		_had.append(false)
		_last.append({})

		var lbl := Ph.label("", 15)
		lbl.name = "Label_%d" % (i + 1)
		lbl.position = (SLOT_POS[i] as Vector2) + Vector2(-113, 104)
		lbl.custom_minimum_size = Vector2(226, 0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color.WHITE)
		add_child(lbl)
		_labels.append(lbl)

		var b := Button.new()
		b.name = "Slot_%d" % (i + 1)
		b.flat = true
		b.position = (SLOT_POS[i] as Vector2) + Vector2(-110, -110)
		b.custom_minimum_size = Vector2(220, 230)
		b.size = Vector2(220, 230)
		b.pressed.connect(_select.bind(i))
		add_child(b)
		_btns.append(b)

	_build_controls()
	_refresh_styles()


func _build_controls() -> void:
	var content := Ph.content(self)
	var left := VBoxContainer.new()
	left.name = "Controls"
	left.custom_minimum_size = Vector2(262, 0)
	left.add_theme_constant_override("separation", 4)
	content.add_child(left)

	left.add_child(Ph.label("1) Tortilla", 16))
	for key: String in GameManager.TORTILLAS:
		var b := Ph.styled_button("[PLACEHOLDER: Tortilla %s]" % GameManager.TORTILLAS[key]["name"], GameManager.TORTILLAS[key]["color"], Vector2(0, 32), 13)
		b.pressed.connect(_on_tortilla.bind(key))
		left.add_child(b)

	left.add_child(Ph.label("2) Queso", 16))
	var cheese := Ph.styled_button("[PLACEHOLDER: Queso Oaxaca]", GameManager.CHEESE["color"], Vector2(0, 32), 13)
	cheese.pressed.connect(_on_cheese)
	left.add_child(cheese)

	left.add_child(Ph.label("3) Guisado", 16))
	for key: String in GameManager.FILLINGS:
		var b := Ph.styled_button("[PLACEHOLDER: %s]" % GameManager.FILLINGS[key]["name"], GameManager.FILLINGS[key]["color"].lightened(0.25), Vector2(0, 32), 13)
		b.pressed.connect(_on_filling.bind(key))
		left.add_child(b)

	left.add_child(Ph.label("4) Doblar y pasar", 16))
	var fold := Ph.styled_button("Doblar quesadilla", Color(0.98, 0.7, 0.3), Vector2(0, 32), 13)
	fold.pressed.connect(_on_fold)
	left.add_child(fold)
	var transfer := Ph.styled_button("Pasar a barra de salsas >>", Color(0.45, 0.8, 0.45), Vector2(0, 32), 13)
	transfer.pressed.connect(_on_transfer)
	left.add_child(transfer)
	var trash := Ph.styled_button("Tirar", Color(0.9, 0.4, 0.35), Vector2(0, 32), 13)
	trash.pressed.connect(_on_discard)
	left.add_child(trash)

	_msg = Ph.label("", 15)
	_msg.add_theme_color_override("font_color", Color(0.6, 0.1, 0.1))
	_msg.custom_minimum_size = Vector2(250, 0)
	left.add_child(_msg)


func _select(i: int) -> void:
	selected = i
	_say("")
	_refresh_styles()


func _refresh_styles() -> void:
	_styled = selected
	for i in _btns.size():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.06) if i == selected else Color(0, 0, 0, 0)
		sb.set_corner_radius_all(18)
		sb.set_border_width_all(5 if i == selected else 0)
		sb.border_color = Color(1.0, 0.9, 0.3)
		for st in ["normal", "hover", "pressed", "focus"]:
			(_btns[i] as Button).add_theme_stylebox_override(st, sb)


func _say(text: String) -> void:
	_msg.text = text


func _first_empty() -> int:
	for i in GameManager.COMAL_SLOTS:
		if GameManager.comal[i].is_empty():
			return i
	return -1


func _on_tortilla(type: String) -> void:
	var target := selected
	if not GameManager.comal[target].is_empty():
		target = _first_empty()
		if target < 0:
			_say("No hay espacios libres en el comal.")
			return
		_select(target)
	GameManager.comal_place_tortilla(target, type)
	_say("")


func _on_cheese() -> void:
	_say("" if GameManager.comal_add_cheese(selected) else "Necesitas una tortilla sin doblar y sin queso en el comal %d." % (selected + 1))


func _on_filling(key: String) -> void:
	_say("" if GameManager.comal_add_filling(selected, key) else "Necesitas una tortilla sin doblar y sin guisado en el comal %d." % (selected + 1))


func _on_fold() -> void:
	_say("" if GameManager.comal_fold(selected) else "Para doblar: tortilla con queso o guisado, sin doblar.")


func _on_transfer() -> void:
	_say("Enviada a la barra de salsas." if GameManager.comal_transfer(selected) else "Primero dobla la quesadilla del comal %d." % (selected + 1))


func _on_discard() -> void:
	GameManager.comal_discard(selected)
	_say("")


func _ghost(i: int) -> void:
	# Copia que vuela hacia arriba cuando la quesadilla sale del comal.
	var g := QView.new()
	g.position = SLOT_POS[i]
	_world.add_child(g)
	g.snap(_last[i])
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(g, "position:y", float((SLOT_POS[i] as Vector2).y) - 170.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(g, "modulate:a", 0.0, 0.5)
	tw.tween_property(g, "scale", Vector2(0.6, 0.6), 0.5)
	tw.chain().tween_callback(g.queue_free)


func _process(_delta: float) -> void:
	for i in GameManager.COMAL_SLOTS:
		var s: Dictionary = GameManager.comal[i]
		var q: QView = _views[i]
		var lbl: Label = _labels[i]
		if s.is_empty():
			if _had[i]:
				_had[i] = false
				_ghost(i)
			q.set_data({})
			lbl.text = "Comal %d\n(vacío)" % (i + 1)
			lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
			continue
		_had[i] = true
		_last[i] = s.duplicate(true)
		q.set_data(s)
		var t := float(s["cook_time"])
		var state := GameManager.cook_state(t)
		lbl.text = "Comal %d: %s\n%.1f s  ·  %s" % [i + 1, GameManager.cook_name(state), t, "Doblada" if s["folded"] else "Sin doblar"]
		var lc := Color(1.0, 0.95, 0.5)
		if state == GameManager.Cook.PERFECT:
			lc = Color(0.5, 1.0, 0.5)
		elif state == GameManager.Cook.BURNT:
			lc = Color(1.0, 0.45, 0.4)
		lbl.add_theme_color_override("font_color", lc)

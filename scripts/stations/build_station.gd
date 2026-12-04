extends Control
## Estación 3 - Barra de Salsas: agrega toppings (el orden importa).

const Ph = preload("res://scripts/ui/ph.gd")

var selected := -1
var _list: VBoxContainer
var _plate: Control
var _plate_label: Label
var _stack: Label


func _ready() -> void:
	var content := Ph.content(self)

	_list = VBoxContainer.new()
	_list.name = "GrilledList"
	_list.custom_minimum_size = Vector2(380, 0)
	_list.add_theme_constant_override("separation", 6)
	content.add_child(_list)

	var center := VBoxContainer.new()
	center.name = "PlateArea"
	center.position = Vector2(400, 0)
	center.custom_minimum_size = Vector2(440, 0)
	center.add_theme_constant_override("separation", 8)
	content.add_child(center)
	center.add_child(Ph.label("Plato", 20))
	_plate = Ph.box("", Color(0.8, 0.8, 0.8), Vector2(440, 260))
	_plate.name = "Plate"
	_plate_label = _plate.get_child(0)
	center.add_child(_plate)
	_stack = Ph.label("", 17)
	_stack.custom_minimum_size = Vector2(440, 0)
	center.add_child(_stack)

	var right := VBoxContainer.new()
	right.name = "Toppings"
	right.position = Vector2(860, 0)
	right.custom_minimum_size = Vector2(380, 0)
	right.add_theme_constant_override("separation", 6)
	content.add_child(right)
	right.add_child(Ph.label("Toppings (en el orden del ticket)", 18))
	for key: String in GameManager.TOPPINGS:
		var b := Ph.button("[PLACEHOLDER: %s]" % GameManager.TOPPINGS[key]["name"], Vector2(0, 46))
		b.pressed.connect(_on_topping.bind(key))
		right.add_child(b)
	var undo := Ph.button("Quitar último topping")
	undo.pressed.connect(_on_undo)
	right.add_child(undo)
	var done := Ph.button("Terminar y emplatar →", Vector2(0, 52))
	done.pressed.connect(_on_done)
	right.add_child(done)
	var trash := Ph.button("Tirar quesadilla")
	trash.pressed.connect(_on_trash)
	right.add_child(trash)

	GameManager.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	var n := GameManager.grilled.size()
	if n == 0:
		selected = -1
	elif selected < 0 or selected >= n:
		selected = 0

	Ph.clear(_list)
	_list.add_child(Ph.label("Quesadillas del comal", 20))
	if n == 0:
		_list.add_child(Ph.label("No hay quesadillas. Cocina una en el Comal y pásala aquí.", 16))
	for i in n:
		var q: Dictionary = GameManager.grilled[i]
		var prefix := "▶ " if i == selected else ""
		var b := Ph.button("%s#%d  %s" % [prefix, i + 1, GameManager.quesadilla_summary(q)], Vector2(0, 64))
		b.pressed.connect(_select.bind(i))
		_list.add_child(b)
	_refresh_plate()


func _select(i: int) -> void:
	selected = i
	_rebuild()


func _refresh_plate() -> void:
	if selected < 0:
		_plate.color = Color(0.8, 0.8, 0.8)
		_plate_label.text = "[PLACEHOLDER: Plato]\n(elige una quesadilla)"
		_stack.text = ""
		return
	var q: Dictionary = GameManager.grilled[selected]
	var state := GameManager.cook_state(float(q["cook_time"]))
	match state:
		GameManager.Cook.RAW:
			_plate.color = GameManager.TORTILLAS[q["tortilla"]]["color"]
		GameManager.Cook.PERFECT:
			_plate.color = Color(0.85, 0.6, 0.25)
		_:
			_plate.color = Color(0.13, 0.09, 0.07)
	_plate_label.add_theme_color_override("font_color", Color.WHITE if state == GameManager.Cook.BURNT else Ph.INK)
	_plate_label.text = "[PLACEHOLDER: Quesadilla en plato]\n%s · %s" % [
		GameManager.TORTILLAS[q["tortilla"]]["name"], GameManager.cook_name(state)]
	var tops: Array = q["toppings"]
	if tops.is_empty():
		_stack.text = "Capas: (ninguna)"
	else:
		var lines := PackedStringArray()
		for i in tops.size():
			lines.append("%d. %s" % [i + 1, GameManager.TOPPINGS[tops[i]]["name"]])
		_stack.text = "Capas (en orden):\n" + "\n".join(lines)


func _on_topping(key: String) -> void:
	GameManager.build_add_topping(selected, key)


func _on_undo() -> void:
	GameManager.build_remove_last(selected)


func _on_done() -> void:
	GameManager.build_plate(selected)


func _on_trash() -> void:
	GameManager.build_discard(selected)

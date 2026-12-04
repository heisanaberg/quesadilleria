extends Control
## Estación 3 - Barra de Salsas: los toppings aparecen sobre la quesadilla con animación.

const Ph = preload("res://scripts/ui/ph.gd")
const Decor = preload("res://scripts/ui/decor.gd")
const QView = preload("res://scripts/ui/quesadilla_view.gd")

const PLATE_POS := Vector2(645, 300)

var selected := -1
var _list: VBoxContainer
var _view: QView
var _world: Node2D
var _stack: Label
var _shown_uid := -1


func _ready() -> void:
	var decor := Decor.new()
	decor.kind = "build"
	add_child(decor)
	move_child(decor, 1)

	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_view = QView.new()
	_view.name = "Quesadilla"
	_view.r = 120.0
	_view.show_plate = true
	_view.position = PLATE_POS
	_world.add_child(_view)

	var content := Ph.content(self)
	_list = VBoxContainer.new()
	_list.name = "GrilledList"
	_list.custom_minimum_size = Vector2(360, 0)
	_list.add_theme_constant_override("separation", 6)
	content.add_child(_list)

	_stack = Ph.label("", 18)
	_stack.name = "Layers"
	_stack.position = Vector2(440, 450)
	_stack.custom_minimum_size = Vector2(380, 0)
	_stack.add_theme_color_override("font_color", Color.WHITE)
	content.add_child(_stack)

	var right := VBoxContainer.new()
	right.name = "Toppings"
	right.position = Vector2(860, 0)
	right.custom_minimum_size = Vector2(360, 0)
	right.add_theme_constant_override("separation", 6)
	content.add_child(right)
	right.add_child(Ph.label("Toppings (en el orden del ticket)", 18))
	for key: String in GameManager.TOPPINGS:
		var b := Ph.styled_button("[PLACEHOLDER: %s]" % GameManager.TOPPINGS[key]["name"], GameManager.TOPPINGS[key]["color"].lightened(0.1), Vector2(0, 50))
		b.pressed.connect(_on_topping.bind(key))
		right.add_child(b)
	var undo := Ph.styled_button("Quitar último topping", Color(0.95, 0.75, 0.45))
	undo.pressed.connect(_on_undo)
	right.add_child(undo)
	var done := Ph.styled_button("Terminar y emplatar >>", Color(0.45, 0.8, 0.45), Vector2(0, 56))
	done.pressed.connect(_on_done)
	right.add_child(done)
	var trash := Ph.styled_button("Tirar quesadilla", Color(0.9, 0.4, 0.35))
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
		var prefix := "> " if i == selected else ""
		var col := Color(1.0, 0.9, 0.5) if i == selected else Color(0.95, 0.9, 0.8)
		var b := Ph.styled_button("%s#%d  %s" % [prefix, i + 1, GameManager.quesadilla_summary(q)], col, Vector2(0, 64))
		b.pressed.connect(_select.bind(i))
		_list.add_child(b)
	_refresh_plate()


func _select(i: int) -> void:
	selected = i
	_rebuild()


func _refresh_plate() -> void:
	if selected < 0:
		_view.set_data({})
		_shown_uid = -1
		_stack.text = ""
		return
	var q: Dictionary = GameManager.grilled[selected]
	if int(q["uid"]) != _shown_uid:
		_shown_uid = int(q["uid"])
		_view.snap(q)
	else:
		_view.set_data(q)
	var tops: Array = q["toppings"]
	if tops.is_empty():
		_stack.text = "Capas: (ninguna)"
	else:
		var lines := PackedStringArray()
		for i in tops.size():
			lines.append("%d. %s" % [i + 1, GameManager.TOPPINGS[tops[i]]["name"]])
		_stack.text = "Capas (en orden):  " + "  ".join(lines)


func _ghost(dir: Vector2) -> void:
	if selected < 0:
		return
	var g := QView.new()
	g.r = 120.0
	g.show_plate = true
	g.position = PLATE_POS
	_world.add_child(g)
	g.snap(GameManager.grilled[selected])
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(g, "position", PLATE_POS + dir, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(g, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(g.queue_free)


func _on_topping(key: String) -> void:
	GameManager.build_add_topping(selected, key)


func _on_undo() -> void:
	GameManager.build_remove_last(selected)


func _on_done() -> void:
	_ghost(Vector2(700, -40))
	GameManager.build_plate(selected)


func _on_trash() -> void:
	_ghost(Vector2(0, 360))
	GameManager.build_discard(selected)

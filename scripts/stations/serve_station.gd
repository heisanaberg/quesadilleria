extends Control
## Estación 4 - Entrega: el cliente llega al mostrador, el plato se desliza hacia él
## y reacciona según la calificación.

const Ph = preload("res://scripts/ui/ph.gd")
const Decor = preload("res://scripts/ui/decor.gd")
const CustomerView = preload("res://scripts/ui/customer_view.gd")
const QView = preload("res://scripts/ui/quesadilla_view.gd")

const CHAR_POS := Vector2(800, 478)
const CHAR_OFFSCREEN_X := 1420.0
const PLATE_HOME := Vector2(1090, 456)
const PLATE_GIVE := Vector2(950, 456)

var _sel_customer := -1
var _sel_plated := -1
var _shown_uid := -1
var _customers: VBoxContainer
var _plated: VBoxContainer
var _result: Label
var _world: Node2D
var _plate: QView
var _char: CustomerView
var _char_id := -1
var _reacting := false


func _ready() -> void:
	var back := Decor.new()
	back.kind = "serve_back"
	add_child(back)
	move_child(back, 1)

	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	var front := Decor.new()
	front.kind = "serve_front"
	add_child(front)

	_plate = QView.new()
	_plate.name = "Plate"
	_plate.r = 62.0
	_plate.show_plate = true
	_plate.position = PLATE_HOME
	add_child(_plate)

	var content := Ph.content(self)
	_customers = VBoxContainer.new()
	_customers.name = "Customers"
	_customers.custom_minimum_size = Vector2(290, 0)
	_customers.add_theme_constant_override("separation", 6)
	content.add_child(_customers)

	_plated = VBoxContainer.new()
	_plated.name = "PlatedList"
	_plated.position = Vector2(300, 0)
	_plated.custom_minimum_size = Vector2(290, 0)
	_plated.add_theme_constant_override("separation", 6)
	content.add_child(_plated)

	var panel := ColorRect.new()
	panel.name = "ResultPanel"
	panel.color = Color(1, 0.98, 0.88, 0.95)
	panel.position = Vector2(930, 16)
	panel.size = Vector2(320, 330)
	add_child(panel)
	_result = Label.new()
	_result.add_theme_color_override("font_color", Ph.INK)
	_result.add_theme_font_size_override("font_size", 15)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result.position = Vector2(12, 10)
	_result.size = Vector2(296, 310)
	_result.text = "[PLACEHOLDER: Resultado]\n\nElige un cliente (con orden tomada) y una quesadilla terminada, y presiona Entregar."
	panel.add_child(_result)

	var deliver := Ph.styled_button("¡Entregar!", Color(0.98, 0.8, 0.3), Vector2(240, 64))
	deliver.add_theme_font_size_override("font_size", 24)
	deliver.position = Vector2(700, 566)
	deliver.size = Vector2(240, 64)
	deliver.pressed.connect(_on_deliver)
	add_child(deliver)

	GameManager.changed.connect(_rebuild)
	GameManager.order_evaluated.connect(_on_evaluated)
	_rebuild()


func _customer(id: int) -> Dictionary:
	for c: Dictionary in GameManager.customers:
		if c["id"] == id:
			return c
	return {}


func _rebuild() -> void:
	var c := _customer(_sel_customer)
	if c.is_empty() or not c["taken"]:
		_sel_customer = -1
	if _sel_plated >= GameManager.plated.size():
		_sel_plated = -1

	Ph.clear(_customers)
	_customers.add_child(Ph.label("Clientes esperando", 20))
	_customers.get_child(0).add_theme_color_override("font_color", Color.WHITE)
	var any := false
	for cu: Dictionary in GameManager.customers:
		if not cu["taken"]:
			continue
		any = true
		var prefix := "> " if cu["id"] == _sel_customer else ""
		var col := Color(1.0, 0.9, 0.5) if cu["id"] == _sel_customer else Color(0.95, 0.9, 0.8)
		var b := Ph.styled_button("%s#%d %s\n%s" % [prefix, cu["id"], cu["name"], GameManager.order_summary(cu["order"])], col, Vector2(0, 84))
		b.pressed.connect(_pick_customer.bind(cu["id"]))
		_customers.add_child(b)
	if not any:
		var l := Ph.label("Nadie con orden tomada.", 16)
		l.add_theme_color_override("font_color", Color.WHITE)
		_customers.add_child(l)

	Ph.clear(_plated)
	var h := Ph.label("Quesadillas listas", 20)
	h.add_theme_color_override("font_color", Color.WHITE)
	_plated.add_child(h)
	if GameManager.plated.is_empty():
		var l2 := Ph.label("Ninguna todavía.", 16)
		l2.add_theme_color_override("font_color", Color.WHITE)
		_plated.add_child(l2)
	for i in GameManager.plated.size():
		var prefix2 := "> " if i == _sel_plated else ""
		var col2 := Color(1.0, 0.9, 0.5) if i == _sel_plated else Color(0.95, 0.9, 0.8)
		var b2 := Ph.styled_button("%s#%d  %s" % [prefix2, i + 1, GameManager.quesadilla_summary(GameManager.plated[i])], col2, Vector2(0, 84))
		b2.pressed.connect(_pick_plated.bind(i))
		_plated.add_child(b2)

	_show_plate()
	_show_char(_sel_customer)


func _show_plate() -> void:
	if _reacting:
		return
	if _sel_plated < 0:
		_plate.set_data({})
		_shown_uid = -1
		return
	var q: Dictionary = GameManager.plated[_sel_plated]
	if int(q["uid"]) != _shown_uid:
		_shown_uid = int(q["uid"])
		_plate.position = PLATE_HOME
		_plate.snap(q)
	else:
		_plate.set_data(q)


func _show_char(id: int) -> void:
	if _reacting or id == _char_id:
		return
	if _char != null:
		_walk_off(_char)
		_char = null
	_char_id = id
	if id < 0:
		return
	_char = CustomerView.new()
	_char.setup(id)
	_char.position = Vector2(CHAR_OFFSCREEN_X, CHAR_POS.y)
	_world.add_child(_char)
	var ch := _char
	ch.walking = true
	var tw := create_tween()
	tw.tween_property(ch, "position:x", CHAR_POS.x, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ch):
			ch.walking = false)
	ch.tween = tw


func _walk_off(v: CustomerView) -> void:
	if v.tween:
		v.tween.kill()
	v.walking = true
	v.bubble = 0
	var tw := create_tween()
	tw.tween_property(v, "position:x", CHAR_OFFSCREEN_X, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(v.queue_free)
	v.tween = tw


func _pick_customer(id: int) -> void:
	_sel_customer = id
	_rebuild()


func _pick_plated(i: int) -> void:
	_sel_plated = i
	_rebuild()


func _on_deliver() -> void:
	if _reacting:
		return
	if _sel_customer < 0 or _sel_plated < 0:
		_result.text = "Elige un cliente y una quesadilla antes de entregar."
		return
	GameManager.serve(_sel_customer, _sel_plated)


func _on_evaluated(res: Dictionary) -> void:
	_reacting = true
	var stars: int = res["stars"]

	# el plato se desliza hacia el cliente
	var g := QView.new()
	g.r = 62.0
	g.show_plate = true
	g.position = _plate.position
	add_child(g)
	g.snap(_plate.data)
	var tw := create_tween()
	tw.tween_property(g, "position", PLATE_GIVE, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(g, "modulate:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)
	_plate.set_data({})

	# reacción del cliente
	var ch := _char
	if ch != null:
		ch.show_bar = false
		ch.face_override = 1.0 if stars >= 4 else (0.5 if stars == 3 else 0.0)
		var t2 := create_tween()
		t2.tween_interval(0.5)
		t2.tween_callback(func() -> void:
			if is_instance_valid(ch):
				ch.show_stars(stars))
		t2.tween_interval(2.2)
		t2.tween_callback(func() -> void:
			if is_instance_valid(ch):
				_walk_off(ch)
			_char = null
			_char_id = -1
			_reacting = false
			_sel_customer = -1
			_sel_plated = -1
			_rebuild())
	else:
		_reacting = false

	var lines := PackedStringArray()
	lines.append("%s  —  %d / 5 estrellas" % [res["customer_name"], stars])
	lines.append("")
	for r: Dictionary in res["breakdown"]:
		lines.append("%s: %d / %d" % [r["label"], r["pts"], r["max"]])
	lines.append("")
	lines.append("Puntuación: %d / 100" % res["total"])
	lines.append("Pago: $%.2f   Propina: $%.2f" % [res["payment"], res["tip"]])
	_result.text = "\n".join(lines)


func _process(_delta: float) -> void:
	if _char != null and not _reacting:
		var c := _customer(_char_id)
		if not c.is_empty():
			_char.patience_ratio = float(c["patience"]) / float(c["patience_max"])

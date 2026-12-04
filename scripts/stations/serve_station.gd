extends Control
## Estación 4 - Entrega y Evaluación: compara el ticket contra la quesadilla entregada.

const Ph = preload("res://scripts/ui/ph.gd")

var _sel_customer := -1
var _sel_plated := -1
var _customers: VBoxContainer
var _plated: VBoxContainer
var _result: Label


func _ready() -> void:
	var content := Ph.content(self)

	_customers = VBoxContainer.new()
	_customers.name = "Customers"
	_customers.custom_minimum_size = Vector2(390, 0)
	_customers.add_theme_constant_override("separation", 6)
	content.add_child(_customers)

	_plated = VBoxContainer.new()
	_plated.name = "PlatedList"
	_plated.position = Vector2(410, 0)
	_plated.custom_minimum_size = Vector2(390, 0)
	_plated.add_theme_constant_override("separation", 6)
	content.add_child(_plated)

	var right := VBoxContainer.new()
	right.name = "Result"
	right.position = Vector2(820, 0)
	right.custom_minimum_size = Vector2(420, 0)
	right.add_theme_constant_override("separation", 8)
	content.add_child(right)
	var deliver := Ph.button("¡Entregar!", Vector2(0, 60))
	deliver.pressed.connect(_on_deliver)
	right.add_child(deliver)
	var panel := Ph.box("", Color(1, 1, 1, 0.6), Vector2(420, 500))
	panel.name = "ResultPanel"
	_result = panel.get_child(0)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_result.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_result.offset_left = 10.0
	_result.offset_top = 10.0
	_result.text = "Elige un cliente (con orden tomada) y una quesadilla terminada, y presiona Entregar."
	right.add_child(panel)

	GameManager.changed.connect(_rebuild)
	GameManager.order_evaluated.connect(_show_result)
	_rebuild()


func _rebuild() -> void:
	# Mantener selecciones válidas
	var still := false
	for c: Dictionary in GameManager.customers:
		if c["id"] == _sel_customer and c["taken"]:
			still = true
	if not still:
		_sel_customer = -1
	if _sel_plated >= GameManager.plated.size():
		_sel_plated = -1

	Ph.clear(_customers)
	_customers.add_child(Ph.label("Clientes esperando", 20))
	var any := false
	for c: Dictionary in GameManager.customers:
		if not c["taken"]:
			continue
		any = true
		var prefix := "▶ " if c["id"] == _sel_customer else ""
		var b := Ph.button("%s#%d %s\n%s" % [prefix, c["id"], c["name"], GameManager.order_summary(c["order"])], Vector2(0, 84))
		b.pressed.connect(_pick_customer.bind(c["id"]))
		_customers.add_child(b)
	if not any:
		_customers.add_child(Ph.label("Nadie con orden tomada.", 16))

	Ph.clear(_plated)
	_plated.add_child(Ph.label("Quesadillas listas", 20))
	if GameManager.plated.is_empty():
		_plated.add_child(Ph.label("Ninguna todavía.", 16))
	for i in GameManager.plated.size():
		var prefix := "▶ " if i == _sel_plated else ""
		var b := Ph.button("%s#%d  %s" % [prefix, i + 1, GameManager.quesadilla_summary(GameManager.plated[i])], Vector2(0, 84))
		b.pressed.connect(_pick_plated.bind(i))
		_plated.add_child(b)


func _pick_customer(id: int) -> void:
	_sel_customer = id
	_rebuild()


func _pick_plated(i: int) -> void:
	_sel_plated = i
	_rebuild()


func _on_deliver() -> void:
	if _sel_customer < 0 or _sel_plated < 0:
		_result.text = "Elige un cliente y una quesadilla antes de entregar."
		return
	GameManager.serve(_sel_customer, _sel_plated)


func _show_result(res: Dictionary) -> void:
	var stars: int = res["stars"]
	var lines := PackedStringArray()
	lines.append("%s  —  %s" % [res["customer_name"], "★".repeat(stars) + "☆".repeat(5 - stars)])
	lines.append("")
	for r: Dictionary in res["breakdown"]:
		lines.append("%-26s %2d / %d" % [r["label"], r["pts"], r["max"]])
	lines.append("")
	lines.append("Puntuación: %d / 100" % res["total"])
	lines.append("Pago: $%.2f   Propina: $%.2f" % [res["payment"], res["tip"]])
	_result.text = "\n".join(lines)

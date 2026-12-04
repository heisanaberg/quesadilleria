extends Control
## Estación 1 - Comanda: clientes con barra de paciencia y tickets de pedido.

const Ph = preload("res://scripts/ui/ph.gd")

var _row: HBoxContainer
var _bars: Dictionary = {}   ## customer id -> ProgressBar


func _ready() -> void:
	var content := Ph.content(self)
	var hint := Ph.label("Toma la orden de cada cliente antes de que se acabe su paciencia. El ticket queda anotado aquí y en la estación de Entrega.", 16)
	hint.custom_minimum_size = Vector2(1200, 0)
	content.add_child(hint)
	_row = HBoxContainer.new()
	_row.name = "CustomerRow"
	_row.position = Vector2(0, 50)
	_row.add_theme_constant_override("separation", 12)
	content.add_child(_row)
	GameManager.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	Ph.clear(_row)
	_bars.clear()
	if GameManager.customers.is_empty():
		_row.add_child(Ph.label("Esperando clientes…", 22))
		return
	for c: Dictionary in GameManager.customers:
		_row.add_child(_make_card(c))


func _make_card(c: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "Customer_%d" % c["id"]
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(216, 0)
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	v.add_child(Ph.box("[PLACEHOLDER: Cliente]\n%s" % c["name"], Color(0.55, 0.75, 0.92), Vector2(216, 130)))

	var bar := ProgressBar.new()
	bar.max_value = c["patience_max"]
	bar.value = c["patience"]
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 18)
	v.add_child(bar)
	_bars[c["id"]] = bar

	if c["taken"]:
		v.add_child(Ph.ticket("[PLACEHOLDER: Ticket] #%d" % c["id"], GameManager.order_to_text(c["order"]), Vector2(216, 290)))
	else:
		var b := Ph.button("Tomar orden", Vector2(0, 48))
		b.pressed.connect(GameManager.take_order.bind(c["id"]))
		v.add_child(b)
	return card


func _process(_delta: float) -> void:
	for c: Dictionary in GameManager.customers:
		var bar: ProgressBar = _bars.get(c["id"])
		if bar == null:
			continue
		var ratio := float(c["patience"]) / float(c["patience_max"])
		bar.value = c["patience"]
		bar.modulate = Color(1.0, 0.35, 0.3).lerp(Color(0.4, 0.9, 0.4), ratio)

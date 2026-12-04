extends Control
## Estación 2 - Comal: varios espacios de cocción con estado Cruda -> En su punto -> Quemada.

const Ph = preload("res://scripts/ui/ph.gd")

var selected := 0
var _slots: Array = []   ## por espacio: {bg, label, bar, sel}
var _msg: Label


func _ready() -> void:
	var content := Ph.content(self)

	var left := VBoxContainer.new()
	left.name = "Controls"
	left.custom_minimum_size = Vector2(270, 0)
	left.add_theme_constant_override("separation", 4)
	content.add_child(left)

	left.add_child(Ph.label("1) Tortilla", 16))
	for key: String in GameManager.TORTILLAS:
		var b := Ph.button("[PLACEHOLDER: Tortilla %s]" % GameManager.TORTILLAS[key]["name"])
		b.pressed.connect(_on_tortilla.bind(key))
		left.add_child(b)

	left.add_child(Ph.label("2) Queso", 16))
	var cheese := Ph.button("[PLACEHOLDER: Queso Oaxaca]")
	cheese.pressed.connect(_on_cheese)
	left.add_child(cheese)

	left.add_child(Ph.label("3) Guisado", 16))
	for key: String in GameManager.FILLINGS:
		var b := Ph.button("[PLACEHOLDER: %s]" % GameManager.FILLINGS[key]["name"])
		b.pressed.connect(_on_filling.bind(key))
		left.add_child(b)

	left.add_child(Ph.label("4) Doblar y pasar", 16))
	var fold := Ph.button("Doblar quesadilla")
	fold.pressed.connect(_on_fold)
	left.add_child(fold)
	var transfer := Ph.button("Pasar a barra de salsas →")
	transfer.pressed.connect(_on_transfer)
	left.add_child(transfer)
	var trash := Ph.button("Tirar")
	trash.pressed.connect(_on_discard)
	left.add_child(trash)

	_msg = Ph.label("", 15)
	_msg.add_theme_color_override("font_color", Color(0.6, 0.1, 0.1))
	_msg.custom_minimum_size = Vector2(270, 0)
	left.add_child(_msg)

	var row := HBoxContainer.new()
	row.name = "ComalRow"
	row.position = Vector2(290, 0)
	row.add_theme_constant_override("separation", 12)
	content.add_child(row)
	for i in GameManager.COMAL_SLOTS:
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(220, 0)
		v.add_theme_constant_override("separation", 6)
		row.add_child(v)
		var bg := Ph.box("", Color(0.7, 0.7, 0.7), Vector2(220, 400))
		bg.name = "Comal_%d" % (i + 1)
		var bar := ProgressBar.new()
		bar.max_value = GameManager.COOK_BURNT_AFTER * 1.25
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 18)
		var sel := Ph.button("Seleccionar", Vector2(0, 44))
		sel.pressed.connect(_select.bind(i))
		v.add_child(bg)
		v.add_child(bar)
		v.add_child(sel)
		_slots.append({"bg": bg, "label": bg.get_child(0), "bar": bar, "sel": sel})


func _select(i: int) -> void:
	selected = i
	_say("")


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
		selected = target
	GameManager.comal_place_tortilla(target, type)
	_say("")


func _on_cheese() -> void:
	if not GameManager.comal_add_cheese(selected):
		_say("Necesitas una tortilla sin doblar y sin queso en el comal %d." % (selected + 1))
	else:
		_say("")


func _on_filling(key: String) -> void:
	if not GameManager.comal_add_filling(selected, key):
		_say("Necesitas una tortilla sin doblar y sin guisado en el comal %d." % (selected + 1))
	else:
		_say("")


func _on_fold() -> void:
	if not GameManager.comal_fold(selected):
		_say("Para doblar: tortilla con queso o guisado, sin doblar.")
	else:
		_say("")


func _on_transfer() -> void:
	if not GameManager.comal_transfer(selected):
		_say("Primero dobla la quesadilla del comal %d." % (selected + 1))
	else:
		_say("Enviada a la barra de salsas.")


func _on_discard() -> void:
	GameManager.comal_discard(selected)
	_say("")


func _process(_delta: float) -> void:
	for i in _slots.size():
		_update_slot(i)


func _update_slot(i: int) -> void:
	var ui: Dictionary = _slots[i]
	var s: Dictionary = GameManager.comal[i]
	var bg: ColorRect = ui["bg"]
	var lbl: Label = ui["label"]
	var bar: ProgressBar = ui["bar"]
	var sel: Button = ui["sel"]
	sel.text = "▶ Comal %d (elegido) ◀" % (i + 1) if i == selected else "Seleccionar comal %d" % (i + 1)

	if s.is_empty():
		bg.color = Color(0.72, 0.72, 0.72)
		lbl.add_theme_color_override("font_color", Ph.INK)
		lbl.text = "[PLACEHOLDER: Comal %d]\n(vacío)" % (i + 1)
		bar.value = 0.0
		bar.modulate = Color.WHITE
		return

	var t := float(s["cook_time"])
	var state := GameManager.cook_state(t)
	var base: Color = GameManager.TORTILLAS[s["tortilla"]]["color"]
	match state:
		GameManager.Cook.RAW:
			bg.color = base
		GameManager.Cook.PERFECT:
			bg.color = Color(0.85, 0.6, 0.25)
		_:
			bg.color = Color(0.13, 0.09, 0.07)
	lbl.add_theme_color_override("font_color", Color.WHITE if state == GameManager.Cook.BURNT else Ph.INK)
	lbl.text = "[PLACEHOLDER: Quesadilla]\nTortilla: %s\nQueso: %s\nGuisado: %s\nDoblada: %s\n\nEstado: %s\n(%.1f s)" % [
		GameManager.TORTILLAS[s["tortilla"]]["name"],
		"✔" if s["cheese"] else "—",
		GameManager.FILLINGS[s["filling"]]["name"] if s["filling"] != "" else "—",
		"Sí" if s["folded"] else "No",
		GameManager.cook_name(state),
		t,
	]
	bar.value = t
	match state:
		GameManager.Cook.RAW:
			bar.modulate = Color(0.95, 0.9, 0.4)
		GameManager.Cook.PERFECT:
			bar.modulate = Color(0.4, 0.85, 0.4)
		_:
			bar.modulate = Color(0.9, 0.25, 0.2)

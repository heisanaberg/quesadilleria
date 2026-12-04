extends Control
## Estación 1 - Comanda: los clientes caminan desde la puerta, hacen fila en el
## local, y sus tickets cuelgan del riel cuando tomas la orden.

const Ph = preload("res://scripts/ui/ph.gd")
const Decor = preload("res://scripts/ui/decor.gd")
const CustomerView = preload("res://scripts/ui/customer_view.gd")
const TicketView = preload("res://scripts/ui/ticket_view.gd")

const SLOT_X := [330.0, 470.0, 610.0, 750.0, 860.0]
const SLOT_Y := [540.0, 585.0, 540.0, 585.0, 540.0]
const DOOR_X := -140.0
const WALK_SPEED := 240.0

var _world: Node2D
var _views: Dictionary = {}      ## id -> CustomerView
var _tickets: Dictionary = {}    ## id -> TicketView
var _leaving: Dictionary = {}
var _pending: Dictionary = {}    ## id -> estrellas (-1 = se fue enojado)
var _selected := -1
var _p_holder: VBoxContainer
var _p_btn: Button


func _ready() -> void:
	var decor := Decor.new()
	decor.kind = "order"
	add_child(decor)
	move_child(decor, 1)

	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	add_child(_world)

	# Panel derecho (como el de "tomar orden" en Papa's)
	var panel := PanelContainer.new()
	panel.name = "OrderPanel"
	panel.position = Vector2(930, 16)
	panel.custom_minimum_size = Vector2(330, 620)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.99, 0.93, 0.82)
	psb.set_corner_radius_all(14)
	psb.set_border_width_all(3)
	psb.border_color = Color(0.4, 0.25, 0.12)
	psb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", psb)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(Ph.label("Pedido", 26))
	_p_holder = VBoxContainer.new()
	_p_holder.custom_minimum_size = Vector2(310, 400)
	v.add_child(_p_holder)
	_p_btn = Ph.styled_button("Tomar orden", Color(0.35, 0.78, 0.4), Vector2(0, 64))
	_p_btn.add_theme_font_size_override("font_size", 22)
	_p_btn.pressed.connect(_on_take)
	v.add_child(_p_btn)
	v.add_child(Ph.label("Haz clic en un cliente para elegirlo. Si su paciencia se acaba, se va enojado.", 14))

	GameManager.changed.connect(_sync)
	GameManager.customer_left.connect(func(c: Dictionary) -> void: _pending[c["id"]] = -1)
	GameManager.order_evaluated.connect(func(res: Dictionary) -> void: _pending[res["customer_id"]] = res["stars"])
	_sync()


# ---------------------------------------------------------------- sincronía
func _sync() -> void:
	var present := {}
	var slot := 0
	for c: Dictionary in GameManager.customers:
		var id: int = c["id"]
		present[id] = true
		var v: CustomerView = _views.get(id)
		if v == null:
			v = CustomerView.new()
			v.setup(id)
			v.position = Vector2(DOOR_X, SLOT_Y[mini(slot, 4)])
			_world.add_child(v)
			_views[id] = v
		v.bubble = 2 if c["taken"] else 1
		_move_to_slot(v, slot)
		slot += 1
	for id in _views.keys():
		if not present.has(id) and not _leaving.has(id):
			_send_away(id)
	_sync_tickets()
	_ensure_selection()
	_update_panel()


func _move_to_slot(v: CustomerView, slot: int) -> void:
	var target := Vector2(SLOT_X[mini(slot, 4)], SLOT_Y[mini(slot, 4)])
	if v.get_meta("target", Vector2(-9999, -9999)) == target:
		return
	v.set_meta("target", target)
	if v.tween:
		v.tween.kill()
	var dur := maxf(0.2, v.position.distance_to(target) / WALK_SPEED)
	v.walking = true
	v.tween = create_tween()
	v.tween.tween_property(v, "position", target, dur).set_trans(Tween.TRANS_SINE)
	v.tween.tween_callback(func() -> void:
		if is_instance_valid(v):
			v.walking = false)


func _send_away(id: int) -> void:
	var v: CustomerView = _views[id]
	_leaving[id] = true
	var s: int = _pending.get(id, -1)
	v.bubble = 0
	v.show_bar = false
	v.selected = false
	v.hover = false
	var delay := 0.0
	if s >= 0:
		v.face_override = 1.0 if s >= 4 else (0.5 if s == 3 else 0.0)
		v.show_stars(s)
		delay = 1.4
	else:
		v.face_override = 0.0
	if v.tween:
		v.tween.kill()
	v.walking = false
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void: v.walking = true)
	tw.tween_property(v, "position:x", DOOR_X, absf(v.position.x - DOOR_X) / (WALK_SPEED * 1.4))
	tw.tween_callback(func() -> void:
		_views.erase(id)
		_leaving.erase(id)
		v.queue_free())
	v.tween = tw


func _sync_tickets() -> void:
	var present := {}
	var k := 0
	for c: Dictionary in GameManager.customers:
		if not c["taken"]:
			continue
		var id: int = c["id"]
		present[id] = true
		var tgt := Vector2(22.0 + k * 72.0, 16.0)
		var t: TicketView = _tickets.get(id)
		if t == null:
			t = TicketView.new()
			t.setup(id, c["order"])
			t.position = Vector2(tgt.x, -120.0)
			_world.add_child(t)
			_tickets[id] = t
			t.set_meta("tgt", tgt)
			var tw := create_tween()
			tw.tween_property(t, "position", tgt, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		elif t.get_meta("tgt") != tgt:
			t.set_meta("tgt", tgt)
			var tw2 := create_tween()
			tw2.tween_property(t, "position", tgt, 0.3).set_trans(Tween.TRANS_SINE)
		k += 1
	for id in _tickets.keys():
		if not present.has(id):
			var t2: TicketView = _tickets[id]
			_tickets.erase(id)
			var tw3 := create_tween()
			tw3.set_parallel(true)
			tw3.tween_property(t2, "position:y", -120.0, 0.35)
			tw3.tween_property(t2, "modulate:a", 0.0, 0.35)
			tw3.chain().tween_callback(t2.queue_free)


# ---------------------------------------------------------------- selección / panel
func _customer(id: int) -> Dictionary:
	for c: Dictionary in GameManager.customers:
		if c["id"] == id:
			return c
	return {}


func _ensure_selection() -> void:
	if not _customer(_selected).is_empty():
		return
	_selected = -1
	for c: Dictionary in GameManager.customers:
		if not c["taken"]:
			_selected = c["id"]
			return
	if not GameManager.customers.is_empty():
		_selected = GameManager.customers[0]["id"]


func _update_panel() -> void:
	Ph.clear(_p_holder)
	var c := _customer(_selected)
	if c.is_empty():
		_p_holder.add_child(Ph.label("Esperando clientes…", 20))
		_p_btn.disabled = true
		_p_btn.text = "Tomar orden"
		return
	_p_holder.add_child(Ph.label("Cliente: %s" % c["name"], 20))
	if c["taken"]:
		_p_holder.add_child(Ph.ticket("[PLACEHOLDER: Ticket] #%d" % c["id"], GameManager.order_to_text(c["order"]), Vector2(310, 340)))
		_p_btn.disabled = true
		_p_btn.text = "Orden tomada"
	else:
		_p_holder.add_child(Ph.box("[PLACEHOLDER: Ticket]\n\nToma la orden para anotarla.", Color(1, 0.98, 0.85, 0.7), Vector2(310, 340)))
		_p_btn.disabled = false
		_p_btn.text = "Tomar orden"


func _on_take() -> void:
	if _selected < 0:
		return
	GameManager.take_order(_selected)


func _view_at(p: Vector2) -> CustomerView:
	var best: CustomerView = null
	for id in _views:
		if _leaving.has(id):
			continue
		var v: CustomerView = _views[id]
		if v.hit_rect().has_point(p) and (best == null or v.position.y > best.position.y):
			best = v
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hv := _view_at((event as InputEventMouseMotion).position)
		for v: CustomerView in _views.values():
			v.hover = (v == hv)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var v := _view_at(mb.position)
			if v != null:
				_selected = v.customer_id
				_update_panel()


func _process(_delta: float) -> void:
	for c: Dictionary in GameManager.customers:
		var v: CustomerView = _views.get(c["id"])
		if v == null:
			continue
		v.patience_ratio = float(c["patience"]) / float(c["patience_max"])
		v.selected = (c["id"] == _selected)

extends Node
## Estado global y reglas del juego (Autoload "GameManager").
##
## Flujo: Comanda (tomar orden) -> Comal (cocinar) -> Salsas (toppings)
##        -> Entrega (evaluar contra el ticket).

signal stats_changed                      ## dinero, reputación, puntos, día
signal changed                            ## cambió la cola de clientes o el pipeline de cocina
signal customer_left(customer: Dictionary)
signal order_evaluated(result: Dictionary)
signal day_ended(summary: Dictionary)
signal game_over(summary: Dictionary)

const COMAL_SLOTS := 4
const MAX_QUEUE := 5
const COOK_RAW_UNTIL := 6.0      ## segundos: antes de esto está cruda
const COOK_BURNT_AFTER := 12.0   ## segundos: después de esto está quemada
const START_REPUTATION := 50

enum Cook { RAW, PERFECT, BURNT }

# --------------------------------------------------------------------------
# Datos del menú (diccionarios). "price" es el precio de venta del ingrediente.
# --------------------------------------------------------------------------
const TORTILLAS := {
	"maiz": {"name": "Maíz", "price": 15.0, "color": Color(0.96, 0.85, 0.40)},
	"harina": {"name": "Harina", "price": 12.0, "color": Color(0.97, 0.93, 0.82)},
}

const CHEESE := {"name": "Queso Oaxaca", "price": 10.0, "color": Color(1.0, 0.95, 0.6)}

const FILLINGS := {
	"papa": {"name": "Papa con chorizo", "price": 12.0, "color": Color(0.85, 0.5, 0.3)},
	"tinga": {"name": "Tinga de pollo", "price": 18.0, "color": Color(0.8, 0.3, 0.2)},
	"rajas": {"name": "Rajas con crema", "price": 14.0, "color": Color(0.5, 0.75, 0.4)},
	"champinones": {"name": "Champiñones", "price": 14.0, "color": Color(0.7, 0.6, 0.5)},
	"chicharron": {"name": "Chicharrón prensado", "price": 16.0, "color": Color(0.7, 0.45, 0.35)},
}

const TOPPINGS := {
	"crema": {"name": "Crema", "price": 3.0, "color": Color(1.0, 1.0, 0.95)},
	"queso_rallado": {"name": "Queso rallado", "price": 3.0, "color": Color(1.0, 0.97, 0.75)},
	"cebolla_cilantro": {"name": "Cebolla y cilantro", "price": 2.0, "color": Color(0.7, 0.9, 0.6)},
	"salsa_verde": {"name": "Salsa verde", "price": 2.0, "color": Color(0.45, 0.75, 0.3)},
	"salsa_roja": {"name": "Salsa roja", "price": 2.0, "color": Color(0.85, 0.2, 0.15)},
}

## Recetas con nombre. filling "" = solo queso.
const RECIPES := [
	{"name": "La Clásica", "tortilla": "harina", "cheese": true, "filling": "", "toppings": ["salsa_roja"]},
	{"name": "La Norteña", "tortilla": "maiz", "cheese": true, "filling": "chicharron", "toppings": ["salsa_verde", "cebolla_cilantro"]},
	{"name": "La Poblana", "tortilla": "maiz", "cheese": true, "filling": "rajas", "toppings": ["crema", "queso_rallado"]},
	{"name": "La Tingosa", "tortilla": "maiz", "cheese": true, "filling": "tinga", "toppings": ["crema", "salsa_roja", "cebolla_cilantro"]},
	{"name": "La Hongos", "tortilla": "harina", "cheese": true, "filling": "champinones", "toppings": ["salsa_verde", "crema"]},
	{"name": "La Papa", "tortilla": "maiz", "cheese": true, "filling": "papa", "toppings": ["salsa_roja"]},
]

const CUSTOMER_NAMES := [
	"Doña Lupe", "Don Chuy", "Marisol", "Beto", "Güero", "Tía Chela",
	"Nacho", "Paty", "Memo", "Rosa", "Chava", "Lupita", "Toño", "Carmen",
]

# --------------------------------------------------------------------------
# Estado
# --------------------------------------------------------------------------
var money := 0.0
var tips := 0.0
var reputation := START_REPUTATION
var day := 1
var score := 0

var customers: Array = []   ## cola: {id, name, order, patience_max, patience, taken}
var comal: Array = []       ## COMAL_SLOTS espacios: {} = vacío, o {tortilla, cheese, filling, folded, cook_time}
var grilled: Array = []     ## quesadillas listas para la barra: {tortilla, cheese, filling, cook_time, toppings}
var plated: Array = []      ## quesadillas terminadas, listas para entregar

var running := false
var day_quota := 0
var spawned_today := 0
var finished_today := 0
var served_today := 0
var lost_today := 0

var _money_at_day_start := 0.0
var _tips_at_day_start := 0.0
var _score_today := 0
var _spawn_timer := 0.0
var _next_id := 1
var _next_q := 1


func _ready() -> void:
	randomize()
	_reset_pipeline()


func new_game() -> void:
	money = 0.0
	tips = 0.0
	reputation = START_REPUTATION
	day = 1
	score = 0
	_next_id = 1
	start_day()


func start_day() -> void:
	day_quota = 5 + day * 2
	spawned_today = 0
	finished_today = 0
	served_today = 0
	lost_today = 0
	_score_today = 0
	_money_at_day_start = money
	_tips_at_day_start = tips
	_spawn_timer = 0.0
	customers.clear()
	_reset_pipeline()
	running = true
	stats_changed.emit()
	changed.emit()


func next_day() -> void:
	day += 1
	start_day()


func _reset_pipeline() -> void:
	comal.clear()
	for i in COMAL_SLOTS:
		comal.append({})
	grilled.clear()
	plated.clear()


# --------------------------------------------------------------------------
# Bucle principal
# --------------------------------------------------------------------------
func _process(delta: float) -> void:
	if not running:
		return
	_update_customers(delta)
	if not running:
		return
	for s: Dictionary in comal:
		if not s.is_empty():
			s["cook_time"] = float(s["cook_time"]) + delta
	_update_spawn(delta)
	if running and spawned_today >= day_quota and customers.is_empty():
		running = false
		day_ended.emit(_summary())


func _update_customers(delta: float) -> void:
	for i in range(customers.size() - 1, -1, -1):
		var c: Dictionary = customers[i]
		c["patience"] = float(c["patience"]) - delta
		if float(c["patience"]) <= 0.0:
			customers.remove_at(i)
			finished_today += 1
			lost_today += 1
			customer_left.emit(c)
			changed.emit()
			_change_reputation(-5)
			if not running:
				return


func _update_spawn(delta: float) -> void:
	if spawned_today >= day_quota or customers.size() >= MAX_QUEUE:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_customer()
		_spawn_timer = maxf(8.0, 16.0 - day)


func _spawn_customer() -> void:
	var p := maxf(35.0, 75.0 - day * 3.0)
	var c := {
		"id": _next_id,
		"name": CUSTOMER_NAMES.pick_random(),
		"order": generate_order(),
		"patience_max": p,
		"patience": p,
		"taken": false,
	}
	_next_id += 1
	spawned_today += 1
	customers.append(c)
	changed.emit()


func _change_reputation(delta: int) -> void:
	reputation = clampi(reputation + delta, 0, 100)
	stats_changed.emit()
	if reputation <= 0 and running:
		running = false
		game_over.emit(_summary())


func _summary() -> Dictionary:
	return {
		"day": day,
		"served": served_today,
		"lost": lost_today,
		"earned": money - _money_at_day_start,
		"tips": tips - _tips_at_day_start,
		"score": _score_today,
		"reputation": reputation,
		"total_money": money,
	}


# --------------------------------------------------------------------------
# Generación de pedidos
# --------------------------------------------------------------------------
func generate_order() -> Dictionary:
	if randf() < 0.4:
		var r: Dictionary = RECIPES.pick_random()
		return {
			"name": r["name"],
			"tortilla": r["tortilla"],
			"cheese": r["cheese"],
			"filling": r["filling"],
			"toppings": (r["toppings"] as Array).duplicate(),
		}
	var pool: Array = TOPPINGS.keys()
	pool.shuffle()
	var n := randi_range(0, mini(4, 1 + int(day * 0.5)))
	var fillings: Array = FILLINGS.keys()
	fillings.append("")
	var filling: String = fillings.pick_random()
	var cheese := randf() < 0.75 or filling == ""
	return {
		"name": "Especial",
		"tortilla": TORTILLAS.keys().pick_random(),
		"cheese": cheese,
		"filling": filling,
		"toppings": pool.slice(0, n),
	}


func order_price(o: Dictionary) -> float:
	var p: float = TORTILLAS[o["tortilla"]]["price"]
	if o["cheese"]:
		p += float(CHEESE["price"])
	if o["filling"] != "":
		p += float(FILLINGS[o["filling"]]["price"])
	for t: String in o["toppings"]:
		p += float(TOPPINGS[t]["price"])
	return p


# --------------------------------------------------------------------------
# Estación 1: Comanda
# --------------------------------------------------------------------------
func take_order(customer_id: int) -> void:
	var i := _customer_index(customer_id)
	if i >= 0:
		customers[i]["taken"] = true
		changed.emit()


func _customer_index(customer_id: int) -> int:
	for i in customers.size():
		if int(customers[i]["id"]) == customer_id:
			return i
	return -1


# --------------------------------------------------------------------------
# Estación 2: Comal
# --------------------------------------------------------------------------
func cook_state(cook_time: float) -> int:
	if cook_time < COOK_RAW_UNTIL:
		return Cook.RAW
	if cook_time <= COOK_BURNT_AFTER:
		return Cook.PERFECT
	return Cook.BURNT


func cook_name(state: int) -> String:
	match state:
		Cook.RAW:
			return "Cruda"
		Cook.PERFECT:
			return "En su punto"
		_:
			return "Quemada"


func comal_place_tortilla(slot: int, type: String) -> bool:
	if slot < 0 or slot >= COMAL_SLOTS or not comal[slot].is_empty() or not TORTILLAS.has(type):
		return false
	comal[slot] = {"tortilla": type, "cheese": false, "filling": "", "folded": false, "cook_time": 0.0}
	changed.emit()
	return true


func comal_add_cheese(slot: int) -> bool:
	var s := _slot(slot)
	if s.is_empty() or s["folded"] or s["cheese"]:
		return false
	s["cheese"] = true
	changed.emit()
	return true


func comal_add_filling(slot: int, filling: String) -> bool:
	var s := _slot(slot)
	if s.is_empty() or s["folded"] or s["filling"] != "" or not FILLINGS.has(filling):
		return false
	s["filling"] = filling
	changed.emit()
	return true


func comal_fold(slot: int) -> bool:
	var s := _slot(slot)
	if s.is_empty() or s["folded"] or (not s["cheese"] and s["filling"] == ""):
		return false
	s["folded"] = true
	changed.emit()
	return true


## Pasa la quesadilla doblada a la barra de salsas (se congela su cocción).
func comal_transfer(slot: int) -> bool:
	var s := _slot(slot)
	if s.is_empty() or not s["folded"]:
		return false
	grilled.append({
		"uid": _next_q,
		"tortilla": s["tortilla"],
		"cheese": s["cheese"],
		"filling": s["filling"],
		"cook_time": s["cook_time"],
		"toppings": [],
	})
	_next_q += 1
	comal[slot] = {}
	changed.emit()
	return true


func comal_discard(slot: int) -> void:
	if slot >= 0 and slot < COMAL_SLOTS and not comal[slot].is_empty():
		comal[slot] = {}
		changed.emit()


func _slot(slot: int) -> Dictionary:
	if slot < 0 or slot >= COMAL_SLOTS:
		return {}
	return comal[slot]


# --------------------------------------------------------------------------
# Estación 3: Barra de salsas
# --------------------------------------------------------------------------
func build_add_topping(index: int, topping: String) -> bool:
	if index < 0 or index >= grilled.size() or not TOPPINGS.has(topping):
		return false
	grilled[index]["toppings"].append(topping)
	changed.emit()
	return true


func build_remove_last(index: int) -> bool:
	if index < 0 or index >= grilled.size() or grilled[index]["toppings"].is_empty():
		return false
	grilled[index]["toppings"].pop_back()
	changed.emit()
	return true


func build_plate(index: int) -> bool:
	if index < 0 or index >= grilled.size():
		return false
	plated.append(grilled.pop_at(index))
	changed.emit()
	return true


func build_discard(index: int) -> void:
	if index >= 0 and index < grilled.size():
		grilled.remove_at(index)
		changed.emit()


# --------------------------------------------------------------------------
# Estación 4: Entrega y evaluación
# --------------------------------------------------------------------------
## Entrega la quesadilla `plated_index` al cliente. Devuelve el resultado ({} si es inválido).
func serve(customer_id: int, plated_index: int) -> Dictionary:
	var ci := _customer_index(customer_id)
	if ci < 0 or plated_index < 0 or plated_index >= plated.size():
		return {}
	var c: Dictionary = customers[ci]
	if not c["taken"]:
		return {}
	var q: Dictionary = plated[plated_index]
	var ratio := float(c["patience"]) / float(c["patience_max"])
	var res := evaluate(c["order"], q, ratio)
	res["customer_name"] = c["name"]
	res["customer_id"] = customer_id

	customers.remove_at(ci)
	plated.remove_at(plated_index)
	money += float(res["payment"]) + float(res["tip"])
	tips += float(res["tip"])
	score += int(res["total"])
	_score_today += int(res["total"])
	served_today += 1
	finished_today += 1

	var stars: int = res["stars"]
	_change_reputation([-4, -4, -2, 0, 2, 3][stars])
	stats_changed.emit()
	order_evaluated.emit(res)
	changed.emit()
	return res


## Compara la quesadilla con el ticket. Total 0-100.
func evaluate(order: Dictionary, q: Dictionary, patience_ratio: float) -> Dictionary:
	var rows: Array = []
	var total := 0

	total += _row(rows, "Tortilla", 10 if q["tortilla"] == order["tortilla"] else 0, 10)
	total += _row(rows, "Queso", 10 if q["cheese"] == order["cheese"] else 0, 10)
	total += _row(rows, "Guisado", 20 if q["filling"] == order["filling"] else 0, 20)

	var want: Array = order["toppings"]
	var got: Array = q["toppings"]
	var union: Array = want.duplicate()
	var inter := 0
	for t in got:
		if not union.has(t):
			union.append(t)
	for t in want:
		if got.has(t):
			inter += 1
	var jaccard := 1.0 if union.is_empty() else float(inter) / float(union.size())
	total += _row(rows, "Toppings", int(round(15.0 * jaccard)), 15)

	var order_pts := 0
	if got == want:
		order_pts = 10
	elif jaccard == 1.0 and got.size() == want.size():
		order_pts = 4
	total += _row(rows, "Orden de toppings", order_pts, 10)

	var cs := cook_state(float(q["cook_time"]))
	var cook_pts := 20 if cs == Cook.PERFECT else (6 if cs == Cook.RAW else 0)
	total += _row(rows, "Cocción (%s)" % cook_name(cs), cook_pts, 20)

	total += _row(rows, "Tiempo de espera", int(round(15.0 * clampf(patience_ratio, 0.0, 1.0))), 15)

	var price := order_price(order)
	var payment := snappedf(price * total / 100.0, 0.5)
	var tip := snappedf(price * 0.5 * maxf(0.0, (total - 60) / 40.0), 0.5)
	return {
		"total": total,
		"stars": clampi(int(round(total / 20.0)), 0, 5),
		"breakdown": rows,
		"price": price,
		"payment": payment,
		"tip": tip,
		"cook": cs,
	}


func _row(rows: Array, label: String, pts: int, max_pts: int) -> int:
	rows.append({"label": label, "pts": pts, "max": max_pts})
	return pts


# --------------------------------------------------------------------------
# Texto (tickets y resúmenes)
# --------------------------------------------------------------------------
func order_to_text(o: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Tortilla: %s" % TORTILLAS[o["tortilla"]]["name"])
	lines.append("Queso: %s" % ("Sí" if o["cheese"] else "No"))
	lines.append("Guisado: %s" % (FILLINGS[o["filling"]]["name"] if o["filling"] != "" else "Sin guisado"))
	if (o["toppings"] as Array).is_empty():
		lines.append("Sin toppings")
	else:
		lines.append("Toppings (en orden):")
		var i := 1
		for t: String in o["toppings"]:
			lines.append("  %d. %s" % [i, TOPPINGS[t]["name"]])
			i += 1
	return "\n".join(lines)


func order_summary(o: Dictionary) -> String:
	return "%s · %s · %s · %s" % [
		TORTILLAS[o["tortilla"]]["name"],
		"con queso" if o["cheese"] else "sin queso",
		FILLINGS[o["filling"]]["name"] if o["filling"] != "" else "sin guisado",
		_toppings_text(o["toppings"]),
	]


func quesadilla_summary(q: Dictionary) -> String:
	return "%s · %s · %s · %s · %s" % [
		TORTILLAS[q["tortilla"]]["name"],
		"queso" if q["cheese"] else "sin queso",
		FILLINGS[q["filling"]]["name"] if q["filling"] != "" else "sin guisado",
		_toppings_text(q["toppings"]),
		cook_name(cook_state(float(q["cook_time"]))),
	]


func _toppings_text(list: Array) -> String:
	if list.is_empty():
		return "sin toppings"
	var names := PackedStringArray()
	for t: String in list:
		names.append(TOPPINGS[t]["name"])
	return ", ".join(names)

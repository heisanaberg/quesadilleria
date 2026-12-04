extends SceneTree
## Prueba de humo headless:
##   godot --headless --path . --script res://tests/smoke_test.gd

var _fails := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		_fails += 1
		print("  FAIL ", msg)

func _initialize() -> void:
	await process_frame   # los autoloads se agregan al árbol tras _initialize
	var gm: Node = root.get_node("/root/GameManager")
	gm.new_game()

	print("Pipeline completo")
	gm._spawn_customer()
	var c: Dictionary = gm.customers[0]
	var o: Dictionary = c["order"]
	gm.take_order(c["id"])
	_check(gm.customers[0]["taken"], "tomar orden")
	_check(gm.comal_place_tortilla(0, o["tortilla"]), "colocar tortilla")
	_check(not gm.comal_place_tortilla(0, "maiz"), "no sobreponer tortilla")
	if o["cheese"]:
		_check(gm.comal_add_cheese(0), "agregar queso")
	if o["filling"] != "":
		_check(gm.comal_add_filling(0, o["filling"]), "agregar guisado")
	_check(gm.comal_fold(0), "doblar")
	_check(not gm.comal_add_cheese(0), "no agregar queso tras doblar")
	gm.comal[0]["cook_time"] = 8.0
	_check(gm.comal_transfer(0), "pasar a barra")
	for t in o["toppings"]:
		gm.build_add_topping(0, t)
	_check(gm.build_plate(0), "emplatar")
	var res: Dictionary = gm.serve(c["id"], 0)
	_check(res.get("total", -1) == 100 or res.get("total", -1) >= 85, "pedido perfecto >= 85 (total=%s)" % res.get("total"))
	_check(res.get("stars", 0) >= 4, "estrellas >= 4")
	_check(gm.money > 0.0, "ganó dinero")

	print("Evaluación de errores")
	var bad := {"tortilla": "maiz" if o["tortilla"] != "maiz" else "harina", "cheese": not o["cheese"],
		"filling": "", "cook_time": 20.0, "toppings": []}
	var r2: Dictionary = gm.evaluate(o, bad, 0.0)
	_check(r2["total"] < 40, "pedido malo < 40 (total=%d)" % r2["total"])

	print("Paciencia / día")
	gm.customers.clear()
	gm._spawn_customer()
	gm.customers[0]["patience"] = 0.01
	var rep: int = gm.reputation
	gm._update_customers(1.0)
	_check(gm.customers.is_empty() and gm.reputation < rep, "cliente se va y baja reputación")

	print("Escena principal")
	gm.new_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	_check(main.get_child_count() > 0, "main instanciado con estaciones")
	gm._spawn_customer()
	await process_frame
	gm.comal_place_tortilla(1, "maiz")
	await process_frame
	await process_frame

	print("FALLOS: ", _fails)
	quit(1 if _fails > 0 else 0)

extends SceneTree
## Captura las 4 estaciones (requiere ventana, no headless):
##   godot --path . --script res://tests/screenshots.gd -- /ruta/salida

var out := "/tmp"

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	await process_frame
	var gm: Node = root.get_node("/root/GameManager")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	for i in 4:
		gm._spawn_customer()
	await create_timer(2.5).timeout
	gm.take_order(gm.customers[0]["id"])
	gm.take_order(gm.customers[1]["id"])
	gm.customers[2]["patience"] = 12.0
	await create_timer(1.0).timeout
	await _shot("1_comanda")

	var btns: Array = main.get("_nav")
	btns[1].pressed.emit()
	var o: Dictionary = gm.customers[0]["order"]
	gm.comal_place_tortilla(0, o["tortilla"])
	gm.comal_add_cheese(0)
	gm.comal_add_filling(0, "tinga")
	gm.comal_fold(0)
	gm.comal[0]["cook_time"] = 0.0
	gm.comal_place_tortilla(1, "maiz")
	gm.comal_add_cheese(1)
	gm.comal_add_filling(1, "rajas")
	gm.comal_place_tortilla(2, "harina")
	gm.comal_add_cheese(2)
	gm.comal_fold(2)
	gm.comal_place_tortilla(3, "maiz")
	gm.comal_add_cheese(3)
	gm.comal_fold(3)
	await create_timer(1.0).timeout
	gm.comal[0]["cook_time"] = 6.8
	gm.comal[1]["cook_time"] = 3.0
	gm.comal[2]["cook_time"] = 9.0
	gm.comal[3]["cook_time"] = 14.5
	await create_timer(1.6).timeout
	await _shot("2_comal")

	gm.comal_transfer(0)
	btns[2].pressed.emit()
	await create_timer(0.4).timeout
	for t in ["crema", "queso_rallado", "cebolla_cilantro", "salsa_verde", "salsa_roja"]:
		gm.build_add_topping(0, t)
	await create_timer(1.0).timeout
	await _shot("3_salsas")

	gm.build_plate(0)
	btns[3].pressed.emit()
	await create_timer(0.3).timeout
	var ss: Node = main.get("_stations")[3]
	ss.call("_pick_customer", gm.customers[0]["id"])
	ss.call("_pick_plated", 0)
	await create_timer(1.2).timeout
	await _shot("4_entrega_antes")
	ss.call("_on_deliver")
	await create_timer(2.2).timeout
	await _shot("4_entrega_despues")
	quit(0)

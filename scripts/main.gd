extends Control
## Escena principal: barra de navegación superior + las 4 estaciones.

const STATION_SCENES: Array[PackedScene] = [
	preload("res://scenes/stations/order_station.tscn"),
	preload("res://scenes/stations/grill_station.tscn"),
	preload("res://scenes/stations/build_station.tscn"),
	preload("res://scenes/stations/serve_station.tscn"),
]

@onready var _stations_root: Control = %Stations
@onready var _stats: Label = %StatsLabel
@onready var _nav: Array[Button] = [%BtnOrder, %BtnGrill, %BtnBuild, %BtnServe]

var _stations: Array[Control] = []
var _overlay: ColorRect
var _overlay_title: Label
var _overlay_body: Label
var _overlay_button: Button
var _game_is_over := false


func _ready() -> void:
	for i in STATION_SCENES.size():
		var s := STATION_SCENES[i].instantiate() as Control
		_stations_root.add_child(s)
		_stations.append(s)
		_nav[i].pressed.connect(_show_station.bind(i))
	_build_overlay()

	GameManager.stats_changed.connect(_update_stats)
	GameManager.changed.connect(_update_stats)
	GameManager.day_ended.connect(_on_day_ended)
	GameManager.game_over.connect(_on_game_over)

	_show_station(0)
	GameManager.new_game()
	_update_stats()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var i: int = event.keycode - KEY_1
		if i >= 0 and i < _stations.size():
			_show_station(i)


func _show_station(index: int) -> void:
	for i in _stations.size():
		_stations[i].visible = (i == index)
		_nav[i].disabled = (i == index)


func _update_stats() -> void:
	_stats.text = "Día %d  ·  Clientes %d/%d  ·  $%.2f  ·  Propinas $%.2f  ·  Rep %d  ·  Pts %d" % [
		GameManager.day, GameManager.finished_today, GameManager.day_quota,
		GameManager.money, GameManager.tips, GameManager.reputation, GameManager.score]


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.7)
	_overlay.anchor_right = 1.0
	_overlay.anchor_bottom = 1.0
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.anchor_right = 1.0
	center.anchor_bottom = 1.0
	_overlay.add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	_overlay_title = Label.new()
	_overlay_title.add_theme_font_size_override("font_size", 30)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_overlay_title)
	_overlay_body = Label.new()
	_overlay_body.add_theme_font_size_override("font_size", 20)
	v.add_child(_overlay_body)
	_overlay_button = Button.new()
	_overlay_button.custom_minimum_size = Vector2(0, 52)
	_overlay_button.pressed.connect(_on_overlay_button)
	v.add_child(_overlay_button)


func _on_day_ended(s: Dictionary) -> void:
	_game_is_over = false
	_overlay_title.text = "Fin del día %d" % s["day"]
	_overlay_body.text = "Clientes atendidos: %d\nClientes perdidos: %d\nGanancias: $%.2f\nPropinas: $%.2f\nPuntos del día: %d\nReputación: %d" % [
		s["served"], s["lost"], s["earned"], s["tips"], s["score"], s["reputation"]]
	_overlay_button.text = "Siguiente día →"
	_overlay.visible = true


func _on_game_over(s: Dictionary) -> void:
	_game_is_over = true
	_overlay_title.text = "¡Se cerró la quesadillería!"
	_overlay_body.text = "Tu reputación llegó a 0 en el día %d.\nDinero total: $%.2f\nPuntos: %d" % [
		s["day"], s["total_money"], GameManager.score]
	_overlay_button.text = "Empezar de nuevo"
	_overlay.visible = true


func _on_overlay_button() -> void:
	_overlay.visible = false
	if _game_is_over:
		GameManager.new_game()
	else:
		GameManager.next_day()
	_update_stats()

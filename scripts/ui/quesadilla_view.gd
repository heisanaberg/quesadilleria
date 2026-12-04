extends Node2D
## Quesadilla dibujada con polígonos y animada (sin arte).
## Origen = centro. Recibe un diccionario de quesadilla con set_data() cada frame
## (o snap() para mostrar un estado final sin animar).

const _BLOBS := [
	Vector2(-0.35, -0.2), Vector2(0.3, -0.3), Vector2(0.0, 0.1), Vector2(-0.3, 0.35),
	Vector2(0.35, 0.3), Vector2(-0.05, -0.55), Vector2(0.55, 0.0), Vector2(-0.58, 0.05),
]

var r := 70.0
var data: Dictionary = {}
var fold := 0.0
var cheese_a := 0.0
var filling_a := 0.0
var top_a: Array = []
var drop := 0.0
var show_ring := false
var show_plate := false
var steam_enabled := false

var _want: Dictionary = {}
var _active := false
var _t := 0.0
var _steam: Array = []


func _want_for(d: Dictionary) -> Dictionary:
	return {
		"fold": 1.0 if d.get("folded", true) else 0.0,
		"cheese": 1.0 if d.get("cheese", false) else 0.0,
		"filling": 1.0 if d.get("filling", "") != "" else 0.0,
		"tops": (d.get("toppings", []) as Array).size(),
	}


func _clear() -> void:
	_active = false
	data = {}
	fold = 0.0
	cheese_a = 0.0
	filling_a = 0.0
	top_a = []
	drop = 0.0
	_want = {}
	_steam.clear()
	queue_redraw()


## Muestra el estado final de `d` sin animación.
func snap(d: Dictionary) -> void:
	if d.is_empty():
		_clear()
		return
	data = d
	_active = true
	_want = _want_for(d)
	fold = _want["fold"]
	cheese_a = _want["cheese"]
	filling_a = _want["filling"]
	top_a = []
	for i in int(_want["tops"]):
		top_a.append(1.0)
	drop = 0.0
	queue_redraw()


## Actualiza el estado mostrado; las diferencias se animan con tweens.
func set_data(d: Dictionary) -> void:
	if d.is_empty():
		if _active:
			_clear()
		return
	data = d
	var w := _want_for(d)
	if not _active:
		_active = true
		_want = {"fold": 0.0, "cheese": 0.0, "filling": 0.0, "tops": 0}
		fold = 0.0
		cheese_a = 0.0
		filling_a = 0.0
		top_a = []
		drop = 1.0
		var tw := create_tween()
		tw.tween_property(self, "drop", 0.0, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if w["fold"] != _want["fold"]:
		_want["fold"] = w["fold"]
		_pop("fold", w["fold"], 0.45)
	if w["cheese"] != _want["cheese"]:
		_want["cheese"] = w["cheese"]
		_pop("cheese_a", w["cheese"], 0.35)
	if w["filling"] != _want["filling"]:
		_want["filling"] = w["filling"]
		_pop("filling_a", w["filling"], 0.35)
	var n: int = w["tops"]
	while top_a.size() > n:
		top_a.pop_back()
	while top_a.size() < n:
		var idx := top_a.size()
		top_a.append(0.0)
		var tw2 := create_tween()
		tw2.tween_method(_set_top.bind(idx), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_want["tops"] = n


func _pop(prop: String, to: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, prop, to, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_top(v: float, idx: int) -> void:
	if idx < top_a.size():
		top_a[idx] = v


func _process(delta: float) -> void:
	_t += delta
	if not _active:
		return
	if steam_enabled:
		var ct := float(data.get("cook_time", 0.0))
		if ct > 1.5:
			var burnt := ct > GameManager.COOK_BURNT_AFTER
			var rate := 9.0 if burnt else 3.5
			if randf() < rate * delta:
				_steam.append({
					"p": Vector2(randf_range(-r * 0.5, r * 0.5), -r * 0.3),
					"v": Vector2(randf_range(-8.0, 8.0), -randf_range(30.0, 55.0)),
					"life": 0.0, "max": randf_range(0.9, 1.5),
					"s": randf_range(6.0, 12.0), "dark": burnt,
				})
	for i in range(_steam.size() - 1, -1, -1):
		var s: Dictionary = _steam[i]
		s["life"] = float(s["life"]) + delta
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
		if float(s["life"]) >= float(s["max"]):
			_steam.remove_at(i)
	queue_redraw()


# ---------------------------------------------------------------- dibujo
func _cook_color(t: float, base: Color) -> Color:
	var golden := Color(0.9, 0.68, 0.3)
	var brown := Color(0.6, 0.36, 0.13)
	var black := Color(0.1, 0.07, 0.05)
	var raw := GameManager.COOK_RAW_UNTIL
	var burnt := GameManager.COOK_BURNT_AFTER
	if t < raw:
		return base.lerp(golden, t / raw * 0.9)
	var mid := golden.lerp(brown, 0.6)
	if t <= burnt:
		return golden.lerp(mid, (t - raw) / (burnt - raw))
	return mid.lerp(black, clampf((t - burnt) / 5.0, 0.0, 1.0))


func _tp(p: Vector2, f: float) -> Vector2:
	if p.y > 0.0:
		p.y *= 1.0 - 0.96 * f
	return p


func _rnd(i: int, k: float) -> float:
	return fposmod(sin(float(i) * 12.9898 + k * 78.233) * 43758.5453, 1.0)


func _scatter(i: int, k: int) -> Vector2:
	var p := Vector2((_rnd(i * 31 + k, 1.0) - 0.5) * 1.4 * r, -(0.12 + _rnd(i * 17 + k, 2.0) * 0.6) * r)
	if p.length() > r * 0.82:
		p *= (r * 0.82) / p.length()
	return p


func _draw() -> void:
	if not _active:
		return
	var d := data
	var ct := float(d.get("cook_time", 0.0))
	var base: Color = GameManager.TORTILLAS[d["tortilla"]]["color"]
	var col := _cook_color(ct, base)
	var f := fold
	var dy := -drop * 220.0
	var al := 1.0 - drop * 0.5

	if show_plate:
		draw_set_transform(Vector2(0.0, dy + r * 0.3), 0.0, Vector2(1.0, 0.78))
		draw_circle(Vector2.ZERO, r * 1.4, Color(0.97, 0.97, 0.97, al))
		draw_arc(Vector2.ZERO, r * 1.4, 0.0, TAU, 48, Color(0.72, 0.72, 0.78, al), 3.0)
		draw_circle(Vector2.ZERO, r * 1.1, Color(0.91, 0.91, 0.94, al))
	else:
		draw_set_transform(Vector2(0.0, dy + r * 0.85), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, r * 1.05, Color(0, 0, 0, 0.25 * al))

	draw_set_transform(Vector2(0.0, dy + r * 0.28 * f), 0.0, Vector2.ONE)
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(_tp(Vector2(cos(a), sin(a)) * r, f))
	var c2 := Color(col.r, col.g, col.b, al)
	draw_colored_polygon(pts, c2)

	# marcas de comal
	if ct > 2.5:
		var ma := clampf((ct - 2.5) / 8.0, 0.0, 0.6)
		for yo in [-0.55, -0.25, 0.05, 0.35, 0.62]:
			if yo > 0.0 and f > 0.9:
				continue
			var y: float = yo * r
			var hw := sqrt(maxf(0.0, r * r - y * y)) * 0.9
			draw_line(_tp(Vector2(-hw, y), f), _tp(Vector2(hw, y), f), Color(0.15, 0.08, 0.03, ma * al), 4.0)

	# queso
	if cheese_a > 0.08:
		var cp := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			var rr := r * 0.78 * cheese_a * (1.0 + 0.09 * sin(a * 5.0) * (1.0 - f))
			cp.append(_tp(Vector2(cos(a), sin(a)) * rr, f))
		var cc: Color = GameManager.CHEESE["color"]
		draw_colored_polygon(cp, Color(cc.r, cc.g, cc.b, 0.95 * al))

	# guisado
	if filling_a > 0.05 and d.get("filling", "") != "":
		var fc: Color = GameManager.FILLINGS[d["filling"]]["color"]
		for i in _BLOBS.size():
			var bp := _tp((_BLOBS[i] as Vector2) * r * 0.8, f)
			draw_circle(bp, r * 0.13 * filling_a, fc.darkened(0.1 * (i % 3)))

	# queso derretido en el borde
	if cheese_a > 0.5 and f > 0.8:
		var cc2: Color = GameManager.CHEESE["color"]
		draw_line(Vector2(-r * 0.88, 0.0), Vector2(r * 0.88, 0.0), Color(cc2.r, cc2.g, cc2.b, 0.9), 6.0)

	# contorno
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, col.darkened(0.45), 3.0)

	# toppings (solo sobre la quesadilla doblada)
	if f > 0.5:
		var tops: Array = d.get("toppings", [])
		for i in mini(top_a.size(), tops.size()):
			_draw_topping(str(tops[i]), i, float(top_a[i]))

	# anillo de cocción
	draw_set_transform(Vector2(0.0, dy), 0.0, Vector2.ONE)
	if show_ring:
		var total := GameManager.COOK_BURNT_AFTER * 1.25
		var frac := clampf(ct / total, 0.0, 1.0)
		var rc := Color(0.95, 0.9, 0.4)
		if ct > GameManager.COOK_BURNT_AFTER:
			rc = Color(0.95, 0.25, 0.2)
		elif ct >= GameManager.COOK_RAW_UNTIL:
			rc = Color(0.4, 0.9, 0.4)
		draw_arc(Vector2.ZERO, r + 14.0, 0.0, TAU, 48, Color(0, 0, 0, 0.35), 8.0)
		if frac > 0.001:
			draw_arc(Vector2.ZERO, r + 14.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, rc, 8.0)
		for mark in [GameManager.COOK_RAW_UNTIL, GameManager.COOK_BURNT_AFTER]:
			var ang: float = -PI / 2.0 + TAU * (mark / total)
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(dir * (r + 6.0), dir * (r + 22.0), Color.WHITE, 3.0)

	# humo / vapor
	for s: Dictionary in _steam:
		var life: float = s["life"] / s["max"]
		var sc := Color(0.1, 0.1, 0.1, 0.5 * (1.0 - life)) if s["dark"] else Color(1, 1, 1, 0.45 * (1.0 - life))
		draw_circle(s["p"], float(s["s"]) * (1.0 + life), sc)


func _draw_topping(key: String, i: int, a: float) -> void:
	if a <= 0.01:
		return
	var tc: Color = GameManager.TOPPINGS[key]["color"]
	match key:
		"crema":
			for k in 3:
				var line := PackedVector2Array()
				var y0 := -r * (0.2 + 0.18 * k)
				for s in 11:
					var x := lerpf(-r * 0.55, r * 0.55, s / 10.0)
					line.append(Vector2(x, y0 + (6.0 if s % 2 == 0 else -6.0)))
				draw_polyline(line, Color(tc.r, tc.g, tc.b, a), 5.0 * a)
		"queso_rallado":
			for k in 28:
				draw_circle(_scatter(i, k), 3.0 * a, Color(tc.r, tc.g, tc.b, a))
		"cebolla_cilantro":
			for k in 22:
				var p := _scatter(i, k)
				var bit := Color(0.25, 0.65, 0.25, a) if k % 2 == 0 else Color(0.97, 0.97, 0.9, a)
				draw_rect(Rect2(p - Vector2(2.5, 1.5) * a, Vector2(5.0, 3.0) * a), bit)
		_:
			var wave := PackedVector2Array()
			var y1 := -r * (0.3 + 0.07 * (i % 4))
			for s in 17:
				var x := lerpf(-r * 0.6, r * 0.6, s / 16.0)
				wave.append(Vector2(x, y1 + sin(x * 0.09 + float(i)) * 7.0))
			draw_polyline(wave, Color(tc.r, tc.g, tc.b, a), 9.0 * a)

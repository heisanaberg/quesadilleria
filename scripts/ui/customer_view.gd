extends Node2D
## Cliente dibujado con polígonos (sin arte). Origen = pies.

const SKINS := [Color(1.0, 0.84, 0.7), Color(0.93, 0.74, 0.56), Color(0.78, 0.56, 0.38), Color(0.55, 0.38, 0.26)]
const HAIRS := [Color(0.1, 0.08, 0.06), Color(0.45, 0.25, 0.1), Color(0.9, 0.75, 0.25), Color(0.7, 0.2, 0.1), Color(0.35, 0.35, 0.4)]
const SHIRTS := [Color(0.85, 0.2, 0.2), Color(0.2, 0.55, 0.85), Color(0.3, 0.7, 0.4), Color(0.95, 0.6, 0.15), Color(0.6, 0.35, 0.8), Color(0.9, 0.4, 0.6)]
const PANTS := [Color(0.2, 0.25, 0.4), Color(0.3, 0.3, 0.3), Color(0.45, 0.3, 0.2), Color(0.25, 0.4, 0.35)]
const INK := Color(0.12, 0.08, 0.06)

var customer_id := 0
var skin := Color.WHITE
var hair := Color.BLACK
var shirt := Color.RED
var pants := Color.BLUE
var hair_style := 0

var patience_ratio := 1.0
var face_override := -1.0    ## 0 enojado, 0.5 neutro, 1 feliz; -1 = según paciencia
var bubble := 0              ## 0 nada, 1 "!" (quiere ordenar), 2 ya ordenó
var show_bar := true
var walking := false
var selected := false
var hover := false
var stars := -1
var stars_t := 0.0
var tween: Tween

var _t := 0.0


func setup(id: int) -> void:
	customer_id = id
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919 + 13
	skin = SKINS[rng.randi() % SKINS.size()]
	hair = HAIRS[rng.randi() % HAIRS.size()]
	shirt = SHIRTS[rng.randi() % SHIRTS.size()]
	pants = PANTS[rng.randi() % PANTS.size()]
	hair_style = rng.randi() % 5
	_t = rng.randf() * 10.0


func show_stars(n: int) -> void:
	stars = n
	stars_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "stars_t", 1.0, 1.0)


func hit_rect() -> Rect2:
	return Rect2(position + Vector2(-46.0, -236.0), Vector2(92.0, 236.0))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _mood() -> float:
	if face_override >= 0.0:
		return face_override
	if patience_ratio > 0.55:
		return 1.0
	if patience_ratio > 0.25:
		return 0.5
	return 0.0


func _limb(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a, b, col, w)
	draw_circle(a, w * 0.5, col)
	draw_circle(b, w * 0.5, col)
	draw_circle(b + (b - a).normalized() * 6.0, 7.0, skin)


func _cap(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 17:
		var ang := PI + PI * k / 16.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, col)


func _star(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var ang := -PI / 2.0 + k * PI / 5.0
		var rr := rad if k % 2 == 0 else rad * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var m := _mood()
	var font := ThemeDB.fallback_font

	# sombra / selección en el piso
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 42.0, Color(0, 0, 0, 0.22))
	if selected:
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.3), 6.0)
	elif hover:
		draw_arc(Vector2.ZERO, 52.0, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 5.0)

	var step := sin(_t * 14.0) if walking else 0.0
	var bob := absf(step) * 5.0 if walking else sin(_t * 2.0) * 1.5
	draw_set_transform(Vector2(0.0, -bob), step * 0.04, Vector2.ONE)

	# piernas y zapatos
	draw_rect(Rect2(-22, -64, 18, 54), pants)
	draw_rect(Rect2(4, -64, 18, 54), pants)
	draw_rect(Rect2(-30.0 + step * 5.0, -12, 32, 12), Color.WHITE)
	draw_rect(Rect2(-2.0 - step * 5.0, -12, 32, 12), Color.WHITE)
	# torso
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -134), Vector2(26, -134), Vector2(34, -62), Vector2(-34, -62)]), shirt)
	# brazos
	var sw := step * 10.0
	_limb(Vector2(-28, -126), Vector2(-44, -82 + sw), shirt, 14.0)
	_limb(Vector2(28, -126), Vector2(44, -82 - sw), shirt, 14.0)
	# pelo largo (atrás de la cabeza)
	if hair_style == 1:
		draw_rect(Rect2(-40, -196, 80, 74), hair)
	# cabeza
	var hc := Vector2(0, -168)
	draw_circle(hc + Vector2(-36, 2), 7.0, skin)
	draw_circle(hc + Vector2(36, 2), 7.0, skin)
	draw_circle(hc, 36.0, skin)
	# pelo / gorra
	match hair_style:
		0:
			_cap(hc, 38.0, hair)
		1:
			_cap(hc, 38.0, hair)
		2:
			_cap(hc, 38.0, hair)
			draw_circle(Vector2(0, -208), 15.0, hair)
		3:
			_cap(hc, 38.0, hair)
			for k in range(-2, 3):
				draw_colored_polygon(PackedVector2Array([
					Vector2(k * 14.0 - 8.0, -196), Vector2(k * 14.0 + 8.0, -196), Vector2(k * 14.0, -224)]), hair)
		_:
			_cap(hc, 39.0, shirt.darkened(0.1))
			draw_rect(Rect2(0, -174, 54, 9), shirt.darkened(0.1))
	# cara
	draw_circle(Vector2(-13, -168), 8.0, Color.WHITE)
	draw_circle(Vector2(13, -168), 8.0, Color.WHITE)
	draw_circle(Vector2(-12, -167), 4.5, INK)
	draw_circle(Vector2(14, -167), 4.5, INK)
	if m < 0.34:
		draw_line(Vector2(-23, -187), Vector2(-5, -179), INK, 4.0)
		draw_line(Vector2(23, -187), Vector2(5, -179), INK, 4.0)
		draw_arc(Vector2(0, -143), 11.0, PI + 0.3, TAU - 0.3, 12, INK, 3.5)
	elif m < 0.9:
		draw_line(Vector2(-21, -184), Vector2(-6, -185), INK, 3.5)
		draw_line(Vector2(21, -184), Vector2(6, -185), INK, 3.5)
		draw_line(Vector2(-9, -150), Vector2(9, -150), INK, 3.5)
	else:
		draw_line(Vector2(-21, -186), Vector2(-6, -188), INK, 3.5)
		draw_line(Vector2(21, -186), Vector2(6, -188), INK, 3.5)
		draw_arc(Vector2(0, -154), 12.0, 0.2, PI - 0.2, 12, INK, 3.5)
		draw_circle(Vector2(-24, -156), 6.0, Color(1.0, 0.5, 0.5, 0.45))
		draw_circle(Vector2(24, -156), 6.0, Color(1.0, 0.5, 0.5, 0.45))

	# ---- elementos fijos sobre la cabeza
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if show_bar:
		draw_rect(Rect2(-35, -244, 70, 11), Color(0, 0, 0, 0.55))
		var pc := Color(0.95, 0.3, 0.25).lerp(Color(0.4, 0.9, 0.4), clampf(patience_ratio, 0.0, 1.0))
		draw_rect(Rect2(-33, -242, 66.0 * clampf(patience_ratio, 0.0, 1.0), 7), pc)
	if bubble > 0:
		draw_rect(Rect2(-30, -298, 60, 40), Color.WHITE)
		draw_rect(Rect2(-30, -298, 60, 40), INK, false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -258), Vector2(8, -258), Vector2(0, -248)]), Color.WHITE)
		if bubble == 1:
			draw_string(font, Vector2(-30, -267), "!", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 34, Color(0.85, 0.2, 0.15))
		else:
			draw_rect(Rect2(-12, -292, 24, 28), Color(1, 0.98, 0.85))
			draw_rect(Rect2(-12, -292, 24, 28), INK, false, 1.5)
			for k in 3:
				draw_line(Vector2(-7, -285 + k * 8), Vector2(7, -285 + k * 8), INK, 1.5)
	if stars >= 0:
		var rise := stars_t * 20.0
		for k in 5:
			var a := clampf(stars_t * 6.0 - k, 0.0, 1.0)
			if a > 0.0:
				var col := Color(1.0, 0.82, 0.15) if k < stars else Color(0.6, 0.6, 0.62)
				_star(Vector2(-60.0 + k * 30.0, -330.0 - rise), 14.0 * a, col)

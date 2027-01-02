class_name IslandChart
extends Control
## The paper map. Every coast on it was drawn by your own boat going round the island.

signal chosen(p: Vector2i)
const PAPER := Color("f4e2b4")
const INK := Color("5a3a24")
var game: IslandGame
var view: IslandStage
## Number of a finished sea, or -1 for the sea where you are.
var old := -1
var _map := {}
var _homes := {}
var _world := {}
var _goods := {}
var _art := {}
var _from := Vector2.INF

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_PASS
	clip_contents = true
	if old >= 0:
		var m := game.make(old)
		_world = m.world
		_goods = m.goods
		_map = game.album[old].map
		_homes = game.album[old].homes
	for id in game.cfg.finds + ["arch"]:
		_art[id] = load("res://assets/finds/%s.webp" % id)
	for s in game.cfg.seas:
		for g in s.goods:
			_art[g] = load("res://assets/goods/%s.webp" % g)
	_shape()
	resized.connect(_shape)

func _shape() -> void:
	custom_minimum_size.y = minf(size.x, 640.0) if old < 0 else minf(size.x * 0.5, 320.0)

func cell() -> float:
	return (minf(size.x, size.y) - 30.0) / (int(game.cfg.radius) * 2 + 1)

func spot(p: Vector2) -> Vector2:
	return size * 0.5 + p * cell()

func place_at(at: Vector2) -> Vector2i:
	return Vector2i(((at - size * 0.5) / cell()).round())

func _process(_d: float) -> void:
	if old < 0:
		queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if old < 0 and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_from = e.position
		elif _from.distance_to(e.position) < 14.0:
			chosen.emit(place_at(e.position))

static func _wobble(i: int) -> float:
	return sin(i * 12.9) * 0.5

func _draw() -> void:
	if old < 0:
		_world = game.world
		_goods = game.goods
		_map = game.map
		_homes = game.homes
	var c := cell()
	var box := Rect2(size * 0.5 - Vector2.ONE * (c * (int(game.cfg.radius) + 0.5) + 12.0), Vector2.ONE * (c * (int(game.cfg.radius) * 2 + 1) + 24.0))
	draw_style_box(BTUI.box(PAPER, 10, 0, 4, Color("c8a86a")), box)
	var r := int(game.cfg.radius)
	for i in range(-r, r + 2):
		var a := spot(Vector2(i - 0.5, -r - 0.5))
		var b := spot(Vector2(i - 0.5, r + 0.5))
		draw_line(a, b, Color(INK, 0.1), 2.0)
		draw_line(spot(Vector2(-r - 0.5, i - 0.5)), spot(Vector2(r + 0.5, i - 0.5)), Color(INK, 0.1), 2.0)
	for p: Vector2i in _map:
		draw_rect(Rect2(spot(Vector2(p)) - Vector2.ONE * c * 0.5, Vector2.ONE * c), Color("8fd0d0", 0.42))
	# Trade routes.
	var stops: Array = [Vector2i.ZERO] + _homes.keys()
	if stops.size() > 1:
		for i in stops.size():
			draw_dashed_line(spot(Vector2(stops[i])), spot(Vector2(stops[(i + 1) % stops.size()])), Color("c8402a"), 3.0, 9.0)
	for p: Vector2i in _map:
		_place(p, 1.0, c)
	if old < 0:
		if game.is_busy():
			if game.there:
				_place(game.target, game.progress(), c)
			var x := spot(Vector2(game.target))
			for k in [Vector2(1, 1), Vector2(-1, 1)]:
				draw_line(x - k * 9.0, x + k * 9.0, Color("d8402a"), 5.0, true)
		for q: Vector2i in game.edge():
			if q != game.target:
				draw_circle(spot(Vector2(q)), 3.5, Color(INK, 0.35), true, -1.0, true)
		var b := spot(Vector2(view.pos.x, view.pos.z) / IslandStage.GAP)
		var d := Vector2(sin(view._way), cos(view._way))
		var s := Vector2(d.y, -d.x)
		draw_colored_polygon(PackedVector2Array([b + d * 15.0, b + s * 9.0 - d * 9.0, b - d * 4.0, b - s * 9.0 - d * 9.0]), Color("1f5fb8"))

func _place(p: Vector2i, done: float, c: float) -> void:
	var m := spot(Vector2(p))
	var what: String = "isle" if p == Vector2i.ZERO else _world[p]
	if what == "sea":
		for i in 2:
			draw_arc(m + Vector2((i - 0.5) * 16.0, _wobble(p.x + i * 3) * 9.0), 6.0, PI * 1.1, PI * 1.9, 8, Color("3a8a9a", 0.5), 2.0, true)
		return
	if what != "isle":
		if done >= 1.0:
			draw_texture_rect(_art[what], Rect2(m - Vector2.ONE * c * 0.33, Vector2.ONE * c * 0.66), false)
		return
	var id := view.isle_model(p, old)
	var coast := view.coast(id)
	var pts := PackedVector2Array()
	var n := coast.size()
	for i in n + 1:
		var a := TAU * i / n + view.isle_turn(p)
		pts.append(m + Vector2(sin(a), cos(a)) * coast[i % n] / IslandStage.GAP * c * 1.16)
	if done >= 1.0:
		draw_colored_polygon(pts.slice(0, n), Color("a8cc7a") if _homes.has(p) or p == Vector2i.ZERO else Color("e8cf8a"))
	var k := maxi(int(n * done), 0)
	if k > 0:
		draw_polyline(pts.slice(0, k + 1), INK, 3.5, true)
	if done >= 1.0 and _goods.has(p):
		draw_texture_rect(_art[_goods[p]], Rect2(m - Vector2.ONE * c * 0.27, Vector2.ONE * c * 0.54), false)
	elif p == Vector2i.ZERO and done >= 1.0:
		draw_line(m + Vector2(0, 10), m + Vector2(0, -14), INK, 3.0, true)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -15), m + Vector2(17, -9), m + Vector2(0, -3)]), Color("d8402a"))

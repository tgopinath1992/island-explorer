class_name IslandStage
extends BTStage3D
## The unknown sea as a 3D place: fog where nobody was yet, islands where you found them.

signal rowed(at: Vector2)
signal course(p: Vector2i)
signal island_touched(p: Vector2i)
signal arch_touched
signal storm_touched

const GAP := 5.4
const ROUND := 2.45
const LOOK := [
	{"deep": "0a6fae", "shine": "62dcea", "high": "3a9ae8", "low": "d2f2fb", "fog": "bcd2e2", "sun": "fff0d0", "power": 0.72},
	{"deep": "2a6878", "shine": "9ccfd0", "high": "7aa8b8", "low": "dfeae6", "fog": "b0c0c2", "sun": "f4f4e8", "power": 0.58},
	{"deep": "274a6e", "shine": "ff9c6a", "high": "6a4a7a", "low": "ffb884", "fog": "d4b0aa", "sun": "ffc890", "power": 0.7},
	{"deep": "2a78b0", "shine": "c8f2ff", "high": "6ab8f0", "low": "f2fbff", "fog": "c2d6e6", "sun": "fffaf0", "power": 0.6},
	{"deep": "1c2c78", "shine": "9a7af0", "high": "141a4c", "low": "6a56b0", "fog": "7c78b8", "sun": "cfd0ff", "power": 0.5}]
const DECK := [0.14, 0.3, 0.36, 0.44, 0.54]
const LONG := [1.3, 1.24, 1.2, 1.15, 1.08]
const PEOPLE := ["trader", "fisher", "builder", "cook", "navigator"]
var game: IslandGame
var pos := Vector3(0, 0, 2.6)
var turn_to := 0.0
var _way := 0.0
var _drive := 0.0
var _mist := {}
var _rise := {}
var _sea := ShaderMaterial.new()
var _water: MeshInstance3D
var _ground := {}
var _coast := {}
var _veil := 0.0
var _push := 0.0
var _thunder := 0.0
var _dark := 0.0
var _gone := Vector3.ZERO

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	fit = Vector2(10.6, 10.6)
	pitch = 0.66
	pitch_min = 0.25
	idle_turn = 0.03
	turn_hint_at = 0.3
	zoom_max = 2.3
	_sea.shader = load("res://shaders/sea.gdshader")
	var p := PlaneMesh.new()
	p.size = Vector2(110, 110)
	p.subdivide_width = 120
	p.subdivide_depth = 120
	_water = MeshInstance3D.new()
	_water.mesh = p
	_water.material_override = _sea
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(_water)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.9
	_sea.render_priority = 1
	enter()
	_aim(0.0)

## A new sea, or a loaded game.
func enter() -> void:
	_mist = {}
	_rise = {}
	for p in game.map:
		_mist[p] = 0.0
		_rise[p] = 1.0
	pos = world(game.target) + Vector3(0.6, 0, ROUND if _solid(game.target) else 0.4)
	_way = 0.0
	target = pos * Vector3(1, 0, 1) + Vector3(0, 0.5, 0)
	var l: Dictionary = LOOK[game.sea % LOOK.size()]
	air(Color(l.high), Color(l.low), Color(l.deep), 0.5, 1.0 if game.sea % LOOK.size() == 4 else 0.0)
	_sea.set_shader_parameter("deep", Color(l.deep))
	_sea.set_shader_parameter("shine", Color(l.shine))
	env.fog_light_color = Color(l.low)

static func world(p: Vector2i) -> Vector3:
	return Vector3(p.x * GAP, 0, p.y * GAP)

func _solid(p: Vector2i) -> bool:
	return p == Vector2i.ZERO or game.world.get(p, "") == "isle"

func isle_model(p: Vector2i, n := -1) -> String:
	if p == Vector2i.ZERO:
		return "home"
	return ["warm", "mist", "fire", "ice", "moon"][(game.sea if n < 0 else n) % 5] + str(absi(p.x * 3 + p.y * 5) % 2)

func isle_turn(p: Vector2i) -> float:
	return fmod(p.x * 1.9 + p.y * 2.7, TAU)

## Height of an island at a place on it, read from the model.
func rise(id: String, at: Vector2) -> float:
	var key := id + str(at)
	if not _ground.has(key):
		var low := INF
		for v: Vector3 in (_models[id] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if Vector2(v.x, v.z).distance_to(at) < 0.14 and v.y < low:
				low = v.y
		_ground[key] = low if is_finite(low) else 0.3
	return _ground[key]

## The coast of an island as seen from above, for the map you draw.
func coast(id: String) -> PackedFloat32Array:
	if not _coast.has(id):
		var c := PackedFloat32Array()
		c.resize(40)
		for v: Vector3 in (_models[id] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y > -0.02 and v.y < 0.2:
				var i := posmod(roundi(atan2(v.x, v.z) / TAU * 40.0), 40)
				c[i] = maxf(c[i], Vector2(v.x, v.z).length())
		_coast[id] = c
	return _coast[id]

func around() -> float:
	return ROUND if _solid(game.target) or game.world.get(game.target, "") == "arch" else 1.25

func _sail(d: float) -> void:
	var mid := world(game.target)
	var r := around()
	var go: Vector3
	var fast := 5.2 + 0.5 * game.upgrades.level("ship")
	if game.is_busy() and game.there:
		# Once round the place: that is how you chart it.
		var a := atan2(pos.x - mid.x, pos.z - mid.z) + 0.5
		go = mid + Vector3(sin(a), 0, cos(a)) * r
		fast = clampf(TAU * r / maxf(game.need(game.target) / game.sail_power(), 1.6) * 1.05, 0.8, 4.4)
	elif game.is_busy():
		go = mid + (pos - mid).normalized() * r * 0.95
		if pos.distance_to(mid) < r * 1.12:
			game.there = true
			BT.audio.play("bell", randf_range(0.9, 1.1), 0.5)
	else:
		var a := atan2(pos.x - mid.x, pos.z - mid.z) + 0.3
		go = mid + Vector3(sin(a), 0, cos(a)) * r
		fast = 0.7
	var to := go - pos
	to.y = 0.0
	# Keep off the islands on the way.
	for p: Vector2i in game.map:
		if _solid(p) and p != game.target:
			var off := pos - world(p)
			var l := off.length()
			if l < 2.7 and l > 0.01:
				var side := Vector3(off.z, 0, -off.x).normalized()
				if side.dot(to) < 0.0:
					side = -side
				to = to.normalized() + (off.normalized() * 0.8 + side) * (2.9 - l) * 1.6
	_push = maxf(_push - d * 2.0, 0.0)
	_drive = lerpf(_drive, fast * (1.0 + 0.5 * _push) * (0.55 if not game.storm.is_empty() else 1.0), minf(d * 3.0, 1.0))
	if to.length() > 0.02:
		_way = lerp_angle(_way, atan2(to.x, to.z), clampf(d * 4.0, 0.0, 1.0))
		pos += (Vector3(sin(_way), 0, cos(_way)) * 0.4 + to.normalized() * 0.6) * _drive * d

func bob(p: Vector3, k := 1.0) -> float:
	return (sin(p.x * 0.9 + _clock * 1.1) * 0.05 + sin(_clock * 1.7 + p.z) * 0.03) * k

func _scene(real: float) -> void:
	var d := minf(real * Engine.time_scale, 0.25)
	_sail(d)
	_dark = move_toward(_dark, 0.0 if game.storm.is_empty() else 1.0, real * 1.5)
	_veil = maxf(_veil - real * 0.8, 0.0)
	_thunder = maxf(_thunder - real * 3.0, 0.0)
	var l: Dictionary = LOOK[game.sea % LOOK.size()]
	light(Vector3(-52, 34, 0), Color(l.sun), float(l.power) * (1.0 - 0.45 * _dark) + _thunder * 0.5, Color(l.low).lerp(Color.WHITE, 0.3), 0.46 - 0.12 * _dark)
	target = target.lerp(Vector3(pos.x, 0.5, pos.z), clampf(real * 2.2, 0.0, 1.0))
	_water.position = Vector3(roundf(target.x), 0, roundf(target.z))
	_sea.set_shader_parameter("clock", _clock if BT.motion() else 0.0)
	_sea.set_shader_parameter("rough", 1.0 + 1.6 * _dark)
	var far := cam.position.distance_to(target)
	env.fog_depth_begin = far + 3.0
	env.fog_depth_end = far + 30.0
	_places(real)
	_boat(real)
	_traders()
	for i in 5:
		var a := _clock * (0.3 + 0.03 * i) + i * 1.3
		put("gull", target + Vector3(sin(a) * (3.0 + i * 0.7), 3.0 + 0.3 * sin(_clock + i), cos(a) * (3.0 + i * 0.7)), a + PI * 0.5, 0.6, Color(_clock * 2.6 + i, 0.8 + 0.2 * sin(_clock + i), 0, 0))

func _places(real: float) -> void:
	var r := int(game.cfg.radius)
	for x in range(-r - 2, r + 3):
		for y in range(-r - 2, r + 3):
			var p := Vector2i(x, y)
			var w := world(p)
			if w.distance_to(target) > 24.0:
				continue
			var inside := IslandGame.ring(p) <= r
			var known := game.map.has(p)
			var thin := 1.0
			if known:
				thin = 0.0
			elif p == game.target and game.there:
				thin = 1.0 - clampf(game.progress() * 1.5 + 0.35, 0.0, 1.0)
			_mist[p] = move_toward(_mist.get(p, 1.0), thin, real * 1.1)
			var m: float = _mist[p]
			if m > 0.02:
				_fog(p, w, m, inside)
			if known or (p == game.target and game.there):
				_rise[p] = move_toward(_rise.get(p, 0.0), 1.0, real * 0.9)
				_thing(p, w, ease(_rise[p], 0.35))

func _fog(p: Vector2i, w: Vector3, m: float, inside: bool) -> void:
	var c := Color(LOOK[game.sea % LOOK.size()].fog)
	if not inside:
		c = c.darkened(0.16)
	for i in 3:
		var h := fmod(absf(p.x * 7.13 + p.y * 3.77 + i * 2.31), 1.0)
		var a := i * 2.1 + h * 6.0
		var q := w + Vector3(sin(a) * 1.5, 0.1 + 0.4 * h + 0.1 * sin(_clock * 0.7 + h * 9.0) + (1.0 - m) * 0.9, cos(a) * 1.5)
		# Fog gives way a little where the boat is.
		var near := clampf((Vector2(q.x - pos.x, q.z - pos.z).length() - 1.1) * 0.6, 0.0, 1.0)
		put("puff", q + (w - pos).normalized() * (1.0 - m) * 2.0, h * 6.0 + _clock * 0.05, (0.92 + 0.34 * h) * m * near, Color(0, 0, _thunder * 0.3, 0), c.darkened(0.3 * _dark))

func _thing(p: Vector2i, w: Vector3, k: float) -> void:
	var what: String = "isle" if p == Vector2i.ZERO else game.world[p]
	var b := bob(w)
	match what:
		"isle":
			put(isle_model(p), w - Vector3(0, (1.0 - k) * 1.6, 0), isle_turn(p), 0.55 + 0.45 * k, Color(p.x, 0, 0, 0))
			if p == Vector2i.ZERO:
				_person("navigator", p, 0.6, 1.0)
				_person("cook", p, 2.4, 0.8)
			elif game.homes.has(p):
				_town(p, w, k)
			elif game.map.has(p):
				put("g_" + str(game.goods[p]), w + Vector3(0, 2.3 + 0.12 * sin(_clock * 2.0), 0), _clock, 0.75, Color(0, 0, 0.1, 0))
		"arch":
			put("arch", w, 0.0, 1.15 * k)
			if game.is_done():
				put_t("gate", Transform3D(Basis.from_scale(Vector3(1.15, 1.25, 1) * (1.0 + 0.04 * sin(_clock * 4.0))), w + Vector3(0, 1.2, -0.15)), Color(0, 0, 0.1, 0))
				if fmod(_clock, 0.5) < 0.02:
					burst(w + Vector3(0, 1.2, 0), Color("9af4ff"), 3, 2.0, 0.0)
		"dolphins":
			for i in 3:
				var t := _clock * 1.1 + i * 0.7
				var a := t * 0.45 + i * 0.3
				var up := sin(t * 2.0)
				put_t("dolphin", Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, -cos(t * 2.0) * 0.8), w + Vector3(sin(a) * 1.3, up * 0.7 - 0.15, cos(a) * 1.3)).scaled_local(Vector3.ONE * 0.9 * k), Color(t * 4.0, 1, 0, 0))
		"whale":
			var t := _clock * 0.3
			put_t("whale", Transform3D(Basis(Vector3.UP, t + PI * 0.5) * Basis(Vector3.RIGHT, -cos(t * 4.0) * 0.18), w + Vector3(sin(t) * 1.1, -0.18 + 0.16 * sin(t * 4.0), cos(t) * 1.1)).scaled_local(Vector3.ONE * k), Color(_clock * 2.0, 1, 0, 0))
			if fmod(t * 4.0, TAU) < 1.2 and BT.motion():
				for i in 4:
					var u := fmod(_clock * 1.4 + i * 0.25, 1.0)
					put("foam", w + Vector3(sin(t) * 1.1 + 0.2 * u * (i - 1.5), 0.4 + u * 0.9, cos(t) * 1.1), 0, 0.8 * (1.0 - u))
		"turtle":
			var t := _clock * 0.35
			put("turtle", w + Vector3(sin(t) * 0.9, 0.0 + b, cos(t) * 0.9), t + PI * 0.5, 0.9 * k, Color(_clock * 2.0, 1, 0, 0))
		"bottle", "buoy":
			put_t(what, Transform3D(Basis(Vector3(0, 0, 1), 0.16 * sin(_clock * 1.6 + p.x)) * Basis(Vector3.UP, p.y * 1.1), w + Vector3(0, b * 1.6 + 0.05, 0)).scaled_local(Vector3.ONE * k), Color(0, 0, 0, 0))
		"sea":
			if game.sea % 5 == 3:
				put("berg", w + Vector3(0, b * 1.5 - 0.05, 0), p.x + p.y, 1.1 * k)
		_:
			put(what, w + Vector3(0, b * 0.4 if what != "rocks" else 0.0, 0), p.x * 1.3 + p.y, k, Color(p.x, 0, 0, 0))

## A place on the front of an island, seen from the side where you look from.
func _on_isle(p: Vector2i, at: Vector2) -> Vector3:
	var id := isle_model(p)
	return world(p) + Vector3(at.x, 0, at.y).rotated(Vector3.UP, isle_turn(p)) + Vector3(0, rise(id, at), 0)

func _person(who: String, p: Vector2i, start: float, k: float) -> void:
	var t := _clock * 0.5 * k + start
	var x := sin(t) * 0.5
	var moves := absf(cos(t)) > 0.25
	var at := Vector2(snappedf(x, 0.05), 0.95 if p != Vector2i.ZERO else 0.72)
	var a := _on_isle(p, at)
	var b := _on_isle(p, at + Vector2(0.05, 0))
	var q := a.lerp(b, clampf((x - at.x) / 0.05, 0.0, 1.0))
	put(who, q, isle_turn(p) + (PI * 0.5 * signf(cos(t)) if moves else 0.0), 0.44, Color(t * 9.0, 1.0 if moves else 0.0, 0.05, 0))

func _town(p: Vector2i, w: Vector3, k: float) -> void:
	var h: Dictionary = game.homes[p]
	var turned := isle_turn(p)
	var spots := [Vector2(-0.45, 0.75), Vector2(0.15, 0.65), Vector2(-0.8, 0.45), Vector2(0.7, 0.35), Vector2(-0.15, 1.05)]
	for i in mini(1 + int(h.level) / 4, spots.size()):
		var q: Vector2 = spots[i]
		put("house" if int(h.level) >= 10 + i * 4 else "hut", _on_isle(p, q) - Vector3(0, 0.05, 0), turned + 0.2 * (i - 1), (0.8 + 0.05 * i) * k)
	var j := _on_isle(p, Vector2(0.55, 0.85))
	match str(h.job):
		"market":
			put("market", j - Vector3(0, 0.03, 0), turned + 0.15, 0.72 * k)
		"light":
			put("light", j - Vector3(0, 0.05, 0), turned, 1.05 * k)
			put("beam", j + Vector3(0, 1.58, 0), 0.0, 0.9 * k)
	var edge: float = coast(isle_model(p))[0]
	put("harbour" if h.job == "harbour" else "pier", w + Vector3(0, 0, edge - 0.35).rotated(Vector3.UP, turned), turned, 0.8 * k)
	_person(PEOPLE[int(h.n) % PEOPLE.size()], p, p.x * 2.0 + p.y, 1.0)
	if int(h.level) > 9:
		_person(PEOPLE[(int(h.n) + 2) % PEOPLE.size()], p, p.x * 2.0 + p.y + 2.2, 0.8)

func _boat(real: float) -> void:
	var s := game.upgrades.level("ship")
	var roll := sin(_clock * 1.5) * (0.05 + 0.12 * _dark)
	var b := Basis(Vector3.UP, _way) * Basis(Vector3(0, 0, 1), roll) * Basis(Vector3.RIGHT, sin(_clock * 1.2) * 0.035 - 0.05 * _push)
	var t := Transform3D(b, pos + Vector3(0, 0.06 + bob(pos), 0)).scaled_local(Vector3.ONE * LONG[s])
	put_t("boat%d" % s, t, Color(0, 0, 0, 0))
	var crew := ["captain"]
	if game.upgrades.level("crew") > 0:
		crew.append("fisher")
	if game.upgrades.level("compass") > 0:
		crew.append("navigator")
	if game.upgrades.level("stars") > 0:
		crew.append("trader")
	var places := [Vector3(0.0, 0, -0.62), Vector3(0.28, 0, 0.52), Vector3(-0.28, 0, -0.22), Vector3(0.28, 0, -0.26)] if s < 2 else [Vector3(0, 0, -0.32), Vector3(0.22, 0, 0.72), Vector3(-0.3, 0, 0.1), Vector3(0.32, 0, -0.1)]
	for i in crew.size():
		var q: Vector3 = places[i] + Vector3(0, DECK[s], 0)
		put_t(crew[i], t * Transform3D(Basis(Vector3.UP, 0.25 * sin(_clock * 0.6 + i * 2.0)).scaled(Vector3.ONE * 0.58), q), Color(_clock * (7.0 if _push > 0.0 else 2.0) + i, 0.25 + 0.75 * _push, 0.05, 0))
	# The wake behind, and the ring you draw round a new place.
	if BT.motion():
		for i in 9:
			var u := fmod(_clock * 0.9 + i / 9.0, 1.0)
			var back := Vector3(sin(_way), 0, cos(_way))
			var side := Vector3(back.z, 0, -back.x) * (0.3 + u * 0.7) * (1.0 if i % 2 else -1.0)
			put("foam", pos - back * (0.5 + u * clampf(_drive * 0.55, 0.2, 2.4)) + side * 0.6 + Vector3(0, 0.07, 0), i, (1.3 - u) * clampf(_drive * 0.4, 0.0, 1.0))
	if game.is_busy() and game.there:
		var mid := world(game.target)
		var r := around()
		var n := int(r * 13.0)
		var a := atan2(pos.x - mid.x, pos.z - mid.z)
		for i in int(n * game.progress()):
			var q := a - TAU * i / n
			put("star", mid + Vector3(sin(q) * r, 0.16 + 0.05 * sin(_clock * 3.0 + i), cos(q) * r), q, 0.17, Color(0, 0, 0.3, 0))
	if _dark > 0.01:
		for i in 4:
			put("puff", pos + Vector3((i - 1.5) * 0.8, 2.5 + 0.15 * sin(_clock * 2.0 + i), 0.3 * (i % 2)), i, 0.72 * _dark, Color(0, 0, _thunder * 0.6, 0), Color("5a6274"))
		if BT.motion():
			for i in 18:
				var u := fmod(_clock * 1.9 + i * 0.37, 1.0)
				put("foam", pos + Vector3(sin(i * 2.4) * 1.3, 2.3 * (1.0 - u), cos(i * 2.4) * 1.3), 0, 0.3 * _dark, Color(0, 0, 0, 0), Color("bfe4ff"))
		if randf() < real * 0.9:
			_thunder = 1.0

func _traders() -> void:
	var all: Array = [Vector2i.ZERO] + game.homes.keys()
	if all.size() < 2:
		return
	for i in all.size():
		var a := world(all[i])
		var b := world(all[(i + 1) % all.size()])
		var long := a.distance_to(b)
		var n := 1 + int(game.job_count("harbour") > 0)
		for j in n:
			var t := fmod(_clock * 1.3 / maxf(long, 1.0) + i * 0.37 + j * 0.5, 1.0)
			var side := Vector3((b - a).z, 0, -(b - a).x).normalized()
			var wide := 2.2 + long * 0.1
			var q := a.lerp(b, t) + side * sin(t * PI) * wide
			var v := (b - a) + side * cos(t * PI) * PI * wide
			var k := clampf(minf(t, 1.0 - t) * long / 1.6 - 0.6, 0.0, 1.0)
			if k > 0.02 and _mist.get(Vector2i(roundi(q.x / GAP), roundi(q.z / GAP)), 1.0) < 0.5:
				put("trade", q + Vector3(0, 0.05 + bob(q), 0), atan2(v.x, v.z), 0.75 * k)

func storm_at() -> Vector2:
	return spot(pos + Vector3(0, 2.4, 0))

func leave() -> void:
	_veil = 1.6
	enter()

func row_bits() -> void:
	_push = 1.0
	for i in 2:
		burst(pos + Vector3(sin(_way + PI * 0.5), 0.1, cos(_way + PI * 0.5)) * (0.6 if i else -0.6), Color("eafcff"), 4, 1.3)

func _tap(at: Vector2) -> void:
	if not game.storm.is_empty() and (at.distance_to(storm_at()) < 170.0 or at.distance_to(spot(pos)) < 120.0):
		_thunder = 1.0
		storm_touched.emit()
		return
	var g := ground(at)
	if not is_finite(g.x):
		return
	var p := Vector2i(roundi(g.x / GAP), roundi(g.z / GAP))
	if game.world.get(p, "") == "arch" and game.is_done():
		arch_touched.emit()
	elif game.goods.has(p) and game.map.has(p) and Vector2(g.x, g.z).distance_to(Vector2(p) * GAP) < 2.0:
		island_touched.emit(p)
	elif IslandGame.ring(p) <= int(game.cfg.radius) and not game.map.has(p) and p != game.target:
		course.emit(p)
	else:
		rowed.emit(at)

func _hold(at: Vector2) -> void:
	rowed.emit(at)

func _over() -> void:
	if game.is_busy():
		var p := spot(world(game.target) + Vector3(0, 0.3, 0))
		if game.there:
			word(p + Vector2(0, -6), "%d%%" % int(game.progress() * 100.0), 38, Color("fff2a0"))
		else:
			var r := 30.0 + sin(_clock * 5.0) * 5.0
			over.draw_arc(p, r, 0, TAU, 36, Color("fff2a0"), 5.0, true)
			over.draw_line(p + Vector2(-9, -9), p + Vector2(9, 9), Color("ff6a4a"), 7.0, true)
			over.draw_line(p + Vector2(9, -9), p + Vector2(-9, 9), Color("ff6a4a"), 7.0, true)
	for q: Vector2i in game.found():
		var w := world(q)
		if w.distance_to(target) < 9.0:
			var at := spot(w + Vector3(0, 2.0 if game.homes.has(q) else 3.1, 0))
			if game.homes.has(q):
				word(at, BT.t("ui.level", {"n": game.homes[q].level}), 20)
			elif game.wallet.get_amount("coins") >= game.settle_cost():
				word(at, BT.t("say.settle"), 23, Color("b8ffb0"))
	if not game.storm.is_empty():
		over.draw_arc(storm_at(), 74.0 + sin(_clock * 7.0) * 7.0, 0, TAU, 40, Color("ffd24a"), 6.0, true)
	if _veil > 0.0:
		over.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(_veil, 0.0, 1.0)))

class_name IslandGame
## All rules of Island Explorer. No drawing and no input here, so tests can play it.
## Every sea is a square of places under fog. Sail there to chart them, settle the islands you
## find, and leave through the stone arch. Charted seas stay as they are for ever.

signal achievement(id: String)
signal charted(p: Vector2i, what: String, reward: float)
signal settled(p: Vector2i)
signal storm_came
signal storm_over(calmed: bool)
signal sailed_on(n: int)

const SAVE_VERSION := 1
const AROUND := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
var cfg: Dictionary
var wallet := BTWallet.new()
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var start := 0
var sea := 0
## What lies where: "isle", "arch" or one of the finds. Made from the seed, the same every time.
var world := {}
## The goods of every island of this sea.
var goods := {}
var map := {}
## Settled islands: place -> {level, job}.
var homes := {}
## Finished seas: [{map, homes}].
var album: Array = []
var target := Vector2i.ZERO
var work := 0.0
## The boat has reached the place it goes to. The screen sets this.
var there := true
var storm := {}
var _wait := 40.0

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))
	start = randi() % 1000000
	_open()

func theme(n := -1) -> Dictionary:
	return cfg.seas[(sea if n < 0 else n) % cfg.seas.size()]

static func ring(p: Vector2i) -> int:
	return maxi(absi(p.x), absi(p.y))

## Makes sea number n: {world, goods}.
func make(n: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d-%d" % [start, n])
	var r := int(cfg.radius)
	var all: Array = []
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			if x != 0 or y != 0:
				all.append(Vector2i(x, y))
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Vector2i = all[i]
		all[i] = all[j]
		all[j] = t
	var w := {}
	var g := {}
	var list: Array = theme(n).goods
	# One island is always close to home, two are in the next ring, the rest wait further out.
	for want in [1, 2, 2, 3, 3, 3, 3, 2].slice(0, int(cfg.islands)):
		var best := Vector2i.ZERO
		for gap in [2, 1]:
			for p: Vector2i in all:
				if ring(p) == want and not w.has(p) and w.keys().all(func(q: Vector2i) -> bool: return ring(p - q) >= gap):
					best = p
					break
			if best != Vector2i.ZERO:
				break
		g[best] = list[g.size()]
		w[best] = "isle"
	for p: Vector2i in all:
		if not w.has(p) and ring(p) == r and not w.values().has("arch"):
			w[p] = "arch"
		elif not w.has(p):
			w[p] = cfg.finds[rng.randi() % cfg.finds.size()] if rng.randf() < 0.62 else "sea"
	return {"world": w, "goods": g}

func _open() -> void:
	var m := make(sea)
	world = m.world
	goods = m.goods
	map = {Vector2i.ZERO: true}
	homes = {}
	target = Vector2i.ZERO
	work = 0.0
	there = true
	storm = {}

## Coins are worth less in every new sea: people there earn and ask for more.
func scale() -> float:
	return pow(float(cfg.price_growth), sea)

func bonus() -> float:
	return pow(1.0 + float(cfg.bonus), sea)

func job_count(job: String) -> int:
	return homes.values().filter(func(h: Dictionary) -> bool: return h.job == job).size()

func need(p: Vector2i) -> float:
	return float(cfg.work) * pow(float(cfg.ring_growth), ring(p) - 1) * pow(float(cfg.sea_growth), pow(sea, float(cfg.sea_bend)))

## Charting in one second by the boat itself.
func sail_power() -> float:
	var s := 1.0
	for id in ["sail", "crew", "compass", "stars", "wind"]:
		var l := upgrades.level(id)
		@warning_ignore("integer_division")
		s += float(upgrades.defs[id].add) * l * pow(2.0, l / 10)
	return s * pow(float(cfg.ship_power), upgrades.level("ship")) * (1.0 + float(cfg.jobs.light) * job_count("light")) * bonus()

func row_power() -> float:
	return (float(cfg.tap) + float(upgrades.defs.oars.add) * upgrades.level("oars")) * bonus() + sail_power() * 0.35

func settle_cost() -> float:
	return float(cfg.settle_cost) * pow(float(cfg.settle_growth), homes.size()) * scale()

func level_cost(p: Vector2i) -> float:
	return float(cfg.settle_cost) * 0.5 * pow(float(cfg.settle_growth), homes[p].n) * pow(float(cfg.level_growth), homes[p].level) * scale()

func earns(p: Vector2i) -> float:
	var h: Dictionary = homes[p]
	@warning_ignore("integer_division")
	return float(cfg.isle_power) * pow(float(cfg.isle_growth), h.n) * h.level * pow(2.0, int(h.level) / 10) * (float(cfg.jobs.market) if h.job == "market" else 1.0) * scale()

## Trade boats run between islands. Every harbour makes all trade better.
func trade() -> float:
	return 1.0 + maxi(homes.size() - 1, 0) * (0.08 + float(cfg.jobs.harbour) * job_count("harbour") * 0.5)

func income() -> float:
	var s := float(cfg.home) * scale()
	for p in homes:
		s += earns(p)
	return s * trade()

func worth() -> float:
	return income()

## Places under fog next to the map.
func edge() -> Array:
	var r := int(cfg.radius)
	var out: Array = []
	for p: Vector2i in map:
		for d in AROUND:
			var q: Vector2i = p + d
			if ring(q) <= r and not map.has(q) and not out.has(q):
				out.append(q)
	return out

func is_busy() -> bool:
	return not map.has(target)

## Sets the course. A place further out is reached through the nearest place at the edge.
func go(p: Vector2i) -> bool:
	if ring(p) > int(cfg.radius) or map.has(p):
		return false
	var best := p
	var far := INF
	for q: Vector2i in edge():
		var d := Vector2(q - p).length()
		if d < far:
			far = d
			best = q
	if best == target and is_busy():
		return true
	target = best
	work = 0.0
	there = false
	return true

## The next place for the Space key and the tests: near the boat and near home.
func next_place() -> Vector2i:
	if map.size() == 1:
		# The gulls show the way to the first island.
		for q: Vector2i in edge():
			if world[q] == "isle":
				return q
	var best := target
	var low := INF
	for q: Vector2i in edge():
		var d := Vector2(q - target).length() + 0.9 * ring(q)
		if d < low:
			low = d
			best = q
	return best

func progress() -> float:
	return clampf(work / need(target), 0.0, 1.0) if is_busy() else 0.0

func _chart(v: float) -> void:
	if not is_busy() or not there:
		return
	work += v
	if work < need(target):
		return
	map[target] = true
	work = 0.0
	stats.add("charted")
	var what: String = world[target]
	var r := worth() * (5.0 if what == "sea" else 9.0)
	if what in ["chest", "wreck", "bottle"]:
		r *= 3.0
	elif what == "isle":
		stats.add("isles")
		r *= 2.0
	wallet.add("coins", r)
	if map.size() == world.size() + 1:
		stats.add("full")
	charted.emit(target, what, r)
	achievements.check(stats)

func row() -> float:
	var v := row_power()
	_chart(v)
	wallet.add("coins", worth() * 0.2)
	stats.add("strokes")
	return v

func found() -> Array:
	return goods.keys().filter(func(p: Vector2i) -> bool: return map.has(p))

func settle(p: Vector2i, job: String) -> bool:
	if not goods.has(p) or not map.has(p) or homes.has(p) or not cfg.jobs.has(job) or not wallet.spend({"coins": settle_cost()}):
		return false
	homes[p] = {"level": 1, "job": job, "n": homes.size()}
	stats.add("settled")
	settled.emit(p)
	achievements.check(stats)
	return true

func grow(p: Vector2i) -> bool:
	if not homes.has(p) or not wallet.spend({"coins": level_cost(p)}):
		return false
	homes[p].level += 1
	stats.add("buys")
	achievements.check(stats)
	return true

func best_job() -> String:
	for j in ["light", "market", "harbour"]:
		if job_count(j) <= homes.size() / 3.0 - 0.34:
			return j
	return "market"

func arch_found() -> bool:
	for p in world:
		if world[p] == "arch":
			return map.has(p)
	return false

func is_done() -> bool:
	return arch_found() and found().size() == goods.size()

func sail_on() -> bool:
	if not is_done():
		return false
	album.append({"map": map.duplicate(), "homes": homes.duplicate(true)})
	stats.add("seas")
	sea += 1
	_open()
	sailed_on.emit(sea)
	achievements.check(stats)
	return true

func calm() -> bool:
	if storm.is_empty():
		return false
	storm.taps = int(storm.taps) + 1
	if storm.taps >= int(cfg.storm_taps):
		_storm_ends(true)
	return true

func start_storm() -> void:
	storm = {"t": 0.0, "taps": 0}
	storm_came.emit()

func _storm_ends(calmed: bool) -> void:
	storm = {}
	_wait = float(cfg.storm_every)
	if calmed:
		wallet.add("coins", worth() * 12.0)
		stats.add("calmed")
		achievements.check(stats)
	storm_over.emit(calmed)

func tick(delta: float) -> void:
	wallet.add("coins", income() * delta)
	_chart(sail_power() * delta * (1.0 if storm.is_empty() else 0.35))
	if not storm.is_empty():
		storm.t = float(storm.t) + delta
		if storm.t > float(cfg.storm_time):
			_storm_ends(false)
	elif map.size() > 5 and is_busy():
		_wait -= delta
		if _wait <= 0.0:
			start_storm()

func buy(id: String) -> bool:
	if upgrades.buy(id, wallet):
		stats.add("buys")
		stats.raise_to("ship", upgrades.level("ship"))
		achievements.check(stats)
		return true
	return false

func apply_offline(seconds: float) -> float:
	var v := income() * seconds * 0.5
	wallet.add("coins", v)
	return v

static func _key(p: Vector2i) -> String:
	return "%d,%d" % [p.x, p.y]

static func _place(s: String) -> Vector2i:
	var a := s.split(",")
	return Vector2i(int(a[0]), int(a[1])) if a.size() == 2 else Vector2i.ZERO

func _pack(m: Dictionary, h: Dictionary) -> Dictionary:
	var o := {}
	for p in h:
		o[_key(p)] = h[p]
	return {"map": m.keys().map(_key), "homes": o}

func _unpack(d: Dictionary, w: Dictionary, g: Dictionary) -> Dictionary:
	var m := {Vector2i.ZERO: true}
	var h := {}
	for s in d.get("map", []):
		if w.has(_place(str(s))):
			m[_place(str(s))] = true
	for s in d.get("homes", {}):
		var p := _place(str(s))
		var v: Dictionary = d.homes[s]
		if g.has(p) and m.has(p):
			h[p] = {"level": clampi(int(v.get("level", 1)), 1, 500), "job": v.job if cfg.jobs.has(v.get("job", "")) else "market", "n": clampi(int(v.get("n", 0)), 0, 20)}
	return {"map": m, "homes": h}

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values, "done": achievements.done, "start": start, "sea": sea, "now": _pack(map, homes), "album": album.map(func(a: Dictionary) -> Dictionary: return _pack(a.map, a.homes)), "at": _key(target) if map.has(target) else ""}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = maxf(float(d.stats[k]), 0.0)
	achievements.from_dict(d.get("done", {}))
	start = int(d.get("start", start))
	album = []
	for a in d.get("album", []):
		var m := make(album.size())
		album.append(_unpack(a, m.world, m.goods))
	sea = album.size()
	_open()
	var n := _unpack(d.get("now", {}), world, goods)
	map = n.map
	homes = n.homes
	var p := _place(str(d.get("at", "")))
	target = p if map.has(p) else Vector2i.ZERO

## Buys the cheapest useful thing. Returns what it was.
func help_buy(share: float) -> String:
	var have := wallet.get_amount("coins")
	var best := ""
	var low := have * share
	for id in upgrades.defs:
		if not upgrades.is_maxed(id) and upgrades.next_cost(id) <= low:
			low = upgrades.next_cost(id)
			best = id
	var isle := Vector2i.ZERO
	for p: Vector2i in homes:
		if level_cost(p) <= low:
			low = level_cost(p)
			best = "isle"
			isle = p
	if best == "isle":
		grow(isle)
	elif best != "":
		buy(best)
	return best

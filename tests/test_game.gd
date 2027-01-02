extends BTTest

func test_every_sea_is_fair() -> void:
	var g := IslandGame.new()
	for n in 60:
		var m := g.make(n)
		eq(m.world.size(), 48)
		eq(m.goods.size(), 8, "eight islands in sea %d" % n)
		ok(m.goods.keys().any(func(p: Vector2i) -> bool: return IslandGame.ring(p) == 1), "one island close to home")
		eq(m.world.values().count("arch"), 1)
	eq(g.make(7), g.make(7), "a sea never changes")

func test_chart() -> void:
	var g := IslandGame.new()
	eq(g.edge().size(), 8)
	ok(not g.go(Vector2i.ZERO), "home is known")
	ok(g.go(Vector2i(3, 0)), "far course")
	eq(g.target, Vector2i(1, 0), "first the place at the edge")
	g.tick(100.0)
	ok(not g.map.has(Vector2i(1, 0)), "the boat is not there yet")
	g.there = true
	g.tick(100.0)
	ok(g.map.has(Vector2i(1, 0)), "charted")
	ok(not g.is_busy(), "free again")

func test_settle() -> void:
	var g := IslandGame.new()
	var p: Vector2i = g.goods.keys()[0]
	g.wallet.add("coins", 1e6)
	ok(not g.settle(p, "market"), "not found yet")
	g.map[p] = true
	ok(not g.settle(p, "castle"), "unknown work")
	ok(g.settle(p, "market"), "settled")
	var v := g.income()
	ok(g.grow(p), "grows")
	ok(g.income() > v, "earns more")
	var q: Vector2i = g.goods.keys()[1]
	g.map[q] = true
	var s := g.sail_power()
	ok(g.settle(q, "light"), "lighthouse")
	near(g.sail_power(), s * 1.3, 0.01, "light helps the boat")
	ok(g.trade() > 1.0, "two islands trade")

func test_leave_and_stay() -> void:
	var g := IslandGame.new()
	ok(not g.sail_on(), "not yet")
	g.map[g.goods.keys()[0]] = true
	g.wallet.add("coins", 1e5)
	g.settle(g.goods.keys()[0], "harbour")
	for p in g.world:
		g.map[p] = true
	ok(g.is_done(), "all found")
	var w := g.world.duplicate()
	ok(g.sail_on(), "through the arch")
	eq(g.sea, 1)
	eq(g.map.size(), 1)
	var h := IslandGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.sea, 1)
	eq(h.make(0).world, w, "the islands stay where you charted them")
	eq(h.album[0].homes.size(), 1)
	eq(h.album[0].map.size(), 49)

func test_storm() -> void:
	var g := IslandGame.new()
	g.start_storm()
	for i in 3:
		ok(g.calm(), "tap")
	ok(g.storm.is_empty(), "calm")
	g.start_storm()
	for i in 400:
		g.tick(0.05)
	ok(g.storm.is_empty(), "blows over")

func test_broken_save() -> void:
	var g := IslandGame.new()
	g.from_dict({"now": {"map": ["9,9", "x", "1,0"], "homes": {"1,0": {}, "7,7": {}}}, "sea": 40, "at": "55"})
	eq(g.sea, 0)
	ok(g.map.size() <= 2, "only real places")
	eq(g.target, Vector2i.ZERO)

func test_pace() -> void:
	seed(5)
	var g := IslandGame.new()
	var at := []
	var t := 0.0
	var trip := 0.0
	var times: Array = [0.0]
	var goal := 25.0
	var was := g.income()
	var jump := 0.0
	g.charted.connect(func(_p: Vector2i, _w: String, _r: float) -> void: times.append(-1.0))
	while t < 3600.0:
		t += 0.5
		if not g.is_busy():
			g.go(g.next_place())
			trip = 1.6
		trip -= 0.5
		g.there = trip <= 0.0
		g.tick(0.5)
		if int(t * 2) % 2 == 0:
			g.row()
		if not g.storm.is_empty():
			g.calm()
		# Goals pay about a minute of income, as on the screen.
		if t > goal:
			goal += 28.0
			g.wallet.add("coins", maxf(g.worth(), 0.5) * 60.0)
		if fmod(t, 30.0) == 0.0:
			if g.sea == 0:
				jump = maxf(jump, g.income() / was)
			was = g.income()
		for p in g.found():
			if not g.homes.has(p) and g.wallet.get_amount("coins") >= g.settle_cost():
				g.settle(p, g.best_job())
		for i in 3:
			g.help_buy(0.7)
		for i in times.size():
			if times[i] < 0.0:
				times[i] = t
		if g.is_done():
			g.sail_on()
			at.append(snappedf(t / 60.0, 0.1))
	var gap := 0.0
	for i in range(1, times.size()):
		gap = maxf(gap, times[i] - times[i - 1])
	print("     seas at minutes ", at, " longest wait ", roundi(gap), " s")
	ok(at.size() >= 4 and at[0] > 2.5 and at[0] < 9.0, "first sea in a good time")
	ok(gap < 60.0, "never stuck")
	ok(jump < 12.0, "grows step by step, not all at once: %.1f" % jump)
	ok(at.size() >= 8 and at[-1] - at[-2] < 8.0, "later seas do not drag")

extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.game.wallet.add("coins", 3e5)
	for i in 9000:
		if i % 4 == 0:
			play(main)
		main._process(0.1)
		main.view._process(0.1)
		if i % 2 == 0:
			main.air._process(0.1)
		if i % 7 == 0:
			main.close_popup()
		if main.game.sea > 0 and main.game.map.size() > 4:
			break
	main._queue.clear()
	main.close_popup()
	print("     ", main.game.stats.values, " goals ", main.goals.number)
	var ok := check(main.game.sea > 0 and main.game.stats.value("buys") > 5 and main.goals.number > 1 and main.game.stats.value("settled") > 2, "steady play")
	main.air._gift = {}
	main.air.bring_gift()
	ok = check(ok and main.air.touch(main.air.gift_place()), "gift")
	main.set_speed(4)
	main.set_speed(1)
	# By hand: set a course, row round the place, settle an island, ride out a storm, leave.
	main.game.from_dict({"start": 7})
	main.view.enter()
	main.game._wait = 999.0
	main._update()
	main.view._process(0.1)
	var fog := Vector2i(1, 0)
	tap(main, main.view.spot(IslandStage.world(fog)))
	ok = check(ok and main.game.target == fog and not main.game.there, "course")
	for i in 100:
		main.view._process(0.05)
	ok = check(ok and main.game.there, "arrives")
	var n := 0
	while not main.game.map.has(fog) and n < 200:
		n += 1
		tap(main, main.view.size * 0.5)
	ok = check(ok and main.game.map.has(fog), "rowing charts it")
	var isle: Vector2i = main.game.goods.keys()[0]
	main.game.map[isle] = true
	main.game.wallet.add("coins", 1e5)
	main.ask_settle(isle)
	await get_tree().process_frame
	ok = check(ok and main._overlay != null, "asks what to build")
	main.close_popup()
	main.game.settle(isle, "light")
	main.game.start_storm()
	main._update()
	main.view._process(0.1)
	for i in 3:
		tap(main, main.view.storm_at())
	ok = check(ok and main.game.storm.is_empty(), "storm over")
	# Every sea, every ship and every find can be shown.
	for s in 5:
		for p in main.game.world:
			main.game.map[p] = true
		for p in main.game.goods:
			main.game.homes[p] = {"level": 12, "job": ["market", "light", "harbour"][s % 3], "n": main.game.homes.size()}
		main.game.upgrades.levels["ship"] = mini(s, 4)
		main.game.upgrades.levels["stars"] = s
		main.view.pos = IslandStage.world(Vector2i(s - 2, 1))
		for i in 12:
			main.view._process(0.1)
		main._update()
		ok = check(ok and main.game.sail_on(), "sails on")
		main._queue.clear()
		main.close_popup()
	ok = check(ok and main.game.album.size() == 5, "album")
	# Dragging turns the sea.
	var yaw: float = main.view.yaw
	main.view.press(main.view.size * 0.5)
	main.view.move(main.view.size * 0.5 + Vector2(60, 10))
	main.view.move(main.view.size * 0.5 + Vector2(140, 20))
	main.view.release(main.view.size * 0.5 + Vector2(140, 20))
	ok = check(ok and absf(main.view.yaw - yaw) > 0.1, "turns")
	for k in [KEY_D, KEY_SPACE, KEY_W, KEY_A, KEY_S]:
		main._key(k)
	for p in main.game.world:
		main.game.map[p] = true
	main._ask_leave()
	main.close_popup()
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		await get_tree().process_frame
		ok = check(ok and main.list.get_child_count() > 0, t)
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	BT.settings.set_value("reduced_motion", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.view._process(0.1)
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

func check(good: bool, what: String) -> bool:
	if not good:
		print("     stops at: ", what)
	return good

func tap(main: BTShell, at: Vector2) -> void:
	main.view.press(at)
	main.view.release(at)

## A steady player: one small step at a time, only things a player can do.
func play(main: BTShell) -> void:
	var g: IslandGame = main.game
	if not g.storm.is_empty():
		g.calm()
	if not g.is_busy() and not g.edge().is_empty():
		g.go(g.next_place())
	elif g.there and g.is_busy():
		g.row()
	for p: Vector2i in g.found():
		if not g.homes.has(p) and g.settle(p, g.best_job()):
			break
	g.help_buy(0.75)
	if g.is_done():
		g.sail_on()
	if main.goals.is_done():
		main.take_goal()

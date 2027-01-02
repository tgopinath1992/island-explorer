extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: IslandGame = main.game
	main.auto = i == 0
	g.from_dict({"start": [7, 12, 3, 21, 5, 7][i]})
	for k in [0, 0, 1, 2, 4, 0][i]:
		for p in g.world:
			g.map[p] = true
		for p in g.goods:
			g.homes[p] = {"level": 9, "job": "market", "n": g.homes.size()}
		g.sail_on()
	g._wait = 999.0
	main._queue.clear()
	main.close_popup()
	var many: int = [14, 26, 30, 34, 48, 0][i]
	for k in many:
		g.target = g.next_place()
		g.map[g.target] = true
	var isles := g.found()
	for p in isles.slice(0, isles.size() - 1) if i > 0 else isles:
		g.homes[p] = {"level": 3 + i * 5 + g.homes.size(), "job": ["light", "market", "harbour"][g.homes.size() % 3], "n": g.homes.size()}
	g.stats.values.merge({"charted": 20 + i * 30, "isles": 4 + i * 6, "settled": 3 + i * 5, "seas": g.sea, "buys": 30, "calmed": 3, "ship": i}, true)
	g.wallet.add("coins", [9.0, 2400.0, 61000.0, 4.1e6, 9.3e8, 0.0][i])
	if i < 5:
		g.upgrades.levels = {"oars": i * 3 + 1, "sail": i * 4 + 5, "crew": i * 3 + 2, "compass": i * 3, "stars": i * 2, "wind": i, "ship": [1, 2, 3, 2, 4][i]}
	if isles.size() > 0:
		g.target = isles[mini(1, isles.size() - 1)]
	main.view.enter()
	if i != 4:
		g.go(g.next_place())
		main.view.pos = IslandStage.world(g.target) + Vector3(0.5, 0, main.view.around())
		main.view.target = main.view.pos
		g.there = true
		g.work = g.need(g.target) * 0.45
	else:
		for p in g.world:
			if g.world[p] == "arch":
				g.target = p
		main.view.enter()
	main._update()
	await get_tree().process_frame
	main.open_tab(["ship", "isles", "chart", "chart", "chart", "ship"][i])
	main.view.yaw = [0.5, 0.2, 1.2, 0.7, 0.25, 0.3][i]
	main.view._clock = 9.0
	main.view.has_turned = i != 5
	if i == 3:
		g.start_storm()
	await get_tree().create_timer(1.6).timeout
	if i == 4:
		main._ask_leave()

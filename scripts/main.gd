extends BTShell
## Screen and controls of Island Explorer.

var game: IslandGame
var view: IslandStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _name: Label
var _step: Label
var _hint: Label
var _turns := 0

func _ready() -> void:
	tabs = ["ship", "isles", "chart", "more"]
	tab_icons = {"ship": "things/ship1.webp", "isles": "seas/warm.webp", "chart": "things/map.webp", "more": "things/star.webp"}
	save_name = "island_explorer"
	save_version = IslandGame.SAVE_VERSION
	stage_share = 0.62
	lively = true
	gift_icon = "finds/chest.webp"
	coin_icon = "things/coin.webp"
	goal_defs = [{"stat": "charted", "step": 5, "growth": 1.1}, {"stat": "buys", "step": 4, "growth": 1.25}, {"stat": "settled", "step": 2, "growth": 1.1}, {"stat": "calmed", "step": 1, "growth": 1.2}, {"stat": "seas", "step": 1}]
	colors.merge({"paper": Color("123f4f"), "card": Color("1b5668"), "ink": Color("f4fdfb"), "soft": Color("bcdde0"), "line": Color("3a8392"), "accent": Color("0f7f86"), "good": Color("2f8a48"), "night": Color("06212c")}, true)
	for s in ["oar", "bell", "found", "sea", "settle", "storm", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("waves", "res://audio/waves.wav")
	start()
	BT.audio.music("waves")

func _new_game() -> void:
	game = IslandGame.new()
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))
	game.charted.connect(_on_charted)
	game.settled.connect(func(p: Vector2i) -> void:
		BT.audio.play("settle")
		BT.haptics.pulse(25)
		view.burst(IslandStage.world(p) + Vector3(0, 1.4, 0), Color("ffd24a"), 24, 3.0)
		view.say(IslandStage.world(p) + Vector3(0, 2.4, 0), BT.t("say.home"), Color("b8ffb0"), 36)
		if tab == "isles" or tab == "chart":
			open_tab.call_deferred(tab))
	game.storm_came.connect(func() -> void:
		BT.audio.play("storm"))
	game.storm_over.connect(func(calmed: bool) -> void:
		if calmed:
			view.say(view.pos + Vector3(0, 1.8, 0), BT.t("say.calm"), Color("b8ffb0"), 36)
			fly_coins(view.spot(view.pos), 8)
			BT.audio.play("good", 1.2, 0.6))
	game.sailed_on.connect(func(n: int) -> void:
		view.leave()
		BT.audio.play("sea")
		later(popup.bind(load("res://assets/seas/%s.webp" % game.theme().id), BT.t("sea.small", {"n": n + 1}), sea_name(n), BT.t("sea.info", {"n": roundi(float(game.cfg.bonus) * 100.0)}), [], 240.0))
		store()
		open_tab.call_deferred(tab))

func sea_name(n: int) -> String:
	var t := BT.t("sea." + str(game.theme(n).id))
	@warning_ignore("integer_division")
	return t if n < game.cfg.seas.size() else t + " " + str(n / game.cfg.seas.size() + 1)

func isle_name(p: Vector2i) -> String:
	return BT.t("isle.name", {"g": BT.t("good." + str(game.goods[p]))})

func _on_charted(p: Vector2i, what: String, reward: float) -> void:
	var w := IslandStage.world(p)
	BT.audio.play("found", 1.0 if what == "isle" else 1.25, 0.9 if what in ["isle", "arch"] else 0.5)
	view.say(w + Vector3(0, 1.2, 0), "+" + BTNumber.short(reward), Color("fff2a0"), 34)
	view.burst(w + Vector3(0, 0.6, 0), Color("ffe28a"), 20 if what == "isle" else 9, 3.0)
	if what == "isle":
		BT.haptics.pulse(25)
		fly_coins(view.spot(w), 7)
		toast(BT.t("say.isle", {"n": isle_name(p)}), load("res://assets/goods/%s.webp" % game.goods[p]))
	elif what != "sea":
		toast(BT.t("find." + what), load("res://assets/finds/%s.webp" % what))
	if tab == "isles" or (tab == "chart" and what == "isle"):
		open_tab.call_deferred(tab)

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)
	if view:
		view.enter()

func _save_game() -> Dictionary:
	return game.to_dict()

func _make_stage() -> Control:
	view = IslandStage.new()
	view.game = game
	view.font = heading
	view.rowed.connect(func(_at: Vector2) -> void: _row())
	view.course.connect(_go)
	view.island_touched.connect(func(p: Vector2i) -> void:
		if game.homes.has(p):
			open_tab("isles")
		else:
			ask_settle(p))
	view.arch_touched.connect(_ask_leave)
	view.storm_touched.connect(func() -> void:
		BT.audio.play("storm", 1.4, 0.4)
		game.calm())
	return view

func _row() -> void:
	game.row()
	view.row_bits()
	BT.audio.play("oar", randf_range(0.9, 1.15), 0.4)

func _go(p: Vector2i) -> void:
	if game.go(p):
		BT.audio.play("bell", 1.3, 0.3)

func ask_settle(p: Vector2i) -> void:
	var cost := game.settle_cost()
	if game.wallet.get_amount("coins") < cost:
		BT.audio.play("no")
		toast(BT.t("isle.more", {"n": BTNumber.short(cost)}), load("res://assets/things/coin.webp"))
		return
	var b: Array = []
	for j in ["market", "light", "harbour"]:
		b.append([BT.t("job." + j) + ": " + BT.t("job.%s.info" % j), "good", func() -> void: game.settle(p, j)])
	b.append([BT.t("ui.cancel"), "line", null])
	popup(load("res://assets/goods/%s.webp" % game.goods[p]), BT.t("isle.cost", {"n": BTNumber.short(cost)}), isle_name(p), BT.t("isle.ask"), b, 130.0)

func _ask_leave() -> void:
	if game.is_done() and _overlay == null:
		popup(load("res://assets/finds/arch.webp"), BT.t("arch.small"), BT.t("arch.title"), BT.t("arch.info"), [[BT.t("arch.go"), "good", func() -> void: game.sail_on()], [BT.t("ui.cancel"), "line", null]])

func _worth() -> float:
	return game.worth()

func _auto() -> void:
	_turns += 1
	if not game.storm.is_empty() and float(game.storm.t) > 1.6:
		view._thunder = 1.0
		game.calm()
	if not game.is_busy() and not game.edge().is_empty():
		game.go(game.next_place())
	elif game.there and game.is_busy() and _turns % 3 == 0:
		game.row()
		view.row_bits()
	for p: Vector2i in game.found():
		if not game.homes.has(p) and game.settle(p, game.best_job()):
			break
	for i in 3:
		game.help_buy(0.75)

func _big() -> Callable:
	if game.is_done():
		return func() -> void: game.sail_on()
	return Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var h := HBoxContainer.new()
	_money.add_child(h)
	h.add_child(BTUI.icon(load("res://assets/things/coin.webp"), 52))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	h.add_child(v)
	_coins = title("0", 36, Color("ffe9a8"))
	v.add_child(_coins)
	_rate = BTUI.label("", 20, Color("c8e6ea"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -6)
	_where.add_child(w)
	_name = title("", 27, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_step = BTUI.label("", 20, Color("c8e6ea"))
	_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_step)
	_hint = title("", 25, Color("fff2b8"))
	_hint.add_theme_color_override("font_outline_color", col("night"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_hint)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_hint.position = Vector2(20, 112 + inset)
	_hint.size = Vector2(hud.size.x - 40, 40)
	air.purse = Vector2(46, 50 + inset)

func _tick(delta: float) -> void:
	game.tick(delta)

func _hint_now() -> String:
	if not game.storm.is_empty():
		return BT.t("hint.storm")
	if game.is_done():
		return BT.t("hint.arch")
	if not game.is_busy() and not game.edge().is_empty():
		return BT.t("hint.go")
	if game.stats.value("charted") < 2 and game.sea == 0:
		return BT.t("hint.round") if game.there else BT.t("hint.start")
	return ""

func _update() -> void:
	_coins.text = BTNumber.short(floorf(game.wallet.get_amount("coins")))
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.income())})
	_money.reset_size()
	_name.text = sea_name(game.sea)
	_step.text = BT.t("hud.map", {"n": game.map.size() - 1, "all": game.world.size(), "i": game.found().size(), "m": game.goods.size()})
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	_hint.text = _hint_now()
	air.kind = "motes"
	air.color = Color("ffffff")
	air.rays = 0.0
	var have := game.wallet.get_amount("coins")
	badge("ship", game.upgrades.defs.keys().any(func(id: String) -> bool: return not game.upgrades.is_maxed(id) and have >= game.upgrades.next_cost(id)))
	badge("isles", game.found().any(func(p: Vector2i) -> bool: return have >= (game.level_cost(p) if game.homes.has(p) else game.settle_cost())))
	badge("chart", game.is_done())

func _fill_tab(id: String) -> void:
	match id:
		"ship": _tab_ship()
		"isles": _tab_isles()
		"chart": _tab_chart()
		"more": _tab_more()

func _tab_ship() -> void:
	for id: String in game.upgrades.defs:
		var h := card()
		var art := BTUI.icon(load("res://assets/things/%s.webp" % (id if id != "ship" else "ship%d" % mini(game.upgrades.level("ship") + 1, 4))), 88)
		h.add_child(art)
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass, load("res://assets/things/coin.webp"))
		b.pressed.connect(func() -> void:
			if game.buy(id):
				BT.audio.play("buy")
				if id == "ship":
					_new_ship()
				bounce(b))
		live.append(func() -> void:
			var l := game.upgrades.level(id)
			if id == "ship":
				art.texture = load("res://assets/things/ship%d.webp" % mini(l + 1, 4))
				w[0].text = BT.t("boat.%d" % mini(l + 1, 4))
				w[1].text = BT.t("boat.info", {"n": "%.1f" % float(game.cfg.ship_power)}) if l < 4 else BT.t("boat.best")
			else:
				w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": l})]
				w[1].text = BT.t("up.%s.info" % id) + "\n" + BT.t("up.now", {"n": BTNumber.short(game.row_power() if id == "oars" else game.sail_power())})
			b.visible = not game.upgrades.is_maxed(id)
			b.text = BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _new_ship() -> void:
	view.burst(view.pos + Vector3(0, 1, 0), Color("ffe28a"), 30, 3.4)
	view.say(view.pos + Vector3(0, 2, 0), BT.t("boat.%d" % game.upgrades.level("ship")) + "!", Color("fff2a0"), 42)
	BT.audio.play("good")

func _tab_isles() -> void:
	var all := game.found()
	if all.is_empty():
		list.add_child(BTUI.label(BT.t("isle.none"), 23, col("soft"), true))
	elif game.homes.size() > 1:
		list.add_child(BTUI.label(BT.t("isle.trade", {"n": roundi((game.trade() - 1.0) * 100.0)}), 22, col("soft"), true))
	for p: Vector2i in all:
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/goods/%s.webp" % game.goods[p]), 88))
		var w := words(h, isle_name(p))
		var b := side_button(h, "", col("accent") if game.homes.has(p) else col("good"), func() -> void: pass, load("res://assets/things/coin.webp"))
		if game.homes.has(p):
			b.pressed.connect(func() -> void:
				if game.grow(p):
					BT.audio.play("buy")
					view.burst(IslandStage.world(p) + Vector3(0, 1.2, 0), Color("b8ffb0"), 8)
					bounce(b))
			live.append(func() -> void:
				if game.homes.has(p):
					w[0].text = "%s · %s" % [isle_name(p), BT.t("ui.level", {"n": game.homes[p].level})]
					w[1].text = "%s\n%s" % [BT.t("job." + str(game.homes[p].job)), BT.t("isle.earns", {"n": BTNumber.short(game.earns(p) * game.trade())})]
					b.text = BTNumber.short(game.level_cost(p))
					b.disabled = game.wallet.get_amount("coins") < game.level_cost(p))
		else:
			w[1].text = BT.t("isle.free")
			b.pressed.connect(func() -> void: ask_settle(p))
			live.append(func() -> void:
				b.text = BTNumber.short(game.settle_cost())
				b.disabled = game.wallet.get_amount("coins") < game.settle_cost())

func _tab_chart() -> void:
	if game.is_done():
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/finds/arch.webp"), 88))
		words(h, BT.t("arch.title"), BT.t("arch.card", {"n": game.world.size() + 1 - game.map.size()}))
		side_button(h, BT.t("arch.go"), col("good"), _ask_leave)
	list.add_child(BTUI.label(BT.t("chart.info"), 22, col("soft"), true))
	var c := IslandChart.new()
	c.game = game
	c.view = view
	c.chosen.connect(func(p: Vector2i) -> void:
		if game.goods.has(p) and game.map.has(p) and not game.homes.has(p):
			ask_settle(p)
		else:
			_go(p))
	list.add_child(c)
	for n in range(game.album.size() - 1, maxi(game.album.size() - 7, -1), -1):
		list.add_child(title(BT.t("chart.old", {"n": sea_name(n)}), 25, col("ink")))
		var o := IslandChart.new()
		o.game = game
		o.view = view
		o.old = n
		list.add_child(o)

func _tab_more() -> void:
	list.add_child(title(BT.t("more.crew"), 26, col("ink")))
	for who in ["captain", "fisher", "navigator", "trader", "cook", "builder"]:
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/people/%s.webp" % who), 92))
		words(h, BT.t("who." + who), BT.t("who.%s.info" % who))
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/finds/chest.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	match code:
		KEY_SPACE:
			if not game.storm.is_empty():
				game.calm()
			elif game.is_busy():
				_row()
			elif not game.edge().is_empty():
				_go(game.next_place())
			else:
				_ask_leave()
		KEY_W: _go(game.target + Vector2i(0, -1))
		KEY_S: _go(game.target + Vector2i(0, 1))
		KEY_A: _go(game.target + Vector2i(-1, 0))
		KEY_D: _go(game.target + Vector2i(1, 0))

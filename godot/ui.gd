class_name GameUI
extends CanvasLayer
## HUD, map, and one reusable modal that every menu goes through. Runs while the tree is paused.

const GOLD := Color("ffd76a")
const RED := Color("ff5a4f")
const GREEN := Color("4dff9a")
const TIER := {"low": "Low stakes", "medium": "Medium stakes", "high": "High Roller", "all_in": "ALL IN"}

var game: Game
var hud: Control
var modal: Control
var map_view: Control
var _toasts: VBoxContainer
var _speech: VBoxContainer
var _timer_bar: ProgressBar
var _timer := 0.0
var _on_timeout := Callable()
var _popups: Array[Dictionary] = []
var _theme: Theme
var _shade: ColorRect


func _ready() -> void:
	_theme = _build_theme()
	hud = Control.new()
	hud.theme = _theme
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	add_child(hud)
	_shade = ColorRect.new()
	_shade.color = Color(0.03, 0.01, 0.05, 0.82)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_toasts = VBoxContainer.new()
	_toasts.theme = _theme
	_toasts.position = Vector2(240, 96)
	_toasts.size = Vector2(800, 0)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_speech = _toasts.duplicate()
	_speech.position.y = 515  # above the wager and [E] prompts
	add_child(_speech)


func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("1b1020")
	panel.border_color = Color("b8862f")
	panel.set_border_width_all(3)
	panel.set_content_margin_all(26)
	t.set_stylebox("panel", "PanelContainer", panel)
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		var b := StyleBoxFlat.new()
		b.bg_color = {"normal": Color("3a1c33"), "hover": Color("5c2a4a"), "pressed": Color("2a1326"), "disabled": Color("221824")}.get(s, Color.TRANSPARENT)
		b.border_color = GOLD if s in ["hover", "focus"] else Color("6b4a2a")
		b.set_border_width_all(2)
		b.set_content_margin_all(9)
		t.set_stylebox(s, "Button", b)
	t.set_color("icon_disabled_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("8a7a8c"))
	return t


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		if is_instance_valid(_timer_bar):
			_timer_bar.value = _timer
		if _timer <= 0.0 and _on_timeout.is_valid():
			_on_timeout.call()
	for p in _popups.duplicate():
		p.life -= delta
		p.pos.y -= 18.0 * delta
		if p.life <= 0.0:
			_popups.erase(p)
	if hud.visible:
		hud.queue_redraw()


# --- Modal ---

func close() -> void:
	for n in [modal, map_view]:
		if is_instance_valid(n):
			n.queue_free()
	modal = null
	map_view = null
	_timer = 0.0
	_on_timeout = Callable()
	_shade.visible = false
	get_tree().paused = false


func _show_shade() -> void:
	_shade.visible = true
	_shade.color.a = 0.82 if game.in_room else 1.0


## buttons: [{text, use, disabled?, icon?}]. The first enabled one takes keyboard focus.
func show_modal(title: String, body: String, buttons: Array, secs := 0.0, on_timeout := Callable()) -> VBoxContainer:
	close()
	get_tree().paused = true
	_show_shade()
	modal = CenterContainer.new()
	modal.theme = _theme
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var panel := PanelContainer.new()
	modal.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 560
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 32)
	head.add_theme_color_override("font_color", GOLD)
	box.add_child(head)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.text = body
	box.add_child(text)
	if secs > 0.0:
		_timer = secs
		_on_timeout = on_timeout
		_timer_bar = ProgressBar.new()
		_timer_bar.max_value = secs
		_timer_bar.show_percentage = false
		_timer_bar.custom_minimum_size.y = 8
		box.add_child(_timer_bar)
	var focused := false
	for b: Dictionary in buttons:
		var btn := Button.new()
		btn.text = b.text
		btn.disabled = b.get("disabled", false)
		if b.has("icon"):
			btn.icon = b.icon
			btn.expand_icon = true
			btn.custom_minimum_size.y = 52
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(b.use)
		box.add_child(btn)
		if not focused and not btn.disabled:
			_focus_soon(btn)
			focused = true
	return box


## Space is both dash and "press the focused button", so a panicked dash must not
## accept a wager that just opened.
func _focus_soon(b: Button) -> void:
	var tw := b.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # dies with the button
	tw.tween_interval(0.4)
	tw.tween_callback(b.grab_focus)


func lounge(notice := "", greeting := "first") -> void:
	var m := Save.meta
	var body := "[color=#c9b6cf]%s[/color]\n\nSoul Chips: [color=#ffd76a]%d[/color]" % [Data.line(greeting), m.soul]
	if notice != "":
		body = "[color=#ff5a4f]%s[/color]\n\n%s" % [notice, body]
	if not m.scores.is_empty():
		body += "\n\nBest runs"
		for s: Dictionary in m.scores:
			body += "\n  %d   %s   seed %s" % [s.score, "died" if s.died else "cashed out", _plain(s.seed)]
	var seed_box := LineEdit.new()
	seed_box.placeholder_text = "Seed (leave empty for a random run)"
	seed_box.max_length = 32
	var buttons := []
	if not Save.run.is_empty():
		buttons.append({"text": "Continue run", "use": game.continue_run})
	buttons.append({"text": "New run as \"Lucky\" Luciano", "use": func():
		var s := seed_box.text
		if Save.run.is_empty():
			game.new_run(s)
		else:
			show_modal("Abandon your run?", "Starting again gives up the run in progress. It pays nothing.", [
				{"text": "Keep it", "use": lounge}, {"text": "Abandon it", "use": func(): game.new_run(s)}])})
	for id: String in Data.UPGRADES:
		var u: Dictionary = Data.UPGRADES[id]
		var lvl: int = m.upgrades.get(id, 0)
		var maxed: bool = lvl >= u.max
		buttons.append({"text": "%s %d/%d   %s   %s" % [u.name, lvl, u.max, u.text, "Maxed" if maxed else "%d Soul Chips" % Save.upgrade_cost(id)],
			"disabled": maxed or m.soul < Save.upgrade_cost(id), "use": func():
				Save.buy(id)
				lounge("", greeting)})
	buttons.append({"text": "Quit", "use": func(): get_tree().quit()})
	var box := show_modal("GRAVE BETS!", body, buttons)
	box.add_child(seed_box)
	box.move_child(seed_box, 2)


func _plain(s: String) -> String:
	return s.replace("[", "[lb]")


const HOUSE := Color("c9b6cf")  # colour of anything the House says


func wager(o: Dictionary, must: bool, done: Callable, secs := 0.0) -> void:
	var lose: String = "You lose the stake. " + {
		"low": "Streak drops by 1.", "medium": "Streak is halved.", "high": "Streak resets.", "all_in": "Streak resets."}[o.tier]
	if game.run.has("dead_mans_hand"):
		lose = "You lose the stake. Dead Man's Hand wipes your streak."
	if game.run.has("insurance"):
		lose += " Insurance refunds %d." % floori(o.stake / 2.0)
	if o.has("curse"):
		lose += " Cursed: -5 Luck for the run."
	var stake := "%d Chips (you have %d)" % [o.stake, game.run.chips]
	if game.run.has("blood_dividend"):
		stake += " and 8 HP"
	var body := "[color=#c9b6cf]%s[/color]\n\n[color=#ff9d5c]STAKE[/color]  %s\n[color=#9fd8ff]CONDITION[/color]  %s\n[color=#4dff9a]PAYOUT[/color]  %d Chips and +1 streak\n[color=#ff5a4f]FAILURE[/color]  %s" % [
		TIER[o.tier], stake, o.text, o.payout, lose]
	var no := func():
		done.call(false)
		if not must:
			say(Data.line("decline"))
	show_modal(o.title, body, [
		{"text": "Accept the wager", "use": func(): done.call(true)},
		{"text": "Back to the map" if must else "Decline (no penalty)", "use": no}], secs, no)


func chest(offer: Array, done: Callable) -> void:
	var o := game.run.odds(0.5)
	var a: Dictionary = Data.RELICS[offer[0]]
	var body := "[color=#ffd76a]%s %s[/color]\n%s" % [a.name, a.suits, a.text]
	var buttons := [{"text": "Take %s" % a.name, "icon": Data.icon(a.icon), "use": func(): done.call("take")}]
	if offer.size() > 1:
		var b: Dictionary = Data.RELICS[offer[1]]
		body += "\n\n[color=#ffd76a]Double or nothing[/color]\nWin both this and [color=#ffd76a]%s %s[/color], or leave with neither and half your streak.\n%s" % [b.name, b.suits, b.text]
		body += "\n\nBase odds %d%%  +  Luck %.1f%%  =  [color=#4dff9a]%.1f%% to win[/color]" % [o.base * 100, o.luck * 100, o.final * 100]
		buttons.append({"text": "Double or nothing", "icon": Data.icon("coins"), "use": func(): done.call("double")})
	buttons.append({"text": "Leave it for now", "use": func(): done.call("")})
	show_modal("Sunk-Cost Chest", body, buttons)


func pause() -> void:
	var relics := ""
	for id: String in game.run.relics:
		relics += "\n[color=#ffd76a]%s %s[/color]  %s" % [Data.RELICS[id].name, Data.RELICS[id].suits, Data.RELICS[id].text]
	show_modal("Paused", "Seed: %s\n\nWASD move   Mouse aim   Left click revolver   Right click Derringer\nSpace dash   R reload   E Russian Roulette / use   F wager   Tab map\n%s" % [
		_plain(game.run.seed_text), relics], [
		{"text": "Resume", "use": close},
		{"text": "Quit to the Lounge (you restart this room when you continue)", "use": func():
			game._set_playing(false)
			game._clear_room()
			lounge()}])


func summary(r: RunState, died: bool, souls: int) -> void:
	var s := r.stats
	show_modal("The House wins" if died else "Cashed out", (
		"[color=#c9b6cf]%s[/color]\n\nSoul Chips earned: [color=#ffd76a]%d[/color]\nFinal score: [color=#ffd76a]%d[/color]\n\n" % [Data.line("died" if died else "cashed"), maxi(souls, 0), r.score()]
		+ "Kills %d   Rooms %d   Elites %d   Bosses %d\nWagers %d   Won %d   Lost %d   Largest %d\nBest streak %d   Chips earned %d   Chips lost %d   Damage taken %d\n\nSeed: %s" % [
			s.kills, s.rooms, s.elites, s.bosses, s.wagers, s.wagers_won, s.wagers_lost, s.largest_wager,
			s.best_streak, s.chips_earned, s.chips_lost, s.damage_taken, _plain(r.seed_text)]),
		[{"text": "Back to the Lounge", "use": lounge.bind("", "back_dead" if died else "back_cash")}])


# --- Map ---

func show_map() -> void:
	close()
	get_tree().paused = true
	_show_shade()
	var run := game.run
	map_view = Control.new()
	map_view.theme = _theme
	map_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(map_view)
	map_view.draw.connect(_draw_map)
	var open: Array = [] if game.in_room else run.reachable()
	var focused := false
	for i in run.map.size():
		var n: Dictionary = run.map[i]
		var b := Button.new()
		b.icon = Data.icon(Data.ROOMS[n.type].icon)
		b.expand_icon = true
		b.tooltip_text = n.type
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		b.size = Vector2(32, 32)
		b.position = _node_pos(i) - Vector2(16, 16)
		b.disabled = not i in open
		b.modulate = Color.WHITE if i in open or i == run.node else Color(1, 1, 1, 0.6)
		b.pressed.connect(func(): game.choose_node(i))
		map_view.add_child(b)
		if i in open and not focused:
			_focus_soon(b)
			focused = true

	var side := VBoxContainer.new()
	side.position = Vector2(800, 60)
	side.custom_minimum_size.x = 420
	side.add_theme_constant_override("separation", 10)
	map_view.add_child(side)
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size.x = 420
	info.text = "[font_size=30][color=#ffd76a]Floor %d: %s[/color][/font_size]\n\nChips [color=#ffd76a]%d[/color]   HP %d/%d\nLuck %d   Streak %d   Ammo %d\n\nReach a cash-out cage (gold line) to leave with your winnings." % [
		run.depth + 1, Data.FLOORS[run.depth % Data.FLOORS.size()].name, run.chips, run.hp, run.max_hp, run.luck(), run.streak, run.cylinder.size() + run.reserve]
	side.add_child(info)
	for type: String in Data.ROOMS:
		var row := HBoxContainer.new()
		var pic := TextureRect.new()
		pic.texture = Data.icon(Data.ROOMS[type].icon)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(30, 30)
		row.add_child(pic)
		var l := Label.new()
		l.text = {"Normal": "Normal", "Elite": "Elite: tougher, may drop a relic", "Treasure": "Treasure", "Shop": "Shop",
			"Danger": "Danger: must accept a wager to enter", "Boss": "Boss"}[type]
		row.add_child(l)
		side.add_child(row)
	if game.in_room:
		_side_button(side, "Back to the room (Tab)", close)
	else:
		if run.at_cage():
			_side_button(side, "Cash out: %d Soul Chips (%.2fx)" % [run.soul_payout(false), run.cage_mult()], game.cash_out)
			var next := Label.new()
			next.text = "Next cage pays %.2fx. Dying now pays %d." % [run.cage_mult(1), run.soul_payout(true)]
			side.add_child(next)
		if run.node >= 0 and run.map[run.node].type == "Boss":
			_side_button(side, "Go deeper: tougher floor, bigger multiplier", func():
				run.descend()
				game.open_map())
		_side_button(side, "Save and quit to the Lounge", lounge)


func _side_button(side: Control, text: String, use: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(use)
	side.add_child(b)


func _node_pos(i: int) -> Vector2:
	var n: Dictionary = game.run.map[i]
	return Vector2(400 if n.type == "Boss" else 190 + (i % Data.MAP_COLS) * 140, 692 - n.row * 33)


func _draw_map() -> void:
	var run := game.run
	for r in range(Data.CAGE_EVERY - 1, Data.MAP_ROWS, Data.CAGE_EVERY):
		var y := 692 - r * 33
		map_view.draw_rect(Rect2(110, y - 16, 580, 32), Color(1.0, 0.84, 0.4, 0.10))
		map_view.draw_rect(Rect2(110, y - 16, 580, 32), Color(1.0, 0.84, 0.4, 0.5), false, 1.0)
		map_view.draw_string(ThemeDB.fallback_font, Vector2(48, y + 6), "CAGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var open: Array = run.reachable()
	for i in run.map.size():
		for j: int in run.map[i].next:
			var lit: bool = i == run.node and j in open
			map_view.draw_line(_node_pos(i), _node_pos(j), GOLD if lit else Color(1, 1, 1, 0.16), 3.0 if lit else 1.5)
	if run.node >= 0:
		map_view.draw_circle(_node_pos(run.node), 20.0, Color("5c2a4a"))
	for i: int in open:
		map_view.draw_arc(_node_pos(i), 19.0, 0, TAU, 28, GOLD, 2.0)


func _unhandled_input(event: InputEvent) -> void:
	# Escape and Tab only back out of screens that have a room behind them.
	if not game.in_room or not get_tree().paused:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("map"):
		if _on_timeout.is_valid():
			_on_timeout.call()
		else:
			close()
		get_viewport().set_input_as_handled()


# --- HUD ---

## Spoken lines sit at the bottom like subtitles, clear of whoever is talking.
func say(text: String, color := HOUSE) -> void:
	for old in _speech.get_children():
		old.free()
	_float(text, color, _speech, 3.5)


func toast(text: String, color := Color.WHITE) -> void:
	_float(text, color, _toasts, 2.6)


func _float(text: String, color: Color, box: Container, secs: float) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 800
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	box.add_child(l)
	if box.get_child_count() > 4:
		box.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func clear_toasts() -> void:
	for n in _toasts.get_children() + _speech.get_children():
		n.queue_free()


func popup(text: String, world: Vector2, color: Color) -> void:
	_popups.append({"text": text, "pos": world, "color": color, "life": 0.5})


func _text(pos: Vector2, s: String, color := Color.WHITE, px := 18, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := ThemeDB.fallback_font
	hud.draw_string_outline(f, pos, s, align, width, px, 10, Color(0, 0, 0, color.a))
	hud.draw_string(f, pos, s, align, width, px, color)


func _bar(r: Rect2, frac: float, color: Color) -> void:
	hud.draw_rect(r.grow(2), Color.BLACK)
	hud.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0, 1), r.size.y)), color)


func _draw_hud() -> void:
	var run := game.run
	if run == null:
		return
	var p := game.player
	_bar(Rect2(24, 24, 240, 22), run.hp / float(run.max_hp), RED)
	_text(Vector2(32, 41), "%d / %d" % [run.hp, run.max_hp], Color.WHITE, 16)
	hud.draw_texture_rect(Data.icon("coin"), Rect2(18, 54, 34, 34), false)
	_text(Vector2(56, 78), str(run.chips), GOLD, 24)
	_text(Vector2(150, 78), "Luck %d" % run.luck(), Color("9fd8ff"))
	var mult := run.payout_mult()
	_text(Vector2(24, 112), "Streak %d%s" % [run.streak, "   payouts %.2fx" % mult if mult > 1.0 else ""], GREEN if run.streak >= 3 else Color.WHITE)
	for i in run.relics.size():
		hud.draw_texture_rect(Data.icon(Data.RELICS[run.relics[i]].icon), Rect2(20 + i * 38, 122, 36, 36), false)

	# Cylinder: the player sees the next chambers, except during Russian Roulette.
	for i: int in Data.REVOLVER.mag:
		var at := Vector2(44 + i * 34, 676)
		hud.draw_circle(at, 14, Color.BLACK)
		if i < run.cylinder.size():
			hud.draw_circle(at, 11, Data.CHAMBERS["hot" if run.russian else run.cylinder[i]].color)
			if run.russian:
				_text(at + Vector2(-5, 7), "?", Color.WHITE, 18)
		if i == 0:
			hud.draw_arc(at, 15, 0, TAU, 24, GOLD, 2.0)
	_text(Vector2(250, 683), "/ %d" % run.reserve, RED if run.reserve == 0 else Color.WHITE, 20)
	if p.reload_left > 0.0:
		_text(Vector2(24, 650), "Reloading...", GOLD)
	elif run.cylinder.is_empty():
		_text(Vector2(24, 650), "Empty", RED)
	_text(Vector2(330, 683), "Derringer %s" % ("reloading" if p.alt_reload > 0.0 else "%d/%d" % [p.alt_mag, Data.DERRINGER.mag]), Color("9fd8ff"))
	_text(Vector2(1010, 650), "Dash [Space]", Color.WHITE, 16)
	_bar(Rect2(1130, 638, 126, 12), 1.0 - p.dash_cd / Data.PLAYER.dash_cd, Color("9fd8ff"))
	_text(Vector2(1010, 682), "Roulette [E]", Color.WHITE, 16)
	_bar(Rect2(1130, 670, 126, 12), 1.0 - p.active_cd / Data.PLAYER.active_cd, Color("ffb02e"))

	var y := 40.0
	for w: Dictionary in run.active:
		var note := ""
		if w.has("secs"):
			note = "%.1fs left" % maxf(w.left, 0.0)
		elif w.cond == "hits":
			note = "%d more hits allowed" % (w.limit - w.hits)
		elif w.cond == "dash":
			note = "no dashing"
		_text(Vector2(900, y), "%s: %s" % [w.title, note], GOLD, 18, HORIZONTAL_ALIGNMENT_RIGHT, 356)
		_text(Vector2(900, y + 20), "%d Chips for %d" % [w.stake, w.payout], Color("c9b6cf"), 16, HORIZONTAL_ALIGNMENT_RIGHT, 356)
		y += 50.0
	if is_instance_valid(game.boss):
		_text(Vector2(340, 36), game.boss.def.name, Color.WHITE, 18, HORIZONTAL_ALIGNMENT_CENTER, 600)
		_bar(Rect2(340, 46, 600, 14), game.boss.hp / float(game.boss.max_hp), Color("ff2e63"))
	if not game.mid_offer.is_empty():
		_text(Vector2(340, 590), "WAGER AVAILABLE: press F", GOLD if fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.4 else Color.WHITE, 26, HORIZONTAL_ALIGNMENT_CENTER, 600)
	var t := game.nearest_thing()
	if not t.is_empty():
		_text(Vector2(140, 628), "[E] %s" % t.text, Color.WHITE, 18, HORIZONTAL_ALIGNMENT_CENTER, 1000)
	var to_screen := game.get_viewport().get_canvas_transform()
	for q in _popups:
		_text(to_screen * q.pos - Vector2(20, 0), q.text, Color(q.color, q.life * 2.0), 16, HORIZONTAL_ALIGNMENT_CENTER, 40)

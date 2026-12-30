class_name GameUI
extends CanvasLayer
## HUD, maps, and one reusable modal that every menu goes through. Runs while the tree is paused.
## Everything here is laid out on the same 480 x 270 pixels as the room, as in docs/sketches/src/hud.py.

const SMALL := preload("res://art/fonts/Silkscreen.ttf")
const BIG := preload("res://art/fonts/Jacquard12.ttf")
const NEXT := preload("res://art/heroes/next.png")
const SMALL_PX := 8  # the sizes where one font pixel is one game pixel
const BIG_PX := 21
const TIER := {"low": "Low stakes", "medium": "Medium stakes", "high": "High Roller", "all_in": "All in"}
const SCREEN := Vector2(480, 270)

var game: Game
var hud: Control
var modal: Control
var map_view: Control
var picked := -1  # stage selected on the route map
var _toasts: VBoxContainer
var _speech: VBoxContainer
var _timer_bar: ProgressBar
var _timer := 0.0
var _on_timeout := Callable()
var _popups: Array[Dictionary] = []
var _theme: Theme
var _shade: ColorRect
var _box := {}  # frames by accent


func _ready() -> void:
	_theme = _build_theme()
	hud = _screen()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	add_child(hud)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_toasts = VBoxContainer.new()
	_toasts.theme = _theme
	_toasts.position = Vector2(110, 48)
	_toasts.size = Vector2(260, 0)
	_toasts.add_theme_constant_override("separation", 1)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_speech = _toasts.duplicate()
	_speech.position.y = 172  # above the [E] prompt
	add_child(_speech)


func _screen() -> Control:
	var c := Control.new()
	c.theme = _theme
	c.size = SCREEN
	return c


func _build_theme() -> Theme:
	for f: FontFile in [SMALL, BIG]:  # hard edges: a font pixel is a game pixel
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	for i in 2:
		var b := StyleBoxTexture.new()
		b.texture = Data.cell(Data.house("frames"), Rect2(i * 24, 0, 24, 24))
		b.set_texture_margin_all(4)
		b.set_content_margin_all(4)
		_box[["G2", "G4"][i]] = b
	var t := Theme.new()
	t.default_font = SMALL
	t.default_font_size = SMALL_PX
	var panel: StyleBoxTexture = _box.G2.duplicate()
	panel.set_content_margin_all(10)
	t.set_stylebox("panel", "PanelContainer", panel)
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(s, "Button", _box["G4" if s in ["hover", "focus"] else "G2"])
	t.set_color("font_color", "Button", Data.pal("B4"))
	t.set_color("font_hover_color", "Button", Data.pal("G4"))
	t.set_color("font_focus_color", "Button", Data.pal("G4"))
	t.set_color("font_pressed_color", "Button", Data.pal("G3"))
	t.set_color("font_disabled_color", "Button", Data.pal("I5"))
	t.set_color("icon_disabled_color", "Button", Color.WHITE)
	t.set_constant("icon_max_width", "Button", 20)
	t.set_color("font_color", "Label", Data.pal("B4"))
	t.set_color("default_color", "RichTextLabel", Data.pal("B4"))
	t.set_constant("line_separation", "RichTextLabel", 2)
	t.set_stylebox("normal", "LineEdit", _box.G2)
	t.set_stylebox("focus", "LineEdit", _box.G4)
	t.set_color("font_color", "LineEdit", Data.pal("B4"))
	t.set_color("font_placeholder_color", "LineEdit", Data.pal("I6"))
	t.set_color("caret_color", "LineEdit", Data.pal("G4"))
	var trough := StyleBoxFlat.new()
	trough.bg_color = Data.pal("R0")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Data.pal("R3")
	t.set_stylebox("background", "ProgressBar", trough)
	t.set_stylebox("fill", "ProgressBar", fill)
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


# --- Drawing on the grid ---

## Text with the sketch's one-pixel ink outline. `at` is the sketch's own corner; align is 0 left, 1 middle, 2 right.
## Returns the width.
func _text(on: CanvasItem, at: Vector2, s: String, color := "B4", big := false, align := 0, alpha := 1.0) -> int:
	var font := BIG if big else SMALL
	var px := BIG_PX if big else SMALL_PX
	var w := int(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var p := Vector2(at.x - (w if align == 2 else (w / 2 if align == 1 else 0)), at.y + (16 if big else 11)).round()
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			if x or y:
				on.draw_string(font, p + Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Data.INK, alpha))
	on.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Data.pal(color), alpha))
	return w


func _tex(on: CanvasItem, id: String, at: Vector2) -> void:
	on.draw_texture(Data.house(id), at)


func _piece(on: CanvasItem, i: int, at: Vector2) -> void:
	on.draw_texture_rect_region(Data.house("hud"), Rect2(at, Vector2(16, 16)), Rect2(i * 16, 0, 16, 16))


func _rect(on: CanvasItem, x: float, y: float, w: float, h: float, color: String) -> void:
	on.draw_rect(Rect2(x, y, w, h), Data.pal(color) if color != "ink" else Data.INK)


## Five hearts for a full bar, by halves, rounded up: the last half only goes when you fall.
func _hearts(on: CanvasItem, at: Vector2) -> void:
	var halves := ceili(game.run.hp * 10.0 / game.run.max_hp)
	for i in 5:
		_piece(on, clampi(halves - i * 2, 0, 2), at + Vector2(i * 14, 0))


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
	_shade.color = Color(Data.INK, 0.82 if game.in_room else 1.0)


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
	box.custom_minimum_size.x = 340
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", BIG)
	head.add_theme_font_size_override("font_size", BIG_PX)
	head.add_theme_color_override("font_color", Data.pal("G4"))
	box.add_child(head)
	if body != "":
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
		_timer_bar.custom_minimum_size.y = 4
		box.add_child(_timer_bar)
	var focused := false
	for b: Dictionary in buttons:
		var btn := Button.new()
		btn.text = b.text
		btn.disabled = b.get("disabled", false)
		if b.has("icon"):
			btn.icon = b.icon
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
	var body := "[color=#cfc0a0]%s[/color]\n\nSoul Chips: [color=#7fc4cc]%d[/color]" % [Data.line(greeting), m.soul]
	if notice != "":
		body = "[color=#e5483c]%s[/color]\n\n%s" % [notice, body]
	var seed_box := LineEdit.new()
	seed_box.placeholder_text = "Seed (leave empty for a random run)"
	seed_box.max_length = 32
	var buttons := []
	if not Save.run.is_empty():
		buttons.append({"text": "Continue run", "use": game.continue_run})
	buttons.append({"text": "New run", "use": func():
		var s := seed_box.text
		if Save.run.is_empty():
			_choose(s)
		else:
			show_modal("Abandon your run?", "Starting again gives up the run in progress. It pays nothing.", [
				{"text": "Keep it", "use": lounge}, {"text": "Abandon it", "use": _choose.bind(s)}])})
	buttons.append({"text": "Spend Soul Chips", "use": _upgrades.bind(greeting)})
	if not m.scores.is_empty():
		buttons.append({"text": "Best runs", "use": _best_runs.bind(greeting)})
	buttons.append({"text": "Quit", "use": func(): get_tree().quit()})
	var box := show_modal("Grave Bets", body, buttons)
	box.add_child(seed_box)
	box.move_child(seed_box, 2)


## Who takes the seat. ponytail: all five are free; the Soul Chip prices are in the design doc, section 14.7.
func _choose(seed_text: String) -> void:
	var box := show_modal("Who sits down?", " ", [])
	var text: RichTextLabel = box.get_child(1)
	text.custom_minimum_size.y = 66
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	box.move_child(row, 1)
	for who: String in Data.HEROES:
		var h: Dictionary = Data.HEROES[who]
		var b := Button.new()
		b.text = h.name
		b.icon = Data.portrait(who)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(72, 72)
		b.add_theme_constant_override("icon_max_width", 48)
		var show := func(): text.text = "[color=#ecc976]%s[/color]  Health %d   Speed %d\n%s" % [h.text.capitalize(), h.hp, h.speed, h.keys]
		b.focus_entered.connect(show)
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(game.new_run.bind(seed_text, who))
		row.add_child(b)
		if who == "luciano":
			show.call()
			_focus_soon(b)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(lounge)
	box.add_child(back)


func _upgrades(greeting: String) -> void:
	var m := Save.meta
	var buttons := []
	for id: String in Data.UPGRADES:
		var u: Dictionary = Data.UPGRADES[id]
		var lvl: int = m.upgrades.get(id, 0)
		var maxed: bool = lvl >= u.max
		buttons.append({"text": "%s %d/%d:  %s,  %s" % [u.name, lvl, u.max, u.text, "maxed" if maxed else "%d Soul Chips" % Save.upgrade_cost(id)],
			"disabled": maxed or m.soul < Save.upgrade_cost(id), "use": func():
				Save.buy(id)
				_upgrades(greeting)})
	buttons.append({"text": "Back", "use": lounge.bind("", greeting)})
	show_modal("Spend Soul Chips", "You have [color=#7fc4cc]%d[/color]." % m.soul, buttons)


func _best_runs(greeting: String) -> void:
	var body := ""
	for s: Dictionary in Save.meta.scores:
		body += "%d   %s   seed %s\n" % [s.score, "died" if s.died else "cashed out", _plain(s.seed)]
	show_modal("Best runs", body, [{"text": "Back", "use": lounge.bind("", greeting)}])


func _plain(s: String) -> String:
	return s.replace("[", "[lb]")


const HOUSE := "B3"  # colour of anything the House says


func wager(o: Dictionary, done: Callable, secs := 0.0) -> void:
	var lose: String = "You lose the stake. " + {
		"low": "Streak drops by 1.", "medium": "Streak is halved.", "high": "Streak resets.", "all_in": "Streak resets."}[o.tier]
	if game.run.has("dead_mans_hand"):
		lose = "You lose the stake. Dead Man's Hand wipes your streak."
	if game.run.has("insurance"):
		lose += " Insurance refunds %d." % floori(o.stake / 2.0)
	var stake := "%d Chips of your %d" % [o.stake, game.run.chips]
	if game.run.has("blood_dividend"):
		stake += " and 8 HP"
	var body := "[color=#cfc0a0]%s[/color]\n\n[color=#ff8a5c]STAKE[/color]  %s\n[color=#7fc4cc]CONDITION[/color]  %s\n[color=#5cc98a]PAYOUT[/color]  %d Chips and +1 streak\n[color=#e5483c]FAILURE[/color]  %s" % [
		TIER[o.tier], stake, o.text, o.payout, lose]
	var no := func():
		done.call(false)
		say(Data.line("decline"))
	show_modal(o.title, body, [
		{"text": "Accept the wager", "use": func(): done.call(true)},
		{"text": "Decline (no penalty)", "use": no}], secs, no)


func chest(offer: Array, done: Callable) -> void:
	var o := game.run.odds(0.5)
	var a: Dictionary = Data.RELICS[offer[0]]
	var body := "[color=#ecc976]%s[/color]\n%s" % [a.name, a.text]
	var buttons := [{"text": "Take %s" % a.name, "icon": Data.icon(a.icon), "use": func(): done.call("take")}]
	if offer.size() > 1:
		var b: Dictionary = Data.RELICS[offer[1]]
		body += "\n\n[color=#ecc976]Double or nothing[/color]\nWin both this and [color=#ecc976]%s[/color], or leave with neither and half your streak.\n%s" % [b.name, b.text]
		body += "\n\n" + _odds(o)
		buttons.append({"text": "Double or nothing", "icon": Data.icon("coins"), "use": func(): done.call("double")})
	buttons.append({"text": "Leave it for now", "use": func(): done.call("")})
	show_modal("Sunk-Cost Chest", body, buttons)


func _odds(o: Dictionary) -> String:
	return "Base odds %d%%  +  Luck %.1f%%  =  [color=#5cc98a]%.1f%% to win[/color]" % [o.base * 100, o.luck * 100, o.final * 100]


func chip_chest(n: int, done: Callable) -> void:
	show_modal("Sunk-Cost Chest", "%d Chips. Free, or bet it: win %d, or leave with nothing and half your streak.\n\n%s" % [n, n * 2, _odds(game.run.odds(0.5))], [
		{"text": "Take %d Chips" % n, "use": func(): done.call("take")},
		{"text": "Double or nothing", "use": func(): done.call("double")},
		{"text": "Leave it for now", "use": func(): done.call("")}])


func fountain(done: Callable) -> void:
	var run := game.run
	var f: Dictionary = Data.FOUNTAIN
	show_modal("Fountain of Misfortune", "It has heard worse than yours. It drinks once.\n\nMisfortune: [color=#e5483c]%d of %d[/color], one for every bet you lose.\n\n[color=#ecc976]Toss in %d Chips[/color]\n%d%%  a drink\n%d%%  %d Chips\n%d%%  a marker, which blocks one hit\n[color=#e5483c]%d%%  a curse: your next fight has a twist and pays nothing[/color]" % [
		run.misfortune, f.max_misfortune, f.cost, f.odds.drink, f.odds.chips, f.chips, f.odds.armor, f.odds.curse], [
		{"text": "Give it your bad luck: +%d Luck this run" % (run.misfortune * f.luck), "disabled": run.misfortune == 0, "use": func(): done.call("give")},
		{"text": "Toss in %d of your %d Chips" % [f.cost, run.chips], "disabled": run.chips < f.cost, "use": func(): done.call("toss")},
		{"text": "Walk away", "use": func(): done.call("")}])


func _standing() -> String:
	var run := game.run
	var mult := run.payout_mult()
	return "Health %d/%d   Luck %d   Misfortune %d   Streak %d%s" % [run.hp, run.max_hp, run.luck(), run.misfortune, run.streak, "   Payouts %.2fx" % mult if mult > 1.0 else ""]


func pause() -> void:
	var relics := ""
	for id: String in game.run.relics:
		relics += "\n[color=#ecc976]%s[/color]  %s" % [Data.RELICS[id].name, Data.RELICS[id].text]
	show_modal("Paused", "%s\nSeed: %s\n\nWASD move   Mouse aim   Space dash   E also uses things   F wager   Tab map\n%s\n%s" % [
		_standing(), _plain(game.run.seed_text), Data.HEROES[game.run.who].keys, relics], [
		{"text": "Resume", "use": close},
		{"text": "Quit to the Lounge (this stage starts over)", "use": func():
			game._set_playing(false)
			game._clear_room()
			lounge()}])


func summary(r: RunState, died: bool, souls: int) -> void:
	var s := r.stats
	show_modal("The House wins" if died else "Cashed out", (
		"[color=#cfc0a0]%s[/color]\n\nSoul Chips earned: [color=#ecc976]%d[/color]\nFinal score: [color=#ecc976]%d[/color]\n\n" % [Data.line("died" if died else "cashed"), maxi(souls, 0), r.score()]
		+ "Kills %d   Rooms %d   Elites %d   Bosses %d\nWagers %d   Won %d   Lost %d   Largest %d\nBest streak %d   Damage taken %d\nChips earned %d   Chips lost %d\n\nSeed: %s" % [
			s.kills, s.rooms, s.elites, s.bosses, s.wagers, s.wagers_won, s.wagers_lost, s.largest_wager,
			s.best_streak, s.damage_taken, s.chips_earned, s.chips_lost, _plain(r.seed_text)]),
		[{"text": "Back to the Lounge", "use": lounge.bind("", "back_dead" if died else "back_cash")}])


# --- The climb ---

## The House as a mountain, shown at the foot of every ledge.
func show_climb(done: Callable) -> void:
	close()
	get_tree().paused = true
	_show_shade()
	map_view = _screen()
	map_view.clip_contents = true
	add_child(map_view)
	var pic := TextureRect.new()
	pic.texture = Data.house("climb")
	map_view.add_child(pic)
	var ledge: int = game.run.depth % Data.FLOORS.size()
	pic.draw.connect(func():
		for i in Data.FLOORS.size():
			var f: Dictionary = Data.FLOORS[i]
			var at := Vector2(170 + (300 - i * 46) / 2 + 16, 240 - i * 56)
			_text(pic, at + Vector2(0, -3), "%d  %s" % [i + 1, f.name], f.ink, true)
			_text(pic, at + Vector2(0, 15), f.sin, "B3" if i >= ledge else "I6")
		if game.run.depth == 0:
			_text(pic, Vector2(112, 316), "The House gate: you died owing")
			_lucky(pic, Vector2(66, 286))
		else:
			_lucky(pic, Vector2(170 - (300 - ledge * 46) / 2 - 10, 274 - ledge * 56 - 34)))
	# The picture is taller than the screen: start on the ledge below and climb to this one.
	var view := func(i: int) -> float: return -clampf(274 - i * 56 - 150, 0, 90)
	pic.position.y = view.call(maxi(ledge - 1, 0)) if game.run.depth > 0 else -90.0
	if ledge > 0:
		pic.create_tween().tween_property(pic, "position:y", view.call(ledge), 0.8)
	var go := _button(map_view, "Climb", Rect2(416, 4, 60, 20), done)
	_focus_soon(go)


func _lucky(on: CanvasItem, at: Vector2) -> void:
	var pic := Data.portrait(game.run.who)
	on.draw_texture(pic, at + Vector2(0, 36 - pic.get_height()))


func _button(on: Control, text: String, r: Rect2, use: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(use)
	on.add_child(b)  # first, so the theme is known when the size is set
	b.position = r.position
	b.size = r.size
	return b


# --- Route map ---

const BOSS := preload("res://art/sprites/boss.png")
const CHIP := {"Normal": 0, "Elite": 1, "Danger": 2, "Treasure": 3, "Shop": 4}  # cells of stage_chips.png; 5 is unknown, +6 is dim
const SIGHT := 3  # columns ahead you can read
const ROUTE := Vector2(690, 176)

var _track: Control


func show_map() -> void:
	close()
	get_tree().paused = true
	_show_shade()
	var run := game.run
	map_view = _screen()
	add_child(map_view)
	map_view.draw.connect(_draw_map_bars)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0, 42)
	scroll.size = Vector2(480, ROUTE.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_view.add_child(scroll)
	_track = Control.new()
	_track.custom_minimum_size = ROUTE
	_track.draw.connect(_draw_route)
	_track.gui_input.connect(func(e: InputEvent):  # drag to look ahead; the wheel already works
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			scroll.scroll_horizontal -= int(e.relative.x))
	scroll.add_child(_track)
	var at := _node_pos(run.node).x if run.node >= 0 else 60.0
	(func(): scroll.scroll_horizontal = int(at - 166)).call_deferred()  # it has no size until it is laid out

	var open: Array = [] if game.in_room else run.reachable()
	picked = -1
	var go: Button
	if game.in_room:
		go = _button(map_view, "Back", Rect2(398, 230, 72, 30), close)
		_focus_soon(go)
		return
	var cage := run.at_cage()
	var main := Rect2(398, 225, 72, 20) if cage else Rect2(398, 230, 72, 30)
	if run.node >= 0 and run.map[run.node].type == "Boss":
		go = _button(map_view, "Go deeper", main, game.descend)
		_focus_soon(go)
	else:
		go = _button(map_view, "Go in", main, func(): game.choose_node(picked))
	if cage:
		_button(map_view, "Cash out", Rect2(398, 247, 72, 20), _confirm_cash_out)
	_button(map_view, "Menu", Rect2(338, 236, 52, 20), _map_menu)
	for i: int in open:
		var b := Button.new()
		for s in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.tooltip_text = run.map[i].type
		b.size = Vector2(47, 47)
		b.position = _node_pos(i) - Vector2(23, 25)
		b.focus_entered.connect(func(): _pick(i))
		b.pressed.connect(func():
			_pick(i)
			go.grab_focus())
		_track.add_child(b)
		if picked < 0:
			_pick(i)
			_focus_soon(b)


func _pick(i: int) -> void:
	picked = i
	_track.queue_redraw()
	map_view.queue_redraw()


func _confirm_cash_out() -> void:
	var run := game.run
	show_modal("Cash out?", "Leave the House now with [color=#7fc4cc]%d Soul Chips[/color] (%.2fx).\n\nThe next cage pays %.2fx. Dying now pays %d." % [
		run.soul_payout(false), run.cage_mult(), run.cage_mult(1), run.soul_payout(true)], [
		{"text": "Stay", "use": show_map}, {"text": "Cash out and end the run", "use": game.cash_out}])


func _map_menu() -> void:
	var run := game.run
	show_modal("Ledge %d: %s" % [run.depth + 1, Data.FLOORS[run.depth % Data.FLOORS.size()].name],
		_standing() + ("\nRounds %d" % (run.cylinder.size() + run.reserve) if run.who == "luciano" else "") + "\n\nYou can cash out after every second stage, and after the boss.", [
		{"text": "Back to the map", "use": show_map},
		{"text": "See the climb", "use": show_climb.bind(show_map)},
		{"text": "Save and quit to the Lounge", "use": lounge}])


func _node_pos(i: int) -> Vector2:
	var n: Dictionary = game.run.map[i]
	return Vector2(612, 92) if n.type == "Boss" else Vector2(90 + n.row * 76, 40 + i % Data.MAP_COLS * 50)


func _dots(from: Vector2, to: Vector2, hot: bool) -> void:
	var size := 3 if hot else 2
	var n := int(from.distance_to(to) / (6 if hot else 8))
	for i in n + 1:
		var p := Vector2(Vector2i(from.lerp(to, i / float(maxi(n, 1)))))
		_rect(_track, p.x - 1, p.y - 1, size + 2, size + 2, "ink")
		_rect(_track, p.x, p.y, size, size, "G4" if hot else "I5")


func _draw_route() -> void:
	var run := game.run
	var open: Array = [] if game.in_room else run.reachable()
	var col: int = run.map[run.node].row if run.node >= 0 else -1
	_tex(_track, "route", Vector2.ZERO)
	var boss := run.map.size() - 1
	_track.draw_texture_rect_region(BOSS, Rect2(604, 64, 48, 48), Rect2(0, 0, 48, 48), Data.FIGURE)
	for i in Data.MAP_COLS:
		_dots(Vector2(76, 92), _node_pos(i), i in open if run.path.is_empty() else run.path[0] == i)
	for i in run.map.size():
		for j: int in run.map[i].next:
			var step := run.path.find(i)
			var walked: bool = step >= 0 and step + 1 < run.path.size() and run.path[step + 1] == j
			_dots(_node_pos(i), Vector2(578, 104) if j == boss else _node_pos(j), walked or (i == run.node and j in open))
	var chips := Data.house("stage_chips")
	for i in boss:
		var n: Dictionary = run.map[i]
		var p := _node_pos(i) - Vector2(0, 8)
		var known: bool = n.row <= maxi(col, 0) + SIGHT
		var passed: bool = n.row <= col and not i in run.path
		var cell: int = (CHIP[n.type] if known else 5) + (6 if passed else 0)
		if i == picked:
			_tex(_track, "sel", p + Vector2(-23, -17))
		_track.draw_texture_rect_region(chips, Rect2(p + Vector2(-18, -10), Vector2(37, 37)), Rect2(cell % 6 * 37, cell / 6 * 37, 37, 37))
		if not known:
			_text(_track, p + Vector2(1, -3), "?", "I5", false, 1)
		elif i != run.node:
			_text(_track, p + Vector2(0, 22), n.type, "G4" if i in open else ("I6" if passed else "B4"), false, 1)
	if run.node == boss or picked == boss:
		_text(_track, Vector2(628, 114), "You" if run.node == boss else "Boss", "G4", false, 1)
	# The far end is swallowed by the dark, which backs off as you walk.
	var ahead := (maxi(col, 0) - 1) * 76
	_tex(_track, "route_dark", Vector2(ahead, 0))
	if ahead < 0:
		_track.draw_rect(Rect2(ROUTE.x + ahead, 0, -ahead, ROUTE.y), Color(0, 0, 0, 0.7))
	for r in Data.MAP_ROWS:
		if (r + 1) % Data.CAGE_EVERY == 0:
			_text(_track, Vector2(90 + r * 76, 163), "Cash out", "G3" if r >= col else "I5", false, 1)
	if run.node < 0:
		_lucky(_track, Vector2(40, 94))
	elif run.node == boss:
		_lucky(_track, Vector2(560, 74))
	else:
		var p := _node_pos(run.node) - Vector2(0, 8)
		_lucky(_track, p + Vector2(-17, -21))
		_text(_track, p + Vector2(0, 22), "You", "G4", false, 1)


const ORDINAL := ["First", "Second", "Third", "Fourth", "Fifth"]


func _draw_map_bars() -> void:
	var run := game.run
	_rect(map_view, 0, 0, 480, 38, "I0")
	_rail(38)
	var title := "The %s Ledge: " % ORDINAL[run.depth] if run.depth < 5 else "Ledge %d: " % (run.depth + 1)
	_text(map_view, Vector2(12, 8), title + Data.FLOORS[run.depth % 5].name, "G4", true)
	_hearts(map_view, Vector2(308, 12))
	_piece(map_view, Data.CHIP, Vector2(386, 12))
	_text(map_view, Vector2(402, 9), str(run.chips), "G4")
	_piece(map_view, Data.SOUL, Vector2(432, 12))
	_text(map_view, Vector2(448, 9), str(Save.meta.soul), "T2")
	_rect(map_view, 0, 218, 480, 52, "I0")
	_rail(218)
	var i := picked if picked >= 0 else run.node
	if i < 0:
		return
	var type: String = run.map[i].type
	var lines: Array = Data.ROOMS[type].info
	if picked < 0:
		lines = ["You are here."] if game.in_room else ["The chair is empty.", "There is always a ledge above."]
	var w := _text(map_view, Vector2(12, 234), type, Data.ROOMS[type].ink, true)
	for l in lines.size():
		_text(map_view, Vector2(maxi(96, w + 20), 228 + l * 16), lines[l], "B3" if l else "B4")


func _rail(y: int) -> void:
	_rect(map_view, 0, y, 480, 4, "G2")
	_rect(map_view, 0, y, 480, 1, "G4")
	_rect(map_view, 0, y + 3, 480, 1, "G0")


func _unhandled_input(event: InputEvent) -> void:
	# Escape and Tab only back out of screens that have a room behind them.
	if not game.in_room or not get_tree().paused or game.run.hp <= 0:  # nothing backs out of dying
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("map"):
		if _on_timeout.is_valid():
			_on_timeout.call()
		else:
			close()
		get_viewport().set_input_as_handled()


# --- HUD ---

## Spoken lines sit low like subtitles, clear of whoever is talking.
func say(text: String, color := Data.pal(HOUSE)) -> void:
	for old in _speech.get_children():
		old.free()
	_float(text, color, _speech, 3.5)


func toast(text: String, color := Data.pal("B4")) -> void:
	_float(text, color, _toasts, 2.6)


func _float(text: String, color: Color, box: Container, secs: float) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 260
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Data.INK)
	l.add_theme_constant_override("outline_size", 3)
	box.add_child(l)
	if box.get_child_count() > 3:
		box.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func clear_toasts() -> void:
	for n in _toasts.get_children() + _speech.get_children():
		n.queue_free()


func popup(text: String, world: Vector2, color := "B4") -> void:
	_popups.append({"text": text, "pos": world, "color": color, "life": 0.5})


func _draw_hud() -> void:
	if game.run == null:
		return
	_draw_purse()
	_draw_vitals()
	_draw_minimap(Vector2(393, 217))
	if is_instance_valid(game.boss):
		_draw_boss()
	if not game.choice.is_empty():
		_draw_choice()
	elif not game.mid_offer.is_empty():
		_text(hud, Vector2(240, 180), "Wager available: press F", "G4" if fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.4 else "B4", false, 1)
	var t := game.nearest_thing()
	if not t.is_empty():
		_text(hud, Vector2(240, 196), "[E] %s" % _thing_text(t), "B4", false, 1)
	var to_screen := game.get_viewport().get_canvas_transform()
	for q in _popups:
		_text(hud, to_screen * q.pos - Vector2(0, 8), q.text, q.color, false, 1)


func _thing_text(t: Dictionary) -> String:
	if t.text != "Leave" or game.run.pot <= 0:
		return t.text
	if game.run.riding:
		return "Leave with %d. The %d is not won yet" % [game.run.pot_value(), game.run.pot]
	return "Bank %d and leave" % game.run.pot


## Top right: Chips you spend now, Soul Chips you keep, and the pot you are betting.
func _draw_purse() -> void:
	var run := game.run
	_piece(hud, Data.CHIP, Vector2(463, 4))
	var x := 459 - _text(hud, Vector2(459, 1), str(run.chips), "G4", false, 2)
	x = mini(x - 4, 435)  # a long purse pushes the Soul Chips along
	_piece(hud, Data.SOUL, Vector2(x - 13, 4))
	_text(hud, Vector2(x - 17, 1), str(Save.meta.soul), "T2", false, 2)
	if run.pot > 0:
		var stacks := game.chip_heights([3, 5])
		for i in 2:
			hud.draw_texture_rect_region(Data.house("chips"), Rect2(451 + i * 11, 2, 12, 36), Rect2((stacks[i] - 1) * 12, i * 36, 12, 36))
		x = 438 - _text(hud, Vector2(446, 15), str(run.pot), "G4", true, 2)
	else:
		x = 476
	if run.twist != "":
		_text(hud, Vector2(x, 18), "Twist: %s" % Data.TWISTS[run.twist].name, "R4", false, 2)
	elif run.cursed:
		_text(hud, Vector2(x, 18), "Cursed", "R4", false, 2)
	elif game.room_type == "Boss" and run.pot > 0:
		_text(hud, Vector2(x, 18), "House money", "B4", false, 2)
	var y := 38
	for w: Dictionary in run.active:
		var note := "%.1fs left" % maxf(w.left, 0.0) if w.has("secs") else "%d more hits allowed" % (w.limit - w.hits)
		_text(hud, Vector2(476, y), "%s: %s" % [w.title, note], "G4", false, 2)
		_text(hud, Vector2(476, y + 11), "%d Chips for %d" % [w.stake, w.payout], "B3", false, 2)
		y += 25
	_toasts.position.y = y + 10


const CHAMBER_AT := [Vector2(23, 10), Vector2(34, 17), Vector2(34, 29), Vector2(23, 36), Vector2(12, 29), Vector2(12, 17)]
const CAP := {"green": 0, "red": 1, "black": 2, "hot": 3, "skull": 3}


## Bottom left: everything that keeps you alive. The top chamber fires next.
func _draw_vitals() -> void:
	var run := game.run
	var p := game.player
	if p.hero:
		_draw_seat()
	else:
		_tex(hud, "cylinder", Vector2(4, 219))
	for i in (0 if p.hero else run.cylinder.size()):
		hud.draw_texture_rect_region(Data.house("caps"), Rect2(Vector2(4, 219) + CHAMBER_AT[i] - Vector2(5, 5), Vector2(11, 11)), Rect2(CAP[run.cylinder[i]] * 11, 0, 11, 11))
	_hearts(hud, Vector2(55, 236))
	if p.hero:
		var s := p.hero.status()
		_text(hud, Vector2(58, 250), s[0], s[1])
		_draw_extras(58 + 78)
		return
	for i in 2:  # the Derringer's two shots
		_piece(hud, Data.ROUND if i < p.alt_mag and p.alt_reload <= 0.0 else Data.ROUND_OFF, Vector2(56 + i * 4, 253))
	var ammo := "%d/%d" % [run.cylinder.size(), run.reserve]
	var color := "B4"
	if p.reload_left > 0.0:
		ammo = "Reload"
		color = "G4"
	elif run.cylinder.is_empty():
		color = "R4"
	_text(hud, Vector2(69, 250), ammo, color)
	_draw_extras(101)


## Where Luciano has his chambers, the others see what they get next.
func _draw_seat() -> void:
	var p := game.player
	hud.draw_style_box(_box.G2, Rect2(4, 219, 46, 46))
	var up := p.hero.upcoming()
	var cells: Array = up[0]
	for i in cells.size():
		var at := Vector2(15 if cells.size() == 1 else 6 + i * 18, 221 if up[2] else 226)
		hud.draw_texture_rect_region(NEXT, Rect2(at, Vector2(24, 32)), Rect2(cells[i] * 24, 0, 24, 32))
	if p.hero.who == "roxanne":
		_text(hud, Vector2(28, 230), str(p.hero.next_card), "R3", true, 1)
	for i: int in up[2]:
		_rect(hud, 27 - up[2] * 3 + i * 6, 255, 5, 4, "ink")
		_rect(hud, 28 - up[2] * 3 + i * 6, 256, 3, 2, "G4" if i < up[1] else "I4")
	_text(hud, Vector2(58, 221), "E ready" if p.active_cd <= 0.0 else "E in %d" % ceili(p.active_cd), "G4" if p.active_cd <= 0.0 else "I6")


## Markers and the drink.
func _draw_extras(left: int) -> void:
	var run := game.run
	for i in run.armor:
		_piece(hud, Data.MARKER, Vector2(left + i * 13, 251))
	if run.drink > 0:
		var x := left + 18 + 13 * maxi(run.armor - 1, 0)
		_piece(hud, Data.BOTTLE, Vector2(x, 251))
		for i in Data.DRINK_ROOMS:
			_piece(hud, Data.PIP if i < run.drink else Data.PIP_OFF, Vector2(x + 11 + i * 7, 256))
		_text(hud, Vector2(x + 34, 250), Data.DRINKS[run.drink_id].name, "B3")


## Rooms fill in as you find them. A hidden room stays off the map until you stand in it.
func _draw_minimap(at: Vector2) -> void:
	hud.draw_style_box(_box.G2, Rect2(at, Vector2(84, 50)))
	var area := Rect2(game.rooms.values()[0].cells)
	for r: Dictionary in game.rooms.values():
		area = area.merge(Rect2(r.cells))
	var k := minf(0.95, minf(76.0 / area.size.x, 42.0 / area.size.y))
	var origin := at + (Vector2(84, 50) - area.size * k) / 2.0 - area.position * k
	var spot := func(r: Rect2i) -> Rect2:
		var a := (origin + r.position * k).floor()
		return Rect2(a, (origin + r.end * k).floor() - a)
	for h: Rect2i in game.plan.halls:
		var ends := game.rooms.values().filter(func(r): return h.grow(1).intersects(r.cells))
		if ends.any(func(r): return r.seen) and ends.all(func(r): return r.seen or r.kind != "event"):
			hud.draw_rect(spot.call(h), Data.pal("I3"))
	for id: String in game.rooms:
		var r: Dictionary = game.rooms[id]
		var b: Rect2 = spot.call(r.cells)
		if id == game.here:
			hud.draw_rect(b, Data.pal("G4"))
			hud.draw_rect(b.grow(-1), Data.pal("G3"))
		elif r.seen:
			hud.draw_rect(b, Data.pal("I4"))
		elif r.kind != "event" and r.next.any(func(o): return game.rooms[o].seen):
			for x in range(int(b.position.x), int(b.end.x) + 1, 3):
				_rect(hud, x, b.position.y, 1, 1, "I5")
				_rect(hud, x, b.end.y, 1, 1, "I5")
			for y in range(int(b.position.y), int(b.end.y) + 1, 3):
				_rect(hud, b.position.x, y, 1, 1, "I5")
				_rect(hud, b.end.x, y, 1, 1, "I5")
			_text(hud, Vector2(b.get_center().x + 1, b.get_center().y - 9).floor(), "?", "I6", false, 1)
	var me := (origin + game.player.position / Game.T * k).floor()
	_rect(hud, me.x - 1, me.y - 1, 3, 3, "R3")


func _draw_boss() -> void:
	var w := int(200.0 * clampf(game.boss.hp / float(game.boss.max_hp), 0.0, 1.0))
	_rect(hud, 139, 24, 202, 9, "ink")
	_rect(hud, 140, 25, 200, 7, "R0")
	_rect(hud, 140, 25, w, 7, "R3")
	_rect(hud, 140, 25, w, 1, "F1")
	_rect(hud, 240, 24, 1, 9, "G4")
	_text(hud, Vector2(240, 0), game.boss.def.name, "G4", true, 1)


func _draw_choice() -> void:
	var run := game.run
	for side: Array in [
			[8, "G4", "Take it", "+%d Chips" % run.pot, "They are yours.", "Pot back to zero.", ""],
			[350, "R4", "Let it ride", "Pot becomes %d" % (run.pot * run.ride_mult()), "Next: %s." % Data.TWISTS[run.next_twist].name, Data.TWISTS[run.next_twist].text, "Fall and lose it."]]:
		var x: int = side[0] + 9
		_text(hud, Vector2(x, 116), side[2], side[1], true)
		_text(hud, Vector2(x, 136), side[3])
		_text(hud, Vector2(x, 154), side[4], "B3")
		_text(hud, Vector2(x, 168), side[5], "B3")
		_text(hud, Vector2(x, 182), side[6], "B3")
	if game.nearest_thing().is_empty():
		_text(hud, Vector2(240, 196), "Step into a circle", "B4", false, 1)

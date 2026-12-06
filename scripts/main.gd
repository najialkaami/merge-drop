extends Node
## Menus and screen switching.

const GameScript = preload("res://scripts/game.gd")
const BgScript = preload("res://scripts/bg.gd")
const IconScript = preload("res://scripts/icon.gd")
const StarsScript = preload("res://scripts/stars.gd")

var ui_theme: Theme
var bg = null
var layer: CanvasLayer
var screen: Control = null
var game = null
var page := "menu"
var pick_mode := "endless"
var last_cfg: Dictionary = {}


func _ready() -> void:
	randomize()
	ui_theme = make_theme()
	bg = BgScript.new()
	add_child(bg)
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	show_menu()
	if "--smoke" in OS.get_cmdline_user_args():
		run_smoke()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func go_back() -> void:
	if game != null:
		if game.state != "play":
			on_game_action("menu")
		elif get_tree().paused:
			game.resume()
		else:
			game.toggle_pause()
		return
	match page:
		"menu":
			get_tree().quit()
		"levels":
			show_worlds()
		"variant":
			show_theme_pick("endless")
		_:
			show_menu()


# ---------------------------------------------------------------- UI helpers

func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 30
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.22, 0.92)
	sb.border_color = Color("c9b8ff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(14)
	sb.shadow_color = Color(0.6, 0.4, 1.0, 0.25)
	sb.shadow_size = 8
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.22, 0.14, 0.38, 0.95)
	sbh.border_color = Color("ffd23a")
	var sbp := sbh.duplicate() as StyleBoxFlat
	sbp.bg_color = Color(0.32, 0.2, 0.52, 1.0)
	var sbd := sb.duplicate() as StyleBoxFlat
	sbd.bg_color = Color(0.08, 0.08, 0.1, 0.8)
	sbd.border_color = Color(0.3, 0.3, 0.36)
	sbd.shadow_size = 0
	th.set_stylebox("normal", "Button", sb)
	th.set_stylebox("hover", "Button", sbh)
	th.set_stylebox("pressed", "Button", sbp)
	th.set_stylebox("disabled", "Button", sbd)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color("ffd23a"))
	th.set_color("font_pressed_color", "Button", Color("ffd23a"))
	th.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.5))
	th.set_color("font_color", "Label", Color.WHITE)
	return th


func clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


func new_screen(title: String) -> VBoxContainer:
	clear_screen()
	screen = Control.new()
	screen.theme = ui_theme
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 22)
	scroll.add_child(box)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	box.add_child(spacer)
	if title != "":
		add_label(box, title, 56, Color("ffd23a"))
	return box


func add_label(box: Control, text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	box.add_child(l)
	return l


func make_button(text: String, cb: Callable, enabled: bool = true, w: float = 500.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 100)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	b.pressed.connect(cb)
	return b


func add_button(box: Control, text: String, cb: Callable, enabled: bool = true) -> Button:
	var b := make_button(text, cb, enabled)
	box.add_child(b)
	return b


func make_icon(th: Dictionary, tier: int, sz: float):
	var ic = IconScript.new()
	ic.theme_d = th
	ic.tier = tier
	ic.custom_minimum_size = Vector2(sz, sz)
	return ic


func add_theme_row(box: Control, th: Dictionary, text: String, cb: Callable, enabled: bool) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var ic = make_icon(th, 7 if enabled else 0, 100.0)
	ic.dim = not enabled
	row.add_child(ic)
	row.add_child(make_button(text, cb, enabled, 460.0))
	box.add_child(row)


# ---------------------------------------------------------------- screens

func show_menu() -> void:
	page = "menu"
	bg.visible = true
	var box := new_screen("")
	add_label(box, "MERGE DROP", 84, Color("ffd23a"))
	add_label(box, "%d coins      Daily streak: %d" % [Save.coins(), Save.daily_streak()], 26, Color("c9b8ff"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Themes.list.size():
		row.add_child(make_icon(Themes.list[i], 7 - (i % 3), 110.0))
	box.add_child(row)
	add_button(box, "PLAY LEVELS", show_worlds)
	add_button(box, "ENDLESS", func(): show_theme_pick("endless"))
	var dtxt := "DAILY CHALLENGE" + ("  (done)" if Save.daily_done_today() else "  NEW!")
	add_button(box, dtxt, start_daily)
	add_button(box, "MISSIONS", show_missions)
	add_button(box, "ALBUM", show_album)
	add_button(box, "RELAX", func(): show_theme_pick("zen"))
	add_label(box, "by Roma", 22, Color(0.6, 0.6, 0.72))


func start_daily() -> void:
	var lv := Levels.daily_level(Save.today())
	start_game({"mode": "daily", "theme": int(lv["world"]), "level": lv})


func show_missions() -> void:
	page = "missions"
	var box := new_screen("TODAY'S MISSIONS")
	add_label(box, "%d coins" % Save.coins(), 28, Color("ffd23a"))
	for m in Save.todays_missions():
		var done: bool = m["done"]
		var txt := "%s\n%d / %d      reward %d coins" % [m["text"], int(m["prog"]), int(m["target"]), int(m["reward"])]
		if done:
			txt = "DONE  -  " + String(m["text"]) + "\n+%d coins collected" % int(m["reward"])
		var panel := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.25, 0.12, 0.9) if done else Color(0.12, 0.08, 0.22, 0.92)
		sb.border_color = Color("7cf77c") if done else Color("c9b8ff")
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(20)
		sb.set_content_margin_all(18)
		panel.add_theme_stylebox_override("panel", sb)
		panel.custom_minimum_size = Vector2(600, 0)
		panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var l := Label.new()
		l.text = txt
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 26)
		panel.add_child(l)
		box.add_child(panel)
	add_label(box, "New missions every day.\nComplete an album for +250 coins.", 22, Color(0.7, 0.7, 0.8))
	add_button(box, "BACK", show_menu)


func show_album() -> void:
	page = "album"
	var box := new_screen("ALBUM")
	for th in Themes.list:
		var id := String(th["id"])
		add_label(box, "%s   %d/%d" % [th["name"], Save.seen_count(id), Themes.MAX_TIER + 1], 30, Color("ffd23a"))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for t in Themes.MAX_TIER + 1:
			var ic = make_icon(th, t, 104.0)
			if not Save.is_seen(id, t):
				ic.secret_hidden = true
			grid.add_child(ic)
		box.add_child(grid)
	add_button(box, "BACK", show_menu)


func show_worlds() -> void:
	page = "worlds"
	var box := new_screen("WORLDS")
	for w in Themes.list.size():
		var th: Dictionary = Themes.list[w]
		var ok := Save.world_unlocked(w)
		var txt := "%d. %s   %d/30" % [w + 1, th["name"], Save.world_stars(w)]
		if not ok:
			txt = "%d. %s  (locked)" % [w + 1, th["name"]]
		add_theme_row(box, th, txt, func(): show_levels(w), ok)
	add_button(box, "BACK", show_menu)


func show_levels(w: int) -> void:
	page = "levels"
	var th: Dictionary = Themes.list[w]
	var box := new_screen("World %d: %s" % [w + 1, th["name"]])
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for i in Levels.PER_WORLD:
		var cell := VBoxContainer.new()
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(112, 112)
		b.disabled = not Save.level_unlocked(w, i)
		b.pressed.connect(func(): start_level(w, i))
		cell.add_child(b)
		var st = StarsScript.new()
		st.count = Save.get_stars(w, i)
		st.custom_minimum_size = Vector2(112, 36)
		cell.add_child(st)
		grid.add_child(cell)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in 8:
		row.add_child(make_icon(th, t, 76.0))
	box.add_child(row)
	add_button(box, "BACK", show_worlds)


func show_theme_pick(m: String) -> void:
	page = "pick"
	pick_mode = m
	var box := new_screen("ENDLESS" if m == "endless" else "RELAX")
	if m == "zen":
		add_label(box, "Just watch it merge...", 28, Color("c9b8ff"))
	else:
		add_label(box, "Choose a theme", 28, Color("c9b8ff"))
	for i in Themes.list.size():
		var th: Dictionary = Themes.list[i]
		if m == "endless":
			add_theme_row(box, th, String(th["name"]), func(): show_variant_pick(i), true)
		else:
			add_theme_row(box, th, String(th["name"]), func(): start_game({"mode": "zen", "theme": i}), true)
	add_button(box, "BACK", show_menu)


const VARIANTS := [
	["classic", "CLASSIC", "The original - don't overflow"],
	["rising", "RISING FLOOR", "The floor rises, big merges push it down"],
	["wheel", "WHEEL", "A spinning bar flips on every drop"],
	["balance", "BALANCE", "No walls - keep the platform level"],
	["planet", "PLANET", "Gravity pulls to the core, drop from any side"],
]


func show_variant_pick(theme_i: int) -> void:
	page = "variant"
	var th: Dictionary = Themes.list[theme_i]
	var box := new_screen(String(th["name"]))
	for v in VARIANTS:
		var key := String(v[0])
		var best := Save.get_best(String(th["id"]) + ":" + key)
		add_button(box, "%s\nBest %d" % [v[1], best], func(): start_game({"mode": "endless", "theme": theme_i, "variant": key}))
		add_label(box, String(v[2]), 22, Color(0.7, 0.7, 0.85))
	add_button(box, "BACK", func(): show_theme_pick("endless"))


# ---------------------------------------------------------------- game

func start_level(w: int, i: int) -> void:
	start_game({"mode": "level", "theme": w, "level": Levels.get_level(w, i)})


func start_game(cfg: Dictionary) -> void:
	get_tree().paused = false
	clear_screen()
	if game != null:
		game.queue_free()
		game = null
	last_cfg = cfg
	bg.visible = false
	game = GameScript.new()
	game.main = self
	game.cfg = cfg
	add_child(game)


func on_game_action(action: String) -> void:
	get_tree().paused = false
	match action:
		"retry":
			start_game(last_cfg)
		"next":
			var lv: Dictionary = last_cfg["level"]
			var w := int(lv["world"])
			var i := int(lv["index"]) + 1
			if i >= Levels.PER_WORLD:
				w += 1
				i = 0
			start_level(w, i)
		_:
			if game != null:
				game.queue_free()
				game = null
			bg.visible = true
			var m := String(last_cfg.get("mode", "level"))
			if m == "level":
				show_levels(int(last_cfg["level"]["world"]))
			elif m == "endless":
				show_variant_pick(int(last_cfg["theme"]))
			elif m == "zen":
				show_theme_pick(m)
			else:
				show_menu()


# ---------------------------------------------------------------- automated test (CI only)

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func drop_many(n: int, kinds: Array = []) -> void:
	for i in n:
		if game == null or game.state != "play":
			return
		if i < kinds.size():
			game.cur = {"tier": 0, "kind": kinds[i]}
		game.aim_x = randf_range(0.0, 720.0)
		game.cooldown = 0.0
		game.try_drop()
		await wait(0.15)


func run_smoke() -> void:
	print("SMOKE start textures=", Themes.textures.keys())
	for scr in ["worlds", "missions", "album", "endless"]:
		match scr:
			"worlds":
				show_worlds()
			"missions":
				show_missions()
			"album":
				show_album()
			"endless":
				show_variant_pick(0)
		await wait(0.3)
	var variants: Array = ["classic", "rising", "wheel", "balance", "planet"]
	for th in Themes.list.size():
		var v: String = variants[th]
		print("SMOKE endless theme ", th, " variant ", v)
		start_game({"mode": "endless", "theme": th, "variant": v})
		await wait(0.3)
		await drop_many(60, ["bomb", "rainbow", "stone", "normal", "rainbow"])
		for p in ["shake", "swap", "bomb", "undo"]:
			game.use_power(p)
			await wait(0.2)
		await drop_many(20)
		await wait(2.0)
		print("SMOKE score ", game.score, " highest ", game.highest, " fever ", game.fever_meter, " lost ", game.lost)
	print("SMOKE forced fever + secret")
	start_game({"mode": "endless", "theme": 0, "variant": "classic"})
	await wait(0.3)
	game.add_fever(20.0)
	game.spawn_item(7, "normal", Vector2(300, 700), Vector2.ZERO, 1.0)
	game.spawn_item(7, "normal", Vector2(420, 700), Vector2.ZERO, 1.0)
	await wait(3.0)
	game.spawn_item(8, "normal", Vector2(280, 600), Vector2.ZERO, 1.0)
	game.spawn_item(8, "normal", Vector2(440, 600), Vector2.ZERO, 1.0)
	await wait(3.0)
	print("SMOKE highest after secret ", game.highest)
	print("SMOKE rescue test")
	for i in 30:
		game.spawn_item(5, "normal", Vector2(200 + (i % 4) * 100, 200 - i * 60), Vector2.ZERO, 1.0)
	await wait(12.0)
	print("SMOKE state after overflow ", game.state)
	for w in Levels.WORLDS:
		for i in Levels.PER_WORLD:
			start_level(w, i)
			await wait(0.2)
			await drop_many(4)
	start_daily()
	await wait(0.3)
	await drop_many(10)
	game.win()
	await wait(1.5)
	start_level(0, 0)
	await wait(0.3)
	game.toggle_pause()
	await wait(0.3)
	game.resume()
	game.win()
	await wait(1.5)
	on_game_action("next")
	await wait(0.3)
	game.lose("test")
	await wait(1.2)
	on_game_action("retry")
	await wait(0.3)
	on_game_action("menu")
	for th in Themes.list.size():
		start_game({"mode": "zen", "theme": th})
		await wait(4.0)
	on_game_action("menu")
	show_missions()
	await wait(0.3)
	show_album()
	await wait(0.3)
	show_menu()
	await wait(0.3)
	print("SMOKE coins ", Save.coins(), " missions ", Save.todays_missions())
	print("SMOKE OK")
	get_tree().quit()

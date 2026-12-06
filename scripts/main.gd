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
	var ic = make_icon(th, Themes.MAX_TIER if enabled else 0, 100.0)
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
	add_label(box, "Drop  -  Merge  -  Shine", 30, Color("c9b8ff"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in Themes.list.size():
		row.add_child(make_icon(Themes.list[i], Themes.MAX_TIER - (i % 3), 110.0))
	box.add_child(row)
	add_button(box, "PLAY LEVELS", show_worlds)
	add_button(box, "ENDLESS", func(): show_theme_pick("endless"))
	add_button(box, "RELAX", func(): show_theme_pick("zen"))
	add_label(box, "by Roma", 22, Color(0.6, 0.6, 0.72))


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
	for i in Themes.list.size():
		var th: Dictionary = Themes.list[i]
		var txt := String(th["name"])
		if m == "endless":
			txt += "   Best: %d" % Save.get_best(String(th["id"]))
		add_theme_row(box, th, txt, func(): start_game({"mode": m, "theme": i}), true)
	add_button(box, "BACK", show_menu)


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
			else:
				show_theme_pick(m)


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
	show_worlds()
	await wait(0.3)
	show_levels(0)
	await wait(0.3)
	show_theme_pick("endless")
	await wait(0.3)
	for th in Themes.list.size():
		print("SMOKE endless theme ", th)
		start_game({"mode": "endless", "theme": th})
		await wait(0.3)
		await drop_many(70, ["bomb", "rainbow", "stone", "normal", "rainbow"])
		await wait(2.0)
		print("SMOKE score ", game.score, " highest ", game.highest)
	for w in Levels.WORLDS:
		for i in Levels.PER_WORLD:
			start_level(w, i)
			await wait(0.2)
			await drop_many(6)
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
	start_game({"mode": "endless", "theme": 2})
	await wait(0.2)
	game.game_over()
	await wait(1.2)
	on_game_action("menu")
	for th in Themes.list.size():
		print("SMOKE zen theme ", th)
		start_game({"mode": "zen", "theme": th})
		await wait(6.0)
	on_game_action("menu")
	await wait(0.3)
	show_menu()
	await wait(0.3)
	print("SMOKE OK")
	get_tree().quit()

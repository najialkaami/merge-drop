extends Node2D
## The playing field: container, dropping, merging, goals, HUD.

const ItemScript = preload("res://scripts/item.gd")
const FxScript = preload("res://scripts/fx.gd")
const BgScript = preload("res://scripts/bg.gd")
const IconScript = preload("res://scripts/icon.gd")
const StarsScript = preload("res://scripts/stars.gd")

var main = null
var cfg: Dictionary = {}
var theme_d: Dictionary = {}
var mode := "level"        # level, endless, zen
var level: Dictionary = {}

var vw := 720.0
var vh := 1280.0
var cx := 360.0
var top_y := 330.0
var bottom_y := 1160.0
var wall_w := 600.0
var open_l := 0.0
var open_r := 720.0
var danger_y := 370.0
var outline := PackedVector2Array()
var k := 1.0

var items_node: Node2D
var fx = null
var walls: StaticBody2D
var rotor: AnimatableBody2D = null
var pegs: Array = []

var state := "play"        # play, won, lost, over
var score := 0
var combo := 0
var combo_timer := 0.0
var cur: Dictionary = {}
var nxt: Dictionary = {}
var aim_x := 360.0
var cooldown := 0.0
var drops_used := 0
var drops_left := 0
var time_left := 0.0
var danger_t := 0.0
var out_t := 0.0
var check_t := 0.0
var highest := 3
var tier_made: Dictionary = {}
var shake := 0.0
var zen_t := 0.0
var t_anim := 0.0

var hud: CanvasLayer
var score_lbl: Label
var goal_lbl: Label
var info_lbl: Label
var intro_lbl: Label
var next_icon = null
var evo_icons: Array = []
var overlay: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mode = String(cfg.get("mode", "level"))
	theme_d = Themes.list[int(cfg.get("theme", 0))]
	var base := {"goal": "none", "specials": {}, "drops": 0, "time": 0.0, "pegs": false, "rotor": false}
	if mode == "level":
		level = cfg["level"]
	elif mode == "endless":
		level = base.duplicate()
		level["shape"] = "jar"
	else:
		level = base.duplicate()
		level["shape"] = "flask_narrow"
	var vs := get_viewport_rect().size
	vw = vs.x
	vh = vs.y
	cx = vw * 0.5
	top_y = 330.0
	bottom_y = vh - 120.0
	wall_w = minf(vw * 0.86, (bottom_y - top_y) * 0.8)
	k = wall_w / 600.0
	var bg = BgScript.new()
	bg.top = theme_d["bg_top"]
	bg.bottom = theme_d["bg_bottom"]
	bg.tint = theme_d["glass"]
	add_child(bg)
	build_container()
	items_node = Node2D.new()
	add_child(items_node)
	fx = FxScript.new()
	add_child(fx)
	drops_left = int(level.get("drops", 0))
	time_left = float(level.get("time", 0.0))
	aim_x = cx
	cur = roll_next()
	nxt = roll_next()
	build_hud()
	update_hud()


# ---------------------------------------------------------------- container

func build_container() -> void:
	var shape := String(level.get("shape", "jar"))
	var L := cx - wall_w * 0.5
	var R := cx + wall_w * 0.5
	var h := bottom_y - top_y
	var pts := PackedVector2Array()
	match shape:
		"box":
			pts = PackedVector2Array([Vector2(L, top_y), Vector2(L, bottom_y), Vector2(R, bottom_y), Vector2(R, top_y)])
		"bowl":
			var rr := wall_w * 0.5
			var c := Vector2(cx, bottom_y - rr)
			pts.append(Vector2(L, top_y))
			for i in 25:
				var a := lerpf(PI, 0.0, float(i) / 24.0)
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			pts.append(Vector2(R, top_y))
		"funnel":
			pts = PackedVector2Array([Vector2(L, top_y), Vector2(L, top_y + h * 0.35), Vector2(cx - wall_w * 0.27, bottom_y),
				Vector2(cx + wall_w * 0.27, bottom_y), Vector2(R, top_y + h * 0.35), Vector2(R, top_y)])
		"hourglass":
			pts = PackedVector2Array([Vector2(L, top_y), Vector2(L, top_y + h * 0.28), Vector2(cx - wall_w * 0.3, top_y + h * 0.5),
				Vector2(L, top_y + h * 0.72), Vector2(L, bottom_y), Vector2(R, bottom_y), Vector2(R, top_y + h * 0.72),
				Vector2(cx + wall_w * 0.3, top_y + h * 0.5), Vector2(R, top_y + h * 0.28), Vector2(R, top_y)])
		"flask", "flask_narrow":
			var neck_h := 110.0
			var nw := wall_w * 0.5 if shape == "flask" else 48.0 * k
			var rr: float = minf(wall_w * 0.5, (h - neck_h) * 0.5)
			var c := Vector2(cx, bottom_y - rr)
			var hx := nw * 0.5
			var dy := -sqrt(rr * rr - hx * hx)
			var s := atan2(dy, -hx)
			var e := atan2(dy, hx) - TAU
			pts.append(Vector2(cx - hx, top_y))
			for i in 41:
				var a := lerpf(s, e, float(i) / 40.0)
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			pts.append(Vector2(cx + hx, top_y))
		_:
			var cr := wall_w * 0.18
			pts.append(Vector2(L, top_y))
			for i in 9:
				var a := lerpf(PI, PI * 0.5, float(i) / 8.0)
				pts.append(Vector2(L + cr, bottom_y - cr) + Vector2(cos(a), sin(a)) * cr)
			for i in 9:
				var a := lerpf(PI * 0.5, 0.0, float(i) / 8.0)
				pts.append(Vector2(R - cr, bottom_y - cr) + Vector2(cos(a), sin(a)) * cr)
			pts.append(Vector2(R, top_y))
	outline = pts
	open_l = pts[0].x
	open_r = pts[pts.size() - 1].x
	danger_y = top_y + 36.0

	walls = StaticBody2D.new()
	var wm := PhysicsMaterial.new()
	wm.friction = 0.4
	wm.bounce = 0.05
	walls.physics_material_override = wm
	add_child(walls)
	var cpts := PackedVector2Array()
	cpts.append(Vector2(open_l, top_y - 700.0))
	cpts.append_array(pts)
	cpts.append(Vector2(open_r, top_y - 700.0))
	var center := Vector2(cx, (top_y + bottom_y) * 0.5)
	var T := 60.0
	for i in cpts.size() - 1:
		var p := cpts[i]
		var q := cpts[i + 1]
		if p.distance_to(q) < 0.5:
			continue
		var d := (q - p).normalized()
		var n := d.orthogonal()
		if n.dot(center - (p + q) * 0.5) > 0.0:
			n = -n
		var ext := d * 4.0
		var cp := CollisionPolygon2D.new()
		cp.polygon = PackedVector2Array([p - ext, q + ext, q + ext + n * T, p - ext + n * T])
		walls.add_child(cp)

	if bool(level.get("pegs", false)):
		var ppos: Array = [Vector2(cx - wall_w * 0.2, top_y + h * 0.32), Vector2(cx + wall_w * 0.2, top_y + h * 0.32), Vector2(cx, top_y + h * 0.47)]
		for pp in ppos:
			var cs := CollisionShape2D.new()
			var sh := CircleShape2D.new()
			sh.radius = 10.0 * k
			cs.shape = sh
			cs.position = pp
			walls.add_child(cs)
			pegs.append(pp)

	if bool(level.get("rotor", false)):
		rotor = AnimatableBody2D.new()
		rotor.position = Vector2(cx, top_y + h * 0.36)
		var rs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(wall_w * 0.34, 16.0)
		rs.shape = rect
		rotor.add_child(rs)
		add_child(rotor)


func inner_half_width(y: float) -> float:
	var best := -INF
	for i in outline.size() - 1:
		var p := outline[i]
		var q := outline[i + 1]
		if (y - p.y) * (y - q.y) <= 0.0 and absf(q.y - p.y) > 0.001:
			var x := lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
			if x < cx:
				best = maxf(best, x)
	if best == -INF:
		return wall_w * 0.5
	return cx - best


func keep_inside(p: Vector2, r: float) -> Vector2:
	var q := p
	q.y = minf(q.y, bottom_y - r - 2.0)
	var hw := inner_half_width(q.y)
	if hw > r + 2.0:
		q.x = clampf(q.x, cx - hw + r + 2.0, cx + hw - r - 2.0)
	else:
		q.x = cx
	return q


# ---------------------------------------------------------------- items

func item_radius(tier: int, kind: String) -> float:
	match kind:
		"stone":
			return float(Themes.radii[2]) * k
		"bomb", "rainbow":
			return float(Themes.radii[1]) * k
	return float(Themes.radii[clampi(tier, 0, Themes.MAX_TIER)]) * k


func tier_name(t: int) -> String:
	return String(Themes.tier_data(theme_d, t)["name"])


func item_color(it) -> Color:
	if it.kind == "stone":
		return Color(0.6, 0.6, 0.65)
	if it.kind != "normal":
		return Color.WHITE
	return Themes.tier_color(theme_d, it.tier)


func roll_next() -> Dictionary:
	var sp: Dictionary = level.get("specials", {})
	if mode == "endless":
		sp = {}
		if score > 2500:
			sp = {"stone": 0.03, "bomb": 0.02, "rainbow": 0.025}
		if score > 8000:
			sp = {"stone": 0.06, "bomb": 0.025, "rainbow": 0.03}
	var roll := randf()
	var acc := 0.0
	for key in ["bomb", "rainbow", "stone"]:
		acc += float(sp.get(key, 0.0))
		if roll < acc:
			return {"tier": 0, "kind": key}
	var weights: Array = [0.42, 0.30, 0.18, 0.10]
	var x := randf()
	var t := 0
	for i in weights.size():
		x -= float(weights[i])
		if x <= 0.0:
			t = i
			break
	return {"tier": t, "kind": "normal"}


func spawn_item(tier: int, kind: String, pos: Vector2, vel: Vector2, grow: float):
	var it = ItemScript.new()
	it.setup(tier, kind, item_radius(tier, kind), theme_d, self)
	it.position = pos
	it.linear_velocity = vel
	it.spawn_scale = grow
	items_node.add_child(it)
	return it


func try_drop() -> void:
	if state != "play" or cooldown > 0.0 or get_tree().paused:
		return
	if mode == "level" and int(level.get("drops", 0)) > 0 and drops_left <= 0:
		return
	var tier := int(cur["tier"])
	var kind := String(cur["kind"])
	var r := item_radius(tier, kind)
	var x := clampf(aim_x, open_l + r + 6.0, open_r - r - 6.0)
	spawn_item(tier, kind, Vector2(x, top_y - 40.0), Vector2(0, 150), 1.0)
	drops_used += 1
	if int(level.get("drops", 0)) > 0:
		drops_left -= 1
	cur = nxt
	nxt = roll_next()
	cooldown = 0.45
	Sfx.drop()
	update_hud()


# ---------------------------------------------------------------- merging

func on_contact(a, b) -> void:
	if not is_instance_valid(a) or a.merging:
		return
	if a.kind == "bomb":
		if a.age > 0.12:
			a.merging = true
			call_deferred("explode", a)
		return
	if b == null or not is_instance_valid(b) or b.get_script() != ItemScript:
		return
	if b.merging or b.kind == "bomb" or b.kind == "stone" or a.kind == "stone":
		return
	if a.kind == "rainbow" and b.kind == "normal":
		a.merging = true
		b.merging = true
		call_deferred("do_merge", b, a, b.tier, true)
	elif b.kind == "rainbow" and a.kind == "normal":
		a.merging = true
		b.merging = true
		call_deferred("do_merge", a, b, a.tier, true)
	elif a.kind == "rainbow" and b.kind == "rainbow":
		a.merging = true
		b.merging = true
		call_deferred("do_merge", a, b, 1, false)
	elif a.kind == "normal" and b.kind == "normal" and a.tier == b.tier:
		a.merging = true
		b.merging = true
		call_deferred("do_merge", a, b, a.tier, false)


func do_merge(a, b, t: int, at_a: bool) -> void:
	if not is_instance_valid(a) or not is_instance_valid(b):
		return
	var pos: Vector2 = a.position if at_a else (a.position + b.position) * 0.5
	var vel: Vector2 = (a.linear_velocity + b.linear_velocity) * 0.25
	a.queue_free()
	b.queue_free()
	var nt := t + 1
	combo = combo + 1 if combo_timer > 0.0 else 1
	combo_timer = 1.2
	var mult := 1.0 + 0.25 * float(combo - 1)
	if nt > Themes.MAX_TIER:
		add_score(int(float(Themes.values[Themes.MAX_TIER]) * 4.0 * mult), pos)
		fx.burst(pos, Color.WHITE, 120.0 * k, 40)
		fx.burst(pos, Themes.tier_color(theme_d, Themes.MAX_TIER), 120.0 * k, 30)
		fx.float_text(pos + Vector2(0, -60), "SUPER MERGE!", Color("ffd23a"), 40)
		Sfx.merge(8)
		shake = 12.0
	else:
		var nr := item_radius(nt, "normal")
		pos = keep_inside(pos, nr)
		spawn_item(nt, "normal", pos, vel + Vector2(0, -80), 0.55)
		add_score(int(float(Themes.values[nt]) * mult), pos)
		fx.burst(pos, Themes.tier_color(theme_d, nt), nr, 10 + nt * 3)
		Sfx.merge(nt)
		if nt >= 6:
			shake = 4.0 + float(nt)
		tier_made[nt] = int(tier_made.get(nt, 0)) + 1
		if nt > highest:
			highest = nt
			fx.float_text(pos + Vector2(0, -nr - 30.0), "NEW: " + tier_name(nt) + "!", Color("ffd23a"), 34)
			update_evo()
		break_stones(pos, nr)
	if combo >= 3:
		fx.float_text(pos + Vector2(0, 40), "COMBO x%d" % combo, Color("7cf7ff"), 30)
	update_hud()
	if mode == "level" and state == "play" and goal_met():
		win()


func break_stones(p: Vector2, r: float) -> void:
	for node in items_node.get_children():
		var it = node
		if it.merging or it.kind != "stone":
			continue
		if it.position.distance_to(p) < r + it.radius + 30.0 * k:
			it.merging = true
			fx.burst(it.position, Color(0.6, 0.6, 0.65), it.radius, 12)
			add_score(50, it.position)
			it.queue_free()


func explode(bm) -> void:
	if not is_instance_valid(bm):
		return
	var p: Vector2 = bm.position
	var rad := 175.0 * k
	bm.queue_free()
	fx.burst(p, Color("ff9a2e"), rad * 0.6, 40)
	fx.ring(p, rad, Color("ffdd55"))
	Sfx.boom()
	shake = 12.0
	for node in items_node.get_children():
		var it = node
		if it == bm or it.merging:
			continue
		var d: float = it.position.distance_to(p)
		if d - it.radius > rad:
			continue
		if it.kind == "stone" or (it.kind == "normal" and it.tier <= 2):
			it.merging = true
			fx.burst(it.position, item_color(it), it.radius, 8)
			add_score(20, it.position)
			it.queue_free()
		else:
			var dir: Vector2 = (it.position - p).normalized() if d > 1.0 else Vector2.UP
			it.apply_central_impulse(dir * 500.0 * it.mass)


func add_score(v: int, p: Vector2) -> void:
	if mode == "zen":
		return
	score += v
	fx.float_text(p, "+%d" % v, Color.WHITE, 24)


# ---------------------------------------------------------------- loop

func _unhandled_input(event: InputEvent) -> void:
	if state != "play" or mode == "zen":
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		aim_x = mm.position.x
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		aim_x = mb.position.x
		if not mb.pressed and mb.position.y > 210.0:
			try_drop()


func _process(delta: float) -> void:
	t_anim += delta
	if cooldown > 0.0:
		cooldown -= delta
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 30.0)
		position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		position = Vector2.ZERO
	if intro_lbl:
		intro_lbl.modulate.a = clampf(3.5 - t_anim, 0.0, 1.0)
	if state == "play":
		if mode == "zen":
			zen_update(delta)
		if float(level.get("time", 0.0)) > 0.0 and time_left > 0.0:
			time_left -= delta
			if time_left <= 0.0:
				time_left = 0.0
				if goal_met():
					win()
				else:
					lose("Time's up!")
		if mode == "level" and int(level.get("drops", 0)) > 0 and drops_left <= 0 and state == "play":
			out_t += delta
			if out_t > 3.5:
				lose("Out of drops!")
	update_info()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if rotor:
		rotor.rotation += 1.1 * delta
	var over := false
	for node in items_node.get_children():
		var it = node
		if it.merging:
			continue
		var p: Vector2 = it.position
		if p.y > vh + 400.0 or p.x < -400.0 or p.x > vw + 400.0:
			it.merging = true
			it.queue_free()
			continue
		if it.age > 1.2 and p.y - it.radius < danger_y and it.linear_velocity.length() < 250.0:
			over = true
	if state != "play":
		return
	if over:
		danger_t += delta
	else:
		danger_t = maxf(0.0, danger_t - delta * 2.0)
	if mode == "zen":
		if danger_t > 1.0:
			zen_clear()
			danger_t = 0.0
	elif danger_t > 2.5:
		if mode == "endless":
			game_over()
		else:
			lose("Overflow!")
	check_t += delta
	if check_t > 0.4:
		check_t = 0.0
		for node in items_node.get_children():
			var it = node
			if it.merging:
				continue
			for b in it.get_colliding_bodies():
				on_contact(it, b)
				if it.merging:
					break


func zen_update(delta: float) -> void:
	zen_t += delta
	if zen_t >= 0.2:
		zen_t = 0.0
		spawn_item(0, "normal", Vector2(cx + randf_range(-2.0, 2.0), top_y - 30.0), Vector2(0, 200), 1.0)


func zen_clear() -> void:
	for node in items_node.get_children():
		var it = node
		if not it.merging and it.position.y - it.radius < danger_y + 200.0:
			it.merging = true
			fx.burst(it.position, item_color(it), it.radius, 6)
			it.queue_free()


# ---------------------------------------------------------------- goals

func goal_met() -> bool:
	match String(level.get("goal", "none")):
		"tier":
			return int(tier_made.get(int(level["target_tier"]), 0)) >= int(level["target_count"])
		"score":
			return score >= int(level["target_score"])
	return false


func compute_stars() -> int:
	var dmax := int(level.get("drops", 0))
	var tmax := float(level.get("time", 0.0))
	if dmax > 0:
		var f := float(drops_left) / float(dmax)
		return 3 if f >= 0.3 else (2 if f >= 0.1 else 1)
	if tmax > 0.0:
		var f2 := time_left / tmax
		return 3 if f2 >= 0.35 else (2 if f2 >= 0.15 else 1)
	var par := 40.0
	if String(level.get("goal", "")) == "tier":
		par = pow(2.0, float(level["target_tier"])) * float(level["target_count"]) / 2.6 * 1.6
	else:
		par = float(level.get("target_score", 1500)) / 45.0
	if float(drops_used) <= par:
		return 3
	if float(drops_used) <= par * 1.5:
		return 2
	return 1


func win() -> void:
	if state != "play":
		return
	state = "won"
	var stars := compute_stars()
	Save.set_stars(int(level["world"]), int(level["index"]), stars)
	Sfx.win()
	fx.burst(Vector2(cx, vh * 0.45), Color("ffd23a"), 150.0, 60)
	get_tree().create_timer(1.0).timeout.connect(func(): show_end("LEVEL COMPLETE!", "", stars, true))


func lose(reason: String) -> void:
	if state != "play":
		return
	state = "lost"
	Sfx.lose()
	get_tree().create_timer(0.8).timeout.connect(func(): show_end("TRY AGAIN", reason, 0, false))


func game_over() -> void:
	if state != "play":
		return
	state = "over"
	var id := String(theme_d["id"])
	var best := Save.get_best(id)
	var newbest := score > best
	if newbest:
		Save.set_best(id, score)
	Sfx.lose()
	var sub := "NEW BEST!" if newbest else "Best: %d" % best
	get_tree().create_timer(0.8).timeout.connect(func(): show_end("GAME OVER", sub, -1, false))


func has_next() -> bool:
	if mode != "level":
		return false
	return not (int(level["world"]) >= Levels.WORLDS - 1 and int(level["index"]) >= Levels.PER_WORLD - 1)


# ---------------------------------------------------------------- HUD

func mk_label(parent: Control, pos: Vector2, sz: Vector2, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = main.ui_theme
	hud.add_child(root)
	var pb := Button.new()
	pb.text = "II"
	pb.position = Vector2(18, 28)
	pb.size = Vector2(92, 84)
	pb.pressed.connect(toggle_pause)
	root.add_child(pb)
	score_lbl = mk_label(root, Vector2(vw * 0.5 - 170.0, 22), Vector2(340, 70), 56, Color.WHITE)
	goal_lbl = mk_label(root, Vector2(20, 118), Vector2(vw - 40.0, 44), 26, Color("ffd23a"))
	info_lbl = mk_label(root, Vector2(20, 160), Vector2(vw - 40.0, 40), 26, Color(0.8, 0.85, 1.0))
	intro_lbl = mk_label(root, Vector2(0, vh * 0.42), Vector2(vw, 120), 40, Color.WHITE)
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if mode == "zen":
		intro_lbl.text = "Relax..."
		return
	intro_lbl.text = intro_text()
	var nl := mk_label(root, Vector2(vw - 135.0, 18), Vector2(120, 30), 20, Color(0.8, 0.8, 0.9))
	nl.text = "NEXT"
	next_icon = IconScript.new()
	next_icon.theme_d = theme_d
	next_icon.position = Vector2(vw - 122.0, 48)
	next_icon.size = Vector2(92, 92)
	root.add_child(next_icon)
	var cell: float = minf(84.0, (vw - 40.0) / 8.0)
	var start_x := (vw - cell * 8.0) * 0.5
	for i in 8:
		var ic = IconScript.new()
		ic.theme_d = theme_d
		ic.tier = i
		ic.position = Vector2(start_x + float(i) * cell, vh - 104.0)
		ic.size = Vector2(cell, cell)
		root.add_child(ic)
		evo_icons.append(ic)
	update_evo()


func intro_text() -> String:
	if mode == "endless":
		return "Endless - " + String(theme_d["name"])
	var s := "Level %d-%d\n" % [int(level["world"]) + 1, int(level["index"]) + 1]
	if String(level["goal"]) == "tier":
		s += "Make %d x %s" % [int(level["target_count"]), tier_name(int(level["target_tier"]))]
	else:
		s += "Reach %d points" % int(level["target_score"])
	if int(level.get("drops", 0)) > 0:
		s += "\nwith %d drops" % int(level["drops"])
	if float(level.get("time", 0.0)) > 0.0:
		s += "\nin %d seconds" % int(level["time"])
	return s


func goal_text() -> String:
	if mode == "endless":
		return "Best: %d" % Save.get_best(String(theme_d["id"]))
	if mode == "zen":
		return ""
	var s := "%d-%d   " % [int(level["world"]) + 1, int(level["index"]) + 1]
	if String(level["goal"]) == "tier":
		var tt := int(level["target_tier"])
		var tc := int(level["target_count"])
		s += "Make %d x %s  (%d/%d)" % [tc, tier_name(tt), mini(int(tier_made.get(tt, 0)), tc), tc]
	else:
		s += "Reach %d points" % int(level["target_score"])
	return s


func update_hud() -> void:
	if score_lbl == null:
		return
	score_lbl.text = "" if mode == "zen" else str(score)
	goal_lbl.text = goal_text()
	if next_icon:
		next_icon.tier = int(nxt["tier"])
		next_icon.kind = String(nxt["kind"])


func update_info() -> void:
	if info_lbl == null:
		return
	var parts: Array = []
	if mode == "level":
		if int(level.get("drops", 0)) > 0:
			parts.append("Drops: %d" % drops_left)
		if float(level.get("time", 0.0)) > 0.0:
			var ti := int(ceil(time_left))
			parts.append("Time: %d:%02d" % [ti / 60, ti % 60])
	if danger_t > 0.3 and mode != "zen" and state == "play":
		parts.append("!! DANGER !!")
	info_lbl.text = "    ".join(PackedStringArray(parts))


func update_evo() -> void:
	for i in evo_icons.size():
		var ic = evo_icons[i]
		ic.dim = i > highest
		ic.mark = mode == "level" and String(level.get("goal", "")) == "tier" and i == int(level["target_tier"])


func make_overlay() -> VBoxContainer:
	if overlay:
		overlay.queue_free()
	overlay = Control.new()
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.theme = main.ui_theme
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	return box


func add_label(box: Control, text: String, fs: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	box.add_child(l)


func add_button(box: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 96)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	box.add_child(b)


func show_end(title: String, sub: String, stars: int, won: bool) -> void:
	var box := make_overlay()
	add_label(box, title, 54, Color("ffd23a") if won else Color("ff6b8a"))
	if won and stars >= 0:
		var st = StarsScript.new()
		st.count = stars
		st.custom_minimum_size = Vector2(320, 96)
		st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(st)
	add_label(box, "Score: %d" % score, 36, Color.WHITE)
	if sub != "":
		add_label(box, sub, 30, Color(0.85, 0.85, 0.95))
	if won and has_next():
		add_button(box, "NEXT", func(): main.on_game_action("next"))
	add_button(box, "RETRY", func(): main.on_game_action("retry"))
	add_button(box, "MENU", func(): main.on_game_action("menu"))


func toggle_pause() -> void:
	if state != "play":
		return
	if get_tree().paused:
		resume()
		return
	get_tree().paused = true
	var box := make_overlay()
	add_label(box, "PAUSED", 56, Color("c9b8ff"))
	add_button(box, "RESUME", resume)
	add_button(box, "RESTART", func(): main.on_game_action("retry"))
	add_button(box, "MENU", func(): main.on_game_action("menu"))


func resume() -> void:
	get_tree().paused = false
	if overlay:
		overlay.queue_free()
		overlay = null


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var gc: Color = theme_d["glass"]
	var g1 := gc
	g1.a = 0.07
	draw_polyline(outline, g1, 16.0, true)
	var g2 := gc
	g2.a = 0.16
	draw_polyline(outline, g2, 8.0, true)
	draw_polyline(outline, gc, 3.0, true)
	var hl := PackedVector2Array()
	for i in outline.size():
		var q := outline[i]
		if q.x < cx - wall_w * 0.2 and q.y > top_y + 40.0:
			hl.append(q + (Vector2(cx, q.y) - q).normalized() * 9.0)
	if hl.size() > 1:
		draw_polyline(hl, Color(1, 1, 1, 0.14), 5.0, true)
	if mode != "zen":
		var dc := Color(1.0, 0.3, 0.4, 0.25 + (0.6 * absf(sin(t_anim * 8.0)) if danger_t > 0.0 else 0.0))
		draw_dashed_line(Vector2(open_l, danger_y), Vector2(open_r, danger_y), dc, 2.0, 12.0)
	for pp in pegs:
		draw_circle(pp, 10.0 * k, gc)
	if rotor:
		var hw := wall_w * 0.17
		draw_set_transform(rotor.position, rotor.rotation, Vector2.ONE)
		draw_rect(Rect2(-hw, -8.0, hw * 2.0, 16.0), gc.darkened(0.25))
		draw_circle(Vector2.ZERO, 10.0, gc)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == "play" and mode != "zen" and not cur.is_empty():
		var tier := int(cur["tier"])
		var kind := String(cur["kind"])
		var r := item_radius(tier, kind)
		var x := clampf(aim_x, open_l + r + 6.0, open_r - r - 6.0)
		var y := top_y - 40.0
		draw_dashed_line(Vector2(x, y + r), Vector2(x, bottom_y), Color(1, 1, 1, 0.18), 2.0, 10.0)
		draw_set_transform(Vector2(x, y), 0.0, Vector2.ONE)
		Themes.draw_item(self, theme_d, tier, kind, r, t_anim)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

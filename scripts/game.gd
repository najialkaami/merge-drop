extends Node2D
## The playing field: containers, variants, dropping, merging, fever,
## rescue, power-ups, goals and HUD.

const ItemScript = preload("res://scripts/item.gd")
const FxScript = preload("res://scripts/fx.gd")
const BgScript = preload("res://scripts/bg.gd")
const IconScript = preload("res://scripts/icon.gd")
const StarsScript = preload("res://scripts/stars.gd")

const FEVER_MAX := 14.0
const FEVER_TIME := 8.0
const RESCUE_TIME := 5.0
const BALANCE_LIVES := 5
const POWERS := ["shake", "swap", "bomb", "undo"]
const POWER_LABEL := {"shake": "SHAKE", "swap": "SWAP", "bomb": "BOMB", "undo": "UNDO"}

var main = null
var cfg: Dictionary = {}
var theme_d: Dictionary = {}
var mode := "level"          # level, daily, endless, zen
var variant := "classic"     # classic, rising, wheel, balance, planet
var level: Dictionary = {}

var vw := 720.0
var vh := 1280.0
var cx := 360.0
var top_y := 300.0
var bottom_y := 1060.0
var wall_w := 600.0
var open_l := 0.0
var open_r := 720.0
var danger_y := 336.0
var outline := PackedVector2Array()
var k := 1.0

var items_node: Node2D
var fx = null
var walls: StaticBody2D = null
var rotor: AnimatableBody2D = null
var rotor_len := 0.0
var rotor_dir := 1.0
var pegs: Array = []
var floor_body: AnimatableBody2D = null
var floor_y := 0.0
var floor_target := 0.0
var floor_timer := 0.0
var platform: AnimatableBody2D = null
var platform_w := 0.0
var center_p := Vector2.ZERO
var planet_r := 300.0
var core_r := 34.0
var aim_ang := -PI / 2.0
var lost := 0

var state := "play"          # play, won, lost, over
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
var rescue_t := -1.0
var rescue_clear := 0.0
var last_tick := 0
var out_t := 0.0
var check_t := 0.0
var highest := 3
var tier_made: Dictionary = {}
var shake := 0.0
var zen_t := 0.0
var t_anim := 0.0
var fever_meter := 0.0
var fever_t := 0.0
var fever_spark := 0.0
var last_drop = null
var coins_given := false
var coins_earned := 0

var hud: CanvasLayer
var score_lbl: Label
var goal_lbl: Label
var info_lbl: Label
var intro_lbl: Label
var rescue_lbl: Label
var coins_lbl: Label = null
var next_icon = null
var evo_icons: Array = []
var power_btns: Dictionary = {}
var overlay: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mode = String(cfg.get("mode", "level"))
	variant = String(cfg.get("variant", "classic"))
	theme_d = Themes.list[int(cfg.get("theme", 0))]
	var base := {"goal": "none", "specials": {}, "drops": 0, "time": 0.0, "pegs": false, "rotor": false}
	if is_goal_mode():
		level = cfg["level"]
	else:
		level = base.duplicate()
		level["shape"] = "flask_narrow" if mode == "zen" else ("box" if variant == "rising" else "jar")
	var vs := get_viewport_rect().size
	vw = vs.x
	vh = vs.y
	cx = vw * 0.5
	top_y = 300.0
	bottom_y = vh - (125.0 if mode == "zen" else 215.0)
	wall_w = minf(vw * 0.84, (bottom_y - top_y) * 0.78)
	k = wall_w / 600.0
	var bg = BgScript.new()
	bg.top = theme_d["bg_top"]
	bg.bottom = theme_d["bg_bottom"]
	bg.tint = theme_d["glass"]
	add_child(bg)
	match variant:
		"balance":
			build_balance()
		"planet":
			build_planet()
		_:
			build_container()
			if variant == "rising":
				build_floor()
			if variant == "wheel":
				build_rotor(0.3, 0.42)
	if bool(level.get("rotor", false)) and rotor == null:
		build_rotor(0.26, 0.36)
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
	Save.toast.connect(_on_toast)


func _exit_tree() -> void:
	if Save.toast.is_connected(_on_toast):
		Save.toast.disconnect(_on_toast)
	Save.flush()


func is_goal_mode() -> bool:
	return mode == "level" or mode == "daily"


func best_key() -> String:
	return String(theme_d["id"]) + ":" + variant


func _on_toast(text: String) -> void:
	if fx:
		fx.float_text(Vector2(cx, vh * 0.3), text, Color("7cf77c"), 32)
		Sfx.coin()
	update_coins()


# ---------------------------------------------------------------- world building

func add_wall_segments(body: CollisionObject2D, cpts: PackedVector2Array, center: Vector2) -> void:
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
		body.add_child(cp)


func make_static() -> StaticBody2D:
	var b := StaticBody2D.new()
	var wm := PhysicsMaterial.new()
	wm.friction = 0.4
	wm.bounce = 0.05
	b.physics_material_override = wm
	add_child(b)
	return b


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
			pts = PackedVector2Array([Vector2(L, top_y), Vector2(L, top_y + h * 0.35), Vector2(cx - wall_w * 0.28, bottom_y),
				Vector2(cx + wall_w * 0.28, bottom_y), Vector2(R, top_y + h * 0.35), Vector2(R, top_y)])
		"hourglass":
			pts = PackedVector2Array([Vector2(L, top_y), Vector2(L, top_y + h * 0.28), Vector2(cx - wall_w * 0.32, top_y + h * 0.5),
				Vector2(L, top_y + h * 0.72), Vector2(L, bottom_y), Vector2(R, bottom_y), Vector2(R, top_y + h * 0.72),
				Vector2(cx + wall_w * 0.32, top_y + h * 0.5), Vector2(R, top_y + h * 0.28), Vector2(R, top_y)])
		"flask", "flask_narrow":
			var neck_h := 110.0
			var nw := wall_w * 0.5 if shape == "flask" else 66.0 * k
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
	walls = make_static()
	var cpts := PackedVector2Array()
	cpts.append(Vector2(open_l, top_y - 700.0))
	cpts.append_array(pts)
	cpts.append(Vector2(open_r, top_y - 700.0))
	add_wall_segments(walls, cpts, Vector2(cx, (top_y + bottom_y) * 0.5))
	if bool(level.get("pegs", false)):
		var pp := Vector2(cx, top_y + h * 0.45)
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 10.0 * k
		cs.shape = sh
		cs.position = pp
		walls.add_child(cs)
		pegs.append(pp)


func build_rotor(len_frac: float, y_frac: float) -> void:
	rotor = AnimatableBody2D.new()
	rotor.position = Vector2(cx, top_y + (bottom_y - top_y) * y_frac)
	rotor_len = wall_w * len_frac
	var rs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(rotor_len, 16.0)
	rs.shape = rect
	rotor.add_child(rs)
	add_child(rotor)


func build_floor() -> void:
	floor_body = AnimatableBody2D.new()
	floor_y = bottom_y - 2.0
	floor_target = floor_y
	floor_body.position = Vector2(cx, floor_y + 20.0)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(wall_w - 6.0, 40.0)
	cs.shape = rect
	floor_body.add_child(cs)
	add_child(floor_body)


func build_balance() -> void:
	platform_w = wall_w * 0.92
	open_l = cx - wall_w * 0.5
	open_r = cx + wall_w * 0.5
	danger_y = top_y + 36.0
	platform = AnimatableBody2D.new()
	platform.position = Vector2(cx, bottom_y - 50.0)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.0
	platform.physics_material_override = pm
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(platform_w, 24.0)
	cs.shape = rect
	platform.add_child(cs)
	add_child(platform)


func build_planet() -> void:
	center_p = Vector2(cx, (top_y + bottom_y) * 0.5 + 10.0)
	planet_r = minf(wall_w * 0.5, (bottom_y - top_y) * 0.46)
	core_r = 34.0 * k
	var area := Area2D.new()
	area.position = center_p
	area.gravity_space_override = Area2D.SPACE_OVERRIDE_REPLACE
	area.gravity_point = true
	area.gravity_point_center = Vector2.ZERO
	area.gravity = 1500.0
	area.linear_damp_space_override = Area2D.SPACE_OVERRIDE_REPLACE
	area.linear_damp = 0.8
	var acs := CollisionShape2D.new()
	var ash := CircleShape2D.new()
	ash.radius = 4000.0
	acs.shape = ash
	area.add_child(acs)
	add_child(area)
	walls = make_static()
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = core_r
	cs.shape = sh
	cs.position = center_p
	walls.add_child(cs)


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
	if variant == "planet" or variant == "balance" or outline.is_empty():
		return p
	var q := p
	var floor_lim := bottom_y
	if floor_body:
		floor_lim = floor_y
	q.y = minf(q.y, floor_lim - r - 2.0)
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


func drop_spot(r: float) -> Array:
	if variant == "planet":
		var dir := Vector2(cos(aim_ang), sin(aim_ang))
		return [center_p + dir * (planet_r + r + 30.0), -dir * 250.0]
	var x := clampf(aim_x, open_l + r + 6.0, open_r - r - 6.0)
	return [Vector2(x, top_y - 40.0), Vector2(0, 150)]


func try_drop() -> void:
	if state != "play" or cooldown > 0.0 or get_tree().paused:
		return
	if is_goal_mode() and int(level.get("drops", 0)) > 0 and drops_left <= 0:
		return
	var tier := int(cur["tier"])
	var kind := String(cur["kind"])
	var spot := drop_spot(item_radius(tier, kind))
	last_drop = spawn_item(tier, kind, spot[0], spot[1], 1.0)
	if kind == "normal":
		Save.discover(String(theme_d["id"]), tier)
	drops_used += 1
	if int(level.get("drops", 0)) > 0:
		drops_left -= 1
	if variant == "wheel":
		rotor_dir = -rotor_dir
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
	if fever_t > 0.0:
		mult *= 2.0
	var id := String(theme_d["id"])
	if mode != "zen":
		Save.event("merge")
		if combo >= 2:
			Save.event("combo", combo)
	if nt > Themes.MAX_TIER:
		add_score(int(float(Themes.values[Themes.MAX_TIER]) * 5.0 * mult), pos)
		fx.burst(pos, Color.WHITE, 150.0 * k, 50)
		fx.burst(pos, Color.from_hsv(randf(), 0.7, 1.0), 150.0 * k, 40)
		fx.float_text(pos + Vector2(0, -60), "LEGENDARY CLEAR!", Color("ffd23a"), 42)
		Sfx.merge(8)
		shake = 14.0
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
		if mode != "zen":
			Save.event("tier", nt)
		var is_new: bool = Save.discover(id, nt)
		if nt == Themes.MAX_TIER and is_new:
			fx.float_text(pos + Vector2(0, -nr - 30.0), "SECRET: " + tier_name(nt) + "!", Color("ff8fff"), 40)
			Save.event("secret")
		elif nt > highest:
			fx.float_text(pos + Vector2(0, -nr - 30.0), ("NEW: " if is_new else "") + tier_name(nt) + "!", Color("ffd23a"), 34)
		if nt > highest:
			highest = nt
			update_evo()
		if variant == "rising" and nt >= 5:
			floor_target = minf(bottom_y - 2.0, floor_target + 34.0 * k)
		break_stones(pos, nr)
	if combo >= 3:
		fx.float_text(pos + Vector2(0, 40), "COMBO x%d" % combo, Color("7cf7ff"), 30)
	add_fever(1.0 + (1.0 if combo >= 3 else 0.0))
	update_hud()
	if is_goal_mode() and state == "play" and goal_met():
		win()


func add_fever(v: float) -> void:
	if mode == "zen" or fever_t > 0.0:
		return
	fever_meter += v
	if fever_meter >= FEVER_MAX:
		fever_meter = FEVER_MAX
		fever_t = FEVER_TIME
		Sfx.fever()
		Save.event("fever")
		fx.float_text(Vector2(cx, vh * 0.4), "FEVER!  x2", Color.from_hsv(randf(), 0.6, 1.0), 56)
		shake = 8.0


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
	var rad := 190.0 * k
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


# ---------------------------------------------------------------- power-ups

func use_power(p: String) -> void:
	if state != "play" or get_tree().paused or mode == "zen":
		return
	if p == "undo" and (last_drop == null or not is_instance_valid(last_drop) or last_drop.merging):
		fx.float_text(Vector2(cx, vh * 0.45), "Nothing to undo", Color.WHITE, 30)
		return
	if not Save.take_power(p):
		fx.float_text(Vector2(cx, vh * 0.45), "Need %d coins" % int(Save.PRICES[p]), Color("ff6b8a"), 32)
		return
	match p:
		"shake":
			for node in items_node.get_children():
				var it = node
				if it.merging:
					continue
				var imp := Vector2(randf_range(-320.0, 320.0), randf_range(-750.0, -380.0))
				if variant == "planet":
					imp = (it.position - center_p).normalized().rotated(randf_range(-0.6, 0.6)) * 450.0
				it.apply_central_impulse(imp * it.mass)
			shake = 12.0
			danger_t = 0.0
			Sfx.boom()
		"swap":
			var tmp := cur
			cur = nxt
			nxt = tmp
		"bomb":
			cur = {"tier": 0, "kind": "bomb"}
		"undo":
			var it = last_drop
			nxt = cur
			cur = {"tier": it.tier, "kind": it.kind}
			it.merging = true
			fx.burst(it.position, Color.WHITE, it.radius, 10)
			it.queue_free()
			last_drop = null
			drops_used = maxi(0, drops_used - 1)
			if int(level.get("drops", 0)) > 0:
				drops_left += 1
	Save.event("power")
	fx.float_text(Vector2(cx, vh * 0.45), String(POWER_LABEL[p]) + "!", Color("ffd23a"), 36)
	update_hud()


# ---------------------------------------------------------------- loop

func _unhandled_input(event: InputEvent) -> void:
	if state != "play" or mode == "zen":
		return
	var pos := Vector2.ZERO
	var released := false
	if event is InputEventMouseMotion:
		pos = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pos = mb.position
		released = not mb.pressed
	else:
		return
	if pos.y < 210.0 or pos.y > vh - 215.0:
		return
	aim_x = pos.x
	if variant == "planet":
		aim_ang = (pos - center_p).angle()
	if released:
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
	if fever_t > 0.0:
		fever_t -= delta
		fever_meter = FEVER_MAX * maxf(0.0, fever_t) / FEVER_TIME
		fever_spark += delta
		if fever_spark > 0.08:
			fever_spark = 0.0
			fx.burst(Vector2(randf_range(0.0, vw), randf_range(top_y, bottom_y)), Color.from_hsv(randf(), 0.6, 1.0), 6.0, 3)
		if fever_t <= 0.0:
			fever_meter = 0.0
	elif fever_meter > 0.0:
		fever_meter = maxf(0.0, fever_meter - delta * 0.5)
	if state == "play":
		if mode == "zen":
			zen_update(delta)
		if variant == "rising":
			floor_timer += delta
			if floor_timer >= 10.0:
				floor_timer = 0.0
				floor_target = maxf(floor_target - 26.0 * k, top_y + (bottom_y - top_y) * 0.4)
				fx.float_text(Vector2(cx, bottom_y - 40.0), "FLOOR RISING", Color("ff9a5a"), 26)
		if float(level.get("time", 0.0)) > 0.0 and time_left > 0.0:
			time_left -= delta
			if time_left <= 0.0:
				time_left = 0.0
				if goal_met():
					win()
				else:
					fail("Time's up!")
		if is_goal_mode() and int(level.get("drops", 0)) > 0 and drops_left <= 0 and state == "play":
			out_t += delta
			if out_t > 3.5:
				fail("Out of drops!")
	update_info()
	queue_redraw()


func is_over(it) -> bool:
	if it.age < 1.2 or it.linear_velocity.length() > 250.0:
		return false
	if variant == "planet":
		return it.position.distance_to(center_p) + it.radius > planet_r
	return it.position.y - it.radius < danger_y


func _physics_process(delta: float) -> void:
	if rotor:
		rotor.rotation += 1.1 * delta * rotor_dir
	if floor_body:
		floor_y = move_toward(floor_y, floor_target, 40.0 * delta)
		floor_body.position.y = floor_y + 20.0
	if platform:
		var torque := 0.0
		for node in items_node.get_children():
			var it = node
			if it.position.y < platform.position.y and absf(it.position.x - cx) < platform_w * 0.5 + it.radius:
				torque += (it.position.x - cx) * it.mass
		var target := clampf(torque / (26000.0 * k), -0.32, 0.32)
		platform.rotation = lerpf(platform.rotation, target, clampf(delta * 1.2, 0.0, 1.0))
	var over := false
	for node in items_node.get_children():
		var it = node
		if it.merging:
			continue
		var p: Vector2 = it.position
		var gone := p.y > vh + 300.0 or p.x < -400.0 or p.x > vw + 400.0
		if variant == "planet":
			gone = p.distance_to(center_p) > maxf(vw, vh)
		if gone:
			it.merging = true
			it.queue_free()
			if variant == "balance" and state == "play" and it.kind == "normal":
				lost += 1
				fx.float_text(Vector2(cx, vh * 0.5), "LOST %d/%d" % [lost, BALANCE_LIVES], Color("ff6b8a"), 36)
				if lost >= BALANCE_LIVES:
					fail("Too many fell off!")
			continue
		if is_over(it):
			over = true
	if state != "play":
		return
	if mode == "zen":
		danger_t = danger_t + delta if over else 0.0
		if danger_t > 1.0:
			zen_clear()
			danger_t = 0.0
	else:
		update_danger(over, delta)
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


func update_danger(over: bool, delta: float) -> void:
	if rescue_t >= 0.0:
		if over:
			rescue_clear = 0.0
			rescue_t -= delta
			var sec := int(ceil(rescue_t))
			if sec != last_tick and sec > 0:
				last_tick = sec
				Sfx.tick()
			if rescue_t <= 0.0:
				rescue_t = -1.0
				fail("Overflow!")
		else:
			rescue_clear += delta
			if rescue_clear > 0.6:
				rescue_t = -1.0
				danger_t = 0.0
				fx.float_text(Vector2(cx, vh * 0.4), "SAVED!", Color("7cf77c"), 48)
		return
	if over:
		danger_t += delta
		if danger_t > 2.0:
			rescue_t = RESCUE_TIME
			rescue_clear = 0.0
			last_tick = 0
	else:
		danger_t = maxf(0.0, danger_t - delta * 2.0)


func zen_update(delta: float) -> void:
	zen_t += delta
	if zen_t >= 0.22:
		zen_t = 0.0
		spawn_item(0, "normal", Vector2(cx + randf_range(-2.0, 2.0), top_y - 30.0), Vector2(0, 200), 1.0)


func zen_clear() -> void:
	for node in items_node.get_children():
		var it = node
		if not it.merging and it.position.y - it.radius < danger_y + 200.0:
			it.merging = true
			fx.burst(it.position, item_color(it), it.radius, 6)
			it.queue_free()


# ---------------------------------------------------------------- goals & ending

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


func give_coins() -> int:
	if coins_given:
		return coins_earned
	coins_given = true
	coins_earned = score / 200
	Save.add_coins(coins_earned)
	Save.event("score", score)
	return coins_earned


func win() -> void:
	if state != "play":
		return
	state = "won"
	var stars := compute_stars()
	var sub := ""
	if mode == "daily":
		var reward := Save.complete_daily()
		sub = "Daily reward +%d coins  (streak %d)" % [reward, Save.daily_streak()] if reward > 0 else "Daily already completed today"
	else:
		Save.set_stars(int(level["world"]), int(level["index"]), stars)
	var c := give_coins()
	sub += ("\n" if sub != "" else "") + "+%d coins" % c
	Sfx.win()
	fx.burst(Vector2(cx, vh * 0.45), Color("ffd23a"), 150.0, 60)
	get_tree().create_timer(1.0).timeout.connect(func(): show_end("COMPLETE!", sub, stars, true))


func fail(reason: String) -> void:
	if is_goal_mode():
		lose(reason)
	else:
		game_over(reason)


func lose(reason: String) -> void:
	if state != "play":
		return
	state = "lost"
	var c := give_coins()
	Sfx.lose()
	get_tree().create_timer(0.8).timeout.connect(func(): show_end("TRY AGAIN", reason + "\n+%d coins" % c, 0, false))


func game_over(reason: String = "") -> void:
	if state != "play":
		return
	state = "over"
	var best := Save.get_best(best_key())
	var newbest := score > best
	if newbest:
		Save.set_best(best_key(), score)
	var c := give_coins()
	Sfx.lose()
	var sub := ("NEW BEST!" if newbest else "Best: %d" % best) + "\n+%d coins" % c
	if reason != "":
		sub = reason + "\n" + sub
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
	goal_lbl = mk_label(root, Vector2(20, 116), Vector2(vw - 40.0, 40), 25, Color("ffd23a"))
	info_lbl = mk_label(root, Vector2(20, 154), Vector2(vw - 40.0, 40), 25, Color(0.8, 0.85, 1.0))
	intro_lbl = mk_label(root, Vector2(0, vh * 0.42), Vector2(vw, 160), 40, Color.WHITE)
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rescue_lbl = mk_label(root, Vector2(0, vh * 0.3), Vector2(vw, 200), 150, Color("ff4d6d"))
	if mode == "zen":
		intro_lbl.text = "Relax..."
		return
	intro_lbl.text = intro_text()
	var nl := mk_label(root, Vector2(vw - 135.0, 14), Vector2(120, 28), 20, Color(0.8, 0.8, 0.9))
	nl.text = "NEXT"
	next_icon = IconScript.new()
	next_icon.theme_d = theme_d
	next_icon.position = Vector2(vw - 122.0, 40)
	next_icon.size = Vector2(92, 92)
	root.add_child(next_icon)
	coins_lbl = mk_label(root, Vector2(vw - 160.0, 128), Vector2(150, 26), 19, Color("ffd23a"))
	var n_tiers := Themes.MAX_TIER + 1
	var cell: float = minf(70.0, (vw - 30.0) / float(n_tiers))
	var start_x := (vw - cell * float(n_tiers)) * 0.5
	for i in n_tiers:
		var ic = IconScript.new()
		ic.theme_d = theme_d
		ic.tier = i
		ic.position = Vector2(start_x + float(i) * cell, vh - 208.0)
		ic.size = Vector2(cell, cell)
		root.add_child(ic)
		evo_icons.append(ic)
	var bw := (vw - 50.0) / 4.0
	for i in POWERS.size():
		var p: String = POWERS[i]
		var b := Button.new()
		b.position = Vector2(14.0 + float(i) * (bw + 7.0), vh - 128.0)
		b.size = Vector2(bw, 108)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func(): use_power(p))
		root.add_child(b)
		power_btns[p] = b
	update_evo()


func intro_text() -> String:
	if mode == "endless":
		var vname := {"classic": "Classic", "rising": "Rising Floor", "wheel": "Wheel", "balance": "Balance", "planet": "Planet"}
		var extra := {"rising": "\nThe floor rises - big merges push it down", "wheel": "\nThe wheel flips on every drop",
			"balance": "\nNo walls! Don't let 5 fall", "planet": "\nDrop from any side toward the core"}
		return "Endless - " + String(vname.get(variant, "Classic")) + String(extra.get(variant, ""))
	var s := ("Daily Challenge\n" if mode == "daily" else "Level %d-%d\n" % [int(level["world"]) + 1, int(level["index"]) + 1])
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
		return "Best: %d" % Save.get_best(best_key())
	if mode == "zen":
		return ""
	var s := ("Daily   " if mode == "daily" else "%d-%d   " % [int(level["world"]) + 1, int(level["index"]) + 1])
	if String(level["goal"]) == "tier":
		var tt := int(level["target_tier"])
		var tc := int(level["target_count"])
		s += "Make %d x %s  (%d/%d)" % [tc, tier_name(tt), mini(int(tier_made.get(tt, 0)), tc), tc]
	else:
		s += "Reach %d points" % int(level["target_score"])
	return s


func update_coins() -> void:
	if coins_lbl:
		coins_lbl.text = "%d coins" % Save.coins()
	for p in power_btns.keys():
		var n := Save.power_count(p)
		var b: Button = power_btns[p]
		b.text = String(POWER_LABEL[p]) + "\n" + (("x%d" % n) if n > 0 else ("%dc" % int(Save.PRICES[p])))


func update_hud() -> void:
	if score_lbl == null:
		return
	score_lbl.text = "" if mode == "zen" else str(score)
	goal_lbl.text = goal_text()
	if next_icon:
		next_icon.tier = int(nxt["tier"])
		next_icon.kind = String(nxt["kind"])
	update_coins()


func update_info() -> void:
	if info_lbl == null:
		return
	var parts: Array = []
	if is_goal_mode():
		if int(level.get("drops", 0)) > 0:
			parts.append("Drops: %d" % drops_left)
		if float(level.get("time", 0.0)) > 0.0:
			var ti := int(ceil(time_left))
			parts.append("Time: %d:%02d" % [ti / 60, ti % 60])
	if variant == "balance":
		parts.append("Lost: %d/%d" % [lost, BALANCE_LIVES])
	if fever_t > 0.0:
		parts.append("FEVER x2")
	elif danger_t > 0.3 and mode != "zen" and state == "play":
		parts.append("!! DANGER !!")
	info_lbl.text = "    ".join(PackedStringArray(parts))
	if rescue_lbl:
		rescue_lbl.text = str(int(ceil(rescue_t))) if rescue_t > 0.0 and state == "play" else ""


func update_evo() -> void:
	var id := String(theme_d["id"])
	for i in evo_icons.size():
		var ic = evo_icons[i]
		ic.dim = i > highest
		ic.secret_hidden = i == Themes.MAX_TIER and not Save.is_seen(id, i)
		ic.mark = is_goal_mode() and String(level.get("goal", "")) == "tier" and i == int(level["target_tier"])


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
		add_label(box, sub, 28, Color(0.85, 0.85, 0.95))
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
	if fever_t > 0.0:
		draw_rect(Rect2(-20, -20, vw + 40, vh + 40), Color.from_hsv(fmod(t_anim * 0.3, 1.0), 0.7, 1.0, 0.07 + 0.04 * sin(t_anim * 8.0)))
	if not outline.is_empty():
		var g1 := gc
		g1.a = 0.07
		draw_polyline(outline, g1, 16.0, true)
		var g2 := gc
		g2.a = 0.16
		draw_polyline(outline, g2, 8.0, true)
		draw_polyline(outline, gc, 3.0, true)
		var hl := PackedVector2Array()
		for q in outline:
			if q.x < cx - wall_w * 0.2 and q.y > top_y + 40.0:
				hl.append(q + (Vector2(cx, q.y) - q).normalized() * 9.0)
		if hl.size() > 1:
			draw_polyline(hl, Color(1, 1, 1, 0.14), 5.0, true)
	var warn := danger_t > 0.0 or rescue_t > 0.0
	var dc := Color(1.0, 0.3, 0.4, 0.25 + (0.6 * absf(sin(t_anim * 8.0)) if warn else 0.0))
	if variant == "planet":
		draw_arc(center_p, planet_r, 0.0, TAU, 96, Color(gc.r, gc.g, gc.b, 0.12), 14.0, true)
		draw_arc(center_p, planet_r, 0.0, TAU, 96, dc if warn else gc, 3.0, true)
		draw_texture_rect(Themes.glow_tex, Rect2(center_p - Vector2(core_r, core_r) * 3.0, Vector2(core_r, core_r) * 6.0), false, Color(gc.r, gc.g, gc.b, 0.5))
		draw_circle(center_p, core_r, gc.darkened(0.3))
	elif mode != "zen":
		draw_dashed_line(Vector2(open_l, danger_y), Vector2(open_r, danger_y), dc, 2.0, 12.0)
	for pp in pegs:
		draw_circle(pp, 10.0 * k, gc)
	if rotor:
		var hw := rotor_len * 0.5
		draw_set_transform(rotor.position, rotor.rotation, Vector2.ONE)
		draw_rect(Rect2(-hw, -8.0, hw * 2.0, 16.0), gc.darkened(0.25))
		draw_circle(Vector2.ZERO, 10.0, gc)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if floor_body:
		var fw := wall_w - 6.0
		draw_rect(Rect2(cx - fw * 0.5, floor_y, fw, bottom_y - floor_y + 2.0), Color(gc.r, gc.g, gc.b, 0.12))
		draw_line(Vector2(cx - fw * 0.5, floor_y), Vector2(cx + fw * 0.5, floor_y), Color("ff9a5a"), 4.0, true)
	if platform:
		draw_set_transform(platform.position, platform.rotation, Vector2.ONE)
		draw_rect(Rect2(-platform_w * 0.5, -12.0, platform_w, 24.0), gc.darkened(0.2))
		draw_rect(Rect2(-platform_w * 0.5, -12.0, platform_w, 5.0), Color(1, 1, 1, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([platform.position + Vector2(0, 10), platform.position + Vector2(-26, 70), platform.position + Vector2(26, 70)]), gc.darkened(0.45))
	if mode != "zen":
		var fy := 200.0
		var fwid := vw - 240.0
		draw_rect(Rect2(120.0, fy, fwid, 9.0), Color(1, 1, 1, 0.12))
		var fc := Color.from_hsv(fmod(t_anim * 0.5, 1.0), 0.7, 1.0) if fever_t > 0.0 else Color("ff9a2e")
		draw_rect(Rect2(120.0, fy, fwid * fever_meter / FEVER_MAX, 9.0), fc)
	if state == "play" and mode != "zen" and not cur.is_empty():
		var tier := int(cur["tier"])
		var kind := String(cur["kind"])
		var r := item_radius(tier, kind)
		var spot := drop_spot(r)
		var sp: Vector2 = spot[0]
		if variant == "planet":
			draw_dashed_line(sp, center_p, Color(1, 1, 1, 0.18), 2.0, 10.0)
		else:
			draw_dashed_line(sp + Vector2(0, r), Vector2(sp.x, bottom_y), Color(1, 1, 1, 0.18), 2.0, 10.0)
		draw_set_transform(sp, 0.0, Vector2.ONE)
		Themes.draw_item(self, theme_d, tier, kind, r, t_anim)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

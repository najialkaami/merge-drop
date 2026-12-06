extends Node
## All five themes (worlds) and the procedural drawing of every item.
## Nothing here uses image files: every gem, sweet, animal, capybara and
## planet is drawn with polygons, so the game stays tiny and sharp.

const MAX_TIER := 8   # tier 8 is the hidden secret item

var radii: Array = [27.0, 36.0, 46.0, 58.0, 72.0, 88.0, 106.0, 126.0, 146.0]
var values: Array = [10, 30, 60, 100, 150, 210, 280, 360, 500]
var list: Array = []

var sprinkle_pos: Array = [
	Vector2(-0.5, -0.45), Vector2(0.12, -0.68), Vector2(0.48, -0.38), Vector2(-0.15, -0.3),
	Vector2(0.3, -0.12), Vector2(-0.62, -0.12), Vector2(-0.3, -0.7), Vector2(0.62, -0.15)]
var sprinkle_col: Array = [Color("ff4d6d"), Color("ffd23a"), Color("4dd6ff"), Color("7cf77c"), Color("ffffff"), Color("b388ff")]
var stone_shape: Array = [1.0, 0.86, 0.97, 0.82, 0.95, 0.88, 1.0, 0.84, 0.93]
var textures: Dictionary = {}     # theme id -> Array of 8 Texture2D (or null)
var glow_tex: Texture2D
var img_scale: Dictionary = {"gems": [1.08, 0.8, 0.88, 1.06, 1.02, 1.02, 1.02, 1.08]}


func _init() -> void:
	list = [
		{
			"id": "gems", "name": "Gems", "style": "gem",
			"bg_top": Color("0b0716"), "bg_bottom": Color("000000"), "glass": Color("c9b8ff"),
			"tiers": [
				{"name": "Ruby Bead", "color": Color("ff1e3c"), "shape": "round"},
				{"name": "Sapphire", "color": Color("2f6bff"), "shape": "square"},
				{"name": "Emerald", "color": Color("1fe06a"), "shape": "octagon"},
				{"name": "Amethyst", "color": Color("a142ff"), "shape": "round_cut"},
				{"name": "Fire Opal", "color": Color("ff7a12"), "shape": "drop"},
				{"name": "Pink Heart", "color": Color("ff2f8f"), "shape": "heart"},
				{"name": "Ice Diamond", "color": Color("38d8ff"), "shape": "hexagon"},
				{"name": "Royal Star", "color": Color("ffd23a"), "shape": "star"},
			]
		},
		{
			"id": "sweets", "name": "Sweets", "style": "sweet",
			"bg_top": Color("2a0f24"), "bg_bottom": Color("12060f"), "glass": Color("ffb3d9"),
			"tiers": [
				{"name": "Candy", "color": Color("ff4d6d"), "decos": ["swirl"]},
				{"name": "Cookie", "color": Color("d9a066"), "decos": ["chips"]},
				{"name": "Macaron", "color": Color("9be8d8"), "icing": Color("fff4e6"), "decos": ["macaron"]},
				{"name": "Donut", "color": Color("e0a96d"), "icing": Color("ff7eb6"), "decos": ["hole", "sprinkles"]},
				{"name": "Cupcake", "color": Color("c68b59"), "icing": Color("fff0f7"), "decos": ["wrapper", "sprinkles", "cherry"]},
				{"name": "Cherry Tart", "color": Color("f2c57c"), "icing": Color("d7263d"), "decos": ["icing", "cherry"]},
				{"name": "Choco Cake", "color": Color("6b3e26"), "icing": Color("3d1f10"), "decos": ["icing", "drizzle", "cherry"]},
				{"name": "Party Cake", "color": Color("ffd6e8"), "icing": Color("ffffff"), "decos": ["icing", "sprinkles", "candles"]},
			]
		},
		{
			"id": "animals", "name": "Animals", "style": "animal",
			"bg_top": Color("0d2a1c"), "bg_bottom": Color("06120c"), "glass": Color("a8f0c6"),
			"tiers": [
				{"name": "Egg", "color": Color("fff3d6"), "animal": "egg"},
				{"name": "Chick", "color": Color("ffd93b"), "animal": "chick"},
				{"name": "Bunny", "color": Color("f4f1f6"), "animal": "bunny"},
				{"name": "Kitten", "color": Color("b0b7c3"), "animal": "kitten"},
				{"name": "Puppy", "color": Color("d6a26b"), "animal": "puppy"},
				{"name": "Panda", "color": Color("fafafa"), "animal": "panda"},
				{"name": "Fox", "color": Color("ff8a3d"), "animal": "fox"},
				{"name": "Lion", "color": Color("f7b733"), "animal": "lion"},
			]
		},
		{
			"id": "capybara", "name": "Capybara", "style": "capy",
			"bg_top": Color("2a1a0e"), "bg_bottom": Color("0f0904"), "glass": Color("ffd29a"),
			"tiers": [
				{"name": "Baby Capy", "color": Color("c08a5b"), "acc": "none"},
				{"name": "Leafy Capy", "color": Color("b9824f"), "acc": "leaf"},
				{"name": "Flower Capy", "color": Color("b47d4c"), "acc": "flower"},
				{"name": "Yuzu Capy", "color": Color("ad7646"), "acc": "yuzu"},
				{"name": "Duck Capy", "color": Color("a87245"), "acc": "duck"},
				{"name": "Bow Capy", "color": Color("a36e42"), "acc": "bow"},
				{"name": "Cool Capy", "color": Color("9c683e"), "acc": "glasses"},
				{"name": "King Capy", "color": Color("96633a"), "acc": "crown"},
			]
		},
		{
			"id": "planets", "name": "Planets", "style": "planet",
			"bg_top": Color("050a24"), "bg_bottom": Color("000000"), "glass": Color("8fb8ff"),
			"tiers": [
				{"name": "Stardust", "color": Color("c9c3ff"), "color2": Color("ffffff"), "kind": "dust"},
				{"name": "Asteroid", "color": Color("8d8070"), "color2": Color("5e5449"), "kind": "asteroid"},
				{"name": "Moon", "color": Color("d7d7d7"), "color2": Color("a9a9a9"), "kind": "moon"},
				{"name": "Mars", "color": Color("d1542b"), "color2": Color("9e3518"), "kind": "mars"},
				{"name": "Earth", "color": Color("2f7de1"), "color2": Color("3fbf5a"), "kind": "earth"},
				{"name": "Neptune", "color": Color("3f5bd9"), "color2": Color("7f9cff"), "kind": "neptune"},
				{"name": "Saturn", "color": Color("e3c27a"), "color2": Color("b8935a"), "kind": "saturn"},
				{"name": "Sun", "color": Color("ffb627"), "color2": Color("fff1a8"), "kind": "sun"},
			]
		},
	]
	var secrets: Array = [
		{"name": "Rainbow Diamond", "color": Color("ffffff"), "secret": true},
		{"name": "Dream Castle Cake", "color": Color("ffc8f0"), "secret": true},
		{"name": "Unicorn", "color": Color("e0c8ff"), "secret": true},
		{"name": "Golden Capy", "color": Color("ffd23a"), "secret": true},
		{"name": "Galaxy", "color": Color("b388ff"), "secret": true},
	]
	for i in list.size():
		list[i]["tiers"].append(secrets[i])


func _ready() -> void:
	glow_tex = make_glow()
	for th in list:
		var id := String(th["id"])
		var arr: Array = []
		var found := false
		for t in 8:
			var p := "res://assets/%s/%d.png" % [id, t]
			if ResourceLoader.exists(p):
				arr.append(load(p))
				found = true
			else:
				arr.append(null)
		if found:
			textures[id] = arr


func make_glow() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1.0))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.3, Color(1, 1, 1, 0.45))
	g.add_point(0.65, Color(1, 1, 1, 0.1))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	return gt


func tier_data(th: Dictionary, tier: int) -> Dictionary:
	var tiers: Array = th["tiers"]
	return tiers[clampi(tier, 0, MAX_TIER)]


func tier_color(th: Dictionary, tier: int) -> Color:
	return tier_data(th, tier)["color"]


# ---------------------------------------------------------------- helpers

func circle_pts(r: float, n: int = 28, sx: float = 1.0, sy: float = 1.0, off: Vector2 = Vector2.ZERO, rot: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cos(a) * r * sx, sin(a) * r * sy).rotated(rot) + off)
	return pts


func scaled(pts: PackedVector2Array, s: float, off: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p * s + off)
	return out


func closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if pts.size() > 0:
		out.append(pts[0])
	return out


func star_pts(r: float, inner: float = 0.45, points: int = 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for j in points * 2:
		var a := -PI / 2.0 + float(j) * PI / float(points)
		var rr := r if j % 2 == 0 else r * inner
		pts.append(Vector2(cos(a), sin(a)) * rr)
	return pts


func glow(ci: CanvasItem, r: float, col: Color, strength: float = 1.0) -> void:
	for i in range(3, -1, -1):
		var c := col
		c.a = (0.13 - float(i) * 0.03) * strength
		ci.draw_circle(Vector2.ZERO, r * (1.06 + 0.12 * float(i)), c)


func band(ci: CanvasItem, r: float, y0: float, y1: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var n := 8
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / float(n))
		pts.append(Vector2(-sqrt(maxf(0.0, r * r - y * y)), y))
	for i in n + 1:
		var y := lerpf(y1, y0, float(i) / float(n))
		pts.append(Vector2(sqrt(maxf(0.0, r * r - y * y)), y))
	ci.draw_colored_polygon(pts, col)


func eyes(ci: CanvasItem, h: float, y: float, sp: float, sz: float) -> void:
	for s in [-1.0, 1.0]:
		var p := Vector2(float(s) * sp * h, y * h)
		ci.draw_circle(p, sz * h, Color(0.08, 0.06, 0.08))
		ci.draw_circle(p + Vector2(-0.3, -0.35) * sz * h, sz * h * 0.38, Color.WHITE)


func blush(ci: CanvasItem, h: float, y: float, sp: float) -> void:
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(float(s) * sp * h, y * h), 0.13 * h, Color(1.0, 0.45, 0.55, 0.35))


func shine(ci: CanvasItem, r: float) -> void:
	ci.draw_circle(Vector2(-r * 0.35, -r * 0.4), r * 0.14, Color(1, 1, 1, 0.35))


# ---------------------------------------------------------------- dispatcher

func draw_item(ci: CanvasItem, th: Dictionary, tier: int, kind: String, r: float, t: float) -> void:
	match kind:
		"stone":
			draw_stone(ci, r)
			return
		"bomb":
			draw_bomb(ci, r, t)
			return
		"rainbow":
			draw_rainbow(ci, r, t)
			return
	if tier_data(th, tier).has("secret"):
		draw_secret(ci, th, r, t)
		return
	var id := String(th["id"])
	if textures.has(id):
		var arr: Array = textures[id]
		var tx = arr[tier] if tier >= 0 and tier < arr.size() else null
		if tx != null:
			draw_tex_item(ci, th, tier, tx, r, t)
			return
	var td := tier_data(th, tier)
	match String(th["style"]):
		"gem":
			draw_gem(ci, td, r, t)
		"sweet":
			draw_sweet(ci, td, r, t)
		"animal":
			draw_animal(ci, td, r)
		"capy":
			draw_capy(ci, td, r)
		"planet":
			draw_planet(ci, td, r, t)


# ---------------------------------------------------------------- image items

func glint(ci: CanvasItem, p: Vector2, size: float, b: float) -> void:
	if b <= 0.02:
		return
	var c := Color(1, 1, 1, b)
	ci.draw_line(p - Vector2(size, 0), p + Vector2(size, 0), c, maxf(1.5, size * 0.12), true)
	ci.draw_line(p - Vector2(0, size), p + Vector2(0, size), c, maxf(1.5, size * 0.12), true)
	var d := size * 0.45
	ci.draw_line(p - Vector2(d, d), p + Vector2(d, d), Color(1, 1, 1, b * 0.6), 1.2, true)
	ci.draw_line(p - Vector2(d, -d), p + Vector2(d, -d), Color(1, 1, 1, b * 0.6), 1.2, true)
	ci.draw_circle(p, size * 0.16, c)


func draw_tex_item(ci: CanvasItem, th: Dictionary, tier: int, tex: Texture2D, r: float, t: float) -> void:
	var td := tier_data(th, tier)
	var col: Color = td["color"]
	var id := String(th["id"])
	var gem := String(th["style"]) == "gem"
	var pulse := 0.85 + 0.15 * sin(t * 2.0 + float(tier))
	var gc := col
	gc.a = (0.6 if gem else 0.3) * pulse
	var gr := r * (2.0 if gem else 1.55)
	ci.draw_texture_rect(glow_tex, Rect2(-gr, -gr, gr * 2.0, gr * 2.0), false, gc)
	var sc := 1.04
	if img_scale.has(id):
		sc = float(img_scale[id][clampi(tier, 0, 7)])
	var s := r * sc
	ci.draw_texture_rect(tex, Rect2(-s, -s, s * 2.0, s * 2.0), false)
	if gem:
		var ph := float(tier) * 1.37
		glint(ci, Vector2(0.38, -0.36) * r, r * 0.42, pow(maxf(0.0, sin(t * 1.9 + ph)), 6.0))
		glint(ci, Vector2(-0.32, 0.22) * r, r * 0.3, pow(maxf(0.0, sin(t * 1.5 + ph + 2.4)), 6.0))
		glint(ci, Vector2(0.05, 0.42) * r, r * 0.22, pow(maxf(0.0, sin(t * 2.6 + ph + 4.1)), 8.0))
	else:
		glint(ci, Vector2(-0.4, -0.42) * r, r * 0.25, pow(maxf(0.0, sin(t * 1.3 + float(tier))), 10.0) * 0.8)


func draw_secret(ci: CanvasItem, th: Dictionary, r: float, t: float) -> void:
	var hue := fmod(t * 0.15, 1.0)
	glow(ci, r, Color.from_hsv(hue, 0.6, 1.0), 2.2)
	ci.draw_texture_rect(glow_tex, Rect2(-r * 2.3, -r * 2.3, r * 4.6, r * 4.6), false, Color.from_hsv(hue, 0.4, 1.0, 0.55))
	for i in 24:
		var a0 := t * 0.8 + TAU * float(i) / 24.0
		ci.draw_arc(Vector2.ZERO, r * 0.96, a0, a0 + TAU / 24.0, 4, Color.from_hsv(float(i) / 24.0, 0.8, 1.0), r * 0.09, true)
	draw_item(ci, th, 7, "normal", r * 0.76, t)
	for i in 6:
		var a := t * 1.2 + TAU * float(i) / 6.0
		glint(ci, Vector2(cos(a), sin(a)) * r * 0.9, r * 0.17, 0.6 + 0.4 * sin(t * 4.0 + float(i)))


# ---------------------------------------------------------------- gems

func gem_shape(shape: String, r: float) -> PackedVector2Array:
	match shape:
		"square":
			return circle_pts(r * 0.98, 4, 1.0, 1.0, Vector2.ZERO, PI / 4.0)
		"octagon":
			var base := PackedVector2Array([Vector2(-0.45, -0.95), Vector2(0.45, -0.95), Vector2(0.75, -0.65), Vector2(0.75, 0.65),
				Vector2(0.45, 0.95), Vector2(-0.45, 0.95), Vector2(-0.75, 0.65), Vector2(-0.75, -0.65)])
			return scaled(base, r)
		"round_cut":
			return circle_pts(r, 10, 1.0, 1.0, Vector2.ZERO, -PI / 2.0)
		"drop":
			var pts := PackedVector2Array()
			for i in 30:
				var a := TAU * float(i) / 30.0
				pts.append(Vector2(r * 1.25 * sin(a) * sin(a * 0.5), -r * cos(a) + r * 0.08))
			return pts
		"heart":
			var hp := PackedVector2Array()
			var kk := r / 15.0
			for i in 36:
				var a := TAU * float(i) / 36.0
				var x := 16.0 * pow(sin(a), 3.0)
				var y := -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
				hp.append(Vector2(x, y - 2.5) * kk)
			return hp
		"hexagon":
			return circle_pts(r, 6, 1.0, 1.0, Vector2.ZERO, PI / 6.0)
		"star":
			return star_pts(r * 1.05, 0.55, 5)
	return circle_pts(r, 24)


func draw_gem(ci: CanvasItem, td: Dictionary, r: float, t: float) -> void:
	var col: Color = td["color"]
	glow(ci, r, col, 1.3)
	var outer := gem_shape(String(td["shape"]), r)
	ci.draw_colored_polygon(outer, col.darkened(0.3))
	var inner := scaled(outer, 0.56, Vector2(0, -r * 0.05))
	ci.draw_colored_polygon(inner, col.lightened(0.22))
	var lc := col.lightened(0.55)
	lc.a = 0.65
	var step := maxi(1, outer.size() / 8)
	for i in range(0, outer.size(), step):
		ci.draw_line(inner[i], outer[i], lc, 1.5, true)
	ci.draw_polyline(closed(outer), col.lightened(0.6), 2.0, true)
	ci.draw_polyline(closed(inner), lc, 1.5, true)
	var sp := 0.5 + 0.5 * sin(t * 3.0 + r)
	ci.draw_circle(Vector2(-r * 0.28, -r * 0.34), r * 0.11, Color(1, 1, 1, 0.45 + 0.4 * sp))


# ---------------------------------------------------------------- sweets

func icing_blob(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 17:
		var a := lerpf(PI, TAU, float(i) / 16.0)
		pts.append(Vector2(cos(a), sin(a)) * r * 0.97)
	for i in range(1, 12):
		var x := lerpf(r * 0.9, -r * 0.9, float(i) / 12.0)
		var y := r * 0.12 + (r * 0.18 if i % 2 == 0 else 0.0)
		pts.append(Vector2(x, y))
	return pts


func draw_sweet(ci: CanvasItem, td: Dictionary, r: float, t: float) -> void:
	var base: Color = td["color"]
	var decos: Array = td["decos"]
	var icing: Color = td.get("icing", base)
	glow(ci, r, icing if td.has("icing") else base, 0.9)
	if "wrapper" in decos:
		var wp := PackedVector2Array([Vector2(-r * 0.82, 0.0), Vector2(r * 0.82, 0.0), Vector2(r * 0.6, r * 0.92), Vector2(-r * 0.6, r * 0.92)])
		ci.draw_colored_polygon(wp, base)
		for i in 5:
			var x := lerpf(-r * 0.66, r * 0.66, float(i) / 4.0)
			ci.draw_line(Vector2(x, r * 0.05), Vector2(x * 0.8, r * 0.88), base.darkened(0.3), 2.0, true)
		ci.draw_colored_polygon(scaled(icing_blob(r), 0.92, Vector2(0, r * 0.02)), icing)
	elif "macaron" in decos:
		ci.draw_circle(Vector2.ZERO, r, base)
		band(ci, r, -r * 0.14, r * 0.14, icing)
		ci.draw_line(Vector2(-r * 0.98, -r * 0.14), Vector2(r * 0.98, -r * 0.14), base.darkened(0.2), 2.0, true)
		ci.draw_line(Vector2(-r * 0.98, r * 0.14), Vector2(r * 0.98, r * 0.14), base.darkened(0.2), 2.0, true)
	else:
		ci.draw_circle(Vector2.ZERO, r, base)
		ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, base.darkened(0.3), 2.0, true)
		if "icing" in decos:
			ci.draw_colored_polygon(icing_blob(r), icing)
	if "hole" in decos:
		ci.draw_colored_polygon(circle_pts(r * 0.8, 24), icing)
		ci.draw_circle(Vector2.ZERO, r * 0.32, base.darkened(0.15))
		ci.draw_circle(Vector2.ZERO, r * 0.25, Color(0.06, 0.02, 0.06))
	if "swirl" in decos:
		for i in 3:
			var a0 := float(i) * 2.1 + t * 0.6
			ci.draw_arc(Vector2.ZERO, r * (0.28 + 0.22 * float(i)), a0, a0 + PI * 1.1, 14, Color(1, 1, 1, 0.9), r * 0.1, true)
	if "chips" in decos:
		for p in [Vector2(-0.4, -0.3), Vector2(0.35, -0.45), Vector2(0.1, 0.1), Vector2(-0.3, 0.45), Vector2(0.5, 0.35), Vector2(-0.6, 0.05)]:
			ci.draw_circle(p * r, r * 0.11, Color("4a2a16"))
	if "sprinkles" in decos:
		for i in sprinkle_pos.size():
			var p: Vector2 = sprinkle_pos[i] * r
			var d := Vector2(cos(float(i) * 1.7), sin(float(i) * 1.7)) * r * 0.09
			ci.draw_line(p - d, p + d, sprinkle_col[i % sprinkle_col.size()], maxf(2.0, r * 0.06), true)
	if "drizzle" in decos:
		var dz := PackedVector2Array()
		for i in 9:
			var x := lerpf(-r * 0.75, r * 0.75, float(i) / 8.0)
			var y := -r * 0.35 + (r * 0.18 if i % 2 == 0 else -r * 0.05)
			dz.append(Vector2(x, y))
		ci.draw_polyline(dz, Color(1, 0.95, 0.9, 0.9), maxf(2.0, r * 0.05), true)
	if "cherry" in decos:
		ci.draw_line(Vector2(0, -r * 0.82), Vector2(r * 0.18, -r * 1.08), Color("3f7d2a"), 2.0, true)
		ci.draw_circle(Vector2(0, -r * 0.78), r * 0.18, Color("e0102f"))
		ci.draw_circle(Vector2(-r * 0.06, -r * 0.84), r * 0.05, Color(1, 1, 1, 0.7))
	if "candles" in decos:
		for i in 3:
			var x := lerpf(-r * 0.4, r * 0.4, float(i) / 2.0)
			ci.draw_rect(Rect2(x - r * 0.05, -r * 1.0, r * 0.1, r * 0.3), sprinkle_col[i])
			var fl := 0.8 + 0.2 * sin(t * 14.0 + float(i))
			ci.draw_circle(Vector2(x, -r * 1.06), r * 0.07 * fl, Color("ffcf3a"))
	shine(ci, r)


# ---------------------------------------------------------------- animals

func draw_animal(ci: CanvasItem, td: Dictionary, r: float) -> void:
	var col: Color = td["color"]
	var h := r * 0.8
	var dark := Color(0.1, 0.07, 0.08)
	glow(ci, r, col, 0.9)
	match String(td["animal"]):
		"egg":
			ci.draw_colored_polygon(circle_pts(r * 0.95, 28, 0.82, 1.0), col)
			for p in [Vector2(-0.3, -0.3), Vector2(0.25, 0.1), Vector2(-0.1, 0.45), Vector2(0.35, -0.5)]:
				ci.draw_circle(p * r, r * 0.1, Color("e8c98f"))
			shine(ci, r)
		"chick":
			ci.draw_circle(Vector2.ZERO, h * 1.15, col)
			for i in 3:
				var x := (float(i) - 1.0) * h * 0.15
				ci.draw_line(Vector2(x, -h * 1.1), Vector2(x * 1.6, -h * 1.4), col.darkened(0.15), 3.0, true)
			eyes(ci, h, -0.15, 0.4, 0.13)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.17, 0.08) * h, Vector2(0.17, 0.08) * h, Vector2(0, 0.35) * h]), Color("ff8c1a"))
			blush(ci, h, 0.2, 0.65)
		"bunny":
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(h, 20, 0.2, 0.5, Vector2(float(s) * 0.35 * h, -0.95 * h), float(s) * 0.15), col)
				ci.draw_colored_polygon(circle_pts(h, 16, 0.1, 0.35, Vector2(float(s) * 0.35 * h, -0.95 * h), float(s) * 0.15), Color("ffb3c6"))
			ci.draw_circle(Vector2.ZERO, h, col)
			eyes(ci, h, -0.1, 0.38, 0.12)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.1, 0.15) * h, Vector2(0.1, 0.15) * h, Vector2(0, 0.27) * h]), Color("ff7aa2"))
			blush(ci, h, 0.25, 0.6)
		"kitten":
			for s in [-1.0, 1.0]:
				var e := PackedVector2Array([Vector2(float(s) * 0.92, -0.2) * h, Vector2(float(s) * 0.78, -1.1) * h, Vector2(float(s) * 0.2, -0.78) * h])
				ci.draw_colored_polygon(e, col)
				ci.draw_colored_polygon(scaled(e, 0.6, Vector2(float(s) * 0.22, -0.3) * h), Color("ffb3c6"))
			ci.draw_circle(Vector2.ZERO, h, col)
			eyes(ci, h, -0.08, 0.38, 0.13)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.1, 0.15) * h, Vector2(0.1, 0.15) * h, Vector2(0, 0.26) * h]), Color("ff7aa2"))
			for s in [-1.0, 1.0]:
				for j in 3:
					var y := (0.2 + 0.1 * float(j)) * h
					ci.draw_line(Vector2(float(s) * 0.3 * h, y), Vector2(float(s) * 0.95 * h, y + (float(j) - 1.0) * 0.12 * h), Color(1, 1, 1, 0.7), 1.5, true)
		"puppy":
			ci.draw_circle(Vector2.ZERO, h, col)
			ci.draw_colored_polygon(circle_pts(h, 20, 0.48, 0.34, Vector2(0, 0.32 * h)), col.lightened(0.35))
			ci.draw_colored_polygon(circle_pts(h, 16, 0.15, 0.1, Vector2(0, 0.2 * h)), dark)
			ci.draw_circle(Vector2(0, 0.55 * h), 0.1 * h, Color("ff7a9a"))
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(h, 18, 0.28, 0.55, Vector2(float(s) * 0.85 * h, 0.0), float(s) * -0.3), col.darkened(0.35))
			eyes(ci, h, -0.15, 0.36, 0.13)
		"panda":
			for s in [-1.0, 1.0]:
				ci.draw_circle(Vector2(float(s) * 0.68 * h, -0.7 * h), 0.3 * h, dark)
			ci.draw_circle(Vector2.ZERO, h, col)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(h, 18, 0.22, 0.3, Vector2(float(s) * 0.38 * h, -0.02 * h), float(s) * 0.5), dark)
				ci.draw_circle(Vector2(float(s) * 0.36 * h, -0.05 * h), 0.08 * h, Color.WHITE)
				ci.draw_circle(Vector2(float(s) * 0.36 * h, -0.05 * h), 0.045 * h, dark)
			ci.draw_colored_polygon(circle_pts(h, 14, 0.12, 0.08, Vector2(0, 0.25 * h)), dark)
			blush(ci, h, 0.35, 0.6)
		"fox":
			for s in [-1.0, 1.0]:
				var e := PackedVector2Array([Vector2(float(s) * 0.95, -0.15) * h, Vector2(float(s) * 0.85, -1.15) * h, Vector2(float(s) * 0.25, -0.8) * h])
				ci.draw_colored_polygon(e, col)
				ci.draw_colored_polygon(scaled(e, 0.5, Vector2(float(s) * 0.4, -0.5) * h), dark)
			ci.draw_circle(Vector2.ZERO, h, col)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(h, 18, 0.45, 0.35, Vector2(float(s) * 0.35 * h, 0.4 * h)), Color("fff6ec"))
			eyes(ci, h, -0.12, 0.38, 0.12)
			ci.draw_circle(Vector2(0, 0.32 * h), 0.1 * h, dark)
		"lion":
			var mane := PackedVector2Array()
			for i in 48:
				var a := TAU * float(i) / 48.0
				mane.append(Vector2(cos(a), sin(a)) * r * (0.88 + 0.1 * sin(a * 12.0)))
			ci.draw_colored_polygon(mane, Color("c0621b"))
			var hh := h * 0.82
			for s in [-1.0, 1.0]:
				ci.draw_circle(Vector2(float(s) * 0.62 * hh, -0.68 * hh), 0.2 * hh, col.darkened(0.15))
			ci.draw_circle(Vector2.ZERO, hh, col)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(hh, 16, 0.32, 0.26, Vector2(float(s) * 0.22 * hh, 0.38 * hh)), Color("fff3d6"))
			eyes(ci, hh, -0.15, 0.38, 0.13)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.14, 0.18) * hh, Vector2(0.14, 0.18) * hh, Vector2(0, 0.32) * hh]), Color("6b3a1f"))


# ---------------------------------------------------------------- capybara

func draw_capy(ci: CanvasItem, td: Dictionary, r: float) -> void:
	var col: Color = td["color"]
	var h := r * 0.82
	var dark := Color(0.12, 0.07, 0.04)
	glow(ci, r, Color("ffd29a"), 0.7)
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(float(s) * 0.62 * h, -0.66 * h), 0.2 * h, col.darkened(0.25))
	ci.draw_colored_polygon(circle_pts(h, 28, 1.0, 0.92), col)
	ci.draw_colored_polygon(circle_pts(h, 22, 0.62, 0.42, Vector2(0, 0.3 * h)), col.darkened(0.18))
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(circle_pts(h, 10, 0.07, 0.11, Vector2(float(s) * 0.18 * h, 0.2 * h)), dark)
	ci.draw_line(Vector2(-0.12 * h, 0.48 * h), Vector2(0, 0.42 * h), dark, 2.0, true)
	ci.draw_line(Vector2(0.12 * h, 0.48 * h), Vector2(0, 0.42 * h), dark, 2.0, true)
	var acc := String(td["acc"])
	if acc != "glasses":
		for s in [-1.0, 1.0]:
			ci.draw_circle(Vector2(float(s) * 0.42 * h, -0.15 * h), 0.09 * h, dark)
			ci.draw_circle(Vector2(float(s) * 0.42 * h - 0.03 * h, -0.18 * h), 0.03 * h, Color.WHITE)
	blush(ci, h, 0.08, 0.66)
	match acc:
		"leaf":
			ci.draw_colored_polygon(circle_pts(h, 16, 0.32, 0.13, Vector2(0.05 * h, -0.95 * h), -0.4), Color("5cc24a"))
			ci.draw_line(Vector2(-0.2 * h, -0.84 * h), Vector2(0.3 * h, -1.06 * h), Color("2f7d22"), 2.0, true)
		"flower":
			var c := Vector2(0.45 * h, -0.85 * h)
			for i in 5:
				var a := TAU * float(i) / 5.0
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * 0.15 * h, 0.12 * h, Color("ff8fc7"))
			ci.draw_circle(c, 0.09 * h, Color("ffd23a"))
		"yuzu":
			ci.draw_circle(Vector2(0, -0.98 * h), 0.3 * h, Color("ffa51f"))
			ci.draw_circle(Vector2(-0.1 * h, -1.07 * h), 0.07 * h, Color(1, 1, 1, 0.5))
			ci.draw_colored_polygon(circle_pts(h, 12, 0.16, 0.07, Vector2(0.14 * h, -1.3 * h), -0.5), Color("4caf3a"))
		"duck":
			ci.draw_colored_polygon(circle_pts(h, 18, 0.34, 0.2, Vector2(0, -0.98 * h)), Color("ffd93b"))
			ci.draw_circle(Vector2(0.2 * h, -1.2 * h), 0.15 * h, Color("ffd93b"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0.32, -1.24) * h, Vector2(0.5, -1.18) * h, Vector2(0.32, -1.13) * h]), Color("ff8c1a"))
			ci.draw_circle(Vector2(0.24 * h, -1.24 * h), 0.03 * h, dark)
		"bow":
			var bc := Color("ff4d8d")
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -0.9) * h, Vector2(-0.38, -1.12) * h, Vector2(-0.38, -0.7) * h]), bc)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -0.9) * h, Vector2(0.38, -1.12) * h, Vector2(0.38, -0.7) * h]), bc)
			ci.draw_circle(Vector2(0, -0.9 * h), 0.09 * h, bc.lightened(0.3))
		"glasses":
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(circle_pts(h, 16, 0.22, 0.15, Vector2(float(s) * 0.4 * h, -0.15 * h)), Color(0.05, 0.05, 0.08))
				ci.draw_line(Vector2(float(s) * 0.48 * h, -0.22 * h), Vector2(float(s) * 0.36 * h, -0.1 * h), Color(1, 1, 1, 0.4), 2.0, true)
			ci.draw_line(Vector2(-0.18 * h, -0.17 * h), Vector2(0.18 * h, -0.17 * h), Color(0.05, 0.05, 0.08), 3.0, true)
		"crown":
			var cr := PackedVector2Array([Vector2(-0.45, -0.75) * h, Vector2(-0.5, -1.25) * h, Vector2(-0.22, -1.0) * h, Vector2(0, -1.35) * h,
				Vector2(0.22, -1.0) * h, Vector2(0.5, -1.25) * h, Vector2(0.45, -0.75) * h])
			ci.draw_colored_polygon(cr, Color("ffd23a"))
			ci.draw_polyline(closed(cr), Color("b8860b"), 2.0, true)
			ci.draw_circle(Vector2(0, -0.88 * h), 0.07 * h, Color("ff2f5f"))


# ---------------------------------------------------------------- planets

func draw_planet(ci: CanvasItem, td: Dictionary, r: float, t: float) -> void:
	var col: Color = td["color"]
	var col2: Color = td["color2"]
	var kind := String(td["kind"])
	match kind:
		"dust":
			glow(ci, r, col, 2.0)
			ci.draw_circle(Vector2.ZERO, r * 0.95, Color(col.r, col.g, col.b, 0.25))
			for i in 12:
				var a := float(i) * 2.4 + t * 0.5
				var d := r * (0.2 + 0.06 * float(i % 6) + 0.15 * float(i % 2))
				ci.draw_circle(Vector2(cos(a), sin(a)) * d, r * (0.08 + 0.03 * float(i % 3)), col2)
			return
		"sun":
			glow(ci, r, col, 2.2)
			for i in 12:
				var a := TAU * float(i) / 12.0 + t * 0.3
				ci.draw_line(Vector2(cos(a), sin(a)) * r * 0.95, Vector2(cos(a), sin(a)) * r * 1.22, Color(1.0, 0.8, 0.2, 0.7), r * 0.08, true)
			ci.draw_circle(Vector2.ZERO, r, col)
			ci.draw_circle(Vector2.ZERO, r * 0.72, col.lightened(0.25))
			ci.draw_circle(Vector2(-r * 0.2, -r * 0.2), r * 0.35, Color(col2.r, col2.g, col2.b, 0.6))
			return
		"asteroid":
			glow(ci, r, col, 0.6)
			var pts := PackedVector2Array()
			for i in 9:
				var a := TAU * float(i) / 9.0
				pts.append(Vector2(cos(a), sin(a)) * r * float(stone_shape[(i + 3) % 9]))
			ci.draw_colored_polygon(pts, col)
			for p in [Vector2(-0.3, -0.2), Vector2(0.3, 0.25), Vector2(0.1, -0.45)]:
				ci.draw_circle(p * r, r * 0.15, col2)
			return
	glow(ci, r, col, 1.0)
	if kind == "saturn":
		ci.draw_polyline(closed(circle_pts(r * 1.32, 40, 1.0, 0.3, Vector2.ZERO, -0.3)), col2.lightened(0.2), r * 0.1, true)
	ci.draw_circle(Vector2.ZERO, r, col)
	match kind:
		"moon":
			for p in [Vector2(-0.35, -0.2), Vector2(0.3, 0.3), Vector2(0.25, -0.45), Vector2(-0.2, 0.5)]:
				ci.draw_circle(p * r, r * 0.16, col2)
		"mars":
			band(ci, r, -r * 0.1, r * 0.15, col2)
			band(ci, r, -r * 0.98, -r * 0.8, Color(1, 1, 1, 0.8))
			ci.draw_circle(Vector2(0.35 * r, 0.45 * r), r * 0.12, col2)
		"earth":
			for p in [Vector2(-0.35, -0.25), Vector2(-0.5, 0.1), Vector2(0.3, 0.3), Vector2(0.45, 0.05), Vector2(0.1, -0.55)]:
				ci.draw_circle(p * r, r * 0.22, col2)
			band(ci, r, -r * 0.05, r * 0.05, Color(1, 1, 1, 0.45))
		"neptune":
			band(ci, r, -r * 0.5, -r * 0.3, col2)
			band(ci, r, r * 0.15, r * 0.3, col2)
		"saturn":
			band(ci, r, -r * 0.45, -r * 0.25, col2)
			band(ci, r, r * 0.1, r * 0.25, col2)
			var front := PackedVector2Array()
			for i in 21:
				var a := lerpf(0.0, PI, float(i) / 20.0)
				front.append(Vector2(cos(a) * r * 1.32, sin(a) * r * 1.32 * 0.3).rotated(-0.3))
			ci.draw_polyline(front, col2.lightened(0.2), r * 0.1, true)
	ci.draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color(1, 1, 1, 0.12))


# ---------------------------------------------------------------- specials

func draw_stone(ci: CanvasItem, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var a := TAU * float(i) / 9.0
		pts.append(Vector2(cos(a), sin(a)) * r * float(stone_shape[i]))
	ci.draw_colored_polygon(pts, Color("5d5d66"))
	ci.draw_polyline(closed(pts), Color("9a9aa6"), 2.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-0.4, -0.5) * r, Vector2(-0.1, -0.1) * r, Vector2(-0.25, 0.35) * r]), Color(0.2, 0.2, 0.24), 2.0, true)
	ci.draw_line(Vector2(-0.1, -0.1) * r, Vector2(0.4, 0.05) * r, Color(0.2, 0.2, 0.24), 2.0, true)


func draw_bomb(ci: CanvasItem, r: float, t: float) -> void:
	glow(ci, r, Color("ff5a1f"), 0.8 + 0.6 * absf(sin(t * 6.0)))
	ci.draw_circle(Vector2.ZERO, r, Color("1b1b22"))
	ci.draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.25))
	ci.draw_rect(Rect2(-r * 0.22, -r * 1.1, r * 0.44, r * 0.3), Color("55555f"))
	ci.draw_line(Vector2(0, -r * 1.05), Vector2(r * 0.35, -r * 1.35), Color("c8a46a"), 3.0, true)
	var s := 0.6 + 0.4 * sin(t * 25.0)
	ci.draw_circle(Vector2(r * 0.38, -r * 1.38), r * 0.18 * s + 2.0, Color("ffdd55"))
	ci.draw_circle(Vector2(r * 0.38, -r * 1.38), r * 0.09 * s + 1.0, Color.WHITE)


func draw_rainbow(ci: CanvasItem, r: float, t: float) -> void:
	glow(ci, r, Color.WHITE, 1.3)
	var n := 6
	for i in n:
		var a0 := t * 1.5 + TAU * float(i) / float(n)
		var a1 := a0 + TAU / float(n)
		var pts := PackedVector2Array([Vector2.ZERO])
		for j in 7:
			var a := lerpf(a0, a1, float(j) / 6.0)
			pts.append(Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(pts, Color.from_hsv(float(i) / float(n), 0.75, 1.0))
	ci.draw_circle(Vector2.ZERO, r * 0.42, Color.WHITE)
	ci.draw_colored_polygon(star_pts(r * 0.34), Color("ffd23a"))

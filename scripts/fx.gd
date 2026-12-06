extends Node2D
## Particles, rings and floating text.

var parts: Array = []
var rings: Array = []
var texts: Array = []
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	z_index = 20


func burst(p: Vector2, col: Color, r: float, n: int = 14) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(60.0, 240.0) * (0.7 + r / 80.0)
		var life := randf_range(0.35, 0.8)
		parts.append({"p": p + Vector2(cos(a), sin(a)) * r * 0.5, "v": Vector2(cos(a), sin(a)) * sp,
			"life": life, "max": life, "c": col, "s": randf_range(2.0, 5.5)})
	rings.append({"p": p, "r": r * 0.5, "to": r * 1.7, "life": 0.35, "max": 0.35, "c": col})


func ring(p: Vector2, r: float, col: Color) -> void:
	rings.append({"p": p, "r": r * 0.2, "to": r, "life": 0.45, "max": 0.45, "c": col})


func float_text(p: Vector2, txt: String, col: Color, fs: int = 26) -> void:
	texts.append({"p": p, "txt": txt, "c": col, "fs": fs, "life": 1.0, "max": 1.0})


func _process(delta: float) -> void:
	for q in parts:
		q["life"] -= delta
		q["p"] += q["v"] * delta
		q["v"] = q["v"] * 0.93 + Vector2(0, 320.0 * delta)
	for q in rings:
		q["life"] -= delta
	for q in texts:
		q["life"] -= delta
		q["p"] += Vector2(0, -60.0 * delta)
	parts = parts.filter(func(q): return q["life"] > 0.0)
	rings = rings.filter(func(q): return q["life"] > 0.0)
	texts = texts.filter(func(q): return q["life"] > 0.0)
	queue_redraw()


func _draw() -> void:
	for q in parts:
		var f: float = q["life"] / q["max"]
		var c: Color = q["c"]
		c.a = f
		draw_circle(q["p"], float(q["s"]) * (0.5 + f * 0.5), c)
	for q in rings:
		var f: float = q["life"] / q["max"]
		var rr: float = lerpf(float(q["to"]), float(q["r"]), f)
		var c: Color = q["c"]
		c.a = f * 0.8
		draw_arc(q["p"], rr, 0.0, TAU, 40, c, 4.0 * f + 1.0, true)
	for q in texts:
		var f: float = q["life"] / q["max"]
		var c: Color = q["c"]
		c.a = minf(1.0, f * 1.5)
		var fs: int = q["fs"]
		var w := 500.0
		var pos: Vector2 = q["p"] - Vector2(w * 0.5, 0)
		draw_string_outline(font, pos, q["txt"], HORIZONTAL_ALIGNMENT_CENTER, w, fs, 6, Color(0, 0, 0, c.a * 0.8))
		draw_string(font, pos, q["txt"], HORIZONTAL_ALIGNMENT_CENTER, w, fs, c)

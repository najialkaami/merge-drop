extends Node2D
## Gradient background with twinkling stars.

var top := Color("0b0716")
var bottom := Color.BLACK
var tint := Color("c9b8ff")
var stars: Array = []
var t := 0.0


func _ready() -> void:
	z_index = -50
	for i in 70:
		stars.append({"x": randf(), "y": randf(), "r": randf_range(0.8, 2.2), "sp": randf_range(0.5, 2.0), "ph": randf() * TAU})


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var s := get_viewport_rect().size
	draw_polygon(PackedVector2Array([Vector2(-50, -50), Vector2(s.x + 50, -50), Vector2(s.x + 50, s.y + 50), Vector2(-50, s.y + 50)]),
		PackedColorArray([top, top, bottom, bottom]))
	if Themes.glow_tex:
		for i in 4:
			var fi := float(i)
			var p := Vector2(s.x * (0.2 + 0.6 * fmod(fi * 0.37 + 0.1, 1.0)) + sin(t * 0.07 + fi * 2.0) * s.x * 0.15,
				s.y * (0.15 + 0.23 * fi) + cos(t * 0.05 + fi) * s.y * 0.05)
			var rr := s.x * (0.55 + 0.15 * sin(t * 0.1 + fi))
			var c := tint.lerp(Color.from_hsv(fmod(tint.h + 0.12 * fi, 1.0), 0.6, 0.8), 0.4)
			c.a = 0.09
			draw_texture_rect(Themes.glow_tex, Rect2(p - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, c)
	for st in stars:
		var a := 0.15 + 0.5 * absf(sin(t * float(st["sp"]) + float(st["ph"])))
		draw_circle(Vector2(float(st["x"]) * s.x, float(st["y"]) * s.y), float(st["r"]), Color(1, 1, 1, a))

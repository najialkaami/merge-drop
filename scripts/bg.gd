extends Node2D
## Gradient background with twinkling stars.

var top := Color("0b0716")
var bottom := Color.BLACK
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
	for st in stars:
		var a := 0.15 + 0.5 * absf(sin(t * float(st["sp"]) + float(st["ph"])))
		draw_circle(Vector2(float(st["x"]) * s.x, float(st["y"]) * s.y), float(st["r"]), Color(1, 1, 1, a))

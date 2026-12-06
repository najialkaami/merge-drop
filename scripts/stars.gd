extends Control
## Row of 3 stars.

var count := 0
var total := 3


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var r: float = minf(size.y * 0.45, size.x / (float(total) * 2.4))
	var gap := r * 2.3
	var start := size.x * 0.5 - gap * float(total - 1) * 0.5
	for i in total:
		var pts := Themes.star_pts(r)
		var c := Vector2(start + gap * float(i), size.y * 0.5)
		var col := Color("ffd23a") if i < count else Color(0.25, 0.25, 0.32)
		draw_colored_polygon(Themes.scaled(pts, 1.0, c), col)

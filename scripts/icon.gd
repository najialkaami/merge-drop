extends Control
## Draws one item (for NEXT preview, evolution strip, menus).

var theme_d: Dictionary = {}
var tier := 0
var kind := "normal"
var dim := false
var mark := false
var secret_hidden := false
var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if theme_d.is_empty():
		return
	var r: float = minf(size.x, size.y) * 0.4
	var c := size * 0.5
	if mark:
		draw_circle(c, r * 1.25, Color(1.0, 0.82, 0.23, 0.35))
	if secret_hidden:
		draw_circle(c, r, Color(0.15, 0.12, 0.25, 0.9))
		draw_arc(c, r, 0.0, TAU, 32, Color(1, 1, 1, 0.4), 2.0, true)
		draw_string(ThemeDB.fallback_font, c + Vector2(-r, r * 0.4), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 1.2), Color(1, 1, 1, 0.75))
		return
	draw_set_transform(c, 0.0, Vector2.ONE)
	Themes.draw_item(self, theme_d, tier, kind, r, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dim:
		draw_circle(c, r * 1.2, Color(0.0, 0.0, 0.0, 0.72))

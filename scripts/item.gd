extends RigidBody2D
## One droppable/mergeable item.

var tier := 0
var kind := "normal"   # normal, stone, bomb, rainbow
var radius := 20.0
var theme_d: Dictionary = {}
var game = null
var merging := false
var age := 0.0
var spawn_scale := 1.0
var anim_t := 0.0


func setup(t: int, k: String, r: float, th: Dictionary, g) -> void:
	tier = t
	kind = k
	radius = r
	theme_d = th
	game = g
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = r
	cs.shape = sh
	add_child(cs)
	contact_monitor = true
	max_contacts_reported = 8
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.08
	pm.friction = 0.45
	physics_material_override = pm
	mass = 0.5 + r * r / 600.0
	if kind == "stone":
		mass *= 2.0
	angular_damp = 1.5
	anim_t = randf() * 10.0
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	age += delta
	anim_t += delta
	if spawn_scale < 1.0:
		spawn_scale = minf(1.0, spawn_scale + delta * 5.0)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if game != null and not merging:
		game.on_contact(self, body)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(spawn_scale, spawn_scale))
	Themes.draw_item(self, theme_d, tier, kind, radius, anim_t)

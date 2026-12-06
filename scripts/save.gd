extends Node
## Stars per level and best endless scores, stored in user://save.json

const PATH := "user://save.json"
var data: Dictionary = {"stars": {}, "best": {}}


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		data = parsed
	if not data.has("stars"):
		data["stars"] = {}
	if not data.has("best"):
		data["best"] = {}


func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func get_stars(w: int, i: int) -> int:
	var s: Dictionary = data["stars"]
	return int(s.get("%d-%d" % [w, i], 0))


func set_stars(w: int, i: int, n: int) -> void:
	if n > get_stars(w, i):
		data["stars"]["%d-%d" % [w, i]] = n
		save_data()


func world_unlocked(w: int) -> bool:
	return w == 0 or get_stars(w - 1, Levels.PER_WORLD - 1) > 0


func level_unlocked(w: int, i: int) -> bool:
	if not world_unlocked(w):
		return false
	return i == 0 or get_stars(w, i - 1) > 0


func world_stars(w: int) -> int:
	var total := 0
	for i in Levels.PER_WORLD:
		total += get_stars(w, i)
	return total


func get_best(id: String) -> int:
	var b: Dictionary = data["best"]
	return int(b.get(id, 0))


func set_best(id: String, v: int) -> void:
	data["best"][id] = v
	save_data()

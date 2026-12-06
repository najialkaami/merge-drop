extends Node
## Progress, coins, power-ups, album, daily challenge and daily missions.
## Stored in user://save.json

signal toast(text: String)

const PATH := "user://save.json"
const PRICES := {"shake": 50, "swap": 30, "bomb": 80, "undo": 60}
const MISSION_POOL := [
	{"id": "merge150", "text": "Merge 150 times", "type": "merge", "target": 150, "reward": 60},
	{"id": "merge300", "text": "Merge 300 times", "type": "merge", "target": 300, "reward": 100},
	{"id": "tier6x3", "text": "Make 3 items of level 7+", "type": "tier", "min": 6, "target": 3, "reward": 80},
	{"id": "tier7", "text": "Make a top item (level 8)", "type": "tier", "min": 7, "target": 1, "reward": 120},
	{"id": "combo5", "text": "Reach COMBO x5", "type": "combo", "target": 5, "reward": 70},
	{"id": "score5k", "text": "Score 5000 in one game", "type": "score", "target": 5000, "reward": 70},
	{"id": "score12k", "text": "Score 12000 in one game", "type": "score", "target": 12000, "reward": 120},
	{"id": "fever2", "text": "Trigger FEVER 2 times", "type": "fever", "target": 2, "reward": 80},
	{"id": "power3", "text": "Use 3 power-ups", "type": "power", "target": 3, "reward": 50},
	{"id": "secret", "text": "Discover a secret item", "type": "secret", "target": 1, "reward": 200},
]

var data: Dictionary = {}


func _ready() -> void:
	load_data()


func defaults() -> Dictionary:
	return {
		"stars": {}, "best": {}, "coins": 100,
		"powers": {"shake": 2, "swap": 2, "bomb": 2, "undo": 2},
		"seen": {}, "album_reward": {},
		"daily": {"last": "", "streak": 0},
		"missions": {"date": "", "ids": [], "prog": {}, "done": []},
	}


func load_data() -> void:
	data = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for key in parsed.keys():
					data[key] = parsed[key]
	var d := defaults()
	for key in d.keys():
		if not data.has(key):
			data[key] = d[key]
	for p in PRICES.keys():
		if not data["powers"].has(p):
			data["powers"][p] = 0


func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func today() -> String:
	return Time.get_date_string_from_system()


func yesterday() -> String:
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)


# ---------------------------------------------------------------- levels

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


func get_best(key: String) -> int:
	var b: Dictionary = data["best"]
	return int(b.get(key, 0))


func set_best(key: String, v: int) -> void:
	data["best"][key] = v
	save_data()


# ---------------------------------------------------------------- coins & powers

func coins() -> int:
	return int(data["coins"])


func add_coins(n: int) -> void:
	if n <= 0:
		return
	data["coins"] = coins() + n
	save_data()


func power_count(p: String) -> int:
	return int(data["powers"].get(p, 0))


func take_power(p: String) -> bool:
	if power_count(p) > 0:
		data["powers"][p] = power_count(p) - 1
		save_data()
		return true
	var price := int(PRICES.get(p, 999))
	if coins() >= price:
		data["coins"] = coins() - price
		save_data()
		return true
	return false


# ---------------------------------------------------------------- album

func is_seen(id: String, tier: int) -> bool:
	var seen: Dictionary = data["seen"]
	if not seen.has(id):
		return false
	return float(tier) in seen[id] or tier in seen[id]


func seen_count(id: String) -> int:
	var seen: Dictionary = data["seen"]
	return (seen[id] as Array).size() if seen.has(id) else 0


func discover(id: String, tier: int) -> bool:
	if is_seen(id, tier):
		return false
	if not data["seen"].has(id):
		data["seen"][id] = []
	data["seen"][id].append(tier)
	if seen_count(id) >= Themes.MAX_TIER + 1 and not data["album_reward"].has(id):
		data["album_reward"][id] = true
		data["coins"] = coins() + 250
		toast.emit("Album complete! +250 coins")
	save_data()
	return true


# ---------------------------------------------------------------- daily challenge

func daily_done_today() -> bool:
	return String(data["daily"]["last"]) == today()


func daily_streak() -> int:
	var d: Dictionary = data["daily"]
	var last := String(d["last"])
	if last == today() or last == yesterday():
		return int(d["streak"])
	return 0


func complete_daily() -> int:
	if daily_done_today():
		return 0
	var d: Dictionary = data["daily"]
	var streak := int(d["streak"]) + 1 if String(d["last"]) == yesterday() else 1
	d["streak"] = streak
	d["last"] = today()
	var reward := 100 + 20 * mini(streak, 10)
	data["coins"] = coins() + reward
	save_data()
	return reward


# ---------------------------------------------------------------- missions

func ensure_missions() -> void:
	var m: Dictionary = data["missions"]
	if String(m.get("date", "")) == today() and (m["ids"] as Array).size() == 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today() + "missions")
	var pool: Array = []
	for i in MISSION_POOL.size():
		pool.append(i)
	var ids: Array = []
	while ids.size() < 3:
		var k := rng.randi() % pool.size()
		ids.append(String(MISSION_POOL[pool[k]]["id"]))
		pool.remove_at(k)
	data["missions"] = {"date": today(), "ids": ids, "prog": {}, "done": []}
	save_data()


func mission_def(id: String) -> Dictionary:
	for m in MISSION_POOL:
		if String(m["id"]) == id:
			return m
	return {}


func todays_missions() -> Array:
	ensure_missions()
	var out: Array = []
	var m: Dictionary = data["missions"]
	for id in m["ids"]:
		var d := mission_def(String(id))
		if d.is_empty():
			continue
		out.append({"text": d["text"], "target": int(d["target"]), "reward": int(d["reward"]),
			"prog": mini(int(m["prog"].get(id, 0)), int(d["target"])), "done": id in m["done"]})
	return out


func event(kind: String, value: int = 1) -> void:
	ensure_missions()
	var m: Dictionary = data["missions"]
	var changed := false
	for id in m["ids"]:
		if id in m["done"]:
			continue
		var d := mission_def(String(id))
		if d.is_empty() or String(d["type"]) != kind:
			continue
		var cur := int(m["prog"].get(id, 0))
		match kind:
			"combo", "score":
				cur = maxi(cur, value)
			"tier":
				if value >= int(d["min"]):
					cur += 1
			_:
				cur += value
		m["prog"][id] = cur
		changed = true
		if cur >= int(d["target"]):
			m["done"].append(id)
			data["coins"] = coins() + int(d["reward"])
			toast.emit("Mission done! +%d coins" % int(d["reward"]))
	if changed and kind != "merge":
		save_data()


func flush() -> void:
	save_data()

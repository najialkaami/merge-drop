extends Node
## 5 worlds x 10 levels. Each world uses one theme and gets harder.

const PER_WORLD := 10
const WORLDS := 5


func get_level(w: int, i: int) -> Dictionary:
	var L := {
		"world": w, "index": i, "shape": "jar", "goal": "tier",
		"target_tier": 5, "target_count": 1, "target_score": 0,
		"drops": 0, "time": 0.0, "specials": {}, "pegs": false, "rotor": false,
	}
	var alt: Array = ["jar", "bowl", "funnel", "box", "flask"]
	var stone := 0.015 * float(w)
	match i:
		0:
			L["shape"] = "box"
			L["target_tier"] = 4
		1:
			L["shape"] = "jar"
			L["target_tier"] = 5
		2:
			L["shape"] = alt[(w + 1) % alt.size()]
			L["goal"] = "score"
			L["target_score"] = int(1500.0 * (1.0 + 0.25 * float(w)))
		3:
			L["shape"] = "jar"
			L["target_tier"] = 5
			L["drops"] = 45 - 3 * w
		4:
			L["shape"] = "bowl"
			L["goal"] = "score"
			L["target_score"] = int(2500.0 * (1.0 + 0.2 * float(w)))
			L["time"] = 100.0 - 5.0 * float(w)
		5:
			L["shape"] = "flask"
			L["target_tier"] = 6
			L["specials"] = {"stone": 0.04 + stone}
		6:
			L["shape"] = "funnel"
			L["target_tier"] = 5
			L["target_count"] = 2
			L["pegs"] = true
			L["specials"] = {"bomb": 0.04, "stone": 0.03 + stone}
		7:
			L["shape"] = "jar"
			L["target_tier"] = 6
			L["drops"] = 85 - 5 * w
			L["specials"] = {"rainbow": 0.05, "stone": 0.05 + stone}
		8:
			L["shape"] = "hourglass"
			L["target_tier"] = 6
			L["time"] = 170.0 - 8.0 * float(w)
			L["rotor"] = true
			L["specials"] = {"rainbow": 0.03, "stone": 0.03 + stone}
		9:
			L["shape"] = "flask" if w % 2 == 0 else "bowl"
			L["target_tier"] = 7
			L["specials"] = {"stone": 0.05 + stone, "bomb": 0.04, "rainbow": 0.04}
	return L


## A new challenge every day, the same for everyone on that date.
func daily_level(date: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(date + "daily")
	var shapes: Array = ["jar", "bowl", "funnel", "box", "flask", "hourglass"]
	var L := {
		"world": rng.randi() % WORLDS, "index": -1, "daily": true,
		"shape": shapes[rng.randi() % shapes.size()], "goal": "tier",
		"target_tier": 6, "target_count": 1, "target_score": 0,
		"drops": 0, "time": 0.0, "pegs": false, "rotor": false,
		"specials": {"stone": rng.randf_range(0.02, 0.06), "bomb": 0.03, "rainbow": 0.03},
	}
	match rng.randi() % 4:
		0:
			L["target_tier"] = 7
		1:
			L["goal"] = "score"
			L["target_score"] = 6000 + 500 * (rng.randi() % 10)
			L["time"] = 150.0
		2:
			L["target_tier"] = 6
			L["drops"] = 60
		3:
			L["target_tier"] = 5
			L["target_count"] = 3
			L["rotor"] = rng.randf() < 0.5
	return L

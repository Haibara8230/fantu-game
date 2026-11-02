extends RefCounted
## 难度 (docs/MCS_ROADMAP_20261028.md, batch 7, after 觅长生's five levels): chosen at the opening apart
## from the 起点 (the talent points, opening.gd), fixed for the journey, it only touches duels — how hard
## foes strike (`foe_damage`) and how much they take (`foe_hp`; the 天劫's bolts are not more, only
## heavier), qi drawn each turn (`draw`) and at the opening (`opening`). player.difficulty holds its id;
## journeys from before it are 普通. Data: data/opening.json `challenges`.

static func levels(content) -> Array:
	return content.opening_data.challenges

## The default level's id (普通).
static func default_id(content) -> String:
	for entry: Dictionary in levels(content):
		if bool(entry.get("default", false)):
			return str(entry.id)
	return str(levels(content)[0].id)

static func level(content, id: String) -> Dictionary:
	for entry: Dictionary in levels(content):
		if str(entry.id) == id:
			return entry
	return {}

## The level of this journey.
static func current(s) -> Dictionary:
	var held := level(s.content, str(s.player.get("difficulty", "")))
	return held if not held.is_empty() else level(s.content, default_id(s.content))

static func foe_damage(s) -> float:
	return float(current(s).foe_damage)

static func foe_hp(s) -> float:
	return float(current(s).foe_hp)

static func draw(s) -> int:
	return int(current(s).draw)

static func opening(s) -> int:
	return int(current(s).opening)

## A foe's health at the start of a duel: scaled once (battle.scaled), the 天劫's bolts excepted.
static func scale_foe(s) -> void:
	if s.battle.is_empty() or bool(s.battle.get("scaled", false)) or bool(s.content.enemies.get(str(s.battle.get("enemy_id", "")), {}).get("tribulation", false)):
		return
	s.battle.scaled = true
	s.battle.hp = maxi(1, int(round(float(s.battle.hp) * foe_hp(s))))

static func valid_id(content, id: Variant) -> bool:
	return id is String and not level(content, id).is_empty()

static func valid_data(content) -> bool:
	var found: Variant = content.opening_data.get("challenges")
	if not found is Array or found.is_empty():
		return false
	var defaults := 0
	for entry: Variant in found:
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("name") is String or not entry.get("text") is String:
			return false
		for key: String in ["foe_damage", "foe_hp"]:
			if not (entry.get(key) is float or entry.get(key) is int) or float(entry[key]) <= 0.0 or float(entry[key]) > 5.0:
				return false
		for key: String in ["draw", "opening"]:
			if not (entry.get(key) is int or (entry.get(key) is float and is_equal_approx(entry[key], round(entry[key])))) or absi(int(entry[key])) > 3:
				return false
		defaults += 1 if bool(entry.get("default", false)) else 0
	return defaults == 1

extends RefCounted
## 择道 (docs/DUEL_REWORK_20261223.md 二.5): at the start of a journey the player takes up one of the
## 流派 (flows.gd, dust_flow.gd) their spirit roots can feed. Two of its arts are learned at once; the
## third comes to them by itself after `wins` duels won against worthy foes. The rest are bought or pieced
## together as before. player.path is the school's id ("" while none is chosen), player.path_wins the
## wins since; both optional in saves. Data: combat_flows.json flows.start.

static func data(content) -> Dictionary:
	return content.combat_flow_data.get("flows", {}).get("start", {})

static func path(s) -> String:
	return str(s.player.get("path", ""))

## The schools offered: those of the player's roots, in their order, then the ones that need none, `most` in all.
static func options(s) -> Array[String]:
	var found: Array[String] = []
	var schools: Dictionary = data(s.content).get("schools", {})
	for root: Variant in s.player.get("roots", []):
		for id: String in schools:
			if str(schools[id].get("root", "")) == str(root):
				found.append(id)
	found = found.slice(0, int(data(s.content).get("rooted", 3)))
	for id: String in schools:
		if str(schools[id].get("root", "")).is_empty() and found.size() < int(data(s.content).get("most", 4)):
			found.append(id)
	return found

static func open(s, id: String) -> bool:
	return path(s).is_empty() and id in options(s)

## Takes the school up: its first arts learned and ready.
static func take(s, id: String) -> String:
	if not open(s, id):
		return ""
	s.player["path"] = id
	s.player["path_wins"] = 0
	for art_id: String in data(s.content).schools[id].arts:
		_learn(s, art_id)
	s.refresh_realm_stats()
	return s.log_event("path_taken", {"path": str(data(s.content).schools[id].name)}, true)

static func _learn(s, art_id: String) -> void:
	if not art_id in s.player.learned:
		s.Dao.after_learning(s, s.content.technique(art_id))
		s.player.learned.append(art_id)
		s.Loadout.Layers.begin(s, art_id)
	if not art_id in s.player.arts and s.player.arts.size() < int(s.content.rules.art_slots):
		s.player.arts.append(art_id)

## The wins still wanting before the third art comes; 0 once it has, or without a path.
static func wins_left(s) -> int:
	if path(s).is_empty() or str(data(s.content).schools[path(s)].third) in s.player.learned:
		return 0
	return maxi(1, int(data(s.content).wins) - int(s.player.get("path_wins", 0)))

## A win over a worthy foe: the third art, once enough of them are behind the player.
static func after_win(s) -> String:
	if wins_left(s) == 0:
		return ""
	s.player["path_wins"] = int(s.player.get("path_wins", 0)) + 1
	if int(s.player.path_wins) < int(data(s.content).wins):
		return ""
	var third := str(data(s.content).schools[path(s)].third)
	_learn(s, third)
	s.refresh_realm_stats()
	return s.log_event("path_third", {"technique": third}, true)

## The saved path's fields, or null when malformed.
static func restored(content, saved: Dictionary) -> Variant:
	var id: Variant = saved.get("path", "")
	var wins: Variant = saved.get("path_wins", 0)
	if not id is String or (not id.is_empty() and not data(content).get("schools", {}).has(id)):
		return null
	if not (wins is int or wins is float) or float(wins) < 0.0 or float(wins) > 999.0 or float(wins) != floorf(float(wins)):
		return null
	return {"path": id, "path_wins": int(wins)}

## Whether the data hangs together: "" or what is wrong.
static func problem(content) -> String:
	var found := data(content)
	for key: String in ["wins", "most", "rooted"]:
		if not (found.get(key) is int or found.get(key) is float) or float(found[key]) < 1.0:
			return "flows.start.%s" % key
	if not found.get("schools") is Dictionary or found.schools.is_empty():
		return "flows.start.schools"
	for id: String in found.schools:
		var school: Dictionary = found.schools[id]
		var root := str(school.get("root", ""))
		if not school.get("name") is String or not school.get("text") is String or (not root.is_empty() and not content.technique_data.elements.has(root)):
			return "flows.start.schools." + id
		if not school.get("arts") is Array or school.arts.size() != 2:
			return "flows.start.schools.%s.arts" % id
		for art_id: Variant in school.arts + [school.get("third")]:
			if not art_id is String or str(content.technique(art_id).get("slot", "")) != "art":
				return "flows.start.schools.%s: %s" % [id, art_id]
	return ""

extends RefCounted
## 序章 (data/prologue.json): the dream before the journey. The player is, for one duel, whoever held the
## bridge the night the old city was sealed, with all of that person's arts; however it ends, they wake at
## the inn with their own few. The dream is played on a Session made for it: nothing of it is saved
## (save_restore.gd knows no "dream" duel) and the journey proper starts from a fresh new_game after it.
const Loadout = preload("res://scripts/core/loadout.gd")

static func data(content) -> Dictionary:
	return content.prologue_data

## The dream's person, standing where it happens, before the duel.
static func enter(s) -> void:
	var dream := data(s.content)
	s.new_game(str(dream.name), -1, dream.roots.duplicate(), "plain")
	s.pending_event = {}
	s.player.realm = int(dream.realm)
	s.player.stage = int(dream.stage)
	s.player.location = str(dream.location)
	s.player.layers = {}
	s.player.learned = dream.arts.duplicate()
	s.player.arts = dream.arts.duplicate()
	s.refresh_realm_stats()
	s.player.hp = s.player.max_hp
	s.player.qi = s.player.max_qi

static func fight(s) -> String:
	var text: String = s.Combat.begin_battle(s, str(data(s.content).foe), "dream")
	s.changed.emit()
	return text

static func dreaming(s) -> bool:
	return str(s.battle.get("context", "")) == "dream"

## The duel is over: nothing is won or lost by it, no days pass. `s.dream_won` tells which way it went.
static func over(s, won: bool) -> String:
	s.battle.clear()
	s.dream_won = won
	s.changed.emit()
	return ""

## Whether the data hangs together: "" or what is wrong.
static func problem(content) -> String:
	var dream := data(content)
	if not int(dream.get("realm", -1)) in range(content.realms.size()) or not int(dream.get("stage", -1)) in range(4):
		return "realm"
	if not dream.get("roots") is Array or dream.roots.is_empty() or dream.roots.any(func(root: Variant) -> bool: return not root in content.rules.spirit_roots.elements):
		return "roots"
	if not dream.get("arts") is Array or dream.arts.is_empty() or dream.arts.size() > int(content.rules.art_slots) or dream.arts.any(func(art_id: Variant) -> bool: return str(content.technique(str(art_id)).get("slot", "")) != "art"):
		return "arts"
	if not content.locations.has(dream.get("location", "")) or not content.enemies.has(dream.get("foe", "")) or not dream.get("hint") is String or not dream.get("name") is String:
		return "location"
	if not dream.get("before") is Array or dream.before.is_empty():
		return "before"
	for page: Variant in dream.before + [dream.get("won"), dream.get("lost"), dream.get("wake")]:
		if not page is Dictionary or not page.get("title") is String or not page.get("text") is String or not ResourceLoader.exists(str(page.get("art", ""))):
			return "page"
	return ""

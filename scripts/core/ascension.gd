extends RefCounted
## 飞升 (docs/GAME_OUTLINE.md 8.3, 22; docs/MCS_ROADMAP_20261028.md batch 6): at 化神 the player settles
## what becomes of 照川城's 阵枢 — one of three ways (`routes`: 修复重开, 替换旧阵, 自寻通路, each a world
## flag) — and the crossing at 白鹭渡 opens to them (ascension_open). There, at any stage of 化神, they
## may go into the 飞升天劫 early; struck down, they heal for a while (player.injury_until) and may try
## again. Weathered, the life ends in ascension (ended.route names the way). Whether the truth was made
## known is told with it (rules `truth`).
##
## 千年天劫 (batch 6): from the day 化神 is entered the 天劫 falls after `countdown_years`, but always
## `margin_years` before the lifespan ends; each 领域 unfolded brings it `domain_years` nearer; a 避劫丹
## (`delay`) puts it off, the heavier when it comes. Due, it falls wherever the player is (the scheduler,
## events.gd), and failing then is death; with no way settled it is weathered as 自寻通路.
##
## The 天劫 is fought in phases (`phases`, by route `route_phases`), health partly coming back between:
## 修复重开 draws on those who help (道侣, 结义, 弟子 and the world flags `helper_flags`), each lessening the
## bolts and enough of them sparing 劫云; 替换旧阵, with the 阵道 deep enough, turns 心魔劫 into 阵劫 whose
## bolts the 阵道 lessens; 自寻通路 begins with a trial against one's phantom, after which every 仙术 is a
## level deeper. player.deity: {"due": day, "delays": count} beside the 化神's own; player.ascending:
## {"route", "phases", "at", "forced"} while the 天劫 is under way. Operates on a Session; the terms live
## in data/world.json rules.ascension.
const Calendar = preload("res://scripts/core/calendar.gd")

static func rules(s) -> Dictionary:
	return s.content.rules.ascension

## The way the player settled on, or "" before the choice.
static func route(s) -> String:
	for route_id: String in rules(s).routes:
		if s.has_flag(str(rules(s).routes[route_id].flag)):
			return route_id
	return ""

## Whether the player is a 化神 (the top realm, its record kept).
static func deity(s) -> bool:
	return int(s.player.realm) >= s.content.realms.size() - 1 and not s.player.get("deity", {}).is_empty()

# --- 千年天劫: when it falls ------------------------------------------------------------------------

## The day the 天劫 falls, or -1 before 化神.
static func due(s) -> int:
	return int(s.player.get("deity", {}).get("due", -1)) if deity(s) else -1

## Sets the 天劫's day on entering 化神 (breakthrough.gd), and for a 化神 from before it (on loading).
static func start_countdown(s) -> void:
	if not deity(s) or s.player.deity.has("due"):
		return
	var latest: int = s.lifespan_end_day() - int(rules(s).margin_years) * Calendar.DAYS_PER_YEAR
	s.player.deity["due"] = maxi(int(s.world.day), mini(int(s.world.day) + int(rules(s).countdown_years) * Calendar.DAYS_PER_YEAR, latest))
	s.player.deity["delays"] = int(s.player.deity.get("delays", 0))

## A 领域 unfolded (combat.gd) brings the 天劫 nearer.
static func domain_used(s) -> String:
	if due(s) < 0:
		return ""
	s.player.deity.due = maxi(int(s.world.day), due(s) - int(rules(s).domain_years) * Calendar.DAYS_PER_YEAR)
	return s.log_event("tribulation_nearer", {"years": int(rules(s).domain_years)})

## How much heavier the 天劫 is for the 避劫丹 taken.
static func harm(s) -> float:
	return 1.0 + float(rules(s).delay.harm) * int(s.player.get("deity", {}).get("delays", 0))

## Why a 避劫丹 would be wasted now, or "".
static func delay_block(s) -> String:
	if not deity(s):
		return "唯有化神服之才推得动天劫。"
	if int(s.player.deity.get("delays", 0)) >= int(rules(s).delay.most):
		return "天劫已推了 %d 回，再推不动了。" % int(rules(s).delay.most)
	return ""

## A 避劫丹 taken (effect `tribulation_delay`): the 天劫 put off, the heavier.
static func delay(s) -> void:
	if not delay_block(s).is_empty():
		return
	s.player.deity.due = due(s) + int(rules(s).delay.years) * Calendar.DAYS_PER_YEAR
	s.player.deity.delays = int(s.player.deity.get("delays", 0)) + 1
	s.log_event("tribulation_delayed", {"years": int(rules(s).delay.years), "harm": int(round((harm(s) - 1.0) * 100.0))}, true)

## Due now (the scheduler, events.gd): the 天劫 falls where the player stands.
static func fall(s) -> String:
	if not deity(s) or not s.player.get("ascending", {}).is_empty():
		return ""
	var way := route(s) if not route(s).is_empty() else "self"
	return _begin(s, way, true)

# --- 三条通路: the phases ---------------------------------------------------------------------------

## Those who stand by the player for 修复重开: the living 道侣, 结义 and 弟子, and the world flags that
## bring others (守川司, 五宗). [names]
static func helpers(s) -> Array[String]:
	var names: Array[String] = []
	var companion := str(s.world.get("companion", ""))
	var people: Array = ([companion] if not companion.is_empty() else []) + s.world.get("sworn", []) + s.world.get("disciples", [])
	for person_id: Variant in people:
		if s.is_person(str(person_id)) and not s.People.confirm_death(s, str(person_id)):
			names.append(str(s.person(str(person_id)).get("name", person_id)))
	for flag: String in rules(s).helper_flags:
		if s.has_flag(flag):
			names.append({"shouchuan_joined": "守川司", "shouchuan_pact": "守川司", "wuzong_champion": "五宗"}.get(flag, flag))
	return names

## The phases of the 天劫 on a way, as they would be now: [phase id].
static func phases(s, way: String) -> Array[String]:
	var result: Array[String] = []
	for phase: String in rules(s).route_phases.get(way, rules(s).route_phases.self):
		result.append(phase)
	if way == "reopen" and helpers(s).size() >= int(rules(s).helpers.skip):
		result.erase(str(rules(s).helpers.skip_phase))
	if way == "replace" and s.Dao.stage_of(s, "array") >= int(rules(s).array_stage):
		var at := result.find("demon")
		if at >= 0:
			result[at] = "array"
	return result

## How much of each bolt reaches the player on a way, in a phase.
static func bolt_scale(s, way: String, phase: String) -> float:
	var scale := float(rules(s).phases[phase].get("scale", 1.0)) * harm(s)
	if way == "reopen":
		scale *= 1.0 - minf(float(rules(s).helpers.most), float(rules(s).helpers.cut) * helpers(s).size())
	if phase == "array":
		scale *= 1.0 - float(rules(s).array_cut) * s.Dao.stage_of(s, "array")
	return scale

## What the way taken has made ready and what it lacks, in words: [line].
static func readiness(s, way: String) -> Array[String]:
	var lines: Array[String] = []
	var names: Array[String] = []
	for phase: String in phases(s, way):
		names.append(str(rules(s).phases[phase].name))
	lines.append("劫数：%s。" % " → ".join(names))
	match way:
		"reopen":
			var standing := helpers(s)
			lines.append("相助：%s（每一方劫雷减 %d%%，满 %d 方免去劫云）。" % ["、".join(standing) if not standing.is_empty() else "还没有人", int(round(float(rules(s).helpers.cut) * 100.0)), int(rules(s).helpers.skip)])
		"replace":
			var stage: int = s.Dao.stage_of(s, "array")
			lines.append("阵道：%s（到%s可把心魔劫换成阵劫，每级阵道劫雷减 %d%%）。" % [str(s.content.dao_data.stages[stage - 1].name) if stage > 0 else "未入门", str(s.content.dao_data.stages[int(rules(s).array_stage) - 1].name), int(round(float(rules(s).array_cut) * 100.0))])
		_:
			lines.append("自寻：先与己身幻象一斗，过了仙术各升一层；没有外援可借。")
	if int(s.player.get("deity", {}).get("delays", 0)) > 0:
		lines.append("服过 %d 颗避劫丹，天劫重 %d%%。" % [int(s.player.deity.delays), int(round((harm(s) - 1.0) * 100.0))])
	return lines

# --- The crossing -----------------------------------------------------------------------------------

## Why the player cannot ascend at the crossing now, or "".
static func block(s) -> String:
	var top: int = s.content.realms.size() - 1
	if int(s.player.realm) < top:
		return "唯有%s方能踏上天河渡桥。" % s.content.realm(top).name
	if route(s).is_empty():
		return "照川城的阵枢还没有定下怎么处理，天河没有为你打开的路。"
	if s.Breakthrough.injured(s):
		return "上回渡劫的伤还没有好。"
	return ""

## Steps onto the crossing: the 飞升天劫 comes down, early.
static func attempt(s) -> String:
	var reason := block(s)
	if not reason.is_empty():
		return reason
	return _begin(s, route(s), false)

static func _begin(s, way: String, forced: bool) -> String:
	s.player["ascending"] = {"route": way, "phases": phases(s, way), "at": 0, "forced": forced}
	var text: String = s.log_event("tribulation_falls" if forced else "ascension_trial", {"route": way}, true)
	return text + " " + _phase(s)

## Begins the phase under way: a fight against bolts, 心魔, or one's phantom.
static func _phase(s) -> String:
	var held: Dictionary = s.player.ascending
	var phase := str(held.phases[int(held.at)])
	var rule: Dictionary = rules(s).phases[phase]
	if str(rule.kind) == "bolts":
		s.Combat.begin_tribulation(s, str(rules(s).tribulation))
		s.battle.bolt_scale = bolt_scale(s, str(held.route), phase)
	else:
		s.Combat.begin_demon(s)
		s.battle.foe.name = "己身幻象" if str(rule.kind) == "phantom" else "心魔"
		for key: String in ["damage_min", "damage_max"]:
			s.battle.foe[key] = maxi(1, int(round(float(s.battle.foe[key]) * harm(s))))
	s.battle.ascension = str(held.route)
	s.battle.title = str(rule.name)
	# Due and fallen, failing is death: a 劫前 save as for a 死斗 (main.gd).
	if bool(held.forced):
		s.battle.deadly = true
	s.changed.emit()
	return s.log_event("tribulation_phase", {"phase": str(rule.name), "at": int(held.at) + 1, "of": held.phases.size()})

## A phase of the 天劫 is over (combat.gd): weathered, the next comes (health partly back; past 自寻's
## trial every 仙术 a level deeper), and the last ends the life in ascension; struck down, early it
## wounds, due it kills.
static func over(s, route_id: String, won: bool) -> String:
	var held: Dictionary = s.player.get("ascending", {"route": route_id, "phases": ["thunder"], "at": 0, "forced": false})
	if not won:
		s.player.erase("ascending")
		if bool(held.get("forced", false)):
			s.player.hp = 1
			s.ended = {"kind": "fallen", "day": int(s.world.day)}
			var fall_text: String = s.log_event("tribulation_fallen", {"age": s.age()}, true)
			s.changed.emit()
			return fall_text
		s.player["injury_until"] = int(s.world.day) + int(rules(s).injury_days)
		return s.finish(s.log_event("ascension_failed", {"days": int(rules(s).injury_days)}, true))
	var texts: Array[String] = []
	var passed := str(held.phases[int(held.at)])
	if passed == "trial":
		for key: String in s.Spells.keys(s):
			s.player.deity.spells[key] = mini(int(s.Spells.data(s).most), int(s.player.deity.spells[key]) + int(rules(s).self_raise))
		texts.append(s.log_event("trial_passed", {}))
	held.at = int(held.at) + 1
	if int(held.at) < held.phases.size():
		s.player.hp = mini(int(s.player.max_hp), int(s.player.hp) + int(round(float(s.player.max_hp) * float(rules(s).heal_between))))
		texts.append(_phase(s))
		return " ".join(texts)
	s.player.erase("ascending")
	s.ended = {"kind": "ascension", "day": int(s.world.day), "route": str(held.route)}
	texts.append(s.log_event("ascended", {"age": s.age(), "route": str(held.route)}, true))
	s.changed.emit()
	return " ".join(texts)

## The closing words of an ascension: the way taken, and whether the truth was told.
static func ending_text(s) -> String:
	var route_id := str(s.ended.get("route", ""))
	var words: Array[String] = []
	if rules(s).routes.has(route_id):
		words.append(str(rules(s).routes[route_id].ending))
	for flag: String in rules(s).truth:
		if s.has_flag(flag):
			words.append(str(rules(s).truth[flag]))
	return "".join(words)

# --- Saves ------------------------------------------------------------------------------------------

## Whether a saved 天劫 under way holds together (optional).
static func valid_ascending(content, held: Variant) -> bool:
	if not held is Dictionary:
		return false
	if held.is_empty():
		return true
	var phases: Variant = held.get("phases")
	if not content.rules.ascension.routes.has(str(held.get("route", ""))) or not phases is Array or phases.is_empty() or phases.any(func(phase: Variant) -> bool: return not content.rules.ascension.phases.has(str(phase))):
		return false
	var at: Variant = held.get("at")
	return (at is int or (at is float and is_equal_approx(at, round(at)))) and int(at) >= 0 and int(at) < phases.size() and held.get("forced") is bool

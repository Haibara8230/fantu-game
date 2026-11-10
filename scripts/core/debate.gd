extends RefCounted
## 论道 (batch 4), after Mi Chang Sheng's: 灵感 grows with the days and is spent on a debate; whom to
## debate on which 道 is chosen from what both sides know (道境); the debate itself is a short game of
## cards played alone against the other's topics. Rules only: data in dao.json `inspiration` and
## `debate`, the page in debate_view.gd. The game under way lives in `s.lundao` and is never saved —
## a debate is only reckoned when it ends.
const Calendar = preload("res://scripts/core/calendar.gd")
const Events = preload("res://scripts/core/events.gd")
const Lives = preload("res://scripts/core/lives.gd")
const Talents = preload("res://scripts/core/talents.gd")
const ELDER := "elder:"
const MILLI := 1000

static func rules(content) -> Dictionary:
	return content.dao_data.debate

# --- 灵感 -------------------------------------------------------------------------------------------

## 灵感 in whole points (held in thousandths, so that growth by the day is exact).
static func inspiration(s) -> int:
	return held(s) / MILLI

static func held(s) -> int:
	return int(s.Dao.state(s).get("inspiration", int(s.content.dao_data.inspiration.start) * MILLI))

## Grows 灵感 over `days`: `per_month`, faster with 悟性 by (100 + 悟性) / 100, up to `most`.
static func grow(s, days: int) -> void:
	if days <= 0 or s.player.is_empty():
		return
	var rule: Dictionary = s.content.dao_data.inspiration
	var most := int(rule.most) * MILLI
	var now := held(s)
	if now >= most:
		return
	var gained := days * int(rule.per_month) * MILLI * (100 + int(s.Elixirs.wit(s))) / (100 * Calendar.DAYS_PER_MONTH)
	s.Dao.ensure(s).inspiration = mini(most, now + gained)

## How much a debate brings for the 灵感 held: 灵感 ÷ `full`, at most `most_scale`.
static func scale_for(content, points: int) -> float:
	var rule: Dictionary = content.dao_data.inspiration
	return minf(float(rule.most_scale), float(points) / float(rule.full))

# --- Who knows which 道 ------------------------------------------------------------------------------

## An elder of a sect, visited by the well-known (data `debate.elders`), or {}.
static func elder(s, opponent_id: String) -> Dictionary:
	if not opponent_id.begins_with(ELDER):
		return {}
	return rules(s.content).elders.get(opponent_id.trim_prefix(ELDER), {})

static func name_of(s, opponent_id: String) -> String:
	var old := elder(s, opponent_id)
	if not old.is_empty():
		return "%s%s" % [s.Sect.name_of(s, opponent_id.trim_prefix(ELDER)), old.name]
	return str(s.person(opponent_id).get("name", ""))

## The 道 a sect teaches: its own (剑 for a sword sect), else its 五行, else 气.
static func sect_path(s, sect_id: String) -> String:
	var paths: Dictionary = s.content.dao_data.paths
	var own := str(s.content.sects.get(sect_id, {}).get("element", ""))
	if paths.has(own):
		return own
	var element := str(s.Sect.info(s, sect_id).get("element", ""))
	return element if paths.has(element) else "qi"

## Someone's 道境 by path (1..5), {} for one who knows none. Fixed by who they are, never saved:
## - an elder: as the data says;
## - a handwritten person: their data's `dao`, else the 道 of the sect named in their affiliation
##   (`known.main` above their realm) and 气 (`known.second`);
## - a generated person: the 道 of their first 心法 (`known.main` above their realm, one more for the
##   finest 资质, `known.aptitude`) and of their first art (`known.second`).
static func stages_of(s, opponent_id: String) -> Dictionary:
	var old := elder(s, opponent_id)
	if not old.is_empty():
		return old.dao.duplicate()
	var known: Dictionary = rules(s.content).known
	var someone: Dictionary = s.person(opponent_id)
	if someone.is_empty():
		return {}
	var result := {}
	if not someone.get("generated", false):
		if someone.has("dao"):
			return someone.dao.duplicate()
		var standing: Array = someone.get("standing", [])
		if standing.is_empty():
			return {}
		var sect_id := ""
		for id: String in s.Sect.sects(s):
			if str(someone.get("affiliation", "")).contains(s.Sect.name_of(s, id)):
				sect_id = id
		var realm := int(standing[0])
		_raise(result, sect_path(s, sect_id) if not sect_id.is_empty() else "qi", realm + int(known.main))
		_raise(result, "qi", realm + int(known.second))
		return result
	var realm := int(someone.realm)
	var life: Dictionary = s.life_by_id(opponent_id)
	var grade := Talents.aptitude(s.content, Talents.score(s.content, Talents.speed_score(s.content, int(life.speed)), life.talents + life.flaws))
	var main := realm + int(known.main) + int(known.aptitude[int(grade.index)])
	var methods: Array = someone.loadout.get("methods", [])
	var arts: Array = someone.loadout.get("arts", [])
	if not methods.is_empty():
		for path: String in s.Dao.paths_for(s.content.technique(str(methods[0]))):
			_raise(result, path, main)
	if not arts.is_empty():
		for path: String in s.Dao.paths_for(s.content.technique(str(arts[0]))):
			_raise(result, path, realm + int(known.second))
	return result

static func _raise(into: Dictionary, path: String, stage: int) -> void:
	into[path] = maxi(int(into.get(path, 0)), clampi(stage, 1, 5))

## What may be debated with someone: every 道 both know, each with the other's 道境 and the player's,
## how many topics (`topics.base` + mine − theirs, within `least`..`most`), the card each topic asks for
## (their 道境) and the 思绪 each topic brings at the 灵感 held.
static func topics(s, opponent_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var theirs := stages_of(s, opponent_id)
	var rule: Dictionary = rules(s.content)
	var scale := scale_for(s.content, inspiration(s))
	for path: String in s.content.dao_data.paths:
		var mine: int = s.Dao.stage_of(s, path)
		var their := int(theirs.get(path, 0))
		if mine < 1 or their < 1:
			continue
		var count := clampi(int(rule.topics.base) + mine - their, int(rule.topics.least), int(rule.topics.most))
		result.append({"path": path, "mine": mine, "theirs": their, "count": count, "need": their, "each": int(round(float(rule.topic_xp[their - 1]) * scale))})
	return result

# --- Whether it can be had ---------------------------------------------------------------------------

## Why a debate with someone cannot begin now, or "".
static func block(s, opponent_id: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	var rule: Dictionary = rules(s.content)
	var cooldown := int(rule.cooldown)
	var old := elder(s, opponent_id)
	if opponent_id.begins_with(ELDER):
		var sect_id := opponent_id.trim_prefix(ELDER)
		if old.is_empty():
			return "没有这位长老。"
		if str(s.Sect.info(s, sect_id).get("place", "")) != str(s.player.location):
			return "须到%s拜访。" % s.content.locations[str(s.Sect.info(s, sect_id).place)].name
		if s.Renown.value(s) < int(rule.elder_renown):
			return "名声到「%s」才见得到各宗长老。" % _renown_name(s, int(rule.elder_renown))
		cooldown = int(rule.elder_cooldown)
	else:
		if not s.is_person(opponent_id) or s.npc_location(opponent_id) != str(s.player.location):
			return "道友不在此地。"
		if s.favor(opponent_id) < int(rule.favor):
			return "尚不熟悉，难以坐而论道。"
	if stages_of(s, opponent_id).is_empty():
		return "此人不通道法。"
	var last := int(s.Dao.state(s).debates.get(opponent_id, -100000))
	if int(s.world.day) - last < cooldown:
		return "近期已论过道，%s后再来。" % Calendar.duration_text(last + cooldown - int(s.world.day))
	if inspiration(s) < int(s.content.dao_data.inspiration.least):
		return "灵感不足 %d（眼下 %d），过些时日再来。" % [int(s.content.dao_data.inspiration.least), inspiration(s)]
	if topics(s, opponent_id).is_empty():
		return "你们没有共同通晓的道（双方都须初窥门径）。"
	return ""

static func _renown_name(s, least: int) -> String:
	for entry: Dictionary in s.Renown.data(s).tiers:
		if int(entry.least) == least:
			return str(entry.name)
	return str(least)

## The elders the player could visit where they stand: [sect id].
static func elders_here(s) -> Array[String]:
	var result: Array[String] = []
	for sect_id: String in rules(s.content).elders:
		if str(s.Sect.info(s, sect_id).get("place", "")) == str(s.player.location):
			result.append(sect_id)
	return result

# --- The game ---------------------------------------------------------------------------------------

## Sits down to debate `path`: the topics are laid out and the first cards drawn. "" when begun.
static func begin(s, opponent_id: String, path: String) -> String:
	var reason := block(s, opponent_id)
	if not reason.is_empty():
		return reason
	var chosen: Dictionary = {}
	for topic: Dictionary in topics(s, opponent_id):
		if str(topic.path) == path:
			chosen = topic
	if chosen.is_empty():
		return "这条道你们论不起来。"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.seed), opponent_id, path, int(s.world.day), "debate"])
	s.lundao = {"with": opponent_id, "path": path, "mine": int(chosen.mine), "theirs": int(chosen.theirs), "need": int(chosen.need), "count": int(chosen.count), "done": 0, "round": 1, "hand": [], "merges": 0, "merge_xp": 0, "rng": rng.state, "scale": scale_for(s.content, inspiration(s))}
	_draw(s)
	return ""

## Draws the round's cards (by the player's 道境 on the path, `draw_weights`); beyond `hand` cards the
## lowest fall away.
static func _draw(s) -> void:
	var game: Dictionary = s.lundao
	var rule: Dictionary = rules(s.content)
	var rng := RandomNumberGenerator.new()
	rng.state = int(game.rng)
	var weights: Array = rule.draw_weights[int(game.mine) - 1]
	for count: int in int(rule.draw):
		var roll := rng.randi_range(1, 100)
		var level := 1
		for index: int in weights.size():
			roll -= int(weights[index])
			if roll <= 0:
				level = index + 1
				break
		game.hand.append(level)
	game.rng = rng.state
	_sort(game)
	while game.hand.size() > int(rule.hand):
		game.hand.pop_back()

static func _sort(game: Dictionary) -> void:
	game.hand.sort()
	game.hand.reverse()

## Two cards of a level become one of the next (up to 5); each brings 悟道值 by the level made.
static func merge(s, first: int, second: int) -> String:
	var game: Dictionary = s.lundao
	if game.is_empty() or first == second or first < 0 or second < 0 or first >= game.hand.size() or second >= game.hand.size():
		return "选两张牌合成。"
	var level := int(game.hand[first])
	if int(game.hand[second]) != level:
		return "只有同级的两张牌能合成。"
	if level >= 5:
		return "已是最高一级。"
	for index: int in [maxi(first, second), mini(first, second)]:
		game.hand.remove_at(index)
	game.hand.append(level + 1)
	_sort(game)
	game.merges = int(game.merges) + 1
	game.merge_xp = int(game.merge_xp) + int(round(float(rules(s.content).merge_xp) * float(level + 1) * float(game.scale)))
	return ""

## Lays down a card at or above the level asked: one more topic made good (成).
static func present(s, index: int) -> String:
	var game: Dictionary = s.lundao
	if game.is_empty() or index < 0 or index >= game.hand.size():
		return "选一张牌立论。"
	if int(game.done) >= int(game.count):
		return "各条论题都已论成。"
	if int(game.hand[index]) < int(game.need):
		return "要%s级以上的牌才能立论。" % Calendar.DIGITS[int(game.need)]
	game.hand.remove_at(index)
	game.done = int(game.done) + 1
	return ""

## Ends the round: the next one's cards are drawn, and after the last round the debate is over.
static func next_round(s) -> String:
	var game: Dictionary = s.lundao
	if game.is_empty():
		return ""
	if int(game.round) >= int(rules(s.content).rounds) or int(game.done) >= int(game.count):
		return finish(s)
	game.round = int(game.round) + 1
	_draw(s)
	return ""

## The plain way to play, one move at a time (the playtest bot, tests): lay down a card good enough,
## else merge the highest pair still short of the level asked, else end the round. Returns the text
## when the debate was reckoned, "" otherwise.
static func plain_move(s) -> String:
	var game: Dictionary = s.lundao
	if game.is_empty():
		return ""
	if int(game.done) < int(game.count) and not game.hand.is_empty() and int(game.hand[0]) >= int(game.need):
		present(s, 0)
		return ""
	for index: int in range(game.hand.size() - 1):
		if int(game.hand[index]) == int(game.hand[index + 1]) and int(game.hand[index]) < mini(int(game.need), 5):
			merge(s, index, index + 1)
			return ""
	return next_round(s)

## Gets up from a debate not reckoned: nothing is spent, nothing gained.
static func abandon(s) -> void:
	s.lundao = {}

## Reckons the debate: its days pass and the 灵感 is spent; each topic made good brings 思绪 of the path
## (`topic_xp` by their 道境, times the 灵感 scale), the merges and the topics 悟道值; someone living
## their life nearby grows a little from it too (`people_xp` of a realm's need per topic).
static func finish(s) -> String:
	var game: Dictionary = s.lundao.duplicate(true)
	s.lundao = {}
	if game.is_empty():
		return ""
	var opponent_id := str(game.with)
	var reason := block(s, opponent_id)
	if not reason.is_empty():
		return reason
	var rule: Dictionary = rules(s.content)
	var thoughts := int(game.done) * int(round(float(rule.topic_xp[int(game.need) - 1]) * float(game.scale)))
	var named := name_of(s, opponent_id)
	s.Dao.ensure(s).inspiration = 0
	var passed: Dictionary = s.advance_days(int(rule.days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	var current: Dictionary = s.Dao.ensure(s)
	current.debates[opponent_id] = int(s.world.day)
	current.debate_xp = mini(1000000, int(current.debate_xp) + int(game.merge_xp) + thoughts)
	s.Dao.gain(s, str(game.path), thoughts, true, "论道·" + named)
	if not opponent_id.begins_with(ELDER):
		Events.person(s, opponent_id).last["debate"] = int(s.world.day)
		_inspire(s, opponent_id, int(game.done))
	var args := {"name": named, "dao_name": s.content.dao_data.paths[str(game.path)], "done": int(game.done), "count": int(game.count), "amount": thoughts, "xp": int(game.merge_xp) + thoughts}
	return s.conclude(s.log_event("dao_debate", args), passed)

## Someone living their life nearby takes something from the debate: `people_xp` of their realm's need
## for each topic made good.
static func _inspire(s, person_id: String, done: int) -> void:
	if done <= 0 or not s.is_generated(person_id) or not s.People.is_near(s, person_id):
		return
	var life: Dictionary = s.life_by_id(person_id)
	s.People._settle(s, life, int(s.world.day))
	var state: Dictionary = s.world.lives.people[person_id]
	var need := Lives.need_xp(s.content, int(state.realm))
	if int(state.died) >= 0 or need >= 1 << 40:
		return
	state.xp = int(state.xp) + int(round(float(need) * float(rules(s.content).people_xp) * done))

# --- 宗门讲法 ---------------------------------------------------------------------------------------

## The 道 the player's sect lectures on.
static func lecture_path(s) -> String:
	return sect_path(s, s.Sect.own_id(s))

## Why the player cannot hear (or, `teach`, give) the month's lecture now, or "": a sect's own, at its
## gate, once a calendar month; to give it, at least `teach_stage` on the sect's 道.
static func lecture_block(s, teach: bool) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not s.Sect.member(s):
		return "讲法只对本宗弟子。"
	if str(s.Sect.own(s).place) != str(s.player.location):
		return "须回%s。" % s.content.locations[str(s.Sect.own(s).place)].name
	var last := int(s.Dao.state(s).get("lecture", -1))
	if last >= 0 and last / Calendar.DAYS_PER_MONTH == int(s.world.day) / Calendar.DAYS_PER_MONTH:
		return "本月的讲法已经过了，下月再来。"
	var rule: Dictionary = s.content.dao_data.lecture
	if teach and s.Dao.stage_of(s, lecture_path(s)) < int(rule.teach_stage):
		return "%s道到「%s」才能为同门讲法。" % [s.content.dao_data.paths[lecture_path(s)], s.content.dao_data.stages[int(rule.teach_stage) - 1].name]
	return ""

## The month's lecture: a day passes and insight of the sect's 道 waits — by rank when heard
## (`listen`), `teach_thoughts` and contribution by 道境 (`teach_contribution` a stage) when given.
static func lecture(s, teach: bool) -> String:
	var reason := lecture_block(s, teach)
	if not reason.is_empty():
		return reason
	var rule: Dictionary = s.content.dao_data.lecture
	var path := lecture_path(s)
	var passed: Dictionary = s.advance_days(int(rule.days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	s.Dao.ensure(s).lecture = int(s.world.day)
	var texts: Array[String] = []
	var amount := 0
	if teach:
		amount = int(rule.teach_thoughts)
		s.Dao.gain(s, path, amount, true, "讲法")
		texts.append(s.log_event("lecture_teach", {"dao_name": s.content.dao_data.paths[path], "amount": amount}))
		texts.append(s.Sect.gain(s, int(rule.teach_contribution) * s.Dao.stage_of(s, path), "为同门讲法"))
	else:
		amount = int(rule.listen[clampi(int(s.player.get("rank", 0)), 0, rule.listen.size() - 1)])
		s.Dao.gain(s, path, amount, true, "宗门讲法")
		texts.append(s.log_event("lecture_listen", {"dao_name": s.content.dao_data.paths[path], "amount": amount}))
	return s.conclude(" ".join(texts.filter(func(text: String) -> bool: return not text.is_empty())), passed)

## The lectures of the months a retreat at the sect's gate ran through (batch 3): heard without leaving
## the room, a month's insight each by rank, none for a month already heard. Returns the lines.
static func retreat_lectures(s, start_day: int, end_day: int) -> Array[String]:
	var texts: Array[String] = []
	if end_day <= start_day or not s.Sect.member(s) or str(s.Sect.own(s).place) != str(s.player.location):
		return texts
	var last := int(s.Dao.state(s).get("lecture", -1))
	var heard := last / Calendar.DAYS_PER_MONTH if last >= 0 else -1
	var first := maxi(start_day / Calendar.DAYS_PER_MONTH, heard + 1)
	var months := (end_day - 1) / Calendar.DAYS_PER_MONTH - first + 1
	if months <= 0:
		return texts
	var rule: Dictionary = s.content.dao_data.lecture
	var path := lecture_path(s)
	var amount := months * int(rule.listen[clampi(int(s.player.get("rank", 0)), 0, rule.listen.size() - 1)])
	s.Dao.gain(s, path, amount, true, "宗门讲法")
	s.Dao.ensure(s).lecture = end_day - 1
	texts.append(s.log_event("lecture_retreat", {"dao_name": s.content.dao_data.paths[path], "amount": amount, "months": months}))
	return texts

# --- Data -------------------------------------------------------------------------------------------

static func valid_data(content) -> bool:
	var data: Dictionary = content.dao_data
	var rule: Variant = data.get("inspiration")
	if not rule is Dictionary:
		return false
	for key: String in ["start", "most", "per_month", "least", "full"]:
		if not _whole(rule.get(key), 1000) or int(rule[key]) <= 0:
			return false
	if int(rule.least) > int(rule.most) or int(rule.start) > int(rule.most) or not _number(rule.get("most_scale"), 0.01, 10.0):
		return false
	var debate: Dictionary = data.debate
	for key: String in ["rounds", "draw", "hand", "merge_xp", "elder_renown", "elder_cooldown"]:
		if not _whole(debate.get(key), 100000) or int(debate[key]) <= 0:
			return false
	if not _number(debate.get("people_xp"), 0.0, 1.0):
		return false
	var topic_rule: Variant = debate.get("topics")
	if not topic_rule is Dictionary or ["base", "least", "most"].any(func(key: String) -> bool: return not _whole(topic_rule.get(key), 5)) or int(topic_rule.least) < 1 or int(topic_rule.least) > int(topic_rule.most):
		return false
	var known: Variant = debate.get("known")
	if not known is Dictionary or not _whole(known.get("main"), 5) or not content._signed(known.get("second")) or not known.get("aptitude") is Array or known.aptitude.any(func(x: Variant) -> bool: return not _whole(x, 5)):
		return false
	if known.aptitude.size() != content.talent_data.aptitude.size():
		return false
	var xp: Variant = debate.get("topic_xp")
	if not xp is Array or xp.size() != 5 or xp.any(func(x: Variant) -> bool: return not _whole(x, 150000) or int(x) <= 0):
		return false
	var weights: Variant = debate.get("draw_weights")
	if not weights is Array or weights.size() != 5:
		return false
	for index: int in 5:
		var row: Variant = weights[index]
		if not row is Array or row.size() != index + 1 or row.any(func(x: Variant) -> bool: return not _whole(x, 100)) or row.reduce(func(total: int, x: Variant) -> int: return total + int(x), 0) != 100:
			return false
	var lecture: Variant = data.get("lecture")
	if not lecture is Dictionary or ["days", "teach_stage", "teach_contribution", "teach_thoughts"].any(func(key: String) -> bool: return not _whole(lecture.get(key), 100000) or int(lecture[key]) <= 0) or int(lecture.teach_stage) > 5:
		return false
	if not lecture.get("listen") is Array or lecture.listen.is_empty() or lecture.listen.any(func(x: Variant) -> bool: return not _whole(x, 100000) or int(x) <= 0):
		return false
	var elders: Variant = debate.get("elders")
	if not elders is Dictionary:
		return false
	for sect_id: Variant in elders:
		var old: Variant = elders[sect_id]
		if not content.sect_data.sects.has(sect_id) or not old is Dictionary or not old.get("name") is String or not _valid_stages(content, old.get("dao")):
			return false
	for person_id: String in content.people:
		if content.people[person_id].has("dao") and not _valid_stages(content, content.people[person_id].dao):
			return false
	return true

static func _valid_stages(content, stages: Variant) -> bool:
	return stages is Dictionary and not stages.is_empty() and stages.keys().all(func(path: Variant) -> bool: return content.dao_data.paths.has(path) and _whole(stages[path], 5) and int(stages[path]) >= 1)

static func _whole(value: Variant, cap: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and float(value) >= 0 and float(value) <= cap

static func _number(value: Variant, least: float, most: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= least and float(value) <= most

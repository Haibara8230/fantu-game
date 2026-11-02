extends RefCounted
## 道侣 (docs/MCS_ROADMAP_20261028.md, batch 7, after 觅长生): becoming one is a confession — three
## questions by the other's temper and side, then a score of what was answered right, the favor, the realms
## between, the years between, 名声 and wealth; enough of it and it is done (bonds.gd
## keeps world.companion), too little and one waits a year, thought a little less of. 双修秘术 learned
## from slips (player.dual_arts) give the bond more; 精元 gathered with a living companion in the estate
## (player.jingyuan) turns into cultivation at the next retreat there, the companion sharing it. Data:
## data/bonds.json `companion`. Operates on a Session.
const Calendar = preload("res://scripts/core/calendar.gd")

static func data(s) -> Dictionary:
	return s.content.bonds_data.companion

# --- 表白 ------------------------------------------------------------------------------------------

## The three questions a person asks: two by their temper, one by their side (正邪: a sect's disciples
## by its side, 散修 neutral): [[question, [[answer, right], ...]], ...].
static func questions(s, person_id: String) -> Array:
	var someone: Dictionary = s.person(person_id)
	var all: Dictionary = data(s).confess.questions
	var asked: Array = all.get(str(someone.get("personality", "")), all.values()[0]).slice(0, 2)
	asked.append(data(s).confess.side_questions[side_of(s, person_id)])
	return asked

## A person's side: their sect's, else 中立.
static func side_of(s, person_id: String) -> String:
	var sect := str(s.person(person_id).get("sect", ""))
	return str(s.content.sect_data.sects.get(sect, {}).get("side", "neutral"))

## The score of a confession with these answers (an index for each question, -1 unanswered):
## {"parts": [[label, points]], "total", "need"}.
static func score(s, person_id: String, answers: Array) -> Dictionary:
	var rule: Dictionary = data(s).confess
	var weights: Dictionary = rule.weights
	var parts: Array = []
	var right := 0
	var asked := questions(s, person_id)
	for index: int in asked.size():
		var picked := int(answers[index]) if index < answers.size() else -1
		if picked >= 0 and picked < asked[index][1].size() and bool(asked[index][1][picked][1]):
			right += 1
	parts.append(["答对 %d 题" % right, right * int(weights.answer)])
	parts.append(["好感", int(round(float(s.favor(person_id)) * float(weights.favor)))])
	var theirs: int = int(s.Bonds.standing(s, person_id)[0]) if not s.Bonds.standing(s, person_id).is_empty() else int(s.player.realm)
	parts.append(["境界", (int(s.player.realm) - theirs) * int(weights.realm)])
	var life: Dictionary = s.People.life_by_id(s, person_id)
	var their_age: int = (int(s.world.day) - int(life.birth)) / Calendar.DAYS_PER_YEAR if not life.is_empty() else s.age()
	parts.append(["年岁相差", -int(round(float(maxi(0, absi(their_age - s.age()) - int(rule.age_free))) * float(weights.age)))])
	parts.append(["名声", int(round(float(s.Renown.value(s)) * float(weights.renown)))])
	parts.append(["家底", mini(int(weights.wealth_most), int(s.player.stones) / 1000 * int(weights.wealth))])
	var total := 0
	for part: Array in parts:
		total += int(part[1])
	return {"parts": parts, "total": total, "need": int(rule.need)}

## Why a confession cannot be made to a person now, or "".
static func confess_block(s, person_id: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not str(s.world.get("companion", "")).is_empty():
		return "一生只有一位道侣。"
	var last := int(s.world.people.get(person_id, {}).get("last", {}).get("confess_failed", -1))
	if last >= 0 and int(s.world.day) < last + int(data(s).confess.cooldown_days):
		return "上回表白不成，%s后再说。" % Calendar.duration_text(last + int(data(s).confess.cooldown_days) - int(s.world.day))
	return ""

## Confesses with these answers: done, they become the 道侣; not, a year's wait and less favor.
static func confess(s, person_id: String, answers: Array) -> String:
	var reason := confess_block(s, person_id)
	if not reason.is_empty():
		return reason
	var result := score(s, person_id, answers)
	var progress: Dictionary = s.Events.person(s, person_id)
	if int(result.total) >= int(result.need):
		s.world["companion"] = person_id
		s.Events.apply(s, [{"mind": int(data(s).mind)}])
		return s.conclude(s.log_event("companion_bound", {"npc": person_id}, true))
	progress.last["confess_failed"] = int(s.world.day)
	s.Events.apply(s, [{"relation": [person_id, int(data(s).confess.fail_favor)]}])
	return s.conclude(s.log_event("confess_refused", {"npc": person_id, "score": int(result.total), "need": int(result.need)}, true))

# --- 双修秘术 ---------------------------------------------------------------------------------------

static func knows(s, art_id: String) -> bool:
	return art_id in s.player.get("dual_arts", [])

## Whether a 道侣 is living, by whom the arts and the 精元 work.
static func bonded(s) -> bool:
	return s.Bonds.companion_speed(s) > 0

## A 双修秘术 read (effect `dual_art`).
static func learn(s, art_id: String) -> void:
	if not s.player.has("dual_arts"):
		s.player["dual_arts"] = []
	if not art_id in s.player.dual_arts:
		s.player.dual_arts.append(art_id)

## What a living companion adds to a retreat in the estate (estate.gd rate): the base, and 阴阳合欢诀.
static func estate_rate(s) -> float:
	if not bonded(s):
		return 0.0
	return float(data(s).base_rate) + (float(data(s).arts.yinyang.rate) if knows(s, "yinyang") else 0.0)

## What 同心诀 adds to a breakthrough while the companion lives.
static func breakthrough_bonus(s) -> int:
	return int(data(s).arts.tongxin.breakthrough) if bonded(s) and knows(s, "tongxin") else 0

# --- 精元 ------------------------------------------------------------------------------------------

## After a retreat in the estate with a living companion (session.gd cultivate): the 精元 gathered before
## turns into cultivation, the companion (near) sharing it, and this retreat's is gathered for the next.
## Returns the words for it, or "".
static func after_retreat(s, days: int) -> String:
	if not s.Estate.here(s) or not bonded(s) or days <= 0:
		return ""
	var rule: Dictionary = data(s).jingyuan
	var texts: Array[String] = []
	var held := int(s.player.get("jingyuan", 0))
	if held > 0:
		var xp := held * int(rule.xp_per)
		s.player.jingyuan = 0
		var milestones: Array[String] = s.gain_xp(xp)
		var companion := str(s.world.companion)
		if s.People.is_near(s, companion):
			var state: Dictionary = s.People.life_state(s, companion)
			state.xp = mini(int(state.xp) + xp, s.People.Lives.need_xp(s.content, int(state.realm)))
		texts.append(s.log_event("jingyuan_digested", {"npc": companion, "xp": xp}))
		texts.append_array(milestones)
	var per: Array = rule.per_day
	var gained := int(round(float(days * int(per[clampi(int(s.player.realm), 0, per.size() - 1)])) * (1.0 + (float(data(s).arts.taihe.jingyuan) if knows(s, "taihe") else 0.0))))
	s.player["jingyuan"] = mini(int(rule.most), int(s.player.get("jingyuan", 0)) + gained)
	texts.append(s.log_event("jingyuan_gathered", {"npc": str(s.world.companion), "amount": gained}))
	return " ".join(texts)

# --- Saves and data ---------------------------------------------------------------------------------

static func valid_saved(content, player: Dictionary) -> bool:
	var arts: Variant = player.get("dual_arts", [])
	if not arts is Array or arts.any(func(art: Variant) -> bool: return not content.bonds_data.companion.arts.has(str(art))):
		return false
	var held: Variant = player.get("jingyuan", 0)
	return (held is int or (held is float and is_equal_approx(held, round(held)))) and int(held) >= 0 and int(held) <= int(content.bonds_data.companion.jingyuan.most)

static func valid_data(content) -> bool:
	var d: Variant = content.bonds_data.get("companion")
	if not d is Dictionary or not d.get("confess") is Dictionary or not d.get("arts") is Dictionary or not d.get("jingyuan") is Dictionary:
		return false
	var questions: Variant = d.confess.get("questions")
	var sides: Variant = d.confess.get("side_questions")
	if not questions is Dictionary or questions.is_empty() or not sides is Dictionary:
		return false
	for side: String in content.sect_data.sides:
		var entry: Variant = sides.get(side)
		if not entry is Array or entry.size() != 2 or not entry[0] is String or not entry[1] is Array or entry[1].filter(func(answer: Variant) -> bool: return answer is Array and answer.size() == 2 and bool(answer[1])).size() != 1:
			return false
	for temper: Variant in questions:
		var asked: Variant = questions[temper]
		if not asked is Array or asked.size() != 3:
			return false
		for entry: Variant in asked:
			if not entry is Array or entry.size() != 2 or not entry[0] is String or not entry[1] is Array or entry[1].size() < 2 or entry[1].filter(func(answer: Variant) -> bool: return answer is Array and answer.size() == 2 and bool(answer[1])).size() != 1:
				return false
	for key: String in ["yinyang", "tongxin", "taihe"]:
		if not d.arts.has(key) or not content.items.has(str(d.arts[key].get("item", ""))):
			return false
	return d.jingyuan.get("per_day") is Array and d.jingyuan.per_day.size() == content.realms.size()

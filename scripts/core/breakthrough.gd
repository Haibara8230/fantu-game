extends RefCounted
## Breaking through to the next realm (筑基, then 金丹), after the web novels: it may fail. Operates on a
## Session. Only 筑基 asks a pill (`pill`, `pills`: the 筑基丹, or a 天材地宝 in its place); from 金丹 on
## the cultivator stands on their own, a 天材地宝 for that realm or fortune adding to the odds. A realm may
## make it harder or easier (`odds`). The odds start from the 资质 and add what was prepared: the pills
## (each worth less than the one before; fine ones, 上品筑基丹, are taken first and add a little more),
## a 天材地宝, a mind beyond what the stage asks, a 心法 suited to the roots, someone to
## stand guard (护法), the 灵眼 to break through at, fortune met on the way (机缘: 顿悟, 生死之间), the
## lessons of earlier failures, and talents; 丹毒 still in the body takes a little off. They are shown
## before the attempt (`odds`).
## A mind short of the next realm's need, unguarded, may meet 心魔 first: a choice, slain or evaded.
## No breakthrough is a roll any more. The foundation is laid in a stage played with qi (founding.gd):
## the odds become its 真元, the 灵液 pressed past the goal its 品质 (grade), raised by fortune; 无瑕
## only by fortune. A roll's margin under the odds grades the rest. Forming the 金丹 is no roll either: the odds become the 道基 of a stage played
## with qi (forming.gd), whose pearls grade the core (九品 to 一品); nor the 元婴: the odds become the
## 意志 of a stage that shatters the core and meets 心魔 (nascent.gd), the 意志 kept grading it. Failure
## costs the pills, some xp and months of injury, never the life,
## and leaves a lesson for the next attempt. A 残魂灌顶 accepted makes the next attempt certain, without
## pills, at a middling grade.
## player.attempt holds an attempt waiting on 心魔; player.foundation_grade, player.core_grade and
## player.nascent_grade the grades reached;
## player.injury_until the day the injury heals; player.lessons the failures learned from; player.boons
## the fortune met in this life ({id: "ready" | "spent"}).
const Talents = preload("res://scripts/core/talents.gd")
const Alchemy = preload("res://scripts/core/alchemy.gd")
const DEMON_EVENT := "heart_demon"

static func rules(s) -> Dictionary:
	return s.content.rules.breakthrough

## The pill the next breakthrough asks (筑基丹), or "" when it asks none.
static func pill_of(s) -> String:
	return str(s.next_breakthrough().get("pill", ""))

## Treasures in the 行囊 that can stand in for the next breakthrough's pills (each for its own realm):
## item ids, cheapest first.
static func treasures(s) -> Array[String]:
	var found: Array[String] = []
	var target := int(s.player.realm) + 1
	for item_id: String in s.content.items:
		var item: Dictionary = s.content.items[item_id]
		if item.has("breakthrough") and int(item.breakthrough.get("realm", 1)) == target and s.item_count(item_id) > 0:
			found.append(item_id)
	found.sort()
	return found

## The plan a plain 突破 uses: one pill if there is one, else the first treasure; for 化神 the 道
## furthest along to merge with (deifying.gd).
static func default_plan(s) -> Dictionary:
	var plan := {"pills": 0, "treasure": "", "guard": ""}
	if s.Deifying.applies(int(s.player.realm) + 1):
		var paths: Array[String] = s.Deifying.paths(s)
		plan["dao"] = paths[0] if not paths.is_empty() else ""
	if not pill_of(s).is_empty() and s.pill_count(pill_of(s)) > 0:
		plan.pills = 1
		return plan
	var owned := treasures(s)
	plan.treasure = owned[0] if not owned.is_empty() else ""
	return plan

## Who can stand guard: the mentor once he has given his teaching on foundation (his storyline past that
## step), and anyone trusted (信赖).
static func guards(s) -> Array[String]:
	var found: Array[String] = []
	var guard: Dictionary = rules(s).guard
	if _mentor_ready(s, guard) and s.is_person(str(guard.mentor)):
		found.append(str(guard.mentor))
	for person_id: String in s.known_npcs():
		# A 散修之主 (wuxiang.gd) is guarded by 散修 who know them less well.
		var needed: float = float(guard.favor) * (s.Wuxiang.guard_favor(s) if str(s.person(person_id).get("sect", "")) == "wanderer" else 1.0)
		if person_id in found or s.favor(person_id) < needed:
			continue
		if s.is_generated(person_id) and s.npc_location(person_id).is_empty() and not s.life_by_id(person_id).is_empty() and int(s.life_by_id(person_id).death) <= int(s.world.day):
			continue
		found.append(person_id)
	return found

static func _mentor_ready(s, guard: Dictionary) -> bool:
	var story := str(guard.mentor_story)
	match s.story_state(story):
		"done":
			return true
		"active":
			var steps: Array = s.content.storylines[story].steps
			var index := -1
			for i: int in steps.size():
				if steps[i].id == guard.mentor_step:
					index = i
			return int(s.world.storylines[story].step) > index
	return false

static func _ready_boon(s, id: String) -> bool:
	return str(s.player.get("boons", {}).get(id, "")) == "ready"

## Whether the breakthrough is done at the 灵眼.
static func at_eye(s) -> bool:
	var eye: Dictionary = rules(s).eye
	return str(s.player.location) == str(eye.location) and s.has_flag(str(eye.flag))

## A quiet place of one's own to break through at (a leased abode, a 灵地): of the spots here open to
## the player, the one whose `breakthrough_bonus` adds most to the odds, or {}.
static func settled_ground(s) -> Dictionary:
	var best: Dictionary = {}
	for found: Dictionary in s.content.locations[str(s.player.location)].get("spots", []):
		var spot := found
		# One's own estate: its 阵旗 (estate.gd).
		if bool(spot.get("estate", false)):
			spot = spot.duplicate()
			spot.breakthrough_bonus = s.Estate.breakthrough_bonus(s)
		if "breakthrough" in spot.actions and spot.has("breakthrough_bonus") and s.Cultivation.usable(s, spot) and (best.is_empty() or int(spot.breakthrough_bonus) > int(best.breakthrough_bonus)):
			best = spot
	return best

## Why the plan cannot be attempted now, or "".
static func block(s, plan: Dictionary) -> String:
	var need: Dictionary = s.next_breakthrough()
	if need.is_empty():
		return "后续境界尚未开放。"
	if not s.available_here("breakthrough"):
		return "此地无法闭关突破：客栈静房、宗门静室或洞府里才能冲关。"
	var rent: String = s.Cultivation.rent_block(s, s.content.action_days("breakthrough"))
	if not rent.is_empty():
		return rent
	var last_stage: int = s.content.realm(int(s.player.realm)).stages.size() - 1
	if int(s.player.stage) < last_stage or int(s.player.xp) < int(need.xp):
		return "突破需修至%s，并有 %d 修为。" % [s.content.realm_title(int(s.player.realm), last_stage), int(need.xp)]
	var pills := int(plan.get("pills", 0))
	var treasure := str(plan.get("treasure", ""))
	var pill_name := str(s.content.item(pill_of(s)).get("name", "丹药"))
	if pills < 0 or pills > rules(s).pill_bonus.size() or (pills > 0 and (pill_of(s).is_empty() or s.pill_count(pill_of(s)) < pills)):
		return "行囊里没有那么多%s。" % pill_name
	if not treasure.is_empty() and not treasure in treasures(s):
		return "行囊里没有此物，或此物于这次突破无用。"
	if pills < int(need.get("pills", 0)) and treasure.is_empty() and not _ready_boon(s, "remnant"):
		return "突破至少需要 %d 枚%s，或一样天材地宝。" % [int(need.pills), pill_name]
	var guard := str(plan.get("guard", ""))
	if not guard.is_empty() and not guard in guards(s):
		return "此人无法为你护法。"
	# 化神 merges with a 道 (deifying.gd).
	if s.Deifying.applies(int(s.player.realm) + 1):
		var paths: Array[String] = s.Deifying.paths(s)
		return s.Deifying.path_block(s, str(plan.get("dao", paths[0] if not paths.is_empty() else "")))
	return ""

## The odds of a plan: {"total", "parts": [[label, points]], "certain", "steps": [labels of grade steps
## promised], "demon": whether 心魔 may come}.
static func odds(s, plan: Dictionary) -> Dictionary:
	var r := rules(s)
	var parts: Array = []
	var grade: Dictionary = s.aptitude()
	parts.append(["资质 · %s" % grade.name, int(r.base[int(grade.index)])])
	var need: Dictionary = s.next_breakthrough()
	if int(need.get("odds", 0)) != 0:
		parts.append(["冲击%s" % s.content.realm(int(s.player.realm) + 1).name, int(need.odds)])
	var talents: int = s.talent_modifier("breakthrough")
	if talents != 0:
		parts.append(["天赋", talents])
	var pills := int(plan.get("pills", 0))
	var pill_points := 0
	for index: int in mini(pills, r.pill_bonus.size()):
		pill_points += int(r.pill_bonus[index])
	# Fine pills (上品筑基丹) go in first.
	var fine_id: String = s.content.fine_pill(pill_of(s))
	var fine := 0 if fine_id.is_empty() else mini(pills, s.item_count(fine_id))
	pill_points += fine * int(s.content.alchemy_data.foundation_fine_bonus)
	if pills > 0:
		parts.append(["%s ×%d%s" % [s.content.item(pill_of(s)).name, pills, "（上品 %d）" % fine if fine > 0 else ""], Talents.scaled(pill_points, s.talent_modifier("pill"))])
	var steps: Array = []
	var treasure := str(plan.get("treasure", ""))
	if not treasure.is_empty():
		var item: Dictionary = s.content.item(treasure)
		parts.append([str(item.name), int(item.breakthrough.bonus)])
		if int(item.breakthrough.get("grade", 0)) > 0:
			steps.append(str(item.name))
	var surplus: int = int(s.player.get("mind", 0)) - s.mind_needed()
	if surplus >= int(r.mind_step):
		parts.append(["心境盈余", mini(int(r.mind_most), surplus / int(r.mind_step))])
	var method := _method_points(s)
	if method[1] > 0:
		parts.append([method[0], method[1]])
	# 同心诀 with a living 道侣 (courtship.gd).
	if s.Courtship.breakthrough_bonus(s) > 0:
		parts.append(["同心诀", s.Courtship.breakthrough_bonus(s)])
	var guard := str(plan.get("guard", ""))
	if not guard.is_empty():
		var bonus := int(r.guard.mentor_bonus) if guard == str(r.guard.mentor) else int(r.guard.bonus)
		parts.append(["护法 · %s" % s.person(guard).name, bonus])
	if at_eye(s):
		# The fire drawn back from the spring (赤霄's 引泉脉之火) leaves the eye less steady.
		var dimmed: bool = s.has_flag(str(r.eye.get("dimmed_by", "")))
		parts.append(["灵眼" + ("（泉脉不稳）" if dimmed else ""), int(r.eye.dimmed_bonus) if dimmed else int(r.eye.bonus)])
	var ground := settled_ground(s)
	if not ground.is_empty():
		parts.append([str(ground.name), int(ground.breakthrough_bonus)])
	# 凝丹之法 and the like: knowledge for one realm's breakthrough (`lore`: {"flag", "realm", "bonus",
	# "grade"}), learned once and counted every time that realm is attempted.
	for lore: Dictionary in r.get("lore", []):
		if int(lore.realm) == int(s.player.realm) + 1 and s.has_flag(str(lore.flag)):
			parts.append([str(lore.name), int(lore.bonus)])
			if int(lore.get("grade", 0)) > 0:
				steps.append(str(lore.name))
	for boon: Dictionary in r.boons:
		if _ready_boon(s, str(boon.id)):
			parts.append([str(boon.name), int(boon.bonus)])
			if int(boon.get("grade", 0)) > 0:
				steps.append(str(boon.name))
	var lessons := int(s.player.get("lessons", 0))
	if lessons > 0:
		parts.append(["前车之鉴", lessons * int(r.lesson.bonus)])
	var toxin := Alchemy.toxin_penalty(s)
	if toxin > 0:
		parts.append(["丹毒未清", -toxin])
	var total := 0
	for part: Array in parts:
		total += int(part[1])
	var certain := _ready_boon(s, "remnant")
	total = 100 if certain else clampi(total, int(r.least), int(r.most))
	return {"total": total, "parts": parts, "certain": certain, "steps": steps, "demon": demon_threatens(s, guard)}

## A 心法 in use suited to the roots, and the best 心法's tier: [label, points].
static func _method_points(s) -> Array:
	var r := rules(s)
	var points := 0
	var best_tier := 0
	var suited := false
	for method_id: Variant in s.player.get("methods", []):
		var method: Dictionary = s.content.technique(str(method_id))
		if method.is_empty():
			continue
		best_tier = maxi(best_tier, int(method.tier))
		suited = suited or str(method.element) in s.player.get("roots", [])
	if suited:
		points += int(r.method_root)
	points += int(r.method_tier.get(str(best_tier), 0))
	return ["心法" + ("（与灵根相合）" if suited else ""), points]

## The mind the next realm's first stage asks for, after talents.
static func demon_mind(s) -> int:
	var next: Dictionary = s.content.stage(int(s.player.realm) + 1, 0)
	return Talents.scaled(int(next.get("mind", 0)), s.talent_modifier("mind_need"))

## How likely 心魔 comes when it threatens: the rules' chance, less what talents keep away.
static func demon_chance(s) -> float:
	return clampf(float(rules(s).demon.chance) * (1.0 - float(s.talent_modifier("demon")) / 100.0), 0.0, 1.0)

## Whether 心魔 may come: the mind falls short of the next realm and nobody stands guard. The 元婴's
## stage (nascent.gd) has its 心魔 within, so none comes before it.
static func demon_threatens(s, guard: String) -> bool:
	return guard.is_empty() and int(s.player.get("mind", 0)) < demon_mind(s) and not s.Nascent.applies(int(s.player.realm) + 1)

## Starts an attempt: pays for it, then either meets 心魔 (the choice becomes pending) or goes straight
## on to the retreat. Returns the texts.
static func attempt(s, plan: Dictionary) -> String:
	var reason := block(s, plan)
	if not reason.is_empty():
		return reason
	var need: Dictionary = s.next_breakthrough()
	var chances := odds(s, plan)
	# What the attempt stakes: lost with it if it fails (the pills, a treasure, fortune met).
	var staked: Array[String] = []
	if int(plan.get("pills", 0)) > 0:
		staked.append("%s×%d" % [s.content.item(pill_of(s)).name, int(plan.pills)])
	if not str(plan.get("treasure", "")).is_empty():
		staked.append(str(s.content.item(str(plan.treasure)).name))
	for boon: Dictionary in rules(s).boons:
		if _ready_boon(s, str(boon.id)):
			staked.append(str(boon.name))
	s.Inventory.remove_family(s, pill_of(s), int(plan.get("pills", 0)), true)
	if not str(plan.get("treasure", "")).is_empty():
		s.remove_item(str(plan.treasure), 1)
	s.player.xp = int(s.player.xp) - int(need.xp)
	s.player["attempt"] = {"odds": int(chances.total), "certain": bool(chances.certain), "steps": chances.steps.size(), "xp": int(need.xp), "guard": str(plan.get("guard", "")), "staked": "、".join(staked), "treasure": str(plan.get("treasure", ""))}
	if s.Deifying.applies(int(s.player.realm) + 1):
		s.player.attempt["dao"] = str(plan.get("dao", s.Deifying.paths(s)[0]))
	if bool(chances.demon) and not chances.certain and s.fortune_roll("demon") < demon_chance(s):
		s.pending_event = {"id": DEMON_EVENT, "day": int(s.world.day)}
		return s.finish(s.log_event("heart_demon", {}, true))
	return resolve(s, "")

## The 心魔 choice: "slay" may win a better grade or cost the odds; "evade" costs a little of them.
static func face_demon(s, stance: String) -> String:
	var attempt_state: Dictionary = s.player.get("attempt", {})
	if attempt_state.is_empty():
		return ""
	var demon: Dictionary = rules(s).demon
	var text := ""
	if stance == "duel":
		s.Combat.begin_demon(s)
		return ""
	if stance == "slay":
		var chance := clampf(float(s.player.get("mind", 0)) / float(maxi(1, demon_mind(s))), 0.0, 1.0)
		if s.fortune_roll("slay") < chance:
			attempt_state.steps = int(attempt_state.steps) + 1
			s.gain_mind(int(demon.slay_mind))
			text = s.log_event("demon_slain", {"mind": int(demon.slay_mind)}, true)
		else:
			attempt_state.odds = maxi(int(rules(s).least), int(attempt_state.odds) - int(demon.slay_penalty))
			text = s.log_event("demon_lingers", {"points": int(demon.slay_penalty)}, true)
	else:
		attempt_state.odds = maxi(int(rules(s).least), int(attempt_state.odds) - int(demon.evade_penalty))
		text = s.log_event("demon_evaded", {"points": int(demon.evade_penalty)})
	return text

## The 心魔 duel is over (combat.gd, docs/COMBAT_PLAN.md B7): won, it is slain; lost, it lingers;
## fled, it was evaded. Then the attempt goes on.
static func demon_over(s, outcome: String) -> String:
	var attempt_state: Dictionary = s.player.get("attempt", {})
	var demon: Dictionary = rules(s).demon
	s.player.hp = maxi(int(s.player.hp), int(s.player.max_hp) / 3)
	var text := ""
	match outcome:
		"won":
			attempt_state.steps = int(attempt_state.get("steps", 0)) + 1
			s.gain_mind(int(demon.slay_mind))
			text = s.log_event("demon_slain", {"mind": int(demon.slay_mind)}, true)
		"lost":
			attempt_state.odds = maxi(int(rules(s).least), int(attempt_state.get("odds", 0)) - int(demon.slay_penalty))
			text = s.log_event("demon_lingers", {"points": int(demon.slay_penalty)}, true)
		_:
			attempt_state.odds = maxi(int(rules(s).least), int(attempt_state.get("odds", 0)) - int(demon.evade_penalty))
			text = s.log_event("demon_evaded", {"points": int(demon.evade_penalty)})
	return resolve(s, text)

## 天劫 (B7): the foe that waits on a breakthrough to the realm, or "" for none (筑基 has none).
static func tribulation_of(target: int, s) -> String:
	return str(rules(s).get("tribulation", {}).get(str(target), ""))

## The 天劫 is over (combat.gd): weathered, the realm is entered with the grade the attempt earned;
## struck down, the attempt fails, the injury the heavier.
static func tribulation_over(s, won: bool) -> String:
	var state: Dictionary = s.player.get("tribulation", {})
	s.player.erase("tribulation")
	if won:
		return _ascend(s, int(state.grade), int(state.days), [s.log_event("tribulation_passed", {"realm": int(s.player.realm) + 1}, true)], {})
	return _fail(s, int(state.xp), [s.log_event("tribulation_failed", {}, true)], {}, int(rules(s).tribulation.injury_factor), str(state.get("staked", "")))

## The retreat of the attempt and its outcome. `told` leads the texts.
static func resolve(s, told: String) -> String:
	var attempt_state: Dictionary = s.player.get("attempt", {})
	s.player.erase("attempt")
	var passed: Dictionary = s.advance_days(s.content.action_days("breakthrough"))
	s.Cultivation.pay_rent(s, int(passed.elapsed))
	if not s.ended.is_empty():
		return s.conclude(told, passed)
	var texts: Array[String] = []
	if not told.is_empty():
		texts.append(told)
	var roll: float = s.fortune_roll("breakthrough") * 100.0
	var boons: Dictionary = s.player.get("boons", {})
	for boon: Dictionary in rules(s).boons:
		if str(boons.get(boon.id, "")) == "ready":
			boons[boon.id] = "spent"
	var certain := bool(attempt_state.get("certain", false))
	if certain:
		boons["remnant"] = "spent"
	# The foundation is laid in a stage of nine rounds (founding.gd), the odds its 真元; the 金丹 is
	# formed likewise (forming.gd), the odds its 道基; and the 元婴 (nascent.gd), the odds its 意志.
	if s.Founding.applies(int(s.player.realm) + 1):
		return s.Founding.begin(s, attempt_state, passed, texts)
	# 化神 too (deifying.gd): the odds turned to 仙性, raced against 凡性.
	if s.Deifying.applies(int(s.player.realm) + 1):
		return s.Deifying.begin(s, attempt_state, passed, texts)
	if s.Forming.applies(int(s.player.realm) + 1):
		return s.Forming.begin(s, attempt_state, passed, texts)
	if s.Nascent.applies(int(s.player.realm) + 1):
		return s.Nascent.begin(s, attempt_state, passed, texts)
	if certain or roll < float(attempt_state.odds):
		var grade := 1 if certain else _grade(s, float(attempt_state.odds) - roll, int(attempt_state.steps))
		return _trial_or_ascend(s, grade, int(passed.elapsed), int(attempt_state.xp), str(attempt_state.get("staked", "")), texts, passed)
	return _fail(s, int(attempt_state.xp), texts, passed, 1, str(attempt_state.get("staked", "")))

## The foundation (founding.gd), the 金丹 (forming.gd) or the 元婴 (nascent.gd) formed in its stage with
## `grade`: its 天劫 next, from the 金丹 on.
static func core_formed(s, grade: int, days: int, xp: int, staked: String, texts: Array) -> String:
	return _trial_or_ascend(s, grade, days, xp, staked, texts, {})

## From the 金丹 on, Heaven tests the breakthrough with its lightning first; else the realm is entered.
static func _trial_or_ascend(s, grade: int, days: int, xp: int, staked: String, texts: Array, passed: Dictionary) -> String:
	var trial := tribulation_of(int(s.player.realm) + 1, s)
	if not trial.is_empty():
		# The months of the attempt's retreat leave body and qi full for the trial.
		s.player.hp = s.player.max_hp
		s.player.qi = s.player.max_qi
		s.player["tribulation"] = {"grade": grade, "days": days, "xp": xp, "staked": staked}
		s.Combat.begin_tribulation(s, trial)
		texts.append(s.log_event("tribulation_start", {"enemy": trial, "rounds": int(s.content.enemies[trial].hp)}, true))
		return s.conclude(" ".join(texts), passed)
	return _ascend(s, grade, days, texts, passed)

## The realm entered: its grade kept, health and qi made whole, the news sent.
static func _ascend(s, grade: int, days: int, texts: Array, passed: Dictionary) -> String:
	s.player.realm = int(s.player.realm) + 1
	s.player.stage = 0
	if int(s.player.realm) == 1:
		s.player["foundation_grade"] = grade
	elif int(s.player.realm) == 2:
		s.player["core_grade"] = grade
	elif int(s.player.realm) == 3:
		s.player["nascent_grade"] = grade
	s.player["lessons"] = 0
	s.player["injury_until"] = 0
	Alchemy.ascend_wash(s)
	s.refresh_realm_stats()
	s.player.hp = s.player.max_hp
	s.player.qi = s.player.max_qi
	var reached := {"days": days, "realm": int(s.player.realm), "stage": 0}
	# Foundation, the core and the 元婴 are graded; 化神 keeps theirs.
	if int(s.player.realm) <= 3:
		reached.grade = grade
	texts.append(s.log_event("breakthrough", reached, true))
	# 化神 entered: the 千年天劫 is counted from today (ascension.gd).
	s.Ascension.start_countdown(s)
	# A realm entered at the 灵眼 draws its qi into the strongest root: that element's 道脉, once.
	if at_eye(s) and not s.player.get("roots", []).is_empty():
		var vein := str(rules(s).eye.get("veins", {}).get(str(s.player.roots[0]), ""))
		if not vein.is_empty():
			var gained: String = s.gain_talent(vein)
			if not gained.is_empty():
				texts.append(gained)
	# The realm lifts the techniques' layer caps; practice that waited climbs now.
	var climbed: Array[String] = s.Layers.after_breakthrough(s)
	if not climbed.is_empty():
		texts.append_array(climbed)
		s.refresh_realm_stats()
		s.player.hp = s.player.max_hp
		s.player.qi = s.player.max_qi
	texts.append_array(s.settle_stage())
	texts.append_array(s.congratulate(["", "breakthrough", "core", "nascent", "deity"][mini(int(s.player.realm), 4)]))
	return s.conclude(" ".join(texts), passed)

## The attempt failed: some xp back, an injury (heavier after a 天劫), a lesson learned.
## A failure costs above all what was staked on the attempt (gone with it); the cultivation falls back
## only a little (`failure.xp_percent` of the threshold kept), the body is hurt for a while, and the
## lesson counts toward the next attempt.
static func _fail(s, xp: int, texts: Array, passed: Dictionary, injury_factor: int, staked: String = "") -> String:
	var failure: Dictionary = rules(s).failure
	var injury := int(failure.injury_days) * injury_factor
	s.player.xp = xp * int(failure.xp_percent) / 100
	s.player["injury_until"] = int(s.world.day) + injury
	s.player["lessons"] = mini(int(rules(s).lesson.most), int(s.player.get("lessons", 0)) + 1)
	s.gain_mind(int(failure.mind))
	s.player.hp = maxi(1, int(s.player.max_hp) / 3)
	# A core whose 天劫 struck it down was never formed.
	if int(s.player.realm) < 2:
		s.player.erase("core_kind")
	var lost := "%s随之散尽，" % staked if not staked.is_empty() else ""
	texts.append(s.log_event("breakthrough_failed", {"days": int(passed.get("elapsed", 0)), "xp": int(s.player.xp), "injury": injury, "lost": lost}, true))
	return s.conclude(" ".join(texts), passed)

## The grade from the margin under the odds (up to 上品), raised by fortune's steps and by talents, at
## most 无瑕.
static func _grade(s, margin: float, steps: int) -> int:
	var grades: Array = rules(s).grades
	var grade := 0
	for index: int in grades.size():
		if grades[index].has("margin") and margin >= float(grades[index].margin):
			grade = index
	return mini(grades.size() - 1, grade + steps + talent_steps(s))

## The grade steps talents add (`grade`): a whole step per hundred, the rest a chance.
static func talent_steps(s) -> int:
	var chance: int = s.talent_modifier("grade")
	var steps := chance / 100
	if chance % 100 > 0 and s.fortune_roll("grade") * 100.0 < float(chance % 100):
		steps += 1
	return steps

## The foundation's grade entry ({"name", "stats", "speed"}), or {} before foundation.
static func foundation_of(s, holder: Dictionary = {}) -> Dictionary:
	if holder.is_empty():
		holder = s.player
	if int(holder.get("realm", 0)) < 1:
		return {}
	var grades: Array = rules(s).grades
	return grades[clampi(int(holder.get("foundation_grade", 1)), 0, grades.size() - 1)]

## The 金丹's grade entry, or {} before it is formed.
static func core_of(s, holder: Dictionary = {}) -> Dictionary:
	if holder.is_empty():
		holder = s.player
	if int(holder.get("realm", 0)) < 2:
		return {}
	var grades: Array = rules(s).core.grades
	return grades[clampi(int(holder.get("core_grade", 0)), 0, grades.size() - 1)]

## The 元婴's grade entry ({"name", "share", "stats", "speed"}), or {} before it is formed. A 元婴
## formed before its stage counts as 成婴.
static func nascent_of(s, holder: Dictionary = {}) -> Dictionary:
	if holder.is_empty():
		holder = s.player
	if int(holder.get("realm", 0)) < 3:
		return {}
	var grades: Array = rules(s).nascent.grades
	return grades[clampi(int(holder.get("nascent_grade", 1)), 0, grades.size() - 1)]

## The grade that shapes the body and cultivation now: the 金丹's once formed (the 元婴's adding to it),
## else the foundation's.
static func grade_of(s, holder: Dictionary = {}) -> Dictionary:
	var core := core_of(s, holder)
	if core.is_empty():
		return foundation_of(s, holder)
	var nascent := nascent_of(s, holder)
	if nascent.is_empty():
		return core
	return {"name": core.name, "stats": int(core.stats) + int(nascent.stats), "speed": int(core.speed) + int(nascent.speed)}

## Whether an earlier failure still hurts on `day`.
static func injured(s, day: int = -1) -> bool:
	return (int(s.world.day) if day < 0 else day) < int(s.player.get("injury_until", 0))

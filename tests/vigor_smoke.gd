extends SceneTree
## 可玩性第 1 批 (docs/PLAYABILITY_PLAN_20261110.md): 历练精进 — a win against a foe not beneath the
## player stores retreat days that yield more, an outgrown foe stores none — the hunt's choice of beasts
## by sub-stage, and 功法残页 from human foes that join into a 玉简 of their school; saved, and absent
## from journeys before it.
const Session = preload("res://scripts/core/session.gd")
const Cultivation = preload("res://scripts/core/cultivation.gd")
const Spoils = preload("res://scripts/core/spoils.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_rule()
	_wins()
	_retreats()
	_mending()
	_hunts()
	_pages()
	_grounds()
	_lairs()
	_saves()
	print("VIGOR: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 23) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("精进", seed_value, ["metal", "wood", "fire"], "plain", {})
	return game

## Sets the player at a sub-stage of 炼气 with the mind it asks.
func _at(game: Session, stage: int) -> void:
	game.player.stage = stage
	game.player.xp = int(game.content.realm(0).stages[stage].xp)
	game.player.mind = int(game.content.realm(0).stages[stage].mind)
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp

## Quiet days mend: behind a shut door at a quiet room's pace, camping at half of it, the road not at all.
func _mending() -> void:
	var full := int(_game().content.rules.rest_full_days)
	for shut: String in ["retreat", "layer"]:
		var game := _game()
		_at(game, 1)
		game.player.location = "sect"
		game.player.stones = 5000
		game.world.flags["sect_joined"] = true
		game.player.hp = 1
		var from := int(game.world.day)
		var text: String = game.cultivate(3) if shut == "retreat" else game.comprehend(str(game.player.arts[0]))
		var days := int(game.world.day) - from
		var due := mini(int(game.player.max_hp), 1 + int(round(float(game.player.max_hp) * days / full)))
		check(days > 0 and int(game.player.hp) == due, "%s: %d days behind a door mend (%d of %d) %s" % [shut, days, int(game.player.hp), due, text])
		check(text.contains("伤也养好了") if due == int(game.player.max_hp) else text.contains("气血也养回"), "%s: and it is told: %s" % [shut, text])
		var whole: String = game.cultivate(3)
		game.player.hp = game.player.max_hp
		whole = game.cultivate(3)
		check(not whole.contains("养"), "%s: nothing is said when nothing was wrong: %s" % [shut, whole])
	var camp := _game()
	camp.player.location = "ridge"
	camp.player.hp = 1
	var start := int(camp.world.day)
	camp.gather_long()
	var camped := int(camp.world.day) - start
	if camp.battle.is_empty():
		check(int(camp.player.hp) == mini(int(camp.player.max_hp), 1 + int(round(float(camp.player.max_hp) * camped * float(camp.content.rules.field_rest) / full))), "%d days among the herbs mend by half" % camped)
	var road := _game()
	road.player.location = "market"
	road.player.hp = 1
	road.travel("ferry")
	check(road.player.location == "ferry" and int(road.player.hp) == 1, "the road mends nothing")

## Fights `enemy_id` as an encounter and wins; returns what the win told.
func _win(game: Session, enemy_id: String) -> String:
	game.player.hp = game.player.max_hp
	game.Combat.begin_battle(game, enemy_id, "event")
	var text := ""
	for attempt: int in 6:
		if game.battle.is_empty():
			break
		game.battle.hp = 0
		for skill_id: String in game.player.arts:
			if game.battle.is_empty():
				break
			text = game.use_skill(skill_id)
		if not game.battle.is_empty():
			text = game.plain_turn()
	if not game.pending_event.is_empty():
		game.pending_event = {}
	return text

func _rule() -> void:
	var game := _game()
	var rule: Dictionary = game.content.rules.vigor
	check(game.content.error_message.is_empty(), "the data loads: " + game.content.error_message)
	check(int(game.content.rules.cultivate_xp) == 48 and game.cultivation_rate() == 48, "the plain rate is 48 a month")
	check(int(rule.days) == 90 and int(rule.percent) == 60 and int(rule.most) == 360 and int(rule.gap) == 2, "a win is 90 days at +60%, 360 at most, two sub-stages the gap")
	check(Cultivation.vigor_days(game) == 0, "a journey starts with none")
	check(Cultivation.foe_gap(game, 0, 0) == 0 and Cultivation.foe_gap(game, 0, 2) == 2 and Cultivation.foe_gap(game, 1, 0) == 4, "a foe is measured in sub-stages from the player")
	check(Cultivation.foe_gap(game, 0) == 0 and Cultivation.foe_gap(game, 1) == 4, "one without a sub-stage counts as an equal within the realm")
	_at(game, 3)
	check(Cultivation.outgrown(game, 0, 0) and Cultivation.outgrown(game, 0, 1) and not Cultivation.outgrown(game, 0, 2) and not Cultivation.outgrown(game, 0), "at 圆满 the first two sub-stages are outgrown")

func _wins() -> void:
	var game := _game()
	var text := _win(game, "wolf")
	check(Cultivation.vigor_days(game) == 90 and text.contains("精进 90 日"), "a win against an equal leaves 90 days (%s)" % text)
	check(game.item_count("wolf_fang") >= 0 and game.content.enemies.wolf.has("parts"), "the wolf has its fang to leave")
	_win(game, "wolf")
	check(Cultivation.vigor_days(game) == 180, "a second win adds to it")
	game.player.vigor_days = 350
	text = _win(game, "wolf")
	check(Cultivation.vigor_days(game) == 360 and text.contains("精进 10 日"), "never above the most")
	text = _win(game, "wolf")
	check(Cultivation.vigor_days(game) == 360 and text.contains("精进已积满"), "full, a win says so")
	var grown := _game()
	_at(grown, 2)
	text = _win(grown, "wolf")
	check(Cultivation.vigor_days(grown) == 0 and grown.content.retellings.lines.vigor_none.any(func(line: String) -> bool: return text.contains(line)), "a foe two sub-stages below leaves none, and the win says so")
	text = _win(grown, "wolf_pack")
	check(Cultivation.vigor_days(grown) == 90, "one a sub-stage below still does")
	# A spar counts the same (the person's own realm and sub-stage).
	var sparring := _game()
	check(Cultivation.gain_vigor(sparring, 0, 0).contains("精进 90 日") and Cultivation.gain_vigor(sparring, 1).contains("精进 90 日"), "an equal or a higher realm gives it")

func _retreats() -> void:
	var plain := _game()
	plain.player.location = "sect"
	plain.player.affiliation = "qingyun"
	var base: Dictionary = plain.retreat_preview(60)
	check(int(base.xp) == 96 and int(base.vigor) == 0 and int(base.vigor_spent) == 0, "two plain months bring 96")
	var keen := _game()
	keen.player.location = "sect"
	keen.player.affiliation = "qingyun"
	keen.player.vigor_days = 30
	var plan: Dictionary = keen.retreat_preview(60)
	# 30 days at 48 × 1.6 = 76 a month and 30 at 48: 76.8 + 48 = 124 (the remainder carried).
	check(int(plan.xp) == 124 and int(plan.vigor) == 0 and int(plan.vigor_spent) == 30, "a month of 精进 in two brings 124 (%d)" % int(plan.xp))
	check(Cultivation.vigor_days(keen) == 30, "a preview spends nothing")
	keen.player.vigor_days = 90
	var text := keen.cultivate(60)
	check(int(keen.player.xp) == 153 and Cultivation.vigor_days(keen) == 30 and text.contains("精进还剩 30 日"), "the retreat spends a day of it for each day (%d, %s)" % [int(keen.player.xp), text])

func _hunts() -> void:
	var game := _game()
	game.player.location = "wild"
	var met := {}
	for round: int in 40:
		game.player.hp = game.player.max_hp
		game.act("hunt")
		if not game.battle.is_empty():
			met[str(game.battle.enemy_id)] = true
			game.battle.clear()
		game.pending_event = {}
	check(not met.is_empty() and not met.has("ying_lang") and not met.has("chiban_bao") and not met.has("chilian_snake"), "a beginner's hunt meets nothing two sub-stages above (%s)" % str(met.keys()))
	# The same kind seldom comes twice running, unless a commission has the player looking for it.
	var fresh := _game()
	fresh.player.location = "wild"
	var row: Array[String] = []
	var sought := 0
	for round: int in 80:
		if round == 40:
			fresh.player.quests = [{"id": "q", "enemy": "wolf_pack", "count": 99, "progress": 0, "deadline": 99999, "template": "hunt", "board": "market", "reward": {"stones": 1, "xp": 1}}]
		fresh.player.hp = fresh.player.max_hp
		fresh.act("hunt")
		if not fresh.battle.is_empty():
			if round < 40:
				row.append(str(fresh.battle.enemy_id))
			elif str(fresh.battle.enemy_id) == "wolf_pack":
				sought += 1
			fresh.battle.clear()
		fresh.pending_event = {}
	var again := 0
	for index: int in range(1, row.size()):
		again += int(row[index] == row[index - 1])
	check(row.size() >= 30 and again * 5 <= row.size(), "the kind met last time seldom comes again at once (%d of %d)" % [again, row.size()])
	check(sought >= 16, "one a commission names is found the sooner (%d of 40)" % sought)
	# Goods only a hunt yields: said where, asked for only when within reach, and their beasts met the sooner.
	var Sources = load("res://scripts/core/sources.gd")
	var line: String = Sources.line(fresh, "shanxiao_pelt")
	check(line.contains("松风岭历练") and line.contains("偷药山魈"), "山魈皮's source names the place and the beast (%s)" % line)
	check(not Sources.within_reach(fresh, "fu_yi") and Sources.line(fresh, "fu_yi").is_empty(), "蝠翼 is neither asked for nor told of before the 古修洞府 is found")
	check(Sources.within_reach(fresh, "huichun_grass") and Sources.within_reach(fresh, "wolf_fang"), "what the valley and the ridge yield may be asked for")
	fresh.player.quests = [{"key": "q", "item": "wolf_fang", "count": 2, "progress": 0}]
	check(fresh.Commissions.sought(fresh, "wolf") and not fresh.Commissions.sought(fresh, "qinglin_snake"), "a commission for fangs has the player looking for wolves")
	fresh.player.quests = [{"key": "q", "item": "huichun_grass", "count": 2, "progress": 0}]
	check(not fresh.Commissions.sought(fresh, "wolf"), "one for herbs does not")
	fresh.player.quests = []
	for day: int in [70, 200, 400, 800]:
		fresh.world.day = day
		check(not fresh.Commissions.offers(fresh, "market").any(func(offer: Dictionary) -> bool: return str(offer.get("item", "")) == "fu_yi"), "the board on day %d asks for nothing out of reach" % day)
	# 一招了结 (combat.gd): a nameless foe the realm has outgrown falls without a duel, and pays all the same.
	var quick := _game()
	_at(quick, 3)
	quick.player.location = "wild"
	var brushed := 0
	for round: int in 30:
		quick.player.hp = quick.player.max_hp
		var stones := int(quick.player.stones)
		var told: String = quick.act("hunt")
		if told.contains("一招便了结"):
			brushed += 1
			check(quick.battle.is_empty() and int(quick.player.stones) > stones and told.contains("斗法获胜"), "one outgrown is finished at once, its stones taken")
		elif not quick.battle.is_empty():
			check(not Cultivation.outgrown(quick, 0, int(quick.content.enemies[str(quick.battle.enemy_id)].get("stage", -1))), "one still worth it is fought")
			quick.battle.clear()
		quick.pending_event = {}
	check(brushed > 0, "some of 30 hunts at 圆满 meet the outgrown")
	quick.player.location = "sect"
	quick.begin_battle("wolf", "event")
	quick.battle.wanted = "x"
	check(not quick.Combat.trifling(quick), "never one a bounty hangs on")
	quick.battle.clear()
	var late := _game()
	# Every one fought, to count what is met.
	late.brush_weak = false
	_at(late, 3)
	late.player.location = "wild"
	var counts := {}
	for round: int in 120:
		late.player.hp = late.player.max_hp
		late.act("hunt")
		if not late.battle.is_empty():
			counts[str(late.battle.enemy_id)] = int(counts.get(str(late.battle.enemy_id), 0)) + 1
			late.battle.clear()
		late.pending_event = {}
	var worthy := int(counts.get("ying_lang", 0)) + int(counts.get("chiban_bao", 0))
	var lesser := int(counts.get("wolf", 0)) + int(counts.get("wolf_pack", 0)) + int(counts.get("qinglin_snake", 0))
	check(worthy > lesser and lesser > 0, "at 圆满 the hunt meets mostly what is still worth it, and the rest now and then (%s)" % str(counts))
	for enemy_id: String in ["ying_lang", "chiban_bao"]:
		var beast: Dictionary = game.content.enemies[enemy_id]
		check(not beast.has("world_flag") and beast.has("stage") and not beast.get("parts", []).is_empty(), "%s can be met again and again, and leaves parts" % beast.name)

func _pages() -> void:
	var game := _game()
	var rogue: Dictionary = game.content.enemies.rogue
	check(Spoils.school(game.content, rogue) == "flame" and Spoils.school(game.content, game.content.enemies.wolf).is_empty(), "a fire 劫修 fights by 叠焰; a beast by no school")
	check(game.content.combat_flow_data.flows.schools.keys().all(func(flow: String) -> bool: return game.content.items.has(Spoils.page(game, flow))), "every school has its page")
	check(game.content.item("canye_flame").category == "treasure", "pages are not swept up when selling everything")
	var wins := 0
	while game.item_count("j:flame_kindle") == 0 and wins < 60:
		_win(game, "rogue")
		wins += 1
	check(game.item_count("j:flame_kindle") == 1 and game.item_count("canye_flame") < 5 and wins >= 5, "five pages join into the school's first 玉简 (%d wins)" % wins)
	check(game.journal_lines().any(func(line: String) -> bool: return line.contains("残页凑齐")), "and the chronicle tells it")
	check(Spoils.next_art(game, "flame") == "flame_feed", "the next five make up the next art")
	game.player.learned.append("flame_feed")
	check(Spoils.next_art(game, "flame") == "flame_burst", "one already learned is passed over")
	for id: String in ["flame_burst", "flame_veil"]:
		game.player.learned.append(id)
	check(Spoils.next_art(game, "flame") == "flame_method", "after the arts, the 心法")

## Batch 2: each of 青云山's three grounds has foes for the early and the late sub-stages of 炼气.
func _grounds() -> void:
	var content = Session.new().content
	for place: String in ["ridge", "wild", "ruin"]:
		var early := 0
		var late := 0
		var human := 0
		for entry: Dictionary in content.locations[place].hunt.table:
			var beast: Dictionary = content.enemies[entry.enemy]
			if int(beast.min_realm) > 0:
				continue
			if int(beast.get("stage", 0)) <= 1:
				early += 1
			else:
				late += 1
			if bool(beast.get("human", false)):
				human += 1
			check(not beast.has("world_flag") and (bool(beast.get("human", false)) or not beast.get("parts", []).is_empty()), "%s leaves parts, or is a human with pages to leave" % beast.name)
		check(early >= 3 and late >= 3 and human >= 1, "%s has three foes or more for each half of 炼气, a human among them (%d, %d, %d)" % [place, early, late, human])
	check(content.locations.ruin.spots.any(func(spot: Dictionary) -> bool: return "hunt" in spot.actions and not spot.has("requires_flag")), "古修洞府 can be hunted around once found")
	for item_id: String in ["zhu_ya", "huoyi_ke", "fu_yi"]:
		check(content.item(item_id).category == "material" and item_id in content.commission_data.templates.values().reduce(func(all: Array, template: Dictionary) -> Array: return all + template.get("items", []), []), "%s is a material the boards ask for" % content.item(item_id).name)

## Batch 2: a den's holder leaves its hoard once, then the den stands empty a year.
func _lairs() -> void:
	var game := _game()
	game.player.realm = 1
	game.player.stage = 0
	game.refresh_realm_stats()
	game.player.location = "ridge"
	check(Spoils.lair_wait(game, "bear_king") == 0 and Spoils.lair_block(game, "bear_king").is_empty(), "the den is held at first")
	var stones := int(game.player.stones)
	var text := _win(game, "bear_king")
	var slips: Array = game.player.items.keys().filter(func(item_id: String) -> bool: return str(item_id).begins_with("j:"))
	check(game.world.lairs.has("bear_king") and slips.size() >= 1 and int(game.player.stones) >= stones + 150 and text.contains("巢里翻出"), "the first fall leaves a 玉简 and 150 stones (%s)" % text)
	check(slips.any(func(item_id: String) -> bool: return int(game.content.item(item_id).get("tier", 0)) == 3), "the 玉简 is of the 玄 tier")
	check(Spoils.lair_wait(game, "bear_king") > 300 and game.start_battle("bear_king").contains("巢穴还空着") and game.battle.is_empty(), "then the den stands empty")
	game.world.day = int(game.world.day) + 360
	check(Spoils.lair_block(game, "bear_king").is_empty(), "a year on another holds it")
	stones = int(game.player.stones)
	text = _win(game, "bear_king")
	check(text.contains("巢穴又空了下来") and not text.contains("巢里翻出") and int(game.player.stones) < stones + 150, "its later falls leave no hoard (%s)" % text)
	var saved: Variant = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and copy.snapshot() == game.snapshot() and Spoils.lair_wait(copy, "bear_king") == Spoils.lair_wait(game, "bear_king"), "the dens are saved and read back the same")
	for bad: Variant in [{"wolf": 3}, {"bear_king": -1}, {"bear_king": int(game.world.day) + 1}, {"bear_king": 1.5}, []]:
		var broken: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
		broken.world["lairs"] = bad
		var kept := _game(5)
		var held := kept.snapshot()
		check(not kept.restore(broken) and kept.snapshot() == held, "a save with dens of %s is refused" % str(bad))
	var fresh := _game()
	var plain: Variant = JSON.parse_string(JSON.stringify(fresh.snapshot()))
	var read := Session.new()
	check(read.restore(plain) and not read.world.has("lairs") and read.snapshot() == fresh.snapshot(), "a journey with no den beaten reads back without the field")

func _saves() -> void:
	var game := _game()
	game.player.vigor_days = 120
	game.add_item("canye_frost", 3)
	var saved: Variant = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and Cultivation.vigor_days(copy) == 120 and copy.item_count("canye_frost") == 3 and copy.snapshot() == game.snapshot(), "精进 and pages are saved and read back the same")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.player.erase("vigor_days")
	var from_before := Session.new()
	check(from_before.restore(old) and Cultivation.vigor_days(from_before) == 0, "a journey from before it starts with none")
	for bad: Variant in [-1, 361, 1.5, "30"]:
		var broken: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
		broken.player.vigor_days = bad
		var kept := _game(5)
		var before := kept.snapshot()
		check(not kept.restore(broken) and kept.snapshot() == before, "a save with 精进 of %s is refused and changes nothing" % str(bad))

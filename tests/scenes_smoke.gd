extends SceneTree
## 对话场面 (data/scenes.json, event_view.gd): the four peers' scenes come in their order and years, one at
## a time; what was chosen is remembered in later lines; every open choice can be taken; and on the screen
## they are told line by line, the people standing in them.
const Session = preload("res://scripts/core/session.gd")
const Store = preload("res://scripts/core/save_store.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Goals = preload("res://scripts/ui/goals.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
var checks := 0
var failures := 0
var main: Control
var data: Dictionary

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))
	# The four peers' scenes; 筑基之前 has its own check.
	for event_id: String in data.events.keys():
		if data.events[event_id].get("group", "") != "peers":
			data.events.erase(event_id)
	_eve()
	_outlaws()
	_omens()
	_ledger()
	_shop()
	_seven()
	_order()
	_moods()
	_words()
	_choices()
	_memory()
	await _screen()
	print("SCENES: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game() -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("同辈", 21, ["metal", "wood", "fire"], "free")
	game.pending_event = {}
	game.player.stones = 500
	return game

func _at(game: Session, event_id: String) -> void:
	var definition: Dictionary = game.content.events[event_id]
	game.player.location = str(definition.location)
	if definition.location == "ruin":
		game.world.flags["found_ruin"] = true
	for condition: Dictionary in definition.conditions:
		if condition.has("year_at_least"):
			game.world.day = maxi(int(game.world.day), Calendar.to_day(int(condition.year_at_least), 5, 5))
		if condition.has("flag"):
			game.world.flags[condition.flag] = true

func _order() -> void:
	check(data.events.size() == 16, "four scenes for each of the four")
	for prefix: String in ["lu", "ye", "wr", "liu"]:
		var years: Array = []
		for step: int in range(1, 5):
			for event_id: String in data.events:
				if data.events[event_id].effects.any(func(effect: Dictionary) -> bool: return effect.get("flag", "") == "%s_s%d" % [prefix, step]):
					for condition: Dictionary in data.events[event_id].conditions:
						if condition.has("year_at_least"):
							years.append(int(condition.year_at_least))
		check(years.size() == 4 and years[0] < years[1] and years[1] < years[2] and years[2] < years[3] and years[3] <= 10, "%s: their years follow each other, within 炼气 (%s)" % [prefix, str(years)])
	var game := _game()
	game.player.location = "market"
	game.Events.check_location(game)
	check(not data.events.has(game.pending_event.get("id", "")), "none in the first year")
	game.world.day = Calendar.to_day(9, 2, 2)
	var seen: Array = []
	var one_day := 0
	for visit: int in 24:
		if visit % 2 == 0:
			game.world.day = int(game.world.day) + 40
		game.pending_event = {}
		game.Events.check_location(game)
		if data.events.has(game.pending_event.get("id", "")):
			seen.append(game.pending_event.id)
			one_day += visit % 2
	check(seen.size() == 3 and "lu_debt" in seen and "ye_dry" in seen and "wr_share" in seen, "at the market one a visit, and nothing before what it follows (%s)" % str(seen))
	check(one_day == 0, "never two on one visit")
	var late := _game()
	late.world.day = Calendar.to_day(15, 1, 2)
	late.player.location = "market"
	late.Events.check_location(late)
	check(not data.events.has(late.pending_event.get("id", "")), "past the fifteenth year they are no longer young together")
	var fresh := Session.new()
	fresh.new_game("在途", 21, ["metal"], "rushi")
	fresh.world.day = Calendar.to_day(3, 2, 2)
	fresh.player.location = "ridge"
	fresh.pending_event = {}
	fresh.Events.check_location(fresh)
	check(fresh.pending_event.get("id", "") != "liu_snow", "not before the opening is behind one")
	for helped: bool in [false, true]:
		var second := _game()
		second.world.day = Calendar.to_day(2, 2, 2)
		if helped:
			second.world.flags["helped_wanderer"] = true
		second.player.location = "ridge"
		second.Events.check_location(second)
		check((second.pending_event.get("id", "") == "liu_snow") == helped, "in the second year he shows his sword only to who healed him (%s)" % helped)
	# One scene opens on the next, also from a save made between them.
	for pair: Array in [["storm_shrine", "look", "storm_smith", "ridge"], ["river_steps", "wade", "river_niche", "wild"]]:
		for choice: Dictionary in _game().content.events[pair[2]].choices:
			var walked := _game()
			walked.player.location = pair[3]
			walked.Events.start(walked, pair[0])
			walked.choose_event(pair[1])
			check(walked.pending_event.get("id", "") == pair[2] and walked.Events.scene(walked).size() >= 4, "%s leads into %s" % [pair[0], pair[2]])
			var kept := Session.new()
			check(kept.restore(JSON.parse_string(JSON.stringify(walked.snapshot()))) and kept.pending_event.get("id", "") == pair[2], "%s waits in a save" % pair[2])
			kept.player.hp = 1
			kept.choose_event(str(choice.id))
			check(kept.pending_event.is_empty() and kept.ended.is_empty() and int(kept.player.hp) >= 1, "%s: %s settles it and kills nobody" % [pair[2], choice.id])
	# Carried home the first time, one wakes to somebody at the bedside, and only the first time.
	for case: Array in [["league", "lamp_nobody", "he_bugui", 3], ["league", "lamp_friend", "lu_chengzhou", 3], ["league", "lamp_inn", "", 3], ["league", "", "", 0], ["qingyun", "", "xu_qinghe", 3]]:
		var beaten := _game()
		beaten.player.affiliation = "qingyun" if case[0] == "qingyun" else ""
		if case[0] == "league":
			beaten.player.location = "market"
			beaten.league_join()
			check(beaten.League.member(beaten), "one of the alliance")
			beaten.pending_event = {}
		for flag: String in ["lamp_nobody", "lamp_friend", "lamp_inn"]:
			beaten.world.flags.erase(flag)
		if not str(case[1]).is_empty():
			beaten.world.flags[case[1]] = true
		var woke: Array[String] = []
		for time: int in 2:
			beaten.player.location = "wild"
			beaten.encounters_enabled = true
			beaten.Combat.begin_battle(beaten, "wolf", "event")
			beaten.player.hp = 1
			beaten.battle.hp = 100000
			beaten.battle.max_hp = 100000
			beaten.Combat.quick(beaten, 80)
			check(beaten.battle.is_empty() and str(beaten.player.location) != "wild", "%s: carried off the field" % str(case))
			woke.append(str(beaten.pending_event.get("id", "")))
			if time == 0 and int(case[3]) > 0:
				var open: Array = beaten.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return beaten.choice_available(choice))
				check(open.size() == (2 if case[0] == "league" else 3) and beaten.Events.scene(beaten).size() >= 5, "%s: words fit what was answered (%d)" % [str(case), open.size()])
				if not str(case[2]).is_empty():
					var before: int = beaten.favor(case[2])
					beaten.choose_event(str(open[-1].id))
					check(beaten.favor(case[2]) > before, "%s: and are remembered" % str(case))
				else:
					beaten.choose_event(str(open[-1].id))
			beaten.pending_event = {}
		check(woke[0] == ("" if int(case[3]) == 0 else ("letter_early" if case[0] == "league" else "carried_gate")) and not woke[1] in ["letter_early", "carried_gate"], "%s: once (%s)" % [str(case), str(woke)])
	# What comes up again and again is opened every way it can be before one comes back.
	var wolves := _game()
	var ways: int = 1 + wolves.content.events.road_wolf.tellings.any.size()
	var heard := {}
	for time: int in ways:
		wolves.Events.start(wolves, "road_wolf")
		heard[wolves.Events.telling(wolves)] = true
		wolves.choose_event("fight")
		wolves.battle = {}
		wolves.chronicle.clear()
		if time == 2:
			var kept := Session.new()
			check(kept.restore(JSON.parse_string(JSON.stringify(wolves.snapshot()))) and kept.world.told == wolves.world.told, "a save remembers how often")
			for wrong: Variant in [[], {"road_wolf:": -1}, {"road_wolf:": "x"}, {"road_wolf:": 1.5}]:
				var broken: Dictionary = JSON.parse_string(JSON.stringify(wolves.snapshot()))
				broken.world.told = wrong
				check(not Session.new().restore(broken), "but not nonsense (%s)" % str(wrong))
			var older: Dictionary = JSON.parse_string(JSON.stringify(wolves.snapshot()))
			older.world.erase("told")
			check(Session.new().restore(older), "and an older save has none")
		wolves.world.day = int(wolves.world.day) + 40
	check(heard.size() == ways, "%d wolves on the road, %d ways of meeting them" % [ways, heard.size()])

## An outlaw's scene carries their name; put off, the same one is found again otherwise, another one afresh.
func _outlaws() -> void:
	var game := _game()
	for event_id: String in ["bounty_found", "bounty_twist"]:
		game.player.quests = []
		game.pending_event = {"id": event_id, "day": int(game.world.day), "values": {"quest": "a", "foe": "鬼影", "board_name": "云溪告示"}}
		var beats: Array = game.Events.scene(game)
		check(beats.any(func(beat: Dictionary) -> bool: return str(beat.get("name", "")) == "鬼影") and not beats.any(func(beat: Dictionary) -> bool: return (str(beat.text) + str(beat.get("name", ""))).contains("{")), event_id + ": the outlaw speaks under their own name")
		check(not game.Events.telling(game).contains("{"), event_id + ": and so do the closing words")
		game.choose_event("wait")
		game.pending_event = {"id": event_id, "day": int(game.world.day), "values": {"quest": "a", "foe": "鬼影", "board_name": "云溪告示"}}
		check(game.Events.scene(game)[0].text != beats[0].text, event_id + ": found again, it goes on from there")
		game.pending_event = {"id": event_id, "day": int(game.world.day), "values": {"quest": "b", "foe": "瘸腿", "board_name": "云溪告示"}}
		check(game.Events.scene(game).is_empty() and game.Events.telling(game).contains("瘸腿"), event_id + ": another outlaw is told otherwise, not played out again")
		game.pending_event = {}
	# An avenger got away from comes back the wiser; a second one is told otherwise. So is a second hunter.
	game.world["grudges"] = []
	for name: String in ["甲", "乙"]:
		game.Feuds._add(game, {"name": name, "enemy": "rogue", "cause": "comrade", "region": "qingyun"})
	var raise := func(event_id: String, grudge: String, foe: String) -> void:
		game.pending_event = {"id": event_id, "day": int(game.world.day), "values": {"grudge": grudge, "foe": foe, "words": str(game.content.feuds.causes.comrade), "pay": "40", "bounty": "300"}}
	raise.call("grudge_ambush", str(game.world.grudges[0].id), "甲")
	var met: Array = game.Events.scene(game)
	check(met.any(func(beat: Dictionary) -> bool: return str(beat.get("name", "")) == "甲" and str(beat.text).contains("我的兄弟")), "an avenger says whose account it is")
	game.player.hp = 60
	game.choose_event("slip")
	raise.call("grudge_ambush", str(game.world.grudges[0].id), "甲")
	check(game.Events.scene(game).any(func(beat: Dictionary) -> bool: return str(beat.text).contains("绳子不够了")), "slipped away from, they bring the ropes they promised")
	game.pending_event = {}
	raise.call("grudge_ambush", str(game.world.grudges[1].id), "乙")
	check(game.Events.scene(game).is_empty() and game.Events.telling(game).contains("我的兄弟"), "another avenger is told otherwise, and still says why")
	raise.call("bounty_hunter", "", "杀手")
	check(game.Events.scene(game).size() == 4 and game.Events.telling(game).contains("300"), "a hunter looks twice at the picture and names the price")
	game.pending_event = {}
	for clue: String in ["humble_spring", "humble_echo", "humble_temper"]:
		game.pending_event = {"id": clue, "day": int(game.world.day)}
		var first: Array = game.Events.scene(game)
		game.choose_event("later")
		game.pending_event = {"id": clue, "day": int(game.world.day)}
		check(first.size() > 2 and game.Events.scene(game)[0].text != first[0].text, clue + ": followed up later, it is not found anew")
		game.pending_event = {}

## What sleeps under the valley's spring gives signs of itself years before it wakes: a scale in the stream, taken
## to 沈墨 (who has a drawer of them), and remembered when the spring runs hot. Slain, it gives none.
func _omens() -> void:
	var game := _game()
	game.world.flags["rushi_done"] = true
	game.world.day = 2 * 360 + 40
	var open := func(event_id: String) -> bool:
		var definition: Dictionary = game.content.events[event_id]
		return game.Events.open_for(game, event_id, {"occurrence": 0}, int(game.world.day)) and game.Events.all_met(game, definition.get("conditions", []))
	check(open.call("spring_scale") and not open.call("spring_drawer"), "a scale lies in the stream; 沈墨 has nothing to be asked yet")
	var hot := func() -> bool:
		game.pending_event = {"id": "spring_omen", "day": int(game.world.day)}
		var told: bool = game.Events.scene(game).any(func(beat: Dictionary) -> bool: return str(beat.text).contains("最底下那一格"))
		game.pending_event = {}
		return told
	check(not hot.call(), "nothing to remember without it")
	game.pending_event = {"id": "spring_scale", "day": int(game.world.day)}
	game.choose_event("keep")
	game.pending_event = {}
	game.world.people["shen_mo"] = {"met": true}
	check(open.call("spring_drawer") and hot.call(), "taken along, it is shown at the pharmacy and remembered at the hot spring")
	game.world.flags["serpent_slain"] = true
	check(not open.call("spring_drawer") and not open.call("spring_fish"), "once it is slain there are no more signs")

## 钱货郎's shop: four scenes of the road, for who belongs to no sect, and a share in it that pays.
func _shop() -> void:
	var game := _game()
	game.player.affiliation = ""
	game.world.storylines["rushi"] = {"state": "done", "step": 0, "since": 0}
	game.world.day = 400
	var open := func(event_id: String) -> bool:
		var definition: Dictionary = game.content.events[event_id]
		return game.Events.all_met(game, definition.conditions) and not game.Events._too_soon(game, definition.apart, int(game.world.day))
	check(open.call("qian_sign") and not open.call("xu_dew"), "the peddler sits down by who has no sect, and the ledger stays shut")
	game.player.affiliation = "qingyun"
	check(not open.call("qian_sign"), "and not by a disciple")
	game.player.affiliation = ""
	game.player.stones = 10
	for told: Array in [["qian_sign", 400, "share"], ["qian_needle", 800, "many"], ["qian_open", 1500, "feet"], ["qian_road", 2200, "dividend"]]:
		game.world.day = int(told[1])
		check(open.call(str(told[0])), "%s may be told" % told[0])
		game.pending_event = {}
		game.Events.start(game, str(told[0]))
		check(game.Events.scene(game).size() >= 6, "%s is a scene of its own" % told[0])
		game.choose_event(str(told[2]))
		check(game.pending_event.get("id", "") != told[0], "%s is answered" % told[0])
	check(game.has_flag("qian_s4") and int(game.player.stones) == 36, "ten stones put in come back as thirty-six")

## What became of 百草门's six, by what the player told 松翁: each has its own scene, over a year after.
func _seven() -> void:
	for told: Array in [["baicao_merged", "baicao_slope", "baicao_door"], ["baicao_gone", "baicao_door", "baicao_slope"]]:
		var game := _game()
		game.world.day = 1000
		game.player.location = "ridge"
		game.world.storylines["baicao_seven"] = {"state": "active", "step": 3, "since": 1000, "begun": true, "base": {}}
		game.pending_event = {}
		game.Storylines.update(game)
		check(game.pending_event.get("id", "") == "baicao_choice", "the old man asks")
		game.choose_event({"baicao_merged": "merge", "baicao_gone": "disband"}[told[0]])
		check(game.has_flag(told[0]), "and is answered")
		game.pending_event = {}
		var may := func(event_id: String) -> bool:
			var definition: Dictionary = game.content.events[event_id]
			return game.Events.all_met(game, definition.conditions) and not game.Events._too_soon(game, definition.apart, int(game.world.day))
		check(not may.call(told[2]), "%s is not told of the other end" % told[2])
		check(not may.call(told[1]), "nor %s the day it was settled" % told[1])
		game.world.day = 1401
		check(may.call(told[1]), "%s is told in its time" % told[1])
		game.pending_event = {}
		game.Events.start(game, str(told[1]))
		check(game.Events.scene(game).size() >= 5 and game.pending_definition().choices.size() == 3, "as a scene")

## 许清和's ledger: four scenes of the outer sect, each years after the last, for its disciples only.
func _ledger() -> void:
	var game := _game()
	var open := func(event_id: String) -> bool:
		var definition: Dictionary = game.content.events[event_id]
		return game.Events.all_met(game, definition.conditions) and not game.Events._too_soon(game, definition.get("apart", {}), int(game.world.day)) and str(game.world.events.get(event_id, {}).get("state", "")) != "applied"
	var enter := func(event_id: String, choice: String) -> void:
		check(open.call(event_id), event_id + " may be told")
		game.pending_event = {}
		game.Events.start(game, event_id)
		check(game.Events.scene(game).size() >= 5 and str(game.pending_event.id) == event_id, event_id + " is a scene of its own")
		game.choose_event(choice)
		game.pending_event = {}
	game.world.storylines["rushi"] = {"state": "done", "step": 0, "since": 0}
	game.world.day = 400
	var was := int(game.world.people.xu_qinghe.relation) if game.world.people.has("xu_qinghe") else 0
	check(open.call("xu_dew") == (game.affiliation() == "qingyun") and not open.call("xu_list"), "it is told in the sect, from the beginning")
	if game.affiliation() != "qingyun":
		game.player.affiliation = "qingyun"
	game.player.items["ninglu_grass"] = 2
	game.pending_event = {"id": "xu_dew", "day": 400}
	game.choose_event("pay")
	check(str(game.pending_event.get("id", "")) == "xu_dew" and int(game.player.items.ninglu_grass) == 2, "three stalks are three")
	game.player.items["ninglu_grass"] = 3
	enter.call("xu_dew", "pay")
	check(int(game.player.items.get("ninglu_grass", 0)) == 0 and int(game.world.people.xu_qinghe.relation) == was + 10, "a dead man's debt is paid")
	game.world.day = 800
	enter.call("xu_list", "watch")
	check(not open.call("xu_night"), "the missing pill is a matter of later years")
	game.world.day = 1500
	enter.call("xu_night", "stand")
	game.world.day = 2200
	game.Events.start(game, "xu_page")
	var offered: Array = game.content.events.xu_page.choices.filter(func(choice: Dictionary) -> bool: return game.Events.all_met(game, choice.get("conditions", [])))
	check(offered.size() == 3 and str(offered[0].id) == "kept", "who promised to mind the window is held to it")
	game.choose_event("kept")
	check(game.has_flag("xu_s4") and game.pending_event.get("id", "") != "xu_page", "and so it ends")

## 筑基之前 (storylines.json eve): at 炼气圆满 the ferry, the ridge and the inn, each answer open, each
## remembered; the old man on the ridge is fought or heard out, and once 筑基 he has something to ask.
func _eve() -> void:
	check(ArtLibrary.standing("pei_sanhui") != null, "裴三回 can stand in his scene")
	var answers := {"sword": "拿本事垫底", "people": "喝醉那个", "open": "没想好"}
	for answer: String in answers:
		var game := _game()
		game.Storylines.update(game)
		check(game.story_state("eve") == "" and game.next_breakthrough().size() > 0, "nothing of it before 炼气圆满")
		game.player.stage = 3
		game.player.xp = 5000
		game.refresh_realm_stats()
		game.Storylines.update(game)
		check(game.story_at("eve", "ground"), "at 炼气圆满 the ferry sends word")
		game.player.location = "ferry"
		game.Storylines.update(game)
		check(game.pending_event.get("id", "") == "eve_ground", "and asks its question there")
		game.choose_event(answer)
		game.Storylines.update(game)
		check(game.story_at("eve", "pei") and int(game.player.xp) >= 5450, "any answer goes on (%s)" % answer)
		game.pending_event = {}
		game.player.location = "ridge"
		game.world.day = int(game.world.day) + 1
		game.Storylines.update(game)
		check("\n".join(game.Events.scene(game).map(func(beat: Dictionary) -> String: return beat.text)).contains(answers[answer]), "裴三回 has heard what was answered (%s)" % answer)
		game.choose_event("later")
		check(game.story_at("eve", "pei") and game.pending_event.is_empty(), "he can be put off")
		game.world.day = int(game.world.day) + 1
		game.Storylines.update(game)
		check(game.Events.scene(game)[0].text.contains("另一只") and game.Events.telling(game).contains("想好了"), "put off, he goes on from there")
		if answer == "sword":
			game.choose_event("fight")
			check(game.battle.get("enemy_id", "") == "pei_sanhui", "or fought")
			# Lost: the next day he remembers, and the save does too.
			game.battle = {}
			game.world.day = int(game.world.day) + 1
			game.Storylines.update(game)
			var kept := Session.new()
			check(kept.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "the second visit can be saved")
			for each: Session in [game, kept]:
				check(each.pending_event.get("id", "") == "eve_pei" and each.Events.scene(each)[1].text == "“还来？”" and each.Events.telling(each).contains("这回别想"), "beaten, he speaks of the last time")
			game.choose_event("fight")
			game.battle = {}
			game.Storylines.record(game, "win:pei_sanhui")
		else:
			game.choose_event("ask")
		game.Storylines.update(game)
		check(game.has_flag("eve_pei") and not game.story_at("eve", "pei"), "beaten or heard out, he sees one off")
		game.world.day = int(game.world.day) + 301
		game.add_item("foundation_pill", 1)
		game.player.location = "sect"
		game.advance_days(1)
		game.Storylines.update(game)
		check(game.story_at("eve", "night"), "with the pill at hand 陆承舟 lays a table")
		check(Session.new().restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "all of it can be saved")
		game.pending_event = {}
		game.player.location = "town"
		game.Storylines.update(game)
		check(game.pending_event.get("id", "") == "eve_night", "at the inn where it began")
		# Who has a story with one has a place at the table: 许清和 of the sect, the peddler of the road; who has
		# gone north sends his wine.
		var seated := func() -> Array: return game.Events.scene(game).map(func(beat: Dictionary) -> String: return str(beat.get("who", "")))
		var alone: int = game.Events.scene(game).size()
		for flag: String in ["qian_s1", "xu_s1", "liu_s1"]:
			game.Events.apply(game, [{"flag": flag}])
		check("peddler" in seated.call() and "wounded" in seated.call() and ("xu_qinghe" in seated.call()) == (game.affiliation() == "qingyun"), "those one has met are there")
		game.Events.apply(game, [{"flag": "liu_s4"}])
		check(not "wounded" in seated.call() and game.Events.scene(game).size() > alone, "and the wine of the one who is not")
		game.choose_event({"sword": "promise", "people": "sleep", "open": "bridge"}[answer])
		game.Storylines.update(game)
		check(game.story_state("eve") == "done", "and that is the end of it")
		game.player.realm = 1
		game.player.stage = 0
		game.refresh_realm_stats()
		game.pending_event = {}
		game.player.location = "ridge"
		game.Events.check_location(game)
		check(game.pending_event.get("id", "") == "pei_fourth", "once 筑基, he asks what it is like")
		game.choose_event("guard" if answer == "people" else "rest")
		check(game.has_flag("pei_done") == (answer == "people"), "and the fourth pill is taken or left")
		game.pending_event = {}
		game.player.location = "town"
		game.Events.check_location(game)
		check(game.pending_event.get("id", "") == "eve_after", "and at the inn the same table waits")
		check(game.Events.scene(game).any(func(beat: Dictionary) -> bool: return str(beat.get("who", "")) == "peddler"), "with the same people round it")
		game.choose_event("sit")
	var past := _game()
	past.player.realm = 1
	past.refresh_realm_stats()
	past.Storylines.update(past)
	check(past.story_state("eve") == "", "one already past 炼气 is not called back")

func _moods() -> void:
	# Every feeling written into a line can be drawn, and every figure's head is known.
	var kinds: Array = preload("res://scripts/ui/mood.gd").KINDS
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))
	var felt := {}
	for event_id: String in all.told.keys() + all.events.keys():
		var holder: Variant = all.told.get(event_id, all.events.get(event_id, {}))
		for beat: Dictionary in (holder if holder is Array else holder.get("scene", [])):
			if beat.has("mood"):
				felt[beat.mood] = true
				var who := str(beat.get("figure", beat.get("who", "")))
				check(beat.mood in kinds and not who in ["", "me"] and ArtLibrary.standing(who) != null, "%s: %s can be shown (%s)" % [event_id, beat.mood, who])
	check(felt.size() == kinds.size(), "each is used somewhere (%s)" % [felt.keys()])
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	for file: String in DirAccess.get_files_at("res://assets/art/standing"):
		if file.ends_with(".png"):
			check(art.standing_heads.has(file.get_basename()), file + " has its head measured")

func _words() -> void:
	var game := _game()
	game.world.day = Calendar.to_day(2, 6, 1)
	game.world.flags["helped_wanderer"] = true
	game.player.location = "sect"
	var heard: String = game.Events.hear_word(game)
	check(not heard.is_empty() and data.events.values().any(func(definition: Dictionary) -> bool: return definition.word == heard), "word comes of a scene waiting elsewhere (%s)" % heard)
	var more: Array = []
	for time: int in 6:
		more.append(game.Events.hear_word(game))
	check(not heard in more and more.count("") == 3, "each only once (%s)" % str(more))
	check(game.chronicle.format(game.chronicle.entries.back(), game.content).length() > 10, "and the chronicle keeps the words")
	var near := _game()
	near.world.day = Calendar.to_day(2, 6, 1)
	near.player.location = "market"
	for time: int in 6:
		var word: String = near.Events.hear_word(near)
		check(word.is_empty() or word == data.events.liu_snow.word, "nothing is sent of what waits where one stands (%s)" % word)
	check(Session.new().restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "heard words can be saved")
	# Two waited; meeting the first does not send the second away from a player already told to come.
	for told: bool in [true, false]:
		var twice := _game()
		twice.world.day = Calendar.to_day(2, 6, 1)
		if told:
			twice.world.flags["lu_debt_heard"] = true
		twice.Events.start(twice, "liu_snow")
		twice.choose_event("drink")
		twice.pending_event = {}
		twice.player.location = "market"
		twice.Events.check_location(twice)
		check((twice.pending_event.get("id", "") == "lu_debt") == told, "a scene one was told of is there on arrival (%s: %s)" % [told, twice.pending_event.get("id", "")])
	var goals: Array = Goals.current(game).filter(func(goal: Dictionary) -> bool: return str(goal.id).begins_with("scene:"))
	check(goals.size() == 4 and str(goals[0].title).begins_with("有人在等"), "those who wait are among the goals (%d)" % goals.size())
	game.Events.start(game, "liu_snow")
	game.choose_event("drink")
	check(Goals.current(game).filter(func(goal: Dictionary) -> bool: return str(goal.id).begins_with("scene:")).size() == 3, "and leave them once met")

func _choices() -> void:
	for event_id: String in data.events:
		var definition: Dictionary = data.events[event_id]
		for beat: Dictionary in definition.scene:
			var who := str(beat.get("who", ""))
			check(who in ["", "me"] or ArtLibrary.standing(who) != null, "%s: %s can stand in it" % [event_id, who])
		for choice: Dictionary in definition.choices:
			var game := _game()
			for item_id: String in ["huichun_grass", "liaoshang_pill"]:
				game.add_item(item_id, 6)
			_at(game, event_id)
			game.Events.start(game, event_id)
			var person := ""
			for effect: Dictionary in definition.effects:
				if effect.has("meet"):
					person = effect.meet
			var before := game.favor(person)
			check(game.choice_available(choice) and game.Events.scene(game).size() >= 3, "%s: %s is open" % [event_id, choice.id])
			game.choose_event(str(choice.id))
			check(game.pending_event.get("id", "") != event_id and game.favor(person) != before, "%s: %s settles it and moves them" % [event_id, choice.id])
			var fights: bool = choice.effects.any(func(effect: Dictionary) -> bool: return effect.has("battle"))
			check(fights == not game.battle.is_empty(), "%s: %s fights only if it says so" % [event_id, choice.id])
			var other := Session.new()
			check(other.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "%s: %s can be saved" % [event_id, choice.id])

func _memory() -> void:
	for pair: Array in [["lu_sword", "lu_told", "过年我回家"], ["lu_sword", "lu_hidden", "冬衣"], ["lu_sword", "lu_brothers", "瘦了"], ["ye_notes", "ye_truth", "头一页别撕"], ["liu_north", "liu_side", "那天你没走"], ["liu_north", "liu_sheath", "乌木鞘"]]:
		for held: bool in [true, false]:
			var game := _game()
			_at(game, pair[0])
			if held:
				game.world.flags[pair[1]] = true
			game.pending_event = {"id": pair[0], "day": int(game.world.day)}
			var said := "\n".join(game.Events.scene(game).map(func(beat: Dictionary) -> String: return beat.text))
			check(said.contains(pair[2]) == held, "%s remembers %s only if it was so" % [pair[0], pair[1]])

func _texts() -> String:
	return "\n".join(main.center.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return not label.is_queued_for_deletion()).map(func(label: Label) -> String: return label.text))

func _standing() -> Array:
	return main.scene_layer.get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Standing") and not node.is_queued_for_deletion())

func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	main._unhandled_key_input(event)

func _screen() -> void:
	root.size = Vector2i(1920, 1080)
	main = load("res://scenes/main.tscn").instantiate()
	var path := "res://.godot/scenes_test_%d" % Time.get_ticks_usec()
	main.manual_store = Store.new(path + "/manual")
	main.auto_store = Store.new(path + "/auto")
	main.settings_path = path + "/settings.cfg"
	main.guide_path = path + "/guide.cfg"
	root.add_child(main)
	await process_frame
	main.guide_enabled = false
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": [], "flaws": []}
	main.begin()
	main.story = {}
	main.render()
	check(main.session.pending_event.id == "rushi_inn" and _texts().contains("玉扳指") and _standing().is_empty(), "the opening is told from its first line, nobody there yet")
	main.scene_on()
	check(_texts().contains("掌柜") and _texts().contains("掉色"), "a stranger speaks under his name")
	_press(KEY_SPACE)
	check(_texts().contains("陆承舟") and _standing().size() == 1 and _standing()[0].modulate == Color.WHITE and main.scene_layer.visible, "陆承舟 stands in the inn as he speaks")
	var mood: Control = _standing()[0].get_node_or_null("Mood")
	check(mood != null and mood.kind == "sweat" and mood.size.x > 100.0 and mood.size.y > 100.0 and mood.time < 1.0, "sweating, on a layer as large as he is (%s)" % [mood.size if mood else null])
	main.render()
	check(_standing()[0].get_node("Mood").time >= 5.0, "drawn again, the line does not make him start again")
	main.scene_on()
	check(_standing().size() == 1 and _standing()[0].modulate != Color.WHITE, "and in the shade while another does")
	check(not main.center.find_children("*", "Button", true, false).any(func(button: Button) -> bool: return button.text.contains("回房歇息")), "no choice before all is said")
	_press(KEY_SPACE)
	check(main.center.find_children("*", "Button", true, false).any(func(button: Button) -> bool: return button.text.contains("回房歇息")) and not main._telling_scene(), "then the choice")
	main.choose("watch")
	# A line may move the scene elsewhere: under the river nobody of the boat stands about.
	main.session.pending_event = {"id": "river_mark", "day": int(main.session.world.day)}
	main.render()
	for line: int in 5:
		main.scene_on()
	check(_standing().size() == 1 and main._telling_art().contains("ferry_fullscreen"), "老艄公 on his boat")
	main.scene_on()
	check(_standing().is_empty() and main._telling_art().contains("riverbed") and main.backdrop.texture.resource_path.contains("riverbed"), "then the river's bed, alone")
	_press(KEY_ESCAPE)
	check(main._telling_art().contains("riverbed") and not main._telling_scene(), "where the choice is made")
	main.session.pending_event = {"id": "ye_dry", "day": int(main.session.world.day)}
	main.render()
	check(main.scene_step == 0 and main._telling_art().contains("market_pharmacy"), "the next scene starts from its beginning, in its own place")
	main.scene_on()
	main.scene_on()
	main.scene_on()
	check(_standing().size() == 2, "two who argue stand face to face")
	_press(KEY_ESCAPE)
	check(not main._telling_scene() and _texts().contains("你来说"), "Esc goes to the choice")
	# Moments without a choice are played out once written down, one after another, and then what waits is met.
	main.session.log_event("event", {"event": "meet_shen", "part": "chronicle"})
	main.session.log_event("event", {"event": "ferry_boatman", "part": "chronicle"})
	main._stage_story(int(main.session.chronicle.added) - 2)
	check(main._telling_scene() and main.scene_step == 0 and _texts().contains("柜台") and main._telling_art().contains("market_pharmacy"), "meeting 沈墨 is played out from its first line")
	for line: int in 4:
		_press(KEY_SPACE)
	check(_standing().size() == 1 and _texts().contains("沈墨"), "he leans over the counter")
	_press(KEY_SPACE)
	check(not main._telling_scene() and _texts().contains("看心情") and main.center.find_children("*", "Button", true, false).size() == 1, "and it closes on its last words")
	main.close_story()
	check(main._telling_scene() and main.scene_step == 0 and _texts().contains("跟水说话") and main._telling_art().contains("ferry_dock"), "then the boatman")
	_press(KEY_ESCAPE)
	main.close_story()
	check(main.story.is_empty() and main._telling_scene() and main.session.pending_event.id == "ye_dry", "and after that what was waiting")
	main.queue_free()
	await process_frame

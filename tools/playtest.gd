extends SceneTree
## A first journey played headless the way a new player would: the guided start, then the current goals
## (data/goals.json, goals.gd) and the storylines, commissions, gathering and selling for stones, duels,
## retreats, the 筑基丹 and the breakthrough, and some years after. Over a long life it ticks the 出关
## reminders a player would and keeps those appointments, explores the caves a storyline's finding lies
## in, takes up the once-only things people offer, and gathers what 照川城's 阵枢 asks. Everything the player would read is
## printed with the date, and each action is charged the seconds a player would spend on it, to judge
## pacing. Only rules are used; no window is opened.
## Usage: godot --headless --path . --script res://tools/playtest.gd [-- <seed> <years> [random|poor|ordinary|good] [cultivate|social|explore] [sect|wanderer]]
## The route: join 青云 after the opening (sect), or stay a 散修 who joins 天南散修盟, lives by 云溪's branch room
## and rents a lodge, and at 金丹 with standing retreats in 北岳's 灵窟 (wanderer).
const Sources = preload("res://scripts/core/sources.gd")
const Session = preload("res://scripts/core/session.gd")
const Goals = preload("res://scripts/ui/goals.gd")
const Calendar = preload("res://scripts/core/calendar.gd")

# Seconds a player spends: clicking and reading the outcome.
const COST := {"travel": 8, "act": 6, "retreat": 12, "talk": 8, "event": 20, "duel_turn": 7, "quick": 3, "menu": 4, "breakthrough": 25, "study": 6, "story": 12}

var s: Session
var seconds := 0
var clicks := 0
var duels := 0
var last_goals := ""
var marks := {}
var reported_year := -1
var log_lines := 0
var strategy := "cultivate"
var route := "sect"
var decisions := 0
var milestone_days := {}
# The step cap of the main loop; reaching it means the journey did not finish in the steps allowed.
const STEP_CAP := 20000
# Measuring (docs/MCS_ROADMAP_20261028.md, batch 0): what each kind of step cost, by the label of the
# action it ended in — {"count", "days", "usec"} — overall and per realm; the longest run of one label;
# fights won against foes the realm has outgrown; and the slowest steps.
var last_label := ""
var seeking_vigor := false
# Wins that left no 精进: the foe was two sub-stages or more beneath the player.
var worthless := 0
var actions := {}
var by_realm := {}
var streak_label := ""
var streak := 0
var longest := {}
var outgrown := {}
var slowest: Array = []
var started_usec := 0
var losses := 0
var breakthrough_failures := 0
# Everyday options of anyone (people.gd, bonds.gd): not what a storyline asks.
const EVERYDAY := ["talk", "gift", "help", "companion", "consult", "disciple", "instruct", "invite_help", "invite_spar", "sworn", "teach", "inspect", "trade", "threaten", "rob", "debate"]
var stuck := 0
# The check of the saves on the way (_do).
var done := 0
var reader: Session = null
var last_result := ""
# Appointments already kept ("event:day" of the window's opening).
var kept := {}
# Story steps found idle on arrival, not travelled for again until a day ("story:step" -> day).
var idle := {}
# Guardians faced again in a row, by cave.
var tries := {}
# Fights a choice has started ("event:choice" -> times): after a few, another way is taken if there is one.
var fights := {}
# Caves given up on until a day (cave id -> day), when a room barred the way.
var barred := {}
# Where each storyline finding lies: flag -> [cave, room] (a room's own finding or its guardian's flag).
var findings := {}
# The occasions a player plans a life around and ticks before a long retreat (the rest are left to chance).
const APPOINTMENTS := ["qianlong_entry", "tiannan_contest_", "five_sects_entry", "jianya_open", "chenxia_gathering", "wenren_sail_day", "ye_deadline", "chixia_season", "wanjian_season"]
# The world flags worth reporting at the end of a long life (batches 4–6).
const REPORTED := ["guest_chixiao", "guest_changqing", "guest_canglan", "guest_xuanyue", "ye_cure", "ye_forbidden", "ye_letgo", "ye_late", "wenren_found_alive", "wenren_found_dead", "zhaochuan_seen", "guzhan_cleared", "pillar_cleared", "shouchuan_joined", "shouchuan_refused", "shouchuan_pact", "wen_testimony", "wen_diary", "zhaochuan_entered", "rift_seen", "truth_public", "truth_kept", "path_reopen", "path_replace", "path_self", "wuzong_champion", "tiannan_champion"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 else 20261017
	var years := int(args[1]) if args.size() > 1 else 12
	s = Session.new()
	s.encounters_enabled = true
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var roots: Array = s.roll_roots(rng)
	var born: Dictionary = s.roll_talents(rng, roots)
	var opening := str(args[2]) if args.size() > 2 else "random"
	strategy = str(args[3]) if args.size() > 3 else "cultivate"
	route = str(args[4]) if args.size() > 4 else "sect"
	var challenge := str(args[5]) if args.size() > 5 else ""
	if not route in ["sect", "wanderer"]:
		printerr("Route must be sect or wanderer")
		quit(1)
		return
	if not strategy in ["cultivate", "social", "explore", "alchemy"]:
		printerr("Strategy must be cultivate, social, explore or alchemy")
		quit(1)
		return
	if not opening in ["random", "poor", "ordinary", "good"]:
		printerr("Opening must be random, poor, ordinary or good")
		quit(1)
		return
	if opening != "random":
		roots = ["metal", "wood", "water", "fire", "earth"] if opening == "poor" else (["metal", "wood", "water"] if opening == "ordinary" else ["metal"])
		born = {"talents": [], "flaws": []}
	s.new_game("试玩", seed_value, roots, "rushi", born, challenge)
	for cave_id: String in s.content.cave_data:
		for room: Dictionary in s.content.cave_data[cave_id].rooms:
			if room.has("flag"):
				findings[str(room.flag)] = [cave_id, str(room.id)]
			if room.has("guardian"):
				var guarded: String = str(s.content.enemies[str(room.guardian)].get("world_flag", ""))
				if not guarded.is_empty():
					findings[guarded] = [cave_id, str(room.id)]
	_say("START", "灵根 %s（%s）· 天赋 %s · 缺陷 %s · 资质 %s" % [s.root_title(), ", ".join(roots), ", ".join(s.player.talents), ", ".join(s.player.flaws), str(s.aptitude().get("name", s.aptitude()))])
	_chronicle_since(0)
	var guard := 0
	started_usec = Time.get_ticks_usec()
	while s.ended.is_empty() and int(s.world.day) < years * Calendar.DAYS_PER_YEAR and guard < STEP_CAP:
		guard += 1
		decisions = guard
		_goals()
		_year_report()
		var mark: int = s.chronicle.added
		var day_before := int(s.world.day)
		var realm_before := int(s.player.realm)
		var usec_before := Time.get_ticks_usec()
		last_label = "OTHER"
		_step()
		_measure(realm_before, int(s.world.day) - day_before, Time.get_ticks_usec() - usec_before, mark)
		_chronicle_since(mark)
	_say("END", "%s · %s · 灵石 %d · 现实约 %d 分钟、%d 次点击、%d 场斗法 · 结局 %s" % [s.time_name(), s.realm_name(), int(s.player.stones), seconds / 60, clicks, duels, str(s.ended.get("kind", "无"))])
	for key: String in marks:
		print("MARK %s: %s" % [key, marks[key]])
	print("PLAYTEST_RESULT ", JSON.stringify({"seed":seed_value,"opening":opening,"strategy":strategy,"route":route,"day":int(s.world.day),"realm":int(s.player.realm),"stones":int(s.player.stones),"estimated_minutes":float(seconds)/60.0,"clicks":clicks,"duels":duels,"steps":guard,"guard_exhausted":guard>=STEP_CAP,"wall_seconds":float(Time.get_ticks_usec()-started_usec)/1000000.0,"actions":actions,"by_realm":by_realm,"longest_streak":longest,"outgrown_fights":outgrown,"worthless_wins":worthless,"vigor_left":s.Cultivation.vigor_days(s),"decision_checks":checks,"slowest_steps":slowest,"milestone_days":milestone_days,"losses":losses,"breakthrough_failures":breakthrough_failures,"early_serpent":s.Storylines.deed_count(s,"win:serpent")>0,"aftermath":s.story_state("valley_aftermath"),"recovery":s.story_state("valley_recovery"),"flags":REPORTED.filter(func(flag: String) -> bool: return s.has_flag(flag)),"mirror":str(s.Storylines.current_step(s, "mirror").get("id", s.story_state("mirror"))),"dao":s.Dao.state(s).xp,"alchemy":{"brews":brewed,"pill_income":pill_income,"recipes":s.known_recipes()}}))
	quit(0)

# --- Reporting ------------------------------------------------------------------------------------

## Each person's options, worked out once a step: nothing changes them until the bot acts, and every
## action ends the step. Asking every person present again for each storyline goal was most of a step's
## time in a city (docs/MCS_ROADMAP_20261028.md, batch 0).
var options_cache := {}
var options_step := -1

func _options(person_id: String) -> Array[Dictionary]:
	if options_step != decisions:
		options_cache.clear()
		options_step = decisions
	if not options_cache.has(person_id):
		options_cache[person_id] = s.npc_options(person_id)
	return options_cache[person_id]

## Time spent in each of the step's decision checks, so the bot's own cost can be told from the game's.
var checks := {}

func _check(name: String, decide: Callable) -> bool:
	var before := Time.get_ticks_usec()
	var taken: bool = decide.call()
	var entry: Dictionary = checks.get_or_add(name, {"calls": 0, "usec": 0, "taken": 0})
	entry.calls = int(entry.calls) + 1
	entry.usec = int(entry.usec) + Time.get_ticks_usec() - before
	entry.taken = int(entry.taken) + (1 if taken else 0)
	# FANTU_TRACE=<year>: from that year on, say which decision each step took.
	if taken and not OS.get_environment("FANTU_TRACE").is_empty() and s.Calendar.year(int(s.world.day)) >= int(OS.get_environment("FANTU_TRACE")):
		print("TRACE %s @ %s" % [name, str(s.player.location)])
	return taken

## A step done: its label's count, days and time, overall and in the realm it began in; the run of one
## label; fights won against foes of a realm below the player's; the slowest steps kept, ten at most.
func _measure(realm: int, days: int, usec: int, mark: int) -> void:
	for table: Dictionary in [actions, by_realm.get_or_add(str(realm), {})]:
		var entry: Dictionary = table.get_or_add(last_label, {"count": 0, "days": 0, "usec": 0})
		entry.count = int(entry.count) + 1
		entry.days = int(entry.days) + days
		entry.usec = int(entry.usec) + usec
	streak = streak + 1 if last_label == streak_label else 1
	streak_label = last_label
	if streak > int(longest.get(last_label, 0)):
		longest[last_label] = streak
	var count := mini(int(s.chronicle.added) - mark, s.chronicle.entries.size())
	for entry: Dictionary in s.chronicle.entries.slice(-count) if count > 0 else []:
		if str(entry.id) == "vigor_none":
			worthless += 1
		if str(entry.id) == "battle_victory":
			var enemy: Dictionary = s.content.enemies.get(str(entry.get("args", {}).get("enemy", "")), {})
			if not enemy.is_empty() and int(enemy.min_realm) < realm:
				var key := "%d:%s" % [realm, str(enemy.name)]
				outgrown[key] = int(outgrown.get(key, 0)) + 1
	slowest.append({"label": last_label, "msec": usec / 1000, "day": int(s.world.day)})
	slowest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.msec) > int(b.msec))
	if slowest.size() > 10:
		slowest.resize(10)

func _say(kind: String, text: String) -> void:
	log_lines += 1
	# The step is measured under the last action it reported (_measure); lines that only inform do not count.
	if not kind in ["GOALS", "YEAR", "TOLD", "START", "END", "STUCK"]:
		last_label = kind
	print("[%s | %s 修为%d 灵石%d 气血%d/%d | %d分] %s: %s" % [s.time_name() if s.player.size() > 0 else "", s.realm_name(), int(s.player.xp), int(s.player.stones), int(s.player.hp), int(s.player.max_hp), seconds / 60, kind, text.replace("\n", " / ")])

func _charge(kind: String, times: int = 1) -> void:
	seconds += int(COST[kind]) * times
	clicks += times

func _mark(key: String) -> void:
	if not marks.has(key):
		milestone_days[key] = int(s.world.day)
		marks[key] = "%s，%s，现实约 %d 分钟，%d 次点击" % [s.time_name(), s.realm_name(), seconds / 60, clicks]

func _goals() -> void:
	var lines: Array[String] = []
	for goal: Dictionary in Goals.current(s):
		lines.append("%s：%s" % [goal.title, goal.text])
	var text := " ‖ ".join(lines)
	if text != last_goals:
		last_goals = text
		_say("GOALS", text)

func _year_report() -> void:
	var year := int(s.world.day) / Calendar.DAYS_PER_YEAR
	if year != reported_year:
		reported_year = year
		# PLAYTEST_KEEP=<folder>: a snapshot of every year, for tools/monkey.gd to start from.
		var folder := OS.get_environment("PLAYTEST_KEEP")
		if not folder.is_empty():
			DirAccess.make_dir_recursive_absolute(folder)
			var file := FileAccess.open(folder.path_join("%s_%d_%d.json" % [route, int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0, year + 1]), FileAccess.WRITE)
			file.store_string(JSON.stringify(s.snapshot()))
			file.close()
		_say("YEAR", "第 %d 年开始 · 心境 %d%% · 疲劳效率 %d%% · 瓶颈 %s · 委托 %d · 行囊 %s" % [year + 1, s.mind_percent(), s.retreat_efficiency(), str(s.at_bottleneck()), s.player.quests.size(), str(s.player.items)])

## What the chronicle told since `mark` that a player would see as story or letters.
func _chronicle_since(mark: int) -> void:
	var count := mini(int(s.chronicle.added) - mark, s.chronicle.entries.size())
	if count <= 0:
		return
	for entry: Dictionary in s.chronicle.entries.slice(-count):
		if entry.id in ["story", "letter", "event", "breakthrough", "stage_up", "layer_up", "heart_demon", "breakthrough_failed"]:
			_say("TOLD", s.chronicle.format(entry, s.content))

func _do(kind: String, label: String, result: String) -> String:
	last_label = label
	_charge(kind)
	_say(label, result)
	# Every so often: could this be saved and read back?
	done += 1
	if done % 12 == 0:
		if reader == null:
			reader = Session.new()
		if not reader.restore(JSON.parse_string(JSON.stringify(s.snapshot()))):
			print("SCRIPT ERROR: a save made after %s cannot be read back" % label)
			FileAccess.open("res://.tmp/unsaved_%s.json" % label, FileAccess.WRITE).store_string(JSON.stringify(s.snapshot()))
	stuck = stuck + 1 if result == last_result else 0
	last_result = result
	return result

# --- Playing --------------------------------------------------------------------------------------

## The auction as a player with an eye on faces would: up to what a lot is worth and half the purse, a leap
## when nobody is keen but someone wavers.
func _bid() -> void:
	var rules = s.Auctions
	var lot: Dictionary = rules.lot(s)
	var looks: Array = s.auction.bidders.map(func(person_id: String) -> String: return rules.look(s, person_id))
	var leap := "waver" in looks and not "keen" in looks and rules.bid_block(s, 3).is_empty() and rules.next_bid(s, 3) <= int(lot.value)
	var steps := 3 if leap else 1
	var most := mini(int(lot.value), maxi(int(s.player.stones) / 2, 0))
	var name := str(s.content.item(str(lot.item)).name)
	if rules.next_bid(s, steps) <= most and rules.bid_block(s, steps).is_empty():
		_do("act", "BID %s %d/%d%s [%s]" % [name, rules.next_bid(s, steps), int(lot.value), " LEAP" if leap else "", ",".join(looks)], s.auction_bid(steps))
	else:
		_do("act", "AUCTION PASS %s at %d/%d" % [name, int(s.auction.price), int(lot.value)], s.auction_pass())

func _step() -> void:
	if not s.pending_event.is_empty():
		_event()
		return
	if not s.battle.is_empty():
		_duel()
		return
	if not s.auction.is_empty():
		_bid()
		return
	# A breakthrough's stage (筑基 founding.gd, 结丹 forming.gd, 结婴 nascent.gd, 化神 deifying.gd): one
	# decision of the plain policy at a time, as a player clicks through it; the stage closing with the
	# realm not entered nor its 天劫 begun is a failed breakthrough.
	var stage: Variant = s.stage()
	if stage != null:
		var realm_before := int(s.player.realm)
		if stage.plain_step(s):
			_do("act", "STAGE", "")
		else:
			_do("act", "STAGE", stage.end_round(s, true))
		if s.stage() == null and int(s.player.realm) == realm_before and s.battle.is_empty():
			breakthrough_failures += 1
		return
	if s.Expedition.active(s):
		_do("act", "TRIP", s.Expedition.plain_step(s))
		return
	if not s.player.journey.is_empty():
		_do("travel", "ONWARD", s.continue_journey())
		return
	if s.at_brink():
		_do("act", "BRINK", s.accept_end())
		return
	# Inside a 秘境 the days are counted: no resting at an inn there.
	if not s.Mijing.inside(s).is_empty() and _mijing():
		return
	# A player rests before setting out hurt.
	if int(s.player.hp) * 5 < int(s.player.max_hp) * 3 and s.player.journey.is_empty():
		_rest()
		return
	if stuck >= 4:
		stuck = 0
		_say("STUCK", "同一结果重复，改去闭关或采集")
		if not _bottleneck():
			_outing()
		return
	for realm: int in range(1, s.content.realms.size()):
		if int(s.player.realm) >= realm:
			_mark(str(s.content.realm(realm).name))
	if s.Storylines.deed_count(s, "win:serpent") > 0:
		_mark("除蟒")
	for bout: int in range(1, 4):
		if s.has_flag("xiao_bout%d" % bout):
			_mark("萧凌云第%d回：%s" % [bout, "胜" if s.has_flag("xiao_win%d" % bout) or (bout == 3 and s.has_flag("xiao_ambush")) else "负"])
	for ending: String in ["xiao_friend", "xiao_yield", "xiao_slain", "xiao_trampled"]:
		if s.has_flag(ending):
			_mark("萧家结局：" + ending)
	for scroll_id: String in s.Tianji.data(s).scrolls:
		if s.Tianji.best(s, scroll_id) > 0 and s.Tianji.best(s, scroll_id) <= 10:
			_mark("%s前十" % s.Tianji.scroll(s, scroll_id).name)
	for ending: String in ["chixia_exposed", "chixia_jiao_down", "chixia_jiao_beaten", "chixia_dan", "chixia_suheng", "chixia_done", "tianque_friend", "tianque_feud", "tianque_qingyun"]:
		if s.has_flag(ending):
			_mark("秘境结局：" + ending)
	for ending: String in ["canyu_free", "canyu_lie", "canyu_lu", "canyu_given", "lengxiang_solved", "lengxiang_plead", "lengxiang_exposed", "xishou_mediated", "xishou_sided", "feiyu_owes", "guishi_second", "guishi_gone"]:
		if s.has_flag(ending):
			_mark("第 6 步结局：" + ending)
	# 无相宝录 (wuxiang.gd): how each page was had, and how it ended.
	for n: int in range(1, s.Wuxiang.data(s).pages.size() + 1):
		if s.Wuxiang.held(s, n) or not s.Wuxiang.page_state(s, n).is_empty():
			_mark("无相宝录第 %d 处：%s" % [n, s.Wuxiang.page_state(s, n) if not s.Wuxiang.page_state(s, n).is_empty() else "self"])
	for ending: String in ["master", "shared", "sold"]:
		if s.Wuxiang.met(s, ending):
			_mark("无相宝录结局：" + ending)
	if _check("opening", _opening):
		return
	if _check("mijing", _mijing):
		return
	if _check("ascend", _ascend):
		return
	if _check("appointment", _appointment):
		return
	if _check("story", _story):
		return
	if _check("local_milestone", _local_milestone):
		return
	if _check("awaited", _awaited):
		return
	if _check("deliver", _deliver):
		return
	if _check("breakthrough", _breakthrough):
		return
	if _check("bottleneck", _bottleneck):
		return
	if _check("learn", _learn):
		return
	if _check("debate", _debate):
		return
	if _check("reflect", _reflect):
		return
	if _check("immortal", _immortal):
		return
	if _check("settle", _settle):
		return
	if _check("earn", _earn):
		return
	if _check("alchemy", _alchemy):
		return
	if decisions % 7 == 0 and _check("preferred_outing", _preferred_outing):
		return
	# Cultivation first, as the game means it: out of the room (commissions, hunting, gathering) only
	# when the retreat has grown stale or the xp waits at the stage's cap.
	if s.retreat_efficiency() >= 70 and s.mind_percent() >= 60 and not s.at_xp_cap():
		# Out where the beasts of a commission live, it is finished before going home.
		if s.available_here("hunt") and _still_hunting() and _check("commission", _commissions):
			return
		if _check("vigor", _vigor):
			return
		_retreat()
		return
	if _tianji():
		return
	if _guishi():
		return
	if _commissions():
		return
	_outing()

func _event() -> void:
	var definition: Dictionary = s.pending_definition()
	var choices: Array = definition.get("choices", [])
	var shown: Array[String] = []
	var pick := ""
	var fallback := ""
	for choice: Dictionary in choices:
		var open := s.choice_available(choice)
		shown.append("%s%s" % [str(choice.get("text", choice.get("label", choice.id))), "" if open else "（不可选）"])
		# A fight to the death only when nothing else is open (a player keeps their life).
		var deadly: bool = choice.get("effects", []).any(func(effect: Dictionary) -> bool: return effect.has("deadly"))
		# A fight lost again and again (萧家's house at 元婴): after five, the next way out instead.
		var worn: bool = choice.get("effects", []).any(func(effect: Dictionary) -> bool: return effect.has("battle")) and int(fights.get("%s:%s" % [s.pending_event.id, choice.id], 0)) >= 5
		if open and (deadly or worn) and fallback.is_empty():
			fallback = str(choice.id)
		elif open and pick.is_empty() and not worn:
			pick = str(choice.id)
	if pick.is_empty():
		pick = fallback
	_say("EVENT", "%s：%s ｜ 选项：%s" % [str(definition.get("title", s.pending_event.id)), s.Events.telling(s), "、".join(shown)])
	var key := "%s:%s" % [s.pending_event.id, pick]
	fights[key] = int(fights.get(key, 0)) + 1
	_do("event", "CHOSE", s.choose_event(pick))
	if not s.pending_event.is_empty() and s.pending_event.get("id", "") == definition.get("id", "?"):
		s.pending_event = {}

func _duel() -> void:
	var foe: String = str(s.battle.get("foe", {}).get("name", s.content.enemies.get(str(s.battle.get("enemy_id", "")), {}).get("name", "?")))
	if int(s.battle.get("turn", 1)) <= 1 and not s.battle.has("_seen"):
		duels += 1
		s.battle["_seen"] = true
		_say("DUEL", "对上%s（%s）" % [foe, str(s.battle.get("context", ""))])
	# The first fights are fought by hand, later ones mostly with 速战.
	var before_turn := int(s.battle.get("turn", 0))
	var text: String = s.plain_turn()
	_charge("duel_turn" if duels <= 8 else "quick")
	if s.battle.is_empty():
		if text.contains("落败") or text.contains("败下"):
			losses += 1
		_say("DUEL_END", text)
	elif int(s.battle.get("turn", 0)) > 40 or before_turn == int(s.battle.get("turn", 0)) and text.is_empty():
		_do("act", "FLEE", s.flee())

## Hurt: a quiet room or an inn where there is one, else sitting still to 调息 where the player stands.
func _rest() -> void:
	# An inn the purse cannot pay for: 调息 where one stands.
	var broke := not s.available_here("rest") and s.available_here("inn_rest") and int(s.player.stones) < int(s.content.rules.inn_price)
	if (s.available_here("rest") or s.available_here("inn_rest")) and not broke:
		_do("act", "REST", s.act("rest" if s.available_here("rest") else "inn_rest"))
	elif s.recover_days() > 0:
		_do("act", "WAIT", s.recover())
	else:
		_go(_home())

## Where one retreats and breaks through: the sect's chamber, or for a 散修 云溪's branch room, inn and
## lodge — until a 灵地 of 天南散修盟 takes them (金丹 and standing).
func _home() -> String:
	if s.Sect.member(s):
		return "sect"
	if s.League.member(s):
		for place: String in ["beiyue", "wanghai"]:
			if not s.location_visible(place):
				continue
			for spot: Dictionary in s.content.locations[place].spots:
				if spot.get("lodging", {}).has("realm") and s.League.room_open(s, spot.lodging) and int(s.player.stones) >= int(spot.lodging.rent) * 2:
					return place
	return "market"

func _sealed(place: String) -> bool:
	return s.content.location_sealed(place, s.world.flags)

## Somebody waits (data/scenes.json): with the health to walk there, go and see.
func _awaited() -> bool:
	if int(s.player.hp) * 2 < int(s.player.max_hp):
		return false
	for event_id: String in s.Events.awaited(s):
		var place := str(s.content.events[event_id].location)
		if not s.content.location_sealed(place, s.world.flags) and _go(place):
			return true
	return false

func _go(place: String) -> bool:
	if str(s.player.location) == place:
		return false
	var path: Array = s.path_to(place)
	# No road the realm can take there yet (the sea to 外海雾岛 before 金丹): not a journey.
	if path.is_empty():
		return false
	_do("travel", "TRAVEL", "→ %s：%s" % [s.content.locations[place].name, s.travel(place)])
	return true

## The guided start and the storylines: go where the step is, do what it asks.
## The 入世 opening: go where its step is and let the days bring its occasions; afterwards join 青云,
## whose life the strategies below play.
func _opening() -> bool:
	var step: Dictionary = s.story_step(str(s.content.rules.opening.story))
	if not step.is_empty():
		if _go(str(step.get("place", s.player.location))):
			return true
		_do("act", "OPENING", s.wait(1))
		return true
	if route == "sect" and s.affiliation().is_empty() and s.has_flag("rushi_done"):
		if _go("sect"):
			return true
		_do("act", "JOIN", s.join_sect())
		return true
	return false

func _story() -> bool:
	if _ask_here():
		return true
	for goal: Dictionary in Goals.story_goals(s):
		var story_id := str(goal.id).trim_prefix("story:")
		var step: Dictionary = s.story_step(story_id)
		# 温照衡's note: be at the ferry on a full moon (the 15th) and wait for the night.
		if story_id == "mirror" and str(step.get("id", "")) == "tianhe" and Calendar.day_of_month(int(s.world.day)) in range(8, 16):
			if _go("ferry"):
				return true
			_do("act", "WAIT", s.wait_night() if not s.next_night().is_empty() else s.wait(1))
			return true
		var place := str(step.get("place", s.player.location))
		var idle_key := "%s:%s" % [story_id, str(step.get("id", ""))]
		var requires_person := false
		for person_id: String in s.content.people:
			for interaction: Dictionary in s.person(person_id).get("interactions", []):
				# Only someone whose part can be played now: what they ask is carried, not done before.
				if interaction.get("conditions", []).any(func(c: Dictionary) -> bool: return c.has("story_at") and c.story_at == [story_id, str(step.id)]) and interaction.get("conditions", []).all(func(c: Dictionary) -> bool: return s.Events.met(s, c)):
					requires_person = true
					var whereabouts: String = s.npc_location(person_id)
					if not whereabouts.is_empty():
						place = whereabouts
		for deed: String in step.get("deeds", {}):
			if deed.begins_with("win:"):
				var foe: Dictionary = s.content.enemies.get(deed.trim_prefix("win:"), {})
				var grounds: Array = foe.get("locations", [])
				if not grounds.is_empty() and not place in grounds:
					place = str(grounds[0])
		# A sealed place (落霞谷 while the serpent is loose) waits for its reopening.
		if _sealed(place):
			continue
		var needs: Dictionary = s.Storylines.required_items(s, story_id)
		for item_id: String in needs:
			if s.item_count(item_id) < int(needs[item_id]) and str(s.content.item(item_id).get("category", "")) == "herb":
				if _go("ridge" if item_id in ["huichun_grass", "ninglu_grass"] else "wild"):
					return true
				_gather()
				return true
		# Travel for a step only when it can be done on arrival (a talk, a deed); an errand that needs
		# things gathered first waits until they are carried.
		var doable: bool = requires_person or bool(goal.guide) or step.has("deeds") or step.has("retreat_days") or step.get("done", []).any(func(done: Dictionary) -> bool: return done.has("talked")) or _carrying_for(story_id, step)
		# A finding inside a cave: explore toward it.
		if _explore_for(step):
			return true
		# Stones a step's offer asks (a reckoning paid for, a ship stocked): out to earn them.
		if _short_for(story_id, step):
			return true
		if story_id == "mirror" and str(step.id) == "choice" and _gather_for_choice():
			return true
		# A choice asked at the place, an occasion that happens there, or someone there with something
		# to offer only once: worth the journey.
		doable = doable or step.has("choice_event") or _happens_at(story_id, step, place) or _once_at(place)
		if not doable and place != str(s.player.location):
			continue
		if place != str(s.player.location) and (int(idle.get(idle_key, -1)) > int(s.world.day) or s.path_to(place).is_empty()):
			continue
		if _go(place):
			return true
		# Something asked of a person here — not the same thing twice in a day (see asked_on).
		for person_id: String in s.present_npcs():
			for option: Dictionary in _options(person_id):
				var asked_key := "%s:%s" % [person_id, str(option.id)]
				if int(asked_on.get(asked_key, -1)) == int(s.world.day):
					continue
				if option.get("reason", "").is_empty() and not str(option.id) in EVERYDAY and _story_option(option):
					asked_on[asked_key] = int(s.world.day)
					_charge("talk")
					_say("ASK", "%s · %s → %s" % [s.person(person_id).name, option.label, s.interact(person_id, str(option.id))])
					return true
		var deeds: Dictionary = step.get("deeds", {})
		if deeds.has("retreat_days") or int(step.get("retreat_days", 0)) > 0:
			_retreat()
			return true
		if deeds.has("duel"):
			_do("act", "SPAR", s.start_battle("disciple"))
			return true
		if deeds.has("trade"):
			_sell_all()
			return true
		if deeds.has("gather") and s.available_here("gather"):
			_do("act", "GATHER", s.act("gather"))
			return true
		for deed: String in deeds:
			if deed.begins_with("win:"):
				var enemy_id := deed.trim_prefix("win:")
				if s.content.enemies.has(enemy_id) and int(s.player.realm) >= int(s.content.enemies[enemy_id].min_realm):
					if str(s.player.location) in s.content.enemies[enemy_id].get("locations", []):
						_do("act", "FIGHT", s.start_battle(enemy_id))
					elif s.available_here("hunt") and s.content.locations[s.player.location].get("hunt", {}).get("table", []).any(func(entry: Dictionary) -> bool: return str(entry.enemy) == enemy_id):
						_do("act", "HUNT", s.act("hunt"))
					else:
						continue
					return true
		for done: Dictionary in step.get("done", []):
			if done.has("herbs_at_least") and s.herb_count() < int(done.herbs_at_least):
				_gather()
				return true
			if done.has("talked"):
				var person_id := str(done.talked)
				if s.npc_location(person_id) == str(s.player.location):
					_charge("talk")
					_say("TALK", "%s → %s" % [s.person(person_id).name, s.interact(person_id, "talk")])
					return true
			if done.has("not") and str(story_id) == "lineage" and s.available_here("study"):
				_charge("study")
				_say("LINEAGE", s.choose_sect(s.Loadout.home_lineage(s)))
				return true
		# Here for the step and nothing came of it: not worth the journey again for a month.
		if place == str(s.player.location):
			idle[idle_key] = int(s.world.day) + Calendar.DAYS_PER_MONTH
	return false

## Something a storyline asks of a person present, or something they offer only once: asked at once —
## but never the same thing of the same person twice in a day (a step offering to switch between two ways,
## 顾长庚's 考校, would otherwise be switched back and forth for ever).
var asked_on := {}

func _ask_here() -> bool:
	for person_id: String in s.present_npcs():
		# Only handwritten people have a storyline's part or a once-only offer (_advances_story, _once).
		if not s.content.people.has(person_id):
			continue
		for option: Dictionary in _options(person_id):
			var key := "%s:%s" % [person_id, str(option.id)]
			if int(asked_on.get(key, -1)) == int(s.world.day):
				continue
			if option.get("reason", "").is_empty() and not str(option.id) in EVERYDAY and _story_option(option) and (_advances_story(person_id, str(option.id)) or _once(person_id, str(option.id))):
				asked_on[key] = int(s.world.day)
				_charge("talk")
				_say("ASK", "%s · %s → %s" % [s.person(person_id).name, option.label, s.interact(person_id, str(option.id))])
				return true
	return false

## Whether an interaction is a storyline's step (its conditions name an active step).
func _advances_story(person_id: String, option_id: String) -> bool:
	for interaction: Dictionary in s.person(person_id).get("interactions", []):
		if str(interaction.id) == option_id:
			return interaction.get("conditions", []).any(func(c: Dictionary) -> bool: return c.has("story_at") and s.story_at(str(c.story_at[0]), str(c.story_at[1])))
	return false

## Whether the things a step's hand-in asks are carried (the 凝露草 for 许清和).
func _carrying_for(story_id: String, step: Dictionary) -> bool:
	var needs: Dictionary = s.Storylines.required_items(s, story_id)
	if not needs.is_empty():
		for item_id: String in needs:
			if s.item_count(item_id) < int(needs[item_id]):
				return false
		return true
	var done: Array = step.get("done", [])
	return done.any(func(c: Dictionary) -> bool: return c.has("at_location")) and done.all(func(c: Dictionary) -> bool: return not c.has("item_at_least") or s.item_count(str(c.item_at_least[0])) >= int(c.item_at_least[1]))

## An interaction a storyline step offers (not a duel picked for its own sake, nor a 筑基丹 bought past
## foundation).
func _story_option(option: Dictionary) -> bool:
	var label := str(option.get("label", ""))
	if label.contains("筑基丹") and int(s.player.realm) >= 1:
		return false
	return not (label.begins_with("约斗") or label.begins_with("切磋"))

func _gather(item: String = "") -> void:
	# A herb asked for by name is looked for where it grows.
	if not item.is_empty():
		var grows := func(place: String) -> bool: return s.content.locations[place].get("gather", {}).get("table", []).any(func(row: Dictionary) -> bool: return str(row.item) == item)
		if not grows.call(str(s.player.location)):
			for place: String in ["ridge", "wild"]:
				if grows.call(place) and not _sealed(place) and _go(place):
					return
	if not s.available_here("gather"):
		_go("ridge" if str(s.player.location) != "wild" else "wild")
		return
	_do("act", "GATHER", s.gather_long())

## 全部卖出 keeps what commissions and errands ask for (inventory.gd reserved).
func _sell_all() -> void:
	if not s.available_here("sell"):
		_go("market")
		return
	_do("act", "SELL", s.act("sell"))

func _deliver() -> bool:
	for quest: Dictionary in s.player.quests.duplicate():
		var reason: String = s.delivery_block(quest)
		if reason.is_empty():
			_do("act", "DELIVER", s.deliver_commission(str(quest.key)))
			return true
	return false

## Takes commissions a new disciple can do now and then works on one.
func _commissions() -> bool:
	if s.player.quests.is_empty() and int(s.world.day) > 60:
		var board: String = s.board_here()
		if board.is_empty():
			return false
		for offer: Dictionary in s.commission_offers(board):
			if offer.kind in ["gather", "hunt", "patrol", "beast_parts", "league_fetch", "league_wolves"] and not s.world.quests_taken.has(offer.key):
				_charge("menu")
				_say("ACCEPT", "%s：%s" % [s.commission_text(offer).title, s.accept_commission(str(offer.key))])
				return true
		return false
	for quest: Dictionary in s.player.quests:
		# Done but for handing it in: back to its board.
		var held: bool = quest.has("item") and s.pill_count(str(quest.item)) >= int(quest.count)
		var beaten: bool = quest.has("enemy") and int(quest.progress) >= int(quest.count)
		if (held or beaten) and _go(str(s.content.commission_data.boards[quest.board].location)):
			return true
		match str(quest.kind):
			"gather", "beast_parts":
				if str(quest.kind) == "beast_parts":
					var here := func(place: String) -> bool: return not _sealed(place) and s.content.locations[place].hunt.table.any(func(row: Dictionary) -> bool: return Sources.leaves(s, str(row.enemy), str(quest.item)) and s.Combat.huntable(s, s.content.enemies[str(row.enemy)]))
					for place: String in [str(s.player.location), "wild", "ridge", "ruin"]:
						if s.content.locations[place].has("hunt") and s.location_visible(place) and here.call(place):
							if not _go(place):
								_do("act", "HUNT", s.act("hunt"))
							return true
					_do("act", "WAIT", s.wait(10))
					return true
				_gather(str(quest.item))
				return true
			"hunt", "league_wolves":
				if _go("ridge" if _sealed("wild") else "wild"):
					return true
				_do("act", "HUNT", s.act("hunt"))
				return true
			"patrol", "league_fetch":
				return _go(str(quest.get("place", "town")))
	return false

func _learn() -> bool:
	# A 心法 from the hall once settled in; and 参悟 of the arts in use when a few days suffice.
	if s.player.methods.is_empty() and s.Sect.member(s) and int(s.world.day) > 100:
		if _go("sect"):
			return true
		for technique_id: String in s.teachings():
			var t: Dictionary = s.content.technique(technique_id)
			if t.slot == "method" and s.learn_block(technique_id).is_empty():
				_charge("study")
				_mark("first 心法")
				# The hall hands out the slip; it is studied in the chamber next door.
				_say("SLIP", s.take_slip(technique_id))
				_say("LEARN", s.study_manual("j:" + technique_id))
				return true
	# A better 心法 of the 主修's own 道 (batch 6: one 道 followed, its 思绪 growing with the 主修's grade):
	# from the sect's exchange for contribution, or off a shop's stock for stones, once the realm allows.
	if not s.player.methods.is_empty():
		var main: Dictionary = s.Loadout.main_method(s)
		var offers: Array = []
		if s.available_here("sect") and s.Sect.member(s):
			for good: Dictionary in s.Sect.goods(s):
				if str(good.block).is_empty():
					offers.append({"item": str(good.item), "key": str(good.key), "from": "exchange"})
		for good: Dictionary in s.shop_goods():
			if good.has("key") and int(good.price) <= int(s.player.stones):
				offers.append({"item": str(good.item), "key": str(good.key), "from": "shop"})
		for offer: Dictionary in offers:
			if not str(offer.item).begins_with("j:"):
				continue
			var technique_id := str(offer.item).trim_prefix("j:")
			var t: Dictionary = s.content.technique(technique_id)
			if t.is_empty() or str(t.get("slot", "")) != "method" or int(t.tier) <= int(main.get("tier", 0)) or str(t.get("element", "")) != str(main.get("element", "")) or not s.learn_block(technique_id).is_empty():
				continue
			_charge("study")
			_say("SLIP", s.Sect.exchange(s, str(offer.key)) if str(offer.from) == "exchange" else s.buy(str(offer.item)))
			_say("LEARN", s.study_manual(str(offer.item)))
			if technique_id in s.player.learned:
				_say("MAIN", s.equip_technique(technique_id, str(s.player.methods[0])))
				s.make_main(technique_id)
			return true
	var turn: Dictionary = s.Layers.round_plan(s)
	if turn.ids.size() > 1 and int(turn.stones) == 0 and int(turn.days) <= 36 * turn.ids.size():
		_charge("study")
		_say("COMPREHEND", s.behind_door(s.comprehend_round, "诸般功法"))
		return true
	for art_id: String in s.active_skills():
		if s.comprehend_block(art_id).is_empty() and int(s.Layers.comprehend_cost(s, art_id).days) <= 36 and int(s.Layers.comprehend_cost(s, art_id).stones) == 0:
			_charge("study")
			_say("COMPREHEND", s.behind_door(s.comprehend.bind(art_id), "功法"))
			return true
	return false

## A 散修 whose purse would not pay a month of the inn goes out to earn: a commission from the board, else
## herbs gathered and sold. (Asking two months kept a poor 散修 earning for ever: gathering and selling
## never put that much by.)
func _earn() -> bool:
	if s.Sect.member(s) or not s.has_flag("rushi_done") or s.has_flag("yunxi_abode"):
		return false
	var inn: Dictionary = {}
	for spot: Dictionary in s.content.locations[_home()].spots:
		if spot.has("lodging"):
			inn = spot.lodging
	if inn.is_empty() or int(s.player.stones) >= int(inn.rent):
		return false
	if _commissions():
		return true
	_outing()
	return true

## A 散修 joins 天南散修盟 at 云溪's lamp once out in the world; with stones to spare they lease 云溪's
## 溪畔竹舍: no rent by the month, a whole retreat's yield.
func _settle() -> bool:
	if s.Sect.member(s) or not s.has_flag("rushi_done"):
		return false
	if not s.League.member(s) and not s.League.banned(s):
		if str(s.player.location) != "market" and _go("market"):
			return true
		if str(s.player.location) == "market" and s.League.block(s).is_empty():
			_do("act", "LEAGUE", s.league_join())
			return true
	var lease: Dictionary = s.content.locations.market.get("lease", {})
	if lease.is_empty() or s.has_flag(str(lease.flag)) or int(s.player.stones) < int(lease.price) + 60:
		return false
	if _go("market"):
		return true
	_do("act", "LEASE", s.take_lease())
	return true

## Out of the room, at a city's 榜亭 and whole: a 战帖 up the 天骄榜 (tianji.gd) — as far up as the
## seat's strength allows the player's stage, else the next seat up.
## 鬼市 (guishi.gd): on the fifteenth at 云溪, a look round, and a lot the 神识 believes is good bought
## when the purse is deep enough.
func _guishi() -> bool:
	if not s.available_here("guishi") or not s.Guishi.block(s).is_empty():
		return false
	s.Guishi.visit(s)
	_mark("鬼市")
	var lots: Array = s.Guishi.lots(s)
	for index: int in lots.size():
		if int(lots[index].hint) >= 2 and int(s.player.stones) >= int(lots[index].price) * 3 and s.Guishi.gamble_block(s, index).is_empty():
			_do("act", "GUISHI", s.guishi_gamble(index))
			return true
	return false

## 秘境 (mijing.gd): inside, the next room open to the player, a guardian faced again once, things a
## fallen guardian kept, a hidden place the 神识 sees; out by the door when nothing is left or the days
## run short. Outside, while one opens that the player may enter, go where it calls from.
func _mijing() -> bool:
	var realm_id: String = s.Mijing.inside(s)
	if realm_id.is_empty():
		for candidate: String in s.content.mijing_data.realms:
			var info: Dictionary = s.content.mijing_data.realms[candidate]
			var held: Dictionary = s.Mijing.state(s)
			if not s.Mijing.is_open(s, candidate) or not s.Mijing.fits(s, candidate) or int(held.offered.get(candidate, -1)) == int(held.opened.get(candidate, -2)):
				continue
			for place: String in [_home()] + Array(info.call_at):
				if place in info.call_at and s.location_visible(place) and (str(s.player.location) == place or not s.path_to(place).is_empty()):
					_mark("秘境：" + str(info.name))
					if _go(place):
						return true
					_do("act", "MIJING", s.wait(1))
					return true
		return false
	var cave_id := str(s.Mijing.realm(s, realm_id).cave)
	if s.Mijing.days_left(s, realm_id) <= 3 or int(s.player.hp) * 4 < int(s.player.max_hp):
		_do("act", "MIJING", s.mijing_exit())
		return true
	for room: Dictionary in s.content.cave_data[cave_id].rooms:
		var room_id := str(room.id)
		if s.Caves.explored(s, cave_id, room_id):
			if s.Caves.loot_waits(s, cave_id, room_id):
				_do("act", "MIJING", s.collect_room(cave_id, room_id))
				return true
			if s.Caves.hidden_seen(s, cave_id, room_id) and s.Caves.hidden_block(s, cave_id, room_id).is_empty():
				_do("act", "MIJING", s.open_hidden(cave_id, room_id))
				return true
			if s.Caves.guarded(s, cave_id, room_id) and int(tries.get(cave_id, 0)) < 1 and int(s.player.hp) == int(s.player.max_hp):
				tries[cave_id] = int(tries.get(cave_id, 0)) + 1
				_do("act", "MIJING", s.challenge_guardian(cave_id, room_id))
				return true
		elif s.Caves.enter_block(s, cave_id, room_id).is_empty():
			_do("act", "MIJING", s.enter_room(cave_id, room_id))
			return true
	_do("act", "MIJING", s.mijing_exit())
	tries.erase(cave_id)
	return true

func _tianji() -> bool:
	if not s.available_here("tianji") or not s.Tianji.block(s).is_empty() or int(s.player.hp) < int(s.player.max_hp) or int(s.player.qi) < int(s.player.max_qi):
		return false
	var scroll_id: String = s.Tianji.own_scroll(s)
	var span: Array = s.Tianji.reach(s, scroll_id)
	if span.is_empty():
		return false
	var target: int = int(span[0]) if int(s.Tianji.tier(s, int(span[0]))[0]) <= int(s.player.stage) else int(span[1])
	_mark("天骄榜")
	_do("act", "TIANJI", s.tianji_challenge(target))
	return true

## Out of the room for a while: gather and sell, spar, take a commission — the mind and fatigue recover.
## 论道 (debate.gd): once 灵感 has gathered, with a friend here, on the 道 that brings the most, played
## the plain way — a click a card.
func _debate() -> bool:
	# 宗门讲法: given when the 道 allows, else heard, once a month at the gate.
	# Heard without a step while retreating at the gate (batch 3); only giving it takes a visit.
	for teach: bool in [true]:
		if s.Debate.lecture_block(s, teach).is_empty():
			_do("talk", "LECTURE", s.Debate.lecture(s, teach))
			return true
	if s.Debate.inspiration(s) < 60:
		return false
	for person_id: String in s.present_npcs():
		if not s.Debate.block(s, person_id).is_empty():
			continue
		var best: Dictionary = {}
		for topic: Dictionary in s.Debate.topics(s, person_id):
			if best.is_empty() or int(topic.count) * int(topic.each) > int(best.count) * int(best.each):
				best = topic
		_charge("menu", 2)
		s.Debate.begin(s, person_id, str(best.path))
		var text := ""
		var moves := 0
		while not s.lundao.is_empty() and moves < 100:
			text = s.Debate.plain_move(s)
			moves += 1
		_charge("quick", moves)
		_do("talk", "DEBATE", "%s · %s" % [s.person(person_id).name, text])
		return true
	return false

func _outing() -> void:
	# A 丹修 keeps the herbs for the furnace.
	if s.herb_count() >= 8 and strategy != "alchemy":
		_sell_all()
		return
	_gather()

## 感悟闭关 (batch 6): a player absorbs the 思绪 gathered before they lapse — the 主修's 道 first, any
## other whose lots would go within a year — a month at a time where one may retreat, once a month's worth
## waits.
func _reflect() -> bool:
	var pending: Dictionary = s.Dao.pending(s)
	var month := int(s.content.dao_data.reflection.xp_per_day) * 30
	var chosen := ""
	var main: String = s.Loadout.main_path(s)
	# Retreats take the waiting insight up on the way (batch 3): a month set aside for it only when half a
	# year's worth has piled up.
	if int(pending.get(main, 0)) >= month * 6 and s.Dao.stage_of(s, main) < 5:
		chosen = main
	else:
		var going: Dictionary = s.Dao.next_lost(s)
		if not going.is_empty() and int(going.until) - int(s.world.day) <= 360 and int(pending.get(str(going.path), 0)) >= month / 2 and s.Dao.stage_of(s, str(going.path)) < 5:
			chosen = str(going.path)
	if chosen.is_empty():
		return false
	if not s.Layers.seclusion_block(s, 30).is_empty():
		# Home to reflect only with the room's month in hand: a poor 散修 sent home and back out to earn
		# would walk between the two for ever.
		if not s.available_here("cultivate") and int(s.player.stones) >= 40:
			return _go(_home())
		return false
	_charge("retreat")
	_do("retreat", "REFLECT", s.Dao.reflect(s, chosen, 30))
	return true

## 化神 (batch 6, spells.gd): asks the elder of its own sect for a 秘术, faces its phantom once, and roams
## the 太虚 while a roam still brings a 仙术.
func _immortal() -> bool:
	if int(s.player.realm) < s.content.realms.size() - 1 or s.player.get("deity", {}).is_empty():
		return false
	var sect: String = s.Sect.own_id(s) if s.Sect.member(s) else ""
	if not sect.is_empty() and s.Spells.level(s, s.Spells.secret_key(sect)) == 0 and s.Renown.value(s) >= int(s.content.dao_data.debate.elder_renown):
		if _go(str(s.Sect.own(s).place)):
			return true
		if s.Spells.elder_block(s, sect).is_empty():
			_do("retreat", "SECRET", s.ask_spell(sect))
			return true
	if s.Spells.level(s, "sense") == 0 and s.Spells.phantom_block(s).is_empty():
		_do("act", "PHANTOM", s.face_phantom())
		return true
	if not s.Spells.next_roam(s).is_empty():
		if s.Spells.roam_block(s).is_empty():
			_charge("retreat")
			_do("retreat", "ROAM", s.roam())
			return true
		if not s.available_here("cultivate"):
			return _go(_home())
	return false

## 丹修 (strategy "alchemy", batch 5): learns 疗伤丹 or 回气丹 at 云溪 first; plants an herb it holds
## plenty of in an empty plot of the field; brews whatever known recipe its herbs make up at the nearest
## furnace (the sect's chamber for a disciple, else 云溪's 药铺); sells the pills at a market once it
## holds ten, keeping the herbs. Gathering for the herbs is the ordinary outing.
var brewed := 0
var pill_income := 0

func _alchemy() -> bool:
	if strategy != "alchemy" or not s.has_flag("rushi_done"):
		return false
	if s.known_recipes().is_empty():
		if int(s.player.stones) < 40:
			return false
		if _go("market"):
			return true
		for good: Dictionary in s.shop_goods():
			if str(good.item) in ["recipe_liaoshang", "recipe_huiqi"] and int(s.player.stones) >= int(good.price):
				_do("act", "RECIPE", s.buy(str(good.item)))
				_do("act", "RECIPE", s.use_item(str(good.item)))
				return true
		return false
	if s.Alchemy.field_open(s) and s.available_here("field"):
		var plots: Array = s.field_plots()
		for index: int in plots.size():
			if not plots[index].is_empty():
				continue
			for herb_id: String in s.Alchemy.plantable(s):
				if s.item_count(herb_id) > 6:
					_do("act", "PLANT", s.plant(index, herb_id))
					return true
	var made := {}
	for recipe_id: String in s.known_recipes():
		var r: Dictionary = s.Alchemy.recipe(s, recipe_id)
		made[str(r.get("pill", ""))] = true
		made[str(r.get("fine", ""))] = true
	var pills := 0
	for item_id: String in made:
		pills += s.item_count(item_id)
	if pills >= 10:
		if not s.available_here("sell"):
			return _go("market")
		var before := int(s.player.stones)
		var keep: Dictionary = s.Inventory.reserved(s)
		for item_id: String in made:
			var count: int = s.item_count(item_id) - int(keep.get(item_id, 0))
			if count > 0 and s.sell_price(item_id) > 0:
				_do("act", "SELL_PILLS", s.sell(item_id, count))
		pill_income += int(s.player.stones) - before
		return int(s.player.stones) > before
	for recipe_id: String in s.known_recipes():
		var plan: Dictionary = s.Alchemy.default_plan(s, recipe_id)
		var short := false
		var wanted: Dictionary = s.Alchemy.cost(s, plan)
		for herb_id: String in wanted:
			short = short or s.item_count(herb_id) < int(wanted[herb_id])
		if short or str(plan.guide.herb).is_empty():
			continue
		if not s.available_here("alchemy") or not s.Alchemy.block(s, plan).is_empty():
			var furnace := "sect" if s.Sect.member(s) else "market"
			if str(s.player.location) != furnace:
				return _go(furnace)
			continue
		_do("act", "BREW", s.brew(plan))
		brewed += 1
		return true
	return false

func _retreat() -> void:
	if not s.available_here("cultivate"):
		_go(_home())
		return
	# A room the purse cannot pay for: home to the sect's chamber, or out to earn.
	if not s.Cultivation.rent_block(s, 30).is_empty():
		if s.Sect.member(s) and _go("sect"):
			return
		if not _commissions():
			_outing()
		return
	if s.at_xp_cap():
		_outing()
		return
	# A player ticks the appointments ahead before shutting the door (出关提醒).
	for entry: Dictionary in s.Events.upcoming(s):
		if _planned(str(entry.event)) and not s.wakes_for(str(entry.event)) and int(entry.from) > int(s.world.day):
			s.set_wake(str(entry.event), true)
	# A room paid by the month: out to earn when the purse covers less than a month.
	_charge("retreat")
	_say("RETREAT", s.cultivate(s.retreat_most()))

func _still_hunting() -> bool:
	if int(s.player.hp) * 2 < int(s.player.max_hp):
		_rest()
	return s.player.quests.any(func(quest: Dictionary) -> bool: return str(quest.kind) in ["hunt", "beast_parts"] and int(quest.deadline) > int(s.world.day) + 8 and not (quest.has("item") and s.pill_count(str(quest.item)) >= int(quest.count)) and not (quest.has("enemy") and int(quest.progress) >= int(quest.count)))

## 历练精进 (cultivation.gd): with under a month of it left, out to hunt foes still worth the fight until
## half the most is stored, then back to the room to spend it.
func _vigor() -> bool:
	var rule: Dictionary = s.content.rules.get("vigor", {})
	if rule.is_empty():
		return false
	var have: int = s.Cultivation.vigor_days(s)
	if have < int(rule.days):
		seeking_vigor = true
	if have >= int(rule.most) / 2:
		seeking_vigor = false
	if not seeking_vigor:
		return false
	var ground := _vigor_ground()
	if ground.is_empty():
		seeking_vigor = false
		return false
	# In 炼气 each of the two wild places is walked once a season, the gentler one first by a beginner.
	if int(s.player.realm) == 0:
		var walks: Array = [["ridge", "pinewood"], ["wild", "valley"]] if int(s.player.stage) == 0 else [["wild", "valley"], ["ridge", "pinewood"]]
		for walk: Array in walks:
			if int(walked_season.get(walk[1], -1)) != s.Expedition.season(s) and s.location_visible(walk[0]) and not _sealed(walk[0]):
				ground = walk[0]
				break
	if str(s.player.location) != ground:
		return _go(ground)
	if _trip():
		return true
	if int(s.player.hp) * 2 < int(s.player.max_hp):
		_rest()
	else:
		_do("act", "HUNT", s.act("hunt"))
	return true

## A walk into the wild where the player stands (expedition.gd), once a season, in fair health.
var walked_season := {}

func _trip() -> bool:
	var id: String = s.Expedition.here(s)
	if id.is_empty() or int(walked_season.get(id, -1)) == s.Expedition.season(s) or int(s.player.realm) > 1:
		return false
	if int(s.player.hp) * 5 < int(s.player.max_hp) * 4:
		_rest()
		return true
	if not s.Expedition.begin_block(s, id).is_empty():
		return false
	walked_season[id] = s.Expedition.season(s)
	_do("act", "TRIP", s.Expedition.begin(s, id))
	return true

## The nearest known hunting ground with a beast the realm can face and has not outgrown, or "".
func _vigor_ground() -> String:
	for place: String in ["wild", "ridge", "ruin", "chifeng", "duanjian", "duze", "jinhai", "guzhanchang", "waihai"]:
		if not s.location_visible(place) or _sealed(place):
			continue
		for entry: Dictionary in s.content.locations[place].get("hunt", {}).get("table", []):
			var beast: Dictionary = s.content.enemies[entry.enemy]
			var stage := int(beast.get("stage", -1))
			if int(beast.min_realm) <= int(s.player.realm) and s.Cultivation.foe_gap(s, int(beast.min_realm), stage) <= 1 and not s.Cultivation.outgrown(s, int(beast.min_realm), stage):
				return place
	return ""

func _bottleneck() -> bool:
	if not s.at_bottleneck():
		return false
	_mark("first bottleneck")
	if s.item_count("pozhang_pill") > 0:
		_do("act", "PILL", s.use_item("pozhang_pill"))
		return true
	# 历练: duels and outings break it — 松风岭's woods when 落霞谷 is sealed.
	var ground := "ridge" if s.has_flag("serpent_rampage") else "wild"
	if str(s.player.location) == ground or not _go(ground):
		_do("act", "FIGHT", s.act("hunt"))
	return true

## At the threshold of 筑基: earn the pill, buy it, break through.
func _breakthrough() -> bool:
	var next: Dictionary = s.next_breakthrough()
	if next.is_empty() or int(s.player.xp) < int(next.xp):
		return false
	_mark("ready to break through (%s)" % s.content.realm(int(s.player.realm) + 1).name)
	var plan: Dictionary = s.breakthrough_plan()
	var pill: String = s.Breakthrough.pill_of(s)
	var has_pill: bool = pill.is_empty() or s.pill_count(pill) >= int(next.get("pills", 1)) or not s.breakthrough_treasures().is_empty()
	if has_pill:
		# The room is paid for all the days of the attempt first: out to earn, not to the door and back.
		if int(s.player.realm) == 0 and not s.Sect.member(s) and not s.has_flag("yunxi_abode") and int(s.player.stones) < 30:
			if not _commissions():
				_outing()
			return true
		if _go(_home()):
			return true
		# 化神 merges with a 道 (deifying.gd): short of one far enough along, its insight is reflected on,
		# or gathered in duels first.
		if s.Deifying.applies(int(s.player.realm) + 1) and s.Deifying.paths(s).is_empty():
			var deepest := ""
			for path: String in s.Dao.pending(s):
				if deepest.is_empty() or int(s.Dao.pending(s)[path]) > int(s.Dao.pending(s)[deepest]):
					deepest = path
			if not deepest.is_empty() and int(s.Dao.pending(s)[deepest]) > 0:
				_do("retreat", "REFLECT", s.Dao.reflect(s, deepest, 30))
			else:
				_outing()
			return true
		# The room for the days of the attempt is paid first: out to earn when the purse falls short.
		var blocked: String = s.breakthrough_block(plan)
		if not blocked.is_empty():
			_say("SHORT", blocked)
			if not _commissions():
				_outing()
			return true
		_charge("breakthrough")
		var odds: Dictionary = s.breakthrough_odds(plan)
		var realm_before := int(s.player.realm)
		_say("BREAKTHROUGH", "成功率 %s → %s" % [str(odds.get("total", "?")), s.breakthrough(plan)])
		# A stage opened (筑基 to 化神) is no failure yet; its end is counted below.
		if int(s.player.realm) == realm_before and s.battle.is_empty() and s.pending_event.is_empty() and s.stage() == null:
			breakthrough_failures += 1
		if int(s.player.realm) >= 1:
			_mark("筑基")
		return true
	if int(s.player.stones) >= Goals._price(s, pill) and pill == "foundation_pill":
		if _go("market"):
			return true
		_do("act", "BUY", s.buy(pill))
		return true
	_say("SHORT", "缺%s：%s（灵石 %d）" % [s.content.item(pill).name, s.breakthrough_block(plan), int(s.player.stones)])
	_outing()
	return true

## Follow the same public challenge offered to a player, with the ordinary health check above.
func _local_milestone() -> bool:
	if int(s.player.realm) >= 1 and not s.has_flag("serpent_slain") and not s.has_flag("serpent_rampage"):
		if _go("wild"):
			return true
		if s.item_count("polin_powder") > 0 and s.use_block("polin_powder").is_empty():
			_do("act", "PREPARE", s.use_item("polin_powder"))
			return true
		_do("act", "SERPENT", s.start_battle("serpent"))
		return true
	return false

func _preferred_outing() -> bool:
	if not s.Storylines.guide_step(s).is_empty():
		return false
	if strategy == "social":
		for person_id: String in s.present_npcs():
			if s.is_generated(person_id):
				continue
			for option: Dictionary in _options(person_id):
				if option.id == "talk" and option.available:
					_do("talk", "SOCIAL", s.interact(person_id, "talk"))
					return true
	elif strategy == "explore":
		var ground := "ridge" if s.has_flag("serpent_rampage") else "wild"
		if _go(ground):
			return true
		if s.available_here("hunt"):
			_do("act", "EXPLORE", s.act("hunt"))
			return true
	return false

## Whether a handwritten person's interaction is a once-only offer that costs no stones and starts no
## fight (told what was found, taught a secret).
func _once(person_id: String, option_id: String) -> bool:
	if not s.content.people.has(person_id):
		return false
	for interaction: Dictionary in s.person(person_id).get("interactions", []):
		if str(interaction.id) == option_id:
			var effects: Array = interaction.get("effects", [])
			return bool(interaction.get("once", false)) and not effects.any(func(effect: Dictionary) -> bool: return effect.has("battle") or (effect.has("stones") and int(effect.stones) < 0))
	return false

## Whether the bot plans around an occasion (APPOINTMENTS).
func _planned(event_id: String) -> bool:
	return APPOINTMENTS.any(func(prefix: String) -> bool: return event_id.begins_with(prefix))

## Whether someone found at `place` has a once-only offer open now.
func _once_at(place: String) -> bool:
	for person_id: String in s.content.people:
		if s.npc_location(person_id) != place:
			continue
		for interaction: Dictionary in s.person(person_id).get("interactions", []):
			if _once(person_id, str(interaction.id)) and _option_open(person_id, str(interaction.id)):
				return true
	return false

func _option_open(person_id: String, option_id: String) -> bool:
	for option: Dictionary in _options(person_id):
		if str(option.id) == option_id:
			return str(option.get("reason", "")).is_empty()
	return false

## Whether a choice asked by a step has something other than putting it off.
func _choice_open(event_id: String) -> bool:
	for choice: Dictionary in s.content.events.get(event_id, {}).get("choices", []):
		if str(choice.id) != "later" and s.choice_available(choice):
			return true
	return false

## Whether something happens at `place` for this step (a location event that names it).
func _happens_at(story_id: String, step: Dictionary, place: String) -> bool:
	var named := JSON.stringify({"story_at": [story_id, str(step.id)]})
	for event_id: String in s.content.location_events(place):
		var definition: Dictionary = s.content.events[event_id]
		var window: Dictionary = s.Events.window_at(definition, int(s.world.day))
		if window.is_empty() or s.Events.venue(definition, window) != place or not s.Events.open_for(s, event_id, window, int(s.world.day)):
			continue
		if JSON.stringify(definition.get("conditions", [])).contains(named.trim_prefix("{").trim_suffix("}")) and s.Events.all_met(s, definition.get("conditions", [])):
			return true
	return false

## The flags a step waits for (its `done`, through any/all).
func _wanted_flags(conditions: Array, into: Array) -> void:
	for condition: Dictionary in conditions:
		if condition.has("flag"):
			into.append(str(condition.flag))
		for key: String in ["any", "all"]:
			if condition.has(key):
				_wanted_flags(condition[key], into)

## Explores toward a finding the step waits for, in a cave that can be entered now. True when it acted.
func _explore_for(step: Dictionary) -> bool:
	var wanted: Array = []
	_wanted_flags(step.get("done", []), wanted)
	for flag: String in wanted:
		if s.has_flag(flag) or not findings.has(flag):
			continue
		var cave_id: String = findings[flag][0]
		var target: String = findings[flag][1]
		var cave: Dictionary = s.content.cave_data[cave_id]
		if int(barred.get(cave_id, -1)) > int(s.world.day) or not s.has_flag(str(cave.requires_flag)) or int(s.player.realm) < int(cave.get("requires_realm", 0)) or not s.location_visible(str(cave.location)):
			continue
		if _go(str(cave.location)):
			return true
		if not s.Caves.open_here(s, cave_id):
			continue
		if _explore_toward(cave_id, target):
			return true
	return false

## One step through a cave toward `target`: the next room on the way, a guardian faced again, things
## left behind taken. A room that bars the way sets the cave aside for a year.
func _explore_toward(cave_id: String, target: String) -> bool:
	for room_id: String in _cave_route(cave_id, target):
		if not s.Caves.explored(s, cave_id, room_id):
			var reason: String = s.Caves.enter_block(s, cave_id, room_id)
			if not reason.is_empty():
				_say("CAVE", "%s：%s" % [s.content.cave_data[cave_id].name, reason])
				barred[cave_id] = int(s.world.day) + Calendar.DAYS_PER_YEAR
				return false
			_do("act", "CAVE", s.enter_room(cave_id, room_id))
			return true
		if s.Caves.guarded(s, cave_id, room_id):
			# Beaten three times running: set the cave aside for a few years and grow stronger first.
			tries[cave_id] = int(tries.get(cave_id, 0)) + 1
			if int(tries[cave_id]) > 3:
				tries[cave_id] = 0
				barred[cave_id] = int(s.world.day) + 5 * Calendar.DAYS_PER_YEAR
				return false
			_do("act", "CAVE", s.Caves.challenge(s, cave_id, room_id))
			return true
		if s.Caves.loot_waits(s, cave_id, room_id):
			_do("act", "CAVE", s.collect_room(cave_id, room_id))
			return true
	return false

## The rooms from an opening room to `target` (breadth first over the links).
func _cave_route(cave_id: String, target: String) -> Array[String]:
	var rooms := {}
	var queue: Array = []
	var came := {}
	for room: Dictionary in s.content.cave_data[cave_id].rooms:
		rooms[str(room.id)] = room
		if bool(room.get("start", false)):
			queue.append(str(room.id))
			came[str(room.id)] = ""
	while not queue.is_empty():
		var at: String = queue.pop_front()
		if at == target:
			break
		for link: Variant in rooms[at].get("links", []):
			if not came.has(str(link)):
				came[str(link)] = at
				queue.append(str(link))
	var path: Array[String] = []
	var walk := target
	while came.has(walk) and not walk.is_empty():
		path.push_front(walk)
		walk = str(came[walk])
	return path

## The things 照川城's 阵枢 asks for a way over the river: 潮心石 and 寒铁 gathered where they lie.
func _gather_for_choice() -> bool:
	if _choice_open("zhenshu_choice"):
		return false
	for need: Array in [["chaoxin_shi", 3, "waihai"], ["ore_hantie", 5, "guzhanchang"]]:
		if s.item_count(str(need[0])) < int(need[1]):
			if _go(str(need[2])):
				return true
			_do("act", "GATHER", s.act("gather"))
			return true
	return false

## An appointment open now (a listed occasion that applies, or one ticked): go there for it once.
func _appointment() -> bool:
	for entry: Dictionary in s.Events.upcoming(s):
		var key := "%s:%d" % [str(entry.event), int(entry.from)]
		if not _planned(str(entry.event)) or kept.has(key) or int(entry.from) > int(s.world.day) or int(entry.to) < int(s.world.day):
			continue
		var place := str(entry.location)
		if place.is_empty() or not s.location_visible(place) or _sealed(place):
			kept[key] = true
			continue
		if _go(place):
			return true
		kept[key] = true
		_do("act", "WAIT", s.wait(1))
		return true
	return false

## Whether someone's offer for this step waits only on stones: if so, earns toward it and is true.
func _short_for(story_id: String, step: Dictionary) -> bool:
	var needed := 0
	for person_id: String in s.content.people:
		for interaction: Dictionary in s.person(person_id).get("interactions", []):
			var conditions: Array = interaction.get("conditions", [])
			if not conditions.any(func(c: Dictionary) -> bool: return c.has("story_at") and c.story_at == [story_id, str(step.id)]):
				continue
			var rest: Array = conditions.filter(func(c: Dictionary) -> bool: return not c.has("stones_at_least"))
			for condition: Dictionary in conditions:
				if condition.has("stones_at_least") and s.Events.all_met(s, rest):
					needed = maxi(needed, int(condition.stones_at_least))
	if needed <= int(s.player.stones):
		return false
	# Beast cores sell well in 南明: hunt where the realm allows, sell when the pack fills.
	if s.item_count("yaodan") + s.item_count("yaodan_small") >= 6:
		if _go("nanming"):
			return true
		for core: String in ["yaodan", "yaodan_small"]:
			if s.item_count(core) > 0:
				_do("act", "SELL", s.sell(core, s.item_count(core)))
				return true
		return true
	var ground := "waihai" if int(s.player.realm) >= 2 and s.location_visible("waihai") else "chifeng"
	if _go(ground):
		return true
	_do("act", "HUNT", s.act("hunt"))
	return true

## A way over the river settled (ascension.gd): to the crossing, and onto the bridge.
func _ascend() -> bool:
	if s.Ascension.route(s).is_empty() or int(s.player.realm) < s.content.realms.size() - 1 or s.Breakthrough.injured(s):
		return false
	if _go("ferry"):
		return true
	var reason: String = s.ascend_block()
	if not reason.is_empty():
		return false
	_mark("飞升天劫")
	_do("act", "ASCEND", s.act("ascend"))
	return true


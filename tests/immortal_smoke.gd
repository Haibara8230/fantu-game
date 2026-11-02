extends SceneTree
## 第 6 批 (spells.gd, ascension.gd): after 化神, roaming the 太虚 learns and deepens 仙术 — 天地 as deep
## as the 道 merged with, 秘术 asked of elders and of 化神 people, 感应 by besting one's own phantom; 仙术
## are cast only in the 飞升天劫, each once a fight; they are saved with the 化神. The 千年天劫 falls a
## thousand years after 化神 (before the lifespan ends), nearer for each 领域, later for each 避劫丹; it
## is fought in phases that differ by the way settled; due, it falls where the player is and failing it is
## death. 化神 people meet theirs too.
const Session = preload("res://scripts/core/session.gd")
const Spells = preload("res://scripts/core/spells.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_roaming()
	_secrets()
	_phantom()
	_casting()
	_saves()
	_countdown()
	_phases()
	_falling()
	_people()
	print("IMMORTAL: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## A 化神 who merged with `path` at `xp`, at the sect's chamber.
func _deity(xp: int = 150000, path: String = "fire", seed_value: int = 31) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("化神", seed_value, ["metal", "wood", "fire"])
	game.player.realm = 4
	game.player.stage = 0
	game.player.longevity = {"test": 900}
	game.player["deity"] = {"dao": path, "temper": 0, "soul": 0}
	game.Dao.ensure(game).xp[path] = xp
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp
	game.player.stones = 100000
	game.player.location = "sect"
	return game

func _roaming() -> void:
	var mortal := Session.new()
	mortal.new_game("凡", 31, ["metal"])
	check(not Spells.roam_block(mortal).is_empty() and mortal.roam().contains("化神"), "only a 化神 roams the 太虚")
	var game := _deity()
	check(Spells.next_roam(game) == "heaven" and Spells.keys(game).is_empty(), "a new 化神 holds no 仙术; the first roam brings 天地")
	var day := int(game.world.day)
	var xp := int(game.player.xp)
	var told: String = game.roam()
	check(int(game.world.day) == day + int(Spells.data(game).roam.days) and Spells.level(game, "heaven") == 1 and told.contains("天地·火"), "a roam takes its days and teaches 天地 of the 道 merged with: %s" % told)
	check(int(game.player.xp) > xp, "the body cultivates meanwhile")
	for index: int in 4:
		game.roam()
	check(Spells.level(game, "heaven") == 5 and Spells.next_roam(game).is_empty() and game.roam().contains("无可再进"), "天地 goes as deep as 大道已成, then roaming brings no more")
	var shallow := _deity(8000)
	for index: int in 3:
		shallow.roam()
	check(Spells.level(shallow, "heaven") == 2, "an old 化神 merged at 略有小成 holds 天地 only to its second level")
	game.player.location = "wild"
	check(game.roam().contains("闭关"), "roaming asks a place of seclusion")

func _secrets() -> void:
	var game := _deity()
	check(not Spells.elder_block(game, "qingyun").is_empty(), "the elder will not see one of little renown")
	game.Renown.change(game, 400)
	var day := int(game.world.day)
	var told: String = game.ask_spell("qingyun")
	check(Spells.level(game, "secret:qingyun") == 1 and int(game.world.day) == day + int(Spells.data(game).secret.days) and told.contains("秘术"), "the sect's elder teaches a 秘术 for its days: %s" % told)
	check(game.ask_spell("qingyun").contains("学过"), "once")
	for index: int in 5:
		game.roam()
	check(Spells.level(game, "heaven") == 5 and Spells.level(game, "secret:qingyun") == 1, "roaming deepens 天地 first")
	game.roam()
	check(Spells.level(game, "secret:qingyun") == 2, "then the 秘术")
	# A 化神 person near, friendly enough, teaches one of their own.
	var person := ""
	for candidate: String in game.living_people():
		if game.is_generated(candidate) and game.People.bring_near(game, candidate):
			person = candidate
			break
	var state: Dictionary = game.People.life_state(game, person)
	check(not Spells.person_block(game, person).is_empty(), "one short of 化神 knows no 仙术")
	state.realm = 4
	Session.Events.person(game, person).relation = 80
	game.player.location = game.People.npc_location(game, person)
	var offered: Array = game.npc_options(person).filter(func(option: Dictionary) -> bool: return str(option.id) == "spell_ask")
	check(offered.size() == 1 and bool(offered[0].available), "a friendly 化神 person offers their 秘术: %s" % str(offered))
	game.interact(person, "spell_ask")
	check(Spells.level(game, Spells.secret_key(person)) == 1 and Spells.name_of(game, Spells.secret_key(person)).contains(str(game.person(person).name)), "and it bears their name")

func _phantom() -> void:
	var game := _deity()
	check(game.face_phantom() != "" and str(game.battle.get("context", "")) == "phantom" and str(game.battle.foe.name) == "己身幻象", "one's phantom is faced in a duel")
	game.flee()
	check(game.battle.is_empty() and Spells.level(game, "sense") == 0, "turned from, it gives nothing")
	check(Spells.phantom_over(game, "won", 0.3).contains("升至") and Spells.level(game, "sense") == 2, "bested with three tenths of health kept: 感应 at the second level")
	check(Spells.phantom_over(game, "won", 0.2).contains("没胜过") and Spells.level(game, "sense") == 2, "bested less well, it stays")
	Spells.phantom_over(game, "won", 1.0)
	check(Spells.level(game, "sense") == 5, "bested untouched, at the fifth")

func _casting() -> void:
	var game := _deity()
	for index: int in 3:
		game.roam()
	game.Renown.change(game, 400)
	game.ask_spell("qingyun")
	Spells.phantom_over(game, "won", 0.5)
	check(not Spells.cast_block(game, "heaven").is_empty(), "outside the 飞升天劫 no 仙术 is cast")
	game.Combat.begin_tribulation(game, "tribulation_ascend")
	game.battle.ascension = "reopen"
	var shield := int(game.battle.get("shield", 0))
	game.cast_spell("heaven")
	check(int(game.battle.shield) == shield + int(round(float(game.player.max_hp) * 0.08 * 3)), "天地 raises a shield by its level")
	check(game.cast_spell("heaven").contains("已用过"), "each once a fight")
	game.player.hp = 10
	game.cast_spell("secret:qingyun")
	check(int(game.player.hp) == 10 + int(round(float(game.player.max_hp) * 0.1)), "秘术 heals")
	game.cast_spell("sense")
	var cut: Dictionary = game.battle.spell_cut
	check(is_equal_approx(float(cut.share), 0.06 * 3) and int(cut.bolts) == 3, "感应 lessens the next bolts: %s" % str(cut))
	check(Spells.lessen(game, 100) == 82 and int(game.battle.spell_cut.bolts) == 2, "by its share, one bolt at a time")

func _saves() -> void:
	var game := _deity()
	game.roam()
	Spells.phantom_over(game, "won", 0.5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and Spells.level(copy, "heaven") == 1 and Spells.level(copy, "sense") == 3, "仙术 are saved with the 化神")
	var broken: Dictionary = saved.duplicate(true)
	broken.player.deity.spells.heaven = 9
	check(not Session.new().restore(broken), "a 仙术 past its top is refused")
	var odd: Dictionary = saved.duplicate(true)
	odd.player.deity.spells["nothing"] = 1
	check(not Session.new().restore(odd), "an unknown 仙术 is refused")
	var old: Dictionary = saved.duplicate(true)
	old.player.deity.erase("spells")
	var older := Session.new()
	check(older.restore(old) and Spells.keys(older).is_empty(), "a 化神 from before 仙术 loads with none")

func _countdown() -> void:
	var game := _deity()
	game.Ascension.start_countdown(game)
	var latest: int = game.lifespan_end_day() - 10 * 360
	check(game.Ascension.due(game) == mini(int(game.world.day) + 1000 * 360, latest), "the 天劫 falls a thousand years after 化神, or ten before the lifespan ends (%d)" % game.Ascension.due(game))
	var due: int = game.Ascension.due(game)
	game.Ascension.domain_used(game)
	check(game.Ascension.due(game) == due - 3 * 360, "a 领域 unfolded brings it three years nearer")
	due = game.Ascension.due(game)
	game.add_item("bijie_dan", 4)
	game.use_item("bijie_dan")
	check(game.Ascension.due(game) == due + 100 * 360 and is_equal_approx(game.Ascension.harm(game), 1.15), "a 避劫丹 puts it off a hundred years, the 天劫 15%% heavier")
	game.use_item("bijie_dan")
	game.use_item("bijie_dan")
	check(not game.use_block("bijie_dan").is_empty() and game.item_count("bijie_dan") == 1, "no more than three")
	var mortal := Session.new()
	mortal.new_game("凡", 31, ["metal"])
	mortal.add_item("bijie_dan", 1)
	check(not mortal.use_block("bijie_dan").is_empty(), "only a 化神 can take one")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	saved.player.deity.erase("due")
	saved.player.deity.erase("delays")
	var older := Session.new()
	check(older.restore(saved) and older.Ascension.due(older) > int(older.world.day), "a 化神 from before counts the 天劫 from the day loaded")
	var heavy: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	heavy.player.deity.delays = 4
	check(not Session.new().restore(heavy), "more 避劫丹 than allowed is refused")

func _phases() -> void:
	var game := _deity()
	game.Ascension.start_countdown(game)
	check(game.Ascension.phases(game, "reopen") == ["thunder", "demon", "cloud"], "修复重开: 雷劫, 心魔劫, 劫云")
	var plain: float = game.Ascension.bolt_scale(game, "reopen", "thunder")
	for flag: String in ["shouchuan_joined", "shouchuan_pact", "wuzong_champion"]:
		game.world.flags[flag] = true
	check(game.Ascension.phases(game, "reopen") == ["thunder", "demon"] and is_equal_approx(game.Ascension.bolt_scale(game, "reopen", "thunder"), plain * 0.7), "three who help spare 劫云 and lessen each bolt by three tenths")
	check(game.Ascension.phases(game, "replace") == ["thunder", "demon", "cloud"], "替换旧阵 without the 阵道 keeps 心魔劫")
	game.Dao.ensure(game).xp["array"] = 30000
	check(game.Ascension.phases(game, "replace") == ["thunder", "array", "cloud"] and game.Ascension.bolt_scale(game, "replace", "array") < game.Ascension.bolt_scale(game, "replace", "thunder"), "with the 阵道 融会贯通, 心魔劫 turns to 阵劫, its bolts lessened")
	check(game.Ascension.phases(game, "self")[0] == "trial" and game.Ascension.readiness(game, "self").size() >= 2, "自寻通路 begins with a trial, and the page says what each way holds")
	# Early, at the crossing: each phase won brings the next; the trial deepens every 仙术.
	game.roam()
	game.world.flags["path_self"] = true
	game.world.flags["ascension_open"] = true
	game.player.location = "ferry"
	game.act("ascend")
	check(str(game.battle.get("ascension", "")) == "self" and str(game.battle.get("title", "")) == "幻象考验" and not bool(game.battle.get("deadly", false)), "going early, the trial comes first and is not to the death")
	var held := Session.new()
	check(held.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and int(held.player.ascending.at) == 0, "a 天劫 under way survives a save")
	game.battle.clear()
	var heaven := Spells.level(game, "heaven")
	game.player.hp = 10
	var told: String = game.Ascension.over(game, "self", true)
	check(Spells.level(game, "heaven") == heaven + 1 and int(game.player.ascending.at) == 1 and str(game.battle.get("title", "")) == "雷劫" and int(game.player.hp) > 10, "past the trial every 仙术 deepens, health partly back, then 雷劫: %s" % told)
	check(float(game.battle.get("bolt_scale", 0.0)) > 0.0, "the bolts carry the way's weight")
	game.battle.clear()
	game.Ascension.over(game, "self", true)
	game.battle.clear()
	game.Ascension.over(game, "self", true)
	game.battle.clear()
	game.Ascension.over(game, "self", true)
	check(str(game.ended.get("kind", "")) == "ascension" and str(game.ended.get("route", "")) == "self", "the last phase weathered, the life ends in ascension")
	var broken: Dictionary = JSON.parse_string(JSON.stringify(held.snapshot()))
	broken.player.ascending.at = 9
	check(not Session.new().restore(broken), "a phase past the last is refused")

func _falling() -> void:
	var game := _deity()
	game.Ascension.start_countdown(game)
	game.player.deity.due = int(game.world.day) + 20
	game.wait(60)
	check(int(game.world.day) == game.Ascension.due(game) and not game.battle.is_empty() and bool(game.battle.get("deadly", false)) and bool(game.player.ascending.forced), "due, the 天劫 falls where the player is, stopping the days, to the death")
	check(str(game.player.ascending.route) == "self", "with no way settled it is weathered as 自寻通路")
	game.battle.clear()
	game.Ascension.over(game, "self", false)
	check(str(game.ended.get("kind", "")) == "fallen", "failing it is death")
	var early := _deity()
	early.Ascension.start_countdown(early)
	early.world.flags["path_reopen"] = true
	early.world.flags["ascension_open"] = true
	early.player.location = "ferry"
	early.act("ascend")
	early.battle.clear()
	early.Ascension.over(early, "reopen", false)
	check(early.ended.is_empty() and early.ascend_block().contains("伤"), "going early, failing only wounds")

func _people() -> void:
	var game := _deity()
	var life := {"id": "g:1:0", "birth": 0}
	var first: Dictionary = game.People.Lives.ascent(game.content, 5, life, 3600)
	check(first == game.People.Lives.ascent(game.content, 5, life, 3600) and int(first.day) >= 3600 + 200 * 360 and int(first.day) <= 3600 + 900 * 360 and str(first.cause) in ["ascended", "tribulation"], "a 化神 person's 天劫 falls some centuries on, the same every time: %s" % str(first))
	check(game.People.cause_text(game, "ascended") != game.People.cause_text(game, "age") and game.People.cause_text(game, "tribulation").contains("渡劫"), "and the obituary says how it went")

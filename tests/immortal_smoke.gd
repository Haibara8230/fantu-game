extends SceneTree
## 第 6 批 (spells.gd): after 化神, roaming the 太虚 learns and deepens 仙术 — 天地 as deep as the 道
## merged with, 秘术 asked of elders and of 化神 people, 感应 by besting one's own phantom; 仙术 are cast
## only in the 飞升天劫, each once a fight; they are saved with the 化神.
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

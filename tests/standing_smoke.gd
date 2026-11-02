extends SceneTree
## 第 7 批之二 (standing.gd): city guards turn the ill-famed away from shops, inns, boards and auctions
## while the 鬼市, 散修盟 and one's estate still serve, and may be paid off; the renowned learn each
## sect's 不传之秘 once; the infamous storm a sect for a 玉简 at a price in 名声 and lasting enmity.
const Session = preload("res://scripts/core/session.gd")
const Standing = preload("res://scripts/core/standing.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_guards()
	_secrets()
	_raid()
	_saves()
	print("STANDING: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 23) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("声望", seed_value, ["metal", "wood", "fire"])
	game.player.stones = 10000
	game.player.longevity = {"test": 300}
	return game

func _guards() -> void:
	var game := _game()
	game.player.location = "nanming"
	check(game.available_here("shop") and not Standing.barred(game), "the 籍籍无名 are served")
	game.Renown.change(game, -60)
	check(Standing.barred(game) and not game.available_here("shop") and not game.available_here("inn_rest") and not game.available_here("commissions"), "at 声名狼藉 the city's shops, inn and boards turn the player away")
	check(game.available_here("league"), "散修盟's branch still serves")
	game.player.location = "market"
	check(game.available_here("guishi") and not game.available_here("sell"), "the 鬼市 still serves in 云溪, its shops do not")
	game.player.location = "town"
	check(not Standing.barred(game), "outside the five cities nothing changes")
	game.player.location = "nanming"
	var price := Standing.bribe_price(game)
	var stones := int(game.player.stones)
	game.bribe_guards()
	check(price == 200 and int(game.player.stones) == stones - price and game.available_here("shop"), "200 stones buy the guards' blind eye")
	game.wait(31)
	check(Standing.barred(game), "for thirty days")
	game.Renown.change(game, -300)
	check(Standing.bribe_price(game) > price, "dearer the worse the name")

func _secrets() -> void:
	var game := _game()
	game.player.location = "chixiao_gate"
	check(not Standing.secret_block(game, "chixiao").is_empty(), "a sect keeps its secret from the little known")
	game.Renown.change(game, 320)
	var day := int(game.world.day)
	var told: String = game.learn_secret("chixiao")
	var slips: Array = game.player.items.keys().filter(func(id: String) -> bool: return id.begins_with("j:"))
	check(slips.size() == 1 and int(game.content.technique(str(slips[0]).trim_prefix("j:")).tier) == 4 and str(game.content.technique(str(slips[0]).trim_prefix("j:")).element) == "fire" and int(game.world.day) == day + 60, "名满天南: 赤霄 teaches a 地阶 slip of fire for sixty days: %s" % told)
	check(game.learn_secret("chixiao").contains("学过"), "once a sect")
	var own := _game()
	own.player.location = "sect"
	own.Renown.change(own, 320)
	check(own.Sect.member(own) and Standing.secret_block(own, "qingyun").contains("真传"), "one's own sect teaches its 真传 only, whatever the name")
	own.player.rank = own.Sect.rank_index(own, "true")
	check(Standing.secret_block(own, "qingyun").is_empty(), "and then gladly")

func _raid() -> void:
	var game := _game()
	game.player.location = "chixiao_gate"
	check(not Standing.raid_block(game, "chixiao").is_empty(), "the well-thought-of storm no gate")
	game.Renown.change(game, -20)
	check(Standing.raid_block(game, "chixiao").is_empty() and Standing.raid_terms(game, "chixiao").size() == 4, "the infamous may, the terms told first")
	game.raid_sect("chixiao")
	check(str(game.battle.get("context", "")) == "raid" and game.flee().contains("退不得"), "the first fight, no way back")
	game.Combat._win(game)
	check(str(game.battle.get("context", "")) == "raid" and int(Standing.state(game).raid.at) == 1, "won, the elder next")
	game.Combat._win(game)
	check(str(game.battle.get("context", "")) == "tribulation" and str(game.battle.get("raid", "")) == "chixiao", "then the mountain's array")
	var renown: int = game.Renown.value(game)
	var stones := int(game.player.stones)
	game.Combat._trial_over(game, "won")
	check(Standing.hostile(game, "chixiao") and game.Renown.value(game) == renown - 150 and int(game.player.stones) > stones and game.player.items.keys().any(func(id: String) -> bool: return id.begins_with("j:")), "broken, its slip and stones taken, 名声 −150, the sect an enemy")
	check(game.Sect.join_block(game, "chixiao").contains("劫过") and not game.available_here("forge") and game.available_here("join_sect"), "it takes no one who stormed it and shuts its gate")
	check(Standing.raid_block(game, "chixiao").contains("年内"), "nor can it be stormed again within ten years")
	# Its disciples set on the player at its gate.
	game.world.flags["tiannan_known"] = true
	game.player.location = "chifeng"
	game.battle.clear()
	game.travel("chixiao_gate")
	check(not game.battle.is_empty() and str(game.battle.get("title", "")).contains("赤霄门弟子"), "arriving at its gate, its disciples set on the player")
	var failed := _game(24)
	failed.player.location = "xuanyue_gate"
	failed.Renown.change(failed, -20)
	failed.raid_sect("xuanyue")
	var before: int = failed.Renown.value(failed)
	failed.Combat._lose(failed)
	check(failed.battle.is_empty() and failed.Breakthrough.injured(failed) and failed.Renown.value(failed) == before - 30 and not Standing.hostile(failed, "xuanyue"), "beaten, hurt and a little worse thought of")

func _saves() -> void:
	var game := _game()
	game.world.flags["tiannan_known"] = true
	game.player.location = "chixiao_gate"
	game.Renown.change(game, -20)
	game.raid_sect("chixiao")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and str(copy.battle.get("context", "")) == "raid" and str(Standing.state(copy).raid.sect) == "chixiao", "a raid under way is saved")
	var broken: Dictionary = saved.duplicate(true)
	broken.world.standing.raid.at = 7
	check(not Session.new().restore(broken), "a fight past the third is refused")
	var old: Dictionary = saved.duplicate(true)
	old.world.erase("standing")
	old.battle = {}
	var older := Session.new()
	check(older.restore(old) and Standing.state(older).raided.is_empty(), "a journey from before starts with nothing paid, learned or raided")

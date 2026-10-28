extends SceneTree
## 属性丹 and 悟性 (elixirs.gd): pills that raise 资质, 悟性, 气血上限, 遁速, 神识 and 寿元 for good, each
## weaker the more of the same were taken (耐药) and doing nothing past the list; a pill above the realm
## leaves more 丹毒. 悟性 shortens studying; heavy 丹毒 costs an orb a turn in a duel and a realm entered
## washes half of it out. What was taken survives a save.
const Session = preload("res://scripts/core/session.gd")
const Arsenal = preload("res://scripts/core/arsenal.gd")
const Talents = preload("res://scripts/core/talents.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_data()
	_wit()
	_tolerance()
	_aptitude()
	_attributes()
	_toxin()
	_saved()
	print("ELIXIRS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## A 筑基 cultivator without talents, at `realm`.
func _plain(realm: int = 1) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("服丹", 5, ["metal", "wood", "fire"])
	game.player.talents = []
	game.player.flaws = []
	game.player.realm = realm
	game.player.stage = 0
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp
	return game

## Gives one pill and swallows it with the toxin cleared first; returns what the game said.
func _take(game: Session, item_id: String) -> String:
	game.player.toxin = 0
	game.add_item(item_id, 1)
	return game.use_item(item_id)

func _data() -> void:
	var game := Session.new()
	check(game.content.error_message.is_empty(), "the 属性丹 pass their checks: " + game.content.error_message)
	var pills: Dictionary = game.content.elixir_data.items
	check(pills.size() == 18, "six attributes, three tiers each")
	for kind: String in game.Elixirs.KINDS:
		var tiers: Array = pills.keys().filter(func(item_id: String) -> bool: return str(pills[item_id].kind) == kind).map(func(item_id: String) -> int: return int(pills[item_id].min_realm))
		tiers.sort()
		check(tiers == [1, 2, 3], "%s has a pill for 筑基, 金丹 and 元婴" % kind)
	for item_id: String in pills:
		var item: Dictionary = game.content.item(item_id)
		check(str(item.get("category", "")) == "pill" and item.has("elixir") and int(item.get("toxin", 0)) > 0, "%s is an ordinary pill that leaves 丹毒" % item_id)
	var sold := func(location_id: String, item_id: String) -> bool: return game.content.locations[location_id].shop.any(func(good: Dictionary) -> bool: return good.item == item_id)
	check(sold.call("changqing_valley", "mingxin_dan") and sold.call("changqing_valley", "xisui_dan"), "长青谷's 丹坊 sells the 筑基 pills")
	check(sold.call("nanming", "qingling_dan"), "南明 sells the 金丹 pills")
	var lots: Array = game.content.auction_data.auctions.wuzong_yibao.pool.map(func(lot: Dictionary) -> String: return str(lot.get("item", "")))
	check("tongxuan_dan" in lots and "wanshou_dan" in lots, "the 元婴 pills come up at the 五宗 auction")
	var broken := Session.new()
	broken.content.elixir_data.tolerance = [100, 0]
	check(not broken.Elixirs.valid_data(broken.content), "a tolerance share of nothing is refused")
	broken.content.elixir_data.tolerance = [100]
	broken.content.elixir_data.items.mingxin_dan.kind = "luck"
	check(not broken.Elixirs.valid_data(broken.content), "an attribute nobody knows is refused")

func _wit() -> void:
	var game := _plain()
	check(game.Elixirs.wit(game) == 0, "no talent, no pill: 悟性 0")
	var technique := {"study_days": 100, "element": "water"}
	check(game.study_days(technique) == 100, "悟性 0 leaves the days as they are")
	game.player.talents = ["wuxing"]
	check(game.Elixirs.wit(game) == 20, "过人悟性 brings 悟性 20")
	game.player.talents = []
	game.player["elixirs"] = {"taken": {}, "gains": {"wit": 100}}
	check(game.study_days(technique) == 50, "悟性 100 halves the days of study")
	game.player.elixirs.gains.wit = 1000
	check(game.Elixirs.wit(game) == int(game.content.elixir_data.wit.most), "悟性 counts no further than its cap")
	check(game.study_days(technique) == 33, "so the days go no lower than a third")
	game.player.elixirs.gains.wit = 0
	game.player.flaws = ["yudun"]
	check(game.Elixirs.wit(game) == -10 and game.study_days(technique) > 100, "愚钝 lowers 悟性 and slows study")
	check(game.Elixirs.wit_text(game).contains("用时"), "the status page says what 悟性 does")

func _tolerance() -> void:
	var game := _plain()
	var said := _take(game, "mingxin_dan")
	check(game.Elixirs.wit(game) == 6, "the first 明心丹 brings 悟性 +6")
	check(said.contains("悟性 +6"), "and the chronicle says so: " + said)
	check(game.toxin() == 25, "it leaves its 丹毒")
	_take(game, "mingxin_dan")
	check(game.Elixirs.wit(game) == 10, "the second brings seven tenths: +4")
	check(game.Elixirs.status_text(game, "mingxin_dan").contains("已服 2 枚"), "the bag counts what was taken")
	for count: int in 3:
		_take(game, "mingxin_dan")
	check(game.Elixirs.taken(game, "mingxin_dan") == 5, "five taken")
	check(game.Elixirs.wit(game) == 6 + 4 + 3 + 2 + 1, "each weaker than the last")
	game.add_item("mingxin_dan", 1)
	check(not game.use_block("mingxin_dan").is_empty(), "the sixth is refused, tolerance being full")
	check(game.item_count("mingxin_dan") == 1, "and stays in the bag")
	_take(game, "qingling_dan")
	check(game.toxin() == 35 + 30, "a 金丹 pill taken at 筑基 leaves more 丹毒")
	check(game.Elixirs.wit(game) == 16 + 10, "another kind of pill has its own tolerance")
	var gifted := _plain()
	gifted.player.talents = ["yaoti"]
	_take(gifted, "guben_dan")
	check(gifted.Elixirs.gain(gifted.player, "hp") == 30, "a talent for pills strengthens them (药体 +50%)")
	var full := _plain()
	full.player.toxin = 90
	full.player.toxin_day = int(full.world.day)
	full.add_item("ninghun_dan", 1)
	check(full.use_block("ninghun_dan").contains("丹毒"), "a body full of 丹毒 refuses another pill")

func _aptitude() -> void:
	var game := _plain()
	var before: int = Talents.score(game.content, Talents.root_score(game.content, game.player.roots), Talents.owned(game))
	for count: int in 5:
		_take(game, "xisui_dan")
	var gained := game.Elixirs.gain(game.player, "aptitude")
	check(gained == 2 + 1 + 1 + 1 + 1, "five 洗髓丹 add six points: " + str(gained))
	check(int(game.aptitude().index) >= int(Talents.aptitude(game.content, before).index), "资质 rises or holds")
	check(game.aptitude().index == Talents.aptitude(game.content, before + gained).index, "the pills' points count toward 资质")
	_take(game, "fasui_dan")
	check(game.Elixirs.gain(game.player, "aptitude") == int(game.content.elixir_data.kinds.aptitude.most), "资质 from pills stops at its cap")
	game.add_item("fasui_dan", 1)
	check(game.use_block("fasui_dan").contains("到头"), "and the next is refused")

func _attributes() -> void:
	var game := _plain()
	var hp := int(game.player.max_hp)
	_take(game, "guben_dan")
	check(int(game.player.max_hp) == hp + 20 and int(game.player.hp) == int(game.player.max_hp), "固本丹: 气血上限 +20, and the health with it")
	var sense: int = game.sense()
	_take(game, "ninghun_dan")
	check(game.sense() == sense + 3, "宁魂丹: 神识 +3")
	var life: int = game.lifespan()
	_take(game, "yishou_dan")
	check(game.lifespan() == life + 4, "益寿丹: 寿元 +4")
	_take(game, "yishou_dan")
	check(game.lifespan() == life + 4 + 3, "the second 益寿丹 weaker, unlike the once-only 延寿丹")
	var speed: int = game.Combat.speed(game)
	var road := {"days": 20}
	var days: int = game.route_days(road)
	game.player.elixirs.gains["speed"] = 25
	check(game.Combat.speed(game) > speed, "遁速 pills quicken the 遁速 of a duel")
	check(game.route_days(road) == int(round(float(days) * 100.0 / 125.0)), "and shorten the road")
	check(game.Elixirs.summary(game).contains("遁速 +25%"), "the status page sums the pills")

func _toxin() -> void:
	var game := _plain()
	game.Combat.begin_battle(game, "wolf", "event")
	var draw: int = game.Combat.draw_count(game)
	game.player.toxin = 60
	game.player.toxin_day = int(game.world.day)
	check(game.Combat.draw_count(game) == draw - 1, "丹毒 at 60 costs an orb each turn in a duel")
	game.player.toxin = 59
	check(game.Combat.draw_count(game) == draw, "below it nothing")
	var rising := _plain(0)
	rising.player.toxin = 80
	rising.player.toxin_day = int(rising.world.day)
	rising.Breakthrough._ascend(rising, 1, 0, [], {})
	check(int(rising.player.realm) == 1 and rising.toxin() == 40, "a realm entered washes half the 丹毒 out")

func _saved() -> void:
	var game := _plain()
	_take(game, "mingxin_dan")
	_take(game, "guben_dan")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a journey with pills taken survives a save")
	check(copy.Elixirs.wit(copy) == 6 and copy.Elixirs.taken(copy, "mingxin_dan") == 1, "and what they gave")
	check(int(copy.player.max_hp) == int(game.player.max_hp), "the health cap with them")
	var old: Dictionary = JSON.parse_string(JSON.stringify(_plain().snapshot()))
	old.player.erase("elixirs")
	var older := Session.new()
	check(older.restore(old) and older.Elixirs.wit(older) == 0, "a save from before the pills restores with none")
	var greedy: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	greedy.player.elixirs.gains["aptitude"] = 99
	check(not Session.new().restore(greedy), "资质 past what pills can give is refused")
	var gluttony: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	gluttony.player.elixirs.taken["mingxin_dan"] = 9
	check(not Session.new().restore(gluttony), "more of one pill than tolerance allows is refused")
	var odd: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	odd.player.elixirs.gains["luck"] = 3
	check(not Session.new().restore(odd), "an attribute nobody knows is refused")

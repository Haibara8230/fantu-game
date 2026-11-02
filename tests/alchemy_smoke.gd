extends SceneTree
## 炼丹, 丹毒 and the 灵田: recipes by natures and powers, the herbs and what is known of them, the 药引's
## 寒热, 药渣 and 废丹, brewing freely, furnaces with their grades and wear, talismans and the fire, fine
## pills where pills are asked for, toxin, the field and its grades, saves and their migration, and
## static checks.
const Session = preload("res://scripts/core/session.gd")
const Content = preload("res://scripts/core/content.gd")
const Sources = preload("res://scripts/core/sources.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	# A script error aborts this function before quit(); the watchdog turns that hang into a failure.
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_recipes()
	_brewing()
	_free()
	_furnaces()
	_market()
	_determinism()
	_toxin()
	_fine_pills()
	_field()
	_forging()
	_sources()
	_saves()
	_static_checks()
	print("ALCHEMY: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game() -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("丹师", 11, ["metal", "wood", "fire"])
	return game

## Where a breakthrough pill is known to be had, for the current goals (docs/WORLD_EXPANSION.md 7.6,
## item 41): the market's shop, the sect's exchange with its rank, and a known recipe with the herbs in
## hand against those it asks.
func _sources() -> void:
	var game := _game()
	var found := Sources.of(game, "foundation_pill")
	var kinds: Array = found.map(func(source: Dictionary) -> String: return source.kind)
	check(kinds == ["shop", "exchange"] and str(found[0].text).contains("280 灵石") and not bool(found[1].ready) and str(found[1].text).contains("外门精英"), "a 筑基丹 is sold at the market and exchanged by the elite (%s)" % [found])
	game.Alchemy.learn(game, "foundation")
	game.set_item_count("lingzhi", 1)
	var brewing: Dictionary = Sources.of(game, "foundation_pill").back()
	check(brewing.kind == "recipe" and str(brewing.text).contains("灵芝 1/1") and str(brewing.text).contains("回春草 0/3") and not bool(brewing.ready), "a known recipe counts its standard herbs in hand")
	for herb: String in ["lingzhi", "xueling_shen", "huichun_grass"]:
		game.set_item_count(herb, 5)
	check(bool(Sources.of(game, "foundation_pill").back().ready), "and is ready once every herb is there")
	check(["ningyuan_dan", "huaying_dan", "huashen_dan"].all(func(item_id: String) -> bool: return game.content.item(item_id).is_empty()), "no pill for the breakthroughs past 筑基: those rest on the cultivator")
	check(not game.shop_goods().any(func(good: Dictionary) -> bool: return game.content.item(str(good.item)).has("breakthrough")), "nor does the market sell their treasures")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	kept.player.items["ningyuan_dan"] = 1
	var reloaded := Session.new()
	check(reloaded.restore(kept) and not reloaded.player.items.has("ningyuan_dan"), "a journey still carrying a retired pill loads, the pill gone")
	check(Sources.line(game, "jade_han").is_empty(), "nothing known, nothing told")

## 炼器: three of one material at the market's 器铺 make a piece at its tier, of the chosen base and
## element; its affixes follow the world and the count; a wrong material or too few are refused.
func _forging() -> void:
	var game := _game()
	game.travel("market")
	check(game.available_here("forge"), "the market's street has a forge")
	game.set_item_count("ore_qinggang", 3)
	game.set_item_count("silk_qing", 3)
	game.player.stones = 100
	var plan := {"material": "ore_qinggang", "base": "sword", "element": "fire"}
	check(game.Forge.block(game, {"material": "silk_qing", "base": "sword", "element": "none"}).contains("打不出"), "silk makes no sword")
	var twin := _game()
	twin.travel("market")
	twin.set_item_count("ore_qinggang", 3)
	twin.player.stones = 100
	var day := int(game.world.day)
	game.forge_item(plan)
	twin.forge_item(plan)
	var made: Array = game.player.items.keys().filter(func(item_id: String) -> bool: return item_id.begins_with("e:sword:2:fire:"))
	check(made.size() == 1 and game.item_count("ore_qinggang") == 0 and int(game.player.stones) == 80 and int(game.world.day) == day + 10, "three 青钢锭 make a 黄阶 fire sword for 20 stones and ten days")
	check(twin.player.items.has(made[0]), "the same world forges the same piece")
	check(game.Forge.block(game, plan).contains("不足"), "without materials nothing is forged")
	check(int(game.player.forged) == 1, "the count of pieces forged is kept")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and int(copy.player.forged) == 1, "and survives a save")
	game.travel("sect")
	game.set_item_count("ore_qinggang", 3)
	check(game.Forge.block(game, plan).contains("器铺"), "and only at a forge")

func _recipes() -> void:
	var game := _game()
	check(game.content.error_message.is_empty(), "the content with alchemy loads: " + game.content.error_message)
	check(game.known_recipes().is_empty() and game.alchemy_block({"recipe": "liaoshang", "fire": "gentle", "aid": ""}).contains("不会"), "a new journey knows no recipe")
	game.set_item_count("recipe_liaoshang", 1)
	game.use_item("recipe_liaoshang")
	check(game.known_recipes() == ["liaoshang"] and game.item_count("recipe_liaoshang") == 0, "reading a 丹方 teaches its recipe")
	check(game.journal_lines()[-1].contains("研读疗伤丹丹方"), "reading is recorded as reading, not swallowing")
	game.set_item_count("recipe_liaoshang", 1)
	check(game.use_block("recipe_liaoshang").contains("已通晓"), "a known recipe is not read twice")
	game.player.location = "market"
	check(game.buy("recipe_liaoshang").contains("已通晓"), "nor bought again")
	game.player.location = "sect"
	Session.Events.apply(game, [{"recipe": "ningqi"}])
	check(game.known_recipes() == ["liaoshang", "ningqi"] and Session.Events.met(game, {"recipe": "ningqi"}), "an effect can teach a recipe and a condition can ask for one")
	check(game.Alchemy.needs_text(game, "liaoshang").contains("活血 1") and game.Alchemy.needs_text(game, "liaoshang").contains("培元 2"), "a recipe asks natures and powers, not herbs")
	var herbs: Dictionary = game.content.herb_data.items
	check(herbs.size() == 30 and [1, 2, 3, 4].all(func(tier: int) -> bool: return herbs.values().filter(func(herb: Dictionary) -> bool: return int(herb.tier) == tier).size() >= 7), "thirty herbs, seven or more of each tier from 一品 to 四品")
	check(game.Alchemy.power(game, "huichun_grass") == 1 and game.Alchemy.power(game, "xueling_shen") == 3 and game.Alchemy.power(game, "lingzhi") == 9 and game.Alchemy.power(game, "puti_zi") == 36, "power by tier: 1, 3, 9, 36")
	check(game.content.alchemy_data.recipes.size() == 24, "six recipes of old and eighteen of 属性丹")
	check(game.content.item("recipe_mingxin_dan").get("category", "") == "recipe" and game.content.locations.changqing_valley.shop.any(func(good: Dictionary) -> bool: return good.item == "recipe_mingxin_dan"), "a 属性丹's recipe is read from its own 丹方, sold where its herbs are")
	# What is known of the herbs: the recipe's standard herbs where they stand, nothing else.
	check(game.Alchemy.herb_known(game, "huichun_grass", "main") and game.Alchemy.herb_known(game, "huichun_grass", "aux") and not game.Alchemy.herb_known(game, "huichun_grass", "guide"), "a recipe learned tells its herbs where it puts them")
	check(not game.Alchemy.herb_known(game, "tiegu_teng", "main") and game.Alchemy.herb_text(game, "tiegu_teng").contains("？"), "an unknown herb's natures are hidden")
	game.set_item_count("herbal_1", 1)
	game.use_item("herbal_1")
	check(game.Alchemy.herb_known(game, "tiegu_teng", "guide") and not game.Alchemy.herb_known(game, "xueling_shen", "main"), "a 草集 tells every herb of its tier")
	check(game.journal_lines()[-1].contains("研读"), "and is read, not swallowed")
	var gifted := _game()
	gifted.player.talents = ["wenxiang"]
	check(gifted.Alchemy.herb_known(gifted, "xueling_shen", "aux") and not gifted.Alchemy.herb_known(gifted, "lingzhi", "aux"), "闻香识药 knows the herbs up to 二品 from birth")

## A plan of four slots, as the alchemy page sets one out.
func _plan(recipe_id: String, main: Array, aux: Array, guide: Array = [], batch: int = 1) -> Dictionary:
	var plan := {"recipe": recipe_id, "main": {"herb": main[0], "count": main[1]}, "aux": [], "guide": {"herb": "", "count": 0}, "batch": batch, "fire": "gentle", "aid": ""}
	for slot: Array in aux:
		plan.aux.append({"herb": slot[0], "count": slot[1]})
	if not guide.is_empty():
		plan.guide = {"herb": guide[0], "count": guide[1]}
	return plan

func _brewing() -> void:
	var game := _game()
	Session.Events.apply(game, [{"recipe": "liaoshang"}, {"recipe": "huiqi"}])
	game.set_item_count("huichun_grass", 4)
	var plan: Dictionary = game.alchemy_plan("liaoshang")
	check(plan.main == {"herb": "huichun_grass", "count": 1} and plan.aux == [{"herb": "huichun_grass", "count": 2}] and plan.guide == {"herb": "huichun_grass", "count": 1} and plan.fire == "gentle", "the plan sets out the standard herbs and a fitting 药引 that is carried")
	var odds: Dictionary = game.alchemy_odds(plan)
	check(int(odds.success) == 70 and int(odds.fine) == 10 and odds.yield == [1, 1] and bool(odds.balanced) and int(odds.days) == 3 and str(odds.outcome) == "pill" and int(odds.dregs) == 0, "a first brew at the sect's furnace has the recipe's odds")
	check(int(odds.wear) == 0 and int(odds.furnace.durability) < 0, "the sect's furnace is borrowed and does not wear")
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	var day := int(game.world.day)
	game.brew(plan)
	check(game.item_count("liaoshang_pill") == 1 and game.item_count("huichun_grass") == 0 and int(game.world.day) == day + 3, "a brew takes the herbs and the days and gives a pill")
	check(int(game.player.practice.liaoshang) == 1 and int(game.alchemy_odds(game.alchemy_plan("liaoshang")).success) == 73, "practice raises the odds a little")
	check(game.Alchemy.herb_known(game, "huichun_grass", "guide"), "a brew tells what a herb did as the 药引")
	game.set_item_count("huichun_grass", 8)
	var twice: Dictionary = game.alchemy_plan("liaoshang")
	twice.batch = 2
	check(game.Alchemy.cost(game, twice) == {"huichun_grass": 8} and game.alchemy_odds(twice).yield == [2, 2], "two pills at once take twice the herbs")
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.0}
	game.brew(twice)
	check(game.item_count("liaoshang_pill_fine") == 2, "a fine roll makes the whole furnace fine")
	# 寒热: 凝露草 is cold, so the 药引 must be hot.
	game.set_item_count("ninglu_grass", 2)
	game.set_item_count("huichun_grass", 1)
	var cold: Dictionary = game.alchemy_plan("huiqi")
	check(cold.guide.herb == "" and game.alchemy_block(cold).contains("热性药引"), "no hot herb held, the cold 辅药 cannot be balanced and the brew is refused")
	game.set_item_count("chiyan_flower", 1)
	check(game.alchemy_plan("huiqi").guide.herb == "chiyan_flower" and bool(game.alchemy_odds(game.alchemy_plan("huiqi")).balanced), "a hot herb balances them")
	game.set_item_count("huichun_grass", 2)
	var neutral := game.alchemy_plan("huiqi")
	neutral.guide = {"herb": "huichun_grass", "count": 1}
	check(game.alchemy_block(neutral).contains("寒热不平"), "a neutral 药引 does not")
	game.fortune = {"alchemy": 0.99, "alchemy_fine": 0.0}
	var hp := int(game.player.hp)
	var before: int = game.item_count("huiqi_pill")
	game.brew(game.alchemy_plan("huiqi"))
	check(game.item_count("huiqi_pill") == before and game.item_count("chiyan_flower") == 0 and game.item_count("ninglu_grass") == 0 and int(game.player.hp) == hp, "a failed brew under a gentle fire only loses the herbs")
	game.set_item_count("huichun_grass", 4)
	var fierce: Dictionary = game.alchemy_plan("liaoshang")
	fierce.fire = "fierce"
	var risky: Dictionary = game.alchemy_odds(fierce)
	check(int(risky.success) == int(game.alchemy_odds(game.alchemy_plan("liaoshang")).success) - 10 and int(risky.fine) == int(game.alchemy_odds(game.alchemy_plan("liaoshang")).fine) + 15 and bool(risky.burst), "武火 trades odds for fine pills and risks the furnace")
	game.brew(fierce)
	check(int(game.player.hp) == hp - int(game.player.max_hp) * 15 / 100 and game.journal_lines()[-1].contains("炸开"), "a failed 武火 brew bursts the furnace and burns")
	game.set_item_count("huichun_grass", 4)
	game.set_item_count("kongho_fu", 1)
	var bare := int(game.alchemy_odds(fierce).success)
	fierce.aid = "kongho_fu"
	var held: Dictionary = game.alchemy_odds(fierce)
	check(int(held.success) == bare + 15 and not bool(held.burst), "a 控火符 steadies the fire and the odds")
	hp = int(game.player.hp)
	game.brew(fierce)
	check(int(game.player.hp) == hp and game.item_count("kongho_fu") == 0, "and is used up, keeping the furnace whole")
	# Power: too little is refused, more than asked comes out as 药渣, and the furnace holds so much.
	game.set_item_count("huichun_grass", 12)
	check(game.alchemy_block(_plan("liaoshang", ["huichun_grass", 1], [["huichun_grass", 1]], ["huichun_grass", 1])).contains("培元不足"), "too little 培元 is refused")
	check(game.alchemy_block(_plan("liaoshang", ["huichun_grass", 7], [["huichun_grass", 2]], ["huichun_grass", 1])).contains("至多放 9 份"), "a 一品 furnace holds nine portions to a pill")
	var rich := _plan("liaoshang", ["huichun_grass", 3], [["huichun_grass", 2]], ["huichun_grass", 1])
	check(int(game.alchemy_odds(rich).dregs) == 2, "power beyond the recipe's is 药渣")
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	game.brew(rich)
	check(game.item_count("yaozha") == 2 and game.journal_lines()[-1].contains("药渣"), "and comes out of the furnace as such")
	var stronger := _plan("liaoshang", ["xueling_shen", 1], [["huichun_grass", 2]], ["ninglu_grass", 1])
	game.set_item_count("xueling_shen", 1)
	game.set_item_count("ninglu_grass", 1)
	game.set_item_count("huichun_grass", 2)
	check(str(game.alchemy_odds(stronger).outcome) == "pill" and int(game.alchemy_odds(stronger).dregs) == 2, "any herb of the nature asked will do, a stronger one leaving 药渣")
	check(str(game.alchemy_odds(stronger).assess.wanted) == "cold", "血灵参 is hot, so now the 药引 must be cold")
	game.set_item_count("huichun_grass", 2)
	check(game.alchemy_block(game.alchemy_plan("liaoshang")).contains("药材不足"), "a brew needs every herb")
	game.player.location = "town"
	check(game.alchemy_block(game.alchemy_plan("liaoshang")).contains("无处开炉"), "and a furnace")

## Herbs set out without a recipe: what their natures meet is made and learned; else 废丹.
func _free() -> void:
	var game := _game()
	game.set_item_count("snake_gall", 4)
	game.set_item_count("chiyan_flower", 1)
	var plan := _plan("", ["snake_gall", 1], [["snake_gall", 3]], ["chiyan_flower", 1])
	var odds: Dictionary = game.alchemy_odds(plan)
	check(str(odds.outcome) == "pill" and str(odds.pill) == "jiedu_dan" and game.alchemy_block(plan).is_empty(), "蛇胆 as 净血 and 解毒, a hot 药引: the natures meet the 解毒丹 recipe")
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	game.brew(plan)
	check(game.item_count("jiedu_dan") == 1 and game.known_recipes() == ["jiedu"] and game.journal_lines()[-1].contains("悟出"), "it is made, and its recipe learned")
	game.set_item_count("huichun_grass", 3)
	var stray := _plan("", ["huichun_grass", 1], [["huichun_grass", 1]], ["huichun_grass", 1])
	check(str(game.alchemy_odds(stray).outcome) == "waste" and game.alchemy_block(stray).is_empty(), "natures that meet no recipe may still go in")
	game.brew(stray)
	check(game.item_count("feidan") == 1 and game.item_count("huichun_grass") == 0, "and make 废丹")
	# Two aux natures at war (强金 and 强火), set up on a world of its own.
	var war := _game()
	war.content.items.tiegu_teng.aux = "qiang_metal"
	war.set_item_count("chiyan_flower", 2)
	war.set_item_count("tiegu_teng", 2)
	war.set_item_count("snake_gall", 1)
	var clash := _plan("", ["chiyan_flower", 1], [["chiyan_flower", 1], ["tiegu_teng", 1]], ["snake_gall", 1])
	check(war.alchemy_odds(clash).assess.conflict == ["qiang_fire", "qiang_metal"] and str(war.alchemy_odds(clash).outcome) == "waste", "强火 and 强金 together make 废丹")

## Furnaces: their grade, the portions they hold, the wear on them and their bursting.
func _furnaces() -> void:
	var game := _game()
	Session.Events.apply(game, [{"recipe": "liaoshang"}, {"recipe": "foundation"}, {"recipe": "taisu_dan"}])
	game.set_item_count("huichun_grass", 4)
	var base: Dictionary = game.alchemy_odds(game.alchemy_plan("liaoshang"))
	game.set_item_count("furnace_bronze", 1)
	var bronze: Dictionary = game.alchemy_odds(game.alchemy_plan("liaoshang"))
	check(bronze.furnace.item == "furnace_bronze" and int(bronze.furnace.grade) == 1 and int(bronze.success) == int(base.success) + 8 and int(bronze.fine) == int(base.fine) + 5, "a bronze furnace carried is used and raises the odds")
	check(int(bronze.wear) == 2, "a 一品 pill in a 一品 furnace wears it by 2")
	var borrowed := game.alchemy_plan("liaoshang")
	borrowed.furnace = ""
	check(int(game.alchemy_odds(borrowed).wear) == 0 and int(game.alchemy_odds(borrowed).success) == int(base.success), "the sect's own furnace may still be chosen")
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	game.brew(game.alchemy_plan("liaoshang"))
	check(game.Alchemy.durability(game, "furnace_bronze") == 98, "and the wear stays on the furnace")
	game.set_item_count("furnace_purple", 1)
	var purple: Dictionary = game.alchemy_odds(game.alchemy_plan("liaoshang"))
	check(purple.furnace.item == "furnace_purple" and int(purple.wear) == 1 and game.Alchemy.capacity(game, game.alchemy_plan("liaoshang")) == 10, "a 二品 furnace is preferred: it holds ten portions and a lesser pill wears it by 1")
	game.Dao.ensure(game).nodes = ["alchemy_herb", "alchemy_fire"]
	check(int(game.alchemy_odds(game.alchemy_plan("liaoshang")).wear) == 0, "with 控火 a lesser pill does not wear it at all")
	game.Dao.ensure(game).nodes = []
	game.set_item_count("huichun_grass", 4)
	game.player.talents = ["danqi"]
	check(int(game.alchemy_odds(game.alchemy_plan("liaoshang")).success) == 95 and int(game.alchemy_odds(game.alchemy_plan("liaoshang")).fine) == int(purple.fine) + 15, "丹道奇才 brews far surer, up to the most a furnace allows")
	game.player.talents = []
	# A 二品 pill above a 一品 furnace wears it by 40; worn out, it bursts.
	game.set_item_count("furnace_purple", 0)
	for herb: Array in [["lingzhi", 1], ["xueling_shen", 2], ["huichun_grass", 3], ["bisi_lian", 1]]:
		game.set_item_count(herb[0], herb[1])
	var high: Dictionary = game.alchemy_plan("foundation")
	check(int(game.alchemy_odds(high).wear) == 40 and not bool(game.alchemy_odds(high).breaks), "a 二品 pill in a 一品 furnace wears it by 40")
	game.player.furnace_wear["furnace_bronze"] = 70
	check(bool(game.alchemy_odds(high).breaks), "with 30 left the furnace would burst")
	var hp := int(game.player.hp)
	game.brew(high)
	check(game.item_count("furnace_bronze") == 0 and game.item_count("foundation_pill") == 0 and game.item_count("lingzhi") == 0 and int(game.player.hp) < hp and game.journal_lines()[-1].contains("炸裂"), "and does: the furnace and the herbs are lost and the brewer burned")
	check(not game.player.furnace_wear.has("furnace_bronze"), "a new furnace of the kind starts whole")
	game.set_item_count("taisu_lian", 6)
	check(game.alchemy_block(game.alchemy_plan("taisu_dan")).contains("炼不了"), "a 四品 pill is beyond a 一品 furnace")

func _market() -> void:
	var game := _game()
	Session.Events.apply(game, [{"recipe": "liaoshang"}])
	game.set_item_count("huichun_grass", 4)
	game.player.location = "market"
	check(game.alchemy_block(game.alchemy_plan("liaoshang")).contains("沈墨"), "沈墨's furnace is lent only to someone he knows")
	Session.Events.apply(game, [{"meet": "shen_mo"}])
	var odds: Dictionary = game.alchemy_odds(game.alchemy_plan("liaoshang"))
	check(int(odds.success) == 80 and int(odds.fee) == 10, "at his shop the brew costs a fee and goes surer")
	var stones := int(game.player.stones)
	game.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	game.brew(game.alchemy_plan("liaoshang"))
	check(int(game.player.stones) == stones - 10 and game.item_count("liaoshang_pill") == 1, "the fee is paid")
	check(game.Sect.goods(game).any(func(good: Dictionary) -> bool: return good.item == "recipe_foundation" and str(good.block).contains("精英")), "the sect gives the 筑基丹 recipe only to its elite")
	Session.Events.apply(game, [{"recipe": "ningqi"}])
	check(game.Sect.goods(game).any(func(good: Dictionary) -> bool: return good.item == "recipe_ningqi" and str(good.block).contains("已通晓")), "nor a recipe already known")
	# A 属性丹 at 长青谷's 丹坊, a 二品 furnace lent.
	var valley := _game()
	valley.player.location = "changqing_valley"
	Session.Events.apply(valley, [{"recipe": "xisui_dan"}])
	valley.set_item_count("yusui_lan", 5)
	valley.set_item_count("duanjin_cao", 1)
	var plan: Dictionary = valley.alchemy_plan("xisui_dan")
	check(plan.guide.herb == "duanjin_cao" and valley.alchemy_block(plan).is_empty() and int(valley.alchemy_odds(plan).days) == 4, "玉髓兰 for 聚元 and 洗髓, a hot 二品 药引: a 洗髓丹 in four days")
	valley.player.stones = 100
	valley.fortune = {"alchemy": 0.0, "alchemy_fine": 0.0}
	valley.brew(plan)
	check(valley.item_count("xisui_dan") == 1, "a 属性丹 has no fine kind and comes out plain")

func _determinism() -> void:
	var game := _game()
	Session.Events.apply(game, [{"recipe": "ningqi"}])
	game.set_item_count("ninglu_grass", 20)
	game.set_item_count("qingxin_cao", 10)
	game.set_item_count("chiyan_flower", 5)
	var saved: Dictionary = game.snapshot()
	var outcomes: Array = []
	for attempt: int in 2:
		var copy := Session.new()
		copy.encounters_enabled = false
		check(copy.restore(JSON.parse_string(JSON.stringify(saved))), "the journey loads")
		for brew: int in 4:
			copy.brew(copy.alchemy_plan("ningqi"))
		outcomes.append([copy.item_count("ningqi_pill"), copy.item_count("ningqi_pill_fine"), copy.item_count("ninglu_grass")])
	check(outcomes[0] == outcomes[1] and int(outcomes[0][2]) < 20, "loading a save does not change what the furnace gives")

func _toxin() -> void:
	var game := _game()
	game.set_item_count("ningqi_pill", 3)
	game.use_item("ningqi_pill")
	check(game.toxin() == 60 and game.use_block("ningqi_pill").contains("丹毒未消"), "a 凝气丹 leaves 丹毒 that refuses the next")
	check(game.breakthrough_odds(game.breakthrough_plan()).parts.any(func(part: Array) -> bool: return part[0] == "丹毒未清" and int(part[1]) == -6), "丹毒 costs a breakthrough a little")
	game.advance_days(10)
	check(game.toxin() == 40 and game.use_block("ningqi_pill").is_empty(), "it fades by the day")
	game.use_item("ningqi_pill")
	check(game.toxin() == 100, "and adds up to the limit")
	game.set_item_count("ningqi_pill_fine", 1)
	game.advance_days(28)
	check(game.use_block("ningqi_pill").contains("丹毒未消") and game.use_block("ningqi_pill_fine").is_empty(), "a fine pill leaves less of it")
	var hardy := _game()
	hardy.player.talents = ["naiyao"]
	hardy.set_item_count("ningqi_pill", 1)
	hardy.use_item("ningqi_pill")
	check(hardy.toxin() == 42, "耐药 takes in less of it")

func _fine_pills() -> void:
	var game := _game()
	game.set_item_count("foundation_pill", 1)
	game.set_item_count("foundation_pill_fine", 1)
	check(game.pill_count("foundation_pill") == 2 and Session.Events.met(game, {"item_at_least": ["foundation_pill", 2]}), "a fine pill counts as its pill")
	var parts: Array = game.breakthrough_odds({"pills": 2, "treasure": "", "guard": ""}).parts
	check(parts.any(func(part: Array) -> bool: return str(part[0]).contains("上品 1") and int(part[1]) == 25 + 15 + 8), "上品筑基丹 go in first and add more")
	check(game.breakthrough_block({"pills": 2, "treasure": "", "guard": ""}).contains("突破需修至"), "both count toward the pills a breakthrough asks")
	game.Inventory.remove_family(game, "foundation_pill", 1, true)
	check(game.item_count("foundation_pill_fine") == 0 and game.item_count("foundation_pill") == 1, "a breakthrough spends the fine ones first")
	game.set_item_count("liaoshang_pill_fine", 2)
	game.Inventory.remove_family(game, "liaoshang_pill", 1)
	check(game.item_count("liaoshang_pill_fine") == 1, "a delivery takes fine pills when no plain ones are left")
	game.player.hp = 10
	game.use_item("liaoshang_pill_fine")
	check(int(game.player.hp) == 80, "a fine healing pill heals more")

func _field() -> void:
	var game := _game()
	check(not game.available_here("field") and not game.Alchemy.field_open(game), "an outer disciple has no field")
	game.player.rank = game.Sect.rank_index(game, "inner")
	check(game.available_here("field") and game.field_plots().size() == 2, "an inner disciple's 洞府 has the plainest field")
	check(game.plant(0, "huichun_grass").contains("没有"), "planting takes a herb")
	game.set_item_count("huichun_grass", 1)
	game.plant(0, "huichun_grass")
	check(game.field_plots()[0].herb == "huichun_grass" and game.item_count("huichun_grass") == 0, "a herb is planted")
	check(game.plant(0, "huichun_grass").contains("种着"), "one herb to a plot")
	game.set_item_count("lingzhi", 1)
	check(game.plant(1, "lingzhi").contains("种不活"), "a 百年灵芝 cannot be grown")
	# Alone in the plainest field (200 灵气 for one plot) it grows at twice the standard: 30 days become 15.
	check(game.Alchemy.ripe_day(game, game.field_plots()[0]) == int(game.world.day) + 15, "a herb alone takes the field's whole 灵气 (%d)" % game.Alchemy.ripe_day(game, game.field_plots()[0]))
	game.advance_days(14)
	check(game.harvest(0).contains("尚未长成"), "nothing comes before it ripens")
	game.advance_days(1)
	game.harvest(0)
	check(game.item_count("huichun_grass") == 3 and game.field_plots()[0].is_empty(), "a ripe plot gives its herbs")
	check(game.Alchemy.upgrade_block(game).contains("须修至"), "a better field asks a higher stage")
	game.player.realm = 1
	game.player.stage = 1
	game.player.stones = 300
	game.player.contribution = 100
	game.upgrade_field()
	check(game.field_plots().size() == 3 and int(game.player.stones) == 0 and int(game.player.contribution) == 0, "the field is improved for stones and contribution")
	game.set_item_count("chiyan_flower", 3)
	game.plant(2, "chiyan_flower")
	# 中品: 360 灵气, but one plot takes at most three times the standard: 60 days become 20.
	check(game.Alchemy.ripe_day(game, game.field_plots()[2]) == int(game.world.day) + 20 and game.Alchemy.harvest_count(game, game.field_plots()[2]) == 4, "a better field grows faster and yields more")
	game.player.location = "town"
	check(game.harvest(2).contains("洞府"), "the field is tended at the 洞府")
	game.player.location = "sect"
	# Sharing (batch 5): the more planted, the slower each; what grew before counts as grown.
	game.advance_days(10)
	game.plant(0, "chiyan_flower")
	game.plant(1, "chiyan_flower")
	var first: Dictionary = game.field_plots()[2]
	check(is_equal_approx(float(first.grown), 0.5) and game.Alchemy.ripe_day(game, first) == int(game.world.day) + 25, "planting more slows the others from today, not before (%s, ripe in %d)" % [str(first), game.Alchemy.ripe_day(game, first) - int(game.world.day)])
	check(game.Alchemy.ripe_day(game, game.field_plots()[0]) == int(game.world.day) + 50, "three sharing 360 灵气 take 50 days for 60")
	# A retreat where the field is tends it: what ripens is gathered and planted again.
	game.player.mind = 100000
	game.player.longevity = {"test": 300}
	var before := game.item_count("chiyan_flower")
	var told: String = game.cultivate(160)
	var tended := game.item_count("chiyan_flower") - before
	# Plot 2 ripens on day 25 then every 50 days (75, 125); plots 0 and 1 on 50, 100, 150: nine harvests of
	# four, a seed back into the ground each time.
	check(tended == 9 * 3 and told.contains("灵田") and not game.field_plots()[0].is_empty(), "a retreat at the field gathers and replants what ripens (%d): %s" % [tended, told])
	game.player.location = "town"
	before = game.item_count("chiyan_flower")
	game.wait(200)
	check(game.item_count("chiyan_flower") == before, "away from the field nothing is gathered")

func _saves() -> void:
	var game := _game()
	Session.Events.apply(game, [{"recipe": "liaoshang"}])
	game.player.rank = game.Sect.rank_index(game, "inner")
	game.set_item_count("huichun_grass", 2)
	game.plant(1, "huichun_grass")
	game.set_item_count("ningqi_pill", 1)
	game.use_item("ningqi_pill")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and copy.snapshot() == game.snapshot(), "recipes, practice, 丹毒 and the field save and load")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.version = 14
	for key: String in ["recipes", "practice", "toxin", "toxin_day", "field"]:
		old.player.erase(key)
	old.player.cooldowns["use:ningqi_pill"] = int(old.world.day) + 10
	var migrated := Session.new()
	check(migrated.restore(old) and migrated.toxin() == 60 and not migrated.player.cooldowns.has("use:ningqi_pill"), "a pill's waiting days become as much 丹毒")
	check(migrated.known_recipes().is_empty() and migrated.player.field.plots.is_empty() and migrated.use_block("ningqi_pill").contains("行囊里没有"), "older journeys know no recipe and have an empty field")
	# Genuine version 14 save made by the code before alchemy: a 凝气丹 taken on day 9, the next due on day 39.
	var v14 := Session.new()
	v14.encounters_enabled = false
	check(v14.restore(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v14_pill_cooldown.json"))) and v14.snapshot().version == Session.SAVE_VERSION, "a version 14 save migrates")
	check(v14.toxin() == 100 and v14.use_block("ningqi_pill").contains("丹毒未消") and v14.player.cooldowns.is_empty(), "its pill's thirty days become a full 丹毒")
	v14.advance_days(29)
	check(not v14.use_block("ningqi_pill").is_empty(), "the next pill still waits until the day it was due")
	v14.advance_days(1)
	check(v14.use_block("ningqi_pill").is_empty(), "and is taken on that day")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.field.plots = [{}, {}, {}]
	check(not Session.new().restore(bad), "more plots than the field has are rejected")
	var grown: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	grown.player.field.plots[1].grown = 1.5
	check(not Session.new().restore(grown), "a plot grown past whole is rejected")
	var plain: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	plain.player.field.plots[1].erase("grown")
	plain.player.field.plots[1].erase("since")
	var replanted := Session.new()
	check(replanted.restore(plain) and replanted.Alchemy.ripe_day(replanted, replanted.field_plots()[1]) == int(plain.player.field.plots[1].day) + 15, "a plot from before shared 灵气 grows from its planting day at the field's 灵气 now")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.toxin = 500
	check(not Session.new().restore(bad), "toxin beyond the limit is rejected")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.recipes.append("phoenix")
	var dropped := Session.new()
	check(dropped.restore(bad) and dropped.known_recipes() == ["liaoshang"], "recipes no longer in the content are dropped")
	game.Alchemy.reveal(game, "tiegu_teng", "aux")
	game.player.furnace_wear["furnace_bronze"] = 12
	var kept := Session.new()
	check(kept.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and kept.Alchemy.herb_known(kept, "tiegu_teng", "aux") and int(kept.player.furnace_wear.furnace_bronze) == 12, "what is known of the herbs and the furnaces' wear save and load")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.furnace_wear["furnace_bronze"] = 100
	check(not Session.new().restore(bad), "a furnace worn past bursting is rejected")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.herb_lore["tiegu_teng"] = ["smell"]
	check(not Session.new().restore(bad), "a role nobody knows is rejected")

func _broken(change: Callable) -> String:
	var content := Content.new()
	content.load_data()
	change.call(content)
	return content._validate()

func _static_checks() -> void:
	var cards = load("res://scripts/ui/talent_cards.gd")
	check(Session.Talents.MODIFIERS.all(func(key: String) -> bool: return cards.WORDS.has(key)) and cards.effects_text({"alchemy": 30}) == "炼丹成功率 +30%", "every talent modifier has words on the talent cards")
	check(_broken(func(c) -> void: c.alchemy_data.recipes.liaoshang.main = {"moonstone": 2}).contains("主药"), "unknown main herbs reported")
	check(_broken(func(c) -> void: c.items.huichun_grass.erase("nature")).contains("药性"), "every herb has a nature")
	check(_broken(func(c) -> void: c.alchemy_data.recipes.huiqi.fine = "liaoshang_pill_fine").contains("丹药"), "a recipe's fine pill belongs to its pill")
	check(_broken(func(c) -> void: c.locations.sect.spots[2].requires_rank = "patriarch").contains("宗门身份"), "a spot kept for an unknown rank reported")
	check(_broken(func(c) -> void: c.alchemy_data.places.erase("market")).contains("丹炉"), "a place with a furnace needs its numbers")
	check(_broken(func(c) -> void: c.items.huiqi_pill.use = [{"recipe": "phoenix"}]).contains("效果无效"), "unknown recipes in effects reported")
	check(_broken(func(c) -> void: c.alchemy_data.field.grades[1].erase("cost")).contains("灵田"), "a better field says what it costs")
	check(_broken(func(c) -> void: c.alchemy_data.recipes.liaoshang.aux = {"peiyuan": 9}).contains("推荐配方不足"), "a recipe's standard herbs must meet it")
	check(_broken(func(c) -> void: c.items.tiegu_teng.aux = "fly").contains("药性"), "a herb's aux nature must be known")
	check(_broken(func(c) -> void: c.items.furnace_bronze.furnace.erase("grade")).contains("丹炉"), "a furnace has a grade")

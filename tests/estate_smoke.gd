extends SceneTree
## 自家洞府 (estate.gd): bought in a city from 筑基, or granted behind one's own sect's gate from 金丹
## and 内门; one a life. Its 灵眼 sets the retreat's yield (a 道侣 adds to it), its 阵旗 the breakthrough
## and the field; rooms open a free furnace, a forge without the smith's fee, a field and a store. Its
## spots open by flags derived from it, and all of it survives a save.
const Session = preload("res://scripts/core/session.gd")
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
	_buying()
	_improving()
	_rooms()
	_store()
	_grant()
	_saved()
	print("ESTATE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## A 筑基 cultivator at 南明城 with silver.
func _settled(stones: int = 100000) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("洞府", 9, ["metal", "wood", "fire"])
	game.player.realm = 1
	game.player.stage = 0
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp
	game.player.stones = stones
	game.world.flags["tiannan_known"] = true
	game.player.location = "nanming"
	return game

func _spot(game: Session, spot_id: String) -> Dictionary:
	for spot: Dictionary in game.content.locations[str(game.player.location)].spots:
		if str(spot.id) == spot_id:
			return spot
	return {}

func _data() -> void:
	var game := _settled()
	check(game.content.error_message.is_empty(), "the estate rules pass their checks: " + game.content.error_message)
	check(not _spot(game, "estate").is_empty() and not game.spot_open(_spot(game, "estate")), "every site has its estate's spot, closed until owned")
	check("estate" in _spot(game, "broker").actions, "南明's 牙行 sells it")
	var broken := Session.new()
	broken.content.estate_data.eye[1].rate = 0.5
	check(not broken.Estate.valid_data(broken.content), "a 灵眼 that weakens the retreat is refused")

func _buying() -> void:
	var poor := _settled(100)
	check(poor.Estate.acquire_block(poor).contains("灵石不足"), "an estate costs silver")
	var young := _settled()
	young.player.realm = 0
	check(young.Estate.acquire_block(young).contains("筑基"), "and asks 筑基")
	var game := _settled()
	var rate_before: float = game.Cultivation.place_rate(game)
	var price := int(game.content.estate_data.sites.nanming.price)
	var said: String = game.Estate.acquire(game)
	check(game.Estate.owned(game) and game.Estate.site(game) == "nanming" and int(game.player.stones) == 100000 - price, "it is bought: " + said)
	check(game.spot_open(_spot(game, "estate")) and game.has_flag("estate_nanming") and not game.has_flag("estate_nanming_alchemy"), "its dwelling opens, its rooms not yet")
	check(is_equal_approx(game.Cultivation.place_rate(game), 1.2) and game.Cultivation.place_rate(game) > rate_before, "a retreat here goes as its 灵眼 allows")
	check(int(game.Breakthrough.settled_ground(game).breakthrough_bonus) == 4, "and a breakthrough here gains its 阵旗's help")
	game.player.location = "canglan"
	check(game.Estate.acquire_block(game).contains("一生守好一处"), "one estate a life")
	game.player.location = "nanming"
	# A 道侣 alive cultivates with you here.
	var paired := _settled()
	paired.Estate.acquire(paired)
	var mates: Array = paired.present_npcs().filter(func(person_id: String) -> bool: return paired.is_generated(person_id))
	check(not mates.is_empty(), "someone at 南明 to cultivate with")
	if not mates.is_empty():
		paired.world["companion"] = str(mates[0])
		check(paired.Bonds.companion_speed(paired) > 0 and is_equal_approx(paired.Estate.rate(paired), 1.2 + 0.05), "a 道侣 alive adds a little to the retreat at home (more with 双修秘术, batch 7)")

func _improving() -> void:
	var game := _settled()
	game.Estate.acquire(game)
	var cost: int = game.Estate.upgrade_cost(game, "eye")
	var stones := int(game.player.stones)
	game.Estate.upgrade(game, "eye")
	check(int(game.Estate.state(game).eye) == 2 and int(game.player.stones) == stones - cost and is_equal_approx(game.Cultivation.place_rate(game), 1.28), "a better 灵眼 for silver, a richer retreat")
	var full_price := int(game.content.estate_data.flags[1].cost)
	check(game.Estate.upgrade_cost(game, "flags") == full_price, "阵旗 at full price without the 阵道")
	game.Dao.ensure(game).xp["array"] = 100000
	check(game.Estate.upgrade_cost(game, "flags") == full_price / 2, "and at half with it")
	game.Estate.upgrade(game, "flags")
	check(int(game.Breakthrough.settled_ground(game).breakthrough_bonus) == 6, "a better 阵旗 steadies a breakthrough more")
	for count: int in 6:
		game.Estate.upgrade(game, "eye")
	check(int(game.Estate.state(game).eye) == 5 and game.Estate.upgrade_block(game, "eye").contains("最好"), "five grades at most")
	game.player.location = "canglan"
	check(game.Estate.upgrade_block(game, "flags").contains("须回"), "and only at home")

func _rooms() -> void:
	var game := _settled()
	game.Estate.acquire(game)
	game.Estate.open_room(game, "alchemy")
	check(game.available_here("alchemy") and int(game.Alchemy.place(game).fee) == 0 and int(game.Alchemy.place(game).grade) == 2, "a 丹房 lends a 二品 furnace free")
	check(game.Estate.room_block(game, "alchemy").contains("已经开好"), "a room is opened once")
	game.Estate.open_room(game, "forge")
	check(game.available_here("forge") and game.Forge.fee(game, "ore_qinggang") == 0, "a 器室 forges without the smith's fee")
	check(not game.Alchemy.field_open(game), "no field before the 灵田")
	game.Estate.open_room(game, "field")
	check(game.Alchemy.field_open(game) and game.available_here("field") and game.Alchemy.plots(game).size() == int(game.content.alchemy_data.field.grades[1].plots), "a 灵田 is the field of a life, at its grade")
	game.set_item_count("huichun_grass", 3)
	for index: int in 3:
		game.plant(index, "huichun_grass")
	var plain: int = game.Alchemy.ripe_day(game, game.Alchemy.plots(game)[0])
	var qi: int = game.Alchemy.field_qi(game)
	game.player.estate.flags = 5
	check(game.Alchemy.field_qi(game) > qi and game.Alchemy.ripe_day(game, game.Alchemy.plots(game)[0]) < plain, "higher 阵旗 add 灵气 to a full field and ripen it sooner")
	var flagged: int = game.Alchemy.field_qi(game)
	game.player.estate.eye = 5
	check(game.Alchemy.field_qi(game) > flagged, "and so does a better 灵眼")

func _store() -> void:
	var game := _settled()
	game.Estate.acquire(game)
	game.set_item_count("ore_xuantie", 5)
	check(game.Estate.deposit(game, "ore_xuantie", 2).contains("仓库"), "no store before the 仓库")
	game.Estate.open_room(game, "store")
	game.Estate.deposit(game, "ore_xuantie", 2)
	check(game.item_count("ore_xuantie") == 3 and int(game.Estate.state(game).store.ore_xuantie) == 2, "things are put away")
	game.set_item_count("azhi_token", 1)
	check(game.Estate.deposit(game, "azhi_token").contains("随身"), "a keepsake stays carried")
	game.set_item_count("huichun_grass", 400)
	check(game.Estate.deposit(game, "huichun_grass", 400).contains("放得下"), "the store holds so much")
	game.Estate.withdraw(game, "ore_xuantie", 2)
	check(game.item_count("ore_xuantie") == 5 and not game.Estate.state(game).store.has("ore_xuantie"), "and taken out again")
	game.Estate.deposit(game, "ore_xuantie", 1)
	game.player.location = "canglan"
	check(game.Estate.withdraw(game, "ore_xuantie").contains("须回"), "only at home")

func _grant() -> void:
	var game := _settled()
	game.player.location = "sect"
	game.player.realm = 2
	check(game.Estate.offer(game).get("kind", "") == "grant" and not game.Estate.acquire_block(game).is_empty(), "the sect offers its own a 后山洞府, from its 内门")
	game.player.rank = game.Sect.rank_index(game, "inner")
	var stones := int(game.player.stones)
	check(game.Estate.acquire_block(game).is_empty(), "an inner disciple at 金丹 may have it")
	game.Estate.acquire(game)
	check(game.Estate.owned(game) and game.Estate.site(game) == "sect" and int(game.player.stones) == stones and bool(game.Estate.state(game).granted), "for nothing")
	check(game.spot_open(_spot(game, "estate")), "and its spot opens behind the gate")
	var outsider := _settled()
	outsider.player.location = "chixiao_gate"
	outsider.player.realm = 2
	check(outsider.Estate.offer(outsider).is_empty(), "another sect gives nothing to outsiders")

func _saved() -> void:
	var game := _settled()
	game.Estate.acquire(game)
	game.Estate.open_room(game, "store")
	game.Estate.open_room(game, "alchemy")
	game.set_item_count("ore_xuantie", 2)
	game.Estate.deposit(game, "ore_xuantie", 2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	saved.world.flags.erase("estate_nanming_alchemy")
	saved.world.flags["estate_canglan"] = true
	var copy := Session.new()
	check(copy.restore(saved), "a journey with an estate survives a save")
	check(copy.Estate.site(copy) == "nanming" and int(copy.Estate.state(copy).store.ore_xuantie) == 2 and copy.has_flag("estate_nanming_alchemy") and not copy.has_flag("estate_canglan"), "with its rooms and store, its flags set from it")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.estate.eye = 9
	check(not Session.new().restore(bad), "a 灵眼 past the best is refused")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.estate.site = "town"
	check(not Session.new().restore(bad), "an estate where none can stand is refused")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.player.estate.rooms.erase("store")
	check(not Session.new().restore(bad), "things stored without a store are refused")
	var old: Dictionary = JSON.parse_string(JSON.stringify(_settled().snapshot()))
	old.player.erase("estate")
	var older := Session.new()
	check(older.restore(old) and not older.Estate.owned(older), "a save from before estates restores with none")

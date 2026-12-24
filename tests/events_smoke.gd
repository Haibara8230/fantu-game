extends SceneTree
## M1 acceptance: scheduler, event states, interruption, lifespan, equivalence, long simulation and content checks.
const Session = preload("res://scripts/core/session.gd")
const Content = preload("res://scripts/core/content.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
# A guard against runaway costs, not a target: the storylines and tales checked after every action
# took the month-by-month run from about 3.3 s to 4.1 s.
const PERFORMANCE_BUDGET_MSEC := 5000
# Batch 3 (lives.gd): sixty people of the region near the player for five centuries, both ways.
const NEAR_LIVES := 60
const NEAR_LIVES_BUDGET_MSEC := 7000
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	# A script error aborts this function before quit(); the watchdog turns that hang into a failure.
	create_timer(240.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_arrival_and_rumor()
	_invitation_path_with_interrupt()
	_introduction_path_and_cooldown()
	_auction_bidding()
	_missed_event()
	_periodic_and_cross_year()
	_lifespan()
	_pending_event_rules()
	_equivalence()
	_long_simulation()
	_near_lives()
	_static_checks()
	_v2_migration()
	print("EVENTS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	# These scenarios run the scheduler through long retreats; the retreat limits have their own tests.
	game.retreat_limits = false
	game.new_game("事件", seed_value)
	return game

## Test setup only: moves the world to a date without player actions in between.
func _jump(game: Session, year: int, month: int, day: int) -> void:
	game.advance_days(Calendar.to_day(year, month, day) - int(game.world.day))

func _foundation(game: Session) -> void:
	game.player.realm = 1
	game.player.mind = game.mind_needed()
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp

## Test setup only: 炼气圆满 has no sub-stage bottleneck ahead, with the mind it asks for, and the
## realm's xp cap is lifted, so retreats run their whole span.
func _without_bottleneck(game: Session) -> void:
	game.player.stage = 3
	game.player.xp = 6000
	game.player.mind = 24
	game.content.realms[0].breakthrough = {"xp": 1000000, "pills": 1}
	game.refresh_realm_stats()
	# 炼气圆满 here only keeps bottlenecks away; the hall's 筑基 plan, which starts on coming out of
	# seclusion, is not what these spans compare.
	Session.Storylines.mark_done(game, "zhuji_sect")

func _state(game: Session, event_id: String) -> String:
	return str(game.world.events.get(event_id, {}).get("state", ""))

func _arrival_and_rumor() -> void:
	var game := _game(1)
	game.travel("market")
	check(game.world.people.get("shen_mo", {}).get("met", false), "arriving at the market introduces the shopkeeper")
	var talk := func() -> bool: return game.Rumors.candidates(game).any(func(rumor: Dictionary) -> bool: return rumor.id == "rumor_auction")
	check(not talk.call(), "the autumn auction is not talked of out of season")
	_jump(game, 1, 8, 15)
	check(talk.call(), "two months before it opens, the teahouses talk of the autumn auction")
	check(game.upcoming().any(func(entry: Dictionary) -> bool: return entry.event == "yunxi_autumn"), "the autumn auction is listed as upcoming")

func _invitation_path_with_interrupt() -> void:
	var game := _game(2)
	_jump(game, 1, 7, 1)
	# Only an appointment the player marked ends a retreat (docs/WORLD_EXPANSION.md 7.6, item 42).
	game.set_wake("five_sects_entry", true)
	check(not game.wakes_for("five_sects_entry"), "an occasion not yet on the list (五宗论道 is a century away) cannot be marked")
	game.set_wake("yunxi_autumn", true)
	check(game.wakes_for("yunxi_autumn") and int(game.player.wake[0].day) == Calendar.to_day(1, 10, 1), "an appointment ahead is marked for its opening day")
	var kept := Session.new()
	check(kept.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and kept.wakes_for("yunxi_autumn"), "the mark survives a save")
	_without_bottleneck(game)
	var before := int(game.world.day)
	var xp_before := int(game.player.xp)
	var message := game.cultivate(360)
	check(int(game.world.day) == Calendar.to_day(1, 10, 1), "retreat stops on the day the auction opens")
	check(message.contains("提前出关"), "interruption explains why")
	check(not game.wakes_for("yunxi_autumn"), "and the mark is spent")
	check(int(game.player.xp) - xp_before == (int(game.world.day) - before) * game.cultivation_rate() / 30, "cultivation credited only for elapsed days")
	game.player.stones = 200
	game.travel("market")
	check(game.pending_event.get("id", "") == "yunxi_autumn", "arrival inside the window opens the auction, without invitation or introduction")
	var insight := int(game.player.insight)
	game.choose_event("enter")
	check(game.pending_event.is_empty() and game.auction.lots.size() == 4 and game.auction.bidders.size() == 4, "seated among named bidders, four lots to come")
	check(game.travel("sect") == "拍卖尚未结束。", "nothing else is done while it runs")
	check(game.Events.check_location(game).is_empty() and game.pending_event.is_empty(), "and nobody walks in with business of their own")
	var rounds := 0
	while not game.auction.is_empty() and rounds < 200:
		rounds += 1
		if game.Auctions.bid_block(game).is_empty() and game.Auctions.next_bid(game) <= 60:
			game.auction_bid()
		else:
			game.auction_pass()
	check(game.auction.is_empty() and game.journal_lines().any(func(line: String) -> bool: return line.contains("秋拍落幕")), "the lots are bid for one by one until it closes")
	check(int(game.player.stones) <= 200 and int(game.player.stones) >= 0, "only what was won is paid")
	check(int(game.player.insight) == insight + 15, "an encounter lived through is insight")
	game.wait(1)
	check(game.pending_event.is_empty(), "one visit a year")

## Bidding: the same world holds the same lots, bidders and ceilings; a raise nobody answers wins; a
## lot let go is settled among the bidders and told; leaving settles the rest; a save keeps it.
func _auction_bidding() -> void:
	var game := _game(8)
	_jump(game, 5, 3, 1)
	game.player.location = "market"
	game.player.stones = 1000
	game.Auctions.open(game, "yunxi_special")
	var twin := _game(8)
	_jump(twin, 5, 3, 1)
	twin.player.location = "market"
	twin.Auctions.open(twin, "yunxi_special")
	check(game.auction.bidders == twin.auction.bidders and game.auction.lots.map(func(lot: Dictionary) -> int: return int(lot.value)) == twin.auction.lots.map(func(lot: Dictionary) -> int: return int(lot.value)), "the same world holds the same lots and bidders")
	var lot: Dictionary = game.Auctions.lot(game)
	check(game.Auctions.ceiling(game, game.auction.bidders[0], lot) == twin.Auctions.ceiling(twin, twin.auction.bidders[0], twin.Auctions.lot(twin)), "and the same ceilings")
	# Outbid everyone: the lot is the player's at the last raise.
	var top := 0
	for person_id: String in game.auction.bidders:
		top = maxi(top, game.Auctions.ceiling(game, person_id, lot))
	var stones := int(game.player.stones)
	var item := str(lot.item)
	var before := game.item_count(item)
	var guard := 0
	while int(game.auction.index) == 0 and guard < 100:
		guard += 1
		game.auction_bid()
	check(game.item_count(item) == before + int(lot.count) and stones - int(game.player.stones) <= top + 2 * int(lot.step) and stones > int(game.player.stones), "a raise nobody answers wins the lot, a step or so past the keenest ceiling")
	# Let the next go: a bidder takes it and the chronicle says who and for how much.
	var next: Dictionary = game.Auctions.lot(game)
	var keen := ""
	for person_id: String in game.auction.bidders:
		if game.Auctions.ceiling(game, person_id, next) >= int(next.start) and (keen.is_empty() or game.Auctions.ceiling(game, person_id, next) > game.Auctions.ceiling(game, keen, next)):
			keen = person_id
	game.auction_pass()
	if keen.is_empty():
		check(game.journal_lines().back().contains("流拍"), "a lot nobody wants goes unsold")
	else:
		check(game.journal_lines().back().contains(game.person(keen).name) and game.journal_lines().back().contains("拍走"), "a lot let go is taken by the keenest bidder, and told")
	# Saved mid-auction, it carries on; broken, it is refused.
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and copy.auction == game.auction, "an auction survives a save")
	var broken: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	broken.auction.leader = "nobody_at_all"
	check(not Session.new().restore(broken), "a broken auction is refused")
	var older: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	older.erase("auction")
	var old := Session.new()
	check(old.restore(older) and old.auction.is_empty(), "saves from before auctions have none")
	game.auction_leave()
	check(game.auction.is_empty() and game.journal_lines().back().contains("落幕"), "leaving settles the rest without the player")
	# Whoever took a lot has less for the next.
	var sale := _game(8)
	_jump(sale, 5, 3, 1)
	sale.player.location = "market"
	sale.Auctions.open(sale, "yunxi_special")
	sale.auction_pass()
	var buyer := str(sale.auction.lots[0].get("to", ""))
	check(buyer in sale.auction.bidders and sale.Auctions.won(sale, buyer).size() == 1, "the sale remembers who took what")
	var pinched: int = sale.Auctions.ceiling(sale, buyer, sale.Auctions.lot(sale))
	sale.auction.lots[0].erase("to")
	check(pinched < sale.Auctions.ceiling(sale, buyer, sale.Auctions.lot(sale)), "and the buyer has less left for the next")
	# Faces tell where each stands, and a leap of three frightens off one who wavers, once a lot.
	var frightened := 0
	var refused := 0
	for seed_value: int in range(20, 60):
		var hall := _game(seed_value)
		_jump(hall, 5, 3, 1)
		hall.player.location = "market"
		hall.player.stones = 100000
		hall.Auctions.open(hall, "yunxi_special")
		var on_block: Dictionary = hall.Auctions.lot(hall)
		while int(hall.auction.index) == 0:
			var looks: Array = hall.auction.bidders.map(func(person_id: String) -> String: return hall.Auctions.look(hall, person_id))
			var highest: int = hall.auction.bidders.map(func(person_id: String) -> int: return hall.Auctions.ceiling(hall, person_id, on_block)).max()
			if not "closed" in looks and not "keen" in looks and "waver" in looks:
				var asked: int = hall.Auctions.next_bid(hall, 3)
				var purse := int(hall.player.stones)
				var said: String = hall.auction_bid(3)
				check(int(hall.auction.index) == 1 and purse - int(hall.player.stones) == asked, "nobody keen left: three steps at once win it (%d)" % seed_value)
				if highest >= asked + int(on_block.step):
					frightened += 1
					check(said.contains("没有人再举牌"), "and the hush is told")
			elif seed_value % 2 == 0 and "keen" in looks:
				hall.auction_bid(3)
				check(int(hall.auction.index) == 0 and on_block.pressed and not hall.Auctions.bid_block(hall, 3).is_empty() and hall.Auctions.bid_block(hall).is_empty(), "one still keen answers, and there is no second leap on this lot")
				refused += 1
				var kept := Session.new()
				check(kept.restore(JSON.parse_string(JSON.stringify(hall.snapshot()))) and kept.auction == hall.auction, "that it was used is saved")
				break
			else:
				hall.auction_bid()
	check(frightened > 0 and refused > 0, "both come up (%d, %d)" % [frightened, refused])
	# The night market is an auction too.
	var night := _game(9)
	night.player.location = "market"
	night.Auctions.open(night, "night_market")
	check(night.auction.lots.size() == 3 and night.auction.bidders.size() == 3, "the night market's stall sells three lots")

func _introduction_path_and_cooldown() -> void:
	var game := _game(3)
	game.travel("market")
	game.set_item_count("huichun_grass", 5)
	check(game.pending_event.is_empty(), "the shopkeeper never forces a request on the player")
	game.interact("shen_mo", "request")
	check(game.favor("shen_mo") == 10 and int(game.herb_count()) == 0, "favor done by choice")

func _missed_event() -> void:
	var game := _game(4)
	_jump(game, 1, 9, 1)
	_without_bottleneck(game)
	var start := int(game.world.day)
	var message := game.cultivate(360)
	check(int(game.world.day) == start + 360 and not message.contains("提前出关"), "an appointment not marked does not end a retreat")
	game.travel("market")
	check(game.pending_event.get("id", "") != "yunxi_autumn", "a missed autumn auction cannot be entered after it closed")

func _periodic_and_cross_year() -> void:
	var game := _game(6)
	game.travel("market")
	_jump(game, 3, 9, 5)
	game.wait(1)
	check(game.pending_event.get("id", "") == "night_market", "night market opens in year three")
	game.choose_event("stroll")
	game.wait(1)
	check(game.pending_event.is_empty(), "one visit per occurrence")
	_jump(game, 6, 8, 25)
	game.wait(10)
	check(int(game.world.day) == Calendar.to_day(6, 9, 5) and game.pending_event.get("id", "") == "night_market", "next occurrence three years later")
	game.choose_event("stroll")
	check(int(game.world.events.night_market.count) == 2, "occurrences counted")
	var crossing := _game(7)
	_without_bottleneck(crossing)
	_jump(crossing, 10, 11, 1)
	var notices := int(crossing.world.events.get("qianlong_notice", {}).get("count", 0))
	crossing.cultivate(360)
	check(int(crossing.world.day) == Calendar.to_day(11, 11, 1), "retreat crosses the year boundary")
	check(int(crossing.world.events.qianlong_notice.count) == notices + 1 and crossing.journal_lines().any(func(line: String) -> bool: return line.begins_with("【11年2月初一】云溪斗法台贴出告示")), "dated world event fires on its own day inside the span")

func _lifespan() -> void:
	var game := _game(8)
	_without_bottleneck(game)
	var day := int(game.world.day)
	game.player.birth_day = day + 6 * 360 - 120 * 360
	check(game.lifespan_end_day() == day + 6 * 360, "lifespan end computed from realm")
	var message := game.cultivate(3600)
	check(int(game.world.day) == day + 360 and message.contains("寿元将尽"), "lifespan warning interrupts a retreat")
	game.cultivate(3600)
	check(not game.ended.is_empty() and int(game.world.day) == day + 6 * 360, "life ends on the exact day")
	check(game.at_brink() and game.journal_lines().back().contains("大限已至"), "the end first waits on a choice")
	var brink := Session.new()
	check(brink.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and brink.at_brink(), "the choice survives a save")
	# 逆天续命: years more and a long wound, or the end; once in a life.
	var lucky := Session.new()
	lucky.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
	lucky.fortune = {"defy_fate": 0.0}
	var end_before: int = lucky.lifespan_end_day()
	lucky.defy_fate()
	check(lucky.ended.is_empty() and lucky.lifespan_end_day() == end_before + 10 * 360 and lucky.injured() and int(lucky.player.hp) == 1, "defying fate may win ten years, at the cost of a long wound")
	for stint: int in 15:
		if lucky.ended.is_empty():
			lucky.wait(360)
	check(not lucky.ended.is_empty() and not lucky.at_brink() and lucky.journal_lines().back().contains("坐化"), "the next end comes without a choice")
	var unlucky := Session.new()
	unlucky.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
	unlucky.fortune = {"defy_fate": 0.99}
	unlucky.defy_fate()
	check(not unlucky.ended.is_empty() and not unlucky.at_brink() and unlucky.journal_lines().any(func(line: String) -> bool: return line.contains("逆天续命不成")), "or it fails and the life ends")
	game.accept_end()
	check(not game.at_brink() and game.journal_lines().back().contains("坐化"), "sitting in peace ends it")
	var frozen := game.snapshot()
	check(game.cultivate(30) == "此生已尽。可读取存档，或开启新旅程。" and game.travel("market") != "" and game.snapshot() == frozen, "nothing moves after the end")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(frozen))) and not copy.ended.is_empty(), "ended state persists")
	var extended := _game(9)
	var old_end := extended.lifespan_end_day()
	_foundation(extended)
	check(extended.lifespan_end_day() == old_end + 100 * 360, "breakthrough extends the lifespan")
	# Elixirs of long life: each kind works once in a life.
	var elder := _game(11)
	var before_end := elder.lifespan_end_day()
	elder.set_item_count("yanshou_dan", 2)
	elder.use_item("yanshou_dan")
	check(elder.lifespan_end_day() == before_end + 5 * 360 and elder.journal_lines().any(func(line: String) -> bool: return line.contains("寿元多了 5 年")), "a 延寿丹 adds five years")
	check(elder.use_item("yanshou_dan").contains("只见效一次") and elder.item_count("yanshou_dan") == 1, "a second of the same kind does nothing and is kept")
	elder.set_item_count("shouyuan_guo", 1)
	elder.use_item("shouyuan_guo")
	check(elder.lifespan_end_day() == before_end + 17 * 360, "another kind adds its own years")
	var kept := Session.new()
	check(kept.restore(JSON.parse_string(JSON.stringify(elder.snapshot()))) and kept.lifespan_end_day() == elder.lifespan_end_day(), "years gained survive a save")

func _pending_event_rules() -> void:
	var game := _game(10)
	game.travel("market")
	_jump(game, 3, 9, 5)
	game.wait(1)
	var held := game.snapshot()
	check(game.travel("sect") == "眼前之事尚未了结。" and game.cultivate(30) != "" and game.snapshot() == held, "pending choice blocks other actions and time")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(held))) and copy.pending_event.id == "night_market", "pending choice persists through saves")
	var bad: Dictionary = held.duplicate(true)
	bad.pending_event.id = "missing_event"
	check(not copy.restore(bad), "unknown pending event rejected")
	bad = held.duplicate(true)
	bad.ended = {"kind": "vanished", "day": 0}
	check(not copy.restore(bad), "unknown ending rejected")
	bad = held.duplicate(true)
	bad.world.events.night_market.state = "lost"
	check(not copy.restore(bad), "unknown event state rejected")

func _comparable(game: Session) -> Dictionary:
	var data := game.snapshot()
	data.erase("chronicle")
	# How often a line was told goes with the chronicle: it only picks the next one's words.
	var told: Dictionary = data.world.get("told", {})
	for of: String in told.keys():
		if of.begins_with("way:"):
			told.erase(of)
	if told.is_empty():
		data.world.erase("told")
	# Like the chronicle, the day someone was met records what the player saw: a retreat meets no one,
	# so coming out of seclusion every month meets the sect's newcomers sooner than one long retreat.
	for progress: Dictionary in data.world.people.values():
		progress.erase("met_day")
	# Over many years some newcomers come and go between two monthly outings: met only by one span.
	for person_id: String in data.world.people.keys():
		var progress: Dictionary = data.world.people[person_id]
		if person_id.begins_with("g:") and int(progress.get("relation", 0)) == 0 and int(progress.get("talks", 0)) == 0:
			data.world.people.erase(person_id)
	return data

func _equivalence() -> void:
	# Equivalence holds for spans without player choices: cultivate before the first tournament, and
	# let the world run for ten years at a place without choice events.
	var once := _game(11)
	var pieces := _game(11)
	# Without a bottleneck ahead the thirteen years also run the whole fatigue curve down to its floor.
	for game: Session in [once, pieces]:
		_without_bottleneck(game)
	# The longest single retreat is ten years.
	once.cultivate(3600)
	once.cultivate(1080)
	for i: int in range(156):
		pieces.cultivate(30)
	check(_comparable(once) == _comparable(pieces), "thirteen years in two retreats equal 156 one-month retreats")
	check(once.has_flag("serpent_rampage") and int(once.world.events.qianlong_notice.count) == 2, "both spans processed the same world events")
	var town_once := _game(13)
	var town_pieces := _game(13)
	for game: Session in [town_once, town_pieces]:
		game.travel("town")
	town_once.wait(3600)
	town_once.wait(3600)
	for i: int in range(240):
		town_pieces.wait(30)
	check(_comparable(town_once) == _comparable(town_pieces), "twenty years in two spans equal twenty years month by month")
	check(int(town_once.world.events.qianlong_notice.count) == 3 and town_once.has_flag("serpent_slain") and not town_once.has_flag("serpent_rampage"), "the tournament and the whole serpent rampage happen in both")

func _long_simulation() -> void:
	var whole := _game(12)
	var chunked := _game(12)
	for game: Session in [whole, chunked]:
		for realm: Dictionary in game.content.realms:
			realm.lifespan_years = 2000
		game.travel("town")
	var started := Time.get_ticks_msec()
	while int(whole.world.day) < 500 * 360 and whole.pending_event.is_empty():
		whole.wait(mini(3600, 500 * 360 - int(whole.world.day)))
	var whole_msec := Time.get_ticks_msec() - started
	started = Time.get_ticks_msec()
	while int(chunked.world.day) < 500 * 360 and chunked.pending_event.is_empty():
		chunked.wait(mini(30, 500 * 360 - int(chunked.world.day)))
	var chunked_msec := Time.get_ticks_msec() - started
	check(_comparable(whole) == _comparable(chunked), "500 years in long spans equals 500 years month by month")
	check(int(whole.world.events.qianlong_notice.count) == 99, "ninety-nine 潜龙会 notices in five centuries")
	check(whole_msec + chunked_msec < PERFORMANCE_BUDGET_MSEC, "500-year simulations within budget (%d ms + %d ms)" % [whole_msec, chunked_msec])
	print("EVENTS: 500 years in %d ms (long spans) / %d ms (monthly)" % [whole_msec, chunked_msec])

## People the player has had dealings with (townspeople first, then others of the region) stay near (people.gd) and live by their own doing,
## action by action: five centuries in long spans and month by month come out the same, within a budget
## of their own (the long run above has nobody near, since there the player only looks on).
func _near_lives() -> void:
	var runs: Array = []
	var spent: Array = []
	var near := 0
	for chunk: int in [3600, 30]:
		var game := _game(12)
		game.player.longevity = {"test": 600}
		game.travel("town")
		var picked := 0
		var seen := {}
		var places: Dictionary = game.People._people_on(game, int(game.world.day))
		for person_id: String in places.get("town", []) + places.values().reduce(func(all: Array, ids: Array) -> Array: return all + ids, []):
			if picked >= NEAR_LIVES or not game.is_generated(person_id) or seen.has(person_id):
				continue
			seen[person_id] = true
			var progress: Dictionary = Session.Events.person(game, person_id)
			progress.met = true
			progress.last["talk"] = int(game.world.day)
			picked += 1
		var started := Time.get_ticks_msec()
		while int(game.world.day) < 500 * 360 and game.pending_event.is_empty():
			game.wait(mini(chunk, 500 * 360 - int(game.world.day)))
		spent.append(Time.get_ticks_msec() - started)
		near = maxi(near, picked)
		runs.append(game)
	var long: Session = runs[0]
	check(near == NEAR_LIVES and long.world.lives.people.size() >= NEAR_LIVES, "sixty people are near and settled (%d picked, %d states)" % [near, long.world.lives.people.size()])
	check(_comparable(runs[0]) == _comparable(runs[1]), "five centuries with people near: long spans equal month by month")
	var steps := 0
	for state: Dictionary in long.world.lives.people.values():
		steps += state.steps.size()
	check(steps > 5, "near people break through by their own doing (%d breakthroughs)" % steps)
	print("EVENTS: near lives, 500 years in %d ms (long spans) / %d ms (monthly)" % spent)
	check(int(spent[0]) + int(spent[1]) < NEAR_LIVES_BUDGET_MSEC, "near lives within budget (%d ms + %d ms)" % spent)

func _broken(event: Dictionary) -> String:
	var content := Content.new()
	content.load_data()
	content.events["probe"] = event
	return content._validate()

func _static_checks() -> void:
	var content := Content.new()
	check(content.load_data() and content.error_message.is_empty(), "shipped events pass static checks")
	var base := {"title": "试", "trigger": "location", "location": "market", "chronicle": "试。"}
	check(_broken(base).is_empty(), "minimal event valid")
	var event: Dictionary = base.duplicate(true)
	event.location = "moon"
	check(_broken(event).contains("未知地点"), "unknown location reported")
	event = base.duplicate(true)
	event.window = {"from": [5, 4, 1], "to": [5, 3, 1]}
	check(_broken(event).contains("颠倒"), "reversed window reported")
	event = base.duplicate(true)
	event.conditions = [{"flag": "no_such_flag"}]
	check(_broken(event).contains("未知世界标记"), "unknown flag reported")
	event = base.duplicate(true)
	event.conditions = [{"realm_at_least": 9}]
	check(_broken(event).contains("境界"), "unreachable realm reported")
	event = base.duplicate(true)
	event.text = "选。"
	event.choices = [{"id": "a", "label": "甲", "chronicle": "甲。", "conditions": [{"stones_at_least": 5}]}]
	check(_broken(event).contains("无条件选项"), "event that could trap the player reported")
	event = base.duplicate(true)
	event.key = true
	event.conditions = [{"realm_at_least": 1}]
	check(_broken(event).contains("两条入场途径"), "key event with a single route reported")
	event = base.duplicate(true)
	event.trigger = "date"
	event.erase("location")
	check(_broken(event).contains("时间窗口或周期"), "undated date event reported")
	event = base.duplicate(true)
	event.periodic = {"start_year": 1, "every_years": 1, "month": 1, "from_day": 1, "to_day": 2}
	event.remind = {"chronicle": "提醒。"}
	check(_broken(event).contains("固定窗口"), "reminder on a periodic event reported")
	event = base.duplicate(true)
	event.effects = [{"item": ["ghost_item", 1]}]
	check(_broken(event).contains("效果无效"), "unknown item effect reported")

func _v2_migration() -> void:
	var market := Session.new()
	check(market.restore(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v2_market.json"))), "v2 save migrates to v3")
	check(market.snapshot().version == Session.SAVE_VERSION and market.world.events.is_empty() and market.player.items.is_empty(), "v3 fields added empty")
	market.wait(1)
	check(market.world.people.get("shen_mo", {}).get("met", false), "events run on migrated saves")
	var battle := Session.new()
	check(battle.restore(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v2_battle.json"))) and battle.battle.opponent_sect == "canglan", "v2 battle migrates")
	# Fleeing may fail (遁逃 by the odds); a failed try costs the turn, not days.
	while not battle.battle.is_empty():
		battle.player.hp = battle.player.max_hp
		battle.flee()
	check(battle.battle.is_empty() and int(battle.world.day) == battle.content.action_days("flee"), "migrated battle resolves through the scheduler")
	var serpent := Session.new()
	check(serpent.restore(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/v2_foundation_serpent.json"))) and serpent.has_flag("serpent_slain") and int(serpent.player.realm) == 1, "v2 world flags and realm kept")

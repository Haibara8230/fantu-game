extends SceneTree
## Batch 3 performance prototype (docs/MCS_ROADMAP_20261028.md): the 1200 seats of the generated
## population living by their own actions for 500 years, near people month by month with full rules,
## far people year by year with coarse ones, to measure the cost before any game rule is written.
## The rules here are a stand-in of about the weight the real ones will have (state, a goal, seven
## actions weighed, a breakthrough that can fail); they are not game rules and nothing reads them.
##
## Who is near comes from a 500-year run like events_smoke's (seed 12, waiting a year at a time in town,
## or in the sect), the player's own years lengthened and everyone else's left as they are: every year,
## the seats of living acquaintances and of people who live in or pass through there. The runs use the
## busier of the two.
##
## Prints LIVES_PROTO JSON lines: unit costs, near-set sizes, each strategy's time and settlements,
## the long/short span check, save size and how far the coarse rules drift from the full ones.
##
## Usage: godot --headless --path . --script res://tools/lives_proto.gd -- [years=500]
const Session = preload("res://scripts/core/session.gd")
const Population = preload("res://scripts/core/population.gd")
const ACTIONS := ["retreat", "gather", "trade", "alchemy", "commission", "discuss", "mijing"]
const MONTH_DAYS := 30
const YEAR_MONTHS := 12
# Pace rises with the realm, as the player's does; odds and the death risk of a failed attempt.
const REALM_PACE := [1.0, 2.5, 5.0, 9.0, 15.0]
const BREAK_ODDS := [0.55, 0.4, 0.28, 0.18]
const FAIL_DEATH := [0.0, 0.04, 0.08, 0.12]

var content
var world_seed := 12
var realm_xp: Array = []
var lifespans: Array = []
var start_month := 0
var months := 0
# Year -> {seat: true}: who is near that year.
var near_by_year: Array = []
var settles := {"month": 0, "year": 0, "succession": 0}
# Whether actions last more than a month (闭关 several seasons, a wound several months): a near person is
# then settled when the action ends, not every month.
var lasting := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 500
	months = years * YEAR_MONTHS
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("事件", world_seed)
	content = game.content
	for realm: Dictionary in content.realms:
		realm_xp.append(int(realm.get("breakthrough", {}).get("xp", 0)))
		lifespans.append(int(realm.lifespan_years))
	start_month = int(game.world.day) / MONTH_DAYS
	_report("unit", _unit_costs())
	var sect := _observe(Session.new(), years, "sect")
	_report("near_sect", sect.stats)
	var town := _observe(Session.new(), years, "town")
	_report("near_town", town.stats)
	near_by_year = sect.table if float(sect.stats.near_mean) > float(town.stats.near_mean) else town.table
	var eager := _run("eager_far_all", 1, false, Population.local_seats(content, world_seed), true)
	_run("eager_far_local", 1, false, Population.local_seats(content, world_seed), false)
	var lazy := _run("lazy_far", 1, true, Population.local_seats(content, world_seed), true)
	var long := _run("eager_far_all_long_spans", 120, false, Population.local_seats(content, world_seed), true)
	_report("equivalence", {
		"long_equals_monthly": JSON.stringify(long.states) == JSON.stringify(eager.states),
		"lazy_caught_up_equals_eager": JSON.stringify(_catch_up_all(lazy.states)) == JSON.stringify(_catch_up_all(eager.states)),
	})
	_report("save", _save_size(eager.states, lazy.states))
	lasting = true
	var lasting_lazy := _run("lazy_far_lasting_actions", 1, true, Population.local_seats(content, world_seed), true)
	var lasting_long := _run("lazy_far_lasting_actions_long_spans", 120, true, Population.local_seats(content, world_seed), true)
	_report("equivalence_lasting", {"long_equals_monthly_caught_up": JSON.stringify(_catch_up_all(lasting_long.states)) == JSON.stringify(_catch_up_all(lasting_lazy.states))})
	lasting = false
	_report("fidelity", _fidelity())
	quit(0)

func _report(key: String, data: Dictionary) -> void:
	print("LIVES_PROTO %s %s" % [key, JSON.stringify(data)])

## Microseconds for one of each step, over many.
func _unit_costs() -> Dictionary:
	var lives: Array = []
	for seat: int in 200:
		lives.append(_born(seat, {}))
	var result := {}
	var started := Time.get_ticks_usec()
	for round: int in 50:
		for state: Dictionary in lives:
			_month(state, start_month + round)
	result.month_usec = snappedf(float(Time.get_ticks_usec() - started) / 10000.0, 0.01)
	started = Time.get_ticks_usec()
	for round: int in 50:
		for state: Dictionary in lives:
			_year(state, start_month / YEAR_MONTHS + round)
	result.year_usec = snappedf(float(Time.get_ticks_usec() - started) / 10000.0, 0.01)
	started = Time.get_ticks_usec()
	for seat: int in 2000:
		Population.next_life(content, world_seed, seat % 1200, {}, true)
	result.next_life_usec = snappedf(float(Time.get_ticks_usec() - started) / 2000.0, 0.01)
	started = Time.get_ticks_usec()
	var rng := RandomNumberGenerator.new()
	for i: int in 20000:
		rng.seed = hash([world_seed, "g:1:0", i])
		rng.randf()
	result.seeded_rng_usec = snappedf(float(Time.get_ticks_usec() - started) / 20000.0, 0.01)
	return result

## Waits a year at a time at `place` and records who is near each year: {"stats", "table"}.
func _observe(game: Session, years: int, place: String) -> Dictionary:
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("事件", world_seed)
	game.player.longevity = {"proto": years + 100}
	if place != str(game.player.location):
		game.travel(place)
	var here := str(game.player.location)
	var local := Population.local_seats(content, world_seed)
	var sizes: Array = []
	var table: Array = []
	var ever := {}
	for year: int in years:
		game.wait(360)
		var day := int(game.world.day)
		var near := {}
		for person_id: String in game.world.people:
			if person_id.begins_with("g:") and bool(game.world.people[person_id].get("met", false)):
				var life: Dictionary = Session.People.life_by_id(game, person_id)
				if int(life.death) > day:
					near[int(life.seat)] = true
		var known := near.size()
		for seat: int in local:
			var life: Dictionary = Session.People.life_at(game, seat, day)
			if not life.is_empty() and (str(life.get("home", "")) == here or life.get("schedule", []).any(func(stop: Dictionary) -> bool: return stop.location == here)):
				near[seat] = true
		table.append(near)
		for seat: int in near:
			ever[seat] = true
		sizes.append([known, near.size()])
	var totals: Array = sizes.map(func(pair: Array) -> int: return pair[1])
	return {"table": table, "stats": {
		"place": here, "years": int(game.world.day) / 360, "local_seats": local.size(),
		"near_mean": snappedf(float(totals.reduce(func(a: int, b: int) -> int: return a + b, 0)) / years, 0.1),
		"near_max": totals.max(), "ever_near_seats": ever.size(),
		"known_and_near_by_century": range(0, years, 100).map(func(y: int) -> Array: return sizes[y]),
	}}

## One strategy over the whole span, settled in spans of `span` months. Lazy leaves far people
## untouched until they are near; eager settles them every year. Returns {"states"}.
func _run(name: String, span: int, lazy: bool, local: Array[int], everyone: bool) -> Dictionary:
	for key: String in settles:
		settles[key] = 0
	var seats: Array = range(int(content.population_data.world_total)) if everyone else Array(local)
	var states := {}
	for seat: int in seats:
		states[seat] = _born(seat, {})
	var started := Time.get_ticks_usec()
	var month := start_month
	var last := start_month + months
	while month < last:
		var to := mini(last, month + span)
		# Far people are visited only when a year ends inside the span (and never when lazy); near
		# people every span.
		var year_ends := (to - start_month) / YEAR_MONTHS > (month - start_month) / YEAR_MONTHS or to == last
		if year_ends and not lazy:
			for seat: int in seats:
				_settle(states[seat], to)
		else:
			var visit := {}
			for year: int in range((month - start_month) / YEAR_MONTHS, (to - 1 - start_month) / YEAR_MONTHS + 1):
				visit.merge(near_by_year[mini(year, near_by_year.size() - 1)])
			for seat: int in visit:
				if states.has(seat):
					_settle(states[seat], to)
		month = to
	var msec := (Time.get_ticks_usec() - started) / 1000
	_report("run", {"name": name, "span_months": span, "seats": seats.size(), "msec": msec, "settles": settles.duplicate()})
	return {"states": states}

func _near_any(seat: int, from_month: int, to_month: int) -> bool:
	for year: int in range((from_month - start_month) / YEAR_MONTHS, (to_month - 1 - start_month) / YEAR_MONTHS + 1):
		if near_by_year[mini(year, near_by_year.size() - 1)].has(seat):
			return true
	return false

func _is_near(seat: int, month: int) -> bool:
	return near_by_year[mini((month - start_month) / YEAR_MONTHS, near_by_year.size() - 1)].has(seat)

## Settles a seat through `to_month` (exclusive): near months one by one; far ones a whole year at a
## time, starting on a year's first month; a far year not yet over waits.
func _settle(state: Dictionary, to_month: int) -> void:
	while int(state.through) < to_month:
		var month := int(state.through)
		if month * MONTH_DAYS >= int(state.death):
			_succeed(state)
			continue
		if month * MONTH_DAYS < int(state.appear):
			state.through = month + 1
			continue
		if _is_near(int(state.seat), month) or month % YEAR_MONTHS != 0:
			# An action under way is already counted: nothing to settle till it ends. It is passed over
			# only up to the next year's start, where the person may turn far.
			if month < int(state.get("busy_until", 0)):
				state.through = mini(mini(int(state.busy_until), to_month), (month / YEAR_MONTHS + 1) * YEAR_MONTHS)
				continue
			_month(state, month)
			state.through = month + 1
		elif month + YEAR_MONTHS <= to_month:
			_year(state, month / YEAR_MONTHS)
			state.through = month + YEAR_MONTHS
		else:
			return

## Brings every state to the end with far rules (lazy and eager must then agree).
func _catch_up_all(states: Dictionary) -> Dictionary:
	var copy := {}
	for seat: int in states:
		copy[seat] = states[seat].duplicate(true)
		_settle(copy[seat], start_month + months)
	return copy

func _born(seat: int, previous: Dictionary) -> Dictionary:
	var life := Population.next_life(content, world_seed, seat, previous, true)
	var now: Dictionary = Population.standing(content, life, start_month * MONTH_DAYS) if previous.is_empty() else {"realm": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "share"])
	var state := {
		"id": life.id, "seat": seat, "generation": int(life.generation), "birth": int(life.birth), "appear": int(life.appear),
		"share": snappedf(rng.randf_range(0.75, 1.0), 0.001), "speed": int(life.speed), "realm": int(now.realm),
		"xp": 0, "stones": 30, "items": {"herb": 0, "pill": 0, "treasure": 0}, "goal": "cultivate", "need": "",
		"doing": "", "memory": "", "hurt": 0, "busy_until": 0, "peak": int(now.realm), "personality": str(life.personality),
		"through": start_month if previous.is_empty() else int(life.appear) / MONTH_DAYS, "base": life,
	}
	state.death = _death_day(state)
	return state

func _death_day(state: Dictionary) -> int:
	return int(state.birth) + int(round(float(lifespans[int(state.realm)]) * float(state.share) * 360.0))

## The next life in the seat, in place.
func _succeed(state: Dictionary) -> void:
	settles.succession += 1
	# The next one comes after this one's own death, not the death its birth foretold.
	var previous: Dictionary = state.base.duplicate()
	previous.death = int(state.death)
	var next := _born(int(state.seat), previous)
	for key: String in next:
		state[key] = next[key]

func _need_xp(state: Dictionary) -> int:
	return int(realm_xp[int(state.realm)]) if int(state.realm) < realm_xp.size() - 1 else 1 << 30

## A month with full rules: a goal, seven actions weighed against it, one taken.
func _month(state: Dictionary, month: int) -> void:
	settles.month += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, state.id, month])
	var pace := float(state.speed) * float(REALM_PACE[int(state.realm)]) / 12.0
	if int(state.hurt) > 0:
		if lasting:
			state.busy_until = month + int(state.hurt)
			state.xp = int(state.xp) + int(pace * 0.3) * int(state.hurt)
			state.hurt = 0
		else:
			state.hurt = int(state.hurt) - 1
			state.xp = int(state.xp) + int(pace * 0.3)
		state.doing = "养伤"
		return
	var items: Dictionary = state.items
	var ready := int(state.xp) >= _need_xp(state)
	state.need = "pill" if ready and int(state.realm) == 0 and int(items.pill) == 0 else ("treasure" if ready and int(items.treasure) == 0 else "")
	state.goal = "breakthrough" if ready else "cultivate"
	if ready and (state.need.is_empty() or (int(state.realm) > 0 and rng.randf() < 0.3)):
		_attempt(state, rng)
		return
	var best := ""
	var best_score := -1.0
	for action: String in ACTIONS:
		var score := _score(state, action) + rng.randf() * 0.6
		if score > best_score:
			best = action
			best_score = score
	state.doing = best
	match best:
		"retreat":
			# Lasting: a retreat of one to eighteen months, stopping when the realm's xp is reached.
			var length := 1
			if lasting:
				length = clampi(rng.randi_range(3, 18), 1, maxi(1, int(ceil(float(_need_xp(state) - int(state.xp)) / maxf(1.0, pace)))))
				state.busy_until = month + length
			state.xp = int(state.xp) + int(pace) * length
		"gather":
			items.herb = int(items.herb) + rng.randi_range(0, 3)
			state.xp = int(state.xp) + int(pace * 0.3)
		"trade":
			var price := 40 * (int(state.realm) + 1)
			if not str(state.need).is_empty() and int(state.stones) >= price:
				state.stones = int(state.stones) - price
				items[state.need] = int(items[state.need]) + 1
			else:
				state.stones = int(state.stones) + int(items.herb) * 3
				items.herb = 0
		"alchemy":
			if int(items.herb) >= 3:
				items.herb = int(items.herb) - 3
				if rng.randf() < 0.4:
					items.pill = int(items.pill) + 1
		"commission":
			state.stones = int(state.stones) + rng.randi_range(5, 20) * (int(state.realm) + 1)
		"discuss":
			# A partner drawn from the seat numbers, read only for their unchanging pace, so the order
			# people are settled in never matters.
			var partner := rng.randi_range(0, int(content.population_data.world_total) - 1)
			state.xp = int(state.xp) + int(pace * (0.6 + 0.2 * float(partner % 3)))
		"mijing":
			if rng.randf() < 0.15:
				state.hurt = rng.randi_range(2, 6)
				state.memory = "秘境负伤 %d" % month
			elif rng.randf() < 0.3:
				items.treasure = int(items.treasure) + 1
				state.memory = "秘境得宝 %d" % month

func _score(state: Dictionary, action: String) -> float:
	var need := str(state.need)
	match action:
		"retreat":
			return 1.0 if need.is_empty() else 0.3
		"gather":
			return 0.4 + (0.4 if need == "pill" else 0.0)
		"trade":
			return 0.9 if not need.is_empty() and int(state.stones) >= 40 * (int(state.realm) + 1) else 0.2 + 0.05 * float(state.items.herb)
		"alchemy":
			return 0.8 if need == "pill" and int(state.items.herb) >= 3 else 0.0
		"commission":
			return 0.7 if int(state.stones) < 40 * (int(state.realm) + 1) else 0.2
		"discuss":
			return 0.5 if state.personality in ["温和", "豪爽"] else 0.3
		"mijing":
			return 0.7 if need == "treasure" else 0.1
	return 0.0

func _attempt(state: Dictionary, rng: RandomNumberGenerator) -> void:
	var realm := int(state.realm)
	var items: Dictionary = state.items
	var odds: float = BREAK_ODDS[realm] * clampf(float(state.speed) / 700.0, 0.5, 1.6)
	if int(items.treasure) > 0:
		odds += 0.15
		items.treasure = int(items.treasure) - 1
	if realm == 0:
		items.pill = int(items.pill) - 1
	if rng.randf() < odds:
		state.realm = realm + 1
		state.peak = maxi(int(state.peak), realm + 1)
		state.xp = 0
		state.death = _death_day(state)
		state.doing = "突破"
		state.memory = "突破 %d" % (realm + 1)
		return
	state.xp = int(int(state.xp) * 0.7)
	state.hurt = rng.randi_range(3, 12)
	state.doing = "突破失败"
	if rng.randf() < FAIL_DEATH[realm]:
		state.death = mini(int(state.death), int(state.through) * MONTH_DAYS + MONTH_DAYS)
		state.memory = "冲关身陨"

## A year with coarse rules: cultivation, stones and one event.
func _year(state: Dictionary, year: int) -> void:
	settles.year += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, state.id, "year", year])
	var items: Dictionary = state.items
	state.xp = int(state.xp) + int(float(state.speed) * float(REALM_PACE[int(state.realm)]) * rng.randf_range(0.6, 0.85))
	state.stones = int(state.stones) + rng.randi_range(20, 120) * (int(state.realm) + 1)
	var roll := rng.randf()
	if roll < 0.35:
		items.pill = int(items.pill) + (1 if int(state.realm) == 0 else 0)
	elif roll < 0.5:
		items.treasure = int(items.treasure) + 1
	elif roll < 0.55:
		state.xp = int(int(state.xp) * 0.8)
	state.hurt = 0
	state.doing = "远游"
	if int(state.xp) >= _need_xp(state) and (int(state.realm) > 0 or int(items.pill) > 0):
		_attempt(state, rng)
		state.hurt = 0

## Bytes of the lives a save would hold: those that ever changed, without the pure base life.
func _save_size(eager: Dictionary, lazy: Dictionary) -> Dictionary:
	var result := {}
	for pair: Array in [["eager", eager], ["lazy", lazy]]:
		var saved := {}
		for seat: int in pair[1]:
			var state: Dictionary = pair[1][seat].duplicate()
			if int(state.through) == start_month:
				continue
			state.erase("base")
			saved[str(seat)] = state
		result[pair[0]] = {"lives": saved.size(), "bytes": JSON.stringify(saved).to_utf8_buffer().size()}
	return result

## The same local seats lived 500 years all by full rules and all by coarse ones: how many lives reach
## each realm.
func _fidelity() -> Dictionary:
	var local := Population.local_seats(content, world_seed)
	var result := {}
	for mode: String in ["full", "coarse"]:
		var reached := [0, 0, 0, 0, 0]
		var lives := 0
		var started := Time.get_ticks_usec()
		for seat: int in local:
			var state := _born(seat, {})
			var last := start_month + months
			while int(state.through) < last:
				var month := int(state.through)
				if month * MONTH_DAYS >= int(state.death):
					reached[int(state.peak)] += 1
					lives += 1
					_succeed(state)
				elif month * MONTH_DAYS < int(state.appear):
					state.through = month + 1
				elif mode == "full" or month % YEAR_MONTHS != 0 or month + YEAR_MONTHS > last:
					_month(state, month)
					state.through = month + 1
				else:
					_year(state, month / YEAR_MONTHS)
					state.through = month + YEAR_MONTHS
		result[mode] = {"lives_ended": lives, "peak_realm": reached, "msec": (Time.get_ticks_usec() - started) / 1000}
	return result

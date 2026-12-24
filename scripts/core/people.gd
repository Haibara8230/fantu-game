extends RefCounted
## People. Operates on a Session; the population caches live on the Session and are not saved.
## Handwritten people live in content.people. Generated people are lives "g:<seat>:<generation>" computed
## by Population from the world seed; only seats of built regions are tracked here. What a generated
## person makes of their life follows their own doing (lives.gd): those near the player are settled
## action by action and saved in world.lives, everyone else is projected; their realm and the day they
## die come from that. A person's view (age, realm, loadout) is derived for the current day. Residents stay home, wanderers follow a schedule; the
## player only sees who is where they stop, and anyone seen becomes an acquaintance whose whereabouts can
## be looked up. Nothing about people stops a journey.
# What someone the player has had nothing to do with reads as, without making a record for them.
const NO_RECORD := {}
const Calendar = preload("res://scripts/core/calendar.gd")
const Events = preload("res://scripts/core/events.gd")
const Population = preload("res://scripts/core/population.gd")
const Talents = preload("res://scripts/core/talents.gd")
const Bonds = preload("res://scripts/core/bonds.gd")
const Lives = preload("res://scripts/core/lives.gd")
const TALK_COOLDOWN_DAYS := 30
# How long someone stays away after leaving, when their data gives no time.
const LONG_ABSENCE_DAYS := 3600
const SHORT_STAY_DAYS := 700

## Resets the population caches for this world; chronicle names of generated people resolve via person().
static func populate(s) -> void:
	s._local_seats = Population.local_seats(s.content, int(s.world.get("seed", 0)))
	s._lives = {}
	s._life_ids = {}
	s._views = {}
	s._loadouts = {}
	s._people_at = {}
	s._index_cache.clear()
	s._writers = -1
	s._projections = {}
	s._lives_next = -1
	s._lives_due = {}
	s._lives_gifted = {}
	obituaries_changed(s)
	s.content.person_lookup = s.person

static func is_generated(s, person_id: String) -> bool:
	if not person_id.begins_with("g:"):
		return false
	if s._life_ids.has(person_id):
		return true
	var parts := person_id.split(":")
	return parts.size() == 3 and parts[0] == "g" and parts[1].is_valid_int() and parts[2].is_valid_int() and int(parts[1]) >= 0 and int(parts[2]) >= 0 and int(parts[1]) < int(s.content.population_data.world_total)

static func is_person(s, person_id: String) -> bool:
	return s.content.people.has(person_id) or is_generated(s, person_id)

## A seat's lives, extended until one is still alive after `day` or until `generation` exists.
static func seat_lives(s, seat: int, day: int = -1, generation: int = -1) -> Array:
	if not s._lives.has(seat):
		s._lives[seat] = [_attach(s, Population.next_life(s.content, int(s.world.seed), seat, {}, _shaped(s)))]
	var lives: Array = s._lives[seat]
	while (day >= 0 and int(lives.back().death) <= day) or (generation >= 0 and lives.size() <= generation):
		lives.append(_attach(s, Population.next_life(s.content, int(s.world.seed), seat, lives.back(), _shaped(s))))
	return lives

## A life as born, given the day it really ends (its doing decides it); the old rule's day is kept, for
## those already living at the origin.
static func _attach(s, life: Dictionary) -> Dictionary:
	life["death_old"] = int(life.death)
	life.death = death_of(s, life)
	return life

## Whether talents shape the generated lives in this world (worlds begun with talents).
static func _shaped(s) -> bool:
	return bool(s.world.get("talent_lives", false))

## Someone's talents and flaws: generated people's from their life, handwritten people's as written
## (one list in the data, split here).
static func talents_of(s, person_id: String) -> Dictionary:
	var someone := person(s, person_id)
	if someone.get("generated", false):
		return {"talents": someone.get("talents", []), "flaws": someone.get("flaws", [])}
	var result := {"talents": [], "flaws": []}
	for id: String in someone.get("talents", []):
		result["flaws" if Talents.is_flaw(s.content, id) else "talents"].append(id)
	return result

## Someone's 资质: generated people's pace stands in for their roots; handwritten people may name theirs
## (`roots`, a count of spirit roots), else three.
static func aptitude_of(s, person_id: String) -> Dictionary:
	var someone := person(s, person_id)
	var owned := talents_of(s, person_id)
	var base := Talents.speed_score(s.content, int(someone.speed)) if someone.get("generated", false) else int(s.content.talent_data.root_scores.get(str(someone.get("roots", 3)), 5))
	return Talents.aptitude(s.content, Talents.score(s.content, base, owned.talents + owned.flaws))

static func life_by_id(s, person_id: String) -> Dictionary:
	if s._life_ids.has(person_id):
		return s._life_ids[person_id]
	if not is_generated(s, person_id):
		return {}
	var parts := person_id.split(":")
	var life: Dictionary = seat_lives(s, int(parts[1]), -1, int(parts[2]))[int(parts[2])]
	s._life_ids[person_id] = life
	return life

## The life holding a seat on `day`, or {} between lives.
static func life_at(s, seat: int, day: int) -> Dictionary:
	for life: Dictionary in seat_lives(s, seat, day):
		if int(life.appear) <= day and day < int(life.death):
			return life
	return {}

## A person's profile today: handwritten as written, generated as derived for the current day.
static func person(s, person_id: String) -> Dictionary:
	if s.content.people.has(person_id):
		return view_on(s, person_id, int(s.world.day))
	if not is_generated(s, person_id):
		return {}
	var day := int(s.world.day)
	var cached: Dictionary = s._views.get(person_id, {})
	if int(cached.get("day", -1)) == day:
		return cached.view
	var life := life_by_id(s, person_id)
	if is_near(s, person_id):
		_settle(s, life, day)
	var now := life_standing(s, life, day)
	var key := "%s:%d" % [person_id, int(now.realm)]
	if not s._loadouts.has(key):
		s._loadouts[key] = Population.loadout_for(s.content, int(s.world.seed), life, int(now.realm), int(now.stage))
	var loadout: Dictionary = s._loadouts[key]
	# The 宝物 they were sold or given, worn over what their realm brings.
	var gear: Dictionary = life_state(s, person_id).get("gear", NO_RECORD)
	if not gear.is_empty():
		loadout = loadout.duplicate(true)
		for slot: String in gear:
			loadout.equipment[slot] = gear[slot]
	var view: Dictionary = Population.view(s.content, int(s.world.seed), life, day, loadout, now)
	s._views[person_id] = {"day": day, "view": view}
	return view

## A handwritten person as they are on `day`: the data, with every phase of their 年表 begun by then
## (its year come, its `if` met) laid over it in order, each changing only what it names. A phase is a
## later life: the opening `window` no longer holds, and only a phase's own `present_if` does.
static func view_on(s, person_id: String, day: int) -> Dictionary:
	var someone: Dictionary = s.content.people[person_id]
	# Somebody who has not given a name yet goes by what can be seen of them.
	if someone.has("unnamed") and not Events.all_met(s, someone.unnamed.until):
		someone = someone.duplicate()
		someone.name = str(someone.unnamed.name)
		someone.title = str(someone.unnamed.get("title", someone.get("title", "")))
	if not someone.has("phases"):
		return someone
	# The phases reached build on one another in order: a later one changes only what it names.
	var shown: Dictionary = {}
	var year := Calendar.year(day)
	for phase: Dictionary in someone.phases:
		if year < int(phase.year) or not Events.all_met(s, phase.get("if", [])):
			continue
		if shown.is_empty():
			shown = someone.duplicate()
			shown.erase("window")
			shown.erase("present_if")
		for key: String in phase:
			if key in s.content.PHASE_KEYS:
				shown[key] = phase[key]
		if phase.has("home"):
			shown.erase("schedule")
		elif phase.has("schedule"):
			shown.erase("home")
	return someone if shown.is_empty() else shown

## Where a person is on a day (today by default), or "" when absent, dead, away or somewhere undiscovered.
static func npc_location(s, person_id: String, on_day: int = -1) -> String:
	var day := int(s.world.day) if on_day < 0 else on_day
	if int(s.world.people.get(person_id, NO_RECORD).get("absent_until", -1)) > day:
		return ""
	if is_generated(s, person_id):
		var place := _detoured(s, Population.location_on(life_by_id(s, person_id), day))
		return place if not place.is_empty() and s.location_visible(place) else ""
	var someone := view_on(s, person_id, day)
	if someone.has("window"):
		var from: Array = someone.window.from
		var to: Array = someone.window.to
		if day < Calendar.to_day(from[0], from[1], from[2]) or day > Calendar.to_day(to[0], to[1], to[2]):
			return ""
	if not Events.all_met(s, someone.get("present_if", [])):
		return ""
	var location: String = s.content.person_base_location(person_id, day, someone)
	return location if s.location_visible(location) else ""

## Where someone goes instead while their place is sealed (落霞谷 during the serpent's rampage): the
## place's `detour`, else the place itself.
static func _detoured(s, place: String) -> String:
	if place.is_empty() or not s.content.location_sealed(place, s.world.flags):
		return place
	return str(s.content.locations[place].get("detour", place))

## Who can be where today; see _people_on.
static func _refresh_people_index(s) -> void:
	s._people_at = _people_on(s, int(s.world.day))

## Who can be where on a day: handwritten people by home and schedule, generated people by the life
## holding each seat. Each index stays valid until a life in the region ends or begins; the two most
## recent are kept.
static func _people_on(s, day: int) -> Dictionary:
	for cached: Dictionary in s._index_cache:
		if day >= int(cached.from) and day < int(cached.until):
			return cached.map
	# Going on from the latest index, only the seats whose life ended or began since are placed again;
	# an earlier day is indexed afresh.
	var latest: Dictionary = {} if s._index_cache.is_empty() else s._index_cache[0]
	var built := _advance_people_index(s, latest, day) if not latest.is_empty() and day >= int(latest.until) else _build_people_index(s, day)
	s._index_cache.push_front(built)
	if s._index_cache.size() > 2:
		s._index_cache.pop_back()
	return built.map

static func _build_people_index(s, day: int) -> Dictionary:
	var map := {}
	var seats := {}
	for person_id: String in s.content.people:
		for place: String in s.content.person_places(person_id):
			_index_add(map, place, person_id)
	for seat: int in s._local_seats:
		seats[seat] = _seat_entry(s, seat, day)
		for place: String in seats[seat].places:
			_index_add(map, place, seats[seat].id)
	return {"from": day, "until": _index_until(seats), "map": map, "seats": seats}

## The latest index moved on to `day`: each list keeps the order a fresh index has (handwritten people,
## then seats in order).
static func _advance_people_index(s, latest: Dictionary, day: int) -> Dictionary:
	var map: Dictionary = latest.map.duplicate(true)
	var seats: Dictionary = latest.seats.duplicate()
	for seat: int in seats:
		var held: Dictionary = seats[seat]
		if int(held.until) > day:
			continue
		for place: String in held.places:
			map[place].erase(held.id)
			if map[place].is_empty():
				map.erase(place)
		seats[seat] = _seat_entry(s, seat, day)
		for place: String in seats[seat].places:
			_index_insert(map, place, seats[seat].id, seat)
	return {"from": day, "until": _index_until(seats), "map": map, "seats": seats}

## Who holds a seat on `day`, the places they may be found, and until when that holds.
static func _seat_entry(s, seat: int, day: int) -> Dictionary:
	var lives := seat_lives(s, seat, day)
	var current := life_at(s, seat, day)
	if current.is_empty():
		return {"id": "", "until": int(lives.back().appear), "places": []}
	var places: Array = []
	for place: String in ([current.home] if current.has("home") else current.schedule.map(func(stop: Dictionary) -> String: return stop.location)):
		if place != "away":
			if not place in places:
				places.append(place)
			# They may turn aside to the detour while their place is sealed.
			var detour := str(s.content.locations.get(place, {}).get("detour", ""))
			if not detour.is_empty() and not detour in places:
				places.append(detour)
	return {"id": current.id, "until": int(current.death), "places": places}

static func _index_until(seats: Dictionary) -> int:
	var until := 2147483647
	for seat: int in seats:
		until = mini(until, int(seats[seat].until))
	return until

static func _index_add(map: Dictionary, place: String, person_id: String) -> void:
	if not map.has(place):
		map[place] = []
	if not person_id in map[place]:
		map[place].append(person_id)

## Adds a generated person to a place's list before any later seat's.
static func _index_insert(map: Dictionary, place: String, person_id: String, seat: int) -> void:
	if not map.has(place):
		map[place] = []
	var ids: Array = map[place]
	var at := ids.size()
	while at > 0 and str(ids[at - 1]).begins_with("g:") and int(str(ids[at - 1]).get_slice(":", 1)) > seat:
		at -= 1
	ids.insert(at, person_id)

static func present_npcs(s) -> Array[String]:
	_refresh_people_index(s)
	var result: Array[String] = []
	for person_id: String in s._people_at.get(s.player.location, []):
		if npc_location(s, person_id) == s.player.location:
			result.append(person_id)
	return result

## Everyone alive in the built regions today (handwritten and generated).
static func living_people(s) -> Array[String]:
	var result: Array[String] = []
	for person_id: String in s.content.people:
		result.append(person_id)
	for seat: int in s._local_seats:
		var life := life_at(s, seat, int(s.world.day))
		if not life.is_empty():
			result.append(life.id)
	return result

## Whether someone's home or round, as they are now, is or takes in a place.
static func _comes_by(someone: Dictionary, place: String) -> bool:
	if someone.has("home"):
		return str(someone.home) == place
	for stop: Dictionary in someone.get("schedule", []):
		if str(stop.location) == place:
			return true
	return false

## Staying somewhere for a span means meeting everyone who passes through during it, so one long stay
## meets the same people as many short ones.
static func meet_during(s, first_day: int, last_day: int) -> void:
	var here: String = s.player.location
	for person_id: String in s.content.people_about(here):
		if bool(s.world.people.get(person_id, NO_RECORD).get("met", false)):
			continue
		# Who they are (their 年表) changes only with the year, so a year they are gone from the world
		# is passed over whole rather than day by day.
		var day := first_day
		var found := false
		while day <= last_day and not found:
			var year_last := mini(last_day, Calendar.to_day(Calendar.year(day) + 1, 1, 1) - 1)
			var someone := view_on(s, person_id, day)
			# So is a year in which their round does not come by here (another phase of theirs may).
			if _comes_by(someone, here) and Events.all_met(s, someone.get("present_if", [])):
				for on_day: int in range(day, year_last + 1):
					# Where they are is where their schedule puts them or nowhere: only those days are asked.
					if s.content.person_base_location(person_id, on_day, someone) == here and npc_location(s, person_id, on_day) == here:
						mark_met(s, person_id, on_day)
						found = true
						break
			day = year_last + 1
	# Lives last at least two years, so a short stay only needs the people indexed at its start and end;
	# a long stay checks every seat.
	var lives: Array = []
	if last_day - first_day < SHORT_STAY_DAYS:
		var ids := {}
		var start_map := _people_on(s, first_day)
		var end_map := _people_on(s, last_day)
		for map: Dictionary in ([start_map] if is_same(start_map, end_map) else [start_map, end_map]):
			for person_id: String in map.get(here, []):
				if not bool(s.world.people.get(person_id, NO_RECORD).get("met", false)) and is_generated(s, person_id):
					ids[person_id] = true
		for person_id: String in ids:
			if not bool(s.world.people.get(person_id, NO_RECORD).get("met", false)):
				lives.append(life_by_id(s, person_id))
	else:
		for seat: int in s._local_seats:
			lives.append_array(seat_lives(s, seat, last_day))
	for life: Dictionary in lives:
		if int(life.death) <= first_day or int(life.appear) > last_day or bool(s.world.people.get(life.id, {}).get("met", false)):
			continue
		var met := Population.first_present(life, here, first_day, last_day)
		if met >= 0:
			mark_met(s, life.id, met)
	s._met_through = {"location": here, "day": last_day}

static func known_npcs(s) -> Array[String]:
	var result: Array[String] = []
	for person_id: String in s.world.people:
		if is_person(s, person_id) and bool(s.world.people[person_id].get("met", false)):
			result.append(person_id)
	return result

static func meet_present(s) -> void:
	# Right after a stay, everyone generated who was here through today is already met: only the
	# handwritten people are left to look for (much cheaper than everyone's whereabouts).
	var covered: bool = s._met_through.get("location", "") == s.player.location and int(s._met_through.get("day", -1)) == int(s.world.day)
	if covered:
		for person_id: String in s.content.people_about(str(s.player.location)):
			if not bool(s.world.people.get(person_id, NO_RECORD).get("met", false)) and npc_location(s, person_id) == s.player.location:
				mark_met(s, person_id)
		return
	for person_id: String in present_npcs(s):
		mark_met(s, person_id)

## Marks someone as met, here on `day` (today by default; a long stay passes the day within it).
## Meeting a generated person who has already died (heard of during a long stay) records them without
## an obituary; meeting a living one may schedule one later.
static func mark_met(s, person_id: String, day: int = -1) -> void:
	var progress := Events.person(s, person_id)
	if bool(progress.met):
		return
	progress.met = true
	progress.met_day = int(s.world.day) if day < 0 else mini(day, int(s.world.day))
	progress.met_place = str(s.player.location)
	if is_generated(s, person_id) and int(life_by_id(s, person_id).death) <= int(s.world.day):
		progress.mourned = true
	obituaries_changed(s)

static func obituaries_changed(s) -> void:
	s._obituary_cache = {"dirty": true}

## The next death among generated acquaintances not yet mourned: {"day", "id"}, or {}. Cached until
## someone is newly met or mourned.
static func next_obituary(s, from_day: int) -> Dictionary:
	if not bool(s._obituary_cache.get("dirty", true)):
		var cached: Dictionary = s._obituary_cache.result
		return {} if cached.is_empty() else {"day": maxi(from_day, int(cached.day)), "id": cached.id}
	var best := {}
	for person_id: String in s.world.people:
		var progress: Dictionary = s.world.people[person_id]
		if not is_generated(s, person_id) or not bool(progress.get("met", false)) or bool(progress.get("mourned", false)):
			continue
		var due := int(life_by_id(s, person_id).death)
		if best.is_empty() or due < int(best.day) or (due == int(best.day) and person_id < str(best.id)):
			best = {"day": due, "id": person_id}
	s._obituary_cache = {"dirty": false, "result": best}
	return {} if best.is_empty() else {"day": maxi(from_day, int(best.day)), "id": best.id}

static func favor(s, person_id: String) -> int:
	return int(s.world.people.get(person_id, NO_RECORD).get("relation", 0))

## The person goes away for their leave time (paid off, defeated, healed and moving on).
static func npc_depart(s, person_id: String) -> void:
	if person_id.is_empty():
		return
	var days := int(person(s, person_id).get("leave_days", LONG_ABSENCE_DAYS))
	Events.person(s, person_id).absent_until = int(s.world.day) + days

## What an ordinary acquaintance needs this period, or {}: {"item", "count", "stones", "period"}. Now
## and then (rules.requests) someone the player knows is short of an herb or a pill; helping out earns
## favor, a little silver and some mind. Drawn from the world seed, the person and the period, so
## nothing needs saving but the day it was answered.
static func request_of(s, person_id: String) -> Dictionary:
	if not is_generated(s, person_id) or not bool(s.world.people.get(person_id, NO_RECORD).get("met", false)):
		return {}
	if str(person(s, person_id).get("attitude", "")) == "hostile":
		return {}
	var rules: Dictionary = s.content.rules.requests
	var period := int(s.world.day) / int(rules.period_days)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.get("seed", 0)), "request", person_id, period])
	if rng.randf() >= float(rules.chance):
		return {}
	var item_id: String = rules.items[rng.randi_range(0, rules.items.size() - 1)]
	var count := rng.randi_range(int(rules.count[0]), int(rules.count[1]))
	var stones := int(round(float(s.content.item(item_id).price) * count * float(rules.reward_scale)))
	# One near the player asks for what they truly lack (a pill for 筑基, a 天材地宝), or something for a
	# wound; the thanks come out of their own purse.
	if is_near(s, person_id):
		var state := life_state(s, person_id)
		var want := str(state.need)
		if want.is_empty() and int(state.hurt_until) > int(s.world.day):
			want = str(Lives.rules(s.content).near.heal_item)
		if not want.is_empty():
			item_id = want
			count = 1
		stones = mini(int(round(float(s.content.item(item_id).price) * count * float(rules.reward_scale))), int(state.stones))
	return {"item": item_id, "count": count, "stones": stones, "period": period}

## Whether an acquaintance's request is waiting for an answer.
static func request_open(s, person_id: String) -> bool:
	var request := request_of(s, person_id)
	if request.is_empty():
		return false
	var answered := int(s.world.people.get(person_id, NO_RECORD).get("last", {}).get("help", -1))
	return answered < 0 or answered / int(s.content.rules.requests.period_days) != int(request.period)

## Everything the player could do with a person here: {"id", "label", "available", "reason"}.
## `gifts` false leaves out whether there is anything to give (counting over the whole bag), for those who only ask
## after errands, about everyone in a place at once.
static func npc_options(s, person_id: String, gifts: bool = true) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var someone: Dictionary = person(s, person_id)
	if someone.attitude != "hostile" and not someone.get("talk", []).is_empty():
		options.append({"id": "talk", "label": "交谈", "cooldown_days": TALK_COOLDOWN_DAYS})
	if someone.attitude != "hostile" and int(someone.get("gift_favor", 0)) > 0:
		options.append({"id": "gift", "label": "赠礼（情分 %d · 按价值长好感）" % s.Rapport.bond(s, person_id), "cooldown_days": TALK_COOLDOWN_DAYS})
	# 探查 and 交易 (rapport.gd): with generated people, once met.
	if someone.attitude != "hostile" and is_generated(s, person_id) and bool(s.world.people.get(person_id, NO_RECORD).get("met", false)):
		if not s.Rapport.seen(s, person_id):
			options.append({"id": "inspect", "label": "探查（比神识，约 %d 成把握）" % int(round(s.Rapport.inspect_chance(s, person_id) * 10.0)), "cooldown_days": int(s.Rapport.data(s).inspect.cooldown_days)})
		if favor(s, person_id) >= int(s.Rapport.data(s).trade.favor):
			options.append({"id": "trade", "label": "与之交易"})
		# 威胁 and 劫杀 (renown.gd): never one's own people.
		if s.Renown.target_block(s, person_id).is_empty():
			options.append({"id": "threaten", "label": "威胁（约 %d 成把握，逼其交出随身之物，名声变坏）" % int(round(s.Renown.threaten_chance(s, person_id) * 10.0)), "cooldown_days": int(s.Renown.data(s).threaten.cooldown_days)})
			options.append({"id": "rob", "label": "劫杀（死斗：夺其所有，名声大坏）"})
	# 秘术 (spells.gd): a 化神 person, asked by a 化神.
	if int(s.player.realm) >= s.content.realms.size() - 1 and is_generated(s, person_id) and is_near(s, person_id) and int(life_state(s, person_id).realm) >= s.content.realms.size() - 1:
		options.append({"id": "spell_ask", "label": "请教仙术（%d 日）" % int(s.Spells.data(s).secret.days)})
	if request_open(s, person_id):
		var request := request_of(s, person_id)
		options.append({"id": "help", "label": "相助：送上%s×%d（好感 +%d，酬谢 %d 灵石）" % [s.content.item(request.item).name, int(request.count), int(s.content.rules.requests.favor), int(request.stones)], "conditions": [{"item_at_least": [request.item, int(request.count)]}]})
	options.append_array(Bonds.options(s, person_id))
	for interaction: Dictionary in someone.get("interactions", []):
		options.append(interaction)
	var result: Array[Dictionary] = []
	var here: bool = npc_location(s, person_id) == str(s.player.get("location", ""))
	var last: Dictionary = s.world.people.get(person_id, NO_RECORD).get("last", {})
	var blocked: String = s.blocked()
	for option: Dictionary in options:
		# Interactions repeat unless marked "once"; "cooldown_days" spaces repeats out.
		var reason := ""
		if not blocked.is_empty():
			reason = blocked
		elif not here:
			reason = "此人不在这里。"
		elif bool(option.get("once", false)) and last.has(option.id):
			reason = "此事已了。"
		elif last.has(option.id) and int(s.world.day) < int(last[option.id]) + int(option.get("cooldown_days", 0)):
			reason = "%s后再来。" % Calendar.duration_text(int(last[option.id]) + int(option.cooldown_days) - int(s.world.day))
		elif str(option.id) == "gift" and gifts and s.Rapport.giftable(s).is_empty():
			reason = "没有可赠之物，交付预留的东西会保留。"
		elif not _monthly_block(s, someone, option, last).is_empty():
			reason = _monthly_block(s, someone, option, last)
		elif not Events.all_met(s, option.get("conditions", [])):
			reason = "条件不足。"
		elif _duels(option) and not forbidden(s, "duel").is_empty():
			reason = forbidden(s, "duel")
		elif str(option.id) == "spell_ask":
			reason = s.Spells.person_block(s, person_id)
		elif str(option.id) == "companion":
			reason = s.Courtship.confess_block(s, person_id)
		else:
			reason = Bonds.option_block(s, person_id, str(option.id))
		result.append({"id": option.id, "label": option.label, "available": reason.is_empty(), "reason": reason, "conditions": option.get("conditions", [])})
	return result

## Related purchase options share one calendar-month stock, including in old saves.
static func _monthly_block(s, someone: Dictionary, option: Dictionary, last: Dictionary) -> String:
	var group := str(option.get("monthly_stock", ""))
	if group.is_empty():
		return ""
	var month := int(s.world.day) / 30
	for other: Dictionary in someone.get("interactions", []):
		if str(other.get("monthly_stock", "")) == group and last.has(other.id) and int(last[other.id]) / 30 == month:
			return "本月这一份已售出，下月再来。"
	return ""

## Whether an option comes to blows (a spar, a duel).
static func _duels(option: Dictionary) -> bool:
	return str(option.id) in ["invite_spar", "rob"] or option.get("effects", []).any(func(effect: Dictionary) -> bool: return effect.has("spar") or effect.has("battle"))

## The local rule against `what` where the player stands (data/world.json location `rules`), or "".
static func forbidden(s, what: String) -> String:
	for rule: Dictionary in s.content.locations.get(str(s.player.location), {}).get("rules", []):
		if rule.forbid == what:
			return str(rule.text)
	return ""

static func interact(s, person_id: String, option_id: String) -> String:
	if not is_person(s, person_id) or person(s, person_id).is_empty():
		return "未知人物。"
	var chosen: Dictionary = {}
	for option: Dictionary in npc_options(s, person_id):
		if option.id == option_id:
			chosen = option
	if chosen.is_empty():
		return "没有这个选项。"
	if not chosen.available:
		return chosen.reason
	var someone: Dictionary = person(s, person_id)
	mark_met(s, person_id)
	# 论道 is chosen and played on its own page (debate_view.gd), and 表白 answered on its own
	# (confess_view.gd); nothing is done or counted here.
	if option_id in ["debate", "companion"]:
		return ""
	var progress := Events.person(s, person_id)
	var again: bool = progress.last.has(option_id)
	progress.last[option_id] = int(s.world.day)
	if option_id == "inspect":
		return s.Rapport.inspect(s, person_id)
	if option_id == "trade":
		# The trading table opens on the page (trade_view.gd); nothing changes hands here.
		return ""
	if option_id == "threaten":
		return s.Renown.threaten(s, person_id)
	if option_id == "spell_ask":
		return s.Spells.ask(s, person_id)
	if option_id == "rob":
		return s.Renown.rob(s, person_id)
	if option_id in ["consult", "teach", "invite_spar", "invite_help", "companion", "disciple", "instruct", "sworn", "debate"]:
		return Bonds.interact(s, person_id, option_id)
	var text := ""
	match option_id:
		"talk":
			var lines: Array = someone.talk
			for variant: Dictionary in someone.get("talk_variants", []):
				if Events.all_met(s, variant.get("conditions", [])):
					lines = variant.lines
					break
			text = s.log_event("talk", {"npc": person_id, "line": int(progress.talks) % lines.size(), "spoken": str(lines[int(progress.talks) % lines.size()])})
			progress.talks = int(progress.talks) + 1
			Events.apply(s, [{"relation": [person_id, int(someone.get("talk_favor", 0))]}])
		# The quick gift: the cheapest herb to spare, else the cheapest thing (rapport.gd for any other).
		"gift":
			var herb: String = s.Inventory.gift_herb(s)
			var offered: String = herb if not herb.is_empty() else s.Rapport.giftable(s)[0]
			return s.Rapport.grant(s, person_id, offered)
		"help":
			var request := request_of(s, person_id)
			var rules: Dictionary = s.content.rules.requests
			s.Inventory.remove_family(s, request.item, int(request.count))
			s.player.stones += int(request.stones)
			spend_of(s, person_id, int(request.stones))
			give_to(s, person_id, str(request.item), int(request.count))
			Events.apply(s, [{"relation": [person_id, int(rules.favor)]}, {"mind": int(rules.mind)}])
			s.record_deed("help")
			s.Renown.deed(s, "help")
			text = s.log_event("help", {"npc": person_id, "loot": "%s:%d" % [request.item, int(request.count)], "favor": int(rules.favor), "stones": int(request.stones)})
		_:
			var record := {"npc": person_id, "interaction": option_id}
			for interaction: Dictionary in someone.interactions:
				if interaction.id == option_id:
					# Told in its own words the first time, afterwards in one after another of its `ways`.
					if interaction.has("ways"):
						var of := person_id + "|" + option_id
						record["way"] = Events.way(s, interaction, Events.times_told(s, of) + 2) if again else 0
						if again:
							Events.tell(s, of)
					s.acting_npc = person_id
					Events.apply(s, interaction.get("effects", []))
					s.acting_npc = ""
					if not s.battle.is_empty():
						s.battle.npc = person_id
			# One told as a scene is told there, line by line, and ends by its choices (events.gd).
			var staged := str(_interaction(someone, option_id).get("scene", ""))
			text = s.log_event("npc", record) if staged.is_empty() else Events.start(s, staged)
	return s.conclude(text)

static func _interaction(someone: Dictionary, id: String) -> Dictionary:
	for interaction: Dictionary in someone.get("interactions", []):
		if interaction.id == id:
			return interaction
	return {}

# --- Lives: what generated people make of their lives (batch 3) ---------------------------------
# world.lives: {"origin": the day the lives' rules took over (a new world's first day, or the day a
# journey from before them was loaded), "year": the last year whose near people were decided (-1 before
# any), "near": {id: true}, "people": {id: state}} — a state for each life ever near, kept after they
# leave so a projection goes on from it.

static func _origin(s) -> int:
	return int(s.world.lives.origin)

static func life_state(s, person_id: String) -> Dictionary:
	return s.world.lives.people.get(person_id, NO_RECORD)

static func is_near(s, person_id: String) -> bool:
	return s.world.lives.near.has(person_id)

## The projection of a life not near: from its saved state if it has one, else from its start.
static func projection(s, life: Dictionary) -> Dictionary:
	if s._projections.has(life.id):
		return s._projections[life.id]
	var state := life_state(s, life.id)
	var from: Dictionary = Lives.start(s.content, life, _origin(s)) if state.is_empty() else {"day": int(state.day), "realm": int(state.realm), "xp": int(state.xp), "lessons": int(state.lessons), "reached": Lives.deity_day(s.content, state.steps) if Lives.deity_day(s.content, state.steps) >= 0 else int(state.day)}
	var result := Lives.project(s.content, int(s.world.seed), life, from, _shaped(s), _origin(s))
	s._projections[life.id] = result
	return result

## The day a life ends: a near (or fallen) state's, else its projection's.
static func death_of(s, life: Dictionary) -> int:
	var state := life_state(s, life.id)
	if not state.is_empty() and (int(state.died) >= 0 or is_near(s, life.id)):
		return Lives.near_death(s.content, int(s.world.seed), life, state, _shaped(s), _origin(s))
	return int(projection(s, life).death)

## Age, realm, xp and stage of a generated life on `day`.
static func life_standing(s, life: Dictionary, day: int) -> Dictionary:
	var state := life_state(s, life.id)
	var held: Dictionary
	if not state.is_empty() and (is_near(s, life.id) or int(state.died) >= 0):
		held = {"realm": int(state.realm), "xp": int(state.xp)}
	else:
		held = Lives.at(s.content, life, projection(s, life), day)
	return {"age": (day - int(life.birth)) / Calendar.DAYS_PER_YEAR, "realm": int(held.realm), "xp": int(held.xp), "stage": s.content.stage_index(int(held.realm), int(held.xp))}

## The breakthroughs of a generated life up to today: [[day, realm], ...].
static func milestones(s, person_id: String) -> Array:
	var life := life_by_id(s, person_id)
	var state := life_state(s, person_id)
	var day := int(s.world.day)
	if not state.is_empty() and (is_near(s, person_id) or int(state.died) >= 0):
		return state.steps.duplicate(true)
	var earlier: Array = [] if state.is_empty() else state.steps.duplicate(true)
	return earlier + Lives.milestones(projection(s, life), day)

## What a near person is doing and until when: {"doing", "name", "until"}, or {} for anyone else.
static func doing_of(s, person_id: String) -> Dictionary:
	if not is_generated(s, person_id) or not is_near(s, person_id):
		return {}
	_settle(s, life_by_id(s, person_id), int(s.world.day))
	var state := life_state(s, person_id)
	if str(state.doing).is_empty():
		return {}
	var name := str(Lives.rules(s.content).near.actions[state.doing].name)
	# Out looking for what they lack, said as such.
	if str(state.doing) == "trade" and not str(state.need).is_empty():
		name = "四处寻访" + str(s.content.item(str(state.need)).get("name", ""))
	return {"doing": str(state.doing), "name": name, "until": int(state.until)}

## Settles a near person through `day`; the day they die is worked out again when it may have moved.
static func _settle(s, life: Dictionary, day: int) -> void:
	var state: Dictionary = s.world.lives.people[life.id]
	# Still at what they are doing: nothing to settle (the common case, asked often).
	if int(state.until) > day and not str(state.doing).is_empty():
		return
	var realm := int(state.realm)
	var died := int(state.died)
	var until := int(state.until)
	var sales: Array = []
	Lives.settle(s.content, int(s.world.seed), life, state, day, int(s.world.lives.year), _shaped(s), _origin(s), sales)
	# What they sold and bought moves the market (market.gd).
	s.Market.npc_sales(s, life, sales)
	if int(state.until) != until or int(state.realm) != realm or str(state.doing).is_empty():
		s._views.erase(life.id)
		_queue(s, life.id)
	if int(state.realm) != realm or int(state.died) != died:
		_refresh_death(s, life)

## Files a near person under the day their action ends, so only those due are settled as time passes.
static func _queue(s, person_id: String) -> void:
	var state: Dictionary = s.world.lives.people[person_id]
	if int(state.died) >= 0 or int(s._lives_next) < 0:
		return
	# Doing something: due when it ends; between two things (a choice waiting for its day): that day.
	# Nothing is due on or after the day they die.
	var until := int(state.until) if not str(state.doing).is_empty() else int(state.day)
	if until >= int(life_by_id(s, person_id).death):
		return
	# A choice waiting for a year whose near people are not yet decided waits for that decision, which
	# files everyone near again (time may stop on a year's first day before it is taken).
	if str(state.doing).is_empty() and Calendar.year(until) > int(s.world.lives.year):
		return
	if not s._lives_due.has(until):
		s._lives_due[until] = []
	s._lives_due[until].append(person_id)
	s._lives_next = mini(int(s._lives_next), until)

## A life's end moved: the seat's later lives are born again after it, and what was built on them goes.
static func _refresh_death(s, life: Dictionary) -> void:
	s._projections.erase(life.id)
	var death := death_of(s, life)
	if death == int(life.death):
		return
	life.death = death
	var lives: Array = s._lives.get(int(life.seat), [])
	var keep := int(life.generation) + 1
	for later: Dictionary in lives.slice(keep):
		s._life_ids.erase(later.id)
		s._views.erase(later.id)
		s._projections.erase(later.id)
	if lives.size() > keep:
		lives.resize(keep)
	s._views.erase(life.id)
	# The indexes of who is where look at this seat again by then (sooner than needed, when it moved
	# later); nothing else in them changes.
	for cached: Dictionary in s._index_cache:
		cached.until = mini(int(cached.until), death)
		var entry: Dictionary = cached.seats.get(int(life.seat), {})
		if not entry.is_empty():
			entry.until = mini(int(entry.until), death)
	obituaries_changed(s)

## When who is near is next decided: at once in a world not yet decided, else at the next year's start.
static func lives_due(s, from_day: int) -> int:
	var year := int(s.world.lives.year)
	return from_day if year < 0 else Calendar.to_day(year + 1, 1, 1)

## Whether anything ever passed between the player and someone (talked, given, traded, helped), beyond
## having been in the same place.
static func dealt_with(s, person_id: String) -> bool:
	var progress: Dictionary = s.world.people.get(person_id, NO_RECORD)
	return int(progress.get("relation", 0)) != 0 or not progress.get("last", NO_RECORD).is_empty() or str(s.world.get("companion", "")) == person_id or person_id in s.world.get("sworn", [])

## Who is near this year: those the player has had dealings with (talked, given, traded, helped — not
## only seen), the player's 道侣, 结义 and 弟子, and those who live where the player is.
static func _near_now(s) -> Dictionary:
	var day := int(s.world.day)
	var here := str(s.player.get("location", ""))
	var ids: Array = []
	for person_id: String in s.world.people:
		var progress: Dictionary = s.world.people[person_id]
		if person_id.begins_with("g:") and not bool(progress.get("mourned", false)) and (int(progress.get("relation", 0)) != 0 or not progress.get("last", NO_RECORD).is_empty()):
			ids.append(person_id)
	for person_id: String in _people_on(s, day).get(here, []):
		if is_generated(s, person_id) and str(life_by_id(s, person_id).get("home", "")) == here:
			ids.append(person_id)
	ids.append(str(s.world.get("companion", "")))
	ids.append_array(s.world.get("sworn", []))
	ids.append_array(s.world.get("disciples", []))
	var result := {}
	for person_id: Variant in ids:
		if not person_id is String or result.has(person_id) or not is_generated(s, person_id):
			continue
		var life := life_by_id(s, person_id)
		if int(life.appear) <= day and day < int(life.death):
			result[person_id] = true
	return result

## The year's start (or a world's first decision): everyone near is brought to today under the old list,
## then the list is drawn again; those leaving end what they are doing and go on by projection from where
## they stand, those coming are taken up from where their projection puts them, and those staying carry
## on.
static func lives_year(s) -> Array[String]:
	var day := int(s.world.day)
	for person_id: String in s.world.lives.near.keys():
		_settle(s, life_by_id(s, person_id), day)
	var before: Dictionary = s.world.lives.near
	var after := _near_now(s)
	s.world.lives.year = Calendar.year(day)
	s.world.lives.near = after
	for person_id: String in before:
		if not after.has(person_id):
			var life := life_by_id(s, person_id)
			var sales: Array = []
			Lives.cut(s.content, int(s.world.seed), life, s.world.lives.people[person_id], day, _shaped(s), sales)
			s.Market.npc_sales(s, life, sales)
			s.world.lives.people[person_id].gift = {}
			_refresh_death(s, life)
	for person_id: String in after:
		if before.has(person_id):
			continue
		var life := life_by_id(s, person_id)
		_take_up(s, life, day)
		_refresh_death(s, life)
		_settle(s, life, day)
	s._lives_next = -1
	return lives_catch_up(s)

## After time passes: the near people whose action has ended are settled, and a death found among
## acquaintances is told at once, so a long stay and many short ones mourn the same people.
static func lives_catch_up(s) -> Array[String]:
	var messages: Array[String] = []
	var day := int(s.world.day)
	# After a load (or a new list) everyone near is filed again.
	if int(s._lives_next) < 0:
		s._lives_due = {}
		s._lives_gifted = {}
		s._lives_next = 2147483647
		for person_id: String in s.world.lives.near:
			_queue(s, person_id)
			if not s.world.lives.people[person_id].get("gift", NO_RECORD).is_empty():
				s._lives_gifted[person_id] = true
	while int(s._lives_next) <= day:
		var due_day := int(s._lives_next)
		var ids: Array = s._lives_due.get(due_day, [])
		s._lives_due.erase(due_day)
		for person_id: String in ids:
			# Filed again since (settled early when looked at), or no longer near: passed over here.
			if not is_near(s, person_id):
				continue
			var state: Dictionary = s.world.lives.people[person_id]
			if (int(state.until) == due_day and not str(state.doing).is_empty()) or (int(state.day) == due_day and str(state.doing).is_empty()):
				_settle(s, life_by_id(s, person_id), day)
		s._lives_next = 2147483647
		for filed: int in s._lives_due:
			s._lives_next = mini(int(s._lives_next), filed)
	messages.append_array(_report_gifts(s))
	s.Market.tidy(s)
	while true:
		var due := next_obituary(s, day)
		if due.is_empty() or int(due.day) > day:
			break
		var told: Dictionary = Events.fire(s, {"kind": "obituary", "event": str(due.id), "day": day})
		if not str(told.message).is_empty():
			messages.append(told.message)
	return messages

## Whether a generated person has died by today (a near one settled first, since their doing may have
## moved the day).
static func confirm_death(s, person_id: String) -> bool:
	var life := life_by_id(s, person_id)
	if is_near(s, person_id):
		_settle(s, life, int(s.world.day))
	return int(life.death) <= int(s.world.day)

## Takes a life up near on `day`: from where its projection (going on from any earlier state) puts it.
static func _take_up(s, life: Dictionary, day: int) -> void:
	var at := Lives.at(s.content, life, projection(s, life), day)
	var steps: Array = []
	var held := life_state(s, life.id)
	if not held.is_empty():
		steps = held.steps.duplicate(true)
	steps.append_array(Lives.milestones(projection(s, life), day))
	var state := Lives.taken_up(s.content, int(s.world.seed), life, at, day, steps)
	if not held.is_empty():
		state.gear = held.get("gear", {}).duplicate()
	s.world.lives.people[life.id] = state

## Brings a living generated person near at once, the player having just handed them something or taken
## it, so it counts from today. False for anyone it cannot (handwritten, gone or not yet come).
static func bring_near(s, person_id: String) -> bool:
	if not is_generated(s, person_id):
		return false
	var life := life_by_id(s, person_id)
	var day := int(s.world.day)
	if day < int(life.appear) or day >= int(life.death):
		return false
	# A world not yet decided (its first day) decides who is near first, as its first span would.
	if int(s.world.lives.year) < 0:
		lives_year(s)
	if not is_near(s, person_id):
		_take_up(s, life, day)
		s.world.lives.near[person_id] = true
		_refresh_death(s, life)
		s._lives_next = -1
	_settle(s, life, day)
	return true

## What the player hands someone goes into their bag: herbs to their herbs, a 宝物 better than the one
## they wear onto them, anything else among their things. What they lack ends a search or an errand
## under way and is used soon; how it went comes back by 传音 (lives_catch_up).
static func give_to(s, person_id: String, item_id: String, count: int) -> void:
	var item: Dictionary = s.content.item(item_id)
	if item.is_empty() or count < 1 or not bring_near(s, person_id):
		return
	var state: Dictionary = s.world.lives.people[person_id]
	if str(item.get("category", "")) == "herb":
		state.herbs = int(state.herbs) + count
	elif str(item.get("category", "")) == "equipment":
		_wear(s, person_id, item_id)
		return
	else:
		state.items[item_id] = int(state.items.get(item_id, 0)) + count
	if item_id != str(state.need):
		return
	state.gift = {"item": item_id, "realm": int(state.realm), "lessons": int(state.lessons)}
	s._lives_gifted[person_id] = true
	var day := Lives.month_start(int(s.world.day))
	if str(state.doing) in ["trade", "gather", "alchemy", "commission", "discuss", "mijing"] and int(state.until) > day:
		var realm := int(state.realm)
		var sales: Array = []
		Lives.cut(s.content, int(s.world.seed), life_by_id(s, person_id), state, day, _shaped(s), sales)
		s.Market.npc_sales(s, life_by_id(s, person_id), sales)
		_queue(s, person_id)
		if int(state.realm) != realm or int(state.died) >= 0:
			_refresh_death(s, life_by_id(s, person_id))

## Puts on a 宝物 when it is better (a higher tier) than what they wear in its slot.
static func _wear(s, person_id: String, item_id: String) -> void:
	var piece: Dictionary = s.content.equipment(item_id)
	var slot := str(piece.get("slot", ""))
	if slot.is_empty():
		return
	var worn := str(person(s, person_id).loadout.get("equipment", {}).get(slot, ""))
	if not worn.is_empty() and int(s.content.equipment(worn).get("tier", 0)) >= int(piece.tier):
		return
	s.world.lives.people[person_id].gear[slot] = item_id
	s._views.erase(person_id)

## What a near person can pay: the stones they hold.
static func purse_of(s, person_id: String) -> int:
	return int(life_state(s, person_id).get("stones", 0)) if is_near(s, person_id) else -1

static func spend_of(s, person_id: String, stones: int) -> void:
	if is_near(s, person_id):
		var state: Dictionary = s.world.lives.people[person_id]
		state.stones = maxi(0, int(state.stones) - stones)

## Their things, dearest first: [{"item", "count", "worth"}], the 宝物 they wear among them.
static func belongings(s, person_id: String) -> Array:
	if not is_near(s, person_id):
		return []
	var state: Dictionary = s.world.lives.people[person_id]
	var result: Array = []
	for item_id: String in state.items:
		result.append({"item": item_id, "count": int(state.items[item_id]), "worth": int(s.content.item(item_id).get("price", 0))})
	for slot: String in state.gear:
		result.append({"item": str(state.gear[slot]), "count": 1, "worth": int(s.content.item(str(state.gear[slot])).get("price", 0)), "slot": slot})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.worth) > int(b.worth) or (int(a.worth) == int(b.worth) and str(a.item) < str(b.item)))
	return result

## Takes one of their things away (威胁, 劫杀).
static func take_from(s, person_id: String, good: Dictionary) -> void:
	var state: Dictionary = s.world.lives.people[person_id]
	if good.has("slot"):
		state.gear.erase(str(good.slot))
		s._views.erase(person_id)
		return
	var left := int(state.items.get(str(good.item), 0)) - 1
	if left > 0:
		state.items[str(good.item)] = left
	else:
		state.items.erase(str(good.item))

## A gift used, found after time passes: how it went comes back by 传音 (a death has its own word).
static func _report_gifts(s) -> Array[String]:
	var texts: Array[String] = []
	for person_id: String in s._lives_gifted.keys():
		var state := life_state(s, person_id)
		var gift: Dictionary = state.get("gift", {})
		if gift.is_empty():
			s._lives_gifted.erase(person_id)
			continue
		if int(state.died) >= 0:
			state.gift = {}
			s._lives_gifted.erase(person_id)
			continue
		if int(state.items.get(str(gift.item), 0)) > 0:
			continue
		var kind := ""
		if int(state.realm) > int(gift.realm):
			kind = "bond:used_rose"
		elif int(state.lessons) > int(gift.lessons):
			kind = "bond:used_failed"
		state.gift = {}
		s._lives_gifted.erase(person_id)
		if not kind.is_empty():
			texts.append(s.Storylines.send_letter(s, person_id, {"kind": kind, "item": str(gift.item), "realm_name": str(s.content.realm(int(state.realm) + (0 if kind == "bond:used_rose" else 1)).name)}))
	return texts

# --- What a death leaves, and the news after a retreat (batch 3) ---------------------------------

## How a generated person died: "age", "accident", "breakthrough", "mijing" or "slain". An accident is not
## told apart in what is worked out or saved: it is the "age" that came on the accident's day.
static func cause_of(s, person_id: String) -> String:
	var cause := _cause_kept(s, person_id)
	if cause == "age":
		var life := life_by_id(s, person_id)
		var accident := int(Lives.traits(s.content, int(s.world.seed), life, _shaped(s)).accident)
		if accident >= 0 and int(life.death) == accident:
			return "accident"
	return cause

static func _cause_kept(s, person_id: String) -> String:
	var life := life_by_id(s, person_id)
	var state := life_state(s, person_id)
	if not state.is_empty() and int(state.died) >= 0:
		return str(state.cause)
	if not state.is_empty() and is_near(s, person_id):
		return Lives.near_cause(s.content, int(s.world.seed), life, state, _shaped(s), _origin(s))
	return str(projection(s, life).cause)

## The words for a cause (data `lives.legacy.causes`).
static func cause_text(s, cause: String) -> String:
	return str(Lives.rules(s.content).legacy.causes.get(cause, Lives.rules(s.content).legacy.causes.age))

## What a death leaves (data `lives.legacy`): a friend close enough (`keepsake_favor`) is sent their
## dearest thing; the seat's next holder may be their junior (`heir_chance`, drawn), who carries on part
## of the favor (`heir_share`) — or, when the player killed them, a grudge (`grudge`).
static func legacy(s, person_id: String) -> Array[String]:
	var texts: Array[String] = []
	var rules: Dictionary = Lives.rules(s.content).legacy
	var life := life_by_id(s, person_id)
	var slain := cause_of(s, person_id) == "slain"
	var close := favor(s, person_id)
	if not slain and close >= int(rules.keepsake_favor):
		var keepsake := ""
		var owned := belongings(s, person_id)
		if not owned.is_empty():
			keepsake = str(owned[0].item)
		else:
			var wares: Array = s.Rapport.goods(s, person_id)
			wares.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.price) > int(b.price) or (int(a.price) == int(b.price) and str(a.item) < str(b.item)))
			if not wares.is_empty():
				keepsake = str(wares[0].item)
		if not keepsake.is_empty():
			s.add_item(keepsake, 1)
			texts.append(s.log_event("keepsake", {"npc": person_id, "item": keepsake}))
	if close == 0 and not slain:
		return texts
	var heir: Dictionary = seat_lives(s, int(life.seat), -1, int(life.generation) + 1)[int(life.generation) + 1]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.seed), heir.id, "heir"])
	if rng.randf() >= float(rules.heir_chance):
		return texts
	var record: Dictionary = Events.person(s, heir.id)
	if slain:
		record.relation = int(record.get("relation", 0)) + int(rules.grudge)
		texts.append(s.log_event("heir_grudge", {"npc": person_id, "heir_name": str(heir.name)}))
	elif close > 0:
		var share := int(round(float(close) * float(rules.heir_share)))
		record.relation = int(record.get("relation", 0)) + share
		texts.append(s.log_event("heir", {"npc": person_id, "heir_name": str(heir.name), "favor": share}))
	return texts

## 劫杀: the person falls by the player's hand — dead, mourned already (no word comes of it), and what
## their death leaves follows.
static func slay(s, person_id: String) -> Array[String]:
	if not bring_near(s, person_id):
		return []
	var state: Dictionary = s.world.lives.people[person_id]
	state.died = int(s.world.day)
	state.cause = "slain"
	state.memory = "死于你手"
	state.doing = ""
	Events.person(s, person_id).mourned = true
	_refresh_death(s, life_by_id(s, person_id))
	obituaries_changed(s)
	return legacy(s, person_id)

## Before a retreat: the people the player has most to do with (by favor, `brief.watch` of them), as they
## stand, so what changed can be told on coming out.
static func brief_watch(s) -> Dictionary:
	var rules: Dictionary = Lives.rules(s.content).brief
	var day := int(s.world.day)
	var ids: Array = s.world.lives.near.keys().filter(func(person_id: String) -> bool:
		return bool(s.world.people.get(person_id, NO_RECORD).get("met", false)) and favor(s, person_id) > 0)
	ids.sort_custom(func(a: String, b: String) -> bool: return favor(s, a) > favor(s, b) or (favor(s, a) == favor(s, b) and a < b))
	var watched := {}
	for person_id: String in ids.slice(0, int(rules.watch)):
		var life := life_by_id(s, person_id)
		_settle(s, life, day)
		var state: Dictionary = s.world.lives.people[person_id]
		watched[person_id] = {"realm": int(state.realm), "lessons": int(state.lessons), "dead": int(life.death) <= day, "memory": str(state.memory), "gift": str(state.get("gift", NO_RECORD).get("item", "")), "hurt": int(state.hurt_until) > day}
	return watched

## After a retreat: what became of those watched, up to `brief.most`, each with why ("" when nothing did).
static func brief(s, watched: Dictionary) -> String:
	var rules: Dictionary = Lives.rules(s.content).brief
	var day := int(s.world.day)
	var news: Array[String] = []
	for person_id: String in watched:
		if news.size() >= int(rules.most):
			break
		var before: Dictionary = watched[person_id]
		var life := life_by_id(s, person_id)
		var state := life_state(s, person_id)
		if is_near(s, person_id):
			_settle(s, life, day)
		var name := str(person(s, person_id).name)
		if int(life.death) <= day:
			if not bool(before.dead):
				news.append("%s已故（%s）" % [name, cause_text(s, cause_of(s, person_id))])
			continue
		if state.is_empty():
			continue
		var gift := str(before.gift)
		var used := not gift.is_empty() and int(state.items.get(gift, 0)) == 0
		if int(state.realm) > int(before.realm):
			var why := "用了你送的%s" % s.content.item(gift).name if used else "闭关有成"
			news.append("%s突破%s（%s）" % [name, s.content.realm(int(state.realm)).name, why])
		elif int(state.lessons) > int(before.lessons):
			var why := "用了你送的%s也未成" % s.content.item(gift).name if used else "火候未到"
			news.append("%s冲关失利，正在养伤（%s）" % [name, why])
		elif str(state.memory) != str(before.memory) and str(state.memory) in ["秘境负伤", "秘境得宝"]:
			news.append("%s%s" % [name, "探秘境负了伤" if str(state.memory) == "秘境负伤" else "在秘境里得了宝物"])
	if news.is_empty():
		return ""
	return s.log_event("retreat_brief", {"news": "；".join(news)})

extends RefCounted
const Sources = preload("res://scripts/core/sources.gd")
const Cultivation = preload("res://scripts/core/cultivation.gd")
## Commission boards. Operates on a Session.
## Boards post a few offers per period (deterministic per world, board and period). Accepted ones live
## in player.quests with a deadline; world.quests_taken keeps an offer from being posted twice.
## Kinds: deliver items, hunt beasts, (on the sect's board) patrol a place and report back, and 悬赏 an
## outlaw by name (`wanted`: found where they hide, feuds.gd; sometimes the poster lied).
## A kind may wait for a realm (`min_realm`: the 魔修 for 金丹 disciples).
## A sect's own board (`affiliation`: data/sect.json `board`) also pays contribution (`contribution`
## per count), and only its disciples read it; a 客卿's board (guest_<sect>) is for its guests.
## A branch of 天南散修盟 keeps a board of its own (`league`) beside the city's: its offers show among the
## city board's to members only, pay 声望 (`standing` per count, league.gd) and are handed in there.

static func board_here(s) -> String:
	if not s.available_here("commissions"):
		return ""
	for board: String in s.content.commission_data.boards:
		var posted: Dictionary = s.content.commission_data.boards[board]
		if posted.location != s.player.location:
			continue
		if posted.has("affiliation") and str(posted.affiliation) != s.affiliation():
			continue
		if board.begins_with("guest_") and not s.Guest.is_guest(s, board.trim_prefix("guest_")):
			continue
		if posted.has("league"):
			continue
		return board
	return ""

## The 天南散修盟 board of the branch here when the player is a member, or "".
static func league_board(s) -> String:
	if not s.League.member(s):
		return ""
	for board: String in s.content.commission_data.boards:
		var posted: Dictionary = s.content.commission_data.boards[board]
		if posted.has("league") and posted.location == s.player.location:
			return board
	return ""

## Whether commissions of `board` are read and handed in here: the board here, or the branch's beside it.
static func readable(s, board: String) -> bool:
	var here := board_here(s)
	return not here.is_empty() and (board == here or board == league_board(s))

static func offers(s, board: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var data: Dictionary = s.content.commission_data
	var period := int(s.world.day) / int(data.period_days)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.get("seed", 0)), "commission", board, period])
	var kinds: Array = data.templates.keys().filter(func(kind: String) -> bool: return board in data.templates[kind].boards and int(s.player.realm) >= int(data.templates[kind].get("min_realm", 0)) and not data.templates[kind].has("years") and not board.begins_with("guest_"))
	kinds.sort()
	var total := 0
	for kind: String in kinds:
		total += int(data.templates[kind].weight)
	var picks: Array[String] = []
	# A 客卿's board posts nothing of its own; its 差遣 come by summons (guest.gd).
	for index: int in (int(data.boards[board].get("offers", data.offers)) if total > 0 else 0):
		var roll := rng.randi_range(1, total)
		var kind: String = kinds[0]
		for candidate: String in kinds:
			roll -= int(data.templates[candidate].weight)
			if roll <= 0:
				kind = candidate
				break
		picks.append(kind)
	# A season's 历练帖 (`years`: [first, every], the whole of that year) are posted besides, one of each.
	var seasonal: Array = data.templates.keys().filter(func(kind: String) -> bool: return board in data.templates[kind].boards and int(s.player.realm) >= int(data.templates[kind].get("min_realm", 0)) and in_season(s, data.templates[kind]))
	seasonal.sort()
	picks.append_array(seasonal)
	for index: int in picks.size():
		var offer := make_offer(s, picks[index], board, "%s:%d:%d" % [board, period, index], rng)
		if offer.is_empty():
			continue
		if not s.world.quests_taken.has(offer.key):
			result.append(offer)
	# A member reads the branch's 青灯簿 beside the city's board.
	var league := league_board(s)
	if not league.is_empty() and board == board_here(s) and not data.boards[board].has("affiliation"):
		result.append_array(offers(s, league))
	return result

## One offer of `kind` on `board` under `key`, drawn from `rng`; {} when the board's region has no
## outlaw for it.
static func make_offer(s, kind: String, board: String, key: String, rng: RandomNumberGenerator) -> Dictionary:
	var data: Dictionary = s.content.commission_data
	var template: Dictionary = data.templates[kind]
	var offer := {"key": key, "kind": kind, "board": board, "count": rng.randi_range(int(template.count[0]), int(template.count[1])), "days": int(template.days)}
	if bool(template.get("lilian", false)):
		offer.season = s.Calendar.year(int(s.world.day))
	if template.has("wanted"):
		# 悬赏: an outlaw of the board's region the player's realm can take, hiding at one of its places.
		var region: String = s.content.region_of(str(data.boards[board].location))
		var fitting: Array = template.wanted.filter(func(entry: Dictionary) -> bool: return int(entry.min_realm) <= int(s.player.realm) and entry.places.any(func(place: String) -> bool: return s.content.region_of(place) == region))
		if fitting.is_empty():
			return {}
		var entry: Dictionary = fitting[rng.randi_range(0, fitting.size() - 1)]
		var places: Array = entry.places.filter(func(place: String) -> bool: return s.content.region_of(place) == region)
		var enemy: Dictionary = s.content.enemies[str(entry.enemy)]
		offer.wanted = {"name": s.Feuds.outlaw_name(s, rng), "enemy": str(entry.enemy), "place": str(places[rng.randi_range(0, places.size() - 1)]), "twist": rng.randf() < float(template.twist)}
		offer.reward = {"stones": int(enemy.reward_stones) * int(template.reward_scale), "xp": int(enemy.reward_xp) * 2}
	elif template.has("items"):
		# Never goods the player could not come by yet; one draw either way, so the rest of the board stays.
		var asked: Array = template.items.filter(func(item_id: String) -> bool: return Sources.within_reach(s, item_id))
		if asked.is_empty():
			asked = template.items
		offer.item = asked[rng.randi_range(0, asked.size() - 1)]
		offer.reward = {"stones": int(round(float(s.content.item(offer.item).price) * float(offer.count) * float(template.reward_scale))), "xp": 0}
	elif template.has("places"):
		offer.place = template.places[rng.randi_range(0, template.places.size() - 1)]
		offer.reward = {"stones": int(template.reward_stones), "xp": int(template.reward_xp)}
	else:
		# Beasts the player has not outgrown, nor any more than a stage above; the harder pay more.
		var worthy: Array = template.enemies.filter(func(enemy_id: String) -> bool:
			var beast: Dictionary = s.content.enemies[enemy_id]
			var stage := int(beast.get("stage", -1))
			return not Cultivation.outgrown(s, int(beast.min_realm), stage) and (int(s.player.realm) > int(beast.min_realm) or stage <= int(s.player.stage) + 1))
		if worthy.is_empty():
			worthy = template.enemies
		offer.enemy = worthy[rng.randi_range(0, worthy.size() - 1)]
		var worth := 1.0 + float(template.get("stage_bonus", 0.0)) * maxi(0, int(s.content.enemies[offer.enemy].get("stage", 0)))
		offer.reward = {"stones": int(round(float(template.reward_stones) * worth)) * int(offer.count), "xp": int(round(float(template.reward_xp) * worth)) * int(offer.count)}
	offer.reward.contribution = int(template.get("contribution", 0)) * int(offer.count) if data.boards[board].has("affiliation") else 0
	if data.boards[board].has("league"):
		offer.reward.standing = int(template.get("standing", 0)) * int(offer.count)
	return offer

## Whether a seasonal template's year has come round (`years`: [first, every]).
static func in_season(s, template: Dictionary) -> bool:
	if not template.has("years"):
		return false
	var year: int = s.Calendar.year(int(s.world.day))
	return year >= int(template.years[0]) and (year - int(template.years[0])) % int(template.years[1]) == 0

## Title and description of an offer or an accepted commission.
static func text(s, quest: Dictionary) -> Dictionary:
	var template: Dictionary = s.content.commission_data.templates[quest.kind]
	var values := {"count": quest.count, "days": quest.days, "board_name": s.content.commission_data.boards[quest.board].name}
	if quest.has("item"):
		values.item_name = s.content.item(quest.item).name
	if quest.has("enemy"):
		values.enemy_name = s.content.enemies[quest.enemy].name
	if quest.has("place"):
		values.place_name = s.content.locations[quest.place].name
	if quest.has("wanted"):
		values.wanted_name = str(quest.wanted.name)
		values.enemy_name = s.content.enemies[str(quest.wanted.enemy)].name
		values.place_name = s.content.locations[str(quest.wanted.place)].name
	return {"title": str(template.title).format(values), "text": str(template.text).format(values)}

## Where what a commission still lacks is known to be had, or where its beast roams; "" when it lacks nothing.
static func whereabouts(s, quest: Dictionary) -> String:
	if quest.has("item") and s.pill_count(str(quest.item)) < int(quest.count):
		return Sources.line(s, str(quest.item))
	if quest.has("enemy") and int(quest.get("progress", 0)) < int(quest.count):
		var places: Array[String] = []
		for location_id: String in s.content.locations:
			var place: Dictionary = s.content.locations[location_id]
			if s.location_visible(location_id) and place.get("hunt", {}).get("table", []).any(func(entry: Dictionary) -> bool: return str(entry.enemy) == str(quest.enemy)):
				places.append(str(place.name))
		return "" if places.is_empty() else "历练可遇：%s。" % "、".join(places)
	if quest.has("wanted") and int(quest.get("progress", 0)) < 1:
		return "据说藏身%s一带，到了那里停下便能寻着。" % s.content.locations[str(quest.wanted.place)].name
	return ""

## The places to go to for it next, nearest first: where its beast roams, its herb grows or its quarry hides,
## the board once all is in hand. [] when nowhere known will do, or one of them is right here.
static func grounds(s, quest: Dictionary) -> Array[String]:
	var places: Array[String] = []
	if quest.has("place") and int(quest.get("progress", 0)) == 0:
		places.append(str(quest.place))
	elif quest.has("wanted") and int(quest.get("progress", 0)) < 1:
		places.append(str(quest.wanted.place))
	elif quest.has("enemy") and int(quest.get("progress", 0)) < int(quest.count):
		for location_id: String in s.content.locations:
			if s.location_visible(location_id) and not s.content.location_sealed(location_id, s.world.flags) and s.content.locations[location_id].get("hunt", {}).get("table", []).any(func(entry: Dictionary) -> bool: return str(entry.enemy) == str(quest.enemy)):
				places.append(location_id)
	elif quest.has("item") and s.pill_count(str(quest.item)) < int(quest.count):
		var sources: Array = Sources.of(s, str(quest.item)).filter(func(source: Dictionary) -> bool: return source.has("place") and source.ready)
		# Picked or hunted for before it is paid for.
		var free: Array = sources.filter(func(source: Dictionary) -> bool: return source.kind != "shop")
		for source: Dictionary in free if not free.is_empty() else sources:
			if not str(source.place) in places:
				places.append(str(source.place))
	else:
		places.append(str(s.content.commission_data.boards[quest.board].location))
	if str(s.player.location) in places:
		return []
	var far := {}
	for location_id: String in places:
		var path: Array[String] = []
		path.assign(s.Journey.preview(s, location_id).path)
		if not path.is_empty():
			far[location_id] = s.path_days(path)
	places = places.filter(func(location_id: String) -> bool: return far.has(location_id))
	places.sort_custom(func(a: String, b: String) -> bool: return int(far[a]) < int(far[b]))
	return places

static func accept(s, key: String) -> String:
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return blocked
	var board := board_here(s)
	if board.is_empty():
		return "此地没有委托告示。"
	if s.player.quests.size() >= int(s.content.commission_data.max_active):
		return "手头的委托已经够多了。"
	for offer: Dictionary in offers(s, board):
		if offer.key == key:
			var quest := offer.duplicate(true)
			quest.deadline = int(s.world.day) + int(offer.days)
			quest.progress = 0
			s.player.quests.append(quest)
			s.world.quests_taken[key] = true
			return s.conclude(s.log_event("quest_accept", {"quest_title": text(s, quest).title}))
	return "这张委托已经不在了。"

## Why a commission cannot be handed in here and now, or "".
static func delivery_block(s, quest: Dictionary) -> String:
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return blocked
	if not readable(s, quest.board):
		return "须回%s交付。" % s.content.commission_data.boards[quest.board].name
	if quest.has("item") and s.pill_count(quest.item) < int(quest.count):
		return "%s还不够 %d。" % [s.content.item(quest.item).name, int(quest.count)]
	if quest.has("enemy") and int(quest.progress) < int(quest.count):
		return "还差 %d %s。" % [int(quest.count) - int(quest.progress), str(s.content.commission_data.templates[quest.kind].get("unit", "头"))]
	if quest.has("wanted") and int(quest.progress) < 1:
		return "还未拿下%s。" % quest.wanted.name
	if quest.has("place") and int(quest.progress) < 1:
		return "还未去过%s。" % s.content.locations[quest.place].name
	return ""

static func deliver(s, key: String) -> String:
	for quest: Dictionary in s.player.quests:
		if quest.key != key:
			continue
		var reason := delivery_block(s, quest)
		if not reason.is_empty():
			return reason
		if quest.has("item"):
			s.Inventory.remove_family(s, quest.item, int(quest.count))
		s.player.quests.erase(quest)
		s.player.stones += int(quest.reward.stones)
		s.record_deed("commission")
		var done: String = s.log_event("quest_done" if int(quest.reward.xp) > 0 else "quest_paid", {"quest_title": text(s, quest).title, "stones": int(quest.reward.stones), "xp": int(quest.reward.xp)})
		# The well-known are paid more (renown.gd), and a job done well is told of.
		var extra: int = int(quest.reward.stones) * int(s.Renown.reward_percent(s)) / 100
		if extra > 0:
			s.player.stones += extra
			done += " " + s.log_event("renown_reward", {"stones": extra})
		s.Renown.deed(s, "commission")
		var merit: int = int(quest.reward.get("contribution", 0)) * (100 + int(s.Sect.duty_value(s, "contribution_percent"))) / 100
		if merit > 0:
			done += " " + s.Sect.gain(s, merit, "宗门差事办妥")
		var standing := int(quest.reward.get("standing", 0))
		if standing > 0:
			done += " " + s.League.gain(s, standing)
		# A 客卿's 差遣 reported (guest.gd).
		if quest.has("guest"):
			done += " " + s.Guest.served(s, quest)
		# A 历练帖 counts one merit toward its season (trials.gd).
		if quest.has("season"):
			s.Trials.record(s, "lilian", 1, true, int(quest.season))
			done += " " + s.log_event("lilian_merit", {"count": s.Trials.score(s, "lilian", int(quest.season))})
		var milestones: Array[String] = s.gain_insight("commission")
		milestones.append_array(s.gain_xp(int(quest.reward.xp)))
		if not milestones.is_empty():
			done += " " + " ".join(milestones)
		return s.conclude(done)
	return "没有这件委托。"

## The accepted commissions still short of the goods they ask for: key -> item.
static func short_of_goods(s) -> Dictionary:
	var short := {}
	for quest: Dictionary in s.player.get("quests", []):
		if quest.has("item") and s.pill_count(str(quest.item)) < int(quest.count):
			short[str(quest.key)] = str(quest.item)
	return short

## The commissions in hand after something that grows where the player stands: {"title", "item", "short" (how many
## still wanting), "deadline", "left" (days until it), "back" (days on the road to where it is handed in)}.
static func gathered_here(s) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var here := str(s.player.location)
	var table: Array = s.content.locations.get(here, {}).get("gather", {}).get("table", [])
	for quest: Dictionary in s.player.get("quests", []):
		if not quest.has("item") or not table.any(func(entry: Dictionary) -> bool: return str(entry.item) == str(quest.item)):
			continue
		var board := str(s.content.commission_data.boards[quest.board].location)
		found.append({"title": str(text(s, quest).title), "item": str(quest.item), "short": maxi(0, int(quest.count) - s.pill_count(str(quest.item))), "deadline": int(quest.deadline), "left": int(quest.deadline) - int(s.world.day), "back": 0 if board == here else s.path_days(s.path_to(board))})
	return found

## Whether a commission in hand still wants this enemy beaten, or something only such beasts leave.
static func sought(s, enemy_id: String) -> bool:
	if s.player.get("quests", []).any(func(quest: Dictionary) -> bool: return str(quest.get("enemy", "")) == enemy_id and int(quest.progress) < int(quest.count)):
		return true
	return short_of_goods(s).values().any(func(item_id: String) -> bool: return s.content.hunted_goods().has(item_id) and Sources.leaves(s, enemy_id, item_id))

## Counts a defeated enemy toward hunting commissions.
static func record_kill(s, enemy_id: String) -> void:
	for quest: Dictionary in s.player.get("quests", []):
		if quest.get("enemy", "") == enemy_id and int(quest.progress) < int(quest.count):
			quest.progress = int(quest.progress) + 1

## Counts a visit toward patrol commissions.
static func record_visit(s, location_id: String) -> void:
	for quest: Dictionary in s.player.get("quests", []):
		if quest.get("place", "") == location_id:
			quest.progress = 1

## Drops commissions past their deadline; returns the chronicle texts.
static func expire(s) -> Array[String]:
	var texts: Array[String] = []
	for quest: Dictionary in s.player.get("quests", []).duplicate():
		if int(s.world.day) > int(quest.deadline):
			s.player.quests.erase(quest)
			texts.append(s.log_event("quest_expired", {"quest_title": text(s, quest).title}))
			if quest.has("guest"):
				texts.append(s.Guest.lapsed(s, quest))
	return texts

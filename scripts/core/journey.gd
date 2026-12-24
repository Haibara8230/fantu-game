extends RefCounted
## Travel along the region's routes. Operates on a Session.
## player.journey holds the destination while a journey is under way, so one interrupted by an
## encounter or an event can be continued.
const Events = preload("res://scripts/core/events.gd")

## The shortest way the player can take: roads that ask a higher realm (a 传送阵) are left out.
static func path_to(s, location_id: String, mode: String = "fast") -> Array[String]:
	return s.content.find_path(s.player.location, location_id, s.world.flags, int(s.player.realm), mode)

## The offered path and its actual mode; expensive shortcuts fall back to an affordable cheap road.
static func preview(s, location_id: String, mode: String = "fast") -> Dictionary:
	var path := path_to(s, location_id, mode)
	var actual := mode
	var fallback := false
	if mode == "fast" and not path.is_empty() and path_fee(s, path) > int(s.player.stones):
		var cheap := path_to(s, location_id, "cheap")
		if not cheap.is_empty() and path_fee(s, cheap) <= int(s.player.stones):
			path = cheap
			actual = "cheap"
			fallback = true
	return {"path": path, "mode": actual, "fallback": fallback}

## The stones the roads of `path` ask (a 传送阵's fee), paid leg by leg.
static func path_fee(s, path: Array[String]) -> int:
	var total := 0
	for index: int in range(1, path.size()):
		total += fee_of(s, s.content.route_between(path[index - 1], path[index]))
	return total

## What a road asks: its fee, none once its `free_if` flag is set (飞鱼帮's boats carry the player free).
static func fee_of(s, route: Dictionary) -> int:
	if route.has("free_if") and s.has_flag(str(route.free_if)):
		return 0
	return int(route.get("fee", 0))

## Sets out for a destination along the shortest known path and walks it leg by leg.
static func travel(s, location_id: String, mode: String = "fast") -> String:
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return "斗法中无法离开。" if not s.battle.is_empty() else blocked
	if not s.content.locations.has(location_id) or not s.location_visible(location_id):
		return "未知地点。"
	# A 秘境 is gone into only by a way in while it is open, and left only by its door (mijing.gd).
	var inside: String = s.Mijing.inside(s)
	if not inside.is_empty():
		return "身在%s之中，须从出口出去。" % s.Mijing.realm(s, inside).name
	if not s.Mijing.at(s, location_id).is_empty():
		return "%s没有路可走，只有开启时随人进去。" % s.content.locations[location_id].name
	if s.player.location != location_id and s.content.location_sealed(location_id, s.world.flags):
		return "%s已被封锁，暂时无法进入。" % s.content.locations[location_id].name
	if s.player.location == location_id:
		return "你已在此处。"
	if not mode in ["fast", "cheap"]:
		return "未知路线方式。"
	var plan := preview(s, location_id, mode)
	var path: Array[String] = plan.path
	if path.is_empty():
		return "两地之间没有可走的路。"
	var fee := path_fee(s, path)
	if fee > int(s.player.stones):
		return "盘缠不足：这一路要 %d 灵石。" % fee
	var held: String = s.guide_block("travel", location_id)
	if not held.is_empty():
		return held
	s.player.journey = {"to": location_id, "mode": plan.mode}
	return _walk(s)

## Resumes a journey interrupted by an encounter or an event on the way.
static func continue_journey(s) -> String:
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return blocked
	if s.player.journey.is_empty():
		return "眼下没有未竟的行程。"
	return _walk(s)

## Each leg: time passes on the road, the player arrives at the next node, the road may bring an
## encounter, then the node's own events fire. Anything that needs the player stops the journey there.
static func _walk(s) -> String:
	var parts: Array[String] = []
	# The legs walked since anything last happened are told as one road, not one by one.
	var road := {"days": 0, "via": PackedStringArray(), "told": -1}
	while not s.player.journey.is_empty():
		var mode := str(s.player.journey.get("mode", "fast"))
		var path := path_to(s, s.player.journey.to, mode)
		if path.size() < 2:
			s.player.journey = {}
			parts.append("前路已断，行程作罢。")
			break
		var next: String = path[1]
		var route: Dictionary = s.content.route_between(s.player.location, next)
		var fee := fee_of(s, route)
		if fee > 0:
			if int(s.player.stones) < fee:
				s.player.journey = {}
				parts.append("灵石不够%s的 %d 灵石，行程作罢。" % [route.get("by", "这一程"), fee])
				break
			s.player.stones = int(s.player.stones) - fee
			parts.append(s.log_event("route_fee", {"fee": fee, "by": str(route.get("by", "")), "location": next}))
		var passed: Dictionary = s.advance_days(s.route_days(route))
		parts.append_array(passed.messages)
		if not s.ended.is_empty():
			s.player.journey = {}
			break
		s.player.location = next
		s.Commissions.record_visit(s, next)
		if next == s.player.journey.to:
			s.player.journey = {}
		var leg := {"days": passed.elapsed, "location": next}
		if s.flying():
			leg.fly = true
		var entry: Dictionary = s.chronicle.add(int(s.world.day), "travel", leg, false, next)
		var before := parts.size()
		# Beasts leave a newcomer on the guided start alone, and nothing on the road troubles one in flight.
		# Nothing waylays a paid passage (a 传送阵).
		if s.encounters_enabled and s.guide_step().is_empty() and not s.flying() and not route.has("fee"):
			# Someone bearing a grudge (feuds.gd) comes before the road's chance encounters.
			# A hunter after the price on the player's head (renown.gd) next, then robbers after the goods
			# carried (market.gd).
			if not s.Feuds.ambush(s, route) and not s.Renown.ambush(s, route) and not s.Market.waylay(s, route):
				parts.append(Events.roll_encounter(s, route))
			# What the road brings comes before the gate is reached.
			if not s.pending_event.is_empty() or not s.battle.is_empty():
				entry.args["met"] = true
		var quiet := int(road.told) >= 0 and parts.slice(int(road.told) + 1, before).all(func(part: String) -> bool: return part.is_empty())
		if not quiet or bool(entry.args.get("fly", false)):
			road = {"days": 0, "via": PackedStringArray(), "told": before}
			parts.insert(before, "")
		road.days = int(road.days) + int(passed.elapsed)
		var telling: Dictionary = entry.duplicate(true)
		telling.args.days = road.days
		if not road.via.is_empty():
			telling.args.via = "、".join(road.via)
		parts[int(road.told)] = s.chronicle.format(telling, s.content)
		road.via.append(str(s.content.locations[next].name))
		# A sect the player raided sets on them at its gate (standing.gd).
		var set_on := ""
		if s.pending_event.is_empty() and s.battle.is_empty():
			set_on = s.Standing.on_arrive(s)
			parts.append(set_on)
		if s.pending_event.is_empty() and set_on.is_empty():
			parts.append_array(Events.check_location(s, not s.player.journey.is_empty()))
		if not s.pending_event.is_empty() or not s.battle.is_empty():
			break
	parts.append_array(s.Storylines.update(s))
	s.changed.emit()
	return " ".join(parts.filter(func(part: String) -> bool: return not part.is_empty()))

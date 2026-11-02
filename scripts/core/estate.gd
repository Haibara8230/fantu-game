extends RefCounted
## 自家洞府, after 觅长生: one estate a life, bought in a city (`sites`, from 筑基) or opened behind one's
## own sect's gate (`grant`, from 金丹 and the rank asked, for nothing). It has a 灵眼 and 阵旗 of five
## grades each, raised for stones (阵旗 for half when the 阵道 reaches its grade), and rooms opened for
## stones: a 丹房 (a furnace lent free), a 器室 (forging without the smith's fee), a 灵田 (the one field a
## life, tended here) and a 仓库 (things kept here).
## The 灵眼 sets how richly a retreat in the estate goes (`eye[].rate`), and a living 道侣 adds to it
## (`companion.rate`, 双修); the 阵旗 add to a breakthrough here (`flags[]`); both add to the field's
## 灵气 (`eye[].field`, `flags[].growth`, percent).
## In the world the estate is spots content.gd adds at every site (`estate` on them): the dwelling
## and a spot for each room, each opened by its own world flag ("estate_<site>", "estate_<site>_<room>"),
## which sync() sets from player.estate = {"site", "eye", "flags", "rooms": [room ids], "store":
## {item: count}, "granted"}; {} for none. No UI, filesystem or random draws.
const Events = preload("res://scripts/core/events.gd")
const ROOMS := ["alchemy", "forge", "field", "store"]

static func data(s) -> Dictionary:
	return s.content.estate_data

static func state(s) -> Dictionary:
	var held: Variant = s.player.get("estate", {})
	return held if held is Dictionary else {}

static func owned(s) -> bool:
	return not state(s).is_empty()

static func site(s) -> String:
	return str(state(s).get("site", ""))

## The world flag that opens the estate's dwelling at a site, or one of its rooms.
static func flag(location_id: String, room: String = "") -> String:
	return "estate_" + location_id + ("" if room.is_empty() else "_" + room)

## The estate's name: the site's, or the sect's 后山洞府.
static func name_of(s, location_id: String = "") -> String:
	var at := location_id if not location_id.is_empty() else site(s)
	return str(data(s).sites.get(at, data(s).grant).name)

static func has_room(s, room: String) -> bool:
	return owned(s) and room in state(s).get("rooms", [])

## Whether the player stands at their estate (anywhere in its location).
static func here(s) -> bool:
	return owned(s) and site(s) == str(s.player.location)

static func room_here(s, room: String) -> bool:
	return here(s) and has_room(s, room)

## The grade entries now held (index from 1).
static func eye(s) -> Dictionary:
	return data(s).eye[clampi(int(state(s).get("eye", 1)), 1, data(s).eye.size()) - 1]

static func flags_grade(s) -> Dictionary:
	return data(s).flags[clampi(int(state(s).get("flags", 1)), 1, data(s).flags.size()) - 1]

## How richly a retreat in the estate goes: its 灵眼, and a 道侣 alive to cultivate with.
static func rate(s) -> float:
	return float(eye(s).rate) + (float(data(s).companion.rate) if s.Bonds.companion_speed(s) > 0 else 0.0)

static func breakthrough_bonus(s) -> int:
	return int(flags_grade(s).breakthrough)

## Percent the 灵眼 and 阵旗 add to the field's 灵气, when the field is the estate's (alchemy.gd).
static func field_boost(s) -> int:
	return int(eye(s).field) + int(flags_grade(s).growth) if has_room(s, "field") else 0

# --- Acquiring ------------------------------------------------------------------------------------

## The sect whose gate is here, if it is the player's own, else "".
static func _own_gate(s) -> String:
	var sect: String = s.Sect.here(s)
	return sect if not sect.is_empty() and sect == s.Sect.own_id(s) and data(s).grant.tags.has(str(s.player.location)) else ""

## What is on offer here: {"kind": "buy"|"grant", "site", "name", "price", "description"}, or {}.
static func offer(s) -> Dictionary:
	var at := str(s.player.location)
	if data(s).sites.has(at):
		var entry: Dictionary = data(s).sites[at]
		return {"kind": "buy", "site": at, "name": str(entry.name), "price": int(entry.price), "realm": int(entry.realm), "description": str(entry.description)}
	if not _own_gate(s).is_empty():
		var grant: Dictionary = data(s).grant
		return {"kind": "grant", "site": at, "name": str(grant.name), "price": 0, "realm": int(grant.realm), "description": str(grant.description)}
	return {}

## Why the estate on offer here cannot be had now, or "".
static func acquire_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	var on_offer := offer(s)
	if on_offer.is_empty():
		return "此地没有洞府可置。"
	if owned(s):
		return "你已有%s，一生守好一处便够了。" % name_of(s)
	if int(s.player.realm) < int(on_offer.realm):
		return "须修至%s。" % s.content.realm(int(on_offer.realm)).name
	if str(on_offer.kind) == "grant" and int(s.player.get("rank", 0)) < s.Sect.rank_index(s, str(data(s).grant.rank)):
		return "宗门只给内门以上的弟子开辟后山洞府。"
	if int(s.player.stones) < int(on_offer.price):
		return "灵石不足：%s要 %d 灵石。" % [on_offer.name, int(on_offer.price)]
	return ""

static func acquire(s) -> String:
	var reason := acquire_block(s)
	if not reason.is_empty():
		return reason
	var on_offer := offer(s)
	s.player.stones = int(s.player.stones) - int(on_offer.price)
	s.player["estate"] = {"site": str(on_offer.site), "eye": 1, "flags": 1, "rooms": [], "store": {}, "granted": str(on_offer.kind) == "grant"}
	sync(s)
	return s.conclude(s.log_event("estate_acquired" if str(on_offer.kind) == "buy" else "estate_granted", {"location": str(on_offer.site), "estate_name": str(on_offer.name), "price": int(on_offer.price)}, true))

# --- Improving ------------------------------------------------------------------------------------

## The next grade of the 灵眼 ("eye") or the 阵旗 ("flags"), or {} at the best.
static func next_grade(s, part: String) -> Dictionary:
	var grades: Array = data(s)[part]
	var at := int(state(s).get(part, 1))
	return grades[at] if at < grades.size() else {}

## What raising a part costs: the 阵旗 for half when the 阵道 has reached the grade raised to.
static func upgrade_cost(s, part: String) -> int:
	var next := next_grade(s, part)
	if next.is_empty():
		return 0
	var cost := int(next.cost)
	if part == "flags" and s.Dao.stage_of(s, str(data(s).flag_dao)) >= int(state(s).get("flags", 1)) + 1:
		cost /= 2
	return cost

static func _manage_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not owned(s):
		return "你还没有洞府。"
	if not here(s):
		return "须回%s打理。" % name_of(s)
	return ""

static func upgrade_block(s, part: String) -> String:
	var reason := _manage_block(s)
	if not reason.is_empty():
		return reason
	if not part in ["eye", "flags"]:
		return "没有这样东西可修。"
	if next_grade(s, part).is_empty():
		return "已是最好的了。"
	if int(s.player.stones) < upgrade_cost(s, part):
		return "灵石不足：要 %d 灵石。" % upgrade_cost(s, part)
	return ""

static func upgrade(s, part: String) -> String:
	var reason := upgrade_block(s, part)
	if not reason.is_empty():
		return reason
	var next := next_grade(s, part)
	s.player.stones = int(s.player.stones) - upgrade_cost(s, part)
	# What grows in the field has grown at the old 灵气 until today.
	s.Alchemy.rebase(s)
	s.player.estate[part] = int(state(s).get(part, 1)) + 1
	return s.conclude(s.log_event("estate_upgraded", {"estate_name": name_of(s), "grade_name": str(next.name)}))

static func room_block(s, room: String) -> String:
	var reason := _manage_block(s)
	if not reason.is_empty():
		return reason
	if not data(s).rooms.has(room):
		return "没有这样的房间。"
	if has_room(s, room):
		return "%s已经开好了。" % str(data(s).rooms[room].name)
	if int(s.player.stones) < int(data(s).rooms[room].cost):
		return "灵石不足：要 %d 灵石。" % int(data(s).rooms[room].cost)
	return ""

static func open_room(s, room: String) -> String:
	var reason := room_block(s, room)
	if not reason.is_empty():
		return reason
	s.player.stones = int(s.player.stones) - int(data(s).rooms[room].cost)
	if room == "field":
		s.Alchemy.rebase(s)
	s.player.estate.rooms.append(room)
	sync(s)
	return s.conclude(s.log_event("estate_room", {"estate_name": name_of(s), "room_name": str(data(s).rooms[room].name)}))

# --- 仓库 --------------------------------------------------------------------------------------

static func stored(s) -> int:
	var total := 0
	for item_id: String in state(s).get("store", {}):
		total += int(state(s).store[item_id])
	return total

static func store_most(s) -> int:
	return int(data(s).rooms.store.most)

static func _store_block(s) -> String:
	var reason := _manage_block(s)
	if not reason.is_empty():
		return reason
	if not has_room(s, "store"):
		return "洞府还没有仓库。"
	return ""

## Puts `count` of an item into the store; a 信物 or a piece of gear with its own record stays carried.
static func deposit(s, item_id: String, count: int = 1) -> String:
	var reason := _store_block(s)
	if not reason.is_empty():
		return reason
	if s.Gear.is_instance(item_id) or str(s.content.item(item_id).get("category", "")) == "quest":
		return "这件东西须随身带着。"
	if count < 1 or s.item_count(item_id) < count:
		return "行囊里没有那么多。"
	if stored(s) + count > store_most(s):
		return "仓库只放得下 %d 件，眼下已有 %d 件。" % [store_most(s), stored(s)]
	s.remove_item(item_id, count)
	s.player.estate.store[item_id] = int(state(s).store.get(item_id, 0)) + count
	return s.conclude(s.log_event("estate_stored", {"item": item_id, "count": count}))

static func withdraw(s, item_id: String, count: int = 1) -> String:
	var reason := _store_block(s)
	if not reason.is_empty():
		return reason
	var held := int(state(s).store.get(item_id, 0))
	if count < 1 or held < count:
		return "仓库里没有那么多。"
	if held == count:
		s.player.estate.store.erase(item_id)
	else:
		s.player.estate.store[item_id] = held - count
	s.add_item(item_id, count)
	return s.conclude(s.log_event("estate_taken", {"item": item_id, "count": count}))

# --- The world ---------------------------------------------------------------------------------

## Sets the world flags that open the estate's spots, and clears any of another estate.
static func sync(s) -> void:
	for key: String in s.world.flags.keys():
		if str(key).begins_with("estate_"):
			s.world.flags.erase(key)
	if not owned(s):
		return
	s.world.flags[flag(site(s))] = true
	for room: String in state(s).get("rooms", []):
		if room != "store":
			s.world.flags[flag(site(s), room)] = true

## Every location an estate may stand at.
static func sites(content) -> Array[String]:
	var result: Array[String] = []
	for location_id: String in content.estate_data.sites:
		result.append(location_id)
	for location_id: String in content.estate_data.grant.tags:
		if not location_id in result:
			result.append(location_id)
	return result

## The spots an estate adds at a location, opened by their flags: the dwelling, then a room's each.
static func spots(content, location_id: String) -> Array[Dictionary]:
	var rules: Dictionary = content.estate_data
	var entry: Dictionary = rules.sites.get(location_id, rules.grant)
	var tag: Array = rules.sites[location_id].tag if rules.sites.has(location_id) else rules.grant.tags[location_id]
	var result: Array[Dictionary] = [{"id": "estate", "tag": tag.duplicate(), "name": str(entry.name), "description": str(entry.description) + "你的洞府：可闭关、领悟、静养与突破，灵眼越高闭关越足，阵旗越高突破越稳。", "actions": ["cultivate", "rest", "breakthrough", "estate"], "requires_flag": flag(location_id), "estate": true, "breakthrough_bonus": 0}]
	for room: String in ["alchemy", "forge", "field"]:
		var made: Dictionary = rules.rooms[room]
		var at := [clampf(float(tag[0]) + float(made.offset[0]), 0.04, 0.94), clampf(float(tag[1]) + float(made.offset[1]), 0.06, 0.94)]
		result.append({"id": "estate_" + room, "tag": at, "name": "洞府" + str(made.name), "description": str(made.description), "actions": [room], "requires_flag": flag(location_id, room), "estate_room": room})
	return result

# --- Data and saves ---------------------------------------------------------------------------

static func valid_data(content) -> bool:
	var d: Dictionary = content.estate_data
	if not d.get("sites") is Dictionary or not d.get("grant") is Dictionary or not d.grant.get("tags") is Dictionary:
		return false
	for location_id: String in d.sites:
		var entry: Variant = d.sites[location_id]
		if not content.locations.has(location_id) or not entry is Dictionary or not entry.get("name") is String or not entry.get("description") is String or not content._whole(entry.get("price")) or not content._whole(entry.get("realm")) or int(entry.realm) >= content.realms.size() or not _tag(entry.get("tag")):
			return false
		if not content.locations[location_id].get("spots", []).any(func(spot: Dictionary) -> bool: return str(spot.id) == str(entry.get("seller", ""))):
			return false
	for location_id: String in d.grant.tags:
		if not content.locations.has(location_id) or not _tag(d.grant.tags[location_id]):
			return false
	if not d.grant.get("name") is String or not d.grant.get("description") is String or not content._whole(d.grant.get("realm")) or content.sect_data.rank_ids.find(str(d.grant.get("rank", ""))) < 0:
		return false
	for part: String in ["eye", "flags"]:
		if not d.get(part) is Array or d[part].is_empty() or d[part].any(func(grade: Variant) -> bool: return not grade is Dictionary or not grade.get("name") is String or not content._whole(grade.get("cost"))):
			return false
	if d.eye.any(func(grade: Dictionary) -> bool: return not (grade.get("rate") is float or grade.get("rate") is int) or float(grade.rate) < 1.0):
		return false
	if d.flags.any(func(grade: Dictionary) -> bool: return not content._whole(grade.get("breakthrough")) or not content._whole(grade.get("growth")) or int(grade.growth) > 300):
		return false
	if d.eye.any(func(grade: Dictionary) -> bool: return not content._whole(grade.get("field")) or int(grade.field) < 0 or int(grade.field) > 300):
		return false
	if not content.dao_data.paths.has(str(d.get("flag_dao", ""))):
		return false
	if not d.get("rooms") is Dictionary or ROOMS.any(func(room: String) -> bool: return not d.rooms.get(room) is Dictionary or not d.rooms[room].get("name") is String or not content._whole(d.rooms[room].get("cost"))):
		return false
	if not content._whole(d.rooms.store.get("most")) or not d.rooms.alchemy.get("furnace") is Dictionary or not content._whole(d.rooms.field.get("grade")) or int(d.rooms.field.grade) >= content.alchemy_data.field.grades.size():
		return false
	for room: String in ["alchemy", "forge", "field"]:
		if not d.rooms[room].get("offset") is Array or d.rooms[room].offset.size() != 2:
			return false
	return d.get("companion") is Dictionary and (d.companion.get("rate") is float or d.companion.get("rate") is int)

static func _tag(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value.all(func(part: Variant) -> bool: return (part is float or part is int) and float(part) >= 0.0 and float(part) <= 1.0)

## A saved player.estate, normalized, or null when malformed. Optional: {} for none.
static func valid_state(content, saved: Variant) -> Variant:
	if not saved is Dictionary:
		return null
	if saved.is_empty():
		return {}
	var d: Dictionary = content.estate_data
	var at: Variant = saved.get("site")
	if not at is String or not at in sites(content):
		return null
	for part: String in ["eye", "flags"]:
		var grade: Variant = saved.get(part)
		if not content._whole(grade) or int(grade) < 1 or int(grade) > d[part].size():
			return null
	var rooms: Variant = saved.get("rooms")
	if not rooms is Array or rooms.any(func(room: Variant) -> bool: return not room in ROOMS) or rooms.size() != _distinct(rooms):
		return null
	var store: Variant = saved.get("store")
	if not store is Dictionary:
		return null
	var kept := {}
	var total := 0
	for item_id: Variant in store:
		if not item_id is String or not content._whole(store[item_id]) or int(store[item_id]) < 1:
			return null
		total += int(store[item_id])
		if not content.item(item_id).is_empty():
			kept[item_id] = int(store[item_id])
	if total > int(d.rooms.store.most) or (total > 0 and not "store" in rooms):
		return null
	var granted: Variant = saved.get("granted", false)
	if not granted is bool:
		return null
	return {"site": at, "eye": int(saved.eye), "flags": int(saved.flags), "rooms": rooms.duplicate(), "store": kept, "granted": granted}

static func _distinct(values: Array) -> int:
	var seen := {}
	for value: Variant in values:
		seen[value] = true
	return seen.size()

extends RefCounted
## 属性丹 and 悟性, after 觅长生: pills that raise 资质, 悟性, 气血上限, 遁速, 神识 or 寿元 for good. The
## same pill works less each time (耐药, `tolerance`: shares of its full effect by how many were taken
## before; past the list it does nothing), the talents for pills scale it, and a pill above the realm
## leaves more 丹毒 (`under_realm_toxin`). Definitions live in data/elixirs.json; content.gd turns them
## into ordinary pill items (category "pill", `elixir`: {"kind", "amount", "min_realm"}, no `use`
## effects of their own: inventory.gd takes them here) and puts them in the shops listed.
## 悟性 is the talents' `wit` and the pills', held within `wit.least`..`wit.most`; it shortens studying
## and comprehending a technique's layers to 100 / (100 + 悟性) of the days.
## player.elixirs = {"taken": {item_id: count}, "gains": {kind: amount}}, optional: {} before any.
## No UI, filesystem or random draws.
const Talents = preload("res://scripts/core/talents.gd")
const KINDS := ["aptitude", "wit", "hp", "speed", "sense", "lifespan"]

static func data(content) -> Dictionary:
	return content.elixir_data

## A pill's {"kind", "amount", "min_realm"}, or {} for anything else.
static func definition(content, item_id: String) -> Dictionary:
	return content.item(item_id).get("elixir", {})

static func is_elixir(content, item_id: String) -> bool:
	return not definition(content, item_id).is_empty()

## What every pill taken has added, by kind, for a player-shaped Dictionary.
static func gains(holder: Dictionary) -> Dictionary:
	var state: Variant = holder.get("elixirs", {})
	return state.get("gains", {}) if state is Dictionary else {}

static func gain(holder: Dictionary, kind: String) -> int:
	return int(gains(holder).get(kind, 0))

static func taken(s, item_id: String) -> int:
	return int(s.player.get("elixirs", {}).get("taken", {}).get(item_id, 0))

## The share (percent) of its full effect the next pill of this kind brings, 0 once tolerance is full.
static func next_share(s, item_id: String) -> int:
	var tolerance: Array = data(s.content).tolerance
	# 丹道's 耐药 (dao.gd): so many more at full strength.
	var count := maxi(0, taken(s, item_id) - int(s.Dao.value(s, "tolerance")))
	if taken(s, item_id) >= tolerance.size() + int(s.Dao.value(s, "tolerance")):
		return 0
	return int(tolerance[count]) if count < tolerance.size() else 0

## What the next pill would add: its amount at the share left, after the talents for pills, and no more
## than its kind may still gain (`most`).
static func next_amount(s, item_id: String) -> int:
	var pill := definition(s.content, item_id)
	var share := next_share(s, item_id)
	if share <= 0:
		return 0
	var amount := maxi(1, int(round(float(pill.amount) * float(share) / 100.0 * float(100 + int(s.talent_modifier("pill"))) / 100.0)))
	var kind: Dictionary = data(s.content).kinds[str(pill.kind)]
	if kind.has("most"):
		amount = mini(amount, maxi(0, int(kind.most) - gain(s.player, str(pill.kind))))
	return amount

## Why the pill would do nothing now, or "".
static func block(s, item_id: String) -> String:
	if next_share(s, item_id) <= 0:
		return "此丹已服过 %d 枚，耐药已深，再服无益。" % taken(s, item_id)
	if next_amount(s, item_id) <= 0:
		return "%s已被丹药洗炼到头，再服无益。" % str(data(s.content).kinds[str(definition(s.content, item_id).kind)].name)
	return ""

## The 丹毒 a pill above the realm adds besides its own.
static func extra_toxin(s, item: Dictionary) -> int:
	if not item.has("elixir") or int(s.player.get("realm", 0)) >= int(item.elixir.min_realm):
		return 0
	return int(data(s.content).under_realm_toxin)

## Takes one pill's effect (the item is already spent): the kind's gain, the count, the caps refreshed.
## Returns the chronicle text.
static func take(s, item_id: String) -> String:
	var pill := definition(s.content, item_id)
	var amount := next_amount(s, item_id)
	if not s.player.get("elixirs") is Dictionary or s.player.elixirs.is_empty():
		s.player["elixirs"] = {"taken": {}, "gains": {}}
	var state: Dictionary = s.player.elixirs
	state.taken[item_id] = taken(s, item_id) + 1
	state.gains[str(pill.kind)] = gain(s.player, str(pill.kind)) + amount
	if str(pill.kind) == "hp":
		var old_cap := int(s.player.max_hp)
		s.refresh_realm_stats()
		s.player.hp = mini(int(s.player.max_hp), int(s.player.hp) + int(s.player.max_hp) - old_cap)
	return s.log_event("elixir_taken", {"item": item_id, "attribute": str(data(s.content).kinds[str(pill.kind)].name), "amount": amount_text(s.content, str(pill.kind), amount)})

## "+6", "+5%", "+4 年".
static func amount_text(content, kind: String, amount: int) -> String:
	var unit := str(data(content).kinds[kind].unit)
	return "+%d%s" % [amount, (" " + unit) if unit in ["年", "分"] else unit]

# --- 悟性 ----------------------------------------------------------------------------------------

## 悟性: the talents' and the pills'.
static func wit(s) -> int:
	var rule: Dictionary = data(s.content).wit
	return clampi(int(s.talent_modifier("wit")) + gain(s.player, "wit"), int(rule.least), int(rule.most))

## The days of studying something, shortened (or lengthened) by 悟性.
static func study_scaled(s, days: int) -> int:
	return maxi(1, int(round(float(days) * 100.0 / float(100 + wit(s)))))

## "参悟用时 ×80%".
static func wit_text(s) -> String:
	return "参悟功法、突破功法层数用时 ×%d%%" % int(round(100.0 * 100.0 / float(100 + wit(s))))

# --- Shown ---------------------------------------------------------------------------------------

## "资质 +2 分、悟性 +6", or "" before any pill.
static func summary(s) -> String:
	var parts: Array[String] = []
	for kind: String in KINDS:
		if gain(s.player, kind) != 0:
			parts.append("%s %s" % [str(data(s.content).kinds[kind].name), amount_text(s.content, kind, gain(s.player, kind))])
	return "、".join(parts)

## The pills taken, one line each: "明心丹 ×2".
static func taken_text(s) -> String:
	var lines: Array[String] = []
	for item_id: String in s.player.get("elixirs", {}).get("taken", {}):
		lines.append("%s ×%d" % [str(s.content.item(item_id).get("name", item_id)), taken(s, item_id)])
	return "、".join(lines)

## What the next pill of this kind would do for the player: "已服 2 枚，下一枚药力四成五，悟性 +3".
static func status_text(s, item_id: String) -> String:
	var pill := definition(s.content, item_id)
	var reason := block(s, item_id)
	var lines: Array[String] = []
	if taken(s, item_id) > 0:
		lines.append("已服 %d 枚。" % taken(s, item_id))
	if not reason.is_empty():
		lines.append(reason)
	else:
		lines.append("此刻服下：%s %s（药力 %d%%）。" % [str(data(s.content).kinds[str(pill.kind)].name), amount_text(s.content, str(pill.kind), next_amount(s, item_id)), next_share(s, item_id)])
	if extra_toxin(s, s.content.item(item_id)) > 0:
		lines.append("境界未到%s，服之丹毒多 %d。" % [str(s.content.realm(int(pill.min_realm)).name), extra_toxin(s, s.content.item(item_id))])
	return "".join(lines)

# --- Data and saves --------------------------------------------------------------------------

## Whether data/elixirs.json is well formed (the items themselves are checked as items).
static func valid_data(content) -> bool:
	var d := data(content)
	if not d.get("tolerance") is Array or d.tolerance.is_empty() or d.tolerance.any(func(share: Variant) -> bool: return not content._whole(share) or int(share) < 1 or int(share) > 100):
		return false
	if not content._whole(d.get("under_realm_toxin")) or not d.get("wit") is Dictionary or not content._signed(d.wit.get("least")) or not content._whole(d.wit.get("most")) or int(d.wit.least) > 0:
		return false
	if not d.get("kinds") is Dictionary or KINDS.any(func(kind: String) -> bool: return not d.kinds.get(kind) is Dictionary or not d.kinds[kind].get("name") is String or not d.kinds[kind].get("unit") is String or (d.kinds[kind].has("most") and not content._whole(d.kinds[kind].most))):
		return false
	if not d.get("items") is Dictionary or d.items.is_empty():
		return false
	for item_id: String in d.items:
		var pill: Variant = d.items[item_id]
		if not pill is Dictionary or not str(pill.get("kind", "")) in KINDS or not content._whole(pill.get("amount")) or int(pill.amount) < 1 or not content._whole(pill.get("min_realm")) or int(pill.min_realm) >= content.realms.size():
			return false
	if not d.get("shops") is Dictionary:
		return false
	for location_id: String in d.shops:
		if not content.locations.has(location_id) or not d.shops[location_id] is Array or d.shops[location_id].any(func(item_id: Variant) -> bool: return not d.items.has(str(item_id))):
			return false
	return true

## A saved player.elixirs, normalized, or null when malformed. Optional: {} before any pill. Counts of
## pills no longer in the content are dropped; what they gave is kept. One more than the tolerance list
## may have been taken under 丹道's 耐药.
static func valid_state(content, saved: Variant) -> Variant:
	if not saved is Dictionary:
		return null
	if saved.is_empty():
		return {}
	if not saved.get("taken") is Dictionary or not saved.get("gains") is Dictionary:
		return null
	var result := {"taken": {}, "gains": {}}
	var tolerance: Array = data(content).tolerance
	for item_id: Variant in saved.taken:
		var count: Variant = saved.taken[item_id]
		if not item_id is String or not content._whole(count) or int(count) < 1 or int(count) > tolerance.size() + 1:
			return null
		if is_elixir(content, item_id):
			result.taken[item_id] = int(count)
	for kind: Variant in saved.gains:
		var amount: Variant = saved.gains[kind]
		if not kind in KINDS or not content._whole(amount) or int(amount) > 100000:
			return null
		var most: Variant = data(content).kinds[kind].get("most")
		if most != null and int(amount) > int(most):
			return null
		result.gains[kind] = int(amount)
	return result

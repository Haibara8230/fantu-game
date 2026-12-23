extends RefCounted
## 应对 (docs/DUEL_REWORK_20261223.md): what makes each turn of a duel a decision. Operates on a
## Session's battle; combat.gd calls it at the few places where a turn turns on it.
##   破绽 (battle.poise): filled by attacks, by a blow stopped whole and by a move broken. Once full, the
##     opponent finishes what it is doing and is 失衡 (battle.staggered) for the player's whole next
##     turn: it plans nothing and takes `stagger` times the damage; then the count starts over.
##   打断: an art that `breaks` clears the opponent's shield and voids the first move it is still
##     preparing (BREAKABLE); a blow already wound up can only be stopped by a shield or by 失衡.
##   连击: a shield stops only `flurry` of each blow of a flurry, and stopping them opens nothing: the
##     answer is to strike back harder.
##   重复: the same art cast again in one turn does `repeat` of its effect and opens nothing.
##   预告 (battle.coming): the qi of the player's next turn is drawn one turn ahead and shown.
## Numbers: data/world.json rules.duel.tempo; an enemy may set its own `poise`. 天劫 has none of this.
const BREAKABLE := ["charge", "guard", "focus", "heal", "summon", "spirit"]

static func data(s) -> Dictionary:
	return s.content.rules.duel.tempo

## How much 破绽 the opponent must show before it loses its footing; 0 where the rule does not hold.
static func most(s) -> int:
	if s.battle.is_empty() or str(s.battle.get("context", "")) == "tribulation":
		return 0
	return int(s.content.enemies.get(str(s.battle.get("enemy_id", "")), {}).get("poise", data(s).poise))

static func staggered(s) -> bool:
	return bool(s.battle.get("staggered", false))

## The share more an opponent off its feet takes.
static func force(s) -> float:
	return float(data(s).stagger) if staggered(s) else 1.0

static func add(s, amount: int, cause: String) -> void:
	var full := most(s)
	if amount <= 0 or full <= 0 or staggered(s) or int(s.battle.get("poise", 0)) >= full:
		return
	s.battle.poise = mini(full, int(s.battle.get("poise", 0)) + amount)
	s.combat_events.append({"type": "poise", "cause": cause, "amount": amount, "poise": int(s.battle.poise), "most": full})

# --- The player's casts ---------------------------------------------------------------------------

## How often this art was cast already this turn.
static func casts(s, skill_id: String) -> int:
	return int(s.battle.get("turn_casts", {}).get(skill_id, 0))

## The share of its effect an art has if cast now.
static func share(s, skill_id: String) -> float:
	return 1.0 if casts(s, skill_id) == 0 else float(data(s).repeat)

static func note(s, skill_id: String) -> void:
	var counts: Dictionary = s.battle.get("turn_casts", {})
	counts[skill_id] = int(counts.get(skill_id, 0)) + 1
	s.battle.turn_casts = counts

## The index of the move an art that `breaks` would void now, or -1.
static func breakable(s) -> int:
	var plan: Array = s.battle.get("intent", [])
	for index: int in plan.size():
		if str(plan[index].get("kind", "")) in BREAKABLE:
			return index
	return -1

## Clears the shield and voids the move being prepared. Returns words for the log, "" when there was nothing.
static func break_open(s, art_name: String) -> String:
	var shield := int(s.battle.get("foe_shield", 0))
	var at := breakable(s)
	if shield <= 0 and at < 0:
		return ""
	s.battle.foe_shield = 0
	var text := "护罩" if shield > 0 else ""
	if at >= 0:
		var planned: Dictionary = s.battle.intent[at]
		text = str(planned.get("name", "招式"))
		s.battle.intent[at] = {"kind": "broken", "name": "%s（已被打断）" % text}
	s.combat_events.append({"type": "break", "name": art_name, "broken": text, "shield": shield})
	add(s, int(data(s).broken), "break")
	return "一指破去%s。" % ("对手的护罩" if at < 0 else "「%s」" % text)

# --- Turns ----------------------------------------------------------------------------------------

## The opponent's blows are done: a single blow (not a flurry) the shield stopped whole opens it.
static func judge(s, plan: Array, hp_before: int, shield_before: int) -> void:
	var blows := plan.filter(func(entry: Dictionary) -> bool: return str(entry.get("kind", "")) == "attack")
	if blows.is_empty() or blows.any(func(entry: Dictionary) -> bool: return int(entry.get("hits", 1)) > 1):
		return
	if int(s.player.hp) < hp_before or int(s.battle.get("shield", 0)) >= shield_before:
		return
	s.combat_events.append({"type": "parry"})
	add(s, int(data(s).blocked), "block")

## The turn passes to the player: 失衡 ends, or begins when enough 破绽 has shown.
static func turn(s) -> void:
	s.battle.erase("turn_casts")
	var full := most(s)
	if staggered(s):
		s.battle.erase("staggered")
		s.battle.poise = 0
	elif full > 0 and int(s.battle.get("poise", 0)) >= full:
		s.battle.staggered = true
		# What it had wound up is lost with its footing.
		s.battle.erase("charged")
		s.combat_events.append({"type": "stagger", "actor": "enemy"})

static func intent() -> Array:
	return [{"kind": "staggered", "name": "失衡，出不了手"}]

## Another of the pack steps up: it stands firm.
static func renew(s) -> void:
	for key: String in ["poise", "staggered"]:
		s.battle.erase(key)

# --- The qi to come -------------------------------------------------------------------------------

## Draws next turn's qi ahead, so that it can be shown and planned with.
static func foretell(s) -> void:
	s.battle.coming = s.Combat._draw(s, s.Combat.draw_count(s), s.Combat.player_weights(s))

## `count` orbs for the turn now beginning: those foretold first, more drawn when it is owed more.
static func hand(s, count: int) -> Array:
	var coming: Array = s.battle.get("coming", [])
	var dealt := coming.slice(0, count)
	if dealt.size() < count:
		dealt.append_array(s.Combat._draw(s, count - dealt.size(), s.Combat.player_weights(s)))
	return dealt

## The foretold orbs that will really come, as far as is known now (冰封, 缠绕, 聚气 counted).
static func forecast(s) -> Dictionary:
	var held: Dictionary = s.battle.get("player_status", {})
	var coming: Array = s.battle.get("coming", [])
	if held.has("frozen"):
		return {"orbs": [], "more": 0}
	var short := 0
	for key: String in ["slow", "entangle"]:
		# What ends with this turn no longer binds the next.
		if held.has(key) and int(held[key][1]) > 1:
			short += int(held[key][0])
	return {"orbs": coming.slice(0, maxi(1, coming.size() - short)), "more": int(s.battle.get("next_draw", 0))}

# --- Saves and data -------------------------------------------------------------------------------

static func valid_state(content, battle: Dictionary) -> bool:
	var poise: Variant = battle.get("poise", 0)
	if not (poise is int or poise is float) or float(poise) < 0.0 or float(poise) > 99.0 or float(poise) != floorf(float(poise)):
		return false
	if not battle.get("staggered", false) is bool:
		return false
	var coming: Variant = battle.get("coming", [])
	if not coming is Array or coming.size() > 64 or coming.any(func(orb: Variant) -> bool: return not orb is String or not content.technique_data.elements.has(orb)):
		return false
	var counts: Variant = battle.get("turn_casts", {})
	if not counts is Dictionary:
		return false
	for id: Variant in counts:
		if not id is String or content.technique(id).is_empty() or not (counts[id] is int or counts[id] is float) or float(counts[id]) < 1.0 or float(counts[id]) > 4096.0 or float(counts[id]) != floorf(float(counts[id])):
			return false
	return true

## JSON brings whole numbers back as floats.
static func normalize(battle: Dictionary) -> void:
	if battle.has("poise"):
		battle.poise = int(battle.poise)
	for id: String in battle.get("turn_casts", {}):
		battle.turn_casts[id] = int(battle.turn_casts[id])

static func valid_data(rules: Dictionary) -> bool:
	var found: Variant = rules.get("duel", {}).get("tempo")
	if not found is Dictionary:
		return false
	for key: String in ["poise", "blocked", "broken", "attack", "stagger", "repeat", "flurry"]:
		if not (found.get(key) is int or found.get(key) is float) or float(found[key]) <= 0.0:
			return false
	return float(found.repeat) <= 1.0 and float(found.flurry) <= 1.0 and float(found.stagger) >= 1.0

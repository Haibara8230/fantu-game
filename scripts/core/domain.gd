extends RefCounted
## 领域 (觅长生's 化神 domain): from 化神, the 道 the player merged with (player.deity.dao, deifying.gd)
## can be unfolded in a duel, once, for some qi (`cost`); it holds to the duel's end (battle.domain).
## What it does is its path's (data/forming.json deity.domain.paths), at full strength from 大道已成 and
## less at the shallower stages (`strength`, by the 道's stage now). The battle itself (paying, the
## orbs, the heal) is combat.gd's; this module only knows the numbers. No UI, filesystem or random draws.
const Forming = preload("res://scripts/core/forming.gd")
# Effects counted in whole orbs or turns; the others are shares (of damage, or of the health cap).
const COUNTS := ["orbs", "turn_orbs", "foe_short", "cap", "draw"]
const SHARES := ["damage", "turn_heal", "heal", "shield", "press"]
const ELEMENTS := ["metal", "wood", "water", "fire", "earth"]

static func rules(content) -> Dictionary:
	return content.forming_data.deity.domain

## Whether a 道 has a domain, so may be merged with at all.
static func has_path(content, path: String) -> bool:
	return rules(content).paths.has(path)

## The 道 whose domain the player holds: the merged one from 化神 on, or "".
static func path_of(s) -> String:
	var deity: Variant = s.player.get("deity", {})
	if int(s.player.get("realm", 0)) < 4 or not deity is Dictionary or not has_path(s.content, str(deity.get("dao", ""))):
		return ""
	return str(deity.dao)

static func name_of(s, path: String = "") -> String:
	var chosen := path if not path.is_empty() else path_of(s)
	return str(rules(s.content).paths.get(chosen, {}).get("name", ""))

## How much of the domain answers now: by the merged 道's stage.
static func strength(s, path: String = "") -> float:
	var chosen := path if not path.is_empty() else path_of(s)
	if chosen.is_empty():
		return 0.0
	var by_stage: Array = rules(s.content).strength
	return float(by_stage[clampi(s.Dao.stage_of(s, chosen), 0, by_stage.size() - 1)])

## One effect of the domain at its present strength: a whole number for COUNTS (at least one, if it
## has any), a share otherwise.
static func amount(s, key: String, path: String = "") -> float:
	var chosen := path if not path.is_empty() else path_of(s)
	var base := float(rules(s.content).paths.get(chosen, {}).get(key, 0))
	if base <= 0.0:
		return 0.0
	var scaled := base * strength(s, chosen)
	return float(maxi(1, int(round(scaled)))) if key in COUNTS else scaled

## Whether the domain is unfolded in the current duel.
static func active(s) -> bool:
	return not s.battle.is_empty() and not str(s.battle.get("domain", "")).is_empty()

## An effect while the domain holds, else nothing.
static func held(s, key: String) -> float:
	return amount(s, key, str(s.battle.domain)) if active(s) else 0.0

static func held_count(s, key: String) -> int:
	return int(held(s, key))

## The share an art's damage rises by inside the domain: a 五行 domain its own element's arts, 剑 the
## sword arts, 神 the arts of the 神 path.
static func damage_share(s, art: Dictionary) -> float:
	if not active(s):
		return 0.0
	var path := str(s.battle.domain)
	var fits := false
	if path in ELEMENTS:
		fits = str(art.get("element", "")) == path
	elif path == "sword":
		fits = s.Dao.is_sword(art)
	elif path == "spirit":
		fits = "spirit" in s.Dao.paths_for(art)
	return held(s, "damage") if fits else 0.0

## The orbs that come with the domain each turn (a 五行 domain's own element).
static func turn_orbs(s) -> Array:
	var orbs: Array = []
	if active(s) and str(s.battle.domain) in ELEMENTS:
		for count: int in held_count(s, "turn_orbs"):
			orbs.append(str(s.battle.domain))
	return orbs

## "立刻吸收 2 颗火灵气，每回合多吸 1 颗，火属性神通伤害 +12%" and the like, at the present strength.
static func describe(s, path: String = "") -> String:
	var chosen := path if not path.is_empty() else path_of(s)
	if chosen.is_empty():
		return ""
	var parts: Array[String] = []
	var element_name := str(s.content.technique_data.elements.get(chosen, {}).get("name", ""))
	if amount(s, "heal", chosen) > 0.0:
		parts.append("立刻回复 %d%% 气血" % int(round(amount(s, "heal", chosen) * 100.0)))
	if amount(s, "shield", chosen) > 0.0:
		parts.append("得气血上限 %d%% 的护罩" % int(round(amount(s, "shield", chosen) * 100.0)))
	if amount(s, "orbs", chosen) > 0.0:
		parts.append("立刻吸收 %d 颗%s灵气" % [int(amount(s, "orbs", chosen)), element_name])
	if amount(s, "turn_orbs", chosen) > 0.0:
		parts.append("此后每回合多吸 %d 颗%s灵气" % [int(amount(s, "turn_orbs", chosen)), element_name])
	if amount(s, "cap", chosen) > 0.0:
		parts.append("灵气上限 +%d" % int(amount(s, "cap", chosen)))
	if amount(s, "draw", chosen) > 0.0:
		parts.append("每回合多吸 %d 颗灵气" % int(amount(s, "draw", chosen)))
	if amount(s, "turn_heal", chosen) > 0.0:
		parts.append("每回合回复 %d%% 气血" % int(round(amount(s, "turn_heal", chosen) * 100.0)))
	if amount(s, "foe_short", chosen) > 0.0:
		parts.append("对手每回合少吸 %d 颗灵气" % int(amount(s, "foe_short", chosen)))
	if amount(s, "press", chosen) > 0.0:
		parts.append("对手出手轻 %d%%" % int(round(amount(s, "press", chosen) * 100.0)))
	if amount(s, "damage", chosen) > 0.0:
		var kind := "剑类" if chosen == "sword" else ("神系" if chosen == "spirit" else element_name + "属性")
		parts.append("%s神通伤害 +%d%%" % [kind, int(round(amount(s, "damage", chosen) * 100.0))])
	return "，".join(parts)

static func valid_data(content) -> bool:
	var rule: Variant = content.forming_data.get("deity", {}).get("domain")
	if not rule is Dictionary or not Forming._valid_cost(rule.get("cost")):
		return false
	var by_stage: Variant = rule.get("strength")
	if not by_stage is Array or by_stage.size() != content.dao_data.stages.size() + 1:
		return false
	for value: Variant in by_stage:
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) < 0.0 or float(value) > 5.0:
			return false
	var paths: Variant = rule.get("paths")
	if not paths is Dictionary or paths.is_empty():
		return false
	for path: Variant in paths:
		var effect: Variant = paths[path]
		if not content.dao_data.paths.has(path) or not effect is Dictionary or not effect.get("name") is String:
			return false
		var any := false
		for key: Variant in effect:
			if key == "name":
				continue
			if not key in COUNTS + SHARES or not (effect[key] is int or effect[key] is float) or not is_finite(float(effect[key])) or float(effect[key]) <= 0.0 or float(effect[key]) > (20.0 if key in COUNTS else 5.0):
				return false
			any = true
		if not any:
			return false
	return true

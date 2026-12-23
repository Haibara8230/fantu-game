extends RefCounted
## Techniques, equipment and lineage, and the bonuses they give. Operates on a Session.
## player.learned lists every technique known; player.arts (up to rules.art_slots) are usable in duels
## and player.methods (up to rules.method_slots) are passive 心法. The first 心法 is the 主修 (after 觅长生):
## only it gives the cultivation and retreat bonuses (`main_method.main_only`), and it gives a cultivation
## of its tier besides (`main_method.cultivation`); the others are 辅修, for the duel and the rest. A
## retreat also gathers 感悟 of the 主修's 道 (main_thoughts). player.equipment holds one item id
## per slot; equipped items leave the 行囊 and return to it when taken off.
const Talents = preload("res://scripts/core/talents.gd")
const Layers = preload("res://scripts/core/layers.gd")
const Gear = preload("res://scripts/core/gear.gd")
## world.flags key (+ technique id) of a 玉简 the hall has handed out.
const SLIP_FLAG := "hall_slip:"

## Totals from 心法, equipment and talents: attack, max_hp, max_qi, defense, cultivation, element_damage
## {element|"*": x}, and the talents' max_hp_percent and max_qi_percent of the stage's caps; the 无相
## 心法's humble_rate and room_rate (cultivation.gd place_rate) and poison_ward (combat.gd).
static func bonuses(s, holder: Dictionary = {}) -> Dictionary:
	if holder.is_empty():
		holder = s.player
	var total := {"attack": 0, "max_hp": 0, "max_qi": 0, "defense": 0.0, "cultivation": 0.0, "element_damage": {}, "max_hp_percent": 0, "max_qi_percent": 0, "dun_speed": 0.0, "encounter": 0.0, "orb_tide": 0, "humble_rate": 0.0, "room_rate": 0.0, "poison_ward": 0.0, "thought_scale": 0.0, "turn_heal": 0.0}
	for key: String in Talents.ORB_KEYS:
		total[key] = 0
	_add_talents(s, total, holder.get("talents", []) + holder.get("flaws", []), int(holder.get("realm", 0)))
	var sources: Array[Dictionary] = []
	# 心法 count at the layer held: the player keeps their layers (layers.gd), anyone else holds theirs at
	# their realm's cap.
	var layers: Variant = holder.get("layers")
	var main_rule: Dictionary = s.content.technique_data.main_method
	var methods: Array = holder.get("methods", [])
	for index: int in methods.size():
		var technique_id := str(methods[index])
		var method: Dictionary = Layers.held_in(s.content, layers, technique_id, int(holder.get("realm", 0))) if layers is Dictionary else Layers.at_realm(s.content, technique_id, int(holder.get("realm", 0)))
		# A 散修's own 心法 (《无相聚气诀》) does not turn for one who has joined a sect.
		if method.is_empty() or (bool(method.get("wanderer", false)) and not str(holder.get("affiliation", "")).is_empty()):
			continue
		var stats: Dictionary = method.passive.duplicate()
		# Its 质变层 (arsenal.gd marks) count with it.
		var marks: Dictionary = method.get("mark_passive", {})
		for key: String in marks:
			stats[key] = stats.get(key, 0) + marks[key]
		if index == 0:
			stats["cultivation"] = float(stats.get("cultivation", 0.0)) + float(main_rule.cultivation[clampi(int(method.tier), 1, main_rule.cultivation.size()) - 1])
		else:
			for key: Variant in main_rule.main_only:
				stats.erase(key)
		sources.append({"stats": stats, "element": method.element})
	for slot: String in holder.get("equipment", {}):
		# The player's pieces may be instances with their 祭炼 (gear.gd).
		var gear: Dictionary = Gear.item_in(s.content, holder.get("gear", {}), str(holder.equipment[slot]))
		if gear.is_empty():
			continue
		# A piece above the holder's realm gives only what they can draw on (驾驭度, arsenal.gd).
		var held: Dictionary = s.Arsenal.wielded(s.content, gear, int(holder.get("realm", 0)))
		if bool(held.usable):
			sources.append({"stats": held.stats, "element": "*" if gear.element == "none" else gear.element})
	for source: Dictionary in sources:
		for key: String in source.stats:
			if key == "element_damage":
				total.element_damage[source.element] = float(total.element_damage.get(source.element, 0.0)) + float(source.stats[key])
			elif key == "orb_weight":
				# An element drawn more often: the 心法's or the 法宝's own element (none for plain gear).
				if total.has("orb_" + str(source.element)):
					total["orb_" + str(source.element)] = int(total["orb_" + str(source.element)]) + int(source.stats[key])
			elif key in ["defense", "cultivation", "dun_speed", "encounter", "humble_rate", "room_rate", "poison_ward", "thought_scale", "turn_heal"]:
				total[key] = float(total[key]) + float(source.stats[key])
			else:
				total[key] = int(total[key]) + int(source.stats[key])
	return total

## Talents' share of the totals: percentages become fractions; health and qi stay percentages of the
## stage's caps (refresh_realm_stats).
## The flat 攻击 of talents grows with the realm (talents.gd realm_scale).
static func _add_talents(s, total: Dictionary, ids: Array, realm: int) -> void:
	var mods: Dictionary = Talents.sum(s.content, ids)
	total.attack = int(total.attack) + Talents.flat(s.content, int(mods.get("attack", 0)), realm)
	total.defense = float(total.defense) + float(mods.get("defense", 0)) / 100.0
	total.cultivation = float(total.cultivation) + float(mods.get("cultivation", 0)) / 100.0
	total.max_hp_percent = int(mods.get("max_hp", 0))
	total.max_qi_percent = int(mods.get("max_qi", 0))
	for key: String in Talents.ORB_KEYS:
		total[key] = int(total[key]) + int(mods.get(key, 0))
	for key: String in mods:
		if key.begins_with("damage_"):
			var element := "*" if key == "damage_all" else key.trim_prefix("damage_")
			total.element_damage[element] = float(total.element_damage.get(element, 0.0)) + float(mods[key]) / 100.0

static func attack_bonus(s) -> int:
	return int(s.stage_stats().attack_bonus) + int(bonuses(s).attack)

## Share of incoming damage avoided by equipment and talents, capped at half.
static func defense(s) -> float:
	return minf(0.5, float(bonuses(s).defense))

## Damage multiplier for a technique: element bonuses, plus a little extra when it matches a spirit root.
static func element_multiplier(s, t: Dictionary) -> float:
	var damage: Dictionary = bonuses(s).element_damage
	var multiplier := 1.0 + float(damage.get(t.element, 0.0)) + float(damage.get("*", 0.0))
	if t.element in s.player.get("roots", []):
		multiplier += float(s.content.technique_data.root_bonus)
	return multiplier

## What a journey begins with: the wanderer's three 气 arts, which any element's qi casts, and for the
## first spirit root its small art and its 印 (rules.duel.starter).
static func starter_skills(s) -> Array[String]:
	var result: Array[String] = []
	for skill_id: Variant in s.content.sects.wanderer.skills:
		result.append(str(skill_id))
	var roots: Array = s.player.get("roots", [])
	if not roots.is_empty():
		for skill_id: Variant in s.content.rules.duel.starter.get(str(roots[0]), []):
			if not str(skill_id) in result:
				result.append(str(skill_id))
	return result

## The arts in the duel: those slotted, and the worn weapon's own (破阵枪 with a spear) after them.
static func active_skills(s) -> Array[String]:
	var result: Array[String] = []
	for id: Variant in s.player.get("arts", []):
		result.append(str(id))
	var own := str(s.Combat.weapon_base(s).get("art", ""))
	if not own.is_empty() and not own in result:
		result.append(own)
	return result

## Why the player cannot learn this technique now, or "".
static func learn_block(s, technique_id: String) -> String:
	var t: Dictionary = s.content.technique(technique_id)
	if t.is_empty():
		return "此法无从参悟。"
	if technique_id in s.player.learned:
		return "你已习得此法。"
	# A tier up to two realms beyond can be begun, its layers capped (layers.gd); three is too far.
	if Layers.cap(s.content, t, int(s.player.realm)) < 1:
		return "%s之法，境界相差太远，需达到%s方可参悟。" % [t.tier_name, s.content.realm_title(int(t.min_realm) - int(Layers.rule(s.content).blocked_gap) + 1, 0)]
	var understanding: String = s.Dao.learning_block(s, t)
	if not understanding.is_empty():
		return understanding
	return s.blocked()

## Studies a technique for its tier's days; the new technique goes into a free slot if there is one.
static func _study(s, technique_id: String) -> Dictionary:
	var t: Dictionary = s.content.technique(technique_id)
	var passed: Dictionary = s.advance_days(s.study_days(t))
	Layers.Cultivation.pay_rent(s, int(passed.elapsed))
	if not s.ended.is_empty():
		return passed
	s.Dao.after_learning(s, t)
	s.player.learned.append(technique_id)
	Layers.begin(s, technique_id)
	var slots: Array = s.player.arts if t.slot == "art" else s.player.methods
	if slots.size() < int(s.content.rules.art_slots if t.slot == "art" else s.content.rules.method_slots):
		slots.append(technique_id)
	s.refresh_realm_stats()
	passed.text = s.log_event("learn", {"technique": technique_id, "days": passed.elapsed}, int(t.tier) >= 3) + s.mended(int(passed.elapsed))
	return passed

## Studies the technique written in a jade slip from the 行囊.
static func study_manual(s, item_id: String) -> String:
	var manual: Dictionary = s.content.item(item_id)
	if manual.get("category", "") != "manual" or s.item_count(item_id) < 1:
		return "行囊里没有这枚玉简。"
	var reason := learn_block(s, manual.teaches)
	if reason.is_empty():
		reason = Layers.seclusion_block(s, s.study_days(s.content.technique(str(manual.teaches))))
	if not reason.is_empty():
		return reason
	s.remove_item(item_id, 1)
	var passed := _study(s, manual.teaches)
	return s.conclude(str(passed.get("text", "")), passed)

## Techniques taught by the scene here (the sect's 传功堂).
static func teachings(s) -> Array[String]:
	var result: Array[String] = []
	if not s.available_here("teach"):
		return result
	for spot: Dictionary in s.content.locations[s.player.location].spots:
		for technique_id: String in spot.get("teach", []):
			result.append(technique_id)
	return result

## The hall hands out the 玉简 of what it teaches, once each; it is studied in seclusion (study_manual).
static func slip_block(s, technique_id: String) -> String:
	if not technique_id in teachings(s):
		return "这里不传授此法。"
	if technique_id in s.player.learned:
		return "你已习得此法。"
	if bool(s.world.flags.get(SLIP_FLAG + technique_id, false)):
		return "此法的玉简已领过；%s" % ("在行囊里，回静室领悟即可。" if s.item_count("j:" + technique_id) > 0 else "传功堂每门只发一枚。")
	return s.blocked()

static func take_slip(s, technique_id: String) -> String:
	var reason := slip_block(s, technique_id)
	if not reason.is_empty():
		return reason
	s.world.flags[SLIP_FLAG + technique_id] = true
	s.add_item("j:" + technique_id, 1)
	return s.finish(s.log_event("hall_slip", {"technique": technique_id}))

## Puts a learned technique into its slots, replacing `replace` when the slots are full.
static func equip_technique(s, technique_id: String, replace: String = "") -> String:
	var t: Dictionary = s.content.technique(technique_id)
	if not technique_id in s.player.learned or t.is_empty():
		return "尚未习得此法。"
	if not s.battle.is_empty():
		return "斗法中无法更换功法。"
	var slots: Array = s.player.arts if t.slot == "art" else s.player.methods
	var limit := int(s.content.rules.art_slots if t.slot == "art" else s.content.rules.method_slots)
	if technique_id in slots:
		return "此法已在运转。"
	# The one it replaces gives up its place (a new 主修 takes the 主修's).
	if slots.size() >= limit or replace in slots:
		if not replace in slots:
			return "栏位已满，请先选择要替换的功法。"
		slots[slots.find(replace)] = technique_id
	else:
		slots.append(technique_id)
	s.refresh_realm_stats()
	return s.finish("改为运转%s。" % t.name)

## Makes a 心法 already turning the 主修: it moves to the first slot, the rest after it in their order.
static func make_main(s, technique_id: String) -> String:
	if not s.battle.is_empty():
		return "斗法中无法更换功法。"
	if not technique_id in s.player.methods:
		return "此法并未运转。"
	if s.player.methods[0] == technique_id:
		return "此法已是主修。"
	s.player.methods.erase(technique_id)
	s.player.methods.insert(0, technique_id)
	s.refresh_realm_stats()
	return s.finish("改以%s为主修。" % s.content.technique(technique_id).name)

## The 主修 held, or {}.
static func main_method(s) -> Dictionary:
	return s.held_technique(str(s.player.methods[0])) if not s.player.get("methods", []).is_empty() else {}

## The 道 a 主修 gathers 感悟 of: its element's, else 气.
static func main_path(s) -> String:
	var method := main_method(s)
	var element := str(method.get("element", ""))
	return element if s.content.dao_data.paths.has(element) else "qi"

## 感悟 of the 主修's 道 a month of retreat gathers: by its tier, the less the fewer of its layers held.
static func main_thoughts(s) -> int:
	var method := main_method(s)
	if method.is_empty():
		return 0
	var rule: Dictionary = s.content.technique_data.main_method
	var depth := float(int(method.get("layer", 1))) / float(maxi(1, int(method.get("layers", 1))))
	var share := float(rule.layer_floor) + (1.0 - float(rule.layer_floor)) * depth
	return int(round(float(rule.thoughts[clampi(int(method.tier), 1, rule.thoughts.size()) - 1]) * share * (1.0 + float(bonuses(s).thought_scale))))

static func unequip_technique(s, technique_id: String) -> String:
	if not s.battle.is_empty():
		return "斗法中无法更换功法。"
	var t: Dictionary = s.content.technique(technique_id)
	var slots: Array = s.player.arts if t.get("slot", "art") == "art" else s.player.methods
	if not technique_id in slots:
		return "此法并未运转。"
	if t.get("slot", "art") == "art" and slots.size() <= 1:
		return "至少保留一门神通。"
	slots.erase(technique_id)
	s.refresh_realm_stats()
	return s.finish("停下了%s。" % t.name)

## Wears a piece from the 行囊: a plain one leaves its stack, an instance stays in player.gear and is
## only marked worn; what was worn goes back the same way.
static func equip_item(s, item_id: String) -> String:
	var gear: Dictionary = Gear.item(s, item_id)
	if gear.is_empty() or s.item_count(item_id) < 1:
		return "行囊里没有这件宝物。"
	if not s.battle.is_empty():
		return "斗法中无法更换宝物。"
	if not bool(s.Arsenal.wielded(s.content, gear, int(s.player.realm)).usable):
		return s.Arsenal.mastery_text(s.content, gear, int(s.player.realm))
	var worn := str(s.player.equipment.get(gear.slot, ""))
	if not Gear.is_instance(item_id):
		s.remove_item(item_id, 1)
	s.player.equipment[gear.slot] = item_id
	if not worn.is_empty():
		s.add_item(worn, 1)
	# A weapon's own art is practised from its first layer once it is first taken up (layers.gd).
	var own := str(s.content.equipment_data.bases.get(str(gear.get("id", "")).get_slice(":", 1), {}).get("art", ""))
	if not own.is_empty():
		Layers.begin(s, own)
	s.refresh_realm_stats()
	return s.finish("换上了%s。" % gear.name)

static func unequip_slot(s, slot: String) -> String:
	var worn := str(s.player.equipment.get(slot, ""))
	if worn.is_empty():
		return "此处没有佩戴宝物。"
	if not s.battle.is_empty():
		return "斗法中无法更换宝物。"
	var name := str(Gear.item(s, worn).get("name", ""))
	s.player.equipment[slot] = ""
	s.add_item(worn, 1)
	s.refresh_realm_stats()
	return s.finish("取下了%s。" % name)

## Why the lineage `sect_id` cannot be studied now, or "".
static func lineage_block(s, sect_id: String) -> String:
	if s.player.is_empty() or not s.content.sects.has(sect_id):
		return "未知门派。"
	if not s.battle.is_empty():
		return "斗法中无法更换传承。"
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return blocked
	# The lineage is studied in seclusion at the sect that keeps it: a chamber where the hall stands.
	if not s.available_here("study") or not Layers.seclusion_block(s).is_empty():
		return "请回%s的静室，在闭关卷轴的「领悟」页研习门派传承。" % s.content.locations[str(s.Sect.own(s).place)].name if s.Sect.member(s) else "须是宗门弟子，回本门静室研习门派传承。"
	if s.player.get("sect", "wanderer") == sect_id:
		return "你已在研习此传承。"
	if sect_id != home_lineage(s):
		return "传功堂只传本门传承；他派神通须得其玉简，或请人传授。"
	return ""

static func choose_sect(s, sect_id: String) -> String:
	var reason := lineage_block(s, sect_id)
	if not reason.is_empty():
		return reason
	# Studying the lineage takes its days, like any technique.
	var passed: Dictionary = s.advance_days(int(s.content.rules.lineage.study_days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	take_lineage(s, sect_id)
	return s.conclude(s.log_event("study_lineage", {"sect": sect_id, "days": passed.elapsed}, true), passed)

## The lineage the sect's 传功堂 teaches.
## The lineage the player's sect keeps in its hall: the sect's own, "" for a wanderer or a sect without one
## (the 入流 teach slips only).
static func home_lineage(s) -> String:
	var sect: String = s.affiliation()
	return sect if s.content.sects.has(sect) and sect != "wanderer" else ""

## Takes up a lineage at once: teaches its three arts and puts them in the art slots. The 传功堂 goes
## through choose_sect; the sect preview and tests use this directly.
## The lineage's arts go first in the slots; what else was in use follows while slots remain.
static func take_lineage(s, sect_id: String) -> void:
	s.player.sect = sect_id
	var kept: Array = s.player.arts.duplicate()
	s.player.arts = []
	for skill_id: String in s.content.sects[sect_id].skills:
		if not skill_id in s.player.learned:
			s.Dao.after_learning(s, s.content.technique(skill_id))
			s.player.learned.append(skill_id)
		Layers.begin(s, skill_id)
		s.player.arts.append(skill_id)
	for skill_id: Variant in kept:
		if not skill_id in s.player.arts and s.player.arts.size() < int(s.content.rules.art_slots):
			s.player.arts.append(skill_id)

## Effective changes if this carried piece replaced the same slot; never mutates player state.
static func equipment_comparison(s, item_id: String) -> Dictionary:
	var item: Dictionary = Gear.item(s, item_id)
	if item.is_empty() or not bool(s.Arsenal.wielded(s.content, item, int(s.player.realm)).usable):
		return {}
	var holder: Dictionary = s.player.duplicate()
	holder["equipment"] = s.player.equipment.duplicate()
	holder.equipment[str(item.slot)] = item_id
	var before := bonuses(s)
	var after := bonuses(s, holder)
	var before_caps: Dictionary = s.stat_caps(s.player)
	var after_caps: Dictionary = s.stat_caps(holder)
	for key: String in ["max_hp", "max_qi"]:
		before[key] = before_caps[key]
		after[key] = after_caps[key]
	before.defense = minf(0.5, float(before.defense))
	after.defense = minf(0.5, float(after.defense))
	var delta := {}
	for key: String in ["attack", "max_hp", "max_qi", "defense", "cultivation", "orb_cap", "orb_first"]:
		var change := float(after.get(key, 0)) - float(before.get(key, 0))
		if not is_zero_approx(change):
			delta[key] = change
	return delta

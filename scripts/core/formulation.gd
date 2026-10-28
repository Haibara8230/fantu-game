extends RefCounted
## The forge's material affinities and the 符 sigils (forge.gd, combat.gd). Herbs and recipes are
## alchemy.gd's.

static func whole(value: Variant, cap: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and float(value) >= 0 and float(value) <= cap

static func valid_data(content) -> bool:
	var data: Dictionary = content.formulation_data
	if not data.get("forge_affinities") is Dictionary or not data.get("sigils") is Dictionary:
		return false
	for family: Variant in data.forge_affinities:
		var choices: Variant = data.forge_affinities[family]
		if not content.equipment_data.materials.has(family) or not choices is Array or choices.any(func(id: Variant) -> bool: return not content.equipment_data.affixes.has(id)):
			return false
	for id: Variant in data.sigils:
		var rule: Variant = data.sigils[id]
		if not id in ["vermilion", "tiger"] or not rule is Dictionary or not rule.get("name") is String or not rule.get("text") is String or not rule.get("dao") in ["sigil_vermilion", "sigil_tiger"] or not (rule.get("scale") is int or rule.get("scale") is float) or float(rule.scale) < 1 or float(rule.scale) > 3:
			return false
		if not is_finite(float(rule.scale)):
			return false
		if id == "vermilion" and (not (rule.get("threshold") is int or rule.get("threshold") is float) or not is_finite(float(rule.threshold)) or float(rule.threshold) <= 0 or float(rule.threshold) > 1):
			return false
		if id == "tiger" and (not whole(rule.get("self_damage"), 100) or int(rule.self_damage) < 1):
			return false
	return true

extends RefCounted
## 炼丹, 丹毒 and the 灵田, after Mi Chang Sheng. Operates on a Session; the rules' numbers live in
## data/alchemy.json, the herbs in data/herbs.json.
## 炼丹 as 觅长生 has it: every herb has a tier (its power: 1, 3, 9, 36) and three natures — as the
## 主药, as a 辅药, and as the 药引 its 寒热. A furnace takes one main herb, two 辅药 and one 药引, at
## most 8 + its grade portions to a pill. A recipe asks only so much power of one main nature and of one
## or two aux natures, and a 药引 of so much power; which herbs give them is the brewer's choice (the
## recipe's `standard` herbs are only a suggestion). The 药引 must answer the 寒热 of the main and aux
## herbs — counted by kinds, not portions: the fewer of hot and cold, neutral when they are as many —
## and carry the power asked. A wrong or weak 药引, or two aux natures at war (强金 and 强木), make 废丹.
## Power beyond what is asked comes out as 药渣, one for each point. Herbs set out without a recipe
## make whatever recipe their natures meet (the best of them), and teach it.
## Several pills may be brewed at once (`batch`): every herb and the furnace's wear count once per pill.
## A carried furnace wears (`wear`): 1 a pill below its grade (nothing with 控火), 2 at its grade, 40 for
## each grade above; worn out, it bursts. A borrowed furnace (the place's) does not wear.
## On top of that sit this project's own odds: the recipe's, the furnace's, the place's help, practice,
## talents, the fire (武火 is riskier but finer) and a 控火符. A failed brew loses the herbs; under 武火
## the furnace bursts and burns too, unless a 控火符 held the fire. The draws come from the world seed,
## the day and the brews before, so loading a save does not change a brew's outcome.
## What a herb does in a place must be learned (player.herb_lore: {herb_id: ["main", "aux", "guide"]}):
## from a 草集 (a whole tier), the talents (`herb_lore`, every tier up to it), a recipe learned (its
## standard herbs where they stand) or a brew (the herbs where they stood).
## 丹毒: pills that carry it add to player.toxin, which fades by the day; a pill is refused while it
## would pass the limit, and toxin at a breakthrough costs a little of the odds.
## 灵田 (after 觅长生, batch 5): an inner disciple's 洞府 has plots by the field's grade, and a store of
## 灵气 (`qi`, raised by the estate's 灵眼 and 阵旗 when the field is the estate's) shared evenly among
## the plots that grow something: each grows at its share against `standard` (at most `share_most`), so
## the fewer planted, the faster each. A herb ripens when grown whole and yields its count (more on a
## better field); nothing is left to chance. A plot keeps how far it has grown ("grown", 0–1, as of
## "since"); whenever the plots planted or the 灵气 change, every plot's growth is counted up to that day
## first, so what is planted later never reaches back. A retreat where the field is tends it (tend):
## what ripens is gathered and the same herb planted again, all told on coming out.
## player.recipes lists the recipes known; player.practice counts brews per recipe; player.furnace_wear is
## the wear on the one furnace of each kind in use ({item_id: points}); player.toxin is the toxin as of
## player.toxin_day; player.field is {"grade", "plots": [{"herb", "day"} or {}]}.
const Talents = preload("res://scripts/core/talents.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const Elixirs = preload("res://scripts/core/elixirs.gd")
const ROLES := ["main", "aux", "guide"]
const ROLE_WORDS := {"main": "主", "aux": "辅", "guide": "引"}

static func data(s) -> Dictionary:
	return s.content.alchemy_data

static func recipe(s, recipe_id: String) -> Dictionary:
	return data(s).recipes.get(recipe_id, {})

static func knows(s, recipe_id: String) -> bool:
	return recipe_id in s.player.get("recipes", [])

## Learns a recipe (a 丹方 read, one taught, one found in the furnace); nothing when it is known. Its
## standard herbs' natures where they stand come with it.
static func learn(s, recipe_id: String) -> void:
	if knows(s, recipe_id) or not data(s).recipes.has(recipe_id):
		return
	s.player.recipes.append(recipe_id)
	var standard: Dictionary = recipe(s, recipe_id).standard
	for herb_id: String in standard.main:
		reveal(s, herb_id, "main")
	for slot: Dictionary in standard.aux:
		for herb_id: String in slot:
			reveal(s, herb_id, "aux")

## Known recipes, in the order of the data.
static func known(s) -> Array[String]:
	var result: Array[String] = []
	for recipe_id: String in data(s).recipes:
		if knows(s, recipe_id):
			result.append(recipe_id)
	return result

## The name of a tier: "一品".
static func tier_name(s, tier: int) -> String:
	return str(data(s).tiers[clampi(tier, 1, data(s).tiers.size()) - 1])

## What a recipe asks: "主药 活血 1 · 辅药 培元 2 · 药引 1".
static func needs_text(s, recipe_id: String) -> String:
	var r := recipe(s, recipe_id)
	var main: Array[String] = []
	for nature_id: String in r.main:
		main.append("%s %d" % [data(s).main_natures[nature_id], int(r.main[nature_id])])
	var aux: Array[String] = []
	for nature_id: String in r.aux:
		aux.append("%s %d" % [data(s).aux_natures[nature_id], int(r.aux[nature_id])])
	return "%s · 主药 %s · 辅药 %s · 药引药力 %d" % [tier_name(s, int(r.tier)), "、".join(main), "、".join(aux), int(r.guide)]

# --- Herbs and what is known of them ------------------------------------------------------------

## A herb's 寒热, its nature as a 药引: "cold", "hot" or "neutral".
static func nature(s, herb_id: String) -> String:
	return str(s.content.item(herb_id).get("nature", "neutral"))

static func power(s, herb_id: String) -> int:
	var tier := int(s.content.item(herb_id).get("tier", 1))
	return int(data(s).powers[clampi(tier, 1, data(s).powers.size()) - 1])

## What a herb gives in a role: the nature's id ("huoxue", "peiyuan", "cold").
static func role_nature(s, herb_id: String, role: String) -> String:
	if role == "guide":
		return nature(s, herb_id)
	return str(s.content.item(herb_id).get(role, ""))

## Its word: "活血", "培元", "寒".
static func nature_word(s, herb_id: String, role: String) -> String:
	var words: Dictionary = data(s).natures
	if role == "main":
		words = data(s).main_natures
	elif role == "aux":
		words = data(s).aux_natures
	return str(words.get(role_nature(s, herb_id, role), "？"))

## Whether the player knows what a herb does in a role.
static func herb_known(s, herb_id: String, role: String) -> bool:
	if int(s.content.item(herb_id).get("tier", 99)) <= int(s.talent_modifier("herb_lore")):
		return true
	return role in s.player.get("herb_lore", {}).get(herb_id, [])

## Learns what a herb does in a role.
static func reveal(s, herb_id: String, role: String) -> void:
	if s.content.item(herb_id).get("category", "") != "herb":
		return
	if not s.player.get("herb_lore") is Dictionary:
		s.player["herb_lore"] = {}
	var roles: Array = s.player.herb_lore.get(herb_id, [])
	if not role in roles:
		roles.append(role)
	s.player.herb_lore[herb_id] = roles

## A 草集 read: every herb of the tier, in every role.
static func learn_tier(s, tier: int) -> void:
	for herb_id: String in s.content.herbs_by_value():
		if int(s.content.item(herb_id).get("tier", 0)) == tier:
			for role: String in ROLES:
				reveal(s, herb_id, role)

## "一品 · 药力 1 · 活血（主） 培元（辅） 平（引）", with "？" for what is not known.
static func herb_text(s, herb_id: String) -> String:
	var parts: Array[String] = []
	for role: String in ROLES:
		parts.append("%s（%s）" % [nature_word(s, herb_id, role) if herb_known(s, herb_id, role) else "？", ROLE_WORDS[role]])
	return "%s · 药力 %d · %s" % [tier_name(s, int(s.content.item(herb_id).get("tier", 1))), power(s, herb_id), " ".join(parts)]

# --- The plan -----------------------------------------------------------------------------------

## The slots of a plan that hold a herb: [[role, herb_id, portions]], the main herb first.
## Anything not shaped so is left out.
static func slots(plan: Dictionary) -> Array:
	var result: Array = []
	var aux: Variant = plan.get("aux", [])
	for entry: Array in [["main", plan.get("main", {})]] + (aux.map(func(slot: Variant) -> Array: return ["aux", slot]) if aux is Array else []) + [["guide", plan.get("guide", {})]]:
		var slot: Variant = entry[1]
		if slot is Dictionary and not str(slot.get("herb", "")).is_empty() and (slot.get("count") is int or slot.get("count") is float) and int(slot.count) > 0:
			result.append([entry[0], str(slot.herb), int(slot.count)])
	return result

static func batch(plan: Dictionary) -> int:
	return maxi(1, int(plan.get("batch", 1)))

## The herbs a plan takes, every pill of the batch: {herb_id: count}.
static func cost(s, plan: Dictionary) -> Dictionary:
	var herbs := {}
	for slot: Array in slots(plan):
		herbs[slot[1]] = int(herbs.get(slot[1], 0)) + int(slot[2]) * batch(plan)
	return herbs

## Portions to one pill.
static func portions(plan: Dictionary) -> int:
	var total := 0
	for slot: Array in slots(plan):
		total += int(slot[2])
	return total

## What the herbs give, one pill's worth, and what the furnace makes of it:
## {"main": {nature: power}, "aux": {nature: power}, "guide": {"nature", "power"}, "hot", "cold" (kinds),
## "wanted" (the 寒热 the 药引 must have), "balanced", "conflict" ([nature, nature] or []), "recipe" (the
## one met, or ""), "short" ([[word, have, need]] of the main and aux natures the recipe aimed at
## asks), "dregs", "outcome" ("pill", "waste" or "short"), "tier"}.
static func assess(s, plan: Dictionary) -> Dictionary:
	var result := {"main": {}, "aux": {}, "guide": {"nature": "", "power": 0}, "hot": 0, "cold": 0, "conflict": [], "short": [], "dregs": 0, "recipe": "", "tier": 1}
	var kinds := {}
	for slot: Array in slots(plan):
		var role := str(slot[0])
		var herb_id := str(slot[1])
		var given := int(slot[2]) * power(s, herb_id)
		if role == "guide":
			result.guide = {"nature": nature(s, herb_id), "power": int(result.guide.power) + given}
			continue
		var given_nature := role_nature(s, herb_id, role)
		result[role][given_nature] = int(result[role].get(given_nature, 0)) + given
		kinds[herb_id] = nature(s, herb_id)
		result.tier = maxi(int(result.tier), int(s.content.item(herb_id).get("tier", 1)))
	for herb_nature: Variant in kinds.values():
		if str(herb_nature) in ["hot", "cold"]:
			result[str(herb_nature)] = int(result[str(herb_nature)]) + 1
	result.wanted = "neutral" if int(result.hot) == int(result.cold) else ("hot" if int(result.hot) < int(result.cold) else "cold")
	for pair: Array in data(s).conflicts:
		if result.aux.has(str(pair[0])) and result.aux.has(str(pair[1])):
			result.conflict = pair
			break
	var aimed := str(plan.get("recipe", ""))
	if aimed.is_empty():
		aimed = _met(s, result)
	if not aimed.is_empty():
		var aimed_recipe := recipe(s, aimed)
		result.tier = int(aimed_recipe.tier)
		for role: String in ["main", "aux"]:
			var words: Dictionary = data(s).main_natures if role == "main" else data(s).aux_natures
			for need_nature: String in aimed_recipe[role]:
				if int(result[role].get(need_nature, 0)) < int(aimed_recipe[role][need_nature]):
					result.short.append([str(words[need_nature]), int(result[role].get(need_nature, 0)), int(aimed_recipe[role][need_nature])])
		if _meets(s, result, aimed):
			result.recipe = aimed
	result.balanced = not str(result.guide.nature).is_empty() and str(result.guide.nature) == str(result.wanted) and (aimed.is_empty() or int(result.guide.power) >= int(recipe(s, aimed).guide))
	if str(result.recipe).is_empty() or not bool(result.balanced) or not result.conflict.is_empty():
		result.outcome = "short" if not str(plan.get("recipe", "")).is_empty() and not result.short.is_empty() else "waste"
		return result
	result.outcome = "pill"
	var met := recipe(s, str(result.recipe))
	var dregs := 0
	for role: String in ["main", "aux"]:
		for given_nature: String in result[role]:
			dregs += int(result[role][given_nature]) - int(met[role].get(given_nature, 0))
	result.dregs = dregs + int(result.guide.power) - int(met.guide)
	return result

## Whether what the herbs give meets a recipe's main and aux natures (the 药引 aside).
static func _meets(s, given: Dictionary, recipe_id: String) -> bool:
	var r := recipe(s, recipe_id)
	if r.is_empty():
		return false
	for role: String in ["main", "aux"]:
		for need_nature: String in r[role]:
			if int(given[role].get(need_nature, 0)) < int(r[role][need_nature]):
				return false
	return true

## The recipe herbs set out freely make: the highest tier met, then the one asking most.
static func _met(s, given: Dictionary) -> String:
	var best := ""
	var best_rank := -1
	for recipe_id: String in data(s).recipes:
		if not _meets(s, given, recipe_id):
			continue
		var r := recipe(s, recipe_id)
		var asked := 0
		for role: String in ["main", "aux"]:
			for need_nature: String in r[role]:
				asked += int(r[role][need_nature])
		var rank := int(r.tier) * 1000000 + asked
		if rank > best_rank:
			best = recipe_id
			best_rank = rank
	return best

# --- Furnaces ----------------------------------------------------------------------------------

## The place's furnace and help here ({"name", "success", "fee", "grade", ...}), or {} where nobody
## brews. 长青's 丹坊 lends its furnace free to its 客卿 (guest.gd).
static func place(s) -> Dictionary:
	if not s.available_here("alchemy"):
		return {}
	# One's own 丹房 (estate.gd): its furnace lent free.
	if s.Estate.room_here(s, "alchemy"):
		var own: Dictionary = s.content.estate_data.rooms.alchemy.furnace
		return {"name": str(own.name), "success": int(own.success), "fee": 0, "grade": int(own.grade)}
	var here: Dictionary = data(s).places.get(str(s.player.location), {})
	if s.Guest.perk_here(s, "alchemy_free") and int(here.get("fee", 0)) > 0:
		here = here.duplicate()
		here.fee = 0
	return here

## What is left of a carried furnace.
static func durability(s, item_id: String) -> int:
	return int(data(s).wear.durability) - int(s.player.get("furnace_wear", {}).get(item_id, 0))

## The furnaces to brew in: every kind carried, the best first, then the place's own ("").
## [{"name", "item", "grade", "success", "fine", "durability" (-1 for the place's)}].
static func furnaces(s) -> Array:
	var carried: Array = []
	for item_id: String in s.player.get("items", {}):
		var stats: Dictionary = s.content.item(item_id).get("furnace", {})
		if not stats.is_empty() and s.item_count(item_id) > 0:
			carried.append({"name": str(s.content.item(item_id).name), "item": item_id, "grade": int(stats.grade), "success": int(stats.success), "fine": int(stats.fine), "durability": durability(s, item_id)})
	carried.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.grade) > int(b.grade) or (int(a.grade) == int(b.grade) and int(a.success) + int(a.fine) > int(b.success) + int(b.fine)))
	var here := place(s)
	carried.append({"name": str(here.get("name", "公用丹炉")), "item": "", "grade": int(here.get("grade", 1)), "success": 0, "fine": 0, "durability": -1})
	return carried

## The furnace a plan uses: the one it names, else the best.
static func furnace(s, plan: Dictionary = {}) -> Dictionary:
	var options := furnaces(s)
	var wanted := str(plan.get("furnace", options[0].item))
	for option: Dictionary in options:
		if str(option.item) == wanted:
			return option
	return options[0]

static func capacity(s, plan: Dictionary) -> int:
	return int(data(s).capacity_base) + int(furnace(s, plan).grade)

## The wear one pill of `tier` leaves on a furnace: none on a borrowed one.
static func wear_of(s, tier: int, used: Dictionary) -> int:
	if str(used.item).is_empty():
		return 0
	var rule: Dictionary = data(s).wear
	var grade := int(used.grade)
	if tier < grade:
		return 0 if s.Dao.value(s, "fire_control") > 0.0 else int(rule.below)
	if tier == grade:
		return int(rule.same)
	return int(rule.above) * (tier - grade)

# --- Planning ----------------------------------------------------------------------------------

## The plan a brew starts from: the recipe's standard herbs, a fitting 药引 held, one pill, the best
## furnace, a gentle fire and no talisman. "" sets out an empty furnace, to fill freely.
static func default_plan(s, recipe_id: String) -> Dictionary:
	var plan := {"recipe": recipe_id, "main": {"herb": "", "count": 0}, "aux": [], "guide": {"herb": "", "count": 0}, "batch": 1, "fire": "gentle", "aid": ""}
	var r := recipe(s, recipe_id)
	if not r.is_empty():
		for herb_id: String in r.standard.main:
			plan.main = {"herb": herb_id, "count": int(r.standard.main[herb_id])}
		for slot: Dictionary in r.standard.aux:
			for herb_id: String in slot:
				plan.aux.append({"herb": herb_id, "count": int(slot[herb_id])})
	plan.furnace = str(furnace(s).item)
	fit_guide(s, plan)
	return plan

## Puts in the cheapest 药引 held that answers the 寒热 and carries the power asked (none when nothing
## held does).
static func fit_guide(s, plan: Dictionary) -> void:
	plan.guide = {"herb": "", "count": 0}
	var given := assess(s, plan)
	var need := int(recipe(s, str(plan.get("recipe", ""))).get("guide", 1))
	var taken := cost(s, plan)
	for herb_id: String in guide_options(s):
		var count := int(ceil(float(need) / float(power(s, herb_id))))
		if nature(s, herb_id) == str(given.wanted) and s.item_count(herb_id) - int(taken.get(herb_id, 0)) >= count * batch(plan):
			plan.guide = {"herb": herb_id, "count": count}
			return

## Herbs held, cheapest first.
static func guide_options(s) -> Array[String]:
	var result: Array[String] = []
	for herb_id: String in s.content.herbs_by_value():
		if s.item_count(herb_id) > 0:
			result.append(herb_id)
	return result

## Talismans held that help a brew (控火符), item ids.
static func aids(s) -> Array[String]:
	var result: Array[String] = []
	for item_id: String in s.content.items:
		if s.content.items[item_id].has("aid") and s.item_count(item_id) > 0:
			result.append(item_id)
	return result

## Whether the 药引 answers the 寒热 and carries the power asked.
static func balanced(s, plan: Dictionary) -> bool:
	return bool(assess(s, plan).balanced)

## Why the plan cannot be brewed now, or "". Aimed at a recipe, a plan that would only make 废丹 is
## refused; set out freely, anything may go in.
static func block(s, plan: Dictionary) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	var here := place(s)
	if here.is_empty():
		return "此地无处开炉。"
	if here.has("needs_met") and not bool(s.world.people.get(str(here.needs_met), {}).get("met", false)):
		return "与%s素不相识，借不到药炉。" % s.content.people[str(here.needs_met)].name
	var recipe_id := str(plan.get("recipe", ""))
	if not recipe_id.is_empty() and not knows(s, recipe_id):
		return "你还不会这张丹方。"
	if slots(plan).is_empty() or str(slots(plan)[0][0]) != "main":
		return "须投入主药。"
	for slot: Array in slots(plan):
		if s.content.item(str(slot[1])).get("category", "") != "herb" or int(slot[2]) < 1:
			return "丹炉里只能放灵草。"
	if not plan.get("aux", []) is Array or plan.aux.size() > 2:
		return "辅药至多两味。"
	if not (plan.get("batch", 1) is int or plan.get("batch", 1) is float) or int(plan.get("batch", 1)) < 1:
		return "炼几枚须是整数。"
	if batch(plan) > int(data(s).batch_most):
		return "一炉至多炼 %d 枚。" % int(data(s).batch_most)
	var herbs := cost(s, plan)
	for herb_id: String in herbs:
		if s.item_count(herb_id) < int(herbs[herb_id]):
			return "药材不足：%s需要 %d 株。" % [s.content.item(herb_id).name, int(herbs[herb_id])]
	if portions(plan) > capacity(s, plan):
		return "这口丹炉一枚丹至多放 %d 份药材，此方要 %d 份。" % [capacity(s, plan), portions(plan)]
	var given := assess(s, plan)
	var used := furnace(s, plan)
	if int(given.tier) > int(used.grade) + 2:
		return "%s是%s丹炉，炼不了%s丹药。" % [used.name, tier_name(s, int(used.grade)), tier_name(s, int(given.tier))]
	if not recipe_id.is_empty():
		if not given.short.is_empty():
			return "%s不足：%d / %d。" % given.short[0]
		if not given.conflict.is_empty():
			return "辅药%s与%s相克，必成废丹。" % [data(s).aux_natures[given.conflict[0]], data(s).aux_natures[given.conflict[1]]]
		if str(given.guide.nature).is_empty():
			return "须放一味%s性药引，药力至少 %d。" % [data(s).natures[given.wanted], int(recipe(s, recipe_id).guide)]
		if str(given.guide.nature) != str(given.wanted):
			return "寒热不平：药引须%s性，必成废丹。" % data(s).natures[given.wanted]
		if not bool(given.balanced):
			return "药引药力不足：%d / %d，必成废丹。" % [int(given.guide.power), int(recipe(s, recipe_id).guide)]
	if not data(s).fires.has(str(plan.get("fire", ""))):
		return "火候不明。"
	var aid := str(plan.get("aid", ""))
	if not aid.is_empty() and (not s.content.item(aid).has("aid") or s.item_count(aid) < 1):
		return "行囊里没有此符。"
	if int(s.player.stones) < int(here.get("fee", 0)):
		return "灵石不足：借炉需要 %d 灵石。" % int(here.fee)
	return ""

## A plan's chances: {"success", "fine", "yield": [least, most], "balanced", "days", "fee", "furnace",
## "parts": [[label, points]] of the success, "burst", "outcome", "pill", "dregs", "wear", "breaks",
## "assess"}.
static func odds(s, plan: Dictionary) -> Dictionary:
	var rules := data(s)
	var given := assess(s, plan)
	var recipe_id := str(given.recipe) if not str(given.recipe).is_empty() else str(plan.get("recipe", ""))
	var r := recipe(s, recipe_id)
	var used := furnace(s, plan)
	var fire: Dictionary = rules.fires.get(str(plan.get("fire", "gentle")), rules.fires.gentle)
	var aid: Dictionary = s.content.item(str(plan.get("aid", ""))).get("aid", {})
	var brews := int(s.player.get("practice", {}).get(recipe_id, 0))
	var practice: Dictionary = rules.practice
	var talent: int = s.talent_modifier("alchemy")
	var parts: Array = [["丹方", int(r.get("success", 0))]]
	for part: Array in [[str(used.name), int(used.success)], [str(place(s).get("help", "")), int(place(s).get("success", 0))], ["熟能生巧", mini(int(practice.success_most), brews * int(practice.success_step))], ["天赋", talent], [str(s.Sect.duty(s).get("name", "")), s.Sect.duty_value(s, "alchemy")], [str(fire.name), int(fire.success)], [str(s.content.item(str(plan.get("aid", ""))).get("name", "")), int(aid.get("success", 0))]]:
		if int(part[1]) != 0 and not str(part[0]).is_empty():
			parts.append(part)
	var success := 0
	for part: Array in parts:
		success += int(part[1])
	var range_of: Array = rules.success_range
	var pill := str(given.outcome) == "pill"
	var fine := int(rules.fine_base) + int(used.fine) + mini(int(practice.fine_most), brews * int(practice.fine_step)) + talent / 2 + int(fire.fine)
	var count := int(round(float(batch(plan)) * (1.0 + s.Dao.value(s, "brew_scale"))))
	var wear := wear_of(s, int(given.tier), used) * batch(plan)
	return {
		"success": clampi(success, int(range_of[0]), int(range_of[1])), "fine": clampi(fine, 0, int(rules.fine_most)) if r.has("fine") else 0,
		"yield": [count, count] if pill else [batch(plan), batch(plan)], "balanced": bool(given.balanced), "days": int(rules.days[clampi(int(given.tier), 1, rules.days.size()) - 1]), "fee": int(place(s).get("fee", 0)),
		"furnace": used, "parts": parts, "burst": pill and bool(fire.get("burst", false)) and not bool(aid.get("safe", false)),
		"outcome": str(given.outcome), "pill": str(r.get("pill", rules.waste)) if pill else str(rules.waste), "dregs": int(given.dregs) * batch(plan), "wear": wear,
		"breaks": int(used.durability) >= 0 and wear >= int(used.durability), "assess": given,
	}

## Brews a plan: pays the herbs, the fee and the talisman, spends the days, then tells what came out.
static func brew(s, plan: Dictionary) -> String:
	var reason := block(s, plan)
	if not reason.is_empty():
		return reason
	var chances := odds(s, plan)
	var given: Dictionary = chances.assess
	var recipe_id := str(given.recipe)
	var r := recipe(s, recipe_id)
	var herbs := cost(s, plan)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.get("seed", 0)), "alchemy", int(s.world.day), recipe_id, _brews_total(s)])
	var success_roll := _roll(s, rng, "alchemy")
	var fine_roll := _roll(s, rng, "alchemy_fine")
	for herb_id: String in herbs:
		s.remove_item(herb_id, int(herbs[herb_id]))
	s.player.stones = int(s.player.stones) - int(chances.fee)
	if not str(plan.get("aid", "")).is_empty():
		s.remove_item(str(plan.aid), 1)
	for slot: Array in slots(plan):
		reveal(s, str(slot[1]), str(slot[0]))
	var used: Dictionary = chances.furnace
	if not recipe_id.is_empty():
		s.player.practice[recipe_id] = int(s.player.practice.get(recipe_id, 0)) + 1
	var passed: Dictionary = s.advance_days(int(chances.days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	if bool(chances.breaks):
		# Worn out, the furnace bursts with the brew in it.
		s.remove_item(str(used.item), 1)
		s.player.furnace_wear.erase(str(used.item))
		var scorch := maxi(1, int(s.player.max_hp) * int(data(s).burst_hp_percent) / 100)
		s.player.hp = maxi(1, int(s.player.hp) - scorch)
		return s.conclude(s.log_event("alchemy_furnace_broken", {"days": passed.elapsed, "item": str(used.item), "amount": scorch}), passed)
	if not str(used.item).is_empty() and int(chances.wear) > 0:
		if not s.player.get("furnace_wear") is Dictionary:
			s.player["furnace_wear"] = {}
		s.player.furnace_wear[str(used.item)] = int(s.player.furnace_wear.get(str(used.item), 0)) + int(chances.wear)
	if str(chances.outcome) != "pill":
		s.add_item(str(data(s).waste), batch(plan))
		var why := "辅药药性相克" if not given.conflict.is_empty() else ("药性对不上任何丹方" if recipe_id.is_empty() else "寒热不平")
		return s.conclude(s.log_event("alchemy_waste", {"days": passed.elapsed, "count": batch(plan), "reason": why}), passed)
	var text := ""
	if success_roll * 100.0 < float(chances.success):
		var fine := fine_roll * 100.0 < float(chances.fine)
		var pill: String = str(r.fine) if fine else str(r.pill)
		var count := int(chances.yield[0])
		s.add_item(pill, count)
		if int(chances.dregs) > 0:
			s.add_item(str(data(s).dregs), int(chances.dregs))
		var found := not knows(s, recipe_id)
		learn(s, recipe_id)
		s.Dao.gain(s, "alchemy", int(r.get("tier", 1)) * 288)
		text = s.log_event("alchemy_fine" if fine else "alchemy_done", {"days": passed.elapsed, "loot": "%s:%d" % [pill, count]}, fine and recipe_id == "foundation")
		if found:
			text += " " + s.log_event("alchemy_found", {"item": str(r.pill)})
		if int(chances.dregs) > 0:
			text += " " + s.log_event("alchemy_dregs", {"count": int(chances.dregs)})
	elif bool(chances.burst):
		var burn := maxi(1, int(s.player.max_hp) * int(data(s).burst_hp_percent) / 100)
		s.player.hp = maxi(1, int(s.player.hp) - burn)
		text = s.log_event("alchemy_burst", {"days": passed.elapsed, "item": str(r.pill), "amount": burn})
	else:
		text = s.log_event("alchemy_fail", {"days": passed.elapsed, "item": str(r.pill)})
	return s.conclude(text, passed)

static func _brews_total(s) -> int:
	var total := 0
	for recipe_id: String in s.player.get("practice", {}):
		total += int(s.player.practice[recipe_id])
	return total

## A draw in [0, 1): fixed by tests through the session's `fortune`, else from the brew's own stream.
static func _roll(s, rng: RandomNumberGenerator, tag: String) -> float:
	var drawn := rng.randf()
	return float(s.fortune[tag]) if s.fortune.has(tag) else drawn

# --- 丹毒 -----------------------------------------------------------------------------------------

## The toxin left today.
static func toxin(s) -> int:
	var rule: Dictionary = data(s).toxin
	var faded := maxi(0, int(s.world.day) - int(s.player.get("toxin_day", 0))) * int(rule.decay_per_day)
	return maxi(0, int(s.player.get("toxin", 0)) - faded)

## The toxin a pill would add, after talents; a 属性丹 above the realm adds more (elixirs.gd).
static func toxin_of(s, item: Dictionary) -> int:
	if not item.has("toxin"):
		return 0
	return maxi(0, Talents.scaled(int(item.toxin) + Elixirs.extra_toxin(s, item), s.talent_modifier("pill_cooldown"), 1) - int(s.Dao.value(s, "toxin_cut")))

## Why the toxin refuses this pill now, or "".
static func toxin_block(s, item: Dictionary) -> String:
	var rule: Dictionary = data(s).toxin
	var adding := toxin_of(s, item)
	var over := toxin(s) + adding - int(rule.limit)
	if adding <= 0 or over <= 0:
		return ""
	return "丹毒未消，%s后再服。" % Calendar.duration_text(int(ceil(float(over) / float(rule.decay_per_day))))

static func add_toxin(s, item: Dictionary) -> void:
	var adding := toxin_of(s, item)
	if adding <= 0:
		return
	s.player.toxin = mini(int(data(s).toxin.limit), toxin(s) + adding)
	s.player.toxin_day = int(s.world.day)

## Points the toxin takes off a breakthrough's odds.
static func toxin_penalty(s) -> int:
	return toxin(s) / int(data(s).toxin.breakthrough_step)

## Orbs the toxin keeps from each turn's draw in a duel: from `duel_from` on (觅长生's 丹毒 turning
## against the body in a fight).
static func duel_short(s) -> int:
	var rule: Dictionary = data(s).toxin
	return int(rule.duel_short) if toxin(s) >= int(rule.duel_from) else 0

## A realm entered washes the toxin out but for `ascend_keep` percent.
static func ascend_wash(s) -> void:
	s.player.toxin = toxin(s) * int(data(s).toxin.ascend_keep) / 100
	s.player.toxin_day = int(s.world.day)

# --- 灵田 -----------------------------------------------------------------------------------------

## Whether the player has a field: the rank that comes with one at the sect, or an estate's 灵田 (one
## field a life, tended at either).
static func field_open(s) -> bool:
	return int(s.player.get("rank", 0)) >= s.Sect.rank_index(s, str(data(s).field.rank)) or s.Estate.has_room(s, "field")

## The field's grade: the sect's as improved, or at least the estate's 灵田.
static func field_grade(s) -> Dictionary:
	var grades: Array = data(s).field.grades
	var grade := int(s.player.field.get("grade", 0))
	if s.Estate.has_room(s, "field"):
		grade = maxi(grade, int(s.content.estate_data.rooms.field.grade))
	return grades[clampi(grade, 0, grades.size() - 1)]

## The plots of the field, as many as its grade has: {} when empty, else {"herb", "day"}.
static func plots(s) -> Array:
	var held: Array = s.player.field.get("plots", [])
	while held.size() < int(field_grade(s).plots):
		held.append({})
	s.player.field.plots = held
	return held

## Herb ids that can be planted, cheapest first.
static func plantable(s) -> Array[String]:
	var result: Array[String] = []
	for herb_id: String in s.content.herbs_by_value():
		if s.content.item(herb_id).has("grow"):
			result.append(herb_id)
	return result

## The field's 灵气: its grade's, raised by the estate's 灵眼 and 阵旗 (percent) when it is the estate's.
static func field_qi(s) -> int:
	var total := float(field_grade(s).qi)
	if s.Estate.has_room(s, "field"):
		total *= 1.0 + float(s.Estate.field_boost(s)) / 100.0
	return int(round(total))

## Plots growing something.
static func planted(s) -> int:
	return plots(s).filter(func(plot: Dictionary) -> bool: return not plot.is_empty()).size()

## Each growing plot's share of the 灵气 against the standard, with `count` plots growing.
static func share(s, count: int) -> float:
	var rule: Dictionary = data(s).field
	return minf(float(rule.share_most), float(field_qi(s)) / float(maxi(1, count))) / float(rule.standard)

## How much of a herb grows a day with `count` plots growing.
static func _rate(s, herb_id: String, count: int) -> float:
	return share(s, count) / float(int(s.content.item(herb_id).grow.days))

## How far a plot has grown today (0–1).
static func growth(s, plot: Dictionary, count: int = -1) -> float:
	var held := count if count >= 0 else planted(s)
	return minf(1.0, float(plot.get("grown", 0.0)) + float(int(s.world.day) - int(plot.get("since", plot.day))) * _rate(s, str(plot.herb), held))

## The day a plot's herb ripens, on the field as it is now; `extra` more plots counted as growing (a
## herb about to be planted).
static func ripe_day(s, plot: Dictionary, extra: int = 0) -> int:
	var count := planted(s) + extra
	var since := int(plot.get("since", plot.day))
	return since + int(ceil((1.0 - float(plot.get("grown", 0.0))) / _rate(s, str(plot.herb), count) - 0.000001))

## Counts every plot's growth up to today: before the plots planted or the 灵气 change.
static func rebase(s) -> void:
	var count := planted(s)
	for plot: Dictionary in plots(s):
		if plot.is_empty():
			continue
		plot.grown = snappedf(growth(s, plot, count), 0.0001)
		plot.since = int(s.world.day)

## A retreat at the field (session.gd cultivate), once time has passed: what ripened since is gathered
## and the same herb planted again, one of the harvest for seed, over and over; returns the words for it.
static func tend(s) -> String:
	if not field_open(s) or not s.available_here("field"):
		return ""
	var count := planted(s)
	var day := int(s.world.day)
	var haul := {}
	for plot: Dictionary in plots(s):
		if plot.is_empty():
			continue
		while ripe_day(s, plot) <= day:
			var ripe := ripe_day(s, plot)
			var herb := str(plot.herb)
			haul[herb] = int(haul.get(herb, 0)) + harvest_count(s, plot) - 1
			plot.day = ripe
			plot.since = ripe
			plot.grown = 0.0
	if haul.is_empty():
		return ""
	for herb: String in haul:
		s.add_item(herb, int(haul[herb]))
	s.record_deed("gather")
	return s.log_event("field_tended", {"loot": s.Inventory.loot_code(haul)})

static func harvest_count(s, plot: Dictionary) -> int:
	return int(s.content.item(str(plot.herb)).grow.yield) + int(field_grade(s).bonus)

static func _field_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not field_open(s):
		return "内门弟子的洞府、或自家洞府开了灵田，才有灵田可种。"
	if not s.available_here("field"):
		return "须回洞府照料灵田。"
	return ""

static func plant(s, index: int, herb_id: String) -> String:
	var reason := _field_block(s)
	if not reason.is_empty():
		return reason
	var held := plots(s)
	if index < 0 or index >= held.size():
		return "没有这块灵田。"
	if not held[index].is_empty():
		return "这块灵田已经种着灵草。"
	if not herb_id in plantable(s):
		return "此物种不活。"
	if not s.remove_item(herb_id, 1):
		return "行囊里没有%s。" % s.content.item(herb_id).name
	rebase(s)
	held[index] = {"herb": herb_id, "day": int(s.world.day), "grown": 0.0, "since": int(s.world.day)}
	return s.conclude(s.log_event("field_plant", {"item": herb_id, "days": ripe_day(s, held[index]) - int(s.world.day)}))

static func harvest(s, index: int) -> String:
	var reason := _field_block(s)
	if not reason.is_empty():
		return reason
	var held := plots(s)
	if index < 0 or index >= held.size() or held[index].is_empty():
		return "这块灵田空着。"
	var plot: Dictionary = held[index]
	if int(s.world.day) < ripe_day(s, plot):
		return "%s尚未长成，还需%s。" % [s.content.item(str(plot.herb)).name, Calendar.duration_text(ripe_day(s, plot) - int(s.world.day))]
	var count := harvest_count(s, plot)
	s.add_item(str(plot.herb), count)
	rebase(s)
	held[index] = {}
	s.record_deed("gather")
	return s.conclude(s.log_event("field_harvest", {"loot": "%s:%d" % [plot.herb, count]}))

## The next grade of the field, or {} at the best.
static func next_grade(s) -> Dictionary:
	var grades: Array = data(s).field.grades
	var index := int(s.player.field.get("grade", 0)) + 1
	return grades[index] if index < grades.size() else {}

static func upgrade_block(s) -> String:
	var reason := _field_block(s)
	if not reason.is_empty():
		return reason
	var next := next_grade(s)
	if next.is_empty():
		return "灵田已是最好的了。"
	var stage: Array = next.stage
	if int(s.player.realm) < int(stage[0]) or (int(s.player.realm) == int(stage[0]) and int(s.player.stage) < int(stage[1])):
		return "须修至%s。" % s.content.realm_title(int(stage[0]), int(stage[1]))
	if int(s.player.stones) < int(next.cost.stones):
		return "灵石不足：需要 %d 灵石。" % int(next.cost.stones)
	if int(s.player.get("contribution", 0)) < int(next.cost.contribution):
		return "贡献不足：需要 %d 贡献。" % int(next.cost.contribution)
	return ""

## Improves the field one grade, for stones and contribution; what grows keeps growing.
static func upgrade(s) -> String:
	var reason := upgrade_block(s)
	if not reason.is_empty():
		return reason
	var next := next_grade(s)
	s.player.stones = int(s.player.stones) - int(next.cost.stones)
	s.player.contribution = int(s.player.contribution) - int(next.cost.contribution)
	rebase(s)
	s.player.field.grade = int(s.player.field.get("grade", 0)) + 1
	plots(s)
	return s.conclude(s.log_event("field_upgrade", {"field": str(next.name)}, true))

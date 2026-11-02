extends RefCounted
## 神游太虚与仙术 (docs/MCS_ROADMAP_20261028.md, batch 6, after 觅长生): from 化神 the player may roam the
## 太虚 wherever one may retreat (`roam.days` at a time, the body cultivating as in a retreat); each roam
## learns or deepens one 仙术. Three kinds:
## - 天地: by the 道 merged with, as deep as that 道 is (its stage);
## - 秘术: asked of a sect's elder (renown at its elder visit) or of a 化神 person (favor `secret.favor`),
##   `secret.days` spent, at the first level; roams deepen it;
## - 感应: a duel with one's own phantom (the 心魔 duel, combat.gd), the share of health kept setting its
##   level; fought again and better, it rises.
## 仙术 are cast only in the 飞升天劫, each once a fight: 天地 a shield, 秘术 healing, 感应 lessening the
## bolts to come. Operates on a Session; data/forming.json deity.spells holds the numbers.
## player.deity.spells: {"heaven": level, "sense": level, "secret:<sect or person>": level}.
const Calendar = preload("res://scripts/core/calendar.gd")
const Domain = preload("res://scripts/core/domain.gd")

static func data(s) -> Dictionary:
	return s.content.forming_data.deity.spells

static func held(s) -> Dictionary:
	var deity: Dictionary = s.player.get("deity", {})
	return deity.get("spells", {}) if not deity.is_empty() else {}

static func level(s, key: String) -> int:
	return int(held(s).get(key, 0))

static func _raise_to(s, key: String, value: int) -> void:
	if not s.player.deity.has("spells"):
		s.player.deity["spells"] = {}
	s.player.deity.spells[key] = clampi(value, 0, int(data(s).most))

## The kind of a 仙术 by its key: "heaven", "secret" or "sense".
static func kind(key: String) -> String:
	return "secret" if key.begins_with("secret:") else key

## A 仙术's name: 天地 by the 道 merged with, 秘术 by who taught it.
static func name_of(s, key: String) -> String:
	var rule: Dictionary = data(s)[kind(key)]
	var values := {"dao_name": str(s.content.dao_data.paths.get(str(s.player.get("deity", {}).get("dao", "")), "")), "who": _who(s, key)}
	return str(rule.name).format(values)

static func _who(s, key: String) -> String:
	if not key.begins_with("secret:"):
		return ""
	var source := key.trim_prefix("secret:")
	if s.content.sect_data.sects.has(source):
		return s.Sect.name_of(s, source)
	return str(s.person(source).get("name", source))

## What a 仙术 does at its level, in words.
static func effect_text(s, key: String, at: int = -1) -> String:
	var lv := at if at >= 0 else level(s, key)
	var rule: Dictionary = data(s)[kind(key)]
	match kind(key):
		"heaven":
			return "护盾 %d（气血上限的 %d%%）" % [_amount(s, key, lv), int(round(float(rule.shield) * lv * 100.0))]
		"secret":
			return "疗伤 %d（气血上限的 %d%%）" % [_amount(s, key, lv), int(round(float(rule.heal) * lv * 100.0))]
	return "此后 %d 道劫雷各减 %d%%" % [int(rule.turns), int(round(float(rule.cut) * lv * 100.0))]

static func _amount(s, key: String, lv: int) -> int:
	var rule: Dictionary = data(s)[kind(key)]
	var share := float(rule.get("shield", rule.get("heal", 0.0))) * lv
	return int(round(float(s.player.max_hp) * share))

## Every 仙术 held: [key], 天地 first, then 秘术, then 感应.
static func keys(s) -> Array[String]:
	var result: Array[String] = []
	for key: String in held(s):
		if int(held(s)[key]) > 0:
			result.append(key)
	result.sort_custom(func(a: String, b: String) -> bool: return ["heaven", "secret", "sense"].find(kind(a)) < ["heaven", "secret", "sense"].find(kind(b)) or (kind(a) == kind(b) and a < b))
	return result

## How deep 天地 may go: the stage of the 道 merged with.
static func heaven_cap(s) -> int:
	return mini(int(data(s).most), s.Dao.stage_of(s, str(s.player.get("deity", {}).get("dao", ""))))

# --- 神游太虚 ----------------------------------------------------------------------------------------

## What the next roam would learn or deepen: a key, or "" when nothing more comes of roaming.
static func next_roam(s) -> String:
	if level(s, "heaven") < heaven_cap(s):
		return "heaven"
	var lowest := ""
	for key: String in keys(s):
		if kind(key) == "secret" and level(s, key) < int(data(s).most) and (lowest.is_empty() or level(s, key) < level(s, lowest)):
			lowest = key
	return lowest

static func roam_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if int(s.player.realm) < s.content.realms.size() - 1 or s.player.get("deity", {}).is_empty():
		return "唯有化神方能神游太虚。"
	if not s.available_here("cultivate"):
		return "神游须在洞府、客栈静房或宗门静室这样可闭关之处。"
	return s.Cultivation.rent_block(s, int(data(s).roam.days))

## Roams the 太虚 for `roam.days`: the body cultivates as in a retreat (cut short by what ends one), and
## one 仙术 is learned or deepened.
static func roam(s) -> String:
	var reason := roam_block(s)
	if not reason.is_empty():
		return reason
	var days := int(data(s).roam.days)
	var tired: int = s.Cultivation.fatigue(s)
	var start := int(s.world.day)
	var plan: Dictionary = s.Cultivation.plan_retreat(s, days, tired)
	var passed: Dictionary = s.advance_days(int(plan.days), true, true)
	if not s.ended.is_empty():
		return s.conclude("", passed)
	var done: Dictionary = s.Cultivation.plan_retreat(s, int(passed.elapsed), tired, start)
	s.player.cultivation_carry = int(done.carry)
	s.player.fatigue = int(done.fatigue)
	s.player.fatigue_day = int(s.world.day)
	var texts: Array[String] = []
	var paid: int = s.Cultivation.pay_rent(s, int(passed.elapsed))
	if paid > 0:
		texts.append(s.log_event("rent", {"stones": paid}))
	texts.append_array(s.gain_xp(int(done.xp)))
	var key := next_roam(s)
	if key.is_empty():
		texts.push_front(s.log_event("roam_empty", {"days": int(passed.elapsed)}))
	else:
		_raise_to(s, key, level(s, key) + 1)
		texts.push_front(s.log_event("roam", {"days": int(passed.elapsed), "spell": name_of(s, key), "level": level(s, key)}, true))
	return s.conclude(" ".join(texts), passed)

# --- 秘术 ------------------------------------------------------------------------------------------

## The key of the 秘术 a sect's elder (by sect id) or a 化神 person teaches.
static func secret_key(source: String) -> String:
	return "secret:" + source

## Why the elder of the sect here (`sect_id`) cannot teach a 秘术 now, or "".
static func elder_block(s, sect_id: String) -> String:
	var reason := _ask_block(s, secret_key(sect_id))
	if not reason.is_empty():
		return reason
	if s.Sect.here(s) != sect_id:
		return "须到%s山门。" % s.Sect.name_of(s, sect_id)
	if int(s.Renown.value(s)) < int(s.content.dao_data.debate.elder_renown):
		return "名声到「侠名远播」，长老才肯见你。"
	return ""

## Why a person cannot teach a 秘术 now, or "".
static func person_block(s, person_id: String) -> String:
	var reason := _ask_block(s, secret_key(person_id))
	if not reason.is_empty():
		return reason
	if not s.is_generated(person_id) or not s.People.is_near(s, person_id) or int(s.People.life_state(s, person_id).realm) < s.content.realms.size() - 1:
		return "只有化神的人才懂仙术。"
	if s.favor(person_id) < int(data(s).secret.favor):
		return "交情还不够，对方不肯把秘术相传。"
	return ""

static func _ask_block(s, key: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if int(s.player.realm) < s.content.realms.size() - 1 or s.player.get("deity", {}).is_empty():
		return "唯有化神方能领会仙术。"
	if level(s, key) > 0:
		return "这一门秘术已经学过了。"
	return ""

## Asks a 秘术 of the sect's elder here or of a 化神 person: the days pass, it is had at the first level.
static func ask(s, source: String) -> String:
	var reason := elder_block(s, source) if s.content.sect_data.sects.has(source) else person_block(s, source)
	if not reason.is_empty():
		return reason
	var passed: Dictionary = s.advance_days(int(data(s).secret.days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	var key := secret_key(source)
	_raise_to(s, key, 1)
	return s.conclude(s.log_event("spell_taught", {"days": int(passed.elapsed), "spell": name_of(s, key), "who": _who(s, key)}, true), passed)

# --- 感应: one's own phantom -------------------------------------------------------------------------

static func phantom_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if int(s.player.realm) < s.content.realms.size() - 1 or s.player.get("deity", {}).is_empty():
		return "唯有化神方能照见己身幻象。"
	if not s.available_here("cultivate"):
		return "须在可闭关之处入定，才照得见幻象。"
	return ""

## Faces one's own phantom: the 心魔 duel, marked as 感应.
static func phantom(s) -> String:
	var reason := phantom_block(s)
	if not reason.is_empty():
		return reason
	s.Combat.begin_demon(s)
	s.battle.context = "phantom"
	s.battle.title = "己身幻象"
	s.battle.foe.name = "己身幻象"
	return s.finish(s.log_event("phantom_start", {}))

## The phantom duel over (combat.gd): won, the share of health kept sets the 感应's level, kept when
## better than before.
static func phantom_over(s, outcome: String, kept: float) -> String:
	if outcome != "won":
		return s.log_event("phantom_lost", {})
	var reached := clampi(1 + int(floor(kept * float(int(data(s).most) - 1) + 0.0001)), 1, int(data(s).most))
	if reached <= level(s, "sense"):
		return s.log_event("phantom_same", {"spell": name_of(s, "sense"), "level": level(s, "sense")})
	_raise_to(s, "sense", reached)
	return s.log_event("phantom_won", {"spell": name_of(s, "sense"), "level": reached}, true)

# --- In the 飞升天劫 -----------------------------------------------------------------------------------

## Why a 仙术 cannot be cast now, or "".
static func cast_block(s, key: String) -> String:
	if s.battle.is_empty() or str(s.battle.get("context", "")) != "tribulation" or str(s.battle.get("ascension", "")).is_empty():
		return "仙术只在飞升天劫里用得上。"
	if level(s, key) <= 0:
		return "还没有这门仙术。"
	if key in s.battle.get("spells", []):
		return "这一场已用过%s。" % name_of(s, key)
	return ""

## Casts a 仙术 in the 飞升天劫, not taking the turn.
static func cast(s, key: String) -> String:
	s.combat_events.clear()
	var reason := cast_block(s, key)
	if not reason.is_empty():
		return reason
	if not s.battle.has("spells"):
		s.battle.spells = []
	s.battle.spells.append(key)
	var rule: Dictionary = data(s)[kind(key)]
	match kind(key):
		"heaven":
			s.battle.shield = int(s.battle.get("shield", 0)) + _amount(s, key, level(s, key))
			s.combat_events.append({"type": "guard", "amount": 0, "shield": int(s.battle.shield)})
		"secret":
			var healed := mini(_amount(s, key, level(s, key)), int(s.player.max_hp) - int(s.player.hp))
			s.player.hp = int(s.player.hp) + healed
			s.combat_events.append({"type": "heal", "actor": "player", "amount": healed})
		"sense":
			s.battle.spell_cut = {"share": float(rule.cut) * level(s, key), "bolts": int(rule.turns)}
	s.changed.emit()
	return s.log_event("spell_cast", {"spell": name_of(s, key), "effect": effect_text(s, key)}, true)

## A bolt of the 飞升天劫 lessened by 感应 while it lasts (combat.gd).
static func lessen(s, roll: int) -> int:
	var cut: Dictionary = s.battle.get("spell_cut", {})
	if cut.is_empty() or int(cut.bolts) <= 0:
		return roll
	cut.bolts = int(cut.bolts) - 1
	return maxi(1, int(round(float(roll) * (1.0 - float(cut.share)))))

# --- Saves and data ---------------------------------------------------------------------------------

## Whether a saved deity's 仙术 hold together (optional: older 化神 have none).
static func valid_saved(content, spells: Variant) -> bool:
	if not spells is Dictionary:
		return false
	var most := int(content.forming_data.deity.spells.most)
	for key: Variant in spells:
		if not key is String or not (key == "heaven" or key == "sense" or str(key).begins_with("secret:")) or not _whole(spells[key]) or int(spells[key]) < 0 or int(spells[key]) > most:
			return false
	return true

static func valid_data(content) -> bool:
	var d: Variant = content.forming_data.deity.get("spells")
	if not d is Dictionary or not _whole(d.get("most")) or int(d.most) < 1 or not d.get("roam") is Dictionary or not _whole(d.roam.get("days")) or int(d.roam.days) < 1:
		return false
	for key: String in ["heaven", "secret", "sense"]:
		if not d.get(key) is Dictionary or not d[key].get("name") is String or not d[key].get("text") is String:
			return false
	return _share(d.heaven.get("shield")) and _share(d.secret.get("heal")) and _whole(d.secret.get("favor")) and _whole(d.secret.get("days")) and int(d.secret.days) >= 1 and _share(d.sense.get("cut")) and _whole(d.sense.get("turns")) and int(d.sense.turns) >= 1

static func _share(value: Variant) -> bool:
	return (value is float or value is int) and float(value) > 0.0 and float(value) <= 1.0

static func _whole(value: Variant) -> bool:
	return (value is int) or (value is float and is_equal_approx(value, round(value)))

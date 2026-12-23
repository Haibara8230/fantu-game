extends RefCounted
## Plays the player's side of a duel by itself: 速战, the simulations and the playing robot. It answers the
## opponent's intent as a careful player would (tempo.gd): breaks what can be broken, stops a single blow
## with a shield big enough, and spends the rest of the qi on its strongest arts, no art twice while
## another will do. It never looks at the random stream.

static func turn(s) -> String:
	var text := ""
	# The 领域 first, while the qi allows it.
	if s.Combat.domain_block(s).is_empty():
		text = s.Combat.open_domain(s)
	for step: int in 12:
		if s.battle.is_empty():
			return text
		var pick := choose(s)
		if pick.is_empty():
			break
		text = s.Combat.use_skill(s, pick)
	if s.battle.is_empty():
		return text
	return s.Combat.end_turn(s)

## The arts that can be cast now: id -> definition.
static func ready(s) -> Dictionary:
	var found := {}
	for art_id: String in s.active_skills():
		var art: Dictionary = s.held_technique(art_id)
		if not art.is_empty() and s.Combat.affordable(s.battle.orbs, art.cost) and s.Combat.skill_block(s, art).is_empty():
			found[art_id] = art
	return found

## The next art to cast, or "" to end the turn.
static func choose(s) -> String:
	var open := ready(s)
	if open.is_empty():
		return ""
	var Tempo = s.Combat.Tempo
	if int(s.player.hp) * 5 < int(s.player.max_hp) * 2:
		var mend := _best(open, func(id: String, art: Dictionary) -> float: return float(art.get("heal", 0)) * Tempo.share(s, id) if art.kind == "heal" and not art.has("flow") else (12.0 if art.kind == "heal" and Tempo.casts(s, id) == 0 else 0.0))
		if not mend.is_empty():
			return mend
	if not Tempo.staggered(s):
		if Tempo.breakable(s) >= 0 or int(s.battle.get("foe_shield", 0)) > 0:
			var opener := _best(open, func(id: String, art: Dictionary) -> float: return 10.0 - float(s.Combat._orbs_in(art.cost)) if bool(art.get("breaks", false)) and Tempo.casts(s, id) == 0 else 0.0)
			if not opener.is_empty():
				return opener
		var guard := _guard(s, open)
		if not guard.is_empty():
			return guard
	return _strike(s, open)

static func _best(open: Dictionary, worth: Callable) -> String:
	var best := ""
	var most := 0.0
	for art_id: String in open:
		var value: float = worth.call(art_id, open[art_id])
		if value > most:
			most = value
			best = art_id
	return best

## What the opponent's shown blows would do at most, before the shield, and whether they are a flurry.
static func incoming(s) -> Dictionary:
	var total := 0.0
	var flurry := false
	for entry: Dictionary in s.battle.get("intent", []):
		if str(entry.get("kind", "")) == "attack":
			total += float(entry.get("max", 0)) * int(entry.get("hits", 1))
			flurry = flurry or int(entry.get("hits", 1)) > 1
	var factor: float = (1.0 - s.defense()) * s.Difficulty.foe_damage(s)
	var status: Dictionary = s.battle.get("status", {})
	if status.has("weaken"):
		factor *= 1.0 - float(status.weaken[0])
	if status.has("focus"):
		factor *= 1.0 + float(status.focus[0])
	return {"damage": int(ceil(total * factor)), "flurry": flurry}

## The shield an art would raise now.
static func shield_of(s, art_id: String, art: Dictionary) -> int:
	if art.kind != "guard" or not art.has("shield"):
		return 0
	return int(round((float(art.shield) + float(s.attack_bonus()) * s.Combat._orbs_in(art.cost) / 2.0) * s.Combat.realm_power(s, int(s.player.realm)) * s.Combat.Tempo.share(s, art_id)))

static func _guard(s, open: Dictionary) -> String:
	var coming := incoming(s)
	# Against a flurry a shield is only worth raising when the body cannot bear it.
	if bool(coming.flurry) and int(coming.damage) * 2 < int(s.player.hp):
		return ""
	var gap := int(coming.damage) - int(s.battle.get("shield", 0))
	# A scratch is not worth a shield.
	if gap <= 0 or gap * 12 < int(s.player.max_hp):
		return ""
	var best := ""
	var most := 0
	var reach := 0
	for art_id: String in open:
		if s.Combat.Tempo.casts(s, art_id) > 0:
			continue
		var value := shield_of(s, art_id, open[art_id])
		if open[art_id].kind == "guard" and value == 0:
			value = 10 + 4 * int(s.player.realm)
		reach += value
		if value > most:
			most = value
			best = art_id
	if best.is_empty():
		return ""
	# Worth it when the shields at hand stop most of the blow, or when the blow would be grievous.
	if reach * 10 >= gap * 8 or gap * 4 >= int(s.player.max_hp):
		return best
	return ""

static func _strike(s, open: Dictionary) -> String:
	var Tempo = s.Combat.Tempo
	return _best(open, func(id: String, art: Dictionary) -> float:
		if art.kind == "attack":
			var worth := float(art.get("damage_max", 0))
			worth *= (1.0 + float(art.get("combo", {}).get("bonus", 0.3)) if s.Combat.combo_holds(s, art) else 1.0) * Tempo.share(s, id)
			return worth
		if art.kind == "spirit" and Tempo.casts(s, id) == 0 and (art.has("flow") or art.has("dust_flow")):
			return 6.0
		return 0.0)

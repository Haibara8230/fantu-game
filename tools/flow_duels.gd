extends SceneTree
## Duels for the seven flows' acceptance (docs/MCS_ROADMAP_20261028.md, batch 2): each of the six flows of
## flows.gd fought at each realm against generated cultivators of every flow and plain, and two beasts of
## that realm, over several seeds, by two ways of casting — patient (build, then spend the pile when it is
## worth it) and hasty (the strongest blow at once). Prints a FLOW_DUELS JSON line: wins and turns by
## flow, realm, opponent and way, never one average.
##
## Usage: godot --headless --path . --script res://tools/flow_duels.gd -- [seeds=3] [realms=0,1,2,3]
const Session = preload("res://scripts/core/session.gd")
const Flows = preload("res://scripts/core/flows.gd")
const TURN_CAP := 40
const CAST_CAP := 12

var trace := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	# -- trace <flow> <realm> <opponent> <way> <seed>: one duel, cast by cast.
	if args.size() > 0 and args[0] == "trace":
		trace = true
		print(_duel(args[1], int(args[2]), "" if args[3] == "plain" else args[3], args[4], int(args[5])))
		quit(0)
		return
	var seeds := int(args[0]) if args.size() > 0 else 3
	var realms: Array = Array(args[1].split(",")).map(func(text: String) -> int: return int(text)) if args.size() > 1 else [0, 1, 2, 3]
	var probe := Session.new()
	probe.new_game("试剑", 1, ["metal", "wood", "water"])
	var info: Dictionary = Flows.data(probe.content)
	var rows: Array = []
	var started := Time.get_ticks_msec()
	# "plain": the control — generated arts and 心法 of the realm's tiers, as opponents carry.
	for flow_id: String in ["plain"] + info.schools.keys():
		for realm: int in realms:
			for opponent: String in [""] + info.schools.keys() + _beasts(probe, realm):
				for way: String in ["patient", "hasty"]:
					var wins := 0
					var turns := 0
					var draws := 0
					var outcomes: Array = []
					for seed: int in seeds:
						var result := _duel(flow_id, realm, opponent, way, 100 + seed)
						outcomes.append(str(result.outcome))
						wins += 1 if result.outcome == "win" else 0
						draws += 1 if result.outcome == "draw" else 0
						turns += int(result.turns)
					rows.append({"flow": flow_id, "realm": realm, "opponent": opponent if not opponent.is_empty() else "plain", "way": way, "wins": wins, "draws": draws, "duels": seeds, "turns": snappedf(float(turns) / seeds, 0.1), "by_seed": outcomes})
	print("FLOW_DUELS " + JSON.stringify({"seeds": seeds, "realms": realms, "msec": Time.get_ticks_msec() - started, "rows": rows}))
	quit(0)

## The two least of the handwritten foes met at this realm (the hunt's kind, not its story bosses), as
## "beast:<id>".
func _beasts(s: Session, realm: int) -> Array:
	var ids: Array = s.content.enemies.keys().filter(func(id: String) -> bool:
		var enemy: Dictionary = s.content.enemies[id]
		return int(enemy.get("min_realm", -1)) == realm and not enemy.has("phases") and enemy.has("locations") and int(enemy.get("hp", 0)) > 10)
	ids.sort_custom(func(a: String, b: String) -> bool: return int(s.content.enemies[a].hp) < int(s.content.enemies[b].hp) or (int(s.content.enemies[a].hp) == int(s.content.enemies[b].hp) and a < b))
	return ids.slice(0, 2).map(func(id: String) -> String: return "beast:" + id)

## One duel; {"outcome": "win" | "lose" | "draw", "turns"}.
func _duel(flow_id: String, realm: int, opponent: String, way: String, seed: int) -> Dictionary:
	# Two 灵根, as one who takes up a flow would have: its element and the one that generates it (the
	# control: its arts' two first elements); 神识 and 气海 pay with any orb.
	var probe := Session.new()
	probe.new_game("试剑", seed, ["metal", "wood"])
	var roots := ["metal", "earth"]
	if flow_id == "plain":
		var first: Array = []
		for id: String in probe.Population.loadout_for(probe.content, seed, {"id": "control"}, realm, 0).arts:
			var element := str(id).get_slice(":", 2)
			if probe.content.technique_data.elements.has(element) and not element in first:
				first.append(element)
		roots = first.slice(0, 2) if first.size() >= 2 else ["metal", "earth"]
	else:
		var element := str(Flows.data(probe.content).schools[flow_id].element)
		if probe.content.technique_data.elements.has(element):
			var mother := ""
			for other: String in probe.content.rules.duel.generates:
				if str(probe.content.rules.duel.generates[other]) == element:
					mother = other
			roots = [element, mother]
	var s := Session.new()
	s.encounters_enabled = false
	s.new_game("试剑", seed, roots)
	s.player.realm = realm
	s.player.stage = 0
	var arts: Array = []
	var methods: Array = []
	if flow_id == "plain":
		var plain: Dictionary = s.Population.loadout_for(s.content, seed, {"id": "control"}, realm, 0)
		arts = plain.arts.filter(func(id: String) -> bool: return not s.content.skills.has(id))
		methods = plain.methods.filter(func(id: String) -> bool: return not s.content.skills.has(id))
	else:
		var school: Dictionary = Flows.data(s.content).schools[flow_id]
		arts = school.arts.duplicate()
		methods = [school.method]
	for id: String in arts + methods:
		if not id in s.player.learned:
			s.player.learned.append(id)
	s.player.arts = arts
	s.player.methods = methods
	s.refresh_realm_stats()
	s.player.hp = s.player.max_hp
	s.player.qi = s.player.max_qi
	if opponent.begins_with("beast:"):
		# Begun directly: start_battle refuses a foe not met where the player stands.
		s.Combat.begin_battle(s, opponent.trim_prefix("beast:"), "event")
	else:
		var foe: Dictionary = s.Population.foe(s.content, "duel_foe", _person(s, realm, opponent, seed))
		s.battle = {"enemy_id": "cultivator", "hp": int(foe.hp), "turn": 1, "cooldowns": {}, "opponent_sect": "qingyun", "status": {}, "context": "spar", "npc": "", "foe": foe, "place": "market"}
		s.combat_events.clear()
		s.Combat.open_hand(s)
	s.combat_rng.seed = seed
	if s.battle.is_empty():
		push_error("duel did not begin: " + opponent)
		return {"outcome": "draw", "turns": 0}
	for turn: int in TURN_CAP:
		for cast: int in CAST_CAP:
			if s.battle.is_empty():
				break
			var pick := _pick(s, way)
			if pick.is_empty():
				break
			var said: String = s.use_skill(pick)
			if trace:
				print("T%d cast %s → %s | hp %d/%d foe %d | res %s foe_res %s orbs %s" % [turn + 1, pick, said.left(60), int(s.player.hp), int(s.player.max_hp), int(s.battle.get("hp", 0)), str(s.battle.get("resources", {})), str(s.battle.get("foe_resources", {})), str(s.battle.get("orbs", []))])
			var ended := _ended(s)
			if not ended.is_empty():
				return {"outcome": ended, "turns": turn + 1}
		if s.battle.is_empty():
			return {"outcome": "lose", "turns": turn + 1}
		if trace:
			print("T%d end; foe plans %s" % [turn + 1, str(s.battle.get("intent", []).map(func(entry: Dictionary) -> String: return "%s %s-%s" % [entry.name, entry.get("min", ""), entry.get("max", "")]))])
		var said_end: String = s.end_turn()
		if trace:
			print("   foe turn → %s | hp %d foe %d" % [said_end.left(120), int(s.player.hp), int(s.battle.get("hp", 0))])
		var ended := _ended(s)
		if not ended.is_empty() or s.battle.is_empty():
			return {"outcome": ended if not ended.is_empty() else "lose", "turns": turn + 1}
	return {"outcome": "draw", "turns": TURN_CAP}

func _ended(s: Session) -> String:
	for event: Dictionary in s.combat_events:
		if str(event.get("type", "")) == "end":
			return str(event.result)
	return ""

## A generated cultivator of the realm fighting by `flow_id` ("" plainly): the first life whose loadout
## takes it up.
func _person(s: Session, realm: int, flow_id: String, seed: int) -> Dictionary:
	var at := maxi(1, realm)
	for index: int in 2000:
		var life := {"id": "f%d_%d" % [seed, index]}
		var loadout: Dictionary = s.Population.loadout_for(s.content, seed, life, at, 0)
		if str(loadout.flow) == flow_id:
			if realm == 0:
				loadout = s.Population.loadout_for(s.content, seed, life, 0, 0) if flow_id.is_empty() else loadout
			return {"name": "对手", "realm": realm, "stage": 0, "talents": [], "flaws": [], "sect": "wanderer", "gender": "male", "loadout": loadout}
	return {"name": "对手", "realm": realm, "stage": 0, "talents": [], "flaws": [], "sect": "wanderer", "gender": "male", "loadout": s.Population.loadout_for(s.content, seed, {"id": "plain"}, realm, 0)}

## The art to cast now, or "" to end the turn.
func _pick(s: Session, way: String) -> String:
	var best := ""
	var most := 0
	for id: String in s.active_skills():
		var art: Dictionary = s.held_technique(id)
		if not s.Combat.skill_block(s, art).is_empty() or not s.Combat.affordable(s.battle.orbs, art.cost):
			continue
		var worth := _hasty(s, art) if way == "hasty" else _patient(s, art)
		if worth > most:
			best = id
			most = worth
	return best

func _hurt(s: Session) -> bool:
	return int(s.player.hp) * 2 < int(s.player.max_hp)

## The strongest immediate effect.
func _hasty(s: Session, art: Dictionary) -> int:
	match str(art.kind):
		"heal":
			return 150 if _hurt(s) else 0
		"guard":
			return 10
		"spirit":
			return 5
	var rule: Dictionary = art.get("flow", {})
	var damage := int(art.get("damage_max", 0))
	if str(rule.get("op", "")) == "consume":
		var stacks := int(Flows.counters(s.battle, str(rule.get("side", "own")) != "own").get(str(rule.resource), 0))
		damage = Flows.amount(rule.base, int(s.player.realm)) + Flows.amount(rule.per, int(s.player.realm)) * (stacks if int(rule.get("most", 0)) <= 0 else mini(stacks, int(rule.most)))
	elif str(rule.get("op", "")) == "spend_orbs":
		damage = Flows.amount(rule.per, int(s.player.realm)) * (s.battle.orbs.size() - 1)
	return 20 + damage

## Build first, spend the pile when it is worth it; heal when hurt; read the opponent's shown moves.
func _patient(s: Session, art: Dictionary) -> int:
	var rule: Dictionary = art.get("flow", {})
	var op := str(rule.get("op", ""))
	var own := Flows.counters(s.battle, false)
	var theirs := Flows.counters(s.battle, true)
	var foe_low: bool = int(s.battle.hp) * 4 < int(s.battle.get("foe", {}).get("hp", s.content.enemies[s.battle.enemy_id].hp))
	match op:
		"consume":
			var stacks := int((own if str(rule.get("side", "own")) == "own" else theirs).get(str(rule.resource), 0))
			if int(rule.get("most", 0)) > 0:
				return 120
			return 150 + stacks if stacks >= 5 or foe_low else 0
		"gain", "inflict":
			return 100
		"cancel":
			return 140
		"hex":
			return 90
		"cap":
			return 80
		"spend_orbs":
			return 130 if s.battle.orbs.size() >= 5 or foe_low else 0
		"orbs_scale":
			return 95 + s.battle.orbs.size()
		"heal_by":
			return 160 if _hurt(s) else 0
		"shield_by":
			return 60 if _hurt(s) else 8
	match str(art.kind):
		"heal":
			return 160 if _hurt(s) else 0
		"guard":
			return 60 if _hurt(s) else 8
		"spirit":
			return 110 if art.has("draw") else 30
	return 90

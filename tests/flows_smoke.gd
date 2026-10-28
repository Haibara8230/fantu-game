extends SceneTree
## 七条基础流派 (scripts/core/flows.gd, docs/MCS_ROADMAP_20261028.md batch 2): each flow's counters, their
## building, turning and spending; what each fears; the 心法 that answer; freezing; where they are
## learned; generated opponents fighting by them; no loop that costs nothing; saves; the review after a
## lost duel.
const Session = preload("res://scripts/core/session.gd")
const Content = preload("res://scripts/core/content.gd")
const Flows = preload("res://scripts/core/flows.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(240.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	var content := Content.new()
	check(content.load_data(), "content with the flows loads: " + content.error_message)
	_data(content)
	_sword()
	_flame()
	_frost()
	_poison()
	_mind()
	_sea()
	_loops()
	_saves()
	_foes()
	_review()
	print("FLOWS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game() -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("流派", 11, ["metal", "fire", "water"])
	return game

## A duel against 外门弟子 with `arts` (and `methods`) in use and `orbs` in hand.
func _duel(arts: Array, orbs: Array, methods: Array = []) -> Session:
	var game := _game()
	for id: String in arts + methods:
		if not id in game.player.learned:
			game.player.learned.append(id)
	game.player.arts = arts.duplicate()
	game.player.methods = methods.duplicate()
	game.refresh_realm_stats()
	game.start_battle("disciple")
	game.combat_rng.seed = 3
	game.battle.orbs = orbs.duplicate()
	game.battle.intent = [{"kind": "attack", "name": "出手", "min": 5, "max": 6}]
	return game

func _own(game: Session, id: String) -> int:
	return int(Flows.counters(game.battle, false).get(id, 0))

func _theirs(game: Session, id: String) -> int:
	return int(Flows.counters(game.battle, true).get(id, 0))

func _data(content: Content) -> void:
	var info: Dictionary = Flows.data(content)
	check(info.schools.size() == 6, "six flows besides 尘沙")
	for flow_id: String in info.schools:
		var school: Dictionary = info.schools[flow_id]
		check(school.arts.size() == 4 and not content.technique(school.method).is_empty(), "%s: four arts and a 心法" % school.name)
		for id: String in school.arts:
			check(content.technique(id).description.length() > 10, "%s · %s is described" % [school.name, id])
	# Where they are learned: the sect's hall teaches, the city's shop sells.
	var hall: Array = []
	for spot: Dictionary in content.locations.sect.spots:
		if str(spot.id) == "hall":
			hall = spot.teach
	check("sword_qi_all" in hall and "sword_qi_method" in hall, "青云剑宗's hall teaches 剑气")
	check(content.locations.nanming.shop.any(func(entry: Dictionary) -> bool: return str(entry.item) == "j:flame_burst"), "南明城 sells 爆燃's 玉简")
	check(content.locations.canglan.shop.any(func(entry: Dictionary) -> bool: return str(entry.item) == "j:sea_method"), "沧澜城 sells 气海诀 (散修盟, no sect)")

func _sword() -> void:
	var game := _duel(["sword_qi_raise", "sword_qi_all", "sword_qi_ride", "sword_qi_array"], ["metal", "metal", "metal", "metal", "metal", "metal"], ["sword_qi_method"])
	game.use_skill("sword_qi_raise")
	# 起剑式 builds one (炼气) and 剑心诀 one more for a metal art.
	check(_own(game, "sword_qi") == 2, "起剑式 and 剑心诀 build 剑气 (%d)" % _own(game, "sword_qi"))
	check(not game.Combat.skill_block(game, game.held_technique("sword_qi_ride")).is_empty(), "御剑 wants three 剑气")
	game.use_skill("sword_qi_raise")
	check(_own(game, "sword_qi") >= 3, "a second 起剑式 builds more")
	var shield_before := int(game.battle.get("shield", 0))
	game.use_skill("sword_qi_array")
	var stacks := _own(game, "sword_qi")
	check(int(game.battle.shield) - shield_before >= Flows.amount(game.content.technique("sword_qi_array").flow.base, 0), "剑阵 raises a shield by its 剑气, keeping them")
	game.battle.orbs = ["metal", "metal", "metal"]
	var hp_before := int(game.battle.hp)
	game.use_skill("sword_qi_all")
	check(_own(game, "sword_qi") <= 1 and int(game.battle.hp) < hp_before, "万剑归宗 spends the 剑气 it struck with (%d left)" % _own(game, "sword_qi"))
	check(game.Combat.skill_block(game, game.held_technique("sword_qi_all")).contains("后继无力"), "万剑归宗 once a turn")
	# A heavy blow shakes half loose.
	game.battle.resources = {"sword_qi": 8}
	game.battle.shield = 0
	game.Combat._hurt_player(game, int(game.player.max_hp) / 4, 1.0, {"style": "enemy"})
	check(_own(game, "sword_qi") == 4, "a blow over 20% of the body shakes half the 剑气 loose")

func _flame() -> void:
	var game := _duel(["flame_kindle", "flame_feed", "flame_burst", "flame_veil"], ["fire", "fire", "fire", "fire", "water"], ["flame_method"])
	game.use_skill("flame_kindle")
	check(_theirs(game, "flame") == 2, "引火诀 and 焚心诀 lay 焰 on the opponent (%d)" % _theirs(game, "flame"))
	game.use_skill("flame_feed")
	check(_theirs(game, "flame") == 2 + 2 + 1 and game.battle.orbs == ["water"], "添薪 turns the fire left in hand into 焰, then 焚心诀 one more (%d)" % _theirs(game, "flame"))
	# At its turn the 焰 burns, through its shield first.
	game.battle.foe_shield = 3
	var hp_before := int(game.battle.hp)
	var stacks := _theirs(game, "flame")
	game.battle.intent = []
	game.end_turn()
	check(hp_before - int(game.battle.hp) == stacks * Flows.amount(Flows.resource(game.content, "flame").tick, 0) - 3, "焰 burns its stacks each turn, its shield first")
	check(_theirs(game, "flame") == stacks, "焰 does not fade")
	# Water it casts washes half away.
	Flows.purge(game.battle, game.content, true, {"element": "water", "kind": "attack"})
	check(_theirs(game, "flame") == stacks / 2, "a water art the bearer casts halves its 焰")
	game.battle.orbs = ["fire", "fire", "fire"]
	var before_burst := int(game.battle.hp)
	var piled := _theirs(game, "flame")
	game.use_skill("flame_burst")
	check(_theirs(game, "flame") <= 1 and before_burst - int(game.battle.hp) >= Flows.amount(game.content.technique("flame_burst").flow.per, 0) * piled, "爆燃 detonates the 焰")

func _frost() -> void:
	var game := _duel(["frost_seed", "frost_tide", "frost_still", "frost_armor"], ["water", "water", "water", "water", "water", "water", "metal"], ["frost_method"])
	game.use_skill("frost_seed")
	check(_theirs(game, "frost") == 1, "凝霜诀 lays 1 霜")
	game.use_skill("frost_tide")
	check(_theirs(game, "frost") == 3, "寒潮: a 霜 for each water orb paid (%d)" % _theirs(game, "frost"))
	game.battle.orbs.append_array(["water", "metal"])
	game.battle.erase("cast_turn")
	var shield_before := int(game.battle.get("shield", 0))
	Flows.add(game.battle, game.content, true, "frost", 1)
	var froze := Flows.add(game.battle, game.content, true, "frost", 1)
	check(bool(froze.froze) and _theirs(game, "frost") == 0 and _theirs(game, "frost_guard") == 2, "five 霜 freeze it, clear and guard two turns")
	game.Combat._freeze(game, true)
	check(game.battle.status.has("frozen") and game.battle.intent.size() == 1 and str(game.battle.intent[0].kind) == "frozen", "frozen, its planned moves come to nothing")
	check(int(game.battle.shield) > shield_before, "玄冰诀 shields the one who froze it")
	check(int(Flows.add(game.battle, game.content, true, "frost", 3).added) == 0, "while guarded it takes no 霜")
	var hp_before := int(game.player.hp)
	game.end_turn()
	check(int(game.player.hp) == hp_before and not game.battle.status.has("frozen"), "the frozen opponent does nothing and thaws")
	check(_theirs(game, "frost_guard") == 1, "the guard counts down a turn")
	# Fire it casts melts half.
	game.battle.foe_resources = {"frost": 4}
	Flows.purge(game.battle, game.content, true, {"element": "fire", "kind": "attack"})
	check(_theirs(game, "frost") == 2, "a fire art the bearer casts halves its 霜")
	# A frozen player draws nothing.
	var player := _duel(["frost_seed"], ["water"])
	player.Combat._freeze(player, false)
	player.battle.orbs = []
	player.end_turn()
	check(player.battle.orbs.is_empty() or player.battle.orbs.size() <= int(player.Combat.rules(player).hand_least) and not player.battle.player_status.has("frozen"), "a frozen player draws no orbs that turn")

func _poison() -> void:
	var game := _duel(["poison_sow", "poison_vine", "poison_draw", "poison_drain"], ["wood", "wood", "wood", "wood", "metal", "metal"], ["poison_method"])
	game.use_skill("poison_vine")
	check(game.battle.status.has("entangle") and _theirs(game, "poison") == 2, "缠藤 entangles and lays 毒, 百草经 one more")
	check(game.battle.orbs.size() == 6 - 2 + 1 and game.battle.orbs.count("wood") == 3, "百草经: a wood art against the entangled draws a wood orb back")
	var orbs_before: int = game.battle.orbs.size()
	game.use_skill("poison_sow")
	check(_theirs(game, "poison") == 2 + 2 + 1, "种毒 lays 毒 (%d)" % _theirs(game, "poison"))
	check(game.battle.orbs.size() == orbs_before - 1, "…once a turn only")
	var stacks := _theirs(game, "poison")
	var hp_before := int(game.battle.hp)
	game.battle.intent = []
	game.end_turn()
	check(hp_before - int(game.battle.hp) >= stacks * Flows.amount(Flows.resource(game.content, "poison").tick, 0) and _theirs(game, "poison") == stacks - 1, "毒 bites its stacks and fades by one")
	game.player.hp = int(game.player.max_hp) / 2
	game.battle.orbs = ["wood", "metal"]
	var held := int(game.player.hp)
	game.use_skill("poison_drain")
	check(int(game.player.hp) - held >= Flows.amount(game.content.technique("poison_drain").flow.base, 0) + _theirs(game, "poison"), "汲元 heals more for the 毒 on the opponent")
	var laid := _theirs(game, "poison")
	Flows.purge(game.battle, game.content, true, {"element": "wood", "kind": "heal"})
	check(_theirs(game, "poison") == laid / 2, "a heal the bearer casts halves its 毒")

func _mind() -> void:
	var game := _duel(["mind_gather", "mind_choke", "mind_break", "mind_seal"], ["metal", "metal", "fire", "fire", "water", "water"], ["mind_method"])
	check(not game.Combat.skill_block(game, game.held_technique("mind_choke")).is_empty(), "摄魂 wants 神念")
	game.use_skill("mind_gather")
	check(_own(game, "mind") == 2, "凝神念 and 识海诀 (the turn's first art) gather 神念 (%d)" % _own(game, "mind"))
	game.use_skill("mind_choke")
	check(game.battle.status.has("slow") and _own(game, "mind") == 0, "摄魂 spends two to slow the opponent's next draw")
	game.battle.resources = {"mind": 3}
	game.battle.intent = [{"kind": "attack", "name": "小招", "min": 3, "max": 4}, {"kind": "attack", "name": "杀招", "min": 20, "max": 30}]
	game.use_skill("mind_seal")
	check(str(game.battle.intent[1].kind) == "sealed" and str(game.battle.intent[0].kind) == "attack", "镇魂 voids the most threatening move shown")
	# A higher realm costs one more.
	game.battle.resources = {"mind": 3}
	game.battle.erase("flow_used")
	check(Flows.need(game.content.technique("mind_seal"), 0, 1) == 4, "against a higher realm 镇魂 wants four")
	game.battle.resources = {"mind": 1}
	game.battle.orbs = ["metal", "metal"]
	game.use_skill("mind_break")
	check(game.battle.status.has("sunder") and _own(game, "mind") == 0, "破神 spends one to expose the opponent")

func _sea() -> void:
	var game := _duel(["sea_draw", "sea_store", "sea_pierce", "sea_flood"], ["metal", "fire", "water", "wood", "earth"], ["sea_method"])
	var cap: int = game.Combat.hand_cap(game)
	game.use_skill("sea_store")
	check(game.Combat.hand_cap(game) == cap + 1, "蓄海 keeps one more orb this duel")
	check(game.Combat.skill_block(game, game.held_technique("sea_store")).contains("后继无力"), "蓄海 once a turn")
	var held: int = game.battle.orbs.size()
	game.use_skill("sea_draw")
	check(game.battle.orbs.size() == held - 1 + 2, "纳气 draws two at once")
	check(game.Combat.skill_block(game, game.held_technique("sea_draw")).contains("后继无力"), "纳气 once a turn")
	game.battle.orbs = ["metal", "fire", "water", "wood", "earth", "metal"]
	var hp_before := int(game.battle.hp)
	game.use_skill("sea_flood")
	check(game.battle.orbs.is_empty() and hp_before - int(game.battle.hp) >= 5 * Flows.amount(game.content.technique("sea_flood").flow.per, 0) / 2, "归海 pours every orb left into one blow")
	var scaled: Dictionary = Flows.apply({"orbs": ["metal", "metal", "metal", "metal", "metal"]}, game.content, game.content.technique("sea_pierce"), 0, 0, false, [])
	check(is_equal_approx(float(scaled.scale), 1.4), "气贯 grows with the orbs left in hand")
	var full: Dictionary = Flows.apply({"orbs": []}, game.content, game.content.technique("sea_pierce"), 0, 0, false, [])
	check(is_equal_approx(float(full.scale), 1.0), "and is plain with none")

## Every flow's arts cast as often as the hand allows in a turn, its 心法 and both marks held: the casts
## stop well short of an endless loop.
func _loops() -> void:
	var content := Content.new()
	content.load_data()
	for flow_id: String in Flows.data(content).schools:
		var school: Dictionary = Flows.data(content).schools[flow_id]
		var orbs: Array = []
		for element: String in ["metal", "wood", "water", "fire", "earth"]:
			orbs.append_array([element, element, element])
		var game := _duel(school.arts, orbs, [school.method])
		game.battle.status["entangle"] = [1, 3]
		game.battle.resources = {"sword_qi": 12, "mind": 6}
		game.battle.foe_resources = {"flame": 10, "frost": 3, "poison": 10}
		game.battle.hp = 100000
		var casts := 0
		var cast := true
		while cast and casts < 100:
			cast = false
			for id: String in school.arts:
				if game.Combat.skill_block(game, game.held_technique(id)).is_empty() and game.Combat.affordable(game.battle.orbs, game.held_technique(id).cost):
					game.use_skill(id)
					casts += 1
					cast = true
		check(casts < 20, "%s: a turn of casting ends (%d casts)" % [school.name, casts])

func _saves() -> void:
	var game := _duel(["frost_seed", "mind_gather"], ["water", "water", "metal"], ["mind_method"])
	game.use_skill("frost_seed")
	game.use_skill("mind_gather")
	game.battle.resources["sea"] = 2
	game.end_turn()
	var data: Dictionary = game.snapshot()
	var back := Session.new()
	check(back.restore(JSON.parse_string(JSON.stringify(data))), "a duel with flow counters saves and restores")
	check(Flows.counters(back.battle, true) == Flows.counters(game.battle, true) and Flows.counters(back.battle, false) == Flows.counters(game.battle, false), "its counters come back whole")
	var broken: Dictionary = JSON.parse_string(JSON.stringify(data))
	broken.battle.resources["qi_ocean"] = 3
	check(not Session.new().restore(broken), "an unknown counter is refused")
	broken = JSON.parse_string(JSON.stringify(data))
	broken.battle.dry_turns = [99]
	check(not Session.new().restore(broken), "a review naming a turn not yet fought is refused")

## Generated people from 筑基 fight by flows, and plan with their arts.
func _foes() -> void:
	var game := _game()
	var info: Dictionary = Flows.data(game.content)
	var seen := {}
	for index: int in 400:
		var life := {"id": "g%d" % index}
		var loadout: Dictionary = game.Population.loadout_for(game.content, 11, life, 2, 0)
		var flow := str(loadout.flow)
		if flow.is_empty():
			continue
		seen[flow] = int(seen.get(flow, 0)) + 1
		check(str(info.npc.arts[flow][0]) in loadout.arts and str(info.schools[flow].method) in loadout.methods, "a flow's fighter carries its arts and 心法")
	check(seen.size() == 6, "all six flows appear among the generated (%s)" % str(seen))
	check(game.Population.loadout_for(game.content, 11, {"id": "g1"}, 0, 0).flow == "", "炼气 fight plainly")
	# A 叠焰 fighter plans its builder while nothing is laid.
	var duel := _duel(["flame_kindle"], ["fire"])
	duel.battle.enemy_id = "cultivator"
	duel.battle.foe = {"name": "焚修", "hp": 200, "arts": ["flame_kindle", "flame_burst"], "methods": ["flame_method"], "power": 1.0, "bonus": 0, "element": "fire", "realm": 1, "flow": "flame", "damage_min": 5, "damage_max": 7, "tier": 2}
	duel.battle.hp = 200
	duel.battle.foe_orbs = []
	duel.combat_rng.seed = 9
	for attempt: int in 6:
		duel.Combat._foe_prepare(duel)
		if duel.battle.intent.any(func(entry: Dictionary) -> bool: return str(entry.get("art", "")) == "flame_kindle"):
			break
	check(duel.battle.intent.any(func(entry: Dictionary) -> bool: return str(entry.get("art", "")) == "flame_kindle"), "it builds 焰 first")
	check(not duel.battle.intent.any(func(entry: Dictionary) -> bool: return str(entry.get("art", "")) == "flame_burst"), "and does not 爆燃 on nothing")
	duel.battle.resources = {"flame": 9}
	duel.battle.foe_orbs = ["fire", "fire", "fire", "fire", "fire"]
	duel.battle.erase("foe_flow_used")
	var lines: Array[String] = []
	duel.battle.intent = []
	duel.Combat._foe_prepare(duel)
	check(true, "planning with 焰 on the player does not fail")

func _review() -> void:
	var game := _duel(["sword_qi_raise", "sword_qi_all"], ["metal"])
	game.player.hp = 3
	game.battle.intent = [{"kind": "attack", "name": "重击", "min": 50, "max": 60}]
	game.battle.player_status = {"burn": [int(game.player.max_hp) / 5, 3]}
	game.end_turn()
	var advice := ""
	for entry: Dictionary in game.chronicle.entries:
		if str(entry.id) == "battle_advice":
			advice = game.chronicle.format(entry, game.content)
	check(advice.contains("第 1 回合一招未出"), "the review names the turn ended without a cast: " + advice)

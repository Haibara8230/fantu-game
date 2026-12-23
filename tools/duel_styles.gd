extends SceneTree
## 斗法打法对比 (docs/DUEL_REWORK_20261223.md 四): the same duels played four ways, headless:
##   一键 only the first attack art; 乱按 any castable art; 最强 the strongest art, a shield only against a
##   wound-up blow; 应对 autoplay.gd, answering what the opponent shows.
## FANTU_FOES=<id>:<realm>:<stage>,… (default: every 炼气 foe at its own stage); FANTU_FIGHTS (default 40);
## FANTU_KITS=<name,…>: 散修, 青云, or a flow's id with its preview kit; FANTU_ACT=1 plays through a real
## outcome. Duels are fought in the "phantom" context, which has no aftermath, so one session serves many.
const Session = preload("res://scripts/core/session.gd")
const Combat = preload("res://scripts/core/combat.gd")
const ROOTS := [["metal", "wood", "fire"], ["water", "earth"], ["metal"], ["wood", "water", "fire", "earth"], ["fire", "earth", "metal"]]
const STYLES := ["一键", "乱按", "最强", "应对"]
var rng := RandomNumberGenerator.new()
var trial := {}

func _initialize() -> void:
	var fights := int(OS.get_environment("FANTU_FIGHTS")) if not OS.get_environment("FANTU_FIGHTS").is_empty() else 40
	var kits: Array = Array(OS.get_environment("FANTU_KITS").split(",", false))
	if kits.is_empty():
		kits = ["散修", "青云"]
	var specs: Array = Array(OS.get_environment("FANTU_FOES").split(",", false))
	var content = Session.new().content
	if specs.is_empty():
		for enemy_id: String in content.enemies:
			var enemy: Dictionary = content.enemies[enemy_id]
			if int(enemy.min_realm) == 0 and enemy.has("stage") and enemy.has("moves"):
				specs.append("%s:0:%d" % [enemy_id, int(enemy.stage)])
	for spec: String in specs:
		var parts := spec.split(":")
		# <id>:<realm>:<stage>:<hp>:<min>:<max> tries other numbers for the foe, for calibration.
		if parts.size() >= 6:
			var tried: Dictionary = content.enemies[parts[0]].duplicate(true)
			tried.hp = int(parts[3])
			tried.damage_min = int(parts[4])
			tried.damage_max = int(parts[5])
			trial = {parts[0]: tried}
		for kit: String in kits:
			var line := "%-13s %s-%s %-8s" % [parts[0], parts[1], parts[2], kit]
			for style: String in STYLES:
				line += " | " + _run(parts[0], int(parts[1]), int(parts[2]), kit, style, fights)
			print("STY ", line)
		trial = {}
	quit(0)

func _session(index: int, realm: int, stage: int, kit: String):
	var game := Session.new()
	game.encounters_enabled = false
	for enemy_id: String in trial:
		game.content.enemies[enemy_id] = trial[enemy_id]
	var roots: Array = ROOTS[index % ROOTS.size()]
	var schools: Dictionary = game.content.combat_flow_data.flows.schools
	if schools.has(kit) and game.content.technique_data.elements.has(str(schools[kit].get("element", ""))):
		var element := str(schools[kit].element)
		roots = [element] + roots.filter(func(root: String) -> bool: return root != element).slice(0, 1)
	game.new_game("试", 1000 + index, roots, "plain", {}, OS.get_environment("FANTU_DIFFICULTY"))
	game.player.realm = realm
	game.player.stage = stage
	if kit == "青云":
		game.Loadout.take_lineage(game, "qingyun")
	elif schools.has(kit):
		var starter: Array = schools[kit].get("starter", [])
		for art_id: String in starter:
			if not art_id in game.player.learned:
				game.player.learned.append(art_id)
			if not art_id in game.player.arts:
				game.player.arts.append(art_id)
	if realm > 0 or stage > 0:
		game.player.layers = {}
	game.refresh_realm_stats()
	# A won "phantom" raises the sense of one already at its height by nothing.
	game.player["deity"] = {"spells": {"sense": 99}}
	return game

func _run(foe: String, realm: int, stage: int, kit: String, style: String, fights: int) -> String:
	var wins := 0
	var turns := 0
	var left := 0
	var games: Array = []
	for index: int in ROOTS.size():
		games.append(_session(index, realm, stage, kit))
	for fight: int in fights:
		var game = games[fight % games.size()]
		var layers: Dictionary = game.player.layers.duplicate(true)
		rng.seed = 77 + fight
		game.combat_rng.seed = 9000 + fight * 13
		game.player.hp = game.player.max_hp
		Combat.begin_battle(game, foe, "phantom")
		var count := 0
		var low := 0
		while not game.battle.is_empty() and count < 40:
			count += 1
			low = int(game.player.hp)
			_turn(game, style)
		turns += count
		if game.battle.is_empty() and int(game.player.hp) > 1:
			wins += 1
			left += int(game.player.hp) * 100 / int(game.player.max_hp)
		game.battle.clear()
		game.player.layers = layers
	return "%s %3d%% 余%2d%% %.1f回" % [style, wins * 100 / fights, left / maxi(1, wins), float(turns) / fights]

func _turn(game, style: String) -> void:
	if style == "应对":
		Combat.plain_turn(game)
		return
	for step: int in 10:
		if game.battle.is_empty():
			return
		var open: Dictionary = Combat.Autoplay.ready(game)
		var pick := ""
		match style:
			"一键":
				for id: String in game.active_skills():
					if game.held_technique(id).kind == "attack":
						pick = id if open.has(id) else ""
						break
			"乱按":
				if not open.is_empty():
					pick = open.keys()[rng.randi() % open.size()]
			"最强":
				var landing: bool = game.battle.get("intent", []).any(func(entry: Dictionary) -> bool: return bool(entry.get("landing", false)))
				pick = Combat.Autoplay._best(open, func(id: String, art: Dictionary) -> float:
					if art.kind == "guard":
						return 1000.0 if landing and Combat.Tempo.casts(game, id) == 0 else 0.0
					if art.kind == "heal":
						return 500.0 if int(game.player.hp) * 5 < int(game.player.max_hp) * 2 else 0.0
					return float(art.get("damage_max", 0)) * (1.3 if Combat.combo_holds(game, art) else 1.0) if art.kind == "attack" else 0.0)
		if pick.is_empty():
			break
		Combat.use_skill(game, pick)
	if not game.battle.is_empty():
		Combat.end_turn(game)

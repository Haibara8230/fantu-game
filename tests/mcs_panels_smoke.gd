extends SceneTree
const SaveStore = preload("res://scripts/core/save_store.gd")
const Lives = preload("res://scripts/core/lives.gd")
const WelcomeScreen = preload("res://scripts/ui/welcome_screen.gd")
var main
var checks := 0
var failures := 0

func _initialize() -> void:
	create_timer(60).timeout.connect(func() -> void: printerr("MCS panels timeout"); quit(1))
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func button(text: String) -> Button:
	for node: Button in main.center.find_children("*", "Button", true, false) + main.foot.find_children("*", "Button", true, false):
		if node.text.begins_with(text):
			return node
	return null

func words() -> String:
	return "\n".join((main.center.find_children("*", "Label", true, false) + main.foot.find_children("*", "Label", true, false)).map(func(node: Label) -> String: return node.text))

func settled(page: String) -> void:
	main.set_view(page)
	await process_frame
	await process_frame
	check(main.window.get_global_rect().end.x <= root.size.x + 1 and main.window.get_global_rect().position.x >= -1, page + " window fits viewport")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, page + " content stays within window width")

## 论道 (debate_view.gd): from a friend's options to the topics, the cards and the reckoning, fitting the
## window at each size.
func _debate() -> void:
	var s = main.session
	main.session.player.location = "town"
	var friend := ""
	for person_id: String in s.present_npcs():
		if s.is_generated(person_id) and s.person(person_id).attitude != "hostile" and not s.Debate.stages_of(s, person_id).is_empty() and s.Debate.block(s, person_id).contains("熟悉"):
			friend = person_id
			break
	s.mark_met(friend)
	s.Events.person(s, friend).relation = 40
	for path: String in s.Debate.stages_of(s, friend):
		s.Dao.ensure(s).xp[path] = 8000
	s.Dao.ensure(s).inspiration = 80000
	main.render()
	main.open_person(friend)
	await process_frame
	check(button("论道") != null and not button("论道").disabled, "a friend offers 论道")
	button("论道").pressed.emit()
	await process_frame
	await process_frame
	check(main.view == "debate" and words().contains("对方") and button("论此道") != null, "论道 opens the topics with the other's 道境")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "the topics fit the window")
	button("论此道").pressed.emit()
	await process_frame
	await process_frame
	check(not s.lundao.is_empty() and main.center.find_child("DebateCard0", true, false) != null and words().contains("论题"), "choosing a topic deals the cards")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1 and main.window.get_global_rect().end.x <= root.size.x + 1, "the board fits the window")
	var day := int(s.world.day)
	for click: int in 60:
		if s.lundao.is_empty():
			break
		var card: Button = main.center.find_child("DebateCard0", true, false)
		if card != null and int(s.lundao.hand[0]) >= int(s.lundao.need) and int(s.lundao.done) < int(s.lundao.count):
			card.pressed.emit()
		elif button("下一回合") != null:
			button("下一回合").pressed.emit()
		else:
			button("结束论道").pressed.emit()
		await process_frame
	check(s.lundao.is_empty() and int(s.world.day) == day + 3 and main.selected_npc == friend, "the debate is reckoned and the friend is faced again")
	s.Events.person(s, friend).relation = 0
	# The 悟道 page: the insight that goes first, the month's lecture and the elder at the gate.
	var affiliation: Variant = s.player.get("affiliation", "")
	s.player.affiliation = "qingyun"
	s.player.location = str(s.Sect.info(s, "qingyun").place)
	s.Renown.change(s, 200)
	await settled("dao")
	check(words().contains("待吸收感悟") and words().contains("闭关时顺带消化") and button("听讲") != null and not button("听讲").disabled and button("拜访") != null, "the 悟道 page tells of the insight waiting, the lecture and the elder")
	s.player.affiliation = affiliation
	s.world.day += 100

## 产地与求购 (market.gd): the trading table tells what the place can still pay and where goods come
## from; the board posts what someone near and in town lacks, fitting the window.
func _market() -> void:
	var session = main.session
	session.player.location = "market"
	session.add_item("ore_xuantie", 3)
	main.open_trade()
	await process_frame
	await process_frame
	check(words().contains("此地本月还收"), "the trading table says what the place can still pay for goods")
	var offer: Button = button("玄铁锭")
	check(offer != null and offer.tooltip_text.contains("天南产"), "a good from afar says where it comes from")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "trade content stays within window width")
	var wanting := ""
	for person_id: String in session.People._people_on(session, int(session.world.day)).get("market", []):
		if session.is_generated(person_id) and session.People.npc_location(session, person_id) == "market" and session.People.bring_near(session, person_id):
			wanting = person_id
			break
	check(not wanting.is_empty(), "someone lives in 云溪 to post a notice")
	if wanting.is_empty():
		return
	var state: Dictionary = session.People.life_state(session, wanting)
	state.realm = 0
	state.xp = Lives.need_xp(session.content, 0)
	state.items = {}
	state.need = "foundation_pill"
	state.stones = 2000
	state.doing = "trade"
	state.until = int(session.world.day) + 120
	main.set_view("place")
	main.select_spot("street")
	await process_frame
	await process_frame
	var notice: Button = button("求购：")
	check(notice != null and notice.text.contains("筑基丹") and notice.disabled == (session.item_count("foundation_pill") == 0), "the board posts the notice, open only with the pill in hand: %s" % (notice.text if notice != null else str(session.Market.notices(session))))
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "board content stays within window width")
	main.close_spot()

## 神游太虚 (roam_view.gd) from 化神, and the 仙术 row in the 飞升天劫 (battle_view.gd), fitting the window.
func _roam() -> void:
	var session = main.session
	var realm_was := int(session.player.realm)
	var location_was := str(session.player.location)
	session.player.realm = 4
	session.player["deity"] = {"dao": "earth", "temper": 0, "soul": 0}
	session.Dao.ensure(session).xp["earth"] = 150000
	session.player.location = "sect"
	session.player.stones = maxi(int(session.player.stones), 3000)
	session.refresh_realm_stats()
	session.roam()
	await settled("roam")
	check(button("神游太虚") != null and words().contains("天地·土") and button("照见己身幻象") != null, "the 神游 page lists the 仙术 held and offers a roam and the phantom")
	session.Ascension.start_countdown(session)
	main.render()
	await process_frame
	check(words().contains("天 劫") and words().contains("劫数：") and words().contains("通路："), "and when the 天劫 falls and what the way has made ready")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "the 神游 page stays within the window")
	await settled("status")
	check(words().contains("落于历元"), "the status page keeps the 天劫 in sight")
	session.Combat.begin_tribulation(session, "tribulation_ascend")
	session.battle.ascension = "reopen"
	main.battle_secret_open = true
	main.battle_record_open = true
	main.render()
	await process_frame
	await process_frame
	var spell := false
	for node: Button in main.find_children("*", "Button", true, false):
		spell = spell or node.text.begins_with("天地·土")
	check(spell, "in the 飞升天劫 the 仙术 sit beside the 禁忌秘术")
	main.battle_secret_open = false
	main.battle_record_open = false
	session.battle.clear()
	session.player.erase("deity")
	session.player.realm = realm_was
	session.player.location = location_was
	session.refresh_realm_stats()
	main.render()

## 表白 (batch 7, confess_view.gd): the three questions, the score's parts, fitting the window.
func _confess() -> void:
	var session = main.session
	var realm_was := int(session.player.realm)
	session.player.realm = 1
	var person := ""
	for candidate: String in session.living_people():
		if session.is_generated(candidate) and session.People.bring_near(session, candidate):
			person = candidate
			break
	session.Events.person(session, person).relation = 200
	main.open_confess(person)
	await process_frame
	await process_frame
	check(main.view == "confess" and button("表白") != null and words().contains("合计") and words().contains("1. "), "the 表白 page asks its three questions and tells the score")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "the 表白 page stays within the window")
	main.close_overlay()
	session.player.realm = realm_was
	main.render()

## City guards and a raid's terms (batch 7, standing.gd), fitting the screen.
func _standing() -> void:
	var session = main.session
	var location_was := str(session.player.location)
	session.world.flags["tiannan_known"] = true
	var renown_was: int = session.Renown.value(session)
	session.Renown.change(session, -60 - renown_was)
	session.player.location = "nanming"
	main.selected_spot = ""
	main.set_view("place")
	await process_frame
	await process_frame
	var bribe := false
	for node: Button in main.find_children("*", "Button", true, false):
		bribe = bribe or node.text.begins_with("打点城卫")
	check(bribe, "a barred city offers to pay off its guards")
	session.player.location = "chixiao_gate"
	main.render()
	await process_frame
	main.raid_preview = "chixiao"
	main.select_spot("recruit")
	await process_frame
	await process_frame
	check(words().contains("先看清得失") and button("杀上山门") != null and button("作罢") != null, "a raid shows its terms before it begins")
	check(main.center.get_combined_minimum_size().x <= main.window.size.x + 1, "the raid's terms stay within the window")
	main.raid_preview = ""
	main.close_spot()
	session.Renown.change(session, renown_was - session.Renown.value(session))
	session.player.location = location_was
	main.render()

## The opening's 难度 page (batch 7, welcome_screen.gd), fitting the screen.
func _challenge_page() -> void:
	main.welcome_choice = {}
	main._show_welcome()
	await process_frame
	main.welcome_choice.custom = true
	WelcomeScreen.goto(main, 1)
	await process_frame
	await process_frame
	var choices: Array = main.welcome_layer.find_children("*", "Button", true, false).filter(func(node: Button) -> bool: return node.text.begins_with("普通 · ") or node.text.begins_with("绝境 · "))
	check(choices.size() == 2, "the opening's 难度 page lists the levels")
	check(choices.all(func(node: Button) -> bool: return node.get_global_rect().end.x <= root.size.x + 1 and node.get_global_rect().position.x >= -1), "and they fit the screen")
	main.close_welcome()
	main.render()

func run() -> void:
	root.size = Vector2i(1920, 1080)
	main = load("res://scenes/main.tscn").instantiate()
	var folder := "res://.tmp/mcs_panels_%d" % Time.get_ticks_usec()
	main.manual_store = SaveStore.new(folder + "/manual")
	main.auto_store = SaveStore.new(folder + "/auto")
	main.trial_store = SaveStore.new(folder + "/trial")
	main.choice_store = SaveStore.new(folder + "/choice")
	main.guide_path = folder + "/guide.cfg"
	main.settings_path = folder + "/settings.cfg"
	root.add_child(main)
	main.close_welcome()
	main.session.encounters_enabled = false
	main.session.new_game("界面测试", 42, ["earth", "fire"])
	main.started = true
	main.session.player.stones = 3000
	await settled("dao")
	check(main.center.find_child("DaoRing", true, false) != null and main.session.content.dao_data.paths.has(main.dao_path), "the page opens on a path of its own choosing")
	(main.center.find_child("DaoPath_earth", true, false) as Button).pressed.emit()
	await process_frame
	check(button("御土") != null and not button("御土").disabled, "initial understanding enables first earth node")
	button("御土").pressed.emit()
	check("earth_guard" in main.session.Dao.state(main.session).nodes and button("御土").text.contains("已领悟"), "node click allocates and updates its display")
	main.session.Dao.gain(main.session, "earth", 1200, true)
	main.session.player.location = "town"
	await settled("insight")
	check(button("感悟大道") != null, "retreat insight links pending understanding to Dao page")
	button("感悟大道").pressed.emit()
	check(main.view == "dao", "Dao shortcut opens correct page")
	await settled("arts")
	check(main.center.find_children("LoadoutSlot*", "Button", true, false).size() == 10, "ten configurable art slots")
	main.center.find_child("LoadoutSlot2", true, false).pressed.emit()
	check(main.arts_slot == 1, "slot selection changes replacement target")
	await settled("methods")
	check(main.center.find_children("LoadoutSlot*", "Button", true, false).size() == int(main.session.content.rules.method_slots), "method slots follow gameplay rules")
	main.session.add_item("longhu_dan", 1)
	await settled("bag")
	var cell: Button = main.center.find_child("BagCell_longhu_dan", true, false)
	check(cell != null, "preparation medicine appears as inventory cell")
	cell.pressed.emit()
	check(words().contains("龙虎丹") and button("服用") != null, "selected item exposes correct action")
	button("服用").pressed.emit()
	check("longhu_dan" in main.session.Prebattle.pending(main.session), "inventory action consumes preparation medicine before battle")
	main.session.Alchemy.learn(main.session, "liaoshang")
	main.session.add_item("huichun_grass", 8)
	main.session.add_item("lingzhi", 2)
	await settled("alchemy")
	check(main.alchemy_plan.main.herb == "huichun_grass" and words().contains("药性") and words().contains("活血") and words().contains("辅药一") and button("自行配药") != null, "the alchemy page sets out the four slots, what they give and brewing freely")
	main.session.player.location = "market"
	main.session.add_item("ore_qinggang", 4)
	main.session.add_item("silk_qing", 4)
	await settled("forge")
	button("组合多种材料").button_pressed = true
	check(main.forge_plan.has("materials") and words().contains("消耗"), "mixed material controls and actual costs are available")
	main.forge_plan.materials = {"ore_qinggang": 2, "silk_qing": 1}
	main.render()
	check(words().contains("青钢锭 ×2") and words().contains("青丝 ×1"), "forge preview lists each selected material count")
	# Lit, the forge makes a piece and stages it (rite.gd).
	main.session.player.stones = maxi(500, int(main.session.player.stones))
	main.forge_plan.materials = {"ore_qinggang": 3}
	main.render()
	var bag_before: Array = main.session.player.items.keys()
	check(not button("开炉炼器").disabled, "the forge can be lit: " + button("开炉炼器").tooltip_text)
	button("开炉炼器").pressed.emit()
	await process_frame
	check(main.session.player.items.keys().any(func(id: String) -> bool: return not id in bag_before) and main.session.chronicle.entries.any(func(entry: Dictionary) -> bool: return entry.id == "forged") and not main.presenting, "and the piece is told when it is done")
	main.GainsCard.close(main)
	main.session.pending_event = {}
	main.story = {}
	# The goals' slips: the way to one elsewhere opens the map with it chosen; tracking puts it first.
	main.session.player.location = "sect"
	main.session.world.storylines["mirror"] = {"state": "active", "step": 0, "since": int(main.session.world.day), "begun": true, "base": {}}
	await settled("goals")
	var slip: Control = main.center.find_child("Goal_story_mirror", true, false)
	check(slip != null and words().contains("还有"), "a goal waiting for a night says how long")
	var way: Array = slip.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("去白鹭渡"))
	check(way.size() == 1, "and offers the way there")
	slip.find_children("*", "Button", true, false).back().pressed.emit()
	check(main.tracked_goal == "story:mirror" and str(load("res://scripts/ui/goals.gd").displayed(main)[0].id) == "story:mirror", "a tracked goal comes first")
	main.map_to("ferry")
	check(main.view == "map" and main.map_target == "ferry" and button("启程前往白鹭渡") != null, "the way opens the map with the place chosen")
	for kind: String in main.session.content.bonds_data.letters:
		var words_of: String = preload("res://scripts/core/chronicle.gd").letter_text({"npc": "lu_chengzhou", "kind": "bond:" + kind, "item": "huiqi_pill", "place": "ridge", "amount": 1, "repay": 2, "count": 1, "realm_name": "筑基"}, main.session.content)
		check(not words_of.contains("失传") and not words_of.contains("{"), "%s has words for the people of the story: %s" % [kind, words_of])
	check(main.world_map.goals_at.get("ferry", []).has("镜中旧城") and main.world_map.first_goal == "ferry" and words().contains("此地目标 · 镜中旧城"), "the map marks where goals lie, the first apart")
	main.tracked_goal = ""
	main.session.player.location = "town"
	main.render()
	for person: String in main.session.present_npcs():
		main.open_person(person)
		await process_frame
		check(button("离开") != null and (button("查看") != null or button("收起") != null), "NPC commands preserve persistent profile and exit buttons")
		main.close_person()
		break
	await _debate()
	await _market()
	await _roam()
	await _challenge_page()
	await _standing()
	await _confess()
	root.size = Vector2i(2560, 1440)
	main.session.player.location = "market"
	for page: String in ["dao", "arts", "methods", "bag", "alchemy", "forge", "trade"]:
		await settled(page)
	await _debate()
	await _market()
	await _roam()
	await _challenge_page()
	await _standing()
	await _confess()
	print("MCS PANELS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

extends SceneTree
## Screenshots of the main screens for layout review, run from a copy of the project whose override.cfg
## puts the window off-screen without focus and keeps a user dir of its own (tools/capture.ps1), so
## the player's settings and saves are never touched. Usage after `--`: <output dir> <width>x<height>.
const SaveStore = preload("res://scripts/core/save_store.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
var main
var out_dir := ""
var shots := 0
var only: PackedStringArray = []
var taken := {}

func _initialize() -> void:
	# Only from capture.ps1's copy: anywhere else this would write into the player's own user dir.
	if not OS.get_user_data_dir().ends_with("fantu_capture"):
		printerr("CAPTURE refused: not running with the capture's own user dir (%s); use tools/capture.ps1" % OS.get_user_data_dir())
		quit(1)
		return
	create_timer(520.0, true, false, true).timeout.connect(func() -> void: printerr("CAPTURE timed out"); quit(1))
	call_deferred("_run")

func _shot(name: String) -> void:
	main.render()
	if not only.is_empty() and not name in only:
		# A duel leaving the stage puts the clock back to its own pace.
		Engine.time_scale = 4.0
		return
	for frame: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(out_dir.path_join(name + ".png"))
	shots += 1
	_overflow(name)
	taken[name] = true
	if not only.is_empty() and Array(only).all(func(wanted: String) -> bool: return taken.has(wanted)):
		print("CAPTURE: %d shots in %s" % [shots, out_dir])
		quit(0)
		await create_timer(60.0).timeout

## Says when a page runs past its window, and which buttons one must scroll to reach.
func _overflow(name: String) -> void:
	var scroll: ScrollContainer = main.center.get_parent() as ScrollContainer
	if scroll == null or not main.center.is_visible_in_tree() or main.center.size.y <= scroll.size.y + 2.0:
		return
	var edge := scroll.get_global_rect().end.y
	var below: Array = main.center.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.is_visible_in_tree() and button.get_global_rect().end.y > edge + 4.0).map(func(button: Button) -> String: return button.text.left(14))
	print("OVERFLOW %s: %d over %d; %d buttons below: %s" % [name, int(main.center.size.y), int(scroll.size.y), below.size(), ", ".join(below.slice(0, 6))])

## Every room, spot and event picture that moves, six to a sheet at its own shape: what is told of a picture
## in data/art.json `scenery` can be held against it.
func _moving_pictures() -> void:
	var names: Array = main.ArtLibrary.scenery().keys().filter(func(id: String) -> bool: return ResourceLoader.exists("res://assets/art/scenes/%s.png" % id) or ResourceLoader.exists("res://assets/art/events/%s.png" % id))
	for sheet: int in ceili(names.size() / 6.0):
		if not only.is_empty() and not "04p_%d" % sheet in only:
			continue
		var layer := ColorRect.new()
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.color = Color.BLACK
		main.add_child(layer)
		var shown: Array = names.slice(sheet * 6, sheet * 6 + 6)
		for index: int in shown.size():
			var folder := "scenes" if ResourceLoader.exists("res://assets/art/scenes/%s.png" % shown[index]) else "events"
			var picture := TextureRect.new()
			picture.texture = load("res://assets/art/%s/%s.png" % [folder, shown[index]])
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var shape: Vector2 = picture.texture.get_size()
			picture.position = Vector2(index % 2 * 640, index / 2 * 240)
			picture.size = shape * minf(636.0 / shape.x, 236.0 / shape.y)
			layer.add_child(picture)
			var moving: Control = main.Scenery.new()
			moving.art = picture.texture
			picture.add_child(moving)
			moving.time = 12.0
			moving.follow(main.ArtLibrary.scenery(), 130)
		await _shot("04p_%d" % sheet)
		layer.queue_free()

## Every cave's map with all its rooms entered and their guardians in place, six to a sheet.
func _cave_maps() -> void:
	var CaveMap = load("res://scripts/ui/cave_map.gd")
	var caves: Dictionary = main.session.content.cave_data
	var names: Array = caves.keys()
	for sheet: int in ceili(names.size() / 6.0):
		if not only.is_empty() and not "04q_%d" % sheet in only:
			continue
		var layer := ColorRect.new()
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.color = Color.BLACK
		main.add_child(layer)
		var shown: Array = names.slice(sheet * 6, sheet * 6 + 6)
		for index: int in shown.size():
			var map: Control = CaveMap.new()
			for room: Dictionary in caves[shown[index]].rooms:
				map.rooms.append({"id": room.id, "at": Vector2(room.map[0], room.map[1]), "prop": str(main.ArtLibrary.cave_rooms(shown[index]).get(room.id, "")), "entered": true, "guard": str(room.get("guardian", "")), "chest": room.has("loot") and not room.has("guardian"), "gleam": room.has("hidden")})
				if room.get("start", false):
					map.stands = room.id
				for link: String in room.links:
					if str(room.id) < link:
						map.passages.append([str(room.id), link])
			layer.add_child(map)
			map.position = Vector2(index % 2 * 640, index / 2 * 240)
			map.size = Vector2(636, 226)
		await _shot("04q_%d" % sheet)
		layer.queue_free()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 2 and not args[2].is_empty():
		only = args[2].split(",")
		# A few shots are wanted: hurry through the waits before all the others.
		Engine.time_scale = 4.0
	out_dir = args[0] if args.size() > 0 else OS.get_user_data_dir().path_join("captures")
	var size := Vector2i(1920, 1080)
	if args.size() > 1 and args[1].contains("x"):
		size = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out_dir)
	var window := root.get_window()
	window.mode = Window.MODE_WINDOWED
	window.size = size
	window.position = Vector2i(-size.x - 4000, -size.y - 4000)
	main = load("res://scenes/main.tscn").instantiate()
	# Saves, teaching cards and settings stay in the copy (inside the project's .tmp), off the system drive.
	var local := "res://.capture_data"
	main.manual_store = SaveStore.new(local + "/manual")
	main.auto_store = SaveStore.new(local + "/auto")
	main.trial_store = SaveStore.new(local + "/trial")
	main.choice_store = SaveStore.new(local + "/choice")
	main.guide_path = local + "/guide.cfg"
	main.settings_path = local + "/settings.cfg"
	root.add_child(main)
	main.audio.settings_path = local + "/settings.cfg"
	window.size = size
	window.position = Vector2i(-size.x - 4000, -size.y - 4000)
	main.session.encounters_enabled = false
	# Cards switched off by an earlier run would stay off in the capture's own user dir.
	main.set_guide_enabled(true)
	await create_timer(1.0).timeout
	await _shot("01_title")
	main.WelcomeScreen.choose(main)
	await _shot("01_welcome")
	_press("金")
	_press("木")
	_press("火")
	_press("二 · 来历")
	_press("镖局少年")
	await _shot("01e_welcome_life")
	_press("三 · 道号")
	await _shot("01f_welcome_name")
	# The dream before the journey (prologue.gd).
	main.name_input.text = "青禾"
	main.embark()
	await _shot("01g_dream_gate")
	main.close_story()
	await _shot("01h_dream_child")
	main.close_story()
	main.close_story()
	await create_timer(1.5).timeout
	await _shot("01i_dream_duel")
	main.session.Prologue.over(main.session, true)
	main.wake()
	await _shot("01j_wake")
	main.session.player.clear()
	main.welcome_choice = {}
	main._show_welcome()
	_press("自定义")
	# The pages of the opening (welcome_screen.gd): the roots, a page of talents, the overview.
	_press("天骄 · 40 点")
	_press("灵根")
	_press("天灵根（8")
	_press("金")
	await _shot("01b_welcome_roots")
	_press("先天体质")
	_press("锐金之体")
	await _shot("01c_welcome_body")
	_press("总览")
	await _shot("01d_welcome_summary")
	main.name_input.text = "青禾"
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": ["danqi", "touyao"], "flaws": []}
	main.intro_finished_once = true
	main.close_welcome()
	main._show_welcome()
	main.name_input.text = "青禾"
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": ["danqi", "touyao"], "flaws": []}
	main.begin()
	# The 入世 opening: the inn at 青石镇, then the gate of 云溪 and the city with its inn.
	await _shot("02a_rushi_inn")
	main.scene_on()
	main.scene_on()
	await create_timer(1.2).timeout
	await _shot("02a2_rushi_inn_lu")
	main.scene_skip()
	await create_timer(1.2).timeout
	await _shot("02a3_rushi_inn_choice")
	main.choose("help")
	main.set_guide_enabled(false)
	for told: Array in [["rushi_inn", 3, "town"], ["ye_dry", 2, "market"], ["liu_snow", 3, "ridge"], ["wr_maps", 4, "ferry"], ["eve_ground", 1, "ferry"], ["rushi_bench", 5, "ferry"], ["rushi_bench", 9, "ferry"], ["eve_pei", 2, "ridge"], ["eve_night", 1, "town"], ["crest_ferry", 1, "ferry"], ["crest_teahouse", 5, "town"], ["crest_street", 5, "market"], ["pines_wounded", 4, "ridge"], ["ruin_brother", 4, "ruin"], ["ask_shen_foundation", 4, "market"], ["ask_gu_foundation", 8, "sect"], ["tianhe_reflection", 6, "ferry"], ["xiao_street", 4, "market"], ["order_first", 1, "market"], ["valley_thanks", 3, "market"], ["league_lamp", 4, "market"], ["qingdeng_choice", 5, "market"], ["river_mark", 5, "ferry"], ["river_mark", 7, "ferry", "_bed"], ["night_market", 3, "market"], ["night_market", 6, "market", "_end"], ["wr_share", 9, "market", "_end"], ["azhi_tag", 2, "ridge"], ["azhi_tag", 6, "ridge", "_end"], ["azhi_token", 1, "ruin"], ["azhi_token", 5, "ruin", "_end"], ["slope_caravan", 2, "ridge"], ["slope_caravan", 6, "ridge", "_end"], ["slope_common_return", 1, "wild"], ["slope_leased_return", 3, "wild"], ["spring_omen", 4, "wild"], ["xiao_lost_again", 1, "market"], ["xiao_lost_again", 6, "market", "_end"], ["letter_early", 9, "market"], ["carried_gate", 4, "sect"], ["storm_shrine", 3, "ridge"], ["storm_smith", 2, "ridge"], ["storm_smith", 9, "ridge", "_choice"], ["river_steps", 2, "wild"], ["river_niche", 3, "wild"], ["river_niche", 9, "wild", "_choice"], ["herb_shortage", 5, "market"], ["azhi_father", 5, "ridge"], ["remnant_soul", 4, "ruin"], ["heart_demon", 2, "sect"], ["rushi_path", 1, "town"], ["rushi_path", 9, "town", "_choice"], ["rushi_gate", 3, "market"], ["rushi_gate", 9, "market", "_choice"], ["rushi_auction", 1, "market"], ["rushi_auction", 3, "market", "_mirror"], ["rushi_auction", 6, "market", "_wen"], ["rushi_auction", 9, "market", "_shy"], ["rushi_auction", 12, "market", "_choice"], ["qianlong_entry", 1, "market"], ["qianlong_entry", 9, "market", "_choice"], ["xiao_lost1", 3, "market"], ["xiao_lost1", 9, "market", "_choice"], ["xiao_after1", 1, "market"], ["xiao_after1", 9, "market", "_choice"], ["baicao_choice", 4, "ridge"], ["baicao_choice", 9, "ridge", "_choice"]]:
		main.session.pending_event = {"id": told[0], "day": int(main.session.world.day)}
		main.session.world.flags["lamp_nobody"] = true
		main.scene_step = 0
		main.render()
		for step: int in int(told[1]):
			main.scene_on()
		await create_timer(1.2).timeout
		await _shot("02h_scene_%s%s" % [told[0], told[3] if told.size() > 3 else ""])
		main.session.pending_event = {}
	for told: Array in [["epiphany", 1, "ferry"], ["humble_spring", 3, "ridge"], ["humble_echo", 2, "sect"], ["humble_temper", 9, "ridge"], ["bounty_found", 1, "ridge"], ["bounty_twist", 9, "market"], ["spring_scale", 2, "wild"], ["spring_drawer", 3, "market"], ["spring_fish", 9, "wild"], ["xu_dew", 5, "sect"], ["xu_list", 4, "sect"], ["xu_night", 3, "sect"], ["xu_page", 9, "sect"], ["qian_sign", 5, "town"], ["qian_needle", 4, "ridge"], ["qian_open", 2, "market"], ["qian_road", 9, "ferry"], ["eve_after", 2, "town"], ["baicao_slope", 4, "ridge"], ["baicao_door", 1, "ridge"]]:
		main.session.player.location = told[2]
		main.session.pending_event = {"id": told[0], "day": int(main.session.world.day), "values": {"foe": "「鬼影」萧舟", "board_name": "云溪告示"}}
		main.scene_step = 0
		main.render()
		for step: int in int(told[1]):
			if main.scene_step < main.session.Events.scene(main.session).size():
				main.scene_on()
		await create_timer(1.2).timeout
		await _shot("02h_scene_%s" % told[0])
		main.session.pending_event = {}
	# Moments that need no choice, played out all the same.
	for told: Array in [["ferry_boatman", 3, "ferry"], ["meet_shen", 4, "market"], ["shen_mo_recipe", 5, "market"], ["spirit_eye", 2, "wild"], ["valley_trail", 2, "wild"], ["azhi_sealed", 4, "ridge"], ["azhi_spring", 1, "ridge"], ["rushi_auction_over", 9, "town"], ["qianlong_y1_over", 1, "market"], ["serpent_averted", 9, "wild"], ["spring_warning_heeded", 3, "town"]]:
		main.session.player.location = told[2]
		main.session.log_event("event", {"event": told[0], "part": "chronicle"})
		main._stage_story(int(main.session.chronicle.added) - 1)
		for step: int in int(told[1]):
			if main._telling_scene():
				main.scene_on()
		await create_timer(1.2).timeout
		await _shot("02n_moment_%s" % told[0])
		main.story = {}
	# Who is met with a blade in hand: beaten and waiting, come for a brother, come for the reward.
	main.session.player.location = "ridge"
	for met: Array in [["victory_terms", "rogue"], ["victory_terms", "shui_fei"], ["victory_terms", "mo_tan"], ["victory_terms", "zhui_bing"], ["grudge_ambush", "rogue"], ["bounty_hunter", "zhui_bing"]]:
		main.session.pending_event = {"id": met[0], "day": int(main.session.world.day), "values": {"enemy": met[1], "foe": str(main.session.content.enemies[met[1]].name), "words": str(main.session.content.feuds.causes.comrade), "pay": "60", "bounty": "300", "grudge": "shot"}}
		main.session.world["grudges"] = [{"id": "shot", "enemy": met[1], "name": "拦路劫修", "cause": "comrade", "region": "tiannan", "since": 0}]
		main.scene_step = 0
		main.render()
		await create_timer(1.0).timeout
		await _shot("02j_%s_%s" % met)
		main.session.pending_event = {}
	main.session.player.location = "town"
	# One line for each feeling drawn beside a speaker.
	for told: Array in [["sweat", "ye_dry"], ["angry", "ye_dry"], ["shy", "lu_debt"], ["laugh", "wr_maps"], ["sigh", "eve_pei"], ["startle", "wr_jar"], ["think", "wr_maps"], ["glad", "lu_debt"], ["down", "lu_fail"]]:
		main.session.pending_event = {"id": told[1], "day": int(main.session.world.day)}
		main.render()
		var lines: Array = main.session.Events.scene(main.session)
		for step: int in lines.size():
			if str(lines[main.scene_step].get("mood", "")) == told[0]:
				break
			main.scene_on()
		await create_timer(1.2).timeout
		await _shot("02m_mood_%s" % told[0])
		main.session.pending_event = {}
	for met: String in ["road_ox", "road_ox_again", "road_rain", "road_grave", "road_kids", "road_bridge", "road_voice", "road_field", "road_night_boat", "road_letter", "road_fortune", "road_bag", "road_tea", "rushi_inn", "rushi_path", "rushi_gate", "road_peddler", "demon_scout", "pursued_traveller", "road_robbers", "herb_shortage", "slope_caravan", "slope_common_return", "slope_leased_return", "river_steps", "qingdeng_choice", "truth_choice", "tianhe_reflection", "storm_shrine", "baicao_choice", "letter_given", "road_leopard", "stay_fire", "stay_monkey", "stay_board", "stay_board_pot", "stay_lamp", "stay_bear", "stay_notes", "home_well", "home_crane", "home_cat", "home_cat_again", "home_letter", "home_letter_fly_back", "home_letter_true_back", "home_ladle", "home_margin", "home_bell", "home_steps", "home_line", "home_snore", "home_drill", "home_sword_names", "home_newcomer", "home_scratches", "home_flute", "home_fish", "home_wall_talk", "home_bill"]:
		main.session.pending_event = {"id": met, "day": int(main.session.world.day)}
		main.render()
		await create_timer(0.8).timeout
		await _shot("02i_%s" % met)
		main.session.pending_event = {}
	main.render()
	await _shot("02b_town")
	main.select_spot("inn")
	await _shot("02c_town_inn")
	main.close_spot()
	main.run(func() -> String: return main.session.travel("market"))
	await _shot("02d_yunxi_gate")
	main.choose("pass")
	main.story = {}
	main.GainsCard.close(main)
	await _shot("02e_market")
	# The lodge by the stream, let by the year, beside the inn.
	main.session.world.flags["yunxi_abode"] = true
	main.render()
	await _shot("02g_market_abode")
	main.session.world.flags.erase("yunxi_abode")
	main.render()
	while not main.session.pending_event.is_empty():
		main.choose(str(main.session.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return main.session.choice_available(choice))[0].id))
	main.story = {}
	main.set_guide_enabled(true)
	# The rest is a disciple of 青云: to the sect, where a wanderer sees only the recruiting terrace.
	main.run(func() -> String: return main.session.travel("sect"))
	while not main.session.pending_event.is_empty():
		main.choose(str(main.session.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return main.session.choice_available(choice))[0].id))
	main.story = {}
	main.GainsCard.close(main)
	main.set_guide_enabled(false)
	await _shot("02f_sect_wanderer")
	main.set_guide_enabled(true)
	main.run(main.session.join_sect)
	main.GainsCard.close(main)
	await _shot("02_story")
	main.close_story()
	await _shot("03_sect_with_card")
	# The cards that point at a button, one place after another.
	if only.is_empty() or ",".join(only).contains("03g_"):
		var pupil = main.session
		var stood: String = pupil.player.location
		var known: Array = pupil.player.get("taught", []).duplicate()
		var every: Array = main.Guide.tips().map(func(tip: Dictionary) -> String: return str(tip.id))
		for pair: Array in [["retreat", "sect"], ["retreat", "market"], ["retreat", "town"], ["map", "market"], ["map", "ridge"], ["gather", "ridge"], ["commissions", "market"], ["trade", "market"], ["people", "market"], ["letters", "town"], ["stories", "wild"]]:
			pupil.player.location = pair[1]
			pupil.player.taught = every.filter(func(id: String) -> bool: return id != pair[0])
			main.set_view("place")
			await _shot("03g_%s_%s" % pair)
		pupil.player.location = stood
		pupil.player.taught = known
		main.set_view("place")
	main.set_guide_enabled(false)
	await _shot("04_sect")
	main.select_spot("chamber")
	await _shot("04b_sect_chamber")
	main.select_spot("hall")
	await _shot("05_sect_hall")
	# A handwritten person's card, then a generated one's.
	main.open_person("xu_qinghe")
	await _shot("05b_person")
	var fellows: Array = main.session.present_npcs().filter(func(id: String) -> bool: return main.session.is_generated(id))
	if not fellows.is_empty():
		main.open_person(str(fellows[0]))
		await _shot("05c_person_generated")
	# The five sects' disciples in their colours, laid out side by side.
	var wall := GridContainer.new()
	wall.columns = 10
	main.add_child(wall)
	for sect: String in ["qingyun", "changqing", "canglan", "chixiao", "xuanyue"]:
		for index: int in 10:
			var fellow_id := "g:%d" % (9000 + index * 37 + sect.length() * 400)
			var fellow := {"name": "样", "generated": true, "kind": "disciple", "sect": sect, "gender": "male" if index % 2 == 0 else "female", "age": 20 + index * 5}
			main._pool_assignments[fellow_id] = main.ArtLibrary.pick_portrait(fellow_id, fellow, 1, main.ArtLibrary.pool_index(main.portrait_root))
			wall.add_child(main.PeopleView.portrait(main, fellow_id, fellow, Vector2(112, 140)))
	await _shot("05d_robes")
	wall.queue_free()
	main.close_spot()
	main.notice("闭关 3 个月，修为增加 360，灵力恢复。云溪斗法台贴出告示：潜龙会于三月一日至十五日报名，限四十岁以下的炼气修士，三轮斗法，点到为止；魁首得筑基丹一枚与功法玉简。沈墨传音：药铺新到了一批凝露草，道友若要炼回气丹，可来取用。")
	await _shot("06_long_notice")
	main.set_view("status")
	await _shot("07_status")
	if only.is_empty() or ",".join(only).contains("07s_"):
		for page: int in 4:
			main._open_settings()
			(main.settings_dialog.find_children("*", "TabContainer", true, false)[0] as TabContainer).current_tab = page
			await create_timer(0.3).timeout
			await _shot("07s_settings_%d" % page)
			main.settings_dialog.hide()
		main._ask_new_game()
		await create_timer(0.3).timeout
		await _shot("07s_new_game")
		main.new_game_dialog.hide()
	var s = main.session
	s.set_item_count("huichun_grass", 6)
	s.set_item_count("chiyan_flower", 2)
	s.set_item_count("foundation_pill_fine", 1)
	s.set_item_count("qiannian_shiru", 1)
	s.set_item_count("furnace_bronze", 1)
	s.set_item_count("recipe_huiqi", 1)
	s.add_item("j:" + s.Arsenal.generate_technique(s.content, s.world_rng, 3), 1)
	s.add_item(s.Arsenal.generate_equipment(s.content, s.world_rng, 2), 1)
	main.set_view("bag")
	await _shot("08_bag")
	main.set_view("arts")
	await _shot("09_arts")
	main.set_view("goals")
	await _shot("10_goals")
	main.set_view("messages")
	await _shot("11_messages")
	s.Storylines.start(s, "shen_order")
	s.Storylines.start(s, "mirror")
	s.Storylines.update(s)
	s.Storylines.send_letter(s, "lu_chengzhou", {"kind": "bond:congrats"})
	for offer: Dictionary in s.commission_offers("sect").slice(0, 2):
		s.accept_commission(str(offer.key))
	s.Events.apply(s, [{"relation": ["ye_zhiwei", 34]}, {"relation": ["xu_qinghe", 62]}, {"relation": ["liu_hanzhou", 12]}])
	for tab: String in ["people", "methods", "methods2", "dao", "chronicle", "system"]:
		if tab == "methods2":
			for method_id: String in ["t:breath:wood:1::0", "t:body:earth:1::5"]:
				s.player.learned.append(method_id)
				s.Layers.begin(s, method_id)
				s.equip_technique(method_id)
		main.set_view(tab.trim_suffix("2"))
		await _shot("11_%s" % tab)
	for tab: String in ["stories", "quests", "letters", "upcoming"]:
		main.set_view(tab)
		await _shot("11_%s" % tab)
	# An appointment ahead to mark on the retreat scroll: the autumn auction at 云溪.
	s.set_wake("yunxi_autumn", true)
	main.set_view("retreat")
	await _shot("12_retreat")
	s.add_item("j:t:breath:wood:1::0", 1)
	s.take_slip("t:body:earth:1::5")
	main.set_view("insight")
	await _shot("12b_insight")
	main.set_view("breakthrough")
	await _shot("13_breakthrough")
	# A sub-stage reached (rise_card.gd).
	var stage_was := int(s.player.stage)
	s.player.stage = 2
	s.refresh_realm_stats()
	main.RiseCard.show_for(main, {"max_hp": 112, "max_qi": 38, "attack": 4, "sense": 14}, [s.content.unlocks.doors["spot:market.lamp"], s.content.unlocks.doors["spot:market.tianji_board"]])
	await create_timer(1.4).timeout
	await _shot("13d_rise")
	main.RiseCard.close(main)
	s.player.stage = stage_was
	s.refresh_realm_stats()
	# 筑基 under way: the first round, half full with an art being paid for, and past 中品.
	s.founding = {"round": 1, "orbs": ["metal", "wood", "metal", "earth"], "drawn": ["metal", "wood"], "liquid": 0, "essence": 80, "most": 80, "cap": 6, "used": {}, "certain": false, "steps": 0, "xp": 0, "staked": "", "days": 90, "treasure": ""}
	s.log_event("founding_start", {"rounds": 9, "essence": 80, "goal": 100}, true)
	main.render()
	await _shot("13a_founding_first")
	s.founding.merge({"round": 5, "orbs": ["metal", "wood", "wood", "water", "earth"], "liquid": 58, "essence": 61}, true)
	main.render()
	main.forming_select(str(preload("res://scripts/core/founding.gd").entries(s)[0].id))
	await _shot("13a_founding_half")
	main.forming_cancel()
	s.founding.merge({"round": 9, "liquid": 134, "essence": 27}, true)
	await _shot("13a_founding_full")
	s.founding = {}
	# The 获得 card over the place, as after a commission or a duel.
	main.set_view("place")
	main.run(func() -> String:
		s.add_item("huichun_grass", 3)
		s.add_item("foundation_pill", 1)
		s.add_item("j:t:bolt:fire:2::0", 1)
		s.player.stones = int(s.player.stones) + 60
		return "")
	await _shot("13b_gains")
	main.GainsCard.close(main)
	s.Events.apply(s, [{"recipe": "liaoshang"}, {"recipe": "huiqi"}])
	main.set_view("place")
	main.select_spot("chamber")
	main.open_alchemy()
	await _shot("14_alchemy")
	main.set_view("map")
	await _shot("15_map")
	# 天南 known: the map's two pages, the gate drawn as an exit from the 云溪 market.
	main.session.world.flags["tiannan_known"] = true
	main.session.player.realm = 1
	main.session.refresh_realm_stats()
	main.select_map_target("nanming")
	await _shot("15d_map_gate")
	main.set_map_region("tiannan")
	await _shot("15e_map_tiannan")
	# Every place found, on both pages.
	var flags_known: Dictionary = main.session.world.flags.duplicate()
	for location: Dictionary in main.session.content.locations.values():
		if location.has("hidden_until"):
			main.session.world.flags[str(location.hidden_until)] = true
	await _shot("15f_map_tiannan_all")
	main.set_map_region("qingyun")
	main.select_map_target("ruin")
	await _shot("15g_map_all")
	main.session.world.flags = flags_known
	main.session.world.flags.erase("tiannan_known")
	main.session.player.realm = 0
	main.session.refresh_realm_stats()
	main.map_target = ""
	main.map_region = ""
	# The sect page of an inner disciple holding a duty.
	main.session.player.rank = main.session.Sect.rank_index(main.session, "inner")
	main.session.player.duty = "alchemy"
	main.session.player.duty_day = int(main.session.world.day)
	main.set_view("sect")
	await _shot("15c_sect_duty")
	main.session.player.rank = 0
	main.session.player.duty = ""
	main.set_view("map")
	# Mid-flight over the map (御剑): the figure on its blade between two places.
	main.world_map.traveller = main.world_map.node_position("sect").lerp(main.world_map.node_position("town"), 0.5)
	main.world_map.flying = true
	main.world_map.stride = 3.0
	main.world_map.queue_redraw()
	for frame: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("15b_map_flight.png"))
	shots += 1
	main.world_map.traveller = null
	main.world_map.flying = false
	s.player.location = "market"
	main.set_view("place")
	await _shot("16_market")
	main.open_trade()
	await _shot("17_trade")
	main.set_view("place")
	s.player.location = "sect"
	main.set_view("place")
	# The places as they move (scenery.gd), each in a month of its own.
	for pair: Array in [["town", 3], ["ferry", 7], ["market", 12], ["sect", 5], ["ridge", 10], ["wild", 9], ["ruin", 6], ["nanming", 6], ["chifeng", 6], ["changqing_valley", 6], ["canglan_pavilion", 6], ["xuanyue_gate", 6], ["chixiao_gate", 6], ["beiyue", 6], ["canglan", 6], ["wanghai", 6]]:
		s.player.location = pair[0]
		var day: int = int(s.world.day)
		s.world.day = main.Calendar.to_day(1, pair[1], 10)
		main.set_view("place")
		main.scenery.time = 12.0
		main.hud_left.visible = false
		await create_timer(0.3).timeout
		await _shot("04m_%s" % pair[0])
		s.world.day = day
	await _moving_pictures()
	await _cave_maps()
	# The beasts drawn by code (tools/art/make_beasts.py), each on its own ground.
	for pair: Array in [["ye_zhu", "ridge"], ["songwen_mang", "ridge"], ["ying_lang", "wild"], ["huo_yi", "wild"], ["chiban_bao", "wild"], ["yin_fu", "ruin"], ["xue_zhu", "ruin"], ["shi_kui", "ruin"], ["canzhen_kui", "ruin"], ["shouguan_kui", "ridge"], ["dongfu_canhun", "ruin"], ["zhui_bing", "town"], ["guzhong_jie", "wild"], ["caiyao_jie", "ridge"], ["pei_sanhui", "ridge"], ["huiyi_ren", "town"], ["reef_crab", "jinhai"], ["sha_yao", "waihai"], ["du_chan", "duze"], ["jianya_bronze", "sect"], ["jianya_gold", "sect"], ["wanjian_kui", "ruin"], ["wuxiang_kui", "ruin"], ["zhenji_kui", "ruin"], ["jian_ling", "ruin"], ["jianling_head", "ruin"], ["gu_jiangling", "wild"], ["yin_bing", "wild"], ["shui_gui", "ferry"], ["mo_jiang", "wild"], ["guishi_guard", "market"], ["ying_qi", "market"], ["xuesha_tu", "ridge"]]:
		s.player.location = pair[1]
		s.begin_battle(pair[0], "event")
		main.render()
		await create_timer(0.8).timeout
		await _shot("18z_%s" % pair[0])
		s.battle = {}
	s.player.location = "sect"
	main.set_view("place")
	s.start_battle("disciple")
	await _shot("18_battle")
	# 应对 (tempo.gd): a wound-up blow about to land with a repeated art, then an opponent off its feet.
	s.battle.intent = [{"kind": "attack", "move": "x", "name": "断江一剑", "min": 26, "max": 32, "landing": true}]
	s.battle.poise = 4
	s.battle.turn_casts = {"qi_strike": 1}
	main.set_view("place")
	await _shot("18d_landing")
	s.battle.intent = [{"kind": "charge", "move": "x", "name": "断江一剑", "min": 26, "max": 32}, {"kind": "guard", "move": "x", "name": "剑幕", "amount": 14}]
	s.battle.shield = 20
	main.set_view("place")
	await _shot("18e_preparing")
	var healthy: int = s.player.hp
	s.player.hp = 14
	main.set_view("place")
	await create_timer(1.3).timeout
	await _shot("18e2_peril")
	s.player.hp = healthy
	# 萧凌云 on 潜龙台, letting three arts pass.
	var fought: Dictionary = s.battle.duplicate(true)
	s.battle.clear()
	s.Rival.begin_qianlong(s, 3)
	main.set_view("place")
	await create_timer(1.3).timeout
	await _shot("18e3_yields")
	s.battle = fought
	s.battle.staggered = true
	s.battle.intent = [{"kind": "staggered", "name": "失衡，出不了手"}]
	main.set_view("place")
	await _shot("18f_staggered")
	# The duel's teaching card as a bubble beside 结束回合.
	main.set_guide_enabled(true)
	await _shot("18a_battle_card")
	main.set_guide_enabled(false)
	while not s.battle.is_empty():
		s.flee()
	# A spar with a generated disciple: their arts in the intent, pills, a shield and a burn.
	var rivals: Array = s.present_npcs().filter(func(id: String) -> bool: return s.is_generated(id))
	if not rivals.is_empty():
		s.add_item("huiqi_pill", 2)
		s.add_item("liaoshang_pill", 1)
		s.begin_spar(str(rivals[0]))
		s.battle.shield = 18
		s.battle.status.burn = [4, 2]
		main.set_view("place")
		await _shot("18b_spar")
		s.flee()
		# The flows (flows.gd): the player's 剑气, 神念 and 气海, the 焰, 霜 and 毒 on a 叠焰 opponent, its 路数.
		s.begin_spar(str(rivals[0]))
		s.battle.foe.flow = "flame"
		s.battle.resources = {"sword_qi": 5, "mind": 3, "sea": 1}
		s.battle.foe_resources = {"flame": 6, "frost": 3, "frost_guard": 1, "poison": 4}
		s.battle.status.frozen = [1, 1]
		s.battle.intent = [{"kind": "frozen", "name": "冻住，出不了手"}]
		main.set_view("place")
		await _shot("18c_flows")
		s.flee()
	# A pack on 赤枫岭 (群敌): targets, a sword to release, a talisman, the ground's favour and 探查.
	s.player.location = "chifeng"
	var blade: String = s.Arsenal.equipment_id("sword", 2, "fire", [], 0)
	s.add_item(blade, 1)
	s.player.equipment.weapon = blade
	s.add_item("lei_fu", 2)
	s.begin_battle("huo_ya", "event")
	s.Combat.add_pack(s, ["huo_ya", "wolf"])
	main.toggle_battle_scout()
	main.set_view("place")
	await _shot("18i_pack")
	main.toggle_battle_scout()
	while not s.battle.is_empty():
		s.player.hp = s.player.max_hp
		s.flee()
	s.player.equipment.weapon = ""
	s.player.location = "sect"
	main.set_view("place")
	# 天劫 with the 禁忌秘术 open (batch nine), then a 死斗's fall.
	var realm_was := int(s.player.realm)
	s.player.realm = 1
	s.refresh_realm_stats()
	s.player.hp = s.player.max_hp
	s.player["tribulation"] = {"grade": 1, "days": 0, "xp": 0}
	s.Combat.begin_tribulation(s, "tribulation_core")
	main.toggle_battle_secret()
	main.set_view("place")
	await _shot("18j_tribulation")
	main.toggle_battle_secret()
	# A 天雷 coming down (storm.gd), caught as it strikes.
	main.set_view("place")
	await process_frame
	if main.battle_stage != null and main.battle_stage.storm != null:
		main.battle_stage.storm.strike(main.battle_stage.hero.chest() + main.battle_stage.world.position)
		# Held still: an off-screen window draws too seldom to catch a bolt in passing.
		main.battle_stage.storm.set_process(false)
		main.battle_stage.storm.queue_redraw()
		# Not _shot: it renders the screen anew, and the stage with its bolt with it.
		for frame: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join("18k_tribulation_bolt.png"))
		shots += 1
	s.battle.clear()
	s.player.erase("tribulation")
	s.player.realm = realm_was
	s.refresh_realm_stats()
	s.player.hp = s.player.max_hp
	main.set_view("place")
	# The old cave's depths, a room in.
	s.world.flags["found_ruin"] = true
	s.world.flags["ruin_cleared"] = true
	s.player.location = "ruin"
	s.player.stage = 3
	s.refresh_realm_stats()
	s.enter_room("ruin", "corridor")
	s.enter_room("ruin", "elixir")
	main.set_view("place")
	main.select_spot("depths")
	await _shot("18c_cave")
	main.close_spot()
	# An auction under way.
	s.player.location = "market"
	s.player.stones = 300
	s.Auctions.open(s, "yunxi_special")
	await _shot("18d_auction")
	s.auction = {}
	# The forge, with materials of two kinds.
	s.set_item_count("ore_qinggang", 3)
	s.set_item_count("jade_mo", 4)
	main.open_forge()
	await _shot("18e_forge")
	# 天南: the forge with 地火精 to throw in, 南明坊市 without its art yet, and the broker's window.
	s.world.flags["tiannan_known"] = true
	s.set_item_count("dihuo_jing", 2)
	main.forge_plan["flux"] = true
	main.open_forge()
	await _shot("18f_forge_flux")
	s.player.location = "nanming"
	main.set_view("place")
	await _shot("18g_nanming")
	main.select_spot("broker")
	await _shot("18h_nanming_broker")
	main.close_spot()
	s.world.flags.erase("tiannan_known")
	main.set_view("place")
	s.player.location = "sect"
	main.set_view("place")
	s.pending_event = {"id": "qianlong_entry", "day": int(s.world.day)}
	await _shot("19_event")
	s.pending_event = {}
	main.set_view("place")
	# Frames from the middle of the staged moments.
	for moment: Array in [["20_rite_retreat", "retreat", "", 1.6, 3.6], ["20b_rite_insight", "insight", "", 1.4, 3.0], ["21_rite_gather", "breakthrough", "success", 1.4, 4.6], ["21b_rite_sets", "breakthrough", "success", 2.75, 4.6], ["22_rite_success", "breakthrough", "success", 3.6, 4.6], ["23_rite_failure", "breakthrough", "failure", 2.3, 3.4], ["19b_passing_noon", "passing", "", 0.72, 1.35], ["19c_passing_night", "passing", "", 0.98, 1.35], ["24_rite_brew", "brew", "fine", 1.3, 3.0], ["24b_rite_brewed", "brew", "fine", 2.5, 3.0], ["24c_rite_burst", "brew", "burst", 2.0, 3.0], ["24d_rite_smoke", "brew", "fail", 2.4, 3.0], ["24e_rite_forge", "forge", "", 1.02, 3.4], ["24f_rite_forged", "forge", "", 3.0, 3.4]]:
		var rite = main.Rite.new()
		rite.scene = main.backdrop.texture
		rite.colors.assign([Color("#e8e2c4"), Color("#a4e9a6"), Color("#ffb579")])
		main.add_child(rite)
		rite.kind = moment[1]
		rite.outcome = moment[2]
		rite.title = {"retreat": "闭 关 中", "insight": "领 悟", "breakthrough": "筑基"}.get(moment[1], "回气丹")
		rite.subtitle = "长春功" if moment[1] == "insight" else "根基 · 上品"
		rite.tint = Color("#d5b777") if moment[2] != "" else Color("#8fd0c4")
		rite.days = [0, 90]
		rite.xp = [0, 180, 500]
		if moment[1] == "breakthrough":
			rite.scene = main.RoomView.picture(main, "retreat")
			rite.vessel = 0.8 if moment[2] == "success" else 0.35
			rite.tint = main.DantianArt.grade_color(2)
		if moment[1] in ["brew", "forge"]:
			rite.amount = 3
			rite.scene = main.RoomView.picture(main, "alchemy" if moment[1] == "brew" else "forge")
			rite.tint = {"fine": Color("#d5b777"), "burst": Color("#c9574e"), "fail": Color("#8b8f88")}.get(moment[2], Color("#9ad0ff"))
			if moment[1] == "forge":
				var piece: Dictionary = s.content.item("qingyu_pei") if s.content.items.has("qingyu_pei") else s.content.item(str(s.player.items.keys()[0]))
				rite.thing = main.ArtLibrary.item_icon(s.content, piece)
				rite.title = str(piece.get("name", "青钢剑"))
		rite.elapsed = moment[3]
		rite.length = moment[4]
		await _shot(moment[0])
		rite.queue_free()
	# Days let by as a player lets them by: seen going, then the place again with its buttons back.
	main.set_view("place")
	main.run(func() -> String: return s.wait(10))
	await create_timer(0.75).timeout
	print("PASSING presenting=%s" % main.presenting)
	await _shot("19d_passing_run")
	await create_timer(1.4).timeout
	print("PASSED presenting=%s locked=%d" % [main.presenting, main.locked_buttons.size()])
	await _shot("19e_passing_after")
	main.GainsCard.close(main)
	main.story = {}
	s.pending_event = {}
	# The page after it: a foundation laid, and an attempt that failed.
	main.ceremony = {"realm": 1, "grade": 2, "before": {"max_hp": 132, "max_qi": 42, "lifespan": 120}}
	main.render()
	await create_timer(1.2).timeout
	await _shot("23b_ceremony")
	s.player["lessons"] = 1
	main.ceremony = {"failed": true, "before": {"xp": 8000}, "text": "闭关一月，冲关失败：筑基丹随之散尽，修为退回 7200，经脉受创，需将养 60 日。所幸性命无碍，有了这番前车之鉴，下次把握更大。"}
	main.render()
	await create_timer(1.2).timeout
	await _shot("23c_failed")
	main.ceremony = {}
	s.player.erase("lessons")
	main.set_view("place")
	# The walk in the wild (expedition_view.gd): at the mouth, and deep in with a pack half full.
	s.player.location = "wild"
	s.world.flags.erase("serpent_rampage")
	s.player.hp = s.player.max_hp
	s.pending_event = {}
	main.story = {}
	main.set_view("place")
	main.select_spot("entrance")
	await _shot("40a_trip_spot")
	# The same with commissions to gather for: one with time to spare, one too late.
	var in_hand: Array = s.player.quests.duplicate(true)
	s.player.quests = [{"key": "market:0:0", "kind": "gather", "board": "market", "item": "huichun_grass", "count": 6, "days": 60, "deadline": int(s.world.day) + 50, "progress": 0, "reward": {"stones": 30, "xp": 0, "contribution": 0}}, {"key": "market:0:1", "kind": "gather", "board": "market", "item": "ninglu_grass", "count": 3, "days": 60, "deadline": int(s.world.day) + 4, "progress": 0, "reward": {"stones": 30, "xp": 0, "contribution": 0}}]
	s.player.location = "ridge"
	main.set_view("place")
	main.select_spot("pines")
	await _shot("40a2_gather_errands")
	s.player.quests = in_hand
	s.player.location = "wild"
	main.set_view("place")
	main.select_spot("entrance")
	main.trip_go(func() -> String: return s.Expedition.begin(s, "valley"))
	main.GainsCard.close(main)
	main.trip_pick = "maple"
	await create_timer(0.9).timeout
	await _shot("40b_trip_mouth")
	if s.Expedition.active(s):
		s.world.trip.visited = ["gate", "terrace", "shoal", "isle"]
		s.world.trip.at = "isle"
		s.world.trip.haul = {"huichun_grass": 3, "chiyan_flower": 2, "canye_flame": 1}
		s.world.trip.stones = 42
		s.world.trip.patrol = {"foe": "ying_lang", "at": "pillars"}
		for node_id: String in ["maple", "vine", "terrace", "pillars", "shoal", "pool", "isle", "pine", "peak"]:
			s.world.expeditions.valley.known.append(node_id)
		s.world.expeditions.valley.beaten.append("isle")
		s.world.expeditions.valley.nodes.isle = {"kind": "herb", "foe": "", "things": {"lingzhi": 1, "chiyan_flower": 2}, "stones": 0, "meeting": ""}
		s.player.hp = int(s.player.max_hp) * 6 / 10
		main.trip_shown = "isle"
		await _shot("40c_trip_deep")
		s.world.expeditions.valley.nodes.isle = {"kind": "meeting", "foe": "", "things": {}, "stones": 0, "meeting": "trader"}
		await _shot("40d_trip_meeting")
		s.world.erase("trip")
	s.pending_event = {}
	s.battle.clear()
	# The ridge, the gentler of the two: the whole of it seen, the keeper before the ruin.
	s.player.location = "ridge"
	s.player.hp = s.player.max_hp
	main.trip_go(func() -> String: return s.Expedition.begin(s, "pinewood"))
	main.GainsCard.close(main)
	# Moved here without arriving: an outlaw hunted on the ridge would otherwise be found only now.
	s.pending_event = {}
	if s.Expedition.active(s):
		for place: Dictionary in s.content.expedition_data.pinewood.nodes:
			if not str(place.id) in s.world.expeditions.pinewood.known:
				s.world.expeditions.pinewood.known.append(str(place.id))
		s.world.trip.visited = ["gate", "slab", "path", "cluster"]
		s.world.trip.at = "cluster"
		s.world.expeditions.pinewood.nodes.cluster = {"kind": "meeting", "foe": "", "things": {}, "stones": 0, "meeting": "tree_sleeper"}
		main.trip_shown = "cluster"
		main.trip_pick = ""
		await _shot("40e_trip_ridge")
		var stood := 0
		for shown: Array in [["counting_boy", "monkey_board", "white_fox", "pine_chess", "echo_bell", "sleeper_hat"], ["boy_brother", "monkey_wary", "fox_family", "chess_words", "bell_tongue", "fox_pit"]]:
			var index := 0
			for node_id: String in s.world.expeditions.pinewood.nodes:
				if s.world.expeditions.pinewood.nodes[node_id].kind in ["herb", "foe", "cache", "meeting"] and index < shown.size():
					s.world.expeditions.pinewood.nodes[node_id] = {"kind": "meeting", "foe": "", "things": {}, "stones": 0, "meeting": shown[index]}
					index += 1
			main.render()
			await _shot("40f_trip_met_%d" % stood)
			stood += 1
		s.world.erase("trip")
	s.pending_event = {}
	s.battle.clear()
	# 出关 (years_scroll.gd): a year and a half behind the door, told.
	s.player.location = "sect"
	main.set_view("retreat")
	await _shot("41a_retreat_doors")
	var told := {"from": int(s.world.day), "to": int(s.world.day) + 560, "door": "ajar", "ages": [24, 26], "entries": [
		{"day": int(s.world.day) + 60, "kind": "caller", "person": "ye_zhiwei", "text": "叶知微进门先按你的脉，按完才肯坐下喝茶。临走留下疗伤丹。"},
		{"day": int(s.world.day) + 170, "kind": "gain", "person": "", "text": "修为精进，你已至炼气后期。"},
		{"day": int(s.world.day) + 260, "kind": "missed", "person": "", "text": "错过了「云溪秋拍」。到日子那天，你在门里。"},
		{"day": int(s.world.day) + 380, "kind": "caller", "person": "lu_chengzhou", "text": "陆承舟提着酒来，自己喝了大半，拿剑鞘在地上画他新想出来的一招给你看。"},
		{"day": int(s.world.day) + 560, "kind": "aged", "person": "lu_chengzhou", "text": "陆承舟老了 2 岁，你进门时没留意过这件事。"}]}
	main.years_scroll = main.YearsScroll.show_for(main, told, {"xp": [2140, 4312], "mind": [9, 13]})
	await create_timer(1.6).timeout
	await _shot("41b_years_scroll")
	# A long study, told the same way.
	main.years_scroll.close()
	await process_frame
	var study := {"from": int(s.world.day), "to": int(s.world.day) + 232, "door": "plain", "studied": "诸般功法", "ages": [24, 24], "entries": [
		{"day": int(s.world.day) + 70, "kind": "caller", "person": "shen_mo", "text": "沈墨来过。在门外站到茶凉，留了句话：不急，等你出来再说。"},
		{"day": int(s.world.day) + 232, "kind": "gain", "person": "", "text": "把在用的功法依次参悟了一遍，历时 232 日：御剑诀至第 2 层、三才剑阵至第 2 层、断月斩至第 2 层。"}]}
	main.years_scroll = main.YearsScroll.show_for(main, study, {"xp": [2140, 2140], "mind": [9, 9]})
	await create_timer(1.6).timeout
	await _shot("41c_study_scroll")
	main.years_scroll.close()
	# High realms: the breakthrough scroll toward 元婴, then the ascension's ending.
	s.player.realm = 2
	s.player.stage = 3
	s.player.xp = 80000
	s.player.mind = 300
	s.player.core_grade = 5
	s.refresh_realm_stats()
	s.set_item_count("yanghun_mu", 1)
	main.set_view("breakthrough")
	await _shot("25_breakthrough_nascent")
	s.player.realm = 4
	s.player.stage = 3
	s.refresh_realm_stats()
	s.ended = {"kind": "ascension", "day": int(s.world.day)}
	s.log_event("ascended", {"age": s.age()}, true)
	main.render()
	await _shot("26_ascension")
	print("CAPTURE: %d shots at %dx%d in %s" % [shots, size.x, size.y, out_dir])
	main.queue_free()
	await create_timer(0.2).timeout
	quit(0)

## Presses the welcome's first button whose text holds `text_part`.
func _press(text_part: String) -> void:
	for button: Button in main.welcome_layer.find_children("*", "Button", true, false):
		if button.text.contains(text_part):
			button.pressed.emit()
			return

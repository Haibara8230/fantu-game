extends SceneTree
## Resource coverage plus the actual event/portrait/background consumers, without player saves.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Session = preload("res://scripts/core/session.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")
const SaveStore = preload("res://scripts/core/save_store.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: printerr("ART test timed out"); quit(1))
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + message)

func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	var events: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/events.json"))
	# Every foe can be drawn on the stage: its own entry, borrowing an atlas until its art comes.
	for enemy_id: String in content.enemies:
		check(art.actors.has(enemy_id), enemy_id + " has a stage figure")
	for location_id: String in content.locations:
		var fullscreen := ArtLibrary.texture(ArtLibrary.fullscreen_location_path(location_id))
		check(fullscreen != null and fullscreen.resource_path.ends_with("_fullscreen.png"), location_id + " has its full-screen composition")
		if fullscreen != null:
			check(absf(float(fullscreen.get_width()) / fullscreen.get_height() - 16.0 / 9.0) < 0.02, location_id + " is 16:9")
		for spot: Dictionary in content.locations[location_id].spots:
			var drawn: bool = ArtLibrary.texture(ArtLibrary.scene_path(location_id, spot.id)) != null
			check(drawn, location_id + "/" + str(spot.id) + " has dedicated art")
	var roads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/roads.json"))
	var homes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/homes.json"))
	check(homes.events.keys().all(func(event_id: String) -> bool: return not ArtLibrary.event_prop(event_id).is_empty()), "every small thing at home has its picture")
	var scenes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))
	for event_id: String in art.event_props:
		var prop := ArtLibrary.event_prop(event_id)
		if not prop.is_empty():
			check((roads.events.has(event_id) or homes.events.has(event_id) or events.has(event_id) or scenes.events.has(event_id)) and ResourceLoader.exists(str(prop.texture)) and ResourceLoader.exists(ArtLibrary.prop_ground(prop)) and float(prop.height) > 0.1 and float(prop.height) < 0.8, event_id + " has its thing and its ground")
	# Whoever may be left to the player's mercy kneels on the ground of the fight, in their own clothes.
	var feuds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).feuds
	for enemy_id: String in feuds.avengers:
		var down := ArtLibrary.foe_prop(enemy_id, "hit", "ridge", true)
		check(not down.is_empty() and ArtLibrary.texture(str(down.texture)) != null and ResourceLoader.exists(ArtLibrary.prop_ground(down)), enemy_id + " kneels when beaten")
		check(ArtLibrary.foe_prop(enemy_id, "prepare", "road").get("picture") is Texture2D, enemy_id + " stands in the way")
	var wilds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/expeditions.json"))
	for place: String in ["valley", "pinewood"]:
		for meeting_id: String in wilds[place].meetings:
			check(ArtLibrary.meeting_art(meeting_id) != null, meeting_id + " stands on the route map")
	for event_id: String in art.event_art:
		check(events.has(event_id) and ArtLibrary.texture(ArtLibrary.event_art(event_id)) != null, event_id + " points to a loadable illustration")
	var main = load("res://scenes/main.tscn").instantiate()
	var isolated := "res://.godot/art_saves_%d" % Time.get_ticks_usec()
	main.manual_store = SaveStore.new(isolated + "/manual")
	main.auto_store = SaveStore.new(isolated + "/auto")
	main.settings_path = isolated + "/settings.cfg"
	main.guide_path = isolated + "/guide.cfg"
	root.add_child(main)
	main.close_welcome()
	main.started = true
	main.guide_enabled = false
	main.session.encounters_enabled = false
	main.session.new_game("美术检查", 42, ["metal", "wood", "fire"])
	main.story = {}
	for viewport: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = viewport
		for event_id: String in art.event_art:
			var event: Dictionary = events[event_id]
			if event.has("choices"):
				main.story = {}
				main.session.pending_event = {"id": event_id, "day": 0}
			else:
				main.session.pending_event = {}
				main.story = {"event": event_id, "title": event.title, "text": event.get("chronicle", ""), "mark": 0}
			main.render()
			await process_frame
			check(main.backdrop.visible and main.backdrop.texture != null and main.backdrop.texture.resource_path == art.event_art[event_id], event_id + " displays in " + str(viewport))
		main.story = {}
		main.session.pending_event = {}
		main.session.ended = {"kind": "ascension", "day": 0}
		main.render()
		await process_frame
		check(main.backdrop.visible and main.backdrop.texture.resource_path == ArtLibrary.event_art("zhenshu_choice"), "ascension ending displays its illustration in " + str(viewport))
		main.session.ended = {"kind": "lifespan", "day": 0}
		main.render()
		check(main._telling_art().is_empty() and not main.backdrop.visible, "other endings do not inherit the ascension picture")
		main.session.ended = {}
	for person_id: String in art.portrait_art:
		var portrait := PeopleView.portrait(main, person_id, main.session.person(person_id))
		check(portrait is TextureRect and portrait.texture.resource_path == art.portrait_art[person_id], person_id + " uses the dedicated portrait ahead of the old pool copy")
		portrait.free()
	var custom_root := isolated + "/custom_portraits"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(custom_root))
	var face := Image.create(16, 20, false, Image.FORMAT_RGB8)
	face.save_png(custom_root.path_join("xu_qinghe.png"))
	main.portrait_root = custom_root
	# A sect's disciples wear its colours; nobody else is dyed.
	var hues := {}
	for sect: String in main.session.content.sects:
		var dyed: ShaderMaterial = main.ArtLibrary.robe("g:7", {"sect": sect}, "pool/male_young/disciple_male_young_01.png")
		check((dyed == null) == (sect == "wanderer"), "the robe of " + sect)
		if dyed != null:
			hues[snappedf(float(dyed.get_shader_parameter("hue")), 0.01)] = true
	check(hues.size() == 5, "five sects, five colours: %s" % [hues.keys()])
	check(main.ArtLibrary.robe("g:7", {"sect": "chixiao"}, "pool/male_young/trader_male_young_01.png") == null, "only a disciple's robe is dyed")
	var custom := PeopleView.portrait(main, "xu_qinghe", main.session.person("xu_qinghe"))
	check(custom is TextureRect and custom.texture.get_width() == 16, "a custom portrait still overrides the curated core portrait")
	custom.free()
	main.story = {}
	main.session.pending_event = {}
	main.view = "place"
	main.world_view = "place"
	for location_id: String in content.locations:
		main.session.player.location = location_id
		main.render()
		check(main.backdrop.texture.resource_path == ArtLibrary.fullscreen_location_path(location_id), location_id + " full-screen art reaches the place view")
	_tags(main.session.content)
	await _cards(main)
	_scenery(main)
	var frame: Dictionary = load("res://scripts/ui/ui_skin.gd").FRAME
	check(main.window_style is StyleBoxTexture and main.window_style.get_minimum_size().y <= frame[SIDE_TOP] + frame[SIDE_BOTTOM] + 18.0 and main.window_style.get_minimum_size().y < main.window_style.texture.get_height() / 2.0, "painted frame does not impose image-sized minimums, only room for its border")
	main.queue_free()
	await process_frame
	_icons()
	_new_art_sources()
	await _painted_actors()
	print("ART: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## Every technique and 宝物 has a composed icon (art_library.gd): each archetype in each element and tier,
## each sect's handwritten art, each base in each tier and element, a 玉简; the parts are the vector art in
## assets/art/icons. The same kind shares one texture.
## The tags of a place (place_view.gd) hang clear of one another, whichever of them the player may see.
func _tags(content) -> void:
	for id: String in content.locations:
		var hung: Array = []
		for spot: Dictionary in content.locations[id].get("spots", []):
			if spot.has("tag"):
				var at := Rect2(float(spot.tag[0]) * 1280.0, float(spot.tag[1]) * 720.0, 36.0, 24.0 * str(spot.name).length() + 20.0)
				check(not hung.any(func(other: Rect2) -> bool: return other.intersects(at)), "at %s the tag %s hangs on another" % [id, spot.name])
				hung.append(at)
				check(at.end.y <= 720.0 and at.end.x <= 1280.0, "at %s the tag %s hangs inside the screen" % [id, spot.name])

## A teaching card in a place's scene hides none of its tags, whether it points at one or at nothing.
func _cards(main) -> void:
	var game = main.session
	var held := {"at": game.player.location, "taught": game.player.get("taught", []).duplicate(), "guide": main.guide_enabled}
	var every: Array = main.Guide.tips().map(func(tip: Dictionary) -> String: return str(tip.id))
	main.guide_enabled = true
	var shown := 0
	for id: String in ["market", "town", "ferry", "ridge", "wild", "sect", "ruin"]:
		for tip: String in ["people", "map", "gather", "trade", "commissions", "sect", "letters"]:
			game.player.location = id
			game.player.taught = every.filter(func(other: String) -> bool: return other != tip)
			main.set_view("place")
			for frame: int in 3:
				await process_frame
			if main.tip_card == null or not is_instance_valid(main.tip_card):
				continue
			shown += 1
			var card: Rect2 = main.tip_card.get_global_rect()
			for button: Node in main.scene_layer.find_children("*", "Button", true, false):
				if button.has_meta("spot_tag"):
					check(card.intersection(button.get_global_rect()).get_area() < 60.0, "at %s the card on %s covers the tag %s" % [id, tip, button.tooltip_text])
	check(shown >= 10, "cards were shown in the places (%d)" % shown)
	main.guide_enabled = held.guide
	game.player.location = held.at
	game.player.taught = held.taught
	main.set_view("place")

func _icons() -> void:
	var game := Session.new()
	game.new_game("图标", 5, ["metal", "wood", "fire"])
	var content = game.content
	var missing: Array[String] = []
	for archetype: String in content.technique_data.archetypes:
		for element: String in content.technique_data.elements:
			for tier: int in range(1, content.technique_data.tiers.size() + 1):
				var t: Dictionary = content.technique("t:%s:%s:%d::0" % [archetype, element, tier])
				if ArtLibrary.technique_icon(t) == null:
					missing.append(t.id)
	for skill_id: String in content.skills:
		if ArtLibrary.technique_icon(content.technique(skill_id)) == null:
			missing.append(skill_id)
	for base: String in content.equipment_data.bases:
		for tier: int in range(1, content.equipment_data.tiers.size() + 1):
			for element: String in ["none"] + content.technique_data.elements.keys():
				var gear: Dictionary = content.equipment(game.Arsenal.equipment_id(base, tier, element, [], 0))
				# A named piece (听潮剑) exists only at its own stages.
				if gear.is_empty() and content.equipment_data.bases[base].has("named"):
					continue
				if ArtLibrary.gear_icon(gear) == null:
					missing.append(gear.id)
	check(missing.is_empty(), "every technique and 宝物 has its icon (missing %s)" % str(missing.slice(0, 5)))
	var goods: Array = content.items.keys().filter(func(item_id: String) -> bool: return ArtLibrary.item_icon(content, content.item(item_id)) == null)
	check(goods.is_empty(), "every catalogue item has its icon (missing %s)" % str(goods.slice(0, 5)))
	check(ArtLibrary.item_icon_path(content.item("foundation_pill")).is_empty() and content.item("foundation_pill").get("id") == "foundation_pill", "a catalogue item knows its id, so painted art could replace its icon")
	var icon := ArtLibrary.technique_icon(content.technique("t:bolt:fire:2::0"))
	check(icon != null and icon.get_width() == 128 and icon == ArtLibrary.technique_icon(content.technique("t:bolt:fire:2:burn:3")), "an icon is 128 pixels and shared by techniques of one kind, element and tier")
	check(ArtLibrary.technique_kind(content.technique("sword_rain")) == "barrage" and ArtLibrary.technique_kind(content.technique("wood")) == "mend", "a sect's art is drawn by what it does")
	var slip: Dictionary = content.item("j:t:ward:earth:3::0")
	check(ArtLibrary.item_icon(content, slip) != null and ArtLibrary.item_icon(content, slip) != ArtLibrary.technique_icon(content.technique("t:ward:earth:3::0")), "a 玉简 shows the art it teaches with a slip over it")

## Source alpha and frame bounds catch cropped silhouettes even with the headless dummy renderer.
## What moves in the places (scenery.gd): every plan is for a picture that exists, inside it, and the layer
## follows the backdrop, the month and the player's switch.
func _scenery(main) -> void:
	var lengths := {"smoke": 3, "water": 5, "falls": 4, "glow": 4, "mist": 5}
	var plans: Dictionary = ArtLibrary.scenery()
	for picture: String in plans:
		if picture == "_note":
			continue
		check(ResourceLoader.exists("res://assets/art/locations/%s.png" % picture) or ResourceLoader.exists("res://assets/art/scenes/%s.png" % picture) or ResourceLoader.exists("res://assets/art/battle/%s.png" % picture) or ResourceLoader.exists("res://assets/art/events/%s.png" % picture), picture + " is a picture there is")
		for kind: String in plans[picture]:
			check(kind in main.scenery.KINDS or kind == "indoors", "%s: %s can be drawn" % [picture, kind])
			if lengths.has(kind):
				for piece: Array in plans[picture][kind]:
					check(piece.size() == lengths[kind] and float(piece[0]) >= 0.0 and float(piece[0]) <= 1.0 and float(piece[1]) >= 0.0 and float(piece[1]) <= 1.0, "%s: %s has its numbers" % [picture, kind])
	var day: int = main.session.world.day
	for month: int in 12:
		main.session.world.day = load("res://scripts/core/calendar.gd").to_day(2, month + 1, 3)
		main.session.player.location = "town"
		main.render()
		check(main.scenery.visible and main.scenery.month == month + 1 and main.scenery.plan().has("smoke"), "青石镇 moves in month %d" % (month + 1))
	main.session.world.day = day
	# A spot's banner moves too, by its own picture.
	main.selected_spot = "inn"
	main.render()
	var banner: Array = main.find_children("Scenery", "", true, false).filter(func(layer: Node) -> bool: return layer != main.scenery and layer.visible)
	check(banner.size() == 1 and banner[0].plan().has("smoke"), "the inn's picture steams")
	main.selected_spot = ""
	main.set_view("map")
	check(not main.scenery.visible, "nothing moves where no place is shown")
	main.set_view("place")
	main.scenery_enabled = false
	main.render()
	check(not main.scenery.visible, "it can be switched off")
	main.scenery_enabled = true
	main.render()

func _new_art_sources() -> void:
	var batch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/ART_BATCH_20261017.json"))
	check(batch.jobs.size() == 48, "the approved batch contains 48 distinct art targets")
	for job: Dictionary in batch.jobs:
		var path := "res://" + str(job.target)
		check(ArtLibrary.texture(path) != null, str(job.id) + " is imported and loadable")
		if job.get("transparent_background", false):
			var source := Image.load_from_file(ProjectSettings.globalize_path(path))
			check(source.detect_alpha() != Image.ALPHA_NONE and source.get_pixel(0, 0).a < 0.01 and source.get_pixel(source.get_width() - 1, source.get_height() - 1).a < 0.01, str(job.id) + " has real transparent corners")
	var map := ArtLibrary.texture(ArtLibrary.map_path("tiannan"))
	check(map != null and absf(float(map.get_width()) / map.get_height() - 1.6) < 0.02, "Tiannan map matches the region aspect")
	var rite = load("res://scripts/presentation/rite.gd").new()
	root.add_child(rite)
	check(rite.figure.texture.resource_path == ArtLibrary.ui_art("rite_meditation") and rite.figure.region == Rect2(Vector2.ZERO, rite.figure.texture.get_size()), "retreat and breakthrough use the complete seated hero")
	check(rite.furnace_texture != null and rite.furnace_texture.resource_path == ArtLibrary.ui_art("rite_furnace"), "alchemy selects the painted furnace")
	rite.queue_free()

func _painted_actors() -> void:
	var game := Session.new()
	game.new_game("图集检查", 42, ["metal", "wood", "fire"])
	game.encounters_enabled = false
	game.start_battle("disciple")
	check(not game.battle.is_empty(), "presentation fixture has a battle snapshot")
	if game.battle.is_empty():
		return
	var Stage = load("res://scripts/presentation/battle_stage.gd")
	for place: String in ["nanming", "chifeng", "chixiao_gate", "changqing_valley", "canglan_pavilion", "xuanyue_gate"]:
		var snapshot: Dictionary = game.snapshot()
		snapshot.battle.place = place
		var stage = Stage.new()
		root.add_child(stage)
		stage.configure(snapshot, game.content.enemies.disciple)
		check(stage.background.resource_path == "res://assets/art/battle/%s.png" % place, place + " selects its dedicated battle background")
		stage.queue_free()
		await process_frame
	# Only a true disciple is called one: a robber's borrowed fists do not put a sect to the name.
	var kept: Dictionary = game.battle
	for case: Array in [["disciple", "qingyun"], ["zhui_bing", ""], ["xin_mo", ""], ["yue_disciple", "xuanyue"]]:
		game.battle = {"enemy_id": case[0], "opponent_sect": "qingyun" if case[1] == "qingyun" else "xuanyue"}
		check(game.Combat.foe_sect(game) == case[1], "%s belongs to '%s'" % case)
	game.battle = {"enemy_id": "cultivator", "opponent_sect": "qingyun", "foe": {"sect": "wanderer"}}
	check(game.Combat.foe_sect(game) == "wanderer", "a wanderer in 青云's colours is still a wanderer")
	game.battle = kept
	# A fellow disciple wears the sect's colours, the same all through one duel.
	var kin: Dictionary = game.snapshot()
	var drawn := []
	for sect: String in ["qingyun", "chixiao", "chixiao"]:
		kin.battle.opponent_sect = sect
		kin.battle.hp = int(kin.battle.hp) - 1
		var bout = Stage.new()
		root.add_child(bout)
		bout.configure(kin, game.content.enemies.disciple)
		drawn.append(str(bout.enemy_art.texture))
		bout.queue_free()
		await process_frame
	check(drawn[0].ends_with("actors/disciple.png") and drawn[1].contains("cultivator_chixiao_") and drawn[1] == drawn[2], "fellow disciples wear their sect's clothes (%s)" % [drawn])
	# Contest stages win over the host city's own backdrop; places without one borrow a lent picture.
	var staged := {"tournament": ["market", "", "tournament"], "summit:tiannan": ["nanming", "tiannan", "summit"], "summit:wuzong": ["canglan", "wuzong", "summit"]}
	for key: String in staged:
		var snapshot: Dictionary = game.snapshot()
		snapshot.battle.place = staged[key][0]
		snapshot.battle.contest = staged[key][1]
		snapshot.battle.context = staged[key][2]
		check(Stage.art_path(Stage.background_candidates(ArtLibrary._config(), snapshot.battle)) == ArtLibrary._config().stage_background[key], key + " fights on its contest stage")
	for place: String in ArtLibrary._config().place_battle_art:
		var battle := {"place": place, "context": ""}
		check(Stage.art_path(Stage.background_candidates(ArtLibrary._config(), battle)) == ArtLibrary._config().place_battle_art[place], place + " borrows its lent battle background")
	# The health frame leaves its trough open: the bar is drawn under it and would never be seen.
	var health: Image = load("res://assets/art/ui/battle/health_frame.svg").get_image()
	if health.is_compressed():
		health.decompress()
	for across: float in [0.2, 0.5, 0.85]:
		check(health.get_pixel(int(health.get_width() * across), int(health.get_height() * 36.0 / 64.0)).a < 0.05, "the health frame's trough is open at %.2f" % across)
	# Every human atlas says where its figure stands, so that opponents are as tall as the hero.
	for atlas: String in DirAccess.get_files_at("res://assets/art/actors"):
		if atlas.ends_with(".png") and atlas != "hero_meditate.png":
			check(ArtLibrary._config().figures.has("res://assets/art/actors/" + atlas), atlas + " has its figure's bounds")
	for enemy_id: String in ["huo_xi", "bear_king", "wolf_pack", "shan_xiao", "huo_ya", "qinglin_snake", "chilian_snake", "yanjia_xi", "chixiao_zhifa", "tribulation_core", "tribulation_nascent", "tribulation_deity"]:
		var definition: Dictionary = ArtLibrary._config().actors[enemy_id]
		var snapshot: Dictionary = game.snapshot()
		snapshot.battle.enemy_id = enemy_id
		var stage = Stage.new()
		root.add_child(stage)
		stage.configure(snapshot, game.content.enemies[enemy_id])
		check(stage.enemy.sprite.texture.resource_path == definition.preferred and stage.enemy_art == ArtLibrary.actor_definition(enemy_id), enemy_id + " uses the same preferred atlas in both consumers")
		check(not stage.enemy.sprite.flip_h, enemy_id + " faces toward the hero")
		var source := Image.load_from_file(ProjectSettings.globalize_path(str(definition.preferred)))
		for pose: String in ["idle", "prepare", "attack", "cast", "hit", "guard"]:
			stage.enemy.set_pose(pose)
			var frame := ArtLibrary.actor_frame(enemy_id, pose)
			var region: Rect2i = Rect2i(frame.region)
			check(Rect2i(Vector2i.ZERO, source.get_size()).encloses(region), enemy_id + "/" + pose + " stays inside the source image")
			check(_clear_frame_edge(source, region), enemy_id + "/" + pose + " does not cut an opaque silhouette")
			if stage.enemy.sprite.region_enabled:
				check(stage.enemy.sprite.region_rect == frame.region, enemy_id + "/" + pose + " shares its precise region with the library")
			else:
				check(stage.enemy.sprite.frame == stage.enemy_art.frames[pose], enemy_id + "/" + pose + " selects its registered cell")
		var fallback := ArtLibrary.selected_actor(definition, str(definition.texture))
		check(fallback.frames == definition.frames and fallback.get("frame_regions", []) == definition.get("frame_regions", []) and fallback.get("tint", "") == definition.get("tint", ""), enemy_id + " fallback retains its own registration and tint")
		stage.art.actors[enemy_id].preferred = "res://assets/art/missing_batch_actor.png"
		check(stage._enemy_art(enemy_id, {}).texture == definition.texture and stage._enemy_art(enemy_id, {}).frames == definition.frames, enemy_id + " selects a valid fallback if its preferred art is absent")
		stage.queue_free()
		await process_frame

func _clear_frame_edge(source: Image, region: Rect2i) -> bool:
	for x: int in range(region.position.x, region.end.x):
		if source.get_pixel(x, region.position.y).a > 0.75 or source.get_pixel(x, region.end.y - 1).a > 0.75:
			return false
	for y: int in range(region.position.y, region.end.y):
		if source.get_pixel(region.position.x, y).a > 0.75 or source.get_pixel(region.end.x - 1, y).a > 0.75:
			return false
	return true

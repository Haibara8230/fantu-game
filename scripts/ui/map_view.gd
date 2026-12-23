extends RefCounted
## Map view: the region's map fills the screen (main.gd keeps it as a layer); pick a node to see the
## route, days and danger in the small window, then set out. With more than one region known, tabs
## above turn the map to another region (ui.map_region; empty is the one the player is in).

const Goals = preload("res://scripts/ui/goals.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")

## Where the route window stands on the map of the region shown: clear of every place, its name and the
## cards at the corners (data/art.json `map_panels`, x, y, width and height on the 1280×720 canvas).
static func panel_rect(ui) -> Rect2:
	var room: Array = ArtLibrary.map_panels().get(_shown_region(ui), [870, 198, 391, 204])
	return Rect2(room[0], room[1], room[2], room[3])

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var map_target: String = ui.map_target
	var world_map = ui.world_map
	var continuing: bool = not session.player.journey.is_empty() and str(session.player.journey.get("to", "")) == map_target
	var route_mode: String = str(session.player.journey.get("mode", "fast")) if continuing else ui.map_route_mode
	var path: Array[String] = []
	var plan := {"fallback": false}
	if not map_target.is_empty() and map_target != session.player.location:
		plan = {"path": session.path_to(map_target, route_mode), "fallback": false} if continuing else session.Journey.preview(session, map_target, route_mode)
		path = plan.path
	var people_at := {}
	for person_id: String in session.known_npcs():
		var where: String = session.npc_location(person_id)
		if not where.is_empty():
			if not people_at.has(where):
				people_at[where] = []
			people_at[where].append(session.person(person_id).name)
	var shown := _shown_region(ui)
	world_map.goals_at = {}
	world_map.first_goal = ""
	if ui.goals_enabled:
		for goal: Dictionary in Goals.displayed(ui):
			var lies := Goals.place_of(session, goal)
			if lies.is_empty() or goal.get("state", "ready") == "waiting":
				continue
			if world_map.first_goal.is_empty():
				world_map.first_goal = lies
			if not world_map.goals_at.has(lies):
				world_map.goals_at[lies] = []
			world_map.goals_at[lies].append(str(goal.title))
	world_map.configure(session.content, session.world.flags, session.player.location, map_target, path, str(session.player.journey.get("to", "")), people_at, shown)
	_region_tabs(ui, shown)
	if map_target.is_empty() or not session.location_visible(map_target):
		center.add_child(ui.label("所在 · " + session.content.locations[session.player.location].name, 20, ui.GOLD))
		center.add_child(ui.paragraph(session.content.locations[session.player.location].description))
		center.add_child(ui.paragraph("点选地名查看路线、天数与危险，再决定是否启程。", ui.MUTED))
		return
	var target: Dictionary = session.content.locations[map_target]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	center.add_child(head)
	var name_label: Label = ui.label("%s  ·  %s" % [target.name, target.subtitle], 20, ui.GOLD)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = str(target.subtitle)
	head.add_child(name_label)
	if world_map.goals_at.has(map_target):
		center.add_child(ui.paragraph("此地目标 · " + "、".join(world_map.goals_at[map_target]), ui.GOLD))
	if map_target == session.player.location:
		center.add_child(ui.paragraph("你就在此地。", ui.INK))
		center.add_child(ui.paragraph(target.description))
		return
	var modes := OptionButton.new()
	modes.add_item("快捷路线 · 优先省时")
	modes.add_item("省钱路线 · 优先少花灵石")
	modes.select(1 if route_mode == "cheap" else 0)
	modes.disabled = continuing
	modes.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var slim := modes.get_theme_stylebox(state, "Button").duplicate() as StyleBox
		slim.content_margin_top = 4
		slim.content_margin_bottom = 4
		modes.add_theme_stylebox_override(state, slim)
	modes.item_selected.connect(func(index: int) -> void:
		ui.map_route_mode = "cheap" if index == 1 else "fast"
		ui.render())
	if bool(plan.get("fallback", false)):
		center.add_child(ui.paragraph("灵石不足以走快捷路线，以下为可负担的省钱路线。", ui.GOLD))
	if path.is_empty():
		center.add_child(ui.paragraph(_no_path_reason(session, map_target), ui.INK))
		center.add_child(ui.paragraph(target.description))
		return
	var names: Array[String] = []
	var worst := 0
	for index: int in path.size():
		names.append(session.content.locations[path[index]].name)
		if index > 0:
			worst = maxi(worst, int(session.content.route_between(path[index - 1], path[index]).danger))
	var danger_names := ["太平", "略有风险", "颇为凶险", "九死一生"]
	var fee: int = session.Journey.path_fee(session, path)
	var cost := "\n沿途过传送阵共 %d 灵石" % fee if fee > 0 else ""
	center.add_child(ui.paragraph("路线 · %s%s" % [" → ".join(names), cost], ui.INK))
	# On the guided start only the step's place is open; the mentor's words say so.
	var held: String = session.guide_block("travel", map_target)
	if held.is_empty() and fee > int(session.player.stones):
		held = "盘缠不足：这一路要 %d 灵石。" % fee
	var go: Button = ui.button(("继续前往" if continuing else "启程前往") + target.name, func() -> void:
		if continuing:
			ui.continue_journey()
		else:
			ui.depart(ui.map_target), held)
	go.disabled = not ui.settled() or not held.is_empty()
	ui.at_foot("共 %d 日 · %s%s" % [session.path_days(path), danger_names[worst], " · %d 灵石" % fee if fee > 0 else ""], ui.INK, go)
	if not held.is_empty():
		center.add_child(ui.paragraph(held, Color("#e3c08a")))
	# The way there first; what the place is like after it. A wide, low window has room beside the name.
	(head if panel_rect(ui).size.x > 500.0 else center).add_child(modes)
	center.add_child(ui.paragraph(target.description))

## The region the map shows: the one picked with the tabs while it still has a place the player
## knows, else the one the player is in.
static func _shown_region(ui) -> String:
	var session = ui.session
	var picked: String = ui.map_region
	for location_id: String in session.content.locations:
		if session.content.region_of(location_id) == picked and session.location_visible(location_id):
			return picked
	return str(session.content.region_of(session.player.location))

## One tab per region with a place the player knows, shown once there is more than one.
static func _region_tabs(ui, shown: String) -> void:
	var session = ui.session
	var known: Array[String] = []
	for location_id: String in session.content.locations:
		var region_id: String = session.content.region_of(location_id)
		if session.location_visible(location_id) and not region_id in known:
			known.append(region_id)
	if known.size() < 2:
		return
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.position = Vector2(14, 12)
	ui.scene_layer.add_child(tabs)
	for region_id: String in known:
		var name: String = session.content.regions[region_id].name
		var here: bool = region_id == session.content.region_of(session.player.location)
		var tab: Button = ui.button(name + ("（此处）" if here else ""), func() -> void: ui.set_map_region(region_id), "翻到%s的舆图" % name)
		ui.mark_chosen(tab, region_id == shown)
		tabs.add_child(tab)

## Why no road leads there now: one that asks a higher realm (a 传送阵 before foundation), or none.
static func _no_path_reason(session, target_id: String) -> String:
	var open: Array[String] = session.content.find_path(session.player.location, target_id, session.world.flags)
	var asked := 0
	var by := ""
	for index: int in range(1, open.size()):
		var route: Dictionary = session.content.route_between(open[index - 1], open[index])
		if int(route.get("realm", 0)) > asked:
			asked = int(route.realm)
			by = str(route.get("by", "这条路"))
	if asked > int(session.player.realm):
		return "此去须经%s，%s以后方可通行。" % [by, session.content.realm(asked).name]
	return "眼下没有通往此地的路。"

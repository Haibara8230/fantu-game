extends RefCounted
## The old cave's rooms inside the 洞府深处 scroll (caves.gd): a small map of the rooms explored and
## the doorways seen from them, linked by passages; below it the chosen room — its words, what the
## 神识 tells of it, and what can be done there (enter, open a hidden place, take what a fallen
## guardian kept, face the guardian again). In a 秘境 (mijing.gd) a line above tells the days left, what
## was gathered and wins inside, with the way out; each room tells its circle (外圈, 中圈, 内圈).
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const CaveMap = preload("res://scripts/ui/cave_map.gd")
const WARN := Color("#e0b26b")
const DONE := Color("#7f9690")

static func render(ui, center: VBoxContainer) -> void:
	var session = ui.session
	var cave_id: String = session.cave_here(ui.selected_spot)
	if cave_id.is_empty():
		return
	var cave: Dictionary = session.Caves.definition(session, cave_id)
	_realm(ui, center, cave_id)
	center.add_child(ui.label("神识 %d  ·  灵力 %d / %d  ·  每探一间 %d 日" % [session.sense(), int(session.player.qi), int(session.player.max_qi), int(cave.step_days)], 15, ui.MUTED))
	# Who went in along, and what they bring (caves.gd party); a 秘境's own companions name themselves.
	var along: String = session.Caves.party(session, cave_id)
	if not along.is_empty():
		var who: String = str(cave.companions[along].get("name", "")) if cave.companions[along].has("name") else str(session.person(along).name)
		center.add_child(ui.label("同行 · %s：%s" % [who, cave.companions[along].text], 15, ui.MUTED))
	var known: Array[String] = []
	for room: Dictionary in cave.rooms:
		if session.Caves.explored(session, cave_id, room.id) or session.Caves.reachable(session, cave_id, room.id):
			known.append(str(room.id))
	# At first the way on: the first doorway not yet entered, else the hall.
	if not str(ui.cave_room) in known:
		var ahead: Array[String] = known.filter(func(room_id: String) -> bool: return not session.Caves.explored(session, cave_id, room_id))
		ui.cave_room = ahead[0] if not ahead.is_empty() else known[0]
	var caves = session.Caves
	var map := CaveMap.new()
	map.chosen = str(ui.cave_room)
	map.tall = _tall(cave.rooms)
	var looks: Dictionary = ArtLibrary.cave_rooms(cave_id)
	map.alive = ui.scenery_enabled
	map.stands = _stands(session, cave_id, map.chosen)
	for room: Dictionary in cave.rooms:
		if not room.id in known:
			continue
		var entered: bool = caves.explored(session, cave_id, room.id)
		var guarded: bool = entered and caves.guarded(session, cave_id, room.id)
		map.rooms.append({"id": str(room.id), "at": Vector2(float(room.map[0]), float(room.map[1])), "prop": str(looks.get(room.id, "")), "entered": entered, "guard": str(room.guardian) if guarded else "",
			"chest": entered and not guarded and caves.loot_waits(session, cave_id, room.id), "gleam": entered and room.has("hidden") and caves.hidden_seen(session, cave_id, room.id) and not str(room.id) + ":hidden" in caves.state(session, cave_id).taken})
		for link: Variant in room.links:
			if str(link) in known and str(room.id) < str(link):
				map.passages.append([str(room.id), str(link)])
	center.add_child(map)
	var turn_to := func(room_id: String) -> void:
		ui.cave_room = room_id
		ui.render()
	map.picked.connect(turn_to)
	for shown: Dictionary in map.rooms:
		var room_id: String = shown.id
		var name_text: String = str(caves.room(session, cave_id, room_id).name)
		var chip: Button = ui.button(name_text if shown.entered else name_text + " ？", func() -> void: turn_to.call(room_id), "已探过" if shown.entered else "尚未探入")
		chip.custom_minimum_size = Vector2(0, 20)
		chip.add_theme_font_size_override("font_size", 13)
		for state: String in ["normal", "hover", "pressed"]:
			var plate: StyleBoxFlat = ui.style(Color(0.04, 0.06, 0.07, 0.86 if state == "normal" else 1.0), ui.GOLD if room_id == map.chosen or state != "normal" else Color(0, 0, 0, 0), 6)
			plate.content_margin_top = 1
			plate.content_margin_bottom = 1
			chip.add_theme_stylebox_override(state, plate)
		if room_id == map.chosen:
			ui.tint(chip, ui.GOLD)
		elif not shown.entered:
			ui.tint(chip, WARN)
		chip.set_anchors_preset(Control.PRESET_TOP_LEFT)
		map.add_child(chip)
		# Under its room once the map has its size.
		var settle := func() -> void: chip.position = map.at(room_id) + Vector2(-chip.size.x / 2.0, CaveMap.ROOM.y - 4.0)
		map.resized.connect(settle)
		chip.resized.connect(settle)
	_details(ui, center, cave_id, session.Caves.room(session, cave_id, ui.cave_room))

## Rooms one above another need a higher map, or their names run into the room below.
static func _tall(rooms: Array) -> float:
	for one: Dictionary in rooms:
		for other: Dictionary in rooms:
			if one.id != other.id and absf(float(one.map[0]) - float(other.map[0])) < 0.1 and absf(float(one.map[1]) - float(other.map[1])) < 0.37:
				return 226.0
	return 190.0

## Where the player stands on the map: the chosen room if they have been in it, else the room beside it.
static func _stands(session, cave_id: String, chosen: String) -> String:
	if session.Caves.explored(session, cave_id, chosen):
		return chosen
	for link: Variant in session.Caves.room(session, cave_id, chosen).get("links", []):
		if session.Caves.explored(session, cave_id, str(link)):
			return str(link)
	return ""

## A 秘境's line: days before it shuts, what was gathered, wins inside, and the way out.
static func _realm(ui, center: VBoxContainer, cave_id: String) -> void:
	var session = ui.session
	var mijing = session.Mijing
	var realm_id: String = mijing.of_cave(session, cave_id)
	if realm_id.is_empty() or mijing.inside(session) != realm_id:
		return
	var info: Dictionary = mijing.realm(session, realm_id)
	var haul: Dictionary = mijing.carried(session, mijing.state(session).haul)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	var days: int = mijing.days_left(session, realm_id)
	var line: Label = ui.label("%s · 还有 %d 日合上  ·  已采：%s  ·  胜 %d 人" % [info.name, days, session.Chronicle.loot_text(session.loot_code(haul), session.content) if not haul.is_empty() else "无", int(mijing.state(session).get("wins", 0))], 15, WARN if days <= 5 else ui.INK)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(line)
	var out: Button = ui.button("出%s" % str(info.name).right(1), func() -> void: ui.run(func() -> String: return session.mijing_exit()), mijing.leave_block(session))
	out.disabled = not mijing.leave_block(session).is_empty()
	row.add_child(out)

## The chosen room: its words, what the 神识 tells, and its actions.
static func _details(ui, center: VBoxContainer, cave_id: String, room: Dictionary) -> void:
	var session = ui.session
	var caves = session.Caves
	var room_id: String = room.id
	var entered: bool = caves.explored(session, cave_id, room_id)
	var layers: Array = session.content.mijing_data.get("layers", [])
	var circle: String = " · " + str(layers[int(room.layer) - 1]) if room.has("layer") and not session.Mijing.of_cave(session, cave_id).is_empty() else ""
	center.add_child(ui.label(room.name + circle, 19, ui.GOLD))
	var notes: Array[String] = []
	if entered:
		center.add_child(ui.paragraph(room.text, ui.INK))
	else:
		center.add_child(ui.paragraph("门洞后黑沉沉的，看不清里面。", ui.MUTED))
		if room.has("trap"):
			notes.append("神识察觉门内有机关，进去时可以避开。" if session.sense() >= int(room.trap.sense) else "门内虚实难辨，神识再强些或能看出端倪。")
		if room.has("requires_sense"):
			notes.append("门上有禁制，须神识 %d 方能破开。" % int(room.requires_sense))
		if room.has("requires_wins"):
			notes.append("%s。" % str(room.wins_text))
		if room.has("guardian"):
			notes.append("里面隐隐有妖气。")
	if room.has("hidden") and entered:
		if room_id + ":hidden" in caves.state(session, cave_id).taken:
			notes.append("%s已经取空。" % room.hidden.name)
		elif caves.hidden_seen(session, cave_id, room_id):
			notes.append("神识看破了%s。" % room.hidden.name)
		else:
			notes.append("神识扫过时似有异样，只是看不真切（须神识 %d）。" % int(room.hidden.sense))
	if entered and caves.guarded(session, cave_id, room_id):
		notes.append("%s还守在这里，往里去的路被它挡住了。" % session.content.enemies[room.guardian].name)
	for note: String in notes:
		center.add_child(ui.paragraph(note, WARN))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	center.add_child(grid)
	if not entered:
		var reason: String = caves.enter_block(session, cave_id, room_id)
		_act(ui, grid, "探入%s  ·  %d 日" % [room.name, int(caves.definition(session, cave_id).step_days)], func() -> String: return session.enter_room(cave_id, room_id), reason)
		return
	if room.has("hidden") and caves.hidden_seen(session, cave_id, room_id) and not room_id + ":hidden" in caves.state(session, cave_id).taken:
		_act(ui, grid, "破开%s  ·  %d 灵力" % [room.hidden.name, int(room.hidden.qi)], func() -> String: return session.open_hidden(cave_id, room_id), caves.hidden_block(session, cave_id, room_id))
	if caves.guarded(session, cave_id, room_id):
		var enemy: Dictionary = session.content.enemies[room.guardian]
		_act(ui, grid, "再战%s" % enemy.name, func() -> String: return session.challenge_guardian(cave_id, room_id), session.blocked())
	elif caves.loot_waits(session, cave_id, room_id):
		_act(ui, grid, "搜检%s" % room.name, func() -> String: return session.collect_room(cave_id, room_id), session.blocked())

## A button that runs a session action, disabled with the reason as its tooltip when blocked.
static func _act(ui, grid: GridContainer, title: String, callback: Callable, reason: String) -> void:
	var entry: Button = ui.button(title, func() -> void: ui.run(callback), reason)
	entry.disabled = not reason.is_empty()
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(entry)

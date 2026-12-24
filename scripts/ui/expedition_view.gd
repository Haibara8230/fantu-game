extends RefCounted
## The walk in the wild (expedition.gd), over the place's own picture: the nodes seen so far as paper
## seals joined by brushed paths, mist over what is not, the foes standing where they stand, the player's
## figure walking from seal to seal; at the right a scroll with the place turned to, what can be done
## there and the pack. Everything lies in the scene layer; the window stays away.
const Later = preload("res://scripts/ui/later.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const PAPER := Color("#e9dfc4")
const INK_DARK := Color("#2c261c")
const WARN := Color("#e3a06a")
const BAD := Color("#e08a78")
const GOOD := Color("#9cc6a4")
const PANEL_WIDTH := 372.0
const GLYPHS := {"gate": "口", "herb": "草", "foe": "兽", "cache": "匣", "meeting": "遇", "spring": "泉", "den": "巢"}
const KINDS := {"gate": "进出的口子", "herb": "有草木气", "foe": "有东西守着", "cache": "像是有人留下过东西", "meeting": "像是有谁在那儿", "spring": "有泉声", "den": "最深处，守着厉害的东西"}

## The map itself: paths, seals, foes, mist and the walking figure.
class Route extends Control:
	const SEAL := 25.0
	# Where the figure stands beside its seal.
	const STANCE := Vector2(-56, 14)
	var session
	var id := ""
	var pick := ""
	var walker := Vector2.ZERO
	var facing := 1.0
	var stride := 0.0
	var font: Font = UiSkin.title_font()
	var hero: Dictionary = {}

	func at(node_id: String) -> Vector2:
		var place: Dictionary = session.Expedition.spec(session, id, node_id)
		return Vector2(float(place.at[0]), float(place.at[1])) * size

	func _draw() -> void:
		var rules = session.Expedition
		var nodes: Array = rules.definition(session, id).nodes
		var here: String = str(session.world.trip.at)
		for place: Dictionary in nodes:
			for link: String in place.links:
				if str(place.id) < link and rules.known(session, str(place.id)) and rules.known(session, link):
					_path(at(str(place.id)), at(link), rules.visited(session, str(place.id)) and rules.visited(session, link))
		for place: Dictionary in nodes:
			var node_id := str(place.id)
			if rules.known(session, node_id):
				_seal(node_id, node_id == here)
			else:
				_mist(at(node_id), hash(node_id))
		for place: Dictionary in nodes:
			var node_id := str(place.id)
			if rules.known(session, node_id) and str(rules.node(session, node_id).kind) == "meeting" and not rules.done(session, node_id):
				_met(str(rules.node(session, node_id).meeting), at(node_id) + Vector2(0, -SEAL + 4))
			if rules.known(session, node_id) and rules.held(session, node_id):
				_foe(str(rules.node(session, node_id).foe), at(node_id) + Vector2(0, -SEAL), node_id in session.world.trip.slipped)
		var roams: String = rules.patrol_at(session)
		if not roams.is_empty():
			_foe(str(session.world.trip.patrol.foe), at(roams) + (Vector2(62, -SEAL + 26) if rules.held(session, roams) else Vector2(34, -SEAL + 4)), false, true)
		_hero()

	## A brushed path: a bent row of dabs, darker where it has been walked.
	func _path(from: Vector2, to: Vector2, walked: bool) -> void:
		var bend := (to - from).orthogonal().normalized() * from.distance_to(to) * 0.12
		var middle := (from + to) / 2.0 + bend
		var length := from.distance_to(to)
		var count := int(length / 15.0)
		for index: int in range(2, count - 1):
			var t := float(index) / count
			var point := from.lerp(middle, t).lerp(middle.lerp(to, t), t)
			var ahead := from.lerp(middle, t + 0.02).lerp(middle.lerp(to, t + 0.02), t + 0.02)
			var way := (ahead - point).normalized() * 4.5
			draw_line(point - way, point + way, Color(INK_DARK, 0.75), 7.0, true)
			draw_line(point - way, point + way, Color("#f3e6c2") if walked else Color("#b9ab8a"), 3.6, true)

	func _seal(node_id: String, here: bool) -> void:
		var rules = session.Expedition
		var center := at(node_id)
		var kind := str(rules.node(session, node_id).kind)
		var bare: bool = rules.done(session, node_id) and kind != "gate"
		var held: bool = rules.held(session, node_id)
		var paper := Color("#cfc4a6") if bare else PAPER
		var ring := Color("#9b3b2c") if held or kind == "den" and not bare else (Color("#3f6d58") if kind in ["herb", "spring"] else INK_DARK)
		if node_id == pick:
			draw_circle(center, SEAL + 9.0, Color("#f6d98a", 0.9))
		draw_circle(center + Vector2(0, 4), SEAL + 3.0, Color(0, 0, 0, 0.35))
		draw_circle(center, SEAL + 3.0, INK_DARK)
		draw_circle(center, SEAL, paper)
		draw_arc(center, SEAL - 4.0, 0, TAU, 40, ring, 2.0, true)
		if here:
			draw_arc(center, SEAL + 6.0, 0, TAU, 48, Color("#f6d98a"), 3.0, true)
		var glyph := str(GLYPHS.get(kind, "？"))
		if kind == "foe" and bool(session.content.enemies[str(rules.node(session, node_id).foe)].get("human", false)):
			glyph = "匪"
		var width := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		draw_string(font, center + Vector2(-width / 2.0, 9.0), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(ring, 0.4 if bare else 1.0))
		var label := str(rules.spec(session, id, node_id).name)
		var span := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var corner := center + Vector2(-span / 2.0, SEAL + 21.0)
		draw_style_box(_plate(), Rect2(corner + Vector2(-8, -16), Vector2(span + 16, 22)))
		draw_string(font, corner, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, PAPER)

	func _plate() -> StyleBoxFlat:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.08, 0.08, 0.78)
		box.set_corner_radius_all(4)
		return box

	## A bank of drifting mist over a place not seen yet: flat, outlined puffs.
	func _mist(center: Vector2, seed_value: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var puffs: Array = []
		for index: int in 5:
			puffs.append([center + Vector2(-38 + index * 19, rng.randf_range(-7, 7)), rng.randf_range(14, 22)])
		for puff: Array in puffs:
			draw_circle(puff[0], puff[1] + 1.5, Color("#a3937c"))
		for puff: Array in puffs:
			draw_circle(puff[0], puff[1], Color("#dccbb4"))
		for puff: Array in puffs:
			draw_circle(puff[0] + Vector2(-2, -4), puff[1] * 0.72, Color("#ecdfcb"))
		draw_string(font, center + Vector2(-7, 9), "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#6d6759"))

	func _figure(frame: Dictionary, foot: Vector2, height: float, look_right: bool, tone: Color = Color.WHITE) -> void:
		if frame.is_empty():
			return
		var region: Rect2 = frame.region
		var span := Vector2(region.size.x * height / region.size.y, height)
		var flip := bool(frame.faces_right) != look_right
		draw_set_transform(foot, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(frame.texture, Rect2(Vector2(-span.x / 2.0, -span.y), span), region, tone)
		draw_set_transform(Vector2.ZERO)

	## Who or what waits there to be met.
	func _met(meeting_id: String, foot: Vector2) -> void:
		var picture := ArtLibrary.meeting_art(meeting_id)
		if picture == null:
			return
		var span := Vector2(picture.get_size()) * minf(92.0 / picture.get_width(), 78.0 / picture.get_height())
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, span.x * 0.42, Color(0, 0, 0, 0.32))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(picture, Rect2(foot - Vector2(span.x / 2.0, span.y), span), false)

	func _foe(enemy_id: String, foot: Vector2, asleep: bool, roaming: bool = false) -> void:
		var gap: int = session.Expedition.gap(session, enemy_id)
		draw_circle(foot, 3.0, Color.TRANSPARENT)
		_figure(ArtLibrary.actor_frame(enemy_id, "idle"), foot + Vector2(0, 8), 84.0, walker.x > foot.x, Color(1, 1, 1, 0.55) if asleep else Color.WHITE)
		# Its strength in dots over its head: one an equal, more above, none below.
		var color := GOOD if gap < 0 else (Color("#f0d28a") if gap == 0 else BAD)
		var words := str(session.content.enemies[enemy_id].name) + (" · 游走" if roaming else "")
		var span := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var corner := foot + Vector2(-span / 2.0, -80.0)
		draw_style_box(_plate(), Rect2(corner + Vector2(-7, -15), Vector2(span + 14, 20)))
		draw_string(font, corner, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)

	func _hero() -> void:
		draw_set_transform(walker, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO)
		_figure(hero, walker + Vector2(0, -absf(sin(stride * PI)) * 5.0 + 4.0), 104.0, facing > 0.0)

	func _process(_delta: float) -> void:
		if stride > 0.0:
			queue_redraw()

	## Walks the figure from where it was last drawn to where the player now is.
	func arrive(from_node: String) -> void:
		var target := at(str(session.world.trip.at)) + STANCE
		# Nor from a spot of some other walk.
		if from_node.is_empty() or from_node == str(session.world.trip.at) or session.Expedition.spec(session, id, from_node).is_empty():
			walker = target
			queue_redraw()
			return
		walker = at(from_node) + STANCE
		facing = 1.0 if target.x >= walker.x else -1.0
		var tween := create_tween().set_parallel()
		tween.tween_property(self, "walker", target, 0.7).set_trans(Tween.TRANS_SINE)
		tween.tween_property(self, "stride", 5.0, 0.7).from(0.001)
		tween.chain().tween_callback(func() -> void:
			stride = 0.0
			queue_redraw())

static func render(ui, layer: Control) -> void:
	var session = ui.session
	var walk: Dictionary = session.world.trip
	var rules = session.Expedition
	var route := Route.new()
	route.name = "TripRoute"
	route.session = session
	route.id = str(walk.id)
	route.hero = ArtLibrary.actor_frame("hero", "idle")
	route.set_anchors_preset(Control.PRESET_FULL_RECT)
	route.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(route)
	var links: Array = rules.spec(session, route.id, str(walk.at)).links
	if not ui.trip_pick in links:
		ui.trip_pick = ""
	route.pick = ui.trip_pick
	var from: String = ui.trip_shown
	ui.trip_shown = str(walk.at)
	var place_all := func() -> void:
		if is_instance_valid(route) and session.Expedition.active(session):
			route.arrive(from)
	Later.run(route, place_all)
	# A clear button over every seal one step on, and over the player's own to turn back to it.
	for node_id: String in links + [str(walk.at)]:
		var spot: Dictionary = rules.spec(session, route.id, node_id)
		var target := Button.new()
		target.flat = true
		target.name = "TripNode_" + node_id
		target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus"]:
			target.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		target.tooltip_text = str(spot.name)
		target.anchor_left = float(spot.at[0])
		target.anchor_right = target.anchor_left
		target.anchor_top = float(spot.at[1])
		target.anchor_bottom = target.anchor_top
		target.offset_left = -34.0
		target.offset_right = 34.0
		target.offset_top = -72.0
		target.offset_bottom = 46.0
		target.pressed.connect(func() -> void:
			ui.audio.cue("click")
			# A second click on the seal turned to walks there.
			if ui.trip_pick == node_id and not rules.held(session, node_id):
				ui.trip_go(func() -> String: return rules.step(session, node_id))
				return
			ui.trip_pick = "" if node_id == str(session.world.trip.at) else node_id
			ui.render())
		layer.add_child(target)
	_panel(ui, layer)

static func _panel(ui, layer: Control) -> void:
	var session = ui.session
	var walk: Dictionary = session.world.trip
	var rules = session.Expedition
	var panel := PanelContainer.new()
	panel.name = "TripPanel"
	panel.add_theme_stylebox_override("panel", ui.style(Color(0.04, 0.09, 0.1, 0.92), Color("#5d7a6f"), 16))
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDTH - 14.0
	panel.offset_right = -14.0
	panel.offset_top = 14.0
	panel.offset_bottom = -14.0
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	head.add_child(ui.label(str(rules.definition(session, str(walk.id)).name), 28, ui.GOLD))
	var day: Label = ui.label("入%s第 %d 日" % [rules.word(session, str(walk.id)), int(walk.days) + 1], 15, ui.MUTED)
	day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	day.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	day.size_flags_vertical = Control.SIZE_FILL
	head.add_child(day)
	_bar(ui, column, "气血", int(session.player.hp), int(session.player.max_hp), Color("#c25b4a"))
	var node_id: String = ui.trip_pick if not ui.trip_pick.is_empty() else str(walk.at)
	var spot: Dictionary = rules.spec(session, str(walk.id), node_id)
	column.add_child(HSeparator.new())
	column.add_child(ui.label(str(spot.name), 24, ui.INK))
	# What is here scrolls when it is long; the pack and the way out always show.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 8)
	scroll.add_child(words)
	if node_id != str(walk.at):
		_ahead(ui, words, node_id)
	else:
		_here(ui, words, node_id, spot)
	_pack(ui, column)
	_foot(ui, column)

static func _bar(ui, parent: Control, title: String, value: int, most: int, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	row.add_child(ui.label(title, 16, ui.MUTED))
	var bar := ProgressBar.new()
	bar.max_value = most
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = 14
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var full := StyleBoxFlat.new()
	full.bg_color = color
	full.set_corner_radius_all(3)
	var under := StyleBoxFlat.new()
	under.bg_color = Color("#1d2826")
	under.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", full)
	bar.add_theme_stylebox_override("background", under)
	row.add_child(bar)
	row.add_child(ui.label("%d / %d" % [value, most], 16, ui.INK))

## A node one step on, turned to: what is seen of it and how to go there.
static func _ahead(ui, column: VBoxContainer, node_id: String) -> void:
	var session = ui.session
	var rules = session.Expedition
	var held_here: Dictionary = rules.node(session, node_id)
	var foe := str(held_here.foe) if rules.held(session, node_id) else ""
	var bare: bool = rules.done(session, node_id) and str(held_here.kind) != "gate"
	column.add_child(ui.paragraph("这里已经空了。" if bare else str(KINDS.get(str(held_here.kind), "")) + "。"))
	if not foe.is_empty():
		_foe_lines(ui, column, foe)
	if rules.patrol_at(session) == node_id:
		_foe_lines(ui, column, str(session.world.trip.patrol.foe), true)
	var reason: String = rules.step_block(session, node_id)
	var go: Button = ui.button("过去迎战  ·  1 日" if not foe.is_empty() else "走过去  ·  1 日", func() -> void: ui.trip_go(func() -> String: return rules.step(session, node_id)), reason)
	go.disabled = not reason.is_empty()
	column.add_child(go)
	if not foe.is_empty():
		var creep: Button = ui.button("敛息绕过  ·  %d%%" % int(round(rules.slip_chance(session, foe) * 100.0)), func() -> void: ui.trip_go(func() -> String: return rules.slip(session, node_id)), reason if not reason.is_empty() else "不惊动它便能过去，它守着的东西也就拿不到。惊动了，它先伤你一下再动手。")
		creep.disabled = not reason.is_empty()
		column.add_child(creep)

static func _foe_lines(ui, column: VBoxContainer, enemy_id: String, roaming: bool = false) -> void:
	var session = ui.session
	var gap: int = session.Expedition.gap(session, enemy_id)
	var enemy: Dictionary = session.content.enemies[enemy_id]
	column.add_child(ui.label("%s%s" % [enemy.name, " · 正在游走" if roaming else ""], 19, BAD if gap > 0 else (ui.GOLD if gap == 0 else GOOD)))
	column.add_child(ui.label("%s  ·  气血 %d  ·  每击 %d–%d" % [session.Expedition.strength(session, enemy_id), int(enemy.hp), int(enemy.damage_min), int(enemy.damage_max)], 15, ui.MUTED))

## Where the player stands: its words, what is met, what lies here.
static func _here(ui, column: VBoxContainer, node_id: String, spot: Dictionary) -> void:
	var session = ui.session
	var rules = session.Expedition
	var foe: Dictionary = rules.foe_here(session)
	if not foe.is_empty():
		column.add_child(ui.paragraph(str(spot.text)))
		_foe_lines(ui, column, str(foe.enemy), str(foe.where) == "patrol")
		column.add_child(ui.button("迎战", func() -> void: ui.trip_go(func() -> String: return rules.fight(session))))
		return
	var met: Dictionary = rules.meeting(session)
	if not met.is_empty():
		column.add_child(ui.label(str(met.title), 19, ui.GOLD))
		column.add_child(ui.paragraph(str(met.text), ui.INK))
		for choice: Dictionary in met.choices:
			var reason: String = rules.choice_block(session, choice)
			var choice_id := str(choice.id)
			var days := int(choice.get("days", 0))
			var answer: Button = ui.button(str(choice.label) + ("  ·  %d 日" % days if days > 0 else ""), func() -> void: ui.trip_go(func() -> String: return rules.choose(session, choice_id)), reason)
			answer.disabled = not reason.is_empty()
			answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			column.add_child(answer)
		return
	column.add_child(ui.paragraph(str(spot.text)))
	if str(rules.node(session, node_id).kind) == "spring":
		var reason: String = rules.spring_block(session)
		var bathe: Button = ui.button("在泉里疗伤", func() -> void: ui.trip_go(func() -> String: return rules.bathe(session)), reason if not reason.is_empty() else "回复四成半气血，一季只有一回")
		bathe.disabled = not reason.is_empty()
		column.add_child(bathe)
	var lying: Dictionary = rules.node(session, node_id)
	if lying.things.is_empty() and int(lying.stones) == 0:
		if str(lying.kind) != "gate":
			column.add_child(ui.label("点路图上的下一处，继续走。", 15, ui.MUTED))
		return
	if rules.held(session, node_id):
		column.add_child(ui.label("%s守着这里的东西，动不得。" % session.content.enemies[str(lying.foe)].name, 15, WARN))
		return
	column.add_child(ui.label("地上有", 15, ui.MUTED))
	for item_id: String in lying.things:
		_thing(ui, column, item_id, int(lying.things[item_id]), "收下", func() -> String: return rules.take(session, item_id, 99))
	if int(lying.stones) > 0:
		column.add_child(ui.label("灵石 × %d" % int(lying.stones), 17, ui.INK))
	var full: String = rules.take_block(session)
	var all: Button = ui.button("全部收下", func() -> void: ui.trip_go(func() -> String: return rules.take_all(session)), "装不下时先挑贵重的")
	all.disabled = not full.is_empty()
	column.add_child(all)

static func _thing(ui, parent: Control, item_id: String, count: int, act: String, callback: Callable) -> void:
	var session = ui.session
	var item: Dictionary = session.content.item(item_id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var icon := TextureRect.new()
	icon.texture = ArtLibrary.item_icon(session.content, item)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(26, 26)
	row.add_child(icon)
	var name_label: Label = ui.label("%s × %d" % [item.name, count], 16, ui.grade_color(item))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.tooltip_text = str(item.get("description", ""))
	name_label.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(name_label)
	var button: Button = ui.button(act, func() -> void: ui.trip_go(callback))
	button.custom_minimum_size = Vector2(56, 28)
	button.add_theme_font_size_override("font_size", 14)
	row.add_child(button)

static func _pack(ui, column: VBoxContainer) -> void:
	var session = ui.session
	var rules = session.Expedition
	var walk: Dictionary = session.world.trip
	column.add_child(HSeparator.new())
	var most := int(rules.data(session.content).pack)
	column.add_child(ui.label("背囊  %d / %d%s" % [rules.packed(session), most, "  ·  灵石 %d" % int(walk.stones) if int(walk.stones) > 0 else ""], 17, WARN if rules.room(session) == 0 else ui.INK))
	if walk.haul.is_empty():
		column.add_child(ui.label("还空着。走出%s才算到手，败了要丢一半。" % session.Expedition.word(session, str(session.world.trip.id)), 14, ui.MUTED))
	# Each kind as a chip: its picture and count; a click leaves one here.
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	column.add_child(chips)
	for item_id: String in walk.haul:
		var item: Dictionary = session.content.item(item_id)
		var chip: Button = ui.button("×%d" % int(walk.haul[item_id]), func() -> void: ui.trip_go(func() -> String: return rules.drop(session, item_id)), "%s\n%s\n点一下，在这里丢下一件" % [item.name, str(item.get("description", ""))])
		chip.set_meta("trip_item", item_id)
		ui.with_icon(chip, ArtLibrary.item_icon(session.content, item), 26)
		ui.tint(chip, ui.grade_color(item))
		chip.custom_minimum_size = Vector2(74, 38)
		chips.add_child(chip)

static func _foot(ui, column: VBoxContainer) -> void:
	var session = ui.session
	var rules = session.Expedition
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	for item_id: String in ["liaoshang_pill_fine", "liaoshang_pill"]:
		if session.item_count(item_id) > 0 and int(session.player.hp) < int(session.player.max_hp):
			pills.add_child(ui.button("服%s（%d）" % [session.content.item(item_id).name, session.item_count(item_id)], func() -> void: ui.trip_go(func() -> String: return session.use_item(item_id)), str(session.content.item(item_id).get("description", ""))))
	if pills.get_child_count() > 0:
		column.add_child(pills)
	else:
		pills.free()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var reason: String = rules.leave_block(session)
	var days: int = maxi(0, rules.way_out(session).size() - 1)
	var out: Button = ui.button("出" + rules.word(session, str(session.world.trip.id)) + ("  ·  %d 日" % days if days > 0 else ""), func() -> void: ui.trip_go(func() -> String: return rules.leave(session)), reason if not reason.is_empty() else "沿走过的路退出去；游走的对手若堵在路上，得先过它那一关")
	out.disabled = not reason.is_empty()
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(out)
	for pair: Array in [["bag", "行囊"], ["status", "人物"], ["system", "系统"]]:
		var view_id: String = pair[0]
		row.add_child(ui.button(pair[1], func() -> void: ui.set_view(view_id)))

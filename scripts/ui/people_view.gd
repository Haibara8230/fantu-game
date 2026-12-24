extends RefCounted
## People in the interface: the drawer of who is here, the 相识 list, facing a person (their portrait,
## what can be done with them, their details and what has passed between you — 人物志), portraits.
const Calendar = preload("res://scripts/core/calendar.gd")
const ConditionText = preload("res://scripts/ui/condition_text.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const TalentCards = preload("res://scripts/ui/talent_cards.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const PEOPLE_SHOWN_HERE := 12
# How many of the latest chronicle entries about a person their profile shows.
const RECORD_ENTRIES := 6

static func sorted_acquaintances(ui) -> Array[String]:
	var session = ui.session
	var known: Array[String] = session.known_npcs()
	known.sort_custom(func(a: String, b: String) -> bool:
		var core_a: bool = not session.is_generated(a)
		var core_b: bool = not session.is_generated(b)
		if core_a != core_b:
			return core_a
		return session.favor(a) > session.favor(b) or (session.favor(a) == session.favor(b) and a < b))
	return known

## An acquaintance with where they are now; clicking opens their profile.
static func acquaintance_button(ui, person_id: String) -> Button:
	var session = ui.session
	var person: Dictionary = session.person(person_id)
	var where: String = session.npc_location(person_id)
	var place: String = session.content.locations[where].name if not where.is_empty() else "下落不明"
	if person.has("death") and int(session.world.day) >= int(person.death):
		place = "已故"
	var favor: int = session.favor(person_id)
	var entry: Button = ui.button("%s · %s\n%s · %s %d" % [person.name, place, person.title, session.content.favor_stage(favor), favor], func() -> void: ui.open_person(person_id), "查看资料")
	entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entry.add_theme_font_size_override("font_size", 14)
	return entry

## 相识: those there is something between first, with their faces, the closest at the head; then the people of
## the story only met so far; and the rest, whom one has merely seen, folded away under their number.
static func render_list(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var close: Array[String] = []
	var met: Array[String] = []
	var seen: Array[String] = []
	for person_id: String in sorted_acquaintances(ui):
		if session.favor(person_id) != 0:
			close.append(person_id)
		elif session.is_generated(person_id):
			seen.append(person_id)
		else:
			met.append(person_id)
	close.sort_custom(func(a: String, b: String) -> bool: return session.favor(a) > session.favor(b) or (session.favor(a) == session.favor(b) and a < b))
	center.add_child(ui.label("相 识", 26, ui.GOLD))
	if close.is_empty() and met.is_empty():
		center.add_child(ui.paragraph("还没有说得上话的人。"))
	for part: Array in [["有交情的", close], ["见过一面的", met]]:
		if part[1].is_empty():
			continue
		center.add_child(ui.label("%s · %d 人" % part.map(func(value: Variant) -> Variant: return value if value is String else value.size()), 18, ui.GOLD))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		center.add_child(grid)
		for person_id: String in part[1]:
			grid.add_child(_face_button(ui, person_id))
	if not seen.is_empty():
		var fold: Button = ui.button("路上照过面的 %d 人　%s" % [seen.size(), "收起 ▲" if ui.seen_open else "展开 ▼"], func() -> void:
			ui.seen_open = not ui.seen_open
			ui.render())
		center.add_child(fold)
		if ui.seen_open:
			var rest := GridContainer.new()
			rest.columns = 4
			rest.add_theme_constant_override("h_separation", 8)
			rest.add_theme_constant_override("v_separation", 6)
			center.add_child(rest)
			for person_id: String in seen:
				var entry := acquaintance_button(ui, person_id)
				entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				entry.clip_text = true
				rest.add_child(entry)

## An acquaintance's button with the face on its left and, along its foot, how close they are.
static func _face_button(ui, person_id: String) -> Button:
	var entry := acquaintance_button(ui, person_id)
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.custom_minimum_size = Vector2(0, 84)
	entry.clip_text = true
	var face := portrait(ui, person_id, ui.session.person(person_id), Vector2(54, 68))
	face.position = Vector2(9, 8)
	face.size = Vector2(54, 68)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if face is TextureRect:
		face.clip_contents = true
	entry.add_child(face)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var box: StyleBox = entry.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 74
		entry.add_theme_stylebox_override(state, box)
	var favor: int = ui.session.favor(person_id)
	if favor == 0:
		entry.text = entry.text.trim_suffix(" · %s 0" % ui.session.content.favor_stage(0))
	else:
		entry.draw.connect(func() -> void:
			var foot := Rect2(74, entry.size.y - 11, entry.size.x - 86, 4)
			entry.draw_rect(foot, Color(0, 0, 0, 0.4))
			entry.draw_rect(Rect2(foot.position, Vector2(foot.size.x * clampf(absf(favor) / 100.0, 0.03, 1.0), foot.size.y)), Color("#e08a7a") if favor > 0 else Color("#7d8aa0")))
	return entry

## People here, in a drawer at the left edge of the scene: handwritten first, then the first few others
## with the rest behind 「更多」. Closed, only its tab shows.
static func render_drawer(ui, layer: Control) -> void:
	var session = ui.session
	var here: Array[String] = session.present_npcs()
	if here.is_empty():
		return
	if not ui.drawer_open:
		var tab: Button = ui.button("此\n地\n人\n物\n%d\n▶" % here.size(), ui.toggle_drawer, "展开此地人物")
		tab.anchor_top = 0.52
		tab.anchor_bottom = 0.52
		tab.offset_left = 0.0
		tab.add_theme_font_size_override("font_size", 15)
		layer.add_child(tab)
		return
	var drawer := PanelContainer.new()
	drawer.name = "PeopleDrawer"
	drawer.add_theme_stylebox_override("panel", ui.style(Color(0.04, 0.09, 0.1, 0.88), Color("#41615e"), 10))
	drawer.anchor_top = 0.325
	drawer.anchor_bottom = 1.0
	drawer.offset_right = 300.0
	# Room below for the latest records.
	drawer.offset_bottom = -130.0
	layer.add_child(drawer)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	drawer.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title: Label = ui.label("此地人物 · %d" % here.size(), 16, ui.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var fold: Button = ui.button("◀", ui.toggle_drawer, "收起")
	fold.custom_minimum_size = Vector2(36, 30)
	header.add_child(fold)
	var filters := OptionButton.new()
	var filter_ids := ["all", "story", "familiar", "trade"]
	for title_text: String in ["全部人物", "剧情与托付", "相熟之人", "可交易之人"]:
		filters.add_item(title_text)
	filters.select(maxi(0, filter_ids.find(ui.people_filter)))
	filters.item_selected.connect(func(index: int) -> void:
		ui.people_filter = filter_ids[index]
		ui.show_everyone_here = true
		ui.render())
	filters.visible = here.size() > PEOPLE_SHOWN_HERE or ui.people_filter != "all"
	column.add_child(filters)
	here = filtered_here(ui, here)
	if here.is_empty():
		column.add_child(ui.paragraph("此地暂无符合筛选的人物。", ui.MUTED))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	# The people the story knows come as faces, three in a row; everyone else as a line under them.
	var faces := GridContainer.new()
	faces.name = "Faces"
	faces.columns = 3
	faces.add_theme_constant_override("h_separation", 6)
	faces.add_theme_constant_override("v_separation", 6)
	list.add_child(faces)
	var shown := 0
	for person_id: String in here:
		var generated: bool = session.is_generated(person_id)
		if not generated:
			faces.add_child(_face(ui, person_id))
			continue
		if generated and not ui.show_everyone_here and shown >= PEOPLE_SHOWN_HERE:
			continue
		if generated:
			shown += 1
		var person: Dictionary = session.person(person_id)
		var hostile: bool = person.attitude == "hostile"
		var mark := "⚔ " if hostile else ("❗ " if beckons(ui, person_id) else "")
		var chip: Button = ui.button(mark + person.name + " · " + person.title, func() -> void: ui.open_person(person_id), "%s · 好感 %s" % [person.realm_text, session.content.favor_stage(session.favor(person_id))])
		chip.alignment = HORIZONTAL_ALIGNMENT_LEFT
		chip.custom_minimum_size.y = 44
		chip.add_theme_font_size_override("font_size", 14)
		if hostile:
			chip.add_theme_color_override("font_color", Color("#e39a82"))
		ui.mark_chosen(chip, person_id == ui.selected_npc)
		var head := _head(ui, person_id, person)
		if head != null:
			head.position = Vector2(4, 3)
			head.size = Vector2(36, 38)
			chip.add_child(head)
			for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
				var box: StyleBox = chip.get_theme_stylebox(state).duplicate()
				box.content_margin_left = 48
				chip.add_theme_stylebox_override(state, box)
		list.add_child(chip)
	var hidden: int = here.filter(func(person_id: String) -> bool: return session.is_generated(person_id)).size() - shown
	if hidden > 0:
		list.add_child(ui.button("更多 · %d 人" % hidden, func() -> void:
			ui.show_everyone_here = true
			ui.render(), "显示此地的所有人"))

## A small head for a line of the drawer: the upper part of the portrait. Null while they have none.
static func _head(ui, person_id: String, person: Dictionary) -> TextureRect:
	var whole := portrait(ui, person_id, person, Vector2(36, 38))
	if not whole is TextureRect:
		whole.free()
		return null
	var picture: TextureRect = whole
	var size: Vector2 = picture.texture.get_size()
	var upper := AtlasTexture.new()
	upper.atlas = picture.texture
	upper.region = Rect2(size.x * 0.22, size.y * 0.02, size.x * 0.56, size.x * 0.56 * 38.0 / 36.0)
	picture.texture = upper
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture

## One face in the drawer: the portrait to press, a mark for an errand or an enemy, the name under it.
static func _face(ui, person_id: String) -> Control:
	var session = ui.session
	var person: Dictionary = session.person(person_id)
	var hostile: bool = person.attitude == "hostile"
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 1)
	var face := Button.new()
	face.set_meta("person", person_id)
	face.custom_minimum_size = Vector2(80, 92)
	face.clip_contents = true
	face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	face.tooltip_text = "%s · %s\n%s · 好感 %s" % [person.name, person.title, person.realm_text, session.content.favor_stage(session.favor(person_id))]
	var chosen: bool = person_id == ui.selected_npc
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var edge: Color = Color("#c9785f") if hostile else (ui.GOLD if chosen or state == "hover" else Color("#5d7a6f"))
		var box: StyleBoxFlat = ui.style(Color("#152a30"), edge, 3)
		box.set_border_width_all(2)
		face.add_theme_stylebox_override(state, box)
	var picture := portrait(ui, person_id, person, Vector2(76, 88))
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(picture)
	face.pressed.connect(func() -> void: ui.audio.cue("click"))
	face.pressed.connect(func() -> void: ui.open_person(person_id))
	cell.add_child(face)
	var mark := "⚔" if hostile else ("❗" if beckons(ui, person_id) else "")
	if not mark.is_empty():
		var sign: Label = ui.label(mark, 18, Color("#e39a82") if hostile else ui.GOLD)
		sign.position = Vector2(3, 1)
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.add_child(sign)
	var name: Label = ui.label(str(person.name), 14, Color("#e39a82") if hostile else ui.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(name)
	return cell

## Filter using discovered interactions; missing delivery items do not hide the quest giver.
static func filtered_here(ui, people: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for person_id: String in people:
		var keep: bool = ui.people_filter == "all"
		if ui.people_filter == "familiar":
			keep = ui.session.favor(person_id) >= 40
		elif ui.people_filter in ["story", "trade"]:
			for option: Dictionary in ui.session.People.npc_options(ui.session, person_id, false):
				if str(option.reason) == "此事已了。" or ConditionText.future(ui.session, option.get("conditions", [])):
					continue
				if ui.people_filter == "story" and is_errand(ui, person_id, str(option.id)):
					keep = true
				elif ui.people_filter == "trade" and (str(option.id).begins_with("buy_") or str(option.id).begins_with("sell_")):
					keep = true
		if keep:
			result.append(person_id)
	return result

## Whether the person has something for the player now: a step of a story, the start of one, or a
## request for help (marked ❗ in the drawer).
static func beckons(ui, person_id: String) -> bool:
	for option: Dictionary in ui.session.People.npc_options(ui.session, person_id, false):
		if option.available and is_errand(ui, person_id, str(option.id)):
			return true
	return false

## Whether an option is part of a story or a request rather than everyday dealings.
static func is_errand(ui, person_id: String, option_id: String) -> bool:
	if option_id in ["help", "invite_spar", "invite_help"]:
		return true
	if option_id == "talk":
		# A word with them is what a story's step asks for (a visit, an introduction).
		var session = ui.session
		if int(session.world.people.get(person_id, {}).get("talks", 0)) > 0:
			return false
		for story_id: String in session.content.storylines:
			var step: Dictionary = session.story_step(story_id)
			if not step.is_empty() and session.story_at(story_id, str(step.id)) and step.get("done", []).has({"talked": person_id}):
				return true
		return false
	for interaction: Dictionary in ui.session.person(person_id).get("interactions", []):
		if interaction.id == option_id:
			var keys: Array = []
			for entry: Dictionary in interaction.get("conditions", []) + interaction.get("effects", []):
				keys.append_array(entry.keys())
			return keys.any(func(key: String) -> bool: return key in ["story_at", "start_story", "story_advance"])
	return false

## Facing a person: portrait and name at left, introduction and favor in the middle, interactions
## in a bounded scroll at right, with 查看 and 离开 always outside it; 查看 opens who they are, their
## arts and what has passed between you.
static func render_person(ui, person_id: String) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var person: Dictionary = session.person(person_id)
	var progress: Dictionary = session.world.people.get(person_id, {})
	var favor: int = session.favor(person_id)
	var where: String = session.npc_location(person_id)
	var here: bool = where == session.player.location
	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 14)
	center.add_child(stage)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(left)
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", 4)
	stage.add_child(middle)
	# Those with a figure of their own stand there; the rest look out of a frame. A picture the player put
	# in for them comes before both.
	var own := _local_portrait(ui, person_id)
	var standing := ArtLibrary.standing(person_id) if own.is_empty() or ArtLibrary.placeholder_portrait(person_id, own) else null
	if standing != null:
		var figure := TextureRect.new()
		figure.texture = standing
		figure.custom_minimum_size = Vector2(300, 330)
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		middle.add_child(figure)
	else:
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", ui.style(Color("#152a30"), Color("#e39a82") if person.attitude == "hostile" else ui.GOLD, 4))
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frame.add_child(portrait(ui, person_id, person, Vector2(208, 260)))
		middle.add_child(frame)
	var name_label: Label = ui.label(person.name, 22, ui.GOLD)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(name_label)
	var who: Label = ui.label("%s · %s\n%s · %s" % [person.title, person.realm_text, person.personality, session.content.ATTITUDES[person.attitude]], 14, ui.MUTED)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(who)
	var bond_text := "初次相见"
	if bool(progress.get("met", false)):
		var tie := ""
		if str(session.world.get("companion", "")) == person_id:
			tie = " · 道侣"
		elif person_id in session.world.get("disciples", []):
			tie = " · 弟子"
		elif person_id in session.world.get("sworn", []):
			tie = " · 结义"
		bond_text = "好感 · %s%s" % [session.content.favor_stage(favor), tie]
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(right)
	stage.move_child(middle, 0)
	left.add_child(ui.label("来 历", 18, ui.GOLD))
	left.add_child(ui.paragraph(str(person.description), ui.INK))
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	left.add_child(gap)
	left.add_child(ui.label(bond_text, 16, ui.GOLD if favor > 0 else ui.MUTED))
	if bool(progress.get("met", false)):
		ui.meter(left, "交情", favor, session.content.FAVOR_MAX, ui.GOLD)
	right.custom_minimum_size.x = 210
	right.add_child(ui.label("交 往", 18, ui.GOLD))
	var action_scroll := ScrollContainer.new()
	# Room for more when nothing else is open under it.
	var alone: bool = here and not ui.profile_open and ui.gift_for != person_id and str(ui.dialogue.get("npc", "")) != person_id
	action_scroll.custom_minimum_size = Vector2(210, 306 if alone else 265)
	action_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(action_scroll)
	var commands := VBoxContainer.new()
	commands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	commands.add_theme_constant_override("separation", 6)
	action_scroll.add_child(commands)
	var options: Array[Control] = []
	if here:
		# What does harm stands last, out of the way of a hasty click.
		var offered: Array = session.npc_options(person_id)
		var harm := func(option: Dictionary) -> bool: return str(option.id) in ["threaten", "rob"]
		for option: Dictionary in offered.filter(func(option: Dictionary) -> bool: return not harm.call(option)) + offered.filter(harm):
			var option_id: String = option.id
			var definition: Dictionary = {}
			for interaction: Dictionary in person.get("interactions", []):
				if str(interaction.id) == option_id:
					definition = interaction
			if not definition.is_empty():
				if bool(definition.get("once", false)) and progress.get("last", {}).has(option_id):
					continue
				if ConditionText.future(session, definition.get("conditions", [])):
					continue
			var reason: String = str(option.reason)
			if reason == "条件不足。":
				reason = ConditionText.missing(session, option.get("conditions", []))
			var label: String = str(option.label)
			var press := func() -> void: ui.run(func() -> String: return session.interact(person_id, option_id))
			# 赠礼 opens the list of what may be given; 交易 the trading table (rapport.gd).
			if option_id == "gift":
				press = func() -> void: ui.gift_for = "" if ui.gift_for == person_id else person_id; ui.render()
			elif option_id == "trade":
				press = func() -> void: ui.open_npc_trade(person_id)
			elif option_id == "debate":
				press = func() -> void: ui.open_debate(person_id)
			elif option_id == "companion":
				press = func() -> void: ui.open_confess(person_id)
			var choice: Button = ui.button(label, press, reason)
			choice.disabled = not option.available
			if option_id.begins_with("fight"):
				choice.add_theme_stylebox_override("normal", ui.style(Color("#5a2b26"), Color("#c9785f"), 10))
			elif option.available and is_errand(ui, person_id, option_id):
				choice.add_theme_stylebox_override("normal", ui.style(Color("#3a3524"), ui.GOLD, 10))
			var option_box := VBoxContainer.new()
			option_box.add_child(choice)
			if not option.available and not reason.is_empty():
				option_box.add_child(ui.paragraph(reason, ui.MUTED))
			options.append(option_box)
	for index: int in options.size():
		commands.add_child(options[index])
	right.add_child(ui.button("收起" if ui.profile_open else "查看", ui.toggle_profile, "此人的来历、功法与往来"))
	if not here and not where.is_empty():
		right.add_child(ui.button("在舆图上查看", func() -> void:
			ui.map_target = where
			ui.selected_npc = ""
			ui.set_view("map")))
	right.add_child(ui.button("离开", ui.close_person))
	if not here:
		var place: String = session.content.locations[where].name if not where.is_empty() else "下落不明"
		center.add_child(ui.paragraph("此人现在 · " + place + "。须到当地才能与其交往。", ui.MUTED))
	if str(ui.dialogue.get("npc", "")) == person_id:
		center.add_child(_dialogue_box(ui, person_id, person))
	if ui.gift_for == person_id and here:
		_gifts(ui, center, person_id)
	if not ui.profile_open:
		return
	center.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	center.add_child(grid)
	for pair: Array in [["境界", person.realm_text], ["出身", person.affiliation], ["年岁", "%d" % (int(person.age) + Calendar.year(int(session.world.day)) - 1)], ["性情", person.personality]]:
		grid.add_child(ui.label("%s  %s" % [pair[0], pair[1]], 15))
	if bool(progress.get("met", false)):
		center.add_child(ui.label("情分 · %d　（赠礼积累，求传功法时消耗；此人喜欢%s）" % [session.Rapport.bond(session, person_id), _likes_text(session, person_id)], 15, ui.INK))
	_talents(ui, person_id)
	if person.has("loadout") and person.get("generated", false) and not session.Rapport.seen(session, person_id):
		center.add_child(ui.label("功法与宝物 · 看不透（相熟之后，或探查得手，方能看清）", 15, ui.MUTED))
	elif person.has("loadout"):
		var arts: Array[String] = []
		for art_id: String in person.loadout.arts:
			var art: Dictionary = session.content.technique(art_id)
			arts.append(art.name)
		var methods: Array[String] = []
		for method_id: String in person.loadout.methods:
			methods.append(session.content.technique(method_id).name)
		var gear: Array[String] = []
		for slot: String in person.loadout.equipment:
			if not str(person.loadout.equipment[slot]).is_empty():
				gear.append(session.content.equipment(person.loadout.equipment[slot]).name)
		center.add_child(ui.paragraph("神通 · %s\n心法 · %s%s" % ["、".join(arts), "、".join(methods), "\n宝物 · " + "、".join(gear) if not gear.is_empty() else ""]))
	_record(ui, person_id, person)

## "灵草、丹药", or "什么都行" for someone with no particular taste.
static func _likes_text(session, person_id: String) -> String:
	var kinds: Array = session.Rapport.likes(session, person_id)
	if kinds.is_empty():
		return "什么都行"
	return "、".join(kinds.map(func(kind: String) -> String: return str(session.content.ITEM_CATEGORIES[kind])))

## What may be given to someone, each with the 情分 and favor it would bring.
static func _gifts(ui, center: VBoxContainer, person_id: String) -> void:
	var session = ui.session
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ui.style(Color("#1b2c2a"), ui.GOLD, 6))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(ui.label("赠 礼　·　一月一次，按价值积情分、长好感；合其喜好的多五成", 16, ui.GOLD))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	box.add_child(flow)
	var items: Array[String] = session.Rapport.giftable(session)
	for item_id: String in items:
		var item: Dictionary = session.content.item(session.Gear.type_of(session, item_id))
		var given := item_id
		var liked: bool = session.Rapport.liked(session, person_id, item_id)
		var gift: Button = ui.button("%s%s · 情分 +%d · 好感 +%d" % [item.name, "（合意）" if liked else "", session.Rapport.gift_bond(session, person_id, item_id), session.Rapport.gift_favor(session, person_id, item_id)], func() -> void:
			ui.gift_for = ""
			ui.run(func() -> String: return session.give_gift(person_id, given)), str(item.get("description", "")))
		ui.tint(gift, ui.grade_color(item))
		flow.add_child(gift)
	if items.is_empty():
		box.add_child(ui.paragraph("行囊里没有可赠之物。"))
	box.add_child(ui.button("收起", func() -> void: ui.gift_for = ""; ui.render()))

## Someone's talents and 资质 once the player can see through them (acquainted, or above them), else a
## word that they cannot.
static func _talents(ui, person_id: String) -> void:
	var session = ui.session
	var born: Dictionary = session.talents_of(person_id)
	if not session.talents_visible(person_id):
		ui.center.add_child(ui.label("天赋 · 看不透（相熟之后，或神识高过此人，方能看出）", 15, ui.MUTED))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	ui.center.add_child(row)
	row.add_child(TalentCards.aptitude_label(ui, session.person_aptitude(person_id)))
	ui.center.add_child(TalentCards.row(ui, session.content, born))

## 人物志: when and where you met, what has passed between you, the person's life as far as it is
## known, and the latest chronicle entries about them.
static func _record(ui, person_id: String, person: Dictionary) -> void:
	var session = ui.session
	var progress: Dictionary = session.world.people.get(person_id, {})
	if not bool(progress.get("met", false)):
		return
	var center: VBoxContainer = ui.center
	center.add_child(HSeparator.new())
	center.add_child(ui.label("往 来", 16, ui.GOLD))
	var lines: Array[String] = []
	var met_day := int(progress.get("met_day", -1))
	var met_place: String = str(progress.get("met_place", ""))
	if met_day >= 0:
		var place: String = session.content.locations[met_place].name if session.content.locations.has(met_place) else ""
		lines.append("初识 · %s%s" % [Calendar.date_text(met_day), " · " + place if not place.is_empty() else ""])
	else:
		lines.append("初识 · 早年相识，未有记载")
	var dealings: Array[String] = []
	if int(progress.get("talks", 0)) > 0:
		dealings.append("交谈 %d 次" % int(progress.talks))
	var last: Dictionary = progress.get("last", {})
	for option_id: String in last:
		dealings.append("上回%s · %s" % [_option_name(person, option_id), Calendar.short_text(int(last[option_id]))])
	if not dealings.is_empty():
		lines.append("交往 · " + "；".join(dealings))
	if session.is_generated(person_id):
		lines.append("生平 · " + "；".join(_life(session, person_id)))
		# What they are about now, for those near enough to hear of (people.gd).
		var doing: Dictionary = session.People.doing_of(session, person_id)
		if not doing.is_empty():
			var months := maxi(1, (int(doing.until) - int(session.world.day) + 29) / 30)
			lines.append("近况 · %s，约还有 %d 个月" % [str(doing.name), months])
	center.add_child(ui.paragraph("\n".join(lines), ui.INK))
	# Entries the dialogue box above already shows (those since its action) are not repeated.
	var entries: Array[Dictionary] = session.chronicle.entries
	var before := entries.size()
	if str(ui.dialogue.get("npc", "")) == person_id:
		before -= clampi(int(session.chronicle.added) - int(ui.dialogue.get("mark", session.chronicle.added)), 0, entries.size())
	var mentions: Array = entries.slice(0, before).filter(func(entry: Dictionary) -> bool: return str(entry.args.get("npc", "")) == person_id)
	if mentions.is_empty():
		return
	center.add_child(ui.label("近 来", 15, ui.GOLD))
	var recent: Array = mentions.slice(-RECORD_ENTRIES)
	recent.reverse()
	for entry: Dictionary in recent:
		center.add_child(ui.paragraph("【%s】%s" % [Calendar.short_text(int(entry.day)), session.chronicle.format(entry, session.content)]))

static func _option_name(person: Dictionary, option_id: String) -> String:
	match option_id:
		"talk":
			return "交谈"
		"gift":
			return "赠礼"
		"help", "invite_help":
			return "相助"
		"consult":
			return "请教"
		"teach":
			return "求传功法"
		"invite_spar":
			return "赴约切磋"
	for interaction: Dictionary in person.get("interactions", []):
		if interaction.id == option_id:
			return str(interaction.label)
	return option_id

## A generated person's life up to today: birth, each realm reached, death.
static func _life(session, person_id: String) -> Array[String]:
	var life: Dictionary = session.life_by_id(person_id)
	var today := int(session.world.day)
	var birth := int(life.birth)
	var result: Array[String] = ["生于" + _year_text(birth)]
	for step: Array in session.People.milestones(session, person_id):
		result.append(_year_text(int(step[0])) + str(session.content.realm(int(step[1])).name))
	if int(life.death) <= today:
		result.append("%s故去，享年 %d 岁" % [_year_text(int(life.death)), Calendar.age_years(birth, int(life.death))])
	return result

## A year in the era, or before it (generated people can be born before 历元 1 年).
static func _year_text(day: int) -> String:
	if day >= 0:
		return "%s %d 年" % [Calendar.ERA, Calendar.year(day)]
	return "%s前 %d 年" % [Calendar.ERA, 1 + (-day - 1) / Calendar.DAYS_PER_YEAR]

## What was just said: the person's face and name beside their words.
static func _dialogue_box(ui, person_id: String, person: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", ui.style(Color("#18302f"), ui.GOLD, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	row.add_child(portrait(ui, person_id, person, Vector2(64, 80)))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(ui.label(person.name, 17, ui.GOLD))
	var speaker: String = person.name + "："
	var delay := 0.0
	for index: int in range(ui.dialogue.lines.size()):
		var line: Label = ui.paragraph(str(ui.dialogue.lines[index]).trim_prefix(speaker), ui.INK)
		words.add_child(line)
		delay = ui.type_out(line, "dialogue|%d|%d" % [int(ui.dialogue.get("mark", 0)), index], delay)
	return box

static func portrait(ui, person_id: String, person: Dictionary, size: Vector2 = Vector2(120, 150)) -> Control:
	var local_path := _local_portrait(ui, person_id)
	var texture: Texture2D = ArtLibrary.local_texture(local_path)
	var preferred := ArtLibrary.preferred_portrait_path(person_id)
	if not preferred.is_empty() and (texture == null or ArtLibrary.placeholder_portrait(person_id, local_path)):
		var painted := ArtLibrary.texture(preferred)
		if painted != null:
			texture = painted
	if texture == null:
		texture = ArtLibrary.texture(ArtLibrary.portrait_path(person_id))
	if texture != null:
		var image := TextureRect.new()
		image.texture = texture
		image.custom_minimum_size = size
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if person_id.begins_with("g:"):
			image.material = ArtLibrary.robe(person_id, person, local_path)
		return image
	# Placeholder: an ink seal with the person's first character until portrait art exists.
	var seal := PanelContainer.new()
	seal.custom_minimum_size = size
	seal.add_theme_stylebox_override("panel", Hud.seal_style())
	var initial: Label = ui.label(str(person.name).left(1), int(round(size.y * 56.0 / 150.0)), Hud.SEAL_INK)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(initial)
	return seal

## A person's image from the local pack: their own file first, then their assigned pool image.
static func _local_portrait(ui, person_id: String) -> String:
	var session = ui.session
	var root: String = ui.portrait_root
	var own := ArtLibrary.find_image(root.path_join(person_id.replace(":", "_")))
	if not own.is_empty() or not person_id.begins_with("g:"):
		return own
	var index := ArtLibrary.pool_index(root)
	var key := "%d:%s" % [int(session.world.get("seed", 0)), str(ArtLibrary.pool_mark(root))]
	if key != ui._pool_key:
		ui._pool_key = key
		ui._pool_assignments = {}
	if not ui._pool_assignments.has(person_id):
		ui._pool_assignments[person_id] = ArtLibrary.pick_portrait(person_id, session.person(person_id), int(session.world.get("seed", 0)), index)
	return str(ui._pool_assignments[person_id])

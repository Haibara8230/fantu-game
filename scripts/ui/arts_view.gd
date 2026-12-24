extends RefCounted
## The panel's 神通 and 功法 pages, after Mi Chang Sheng: what is in use on the left (the active arts
## with their keys, the 心法 in their slots), everything learned on the right, filtered by element.
## A learned art is put into use, or taken out, by pressing it.
const Settings = preload("res://scripts/ui/settings.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")

## Where the 心法 sit: the 主修 at the 丹田, those beside it by the brow, on a figure in meditation with
## the 真气 going round between them in the colour of its element.
class Meridians extends Control:
	const FIGURE := preload("res://assets/art/actors/hero_meditate.png")
	const FIELD := Vector2(0.52, 0.60)
	const BROW := Vector2(0.52, 0.16)
	var colours: Array[Color] = []
	var phase := 0.0

	func _process(delta: float) -> void:
		if not colours.is_empty() and is_visible_in_tree():
			phase = fmod(phase + delta * 0.16, 1.0)
			queue_redraw()

	## Where the cell of a slot goes, its top left corner.
	func seat(index: int, cell: Vector2) -> Vector2:
		if index == 0:
			return Vector2(size.x * FIELD.x - cell.x * 0.5, size.y * FIELD.y - cell.y * 0.42)
		return Vector2(size.x - cell.x - 6.0, 8.0 + (index - 1) * (cell.y + 8.0))

	func _draw() -> void:
		var side := minf(size.x, size.y)
		var corner := Vector2((size.x - side) * 0.5, 0)
		var field := size * FIELD
		var brow := corner + Vector2(side, side) * BROW
		var tone := colours[0] if not colours.is_empty() else Color("#7f9a94")
		for ring: int in 3:
			draw_arc(field, side * (0.30 + ring * 0.085), 0.0, TAU, 80, Color(tone, 0.26 - ring * 0.07), 1.6, true)
		draw_texture_rect(FIGURE, Rect2(corner, Vector2(side, side)), false, Color(1, 1, 1, 0.92 if not colours.is_empty() else 0.62))
		if colours.is_empty():
			return
		# Up the back and down the front: the lesser round.
		var round := PackedVector2Array()
		for step: int in 49:
			var turn := TAU * step / 48.0
			round.append(brow.lerp(field, 0.5) + Vector2(sin(turn) * side * 0.085, -cos(turn) * (field.y - brow.y) * 0.5))
		draw_polyline(round, Color(tone, 0.5), 2.4, true)
		for bead: int in 4:
			var place := fmod(phase + bead * 0.25, 1.0) * 48.0
			var at := round[int(place)].lerp(round[mini(48, int(place) + 1)], fmod(place, 1.0))
			draw_circle(at, 6.0, Color(tone, 0.28))
			draw_circle(at, 3.0, tone.lightened(0.35))
		for index: int in range(1, colours.size()):
			var to := seat(index, Vector2(84, 81)) + Vector2(0, 40)
			draw_line(brow + Vector2(12, 0), to, Color(colours[index], 0.7), 2.0, true)
			draw_circle(brow + Vector2(12, 0), 3.0, colours[index])

static func render_arts(ui) -> void:
	var session = ui.session
	var extra: Dictionary = session.bonuses()
	var elements: Array[String] = []
	for element: String in extra.element_damage:
		var element_name: String = "全属性" if element == "*" else session.content.technique_data.elements[element].name
		elements.append("%s +%d%%" % [element_name, int(round(float(extra.element_damage[element]) * 100.0))])
	ui.center.add_child(ui.paragraph("攻击加成 +%d · 受伤 -%d%%%s" % [session.attack_bonus(), int(round(session.defense() * 100.0)), " · " + "，".join(elements) if not elements.is_empty() else ""], ui.INK))
	_page(ui, "art", "主动神通", session.player.arts, int(session.content.rules.art_slots), true)

static func render_methods(ui) -> void:
	var session = ui.session
	ui.center.add_child(ui.paragraph("心法常驻运转：修炼速度 ×%.2f。" % session.cultivation_speed(), ui.INK))
	_page(ui, "method", "心法", session.player.methods, int(session.content.rules.method_slots), false)

## Slots on the left, the learned arts of this kind on the right.
static func _page(ui, slot_kind: String, title: String, in_use: Array, limit: int, keyed: bool) -> void:
	var session = ui.session
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	ui.center.add_child(columns)
	var slots := VBoxContainer.new()
	slots.custom_minimum_size.x = 330
	slots.add_theme_constant_override("separation", 8)
	columns.add_child(slots)
	slots.add_child(ui.label("%s  %d / %d" % [title, in_use.size(), limit], 18, ui.GOLD))
	ui.arts_slot = clampi(ui.arts_slot, 0, limit - 1)
	var selected_slot: int = ui.arts_slot
	var slot_grid := GridContainer.new()
	slot_grid.columns = 5 if keyed else 3
	slot_grid.add_theme_constant_override("h_separation", 7)
	slot_grid.add_theme_constant_override("v_separation", 7)
	var body: Meridians = null
	if keyed:
		slots.add_child(slot_grid)
	else:
		body = Meridians.new()
		body.custom_minimum_size = Vector2(330, 300)
		body.size = body.custom_minimum_size
		for id: Variant in in_use:
			body.colours.append(Color(str(session.content.element_info(str(session.held_technique(str(id)).get("element", ""))).get("color", "#cfd8d3"))))
		slots.add_child(body)
	for index: int in limit:
		var key_text := ("[%s]" % Settings.key_name(ui, "skill_%d" % (index + 1))) if keyed else "主修" if index == 0 else "辅修%d" % index
		var id: String = in_use[index] if index < in_use.size() else ""
		var t: Dictionary = session.held_technique(id)
		var cell: Button = ui.button("", func() -> void: ui.arts_slot = index; ui.render(), "空槽" if t.is_empty() else str(t.name) + "\n" + str(t.description))
		var wide := 59.0 if body == null else 84.0
		cell.custom_minimum_size = Vector2(wide, 81)
		cell.name = "LoadoutSlot%d" % (index + 1)
		cell.disabled = not session.battle.is_empty()
		if index == selected_slot:
			ui.tint(cell, ui.GOLD)
		if body == null:
			slot_grid.add_child(cell)
		else:
			cell.size = cell.custom_minimum_size
			cell.position = body.seat(index, cell.size)
			body.add_child(cell)
		if not t.is_empty():
			var picture := _technique_picture(t, 43)
			picture.position = Vector2((wide - 43.0) * 0.5, 15)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(picture)
		var key: Label = ui.label(key_text, 12, ui.GOLD)
		key.position = Vector2(4, 0)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(key)
		var caption: Label = ui.label(str(t.get("name", "空")), 12, ui.GOLD if index == selected_slot else ui.INK)
		caption.position = Vector2(1, 59)
		caption.size = Vector2(wide - 2.0, 20)
		caption.clip_text = true
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(caption)
	# What is chosen is told under the slots, or for the 心法 beside the figure.
	var about: VBoxContainer = slots
	if body != null:
		about = VBoxContainer.new()
		about.add_theme_constant_override("separation", 8)
	var selected_id: String = in_use[selected_slot] if selected_slot < in_use.size() else ""
	if selected_id.is_empty():
		about.add_child(ui.paragraph("已选择空槽 · 从右侧选择一门功法放入。"))
	else:
		var selected: Dictionary = session.held_technique(selected_id)
		about.add_child(ui.label(str(selected.name), 20, ui.grade_color(selected)))
		about.add_child(ui.paragraph(session.Layers.progress_text(session, selected_id), ui.GOLD))
		about.add_child(ui.paragraph(str(selected.description), ui.INK))
		# 主修 and 辅修 (loadout.gd): what the first 心法 slot gives that the others do not.
		if slot_kind == "method":
			if selected_slot == 0:
				about.add_child(ui.paragraph("主修：修炼速度与闭关收益只算主修，另按品阶加修炼速度；闭关每月对%s道积下约 %d 点感悟，须感悟吸收。" % [session.content.dao_data.paths[session.Loadout.main_path(session)], session.Loadout.main_thoughts(session)], ui.GOLD))
			else:
				about.add_child(ui.paragraph("辅修：只提供斗法与其余被动，不计修炼速度与闭关收益。", ui.MUTED))
				var main: Button = ui.button("设为主修", func() -> void: ui.run(func() -> String: return session.make_main(selected_id)), "移到第一格，作为主修")
				main.disabled = not session.battle.is_empty()
				about.add_child(main)
		var stop: Button = ui.button("停下", func() -> void: ui.run(func() -> String: return session.unequip_technique(selected_id)), "移出当前选中栏位")
		stop.disabled = not session.battle.is_empty()
		about.add_child(stop)
	var library := VBoxContainer.new()
	library.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	library.add_theme_constant_override("separation", 8)
	columns.add_child(library)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	library.add_child(filters)
	var choices: Array = [["all", "全部"]]
	for element: String in session.content.technique_data.elements:
		choices.append([element, session.content.technique_data.elements[element].name])
	for pair: Array in choices:
		var element_id: String = pair[0]
		var tab: Button = ui.button(pair[1], func() -> void: ui.set_arts_filter(element_id))
		ui.mark_chosen(tab, ui.arts_filter == element_id)
		tab.custom_minimum_size = Vector2(48, 34)
		filters.add_child(tab)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	library.add_child(grid)
	var shown := 0
	for technique_id: String in session.player.learned:
		var t: Dictionary = session.held_technique(technique_id)
		if t.slot != slot_kind or (ui.arts_filter != "all" and t.element != ui.arts_filter):
			continue
		shown += 1
		var active: bool = technique_id in in_use
		var card: Button = ui.button("%s%s\n%s · %s · 第 %d / %d 层" % [t.name, "（运转中）" if active else "", t.tier_name, session.content.element_info(str(t.element)).get("name", ""), int(t.layer), int(t.layers)], func() -> void:
			if active:
				ui.arts_slot = in_use.find(technique_id)
				ui.render()
			else:
				if selected_id.is_empty():
					ui.arts_slot = in_use.size()
				ui.run(func() -> String: return session.equip_technique(technique_id, selected_id)), t.description + ("\n点击查看所在栏位" if active else "\n放入选中槽位；该槽有功法时直接替换。"))
		ui.tint(card, ui.grade_color(t))
		ui.with_icon(card, ArtLibrary.technique_icon(t), 40)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = 56
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.disabled = not session.battle.is_empty()
		grid.add_child(card)
	if shown == 0:
		library.add_child(ui.paragraph("还没有心法。学成一门放进丹田，修炼便快上一截；宗门传功堂、坊市与拍卖的玉简、交情深的人都能教。" if slot_kind == "method" and ui.arts_filter == "all" else "没有此类已学的功法。"))
	if about != slots:
		library.add_child(HSeparator.new())
		library.add_child(about)
	# Layers are studied in seclusion, on the retreat scroll's 领悟 page (retreat_view.gd).
	library.add_child(ui.paragraph("功法层数在静室或洞府参悟：打开「闭关修炼」，在「领悟」页进行。斗法施展与闭关运转也会积累熟练。"))

## A technique's composed icon (art_library.gd technique_icon) at `side` pixels square.
static func _technique_picture(t: Dictionary, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = ArtLibrary.technique_icon(t)
	rect.custom_minimum_size = Vector2(side, side)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return rect

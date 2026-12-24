extends RefCounted
## The panel's 行囊, after Mi Chang Sheng: what is worn on the left (the three equipment slots and what
## they add), everything carried on the right, filtered by category, each with what can be done with it.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")

const COLUMNS := 10
const CELL := 62.0
const LEAST_ROWS := 4
const MOST_ROWS := 4

static func render(ui) -> void:
	var session = ui.session
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	ui.center.add_child(columns)
	var worn := VBoxContainer.new()
	worn.custom_minimum_size.x = 292
	worn.add_theme_constant_override("separation", 6)
	columns.add_child(worn)
	worn.add_child(_hero(Vector2(292, 216)))
	var medicines: Array = session.Prebattle.pending(session)
	if not medicines.is_empty():
		var prepared: Label = ui.paragraph("战前药力 · " + "、".join(medicines.map(func(id: String) -> String: return session.content.item(id).name)) + "\n下一场斗法生效", ui.GOLD)
		prepared.mouse_filter = Control.MOUSE_FILTER_PASS
		prepared.tooltip_text = "\n".join(medicines.map(func(id: String) -> String: return session.Prebattle.describe(session, id)))
		worn.add_child(prepared)
	for slot: String in session.content.equipment_data.slots:
		var item_id: String = str(session.player.equipment.get(slot, ""))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		worn.add_child(row)
		var slot_label: Label = ui.label(session.content.equipment_data.slots[slot], 15, ui.MUTED)
		slot_label.custom_minimum_size.x = 36
		row.add_child(slot_label)
		if item_id.is_empty():
			row.add_child(_frame(ui, null, 40))
			row.add_child(ui.label("未佩戴", 15, ui.MUTED))
			continue
		var gear: Dictionary = session.gear_item(item_id)
		var worn_icon: Texture2D = ArtLibrary.gear_icon(gear)
		row.add_child(_frame(ui, worn_icon if worn_icon != null else ui.grade_icon(gear), 40))
		var name: Label = ui.label(gear.name, 15, ui.grade_color(gear))
		name.tooltip_text = (gear.description + "\n" + session.Gear.refine_text(gear) + "\n" + session.Arsenal.mastery_text(session.content, gear, int(session.player.realm))).strip_edges()
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var refine := _refine_button(ui, item_id, slot)
		if refine != null:
			row.add_child(refine)
		row.add_child(ui.button("取下", func() -> void: ui.run(func() -> String: return session.unequip_slot(slot))))
	worn.add_child(ui.paragraph("攻击加成 +%d · 受伤 -%d%% · 修炼 ×%.2f" % [session.attack_bonus(), int(round(session.defense() * 100.0)), session.cultivation_speed()], ui.INK))
	worn.add_child(ui.label("灵石  %d" % int(session.player.stones), 17, ui.GOLD))

	var carried := VBoxContainer.new()
	carried.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carried.add_theme_constant_override("separation", 8)
	columns.add_child(carried)
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	carried.add_child(filters)
	var present := {}
	for item_id: String in session.player.items:
		present[str(session.content.item(item_id).get("category", ""))] = true
	# Refined 宝物 are instances of their own (gear.gd), listed apart from the stacks.
	var instances: Array[String] = session.Gear.carried(session)
	if not instances.is_empty():
		present["equipment"] = true
	var choices: Array = [["all", "全部"]]
	for category: String in session.content.ITEM_CATEGORIES:
		if present.has(category):
			choices.append([category, session.content.ITEM_CATEGORIES[category]])
	for pair: Array in choices:
		var category_id: String = pair[0]
		var tab: Button = ui.button(pair[1], func() -> void: ui.set_bag_filter(category_id))
		ui.mark_chosen(tab, ui.bag_filter == category_id)
		tab.custom_minimum_size = Vector2(52, 32)
		tab.add_theme_font_size_override("font_size", 15)
		filters.add_child(tab)
	if session.player.items.is_empty() and instances.is_empty():
		carried.add_child(_empties(ui, _cells(), COLUMNS * LEAST_ROWS))
		carried.add_child(ui.paragraph("行囊空空如也。", ui.MUTED))
		return
	var ids: Array = session.player.items.keys().filter(func(item_id: String) -> bool: return ui.bag_filter == "all" or session.content.item(item_id).get("category", "") == ui.bag_filter)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ca: String = session.content.item(a).get("category", "")
		var cb: String = session.content.item(b).get("category", "")
		return ca < cb or (ca == cb and a < b))
	if ui.bag_filter in ["all", "equipment"]:
		ids = instances + ids
	_item_grid(ui, carried, ids)

static func _item_grid(ui, parent: VBoxContainer, ids: Array) -> void:
	var session = ui.session
	if ids.is_empty():
		parent.add_child(ui.paragraph("这一类暂时没有物品。"))
		return
	if not ui.bag_selected in ids:
		ui.bag_selected = str(ids[0])
	var grid := _cells()
	var rows := maxi(LEAST_ROWS, ceili(float(ids.size()) / COLUMNS))
	if rows > MOST_ROWS:
		# A full bag scrolls by itself, so that what is chosen stays in sight below it.
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = MOST_ROWS * (CELL + 6.0) - 6.0
		parent.add_child(scroll)
		scroll.add_child(grid)
	else:
		parent.add_child(grid)
	for id: String in ids:
		var item: Dictionary = session.gear_item(id) if session.Gear.is_instance(id) else session.content.item(id)
		var cell: Button = ui.button("", func() -> void: ui.bag_selected = id; ui.render(), str(item.name) + "\n" + str(item.description))
		cell.custom_minimum_size = Vector2(CELL, CELL)
		cell.name = "BagCell_" + id.validate_node_name()
		cell.add_theme_stylebox_override("normal", _cell_style(ui, id == ui.bag_selected))
		grid.add_child(cell)
		var texture: Texture2D = ArtLibrary.item_icon(session.content, item)
		if texture != null:
			var picture := _icon(texture, CELL - 14)
			picture.position = Vector2(7, 7)
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(picture)
		if session.item_count(id) < 2:
			continue
		var count: Label = ui.label(str(session.item_count(id)), 14, Color("#fff3cf"))
		count.add_theme_color_override("font_outline_color", Color("#1a2322"))
		count.add_theme_constant_override("outline_size", 5)
		count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN
		count.offset_right = -5.0
		count.offset_bottom = -1.0
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(count)
	_empties(ui, grid, rows * COLUMNS - ids.size())
	_item_row(ui, parent, ui.bag_selected)

static func _cells() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	return grid

## The bag's empty places.
static func _empties(ui, grid: GridContainer, count: int) -> GridContainer:
	for index: int in count:
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(CELL, CELL)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.add_theme_stylebox_override("panel", ui.style(Color(0.02, 0.07, 0.08, 0.42), Color("#2d4a49"), 0))
		grid.add_child(empty)
	return grid

static func _cell_style(ui, chosen: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = ui.style(Color(0.22, 0.2, 0.12, 0.9) if chosen else Color(0.04, 0.12, 0.13, 0.9), ui.GOLD if chosen else Color("#4c716d"), 0)
	box.set_border_width_all(2 if chosen else 1)
	return box

## A picture in a small frame; the frame alone when there is none.
static func _frame(ui, picture: Texture2D, side: float) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(side, side)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", ui.style(Color(0.02, 0.07, 0.08, 0.5), Color("#4c716d"), 2))
	if picture != null:
		frame.add_child(_icon(picture, side - 4))
	return frame

## The player standing, over the pieces worn.
static func _hero(room: Vector2) -> Control:
	var figure := TextureRect.new()
	figure.custom_minimum_size = room
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var frame: Dictionary = ArtLibrary.actor_frame("hero", "idle")
	if not frame.is_empty():
		var atlas := AtlasTexture.new()
		atlas.atlas = frame.texture
		atlas.region = frame.region
		figure.texture = atlas
		figure.flip_h = not bool(frame.faces_right)
	return figure

static func _item_row(ui, parent: VBoxContainer, item_id: String) -> void:
	var session = ui.session
	var item: Dictionary = session.gear_item(item_id) if session.Gear.is_instance(item_id) else session.content.item(item_id)
	# A card under the grid: the picture, the words, and at the right what can be done with it.
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ui.style(Color(0.02, 0.08, 0.09, 0.55), Color("#41615e"), 12))
	parent.add_child(card)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	card.add_child(body)
	var shown := VBoxContainer.new()
	body.add_child(shown)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	body.add_child(words)
	var row := VBoxContainer.new()
	row.custom_minimum_size.x = 150
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	# The item's picture (art_library.gd item_icon): painted art, or the composed icon of a 宝物 or 玉简,
	# whose frame tells the grade; without one, the grade's badge. A holder of fixed width keeps the names
	# in line whether there is a picture or not.
	var icon_holder := CenterContainer.new()
	icon_holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	shown.add_child(icon_holder)
	var picture: Texture2D = ArtLibrary.item_icon(session.content, item)
	if picture != null:
		icon_holder.custom_minimum_size = Vector2(64, 64)
		icon_holder.add_child(_icon(picture, 64))
	else:
		# One line high, so the badge sits beside the name.
		icon_holder.custom_minimum_size = Vector2(44, 26)
		icon_holder.add_child(ArtLibrary.icon_rect("grades/grade_%d" % session.content.rarity_of(item), 18))
	var name_label: Label = ui.label(item.name if item.has("instance") else "%s ×%d" % [item.name, session.item_count(item_id)], 18, ui.grade_color(item))
	name_label.custom_minimum_size.x = 200
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.tooltip_text = name_label.text
	words.add_child(name_label)
	var mastery: String = session.Arsenal.mastery_text(session.content, item, int(session.player.realm)) if item.get("category", "") == "equipment" else ""
	var elixir: String = session.Elixirs.status_text(session, item_id) if item.has("elixir") else ""
	if item.get("category", "") == "herb":
		elixir = session.Alchemy.herb_text(session, item_id)
	var details := "\n".join([item.description, elixir, session.Gear.refine_text(item), mastery].filter(func(line: String) -> bool: return not line.is_empty()))
	var text: Label = ui.paragraph(details, ui.INK)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(text)
	# What wearing it would change, apart from what it is.
	var change := comparison_text(session, item_id)
	if not change.is_empty():
		words.add_child(ui.paragraph(change, ui.GOLD))
	if item.has("use"):
		var reason: String = session.use_block(item_id)
		var use_button: Button = ui.button("研读" if item.get("category", "") == "recipe" else "服用", func() -> void: ui.run(func() -> String: return session.use_item(item_id)), reason)
		use_button.disabled = not reason.is_empty()
		row.add_child(use_button)
	if item.get("category", "") == "manual":
		# 玉简 are studied in seclusion, on the retreat scroll's 领悟 page (retreat_view.gd).
		var block: String = session.learn_block(item.teaches)
		row.add_child(ui.label("已习得" if item.teaches in session.player.learned else "回静室领悟 · %d 日" % session.study_days(session.content.technique(item.teaches)), 14, ui.MUTED if not block.is_empty() else ui.INK))
	if item.get("category", "") == "equipment":
		var usable: bool = session.Arsenal.wielded(session.content, item, int(session.player.realm)).usable
		var wear: Button = ui.button("装备", func() -> void: ui.run(func() -> String: return session.equip_item(item_id)), "换上这件宝物" if usable else mastery)
		wear.disabled = not usable
		row.add_child(wear)
		var refine := _refine_button(ui, item_id, "")
		if refine != null:
			row.add_child(refine)
	var price: int = session.sell_price(item_id)
	if price > 0:
		row.add_child(ui.button("出售 · %d" % price, func() -> void: ui.run(func() -> String: return session.sell(item_id, 1), false), "在此地出售一件"))

	# Wrapped manual descriptions must not stretch the buttons or centre the item name vertically.
	for child: Control in row.get_children() + words.get_children():
		child.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

## 祭炼 for a piece worn short of its realm (gear.gd), its days and stones shown before it is pressed;
## null for a piece already wielded fully or far beyond reach.
static func _refine_button(ui, item_id: String, slot: String) -> Button:
	var session = ui.session
	var piece: Dictionary = session.gear_item(item_id)
	var held: Dictionary = session.Arsenal.wielded(session.content, piece, int(session.player.realm))
	if piece.is_empty() or int(held.short) == 0 or not bool(held.usable):
		return null
	var cost: Dictionary = session.Gear.refine_cost(session, piece)
	var reason: String = session.refine_block(item_id, slot)
	var tip := "祭炼一次：耗 %d 日、灵石 %d，驾驭 +%d%%，至多 %d%%。契合随主人，转手即失。" % [int(cost.days), int(cost.stones), int(round(float(session.content.equipment_data.refine.step) * 100.0)), int(round(float(held.limit) * 100.0))]
	var button: Button = ui.button("祭炼 · %d 日" % int(cost.days), func() -> void: ui.run(func() -> String: return session.refine_gear(item_id, slot)), tip if reason.is_empty() else reason)
	button.disabled = not reason.is_empty()
	return button

static func comparison_text(session, item_id: String) -> String:
	var names := {"attack":"攻击", "max_hp":"气血上限", "max_qi":"灵力上限", "defense":"减伤", "cultivation":"修炼速度", "orb_cap":"灵气上限", "orb_first":"开局灵气"}
	var changes: Dictionary = session.Loadout.equipment_comparison(session, item_id)
	var lines: Array[String] = []
	for key: String in changes:
		var percentage := key in ["defense", "cultivation"]
		var amount := float(changes[key]) * (100.0 if percentage else 1.0)
		lines.append("%s %+d%s" % [names[key], int(round(amount)), "%" if percentage else ""])
	return "换上后：" + "、".join(lines) if not lines.is_empty() else ""

## An item's picture at `side` pixels square, smoothed as it shrinks.
static func _icon(picture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = picture
	rect.custom_minimum_size = Vector2(side, side)
	rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return rect

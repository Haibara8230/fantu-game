extends RefCounted
## The trading table, after Mi Chang Sheng: what you carry that this place buys on the left, what you
## lay out to sell and to buy in the middle with the stones it comes to, the shop's goods on the right.
## Nothing changes hands until 确定, which sells and buys through the shop's own actions. With a person
## (`trade.npc`, rapport.gd) the table deals with what they carry instead.

const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
## How high the goods stand, in the 720 design.
const ROOM := 438.0

static func render(ui) -> void:
	if ui.trade.has("npc"):
		render_npc(ui)
		return
	var session = ui.session
	var center: VBoxContainer = ui.center
	var location: String = session.content.locations[session.player.location].name
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	center.add_child(columns)
	var mine := _column(ui, columns, "行囊 · 灵石 %d" % int(session.player.stones))
	var table := _table(columns)
	var shop := _column(ui, columns, location + " · 店家")

	var reserved: Dictionary = session.Inventory.reserved(session)
	# What the place can still pay out for goods this month (market.gd).
	var purse_left: int = session.Market.purse_left(session)
	if purse_left >= 0 and session.available_here("sell"):
		mine.get_meta("frame").get_child(0).text += "    此地本月还收 %d" % purse_left
	var sellable := 0
	# Refined 宝物 are offered one by one (gear.gd); 全部摆上 leaves them out.
	for item_id: String in session.player.items.keys() + session.Gear.carried(session):
		var price: int = session.sell_price(item_id)
		var left: int = session.item_count(item_id) - int(ui.trade.sell.get(item_id, 0))
		if price <= 0:
			continue
		sellable += 1
		var item: Dictionary = _item(session, item_id)
		if item.has("instance"):
			item.description = "%s\n%s" % [item.description, session.Gear.refine_text(item)]
		# Herbs follow the market (inventory.gd market_factor): this month's rate against the usual.
		var rate: float = session.Inventory.market_factor(session, item_id)
		var trend := ""
		if rate >= 1.05:
			trend = " ↑"
		elif rate <= 0.95:
			trend = " ↓"
		var held_for_delivery := int(reserved.get(item_id, 0))
		var tip := str(item.description) + ("
本月行情：收价为常价的 %d%%（各月有涨落，同一种卖得多了会压价，过些日子回升）" % int(round(rate * 100.0)) if not is_equal_approx(rate, 1.0) else "")
		# Where it comes from and what that does here (market.gd).
		var origin: String = session.Market.origin_text(session, session.Gear.type_of(session, item_id))
		if not origin.is_empty():
			tip += "\n" + origin
		# A place short of it (inventory.gd demand) pays a premium until the shortage is filled.
		var shortage: Dictionary = session.Inventory.demand_entry(session, item_id)
		if not shortage.is_empty():
			var premium: float = session.Inventory.demand_factor(session, item_id)
			if premium > 1.01:
				trend = " ↑"
				tip += "
%s：眼下收价为常价的 %d%%，卖得越多越不缺，约 %d 日缺回来。" % [shortage.text, int(round(premium * 100.0)), int(shortage.days)]
		if held_for_delivery > 0:
			tip += "\n交付预留 ×%d：委托或差事要交的。" % mini(held_for_delivery, session.item_count(item_id))
		var offer := _tile(ui, mine, item, "%s ×%d\n售 %d%s%s" % [item.name, left, price, trend, "  留 %d" % mini(held_for_delivery, session.item_count(item_id)) if held_for_delivery > 0 else ""], func() -> void: ui.stage_sale(item_id), tip)
		offer.disabled = left <= 0
	if sellable == 0:
		_foot(mine).add_child(ui.paragraph("此地不收你行囊里的东西。" if session.available_here("sell") else "这里只卖不收。"))
	else:
		_foot(mine).add_child(ui.button("全部摆上", func() -> void:
			var keep: Dictionary = session.Inventory.reserved(session)
			for item_id: String in session.player.items.keys():
				var count: int = session.item_count(item_id) - int(keep.get(item_id, 0))
				if session.sell_price(item_id) > 0 and count > 0:
					ui.trade.sell[item_id] = count
			ui.render(), "把这里收购的东西全部摆上台面（委托与差事要交的留着）"))

	var goods: Array = session.shop_goods()
	for good: Dictionary in goods:
		var bought: String = good.item
		var item: Dictionary = session.content.item(bought)
		var once := good.has("key")
		var made: String = session.Market.origin_text(session, bought, true)
		var pick := _tile(ui, shop, item, "%s\n%d 灵石" % [item.name, int(good.price)], func() -> void: ui.stage_purchase(bought), str(item.description) + ("\n" + made if not made.is_empty() else ""))
		pick.disabled = once and bought in ui.trade.buy
	if goods.is_empty():
		_foot(shop).add_child(ui.paragraph("这里只收不卖。"))

	var laid: Array = []
	var income := 0
	for item_id: String in ui.trade.sell:
		var count := int(ui.trade.sell[item_id])
		income += session.Inventory.sale_value(session, item_id, count)
		laid.append([_item(session, item_id), "%s ×%d" % [_item(session, item_id).name, count], func() -> void: ui.stage_sale(item_id, -1)])
	var wanted: Array = []
	var cost := 0
	for item_id: String in ui.trade.buy:
		cost += _price(goods, item_id)
		wanted.append([session.content.item(item_id), str(session.content.item(item_id).name), func() -> void: ui.stage_purchase(item_id, false)])
	_lay(ui, table, _keeper(session), laid, wanted, income - cost, [])

## The table with a person (rapport.gd): what they pay for what you carry on the left, their goods on
## the right; their purse caps what they buy this period. Goods are laid out by key, each one once.
static func render_npc(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var person_id := str(ui.trade.npc)
	var person: Dictionary = session.person(person_id)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	center.add_child(columns)
	var mine := _column(ui, columns, "行囊 · 灵石 %d" % int(session.player.stones))
	var table := _table(columns)
	var theirs := _column(ui, columns, "%s · 随身之物 · 余钱 %d" % [person.name, session.Rapport.purse_left(session, person_id)])
	var reserved: Dictionary = session.Inventory.reserved(session)
	var sellable := 0
	for item_id: String in session.player.items.keys():
		var price: int = session.Rapport.offer(session, person_id, item_id)
		var left: int = session.item_count(item_id) - int(ui.trade.sell.get(item_id, 0)) - int(reserved.get(item_id, 0))
		if price <= 0 or left <= 0:
			continue
		sellable += 1
		var item: Dictionary = _item(session, item_id)
		_tile(ui, mine, item, "%s ×%d\n售 %d" % [item.name, left, price], func() -> void: ui.stage_sale(item_id), str(item.get("description", "")))
	if sellable == 0:
		_foot(mine).add_child(ui.paragraph("没有此人肯收的东西。"))
	var goods: Array = session.Rapport.goods(session, person_id)
	for good: Dictionary in goods:
		var key := str(good.key)
		var item: Dictionary = session.content.item(str(good.item))
		var pick := _tile(ui, theirs, item, "%s\n%d 灵石" % [item.name, int(good.price)], func() -> void: ui.stage_purchase(key), str(item.get("description", "")))
		pick.disabled = key in ui.trade.buy
	if goods.is_empty():
		_foot(theirs).add_child(ui.paragraph("此人身上已没有可卖的东西，过些日子再来。"))
	var laid: Array = []
	var income := 0
	for item_id: String in ui.trade.sell:
		var count := int(ui.trade.sell[item_id])
		income += session.Rapport.offer(session, person_id, item_id) * count
		laid.append([_item(session, item_id), "%s ×%d" % [_item(session, item_id).name, count], func() -> void: ui.stage_sale(item_id, -1)])
	var wanted: Array = []
	var cost := 0
	for key: String in ui.trade.buy:
		for good: Dictionary in goods:
			if str(good.key) == key:
				cost += int(good.price)
				wanted.append([session.content.item(str(good.item)), str(session.content.item(str(good.item)).name), func() -> void: ui.stage_purchase(key, false)])
	var refusals: Array = []
	if income > int(session.Rapport.purse_left(session, person_id)):
		refusals.append("此人这阵子只剩 %d 灵石，收不下这么多。" % session.Rapport.purse_left(session, person_id))
	_lay(ui, table, person_id, laid, wanted, income - cost, refusals)

## Who keeps the shop here (data/art.json shop_keepers), while they are there to keep it; or "".
static func _keeper(session) -> String:
	var keeper := ArtLibrary.shop_keeper(str(session.player.location))
	return keeper if not keeper.is_empty() and session.npc_location(keeper) == str(session.player.location) else ""

## The table between the two: who stands behind it, what is laid out either way, what it comes to.
static func _lay(ui, table: VBoxContainer, keeper: String, laid: Array, wanted: Array, net: int, refusals: Array) -> void:
	var session = ui.session
	if not keeper.is_empty():
		var picture: Control = PeopleView.portrait(ui, keeper, session.person(keeper), Vector2(104, 118))
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.clip_contents = true
		table.add_child(picture)
		var name: Label = ui.label(str(session.person(keeper).name), 16, ui.GOLD)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		table.add_child(name)
	var tray := PanelContainer.new()
	tray.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tray.add_theme_stylebox_override("panel", UiSkin.paper(false, 10.0))
	table.add_child(tray)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray.add_child(scroll)
	var things := VBoxContainer.new()
	things.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	things.add_theme_constant_override("separation", 4)
	scroll.add_child(things)
	if laid.is_empty() and wanted.is_empty():
		things.add_child(ui.paragraph("台面还空着。\n\n点左边的东西拿出来卖，点右边的东西买下；再点一下台面上的，就收回去。", UiSkin.PAPER_INK))
	for part: Array in [["卖 出", laid], ["买 入", wanted]]:
		if part[1].is_empty():
			continue
		things.add_child(ui.label(part[0], 15, UiSkin.PAPER_TITLE))
		for entry: Array in part[1]:
			var piece: Button = ui.button(entry[1], entry[2], "收回一件")
			piece.custom_minimum_size.y = 34
			piece.alignment = HORIZONTAL_ALIGNMENT_LEFT
			piece.clip_text = true
			_set_icon(ui, piece, entry[0])
			things.add_child(piece)
	var sum: Label = ui.label("灵石  %+d" % net, 22, ui.GOLD if net >= 0 else Color("#e39a82"))
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table.add_child(sum)
	var refused := refusals.duplicate()
	if int(session.player.stones) + net < 0:
		refused.append("灵石不够。")
	for reason: String in refused:
		table.add_child(ui.paragraph(reason, Color("#e39a82")))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	table.add_child(actions)
	var confirm: Button = ui.button("确定", ui.confirm_trade, "成交")
	confirm.disabled = not refused.is_empty() or (laid.is_empty() and wanted.is_empty())
	for pair: Array in [[confirm, 2.0], [ui.button("返回", ui.close_overlay), 1.0]]:
		pair[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair[0].size_flags_stretch_ratio = pair[1]
		actions.add_child(pair[0])

## The middle column, narrower than the goods on either side.
static func _table(parent: HBoxContainer) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(236, ROOM)
	column.add_theme_constant_override("separation", 6)
	parent.add_child(column)
	return column

## One side's goods: two tiles to a row under their heading, scrolling by themselves; `_foot` is the
## place under them.
static func _column(ui, parent: HBoxContainer, title: String) -> GridContainer:
	var frame := VBoxContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	frame.add_child(ui.label(title, 17, ui.GOLD))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, ROOM - 78.0)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.set_meta("frame", frame)
	scroll.add_child(grid)
	return grid

static func _foot(grid: GridContainer) -> VBoxContainer:
	return grid.get_meta("frame")

## A good on its tile: the picture, the name over the price.
static func _tile(ui, grid: GridContainer, item: Dictionary, words: String, pressed: Callable, tip: String) -> Button:
	# The picture already says it is a 玉简; a long name is written smaller rather than cut off.
	words = words.replace("》玉简", "》").replace("》 ×1\n", "》\n")
	var tile: Button = ui.button(words, pressed, str(item.name) + "\n" + tip)
	tile.custom_minimum_size = Vector2(0, 58)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_font_size_override("font_size", 15 if words.get_slice("\n", 0).length() <= 6 else 13)
	tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tile.clip_text = true
	ui.tint(tile, ui.grade_color(item))
	_set_icon(ui, tile, item, 40)
	grid.add_child(tile)
	return tile

static func _price(goods: Array, item_id: String) -> int:
	for good: Dictionary in goods:
		if good.item == item_id:
			return int(good.price)
	return 0

## An item by its id, or a refined 宝物 by its instance id.
static func _item(session, item_id: String) -> Dictionary:
	return session.gear_item(item_id) if session.Gear.is_instance(item_id) else session.content.item(item_id)

## A good's own icon (a 宝物's or a 玉简's composed one) on its button, else its grade's badge.
static func _set_icon(ui, button: Button, item: Dictionary, side: int = 26) -> void:
	var picture: Texture2D = ui.ArtLibrary.item_icon(ui.session.content, item)
	if picture != null:
		ui.with_icon(button, picture, side)
	else:
		ui.with_icon(button, ui.grade_icon(item), 16)

extends RefCounted
## 宗门: the player's standing in the sect on the 人物 panel — rank, contribution and merit, what the
## next rank asks and gives, the stipend, the exchange and donations. The business itself is done at
## the 执事堂; elsewhere the page only shows it.
const Calendar = preload("res://scripts/core/calendar.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var p: Dictionary = session.player
	if not session.Sect.member(session):
		_wanderer(ui, center)
		return
	var rank: Dictionary = session.sect_rank()
	var at_hall: bool = session.available_here("sect")
	var own: Dictionary = session.Sect.own(session)
	var office: String = session.Sect.office_text(session)
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 26)
	center.add_child(page)
	# On the left the disciple's token and what goes with it; on the right what contribution buys.
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 430
	left.add_theme_constant_override("separation", 10)
	page.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	page.add_child(right)
	left.add_child(_token(ui, own, rank))
	_promotion(ui, left, at_hall)
	var due: Dictionary = session.stipend_due()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	var pay: Label = ui.label("月俸 %d 灵石，自动入账" % int(rank.stipend) if int(due.periods) < 1 else "待结月俸：%d 个月，共 %d 灵石" % [int(due.periods), int(due.stones)], 16)
	pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pay)
	var collect: Button = ui.button("领取月俸", func() -> void: ui.run(session.collect_stipend), "回%s一并领取" % own.office)
	collect.disabled = not at_hall or int(due.periods) < 1
	row.add_child(collect)
	_duties(ui, left)
	_bonds(ui, left)
	right.add_child(ui.label("宗门兑换　贡献 %d" % int(p.get("contribution", 0)), 22, ui.GOLD))
	if not at_hall:
		right.add_child(ui.paragraph("晋升、兑换与捐献，须到%s办理。" % office, Color("#e3c08a")))
	var grid := _grid(right)
	for good: Dictionary in session.sect_goods():
		var item: Dictionary = session.content.item(str(good.item))
		var key: String = good.key
		var reason: String = "须到%s兑换。" % own.office if not at_hall else str(good.block)
		_good(ui, grid, item, "%s\n%d 贡献 · 余 %d" % [item.get("name", good.item), int(good.price), int(good.left)], func() -> void: ui.run(func() -> String: return session.sect_exchange(key)), reason, str(item.get("description", "")))
	_donations(ui, right, at_hall)
	right.add_child(ui.paragraph("贡献来自%s的委托与巡视、师门差事、捐献、潜龙会与为宗门立下的大功；兑换花去的只是贡献，累计贡献只增不减，用来晋升。" % own.office))

## The disciple's token: a plaque of dark wood on its cord, the rank cut into it.
static func _token(ui, own: Dictionary, rank: Dictionary) -> Control:
	var session = ui.session
	var plate := PanelContainer.new()
	plate.name = "SectToken"
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#4a3226")
	box.border_color = Color("#c79a4b")
	box.set_border_width_all(3)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(18)
	box.content_margin_top = 30
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 5
	box.shadow_offset = Vector2(0, 3)
	plate.add_theme_stylebox_override("panel", box)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	plate.add_child(words)
	var name: Label = ui.label("%s · %s" % [own.name, rank.name], 28, Color("#f3d690"))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(name)
	var line: Label = ui.label("%s　%s　累计贡献 %d" % [str(session.player.name), session.Sect.tier_name(session, session.Sect.own_id(session)), int(session.player.get("merit", 0))], 16, Color("#dfc9a6"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(line)
	if int(rank.retreat) > 0:
		var gives: Label = ui.label("在宗门闭关修炼 +%d%%" % int(rank.retreat), 15, Color("#9fd0b4"))
		gives.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(gives)
	# The cord's hole and its knot, and the grain of the wood.
	plate.draw.connect(func() -> void:
		for index: int in 7:
			var y := 16.0 + index * plate.size.y / 7.0
			plate.draw_line(Vector2(8, y), Vector2(plate.size.x - 8, y + 5.0 * sin(index * 2.1)), Color(0.2, 0.12, 0.08, 0.35), 1.5, true)
		var hole := Vector2(plate.size.x * 0.5, 15)
		plate.draw_line(hole, hole + Vector2(-26, -26), Color("#a33b32"), 4.0, true)
		plate.draw_line(hole, hole + Vector2(26, -26), Color("#a33b32"), 4.0, true)
		plate.draw_circle(hole, 7.0, Color("#c79a4b"))
		plate.draw_circle(hole, 4.0, Color("#1b1411")))
	return plate

static func _grid(parent: Control) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	return grid

## One thing on the counter with its picture; what stands in the way of it shows on hovering.
static func _good(ui, grid: GridContainer, item: Dictionary, words: String, pressed: Callable, reason: String, tip: String) -> void:
	var tile: Button = ui.button(words, pressed, reason if not reason.is_empty() else tip)
	tile.custom_minimum_size = Vector2(0, 58)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_font_size_override("font_size", 15)
	tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tile.clip_text = true
	ui.tint(tile, ui.grade_color(item))
	var picture: Texture2D = ArtLibrary.item_icon(ui.session.content, item)
	ui.with_icon(tile, picture if picture != null else ui.grade_icon(item), 40 if picture != null else 16)
	tile.disabled = not reason.is_empty()
	# Out of reach is no reason to be hard to read: this is what one saves up for.
	tile.add_theme_color_override("font_disabled_color", ui.grade_color(item).lerp(Color("#6f827d"), 0.4))
	tile.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.72))
	grid.add_child(tile)

## A thin bar of how much of what is asked is there.
static func _bar(parent: Control, share: float) -> void:
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func() -> void:
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color("#0c1d20"))
		bar.draw_rect(Rect2(Vector2(1, 1), Vector2((bar.size.x - 2.0) * clampf(share, 0.0, 1.0), bar.size.y - 2.0)), Color("#62c4a4") if share >= 1.0 else Color("#d9a441"))
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color("#8a7340"), false, 1.0))
	parent.add_child(bar)

## The next rank: what it asks, what it gives, and the request for it.
static func _promotion(ui, center: VBoxContainer, at_hall: bool) -> void:
	var session = ui.session
	var next: Dictionary = session.next_sect_rank()
	if next.is_empty():
		center.add_child(ui.label("已是宗门眼下能给的最高身份。", 16, ui.MUTED))
		return
	var stage: Array = next.stage
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	var title: Label = ui.label("晋升%s" % next.name, 20, ui.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var merit := int(session.player.get("merit", 0))
	center.add_child(ui.label("%s累计贡献 %d / %d" % ["✓  " if merit >= int(next.merit) else "·  ", merit, int(next.merit)], 16, ui.INK))
	_bar(center, float(merit) / maxf(1.0, float(next.merit)))
	var high: bool = int(session.player.realm) > int(stage[0]) or (int(session.player.realm) == int(stage[0]) and int(session.player.stage) >= int(stage[1]))
	center.add_child(ui.label("%s修为至%s" % ["✓  " if high else "·  ", session.content.realm_title(int(stage[0]), int(stage[1]))], 16, ui.INK))
	center.add_child(ui.paragraph("晋升之后：月俸 %d，在宗门闭关 +%d%%" % [int(next.stipend), int(next.retreat)]))
	var reason: String = session.promotion_block()
	if reason.is_empty() and not at_hall:
		reason = "须到%s申请。" % session.Sect.own(session).office
	var go: Button = ui.button("申请晋升", func() -> void: ui.run(session.promote), reason if not reason.is_empty() else "条件已齐")
	go.disabled = not reason.is_empty()
	row.add_child(go)

## Herbs and materials in the 行囊 the sect takes, each offered up to what still counts this month.
static func _donations(ui, center: VBoxContainer, at_hall: bool) -> void:
	var session = ui.session
	var rule: Dictionary = session.content.sect_data.donation
	center.add_child(ui.label("捐献 · 本月尚可记贡献 %d" % session.donation_left(), 18, ui.GOLD))
	var grid := _grid(center)
	var any := false
	for item_id: String in session.player.items.keys():
		var item: Dictionary = session.content.item(item_id)
		if item.is_empty() or not str(item.get("category", "")) in rule.categories:
			continue
		any = true
		var each := float(item.price) * float(rule.rate)
		var count := mini(session.item_count(item_id), maxi(1, int(ceil(float(session.donation_left()) / maxf(0.01, each)))))
		var value: int = session.donation_value(item_id, count)
		var donated_id := item_id
		_good(ui, grid, item, "捐献%s×%d\n贡献 +%d" % [item.name, count, value], func() -> void: ui.run(func() -> String: return session.donate(donated_id, count)), "" if at_hall and value > 0 else ("本月能记的贡献已满。" if at_hall else "须到%s捐献。" % session.Sect.own(session).office), "灵草按市价的一半折算，每月有上限")
	if not any:
		center.add_child(ui.paragraph("行囊里没有宗门收的灵草或材料。"))

## The duties of the inner court: the one held, and the others to take (once a year).
static func _duties(ui, center: VBoxContainer) -> void:
	var session = ui.session
	var duties: Dictionary = session.Sect.duties(session)
	var held: Dictionary = session.Sect.duty(session)
	center.add_child(ui.label("职司 · " + (str(held.name) if not held.is_empty() else "未任"), 18, ui.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	center.add_child(row)
	for duty_id: String in duties.list:
		var duty: Dictionary = duties.list[duty_id]
		var reason: String = session.Sect.duty_block(session, duty_id)
		var chosen := duty_id
		var take: Button = ui.button(str(duty.name), func() -> void: ui.run(func() -> String: return session.take_duty(chosen)), str(duty.text) + ("\n" + reason if not reason.is_empty() else ""))
		take.disabled = not reason.is_empty()
		if str(session.player.get("duty", "")) == duty_id:
			ui.mark_chosen(take, true)
		row.add_child(take)

## A wanderer's page: no sect, 天南散修盟, the 客卿 bonds held, and the sects once betrayed.
static func _wanderer(ui, center: VBoxContainer) -> void:
	var session = ui.session
	center.add_child(ui.label("散修", 26, ui.GOLD))
	center.add_child(ui.paragraph("你不属于任何宗门。各宗山门的收徒之处可以拜入；筑基以后，受邀的宗门也可以请你做客卿（至多同时 %d 宗）。" % int(session.Guest.data(session).most)))
	var league: String = str(session.League.data(session).name)
	if session.League.member(session):
		center.add_child(ui.paragraph("%s%s · %s入盟 · 声望 %d。各城分舵静室可闭关静养，城中告示旁有青灯簿的差事。" % [league, " · 副盟主" if session.League.deputy(session) else "", session.League.branch_name(session, session.League.home(session)), session.League.standing(session)], ui.INK))
	elif session.League.banned(session):
		center.add_child(ui.paragraph("%s已将你除名，各城分舵不再认你。" % league, Color("#e39a8a")))
	else:
		center.add_child(ui.paragraph("各城茶楼挂青灯的地方是%s的分舵，散修可随时入盟，不算拜入。" % league))
	_bonds(ui, center)

## The 客卿 bonds held and the sects betrayed, on either page.
static func _bonds(ui, center: VBoxContainer) -> void:
	var session = ui.session
	for held: Dictionary in session.Guest.bonds(session):
		center.add_child(ui.paragraph("%s客卿 · 差遣误了 %d 次（%d 次即解约）" % [session.Sect.name_of(session, str(held.sect)), int(held.get("missed", 0)), int(session.Guest.data(session).missed_most)], ui.INK))
	var betrayed: Array = session.player.get("betrayed", [])
	if not betrayed.is_empty():
		var names: Array[String] = []
		for sect: String in betrayed:
			names.append(session.Sect.name_of(session, sect))
		center.add_child(ui.paragraph("叛出的宗门：%s。那里视你为叛徒。" % "、".join(names), Color("#e39a8a")))

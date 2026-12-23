extends RefCounted
## The auction screen (auctions.gd): the lot on the block with its words, the price and who holds it,
## the bidders around the room, the lots still to come, and raising, letting a lot go or leaving.
const PeopleView = preload("res://scripts/ui/people_view.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
## A bidder's face, in color and explained when pointed at.
const LOOKS := {"keen": Color("#e58f7a"), "waver": Color("#f0d28a"), "out": Color("#8fa39d"), "closed": Color("#a9b6c9")}
const MEANING := {"keen": "还想要得很，连加也吓不退。", "waver": "快到他的底了：这时连加三口，他多半不敢再跟。", "out": "再加一口，他就不跟了。", "closed": "神识不及对方，看不出他的底。"}
const LEAD := Color("#e8c46d")

static func render(ui) -> void:
	var session = ui.session
	var a: Dictionary = session.auction
	var auctions = session.Auctions
	var center: VBoxContainer = ui.center
	var lot: Dictionary = auctions.lot(session)
	var item: Dictionary = session.content.item(str(lot.item))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	center.add_child(head)
	head.add_child(ui.label(str(auctions.definition(session, str(a.id)).name), 26, ui.GOLD))
	var count: Label = ui.label("第 %d / %d 件" % [int(a.index) + 1, a.lots.size()], 16, ui.MUTED)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(count)
	head.add_child(ui.label("灵石 %d" % int(session.player.stones), 18, ui.INK))
	# The lot on the block: its picture and words, the price and who holds it beside them.
	var block := PanelContainer.new()
	block.add_theme_stylebox_override("panel", ui.style(Color(0.06, 0.1, 0.11, 0.85), Color("#6f6342"), 14))
	center.add_child(block)
	var stand := HBoxContainer.new()
	stand.add_theme_constant_override("separation", 16)
	block.add_child(stand)
	var picture: Texture2D = ArtLibrary.item_icon(session.content, item)
	if picture != null:
		var image := TextureRect.new()
		image.texture = picture
		image.custom_minimum_size = Vector2(92, 92)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stand.add_child(image)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	stand.add_child(words)
	words.add_child(ui.label(str(item.name) + (" ×%d" % int(lot.count) if int(lot.count) > 1 else ""), 23, ui.grade_color(item)))
	# However much there is to say of it, the raises below stay in sight.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 80
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	words.add_child(scroll)
	var about_it: Label = ui.paragraph(str(item.get("description", "")), ui.INK)
	about_it.add_theme_font_size_override("font_size", 16)
	about_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(about_it)
	var leader := str(a.leader)
	var holder := "尚无人出价" if leader.is_empty() else ("你" if leader == "player" else str(session.person(leader).name))
	var price := VBoxContainer.new()
	price.custom_minimum_size.x = 150
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	stand.add_child(price)
	for line: Array in [["底价 %d · 每口 %d" % [int(lot.start), int(lot.step)], 15, ui.MUTED], [str(int(a.price)), 40, LEAD], ["灵石 · " + holder, 17, LEAD]]:
		var told: Label = ui.label(line[0], line[1], line[2])
		told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price.add_child(told)
	# The bidders around the room, and what shows on their faces.
	var seats := GridContainer.new()
	seats.columns = 2
	seats.add_theme_constant_override("h_separation", 10)
	seats.add_theme_constant_override("v_separation", 8)
	center.add_child(seats)
	for person_id: String in a.bidders:
		var someone: Dictionary = session.person(person_id)
		var holds := person_id == leader
		var seat := PanelContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.add_theme_stylebox_override("panel", ui.style(Color(0.06, 0.1, 0.11, 0.55), LEAD if holds else Color(1, 1, 1, 0.08), 6))
		seats.add_child(seat)
		var row_in := HBoxContainer.new()
		row_in.add_theme_constant_override("separation", 12)
		seat.add_child(row_in)
		row_in.add_child(PeopleView.portrait(ui, person_id, someone, Vector2(56, 66)))
		var about := VBoxContainer.new()
		about.alignment = BoxContainer.ALIGNMENT_CENTER
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.add_theme_constant_override("separation", 2)
		row_in.add_child(about)
		about.add_child(ui.label("%s  ·  %s  ·  %s%s" % [someone.name, str(someone.get("personality", "")), str(someone.get("realm_text", "")), "  ·  举着牌" if holds else ""], 15, LEAD if holds else ui.INK))
		var kind: String = auctions.look(session, person_id)
		var taken: Array = auctions.won(session, person_id)
		if not taken.is_empty():
			var bought: Label = ui.label("已拍走 " + "、".join(taken.map(func(gone: Dictionary) -> String: return str(session.content.item(str(gone.item)).name))) + "，手头紧了些", 14, ui.MUTED)
			bought.clip_text = true
			about.add_child(bought)
		var face: Label = ui.label(auctions.look_text(session, person_id), 16, LOOKS[kind])
		face.tooltip_text = MEANING[kind]
		face.mouse_filter = Control.MOUSE_FILTER_PASS
		about.add_child(face)
	# What can be done.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	center.add_child(row)
	var leap := int(auctions.data(session).press.steps)
	for steps: int in [1, leap]:
		var amount: int = auctions.next_bid(session, steps)
		var reason: String = auctions.bid_block(session, steps)
		var raise: Button = ui.button(("出价 %d" if steps == 1 else "连加三口 · %d") % amount, func() -> void: ui.run(func() -> String: return session.auction_bid(steps)), reason if not reason.is_empty() else ("无人应价便归你，灵石落槌时付" if steps == 1 else "拿不定主意的人会被吓退；每件只能用一回"))
		raise.disabled = not reason.is_empty()
		raise.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(raise)
	var leading := leader == "player"
	var let_go: Button = ui.button("放弃此件", func() -> void: ui.run(session.auction_pass), "由在座的人去争")
	let_go.disabled = leading
	let_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(let_go)
	var leave: Button = ui.button("离场", func() -> void: ui.run(session.auction_leave), "余下的拍品不再参与")
	leave.disabled = leading
	row.add_child(leave)
	# The lots still to come.
	var later: Array[String] = []
	for index: int in range(int(a.index) + 1, a.lots.size()):
		var next: Dictionary = a.lots[index]
		later.append(str(session.content.item(str(next.item)).name) + (" ×%d" % int(next.count) if int(next.count) > 1 else ""))
	if not later.is_empty():
		center.add_child(ui.paragraph("稍后：" + "、".join(later), ui.MUTED))

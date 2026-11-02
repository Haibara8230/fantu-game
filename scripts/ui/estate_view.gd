extends RefCounted
## 自家洞府 (estate.gd), a scroll over the place: one on offer here to buy or be granted; one's own to
## improve (灵眼, 阵旗), to open rooms in and to keep things in (仓库).
const Calendar = preload("res://scripts/core/calendar.gd")
const WARN := Color("#e3c08a")

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var estate = session.Estate
	if not estate.owned(session):
		_offer(ui, center)
		return
	var held: Dictionary = estate.state(session)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	center.add_child(heading)
	heading.add_child(ui.label("洞 府 · %s" % estate.name_of(session), 26, ui.GOLD))
	heading.add_child(ui.label(str(session.content.locations[estate.site(session)].name), 16, ui.MUTED))
	var eye: Dictionary = estate.eye(session)
	var flags: Dictionary = estate.flags_grade(session)
	var lines := "%s · 闭关收益 ×%.2f%s · 灵田灵气 +%d%%\n%s · 在此突破把握 +%d · 灵田灵气 +%d%%" % [eye.name, estate.rate(session), "（含道侣同修）" if session.Bonds.companion_speed(session) > 0 else "", int(eye.field), flags.name, int(flags.breakthrough), int(flags.growth)]
	center.add_child(ui.label(lines, 16, ui.INK))
	if not estate.here(session):
		center.add_child(ui.paragraph("须回%s才能打理洞府。" % session.content.locations[estate.site(session)].name, WARN))
		return
	center.add_child(HSeparator.new())
	var grades := HFlowContainer.new()
	grades.add_theme_constant_override("h_separation", 10)
	center.add_child(grades)
	for part: String in ["eye", "flags"]:
		var next: Dictionary = estate.next_grade(session, part)
		var chosen := part
		if next.is_empty():
			grades.add_child(ui.label(("灵眼" if part == "eye" else "阵旗") + "已是最好", 15, ui.MUTED))
			continue
		var about := "闭关收益升到 ×%.2f，灵田灵气 +%d%%" % [float(next.rate), int(next.field)] if part == "eye" else "在此突破把握 +%d，灵田灵气 +%d%%%s" % [int(next.breakthrough), int(next.growth), "；阵道够深，只要半价" if estate.upgrade_cost(session, part) < int(next.cost) else "；阵道达到这一阶便只要半价"]
		var reason: String = estate.upgrade_block(session, part)
		var raise: Button = ui.button("修成%s · %d 灵石" % [next.name, estate.upgrade_cost(session, part)], func() -> void: ui.run(func() -> String: return session.Estate.upgrade(session, chosen)), reason if not reason.is_empty() else about)
		raise.disabled = not reason.is_empty()
		grades.add_child(raise)
	center.add_child(ui.label("房 间", 18, ui.GOLD))
	var rooms := HFlowContainer.new()
	rooms.add_theme_constant_override("h_separation", 10)
	center.add_child(rooms)
	for room: String in estate.ROOMS:
		var made: Dictionary = session.content.estate_data.rooms[room]
		if estate.has_room(session, room):
			rooms.add_child(ui.label("%s · 已开" % made.name, 15, ui.INK))
			continue
		var opened := room
		var reason: String = estate.room_block(session, room)
		var build: Button = ui.button("开%s · %d 灵石" % [made.name, int(made.cost)], func() -> void: ui.run(func() -> String: return session.Estate.open_room(session, opened)), reason if not reason.is_empty() else str(made.description))
		build.disabled = not reason.is_empty()
		rooms.add_child(build)
	if estate.has_room(session, "store"):
		_store(ui, center)

static func _offer(ui, center: VBoxContainer) -> void:
	var session = ui.session
	var on_offer: Dictionary = session.Estate.offer(session)
	if on_offer.is_empty():
		center.add_child(ui.paragraph("此地没有洞府可置。"))
		return
	center.add_child(ui.label("洞 府 · %s" % on_offer.name, 26, ui.GOLD))
	center.add_child(ui.paragraph(str(on_offer.description), ui.INK))
	center.add_child(ui.paragraph("自家洞府一生一处：自带一阶灵眼与阵旗（闭关收益 ×%.2f，突破把握 +%d），可逐级修灵眼、阵旗，可花灵石开丹房、器室、灵田、仓库；道侣在世时在此闭关更足。" % [float(session.content.estate_data.eye[0].rate), int(session.content.estate_data.flags[0].breakthrough)]))
	var reason: String = session.Estate.acquire_block(session)
	var title := ("买下%s · %d 灵石" % [on_offer.name, int(on_offer.price)]) if str(on_offer.kind) == "buy" else "请宗门开辟%s" % on_offer.name
	var take: Button = ui.button(title, func() -> void: ui.run(func() -> String: return session.Estate.acquire(session)), reason if not reason.is_empty() else "从此有了自己的洞府")
	take.disabled = not reason.is_empty()
	take.custom_minimum_size = Vector2(220, 40)
	center.add_child(take)
	if not reason.is_empty():
		center.add_child(ui.paragraph(reason, WARN))

## The store: what is kept, to take out; what is carried, to put in.
static func _store(ui, center: VBoxContainer) -> void:
	var session = ui.session
	var held: Dictionary = session.Estate.state(session).store
	center.add_child(ui.label("仓 库 · %d / %d 件" % [session.Estate.stored(session), session.Estate.store_most(session)], 18, ui.GOLD))
	var kept := HFlowContainer.new()
	kept.add_theme_constant_override("h_separation", 8)
	kept.add_theme_constant_override("v_separation", 6)
	center.add_child(kept)
	for item_id: String in held:
		var taken := item_id
		var item: Dictionary = session.content.item(item_id)
		var out: Button = ui.button("取出 %s ×%d" % [item.name, int(held[item_id])], func() -> void: ui.run(func() -> String: return session.Estate.withdraw(session, taken, int(session.Estate.state(session).store.get(taken, 0)))), "全部取回行囊")
		ui.tint(out, ui.grade_color(item))
		kept.add_child(out)
	if held.is_empty():
		kept.add_child(ui.label("仓库空着。", 15, ui.MUTED))
	center.add_child(ui.label("存入", 15, ui.MUTED))
	var carried := HFlowContainer.new()
	carried.add_theme_constant_override("h_separation", 8)
	carried.add_theme_constant_override("v_separation", 6)
	center.add_child(carried)
	for item_id: String in session.player.items.keys():
		if session.Gear.is_instance(item_id) or str(session.content.item(item_id).get("category", "")) == "quest":
			continue
		var put := item_id
		var item: Dictionary = session.content.item(item_id)
		var keep: Button = ui.button("%s ×%d" % [item.name, session.item_count(item_id)], func() -> void: ui.run(func() -> String: return session.Estate.deposit(session, put, mini(session.item_count(put), session.Estate.store_most(session) - session.Estate.stored(session)))), "全部存进仓库（放得下多少放多少）")
		ui.tint(keep, ui.grade_color(item))
		carried.add_child(keep)

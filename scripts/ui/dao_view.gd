extends RefCounted
## 悟道: the paths stand in a ring, each disc filled as far as it is understood; the chosen one's nodes
## hang on a thread beside it. Rules and node availability are always read from Dao; 灵感, 宗门讲法 and
## the elders to visit from Debate.
const Calendar = preload("res://scripts/core/calendar.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const COLOURS := {"metal": Color("#e3d3a1"), "wood": Color("#8fc27a"), "water": Color("#7fb8de"), "fire": Color("#e58a5f"), "earth": Color("#c9a266"),
	"qi": Color("#9fd8cf"), "body": Color("#d98a86"), "sword": Color("#c4d2df"), "spirit": Color("#b9a3e0"), "array": Color("#86a7d8"), "alchemy": Color("#d7a3bd"), "craft": Color("#c9a08a")}

## The ring: a disc for each path and, in the middle, the points left and the 灵感 gathered.
class Ring extends Control:
	const DISC := 29.0
	var session
	var chosen := ""
	var over := ""
	var font: Font = UiSkin.title_font()

	func at(path: String) -> Vector2:
		var ids: Array = session.content.dao_data.paths.keys()
		return size * 0.5 + Vector2.from_angle(-PI * 0.5 + TAU * ids.find(path) / ids.size()) * (minf(size.x, size.y) * 0.5 - DISC - 12.0)

	func _draw() -> void:
		var dao = session.Dao
		var middle := size * 0.5
		var reach := minf(size.x, size.y) * 0.5 - DISC - 12.0
		draw_arc(middle, reach, 0.0, TAU, 96, Color(0.75, 0.68, 0.45, 0.35), 2.0, true)
		draw_arc(middle, reach - 40.0, 0.0, TAU, 96, Color(0.75, 0.68, 0.45, 0.16), 1.0, true)
		draw_circle(middle, 58.0, Color(0.03, 0.09, 0.1, 0.72))
		draw_arc(middle, 58.0, 0.0, TAU, 72, Color(1, 1, 1, 0.12), 5.0, true)
		var most := maxf(1.0, float(session.content.dao_data.inspiration.most))
		draw_arc(middle, 58.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(session.Debate.inspiration(session) / most, 0.0, 1.0), 72, Color("#8fd0c4"), 5.0, true)
		_text(middle + Vector2(0, 4), str(dao.points(session)), 36, Color("#f0d58a"))
		_text(middle + Vector2(0, 28), "悟道点", 14, Color("#b9c8bf"))
		var needed: Array = session.content.dao_data.stages
		for path: String in session.content.dao_data.paths:
			var spot := at(path)
			var stage: int = dao.stage_of(session, path)
			var xp := float(dao.state(session).xp.get(path, 0))
			var floor_xp := 0.0 if stage == 0 else float(needed[stage - 1].xp)
			var share := 1.0 if stage >= needed.size() else clampf((xp - floor_xp) / maxf(1.0, float(needed[stage].xp) - floor_xp), 0.0, 1.0)
			var colour: Color = COLOURS.get(path, Color.WHITE)
			var known := stage > 0 or xp > 0.0
			if path == chosen:
				draw_circle(spot, DISC + 9.0, Color(0.94, 0.83, 0.5, 0.2))
				draw_arc(spot, DISC + 7.0, 0.0, TAU, 48, Color("#f0d58a"), 2.0, true)
			draw_circle(spot, DISC, colour.darkened(0.62) if known else Color(0.1, 0.17, 0.18))
			if path == over and path != chosen:
				draw_circle(spot, DISC, Color(1, 1, 1, 0.08))
			draw_arc(spot, DISC - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.14), 4.0, true)
			if share > 0.0:
				draw_arc(spot, DISC - 1.0, -PI * 0.5, -PI * 0.5 + TAU * share, 48, colour, 4.0, true)
			_text(spot + Vector2(0, 5), str(session.content.dao_data.paths[path]), 24, colour if known else Color("#71807d"))
			for pip: int in needed.size():
				draw_circle(spot + Vector2((pip - (needed.size() - 1) * 0.5) * 7.0, 17.0), 2.2, colour if pip < stage else Color(1, 1, 1, 0.16))
			if dao.pending_of(session, path) > 0:
				draw_circle(spot + Vector2(DISC * 0.74, -DISC * 0.74), 6.0, Color("#e3c08a"))

	func _text(where: Vector2, words: String, high: int, colour: Color) -> void:
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
		draw_string(font, where + Vector2(-wide * 0.5, high * 0.16), words, HORIZONTAL_ALIGNMENT_LEFT, -1, high, colour)

## The thread the nodes hang on: a bead for each stage, lit as far as the path is walked.
class Beads extends Control:
	var stage := 0
	var count := 5
	var colour := Color.WHITE
	func _draw() -> void:
		var step := size.x / count
		for tier: int in count:
			var x := step * (tier + 0.5)
			if tier > 0:
				draw_line(Vector2(x - step + 11.0, 12.0), Vector2(x - 11.0, 12.0), colour if tier < stage else Color(1, 1, 1, 0.18), 2.0, true)
			draw_circle(Vector2(x, 12.0), 8.0, colour if tier < stage else Color(0.1, 0.17, 0.18))
			draw_arc(Vector2(x, 12.0), 8.0, 0.0, TAU, 24, colour if tier <= stage else Color(1, 1, 1, 0.25), 1.6, true)

## The path shown at first: the one with insight waiting, else the best understood.
static func _first(s) -> String:
	var best := "earth"
	var most := -1
	for path: String in s.content.dao_data.paths:
		var weight: int = int(s.Dao.state(s).xp.get(path, 0)) + int(s.Dao.pending_of(s, path)) * 1000
		if weight > most:
			most = weight
			best = path
	return best

static func render(ui) -> void:
	var s = ui.session
	var dao = s.Dao
	if not s.content.dao_data.paths.has(ui.dao_path):
		ui.dao_path = _first(s)
	var path: String = ui.dao_path
	var current: Dictionary = dao.state(s)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	ui.center.add_child(head)
	head.add_child(ui.label("悟 道", 26, ui.GOLD))
	var told: Label = ui.label("灵感 %d / %d · 满 %d 可与相熟的人论道" % [s.Debate.inspiration(s), int(s.content.dao_data.inspiration.most), int(s.content.dao_data.inspiration.least)], 16, Color("#8fd0c4"))
	told.size_flags_vertical = Control.SIZE_SHRINK_END
	told.mouse_filter = Control.MOUSE_FILTER_STOP
	told.tooltip_text = "灵感随时日增长，悟性越高越快；论道时一局用尽。\n道境来自学习、功法突破与吸收的感悟；境界成长、论道积累及各道融会贯通提供悟道点。"
	head.add_child(told)
	_occasions(ui)
	var waiting := 0
	for amount: Variant in dao.pending(s).values():
		waiting += int(amount)
	if dao.lasting(s.content) and waiting > 0:
		ui.center.add_child(ui.label("待吸收感悟 %d 点 · 不会散去，闭关时顺带消化（每日至多 %d 点），也可专门闭关感悟" % [waiting, int(s.content.dao_data.reflection.get("retreat_xp", 0))], 16, Color("#e3c08a")))
	var lost: Dictionary = dao.next_lost(s)
	if not lost.is_empty():
		ui.center.add_child(ui.label("最近一笔感悟 · %s道 %d 点（%s），%s散去" % [s.content.dao_data.paths[str(lost.path)], int(lost.amount), str(lost.from), Calendar.short_text(int(lost.until))], 16, Color("#e3c08a")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	ui.center.add_child(row)
	_ring(ui, row, path)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 10)
	row.add_child(detail)
	_path(ui, detail, path, current)

static func _ring(ui, row: Control, path: String) -> void:
	var s = ui.session
	var ring := Ring.new()
	ring.name = "DaoRing"
	ring.session = s
	ring.chosen = path
	ring.custom_minimum_size = Vector2(372, 372)
	ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ring)
	for id: String in s.content.dao_data.paths:
		var stage: int = s.Dao.stage_of(s, id)
		var target := Button.new()
		target.flat = true
		target.name = "DaoPath_" + id
		target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "focus"]:
			target.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		target.tooltip_text = "%s道 · %s" % [s.content.dao_data.paths[id], "未入门" if stage == 0 else s.content.dao_data.stages[stage - 1].name]
		target.size = Vector2.ONE * (Ring.DISC * 2.0 + 6.0)
		target.pressed.connect(func() -> void:
			ui.dao_path = id
			ui.render())
		target.mouse_entered.connect(func() -> void:
			ring.over = id
			ring.queue_redraw())
		target.mouse_exited.connect(func() -> void:
			ring.over = ""
			ring.queue_redraw())
		ring.add_child(target)
		var stand := func() -> void: target.position = ring.at(id) - target.size * 0.5
		ring.resized.connect(stand)
		stand.call()

static func _path(ui, detail: Control, path: String, current: Dictionary) -> void:
	var s = ui.session
	var dao = s.Dao
	var stages: Array = s.content.dao_data.stages
	var xp := int(current.xp.get(path, 0))
	var stage: int = dao.stage_of(s, path)
	var ceiling: int = int(stages[mini(stage, stages.size() - 1)].xp)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 14)
	detail.add_child(title)
	title.add_child(ui.label("%s道" % s.content.dao_data.paths[path], 26, COLOURS.get(path, ui.GOLD)))
	var rank: Label = ui.label("未入门" if stage == 0 else str(stages[stage - 1].name), 16, ui.MUTED)
	rank.size_flags_vertical = Control.SIZE_SHRINK_END
	title.add_child(rank)
	var pending: int = dao.pending_of(s, path)
	var reflect: Button = ui.button("闭关感悟 · 待吸收 %d" % pending, func() -> void: ui.run(func() -> String: return dao.reflect(s, path)), "在可闭关之处感悟三十日，按实际经过的日数吸收感悟并支付房钱。")
	reflect.disabled = pending <= 0 or not s.blocked().is_empty() or not s.Layers.seclusion_block(s).is_empty()
	reflect.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	title.add_child(reflect)
	ui.meter(detail, "道境", xp, ceiling, COLOURS.get(path, ui.GOLD))
	# This path's 思绪, the first to go first; they are absorbed in that order.
	var lots: Array = current.get("thoughts", []).filter(func(lot: Dictionary) -> bool: return str(lot.path) == path)
	lots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return dao._ends(a) < dao._ends(b))
	if not lots.is_empty():
		var told: Array[String] = []
		for lot: Dictionary in lots.slice(0, 4):
			told.append("%d 点 · %s · %s" % [int(lot.amount), str(lot.from), "不会散去" if int(lot.until) < 0 else Calendar.short_text(int(lot.until)) + "散去"])
		if lots.size() > 4:
			told.append("另有 %d 笔" % (lots.size() - 4))
		detail.add_child(ui.paragraph("思绪（先吸收最早散去的）：" + "；".join(told)))
	var thread := Beads.new()
	thread.stage = stage
	thread.count = stages.size()
	thread.colour = COLOURS.get(path, ui.GOLD)
	thread.custom_minimum_size.y = 24
	detail.add_child(thread)
	var tree := HBoxContainer.new()
	tree.add_theme_constant_override("separation", 8)
	detail.add_child(tree)
	var nodes: Dictionary = dao.catalogue(s.content)
	for tier: int in stages.size():
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_stretch_ratio = 1.0
		column.custom_minimum_size.x = 100
		column.add_theme_constant_override("separation", 8)
		tree.add_child(column)
		var name_label: Label = ui.label(str(stages[tier].name), 14, ui.GOLD if stage > tier else ui.MUTED)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name_label)
		var any := false
		for id: String in nodes:
			var node: Dictionary = nodes[id]
			if node.path != path or int(node.stage) != tier + 1:
				continue
			any = true
			var picked: bool = id in current.nodes
			var reason: String = dao.pick_block(s, id)
			var button: Button = ui.button("%s\n%s" % [node.name, "已领悟" if picked else "%d 悟道点" % int(node.cost)], func() -> void:
				ui.run(func() -> String: return dao.forget(s, id) if picked else dao.pick(s, id)), "点击遗忘并归还悟道点。" if picked and bool(node.get("forget", true)) else "不可遗忘。" if picked else reason if not reason.is_empty() else "点击领悟。")
			button.custom_minimum_size = Vector2(100, 56)
			button.disabled = (not picked and not reason.is_empty()) or (picked and not bool(node.get("forget", true)))
			if picked:
				ui.tint(button, ui.GOLD)
			column.add_child(button)
			var text: Label = ui.paragraph(_own_words(str(node.text), str(s.content.dao_data.paths[path])), ui.INK if picked or stage > tier else ui.MUTED)
			text.add_theme_font_size_override("font_size", 14)
			column.add_child(text)
		if not any:
			var none: Label = ui.label("—", 16, ui.MUTED)
			none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(none)

## A text that tells of all five elements (「金：…。木：…。」) cut down to the part of this one.
static func _own_words(text: String, path_name: String) -> String:
	for part: String in text.split("。", false):
		if part.begins_with(path_name + "："):
			return part.trim_prefix(path_name + "：") + "。"
	return text

## 宗门讲法 at the sect's gate, and the elders who may be visited here.
static func _occasions(ui) -> void:
	var s = ui.session
	var debate = s.Debate
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if s.Sect.member(s) and str(s.Sect.own(s).place) == str(s.player.location):
		var path_name := str(s.content.dao_data.paths[debate.lecture_path(s)])
		for teach: bool in [false, true]:
			var reason: String = debate.lecture_block(s, teach)
			var choice: Button = ui.button("为同门讲%s道" % path_name if teach else "听讲%s道（一日）" % path_name, func() -> void: ui.run(func() -> String: return debate.lecture(s, teach)), reason if not reason.is_empty() else "每月一次。")
			choice.disabled = not reason.is_empty()
			row.add_child(choice)
	for sect_id: String in debate.elders_here(s):
		var elder_id: String = debate.ELDER + sect_id
		var reason: String = debate.block(s, elder_id)
		var visit: Button = ui.button("拜访" + debate.name_of(s, elder_id), func() -> void: ui.open_debate(elder_id), reason if not reason.is_empty() else "每年一次，论道一局。")
		visit.disabled = not reason.is_empty()
		row.add_child(visit)
	if row.get_child_count() > 0:
		ui.center.add_child(row)

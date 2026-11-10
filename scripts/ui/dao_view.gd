extends RefCounted
## A twelve-path scroll. Rules and node availability are always read from Dao; 灵感, 宗门讲法 and the
## elders to visit from Debate.
const Calendar = preload("res://scripts/core/calendar.gd")

static func render(ui) -> void:
	var s = ui.session
	var dao = s.Dao
	var path: String = ui.dao_path
	var current: Dictionary = dao.state(s)
	ui.center.add_child(ui.label("悟 道  ·  余 %d 点" % dao.points(s), 26, ui.GOLD))
	ui.center.add_child(ui.paragraph("学习、功法突破积累道境；斗法与论道所得感悟需闭关吸收。境界成长、论道积累及各道融会贯通提供悟道点。"))
	ui.center.add_child(ui.label("灵感 %d / %d · 随时日增长，悟性越高越快；与相熟的人论道时一局用尽，满 %d 起才能论道" % [s.Debate.inspiration(s), int(s.content.dao_data.inspiration.most), int(s.content.dao_data.inspiration.least)], 16, ui.INK))
	var waiting := 0
	for amount: Variant in dao.pending(s).values():
		waiting += int(amount)
	if dao.lasting(s.content) and waiting > 0:
		ui.center.add_child(ui.label("待吸收感悟 %d 点 · 不会散去，闭关时顺带消化（每日至多 %d 点），也可专门闭关感悟" % [waiting, int(s.content.dao_data.reflection.get("retreat_xp", 0))], 16, Color("#e3c08a")))
	var lost: Dictionary = dao.next_lost(s)
	if not lost.is_empty():
		ui.center.add_child(ui.label("最近一笔感悟 · %s道 %d 点（%s），%s散去" % [s.content.dao_data.paths[str(lost.path)], int(lost.amount), str(lost.from), Calendar.short_text(int(lost.until))], 16, Color("#e3c08a")))
	_occasions(ui)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	ui.center.add_child(row)
	var paths := GridContainer.new()
	paths.columns = 2
	paths.add_theme_constant_override("h_separation", 6)
	paths.add_theme_constant_override("v_separation", 6)
	row.add_child(paths)
	for id: String in s.content.dao_data.paths:
		var stage: int = dao.stage_of(s, id)
		var title: String = "未入门" if stage == 0 else s.content.dao_data.stages[stage - 1].name
		var button: Button = ui.button("%s道\n%s" % [s.content.dao_data.paths[id], title], func() -> void:
			ui.dao_path = id
			ui.render())
		button.custom_minimum_size = Vector2(92, 56)
		button.disabled = id == path
		paths.add_child(button)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	row.add_child(detail)
	var xp := int(current.xp.get(path, 0))
	var stage: int = dao.stage_of(s, path)
	var ceiling: int = int(s.content.dao_data.stages[mini(stage, 4)].xp)
	detail.add_child(ui.label("%s道 · 理解 %d / %d" % [s.content.dao_data.paths[path], xp, ceiling], 20, ui.GOLD))
	ui.meter(detail, "道境", xp, ceiling, ui.GOLD)
	var pending: int = dao.pending_of(s, path)
	var reflect: Button = ui.button("闭关感悟 · 待吸收 %d" % pending, func() -> void: ui.run(func() -> String: return dao.reflect(s, path)), "在可闭关之处感悟三十日，按实际经过的日数吸收感悟并支付房钱。")
	reflect.disabled = pending <= 0 or not s.blocked().is_empty() or not s.Layers.seclusion_block(s).is_empty()
	detail.add_child(reflect)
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
	var tree := HBoxContainer.new()
	tree.add_theme_constant_override("separation", 8)
	detail.add_child(tree)
	var nodes: Dictionary = dao.catalogue(s.content)
	for tier: int in 5:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 8)
		tree.add_child(column)
		column.add_child(ui.label(s.content.dao_data.stages[tier].name, 14, ui.GOLD if stage > tier else ui.MUTED))
		for id: String in nodes:
			var node: Dictionary = nodes[id]
			if node.path != path or int(node.stage) != tier + 1:
				continue
			var picked: bool = id in current.nodes
			var reason: String = dao.pick_block(s, id)
			var button: Button = ui.button("%s\n%s" % [node.name, "已领悟" if picked else "%d 悟道点" % int(node.cost)], func() -> void:
				ui.run(func() -> String: return dao.forget(s, id) if picked else dao.pick(s, id)), str(node.text) + ("\n点击遗忘并归还悟道点。" if picked and bool(node.get("forget", true)) else "\n" + reason if not picked else "\n不可遗忘。"))
			button.custom_minimum_size = Vector2(100, 64)
			button.disabled = (not picked and not reason.is_empty()) or (picked and not bool(node.get("forget", true)))
			if picked:
				ui.tint(button, ui.GOLD)
			column.add_child(button)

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

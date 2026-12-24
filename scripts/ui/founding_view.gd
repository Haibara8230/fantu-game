extends RefCounted
## The 筑基 screen (founding.gd): beside the scene of it (founding_scene.gd: the one sitting, the 丹田 filling
## behind them) a scroll with the round, the 真元, the 丹田's qi, the 秘术 to pay for and ending the round
## (stage_panels.gd). Presentation only.
const Founding = preload("res://scripts/core/founding.gd")
const StagePanels = preload("res://scripts/ui/stage_panels.gd")

static func render(ui) -> void:
	var session = ui.session
	var f: Dictionary = session.founding
	var center: VBoxContainer = ui.center
	var d: Dictionary = Founding.data(session)
	var grades: Array = session.content.rules.breakthrough.grades
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	center.add_child(head)
	head.add_child(ui.label("筑基 · 第 %d / %d 回合" % [int(f.round), int(d.rounds)], 26, ui.GOLD))
	head.add_child(_rounds(ui, int(f.round), int(d.rounds)))
	var measure := HBoxContainer.new()
	measure.add_theme_constant_override("separation", 14)
	center.add_child(measure)
	StagePanels.meter(ui, measure, "真元", int(f.essence), int(f.most), "真元由突破把握而来（筑基丹也算在里面）。每回合灵压、散去灵气、压缩灵液与引气入体会消磨它；调息能补回。耗尽则筑基失败。", 0.4)
	var strain: int = Founding.strain(session)
	var weight: Label = ui.label("本回合末灵压 -%d" % strain if strain > 0 else "本回合没有灵压", 16, StagePanels.SHAKEN if strain >= int(f.essence) else ui.MUTED)
	measure.add_child(weight)
	var now: int = Founding.grade_now(session)
	var next: Array = d.grades.filter(func(line: Variant) -> bool: return int(line) > int(f.liquid))
	var words := "灵液 %d / %d" % [int(f.liquid), int(d.goal)]
	words += "　照此筑基：%s" % str(grades[now].name) if now >= 0 else "　满 %d 方可筑基" % int(d.goal)
	if now >= 0 and not next.is_empty():
		words += "，再凝 %d 便是%s" % [int(next[0]) - int(f.liquid), str(grades[d.grades.find(next[0])].name)]
	if int(f.get("steps", 0)) > 0:
		words += "（此番所备另提 %d 档）" % int(f.steps)
	var liquid: Label = ui.label(words, 18, ui.GOLD if now >= 0 else ui.INK)
	liquid.tooltip_text = "灵液满 %s 分别为 %s；无瑕要靠天材地宝或机缘再提。" % ["、".join(d.grades.map(func(value: Variant) -> String: return str(int(value)))), "、".join(range(d.grades.size()).map(func(index: int) -> String: return str(grades[index].name)))]
	liquid.mouse_filter = Control.MOUSE_FILTER_PASS
	center.add_child(liquid)
	var briefs := {}
	for entry: Dictionary in Founding.entries(session):
		briefs[str(entry.id)] = Founding.brief(entry.art)
	center.add_child(StagePanels.column(ui, session, Founding, briefs))
	center.add_child(StagePanels.record(ui, session, 3))

## The rounds as beads: gone, under way, to come.
static func _rounds(ui, round: int, most: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for index: int in range(1, most + 1):
		var bead := Panel.new()
		var wide := 15.0 if index == round else 10.0
		bead.custom_minimum_size = Vector2(wide, wide)
		bead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var look := StyleBoxFlat.new()
		look.set_corner_radius_all(8)
		look.bg_color = ui.GOLD if index <= round else Color(0.1, 0.17, 0.17)
		if index < round:
			look.bg_color = Color(ui.GOLD, 0.5)
		look.set_border_width_all(1)
		look.border_color = Color("#8d915d")
		bead.add_theme_stylebox_override("panel", look)
		row.add_child(bead)
	return row

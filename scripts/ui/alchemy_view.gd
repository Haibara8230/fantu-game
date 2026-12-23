extends RefCounted
## 炼丹 and the 灵田, each a scroll of its own over the place. The alchemy page sets out one brew after
## 觅长生: a recipe (or none, to set herbs out freely), the main herb, two 辅药 and the 药引, each with
## its portions, how many pills at once, the furnace, the fire and a 控火符; under them what the herbs
## give against what the recipe asks, the 寒热 the 药引 must answer, the portions the furnace holds, the
## 药渣 and the wear, and the odds before the furnace is lit. The field page shows the plots of the
## 洞府's field, what grows there and when it ripens, and what improving the field asks.
const Calendar = preload("res://scripts/core/calendar.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const WARN := Color("#e3c08a")
const SLOT_NAMES := ["主药", "辅药一", "辅药二", "药引"]

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var known: Array[String] = session.known_recipes()
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	center.add_child(heading)
	_decoration(heading, "alchemy")
	heading.add_child(ui.label("炼 丹", 26, ui.GOLD))
	if ui.alchemy_plan.is_empty() or (not str(ui.alchemy_plan.get("recipe", "")).is_empty() and not str(ui.alchemy_plan.recipe) in known):
		ui.alchemy_plan = session.alchemy_plan(known[0] if not known.is_empty() else "")
	var plan: Dictionary = ui.alchemy_plan
	var chances: Dictionary = session.alchemy_odds(plan)
	var toxin: int = session.toxin()
	if toxin > 0:
		heading.add_child(ui.label("丹毒 %d" % toxin, 15, ui.MUTED))
	if known.is_empty():
		center.add_child(ui.paragraph("你还不会任何丹方。云溪坊市的丹铺卖疗伤丹、回气丹的方子；凝气丹、破障丹与筑基丹的方子，可到青云山执事堂以贡献兑换；长青谷丹坊与南明城卖属性丹的方子。不会丹方也能自行配药：药性对上哪张丹方，就炼出哪种丹。"))
	var recipes := HFlowContainer.new()
	recipes.add_theme_constant_override("h_separation", 8)
	recipes.add_theme_constant_override("v_separation", 6)
	center.add_child(recipes)
	for recipe_id: String in known:
		var chosen := recipe_id
		var pill: Dictionary = session.content.item(str(session.content.alchemy_data.recipes[recipe_id].pill))
		var tab: Button = ui.button(pill.name, func() -> void: ui.choose_recipe(chosen), str(pill.description) + "\n" + session.Alchemy.needs_text(session, recipe_id))
		ui.tint(tab, ui.grade_color(pill))
		ui.mark_chosen(tab, recipe_id == str(plan.recipe))
		tab.custom_minimum_size = Vector2(96, 36)
		recipes.add_child(tab)
	var free: Button = ui.button("自行配药", func() -> void: ui.choose_recipe(""), "不按丹方，自己放药：药性对上哪张丹方，就炼出哪种丹，并悟得此方；对不上则成废丹")
	free.disabled = str(plan.recipe).is_empty()
	recipes.add_child(free)
	center.add_child(HSeparator.new())
	if not str(plan.recipe).is_empty():
		center.add_child(ui.label("丹方所需：" + session.Alchemy.needs_text(session, str(plan.recipe)), 16, ui.GOLD))
	_slots(ui, center, plan)
	_batch(ui, center, plan)
	_furnaces(ui, center, plan)
	_assessment(ui, center, plan, chances)
	_fire(ui, center, plan)
	center.add_child(HSeparator.new())
	var outlook := "成丹把握 %d%%　·　上品 %d%%　·　成丹 %s 枚　·　耗时 %s" % [int(chances.success), int(chances.fine), _span(chances.yield), Calendar.duration_text(int(chances.days))]
	if str(chances.outcome) != "pill":
		outlook = "此炉只会炼出 %d 枚废丹　·　耗时 %s" % [int(chances.yield[0]), Calendar.duration_text(int(chances.days))]
	if int(chances.fee) > 0:
		outlook += "　·　借炉 %d 灵石" % int(chances.fee)
	center.add_child(ui.label(outlook, 18, ui.GOLD if str(chances.outcome) == "pill" else WARN))
	if str(chances.outcome) == "pill":
		var parts: Array[String] = []
		for part: Array in chances.parts:
			parts.append("%s %s" % [part[0], ("%+d" % int(part[1])) if parts.size() > 0 else str(int(part[1]))])
		center.add_child(ui.paragraph("　".join(parts), ui.MUTED))
	if bool(chances.burst):
		center.add_child(ui.paragraph("武火失手会炸炉：药材尽毁，自身也要受些灼伤。", WARN))
	if bool(chances.breaks):
		center.add_child(ui.paragraph("%s耐久只剩 %d，这一炉要耗 %d：丹炉会炸裂，药材尽毁。" % [chances.furnace.name, int(chances.furnace.durability), int(chances.wear)], WARN))
	var reason: String = session.alchemy_block(plan)
	var light: Button = ui.button("开炉 · %s" % Calendar.duration_text(int(chances.days)), func() -> void: ui.brew_now(), reason if not reason.is_empty() else "药材入炉，开始炼制")
	light.disabled = not reason.is_empty()
	light.custom_minimum_size = Vector2(180, 44)
	center.add_child(light)
	if not reason.is_empty():
		center.add_child(ui.paragraph(reason, WARN))

static func _span(pair: Array) -> String:
	return str(int(pair[0])) if int(pair[0]) == int(pair[1]) else "%d–%d" % [int(pair[0]), int(pair[1])]

## Ignore the source image's size so the illustration never stretches the scroll.
static func _decoration(heading: HBoxContainer, art_id: String) -> void:
	var texture := ArtLibrary.texture(ArtLibrary.ui_art(art_id))
	if texture == null:
		return
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(72, 72)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(picture)

## The slot of a plan by index: 0 the main herb, 1–2 the 辅药, 3 the 药引.
static func _slot(plan: Dictionary, index: int) -> Dictionary:
	if index == 0:
		return plan.main
	if index == 3:
		return plan.guide
	while plan.aux.size() < index:
		plan.aux.append({"herb": "", "count": 0})
	return plan.aux[index - 1]

static func _role(index: int) -> String:
	return "main" if index == 0 else ("guide" if index == 3 else "aux")

## The four slots: which herb, how many portions, and what it gives there.
static func _slots(ui, center: VBoxContainer, plan: Dictionary) -> void:
	var session = ui.session
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	center.add_child(grid)
	for index: int in 4:
		var slot := _slot(plan, index)
		var role := _role(index)
		grid.add_child(ui.label(SLOT_NAMES[index], 17, ui.GOLD))
		var pick := OptionButton.new()
		pick.custom_minimum_size = Vector2(260, 34)
		pick.add_item("（空）")
		pick.set_item_metadata(0, "")
		var choices: Array[String] = session.Alchemy.guide_options(session)
		if not str(slot.herb).is_empty() and not str(slot.herb) in choices:
			choices.append(str(slot.herb))
		for herb_id: String in choices:
			var known_here: bool = session.Alchemy.herb_known(session, herb_id, role)
			pick.add_item("%s · %s · %s（余 %d）" % [session.content.item(herb_id).name, session.Alchemy.tier_name(session, int(session.content.item(herb_id).tier)), session.Alchemy.nature_word(session, herb_id, role) if known_here else "？", session.item_count(herb_id)])
			pick.set_item_metadata(pick.item_count - 1, herb_id)
			pick.set_item_tooltip(pick.item_count - 1, session.Alchemy.herb_text(session, herb_id))
			if herb_id == str(slot.herb):
				pick.select(pick.item_count - 1)
		var at := index
		pick.item_selected.connect(func(chosen: int) -> void:
			var herb := str(pick.get_item_metadata(chosen))
			var target := _slot(ui.alchemy_plan, at)
			target.herb = herb
			target.count = 0 if herb.is_empty() else maxi(1, int(target.count))
			ui.render())
		grid.add_child(pick)
		var counts := HBoxContainer.new()
		counts.add_theme_constant_override("separation", 4)
		grid.add_child(counts)
		for delta: int in [-1, 1]:
			var change: Button = ui.button("−" if delta < 0 else "+", func() -> void:
				var target := _slot(ui.alchemy_plan, at)
				target.count = maxi(0, int(target.count) + delta)
				if int(target.count) == 0:
					target.herb = ""
				ui.render())
			change.custom_minimum_size = Vector2(34, 30)
			change.disabled = str(slot.herb).is_empty() or (delta < 0 and int(slot.count) <= 0)
			counts.add_child(change)
			if delta < 0:
				counts.add_child(ui.label("%d 份" % int(slot.count), 15))
		var gives := ""
		if not str(slot.herb).is_empty() and int(slot.count) > 0:
			var herb_id := str(slot.herb)
			gives = "%s %d" % [session.Alchemy.nature_word(session, herb_id, role), int(slot.count) * session.Alchemy.power(session, herb_id)]
			if role != "guide":
				gives += "　%s性" % session.content.alchemy_data.natures[session.Alchemy.nature(session, herb_id)]
		grid.add_child(ui.label(gives, 15, ui.INK))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	center.add_child(row)
	if not str(plan.recipe).is_empty():
		row.add_child(ui.button("按丹方配药", func() -> void: ui.choose_recipe(str(plan.recipe)), "放回丹方上的推荐药材，并配上合适的药引"))
	row.add_child(ui.button("配药引", func() -> void: session.Alchemy.fit_guide(session, ui.alchemy_plan); ui.render(), "从行囊里挑一味寒热相合、药力够的最便宜灵草作药引"))

## How many pills at once.
static func _batch(ui, center: VBoxContainer, plan: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	center.add_child(row)
	row.add_child(ui.label("一炉", 17, ui.GOLD))
	for delta: int in [-1, 1]:
		var change: Button = ui.button("−" if delta < 0 else "+", func() -> void:
			ui.alchemy_plan.batch = clampi(int(ui.alchemy_plan.get("batch", 1)) + delta, 1, int(ui.session.content.alchemy_data.batch_most))
			ui.render())
		change.custom_minimum_size = Vector2(34, 30)
		change.disabled = int(plan.get("batch", 1)) <= 1 if delta < 0 else int(plan.get("batch", 1)) >= int(ui.session.content.alchemy_data.batch_most)
		row.add_child(change)
		if delta < 0:
			row.add_child(ui.label("%d 枚" % int(plan.get("batch", 1)), 16))
	row.add_child(ui.label("药材与丹炉耐久按枚数加倍", 14, ui.MUTED))

## The furnaces to choose from: those carried and the place's own.
static func _furnaces(ui, center: VBoxContainer, plan: Dictionary) -> void:
	var session = ui.session
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	center.add_child(row)
	row.add_child(ui.label("丹炉", 17, ui.GOLD))
	var chosen: Dictionary = session.Alchemy.furnace(session, plan)
	for option: Dictionary in session.Alchemy.furnaces(session):
		var item_id := str(option.item)
		var words := "%s · %s" % [option.name, session.Alchemy.tier_name(session, int(option.grade))]
		words += (" · 耐久 %d/%d" % [int(option.durability), int(session.content.alchemy_data.wear.durability)]) if int(option.durability) >= 0 else " · 借用不耗耐久"
		var choice: Button = ui.button(words, func() -> void: ui.set_alchemy("furnace", item_id), "一枚丹至多放 %d 份药材；炼比丹炉低一品的丹耗 1 耐久，同品耗 2，每高一品耗 40" % (int(session.content.alchemy_data.capacity_base) + int(option.grade)))
		ui.mark_chosen(choice, item_id == str(chosen.item))
		row.add_child(choice)

## What the herbs give against what the recipe asks, the 寒热, the portions, the 药渣 and the wear.
static func _assessment(ui, center: VBoxContainer, plan: Dictionary, chances: Dictionary) -> void:
	var session = ui.session
	var rules: Dictionary = session.content.alchemy_data
	var given: Dictionary = chances.assess
	var words: Array[String] = []
	for role: String in ["main", "aux"]:
		var names: Dictionary = rules.main_natures if role == "main" else rules.aux_natures
		var asked: Dictionary = session.Alchemy.recipe(session, str(plan.recipe)).get(role, {}) if not str(plan.recipe).is_empty() else {}
		for nature_id: String in given[role]:
			words.append("%s %d%s" % [names[nature_id], int(given[role][nature_id]), (" / %d" % int(asked[nature_id])) if asked.has(nature_id) else ""])
		for nature_id: String in asked:
			if not given[role].has(nature_id):
				words.append("%s 0 / %d" % [names[nature_id], int(asked[nature_id])])
	center.add_child(ui.label("药性　" + ("　".join(words) if not words.is_empty() else "尚未放药"), 16, ui.INK))
	var heat := "寒 %d 种、热 %d 种，药引须%s性" % [int(given.cold), int(given.hot), rules.natures[given.wanted]]
	if not str(given.guide.nature).is_empty():
		heat += "；所放药引%s性、药力 %d" % [rules.natures[given.guide.nature], int(given.guide.power)]
	heat += "　·　%s" % ("寒热相济" if bool(given.balanced) else "寒热不平")
	center.add_child(ui.label(heat, 15, ui.INK if bool(given.balanced) else WARN))
	var lines: Array[String] = ["每枚 %d / %d 份" % [session.Alchemy.portions(plan), session.Alchemy.capacity(session, plan)]]
	if int(chances.dregs) > 0:
		lines.append("药渣 %d 份" % int(chances.dregs))
	if int(chances.wear) > 0:
		lines.append("丹炉耐久 -%d" % int(chances.wear))
	if str(chances.outcome) == "pill":
		lines.append("成丹：%s" % session.content.item(str(chances.pill)).name)
	elif not given.conflict.is_empty():
		lines.append("辅药%s与%s相克，必成废丹" % [rules.aux_natures[given.conflict[0]], rules.aux_natures[given.conflict[1]]])
	elif str(given.recipe).is_empty() and str(plan.recipe).is_empty():
		lines.append("药性对不上任何丹方")
	center.add_child(ui.label("　·　".join(lines), 15, ui.GOLD if str(chances.outcome) == "pill" else WARN))

## The fire, and a 控火符 when one is carried.
static func _fire(ui, center: VBoxContainer, plan: Dictionary) -> void:
	var session = ui.session
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	center.add_child(row)
	row.add_child(ui.label("火候", 17, ui.GOLD))
	var fires: Dictionary = session.content.alchemy_data.fires
	for fire_id: String in fires:
		var picked := fire_id
		var choice: Button = ui.button(str(fires[fire_id].name), func() -> void: ui.set_alchemy("fire", picked), str(fires[fire_id].get("text", "")))
		ui.mark_chosen(choice, str(plan.fire) == fire_id)
		row.add_child(choice)
	for aid_id: String in session.Alchemy.aids(session):
		var aid: Dictionary = session.content.item(aid_id)
		var using := str(plan.get("aid", "")) == aid_id
		var picked := "" if using else aid_id
		var toggle: Button = ui.button("%s%s（余 %d）" % ["已贴" if using else "贴一张", aid.name, session.item_count(aid_id)], func() -> void: ui.set_alchemy("aid", picked), str(aid.description))
		row.add_child(toggle)

## The 洞府's field: every plot, what to plant, what has ripened, and improving the field.
static func render_field(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var grade: Dictionary = session.Alchemy.field_grade(session)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	center.add_child(heading)
	_decoration(heading, "spirit_field")
	heading.add_child(ui.label("洞府灵田 · %s" % grade.name, 26, ui.GOLD))
	var growing: int = session.Alchemy.planted(session)
	heading.add_child(ui.label("%d 块 · 灵气 %d · 每株多收 %d" % [int(grade.plots), session.Alchemy.field_qi(session), int(grade.bonus)], 15, ui.MUTED))
	center.add_child(ui.paragraph("田里的灵气由种着的几块平分：种得越少，每株长得越快（至多快到 %d 倍）。灵田不靠运气，长成便能收；品级越高灵气越足、收得越多，洞府的灵眼与阵旗也添灵气。在灵田所在之处闭关，熟了的自会收下、照样再种，出关时一并收进行囊。眼下种着 %d 块，每块分得常数的 %d%%。" % [int(session.Alchemy.data(session).field.share_most) / int(session.Alchemy.data(session).field.standard), growing, int(round(session.Alchemy.share(session, maxi(1, growing)) * 100.0))]))
	var plots: Array = session.field_plots()
	for index: int in plots.size():
		_plot(ui, center, index, plots[index])
	center.add_child(HSeparator.new())
	var next: Dictionary = session.Alchemy.next_grade(session)
	if next.is_empty():
		center.add_child(ui.label("灵田已是最好的了。", 16, ui.MUTED))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	var stage: Array = next.stage
	row.add_child(ui.label("扩建为%s：%d 块，灵气 %d，每株多收 %d。需%s，%d 灵石、%d 贡献" % [next.name, int(next.plots), int(next.qi), int(next.bonus), session.content.realm_title(int(stage[0]), int(stage[1])), int(next.cost.stones), int(next.cost.contribution)], 15, ui.INK))
	var reason: String = session.Alchemy.upgrade_block(session)
	var go: Button = ui.button("扩建灵田", func() -> void: ui.run(session.upgrade_field), reason if not reason.is_empty() else "翻整灵田、引来灵泉")
	go.disabled = not reason.is_empty()
	row.add_child(go)

static func _plot(ui, center: VBoxContainer, index: int, plot: Dictionary) -> void:
	var session = ui.session
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	center.add_child(row)
	var name: Label = ui.label("第 %d 块" % (index + 1), 17, ui.GOLD)
	name.custom_minimum_size.x = 70
	row.add_child(name)
	var at := index
	if plot.is_empty():
		row.add_child(ui.label("空着", 16, ui.MUTED))
		var any := false
		for herb_id: String in session.Alchemy.plantable(session):
			if session.item_count(herb_id) < 1:
				continue
			any = true
			var herb: Dictionary = session.content.item(herb_id)
			var planted := herb_id
			var days: int = session.Alchemy.ripe_day(session, {"herb": herb_id, "day": int(session.world.day)}, 1) - int(session.world.day)
			row.add_child(ui.button("种%s" % herb.name, func() -> void: ui.run(func() -> String: return session.plant(at, planted)), "用一株作种，%s后收 %d 株（种下后其余几块分得的灵气变少、长得慢些）" % [Calendar.duration_text(days), session.Alchemy.harvest_count(session, {"herb": herb_id})]))
		if not any:
			row.add_child(ui.label("行囊里没有能种的灵草。", 15, ui.MUTED))
		return
	var herb: Dictionary = session.content.item(str(plot.herb))
	var left: int = session.Alchemy.ripe_day(session, plot) - int(session.world.day)
	if left > 0:
		row.add_child(ui.label("%s · 还需 %s" % [herb.name, Calendar.duration_text(left)], 16, ui.INK))
		return
	row.add_child(ui.label("%s · 已长成" % herb.name, 16, ui.GOLD))
	row.add_child(ui.button("收获 %d 株" % session.Alchemy.harvest_count(session, plot), func() -> void: ui.run(func() -> String: return session.harvest(at)), "收下这一茬"))

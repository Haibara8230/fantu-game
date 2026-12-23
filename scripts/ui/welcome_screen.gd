extends RefCounted
## The start screen over the interface: the title (title_view.gd), then a new journey in three steps
## (opening.gd) — 灵根 on a ring of the five elements, 来历 (a ready-made life), 道号 with the difficulty —
## or, under 自定义, page by page: the points, the roots and one entry on each page of talents.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Talents = preload("res://scripts/core/talents.gd")
const TalentCards = preload("res://scripts/ui/talent_cards.gd")
const TitleView = preload("res://scripts/ui/title_view.gd")
const RootWheel = preload("res://scripts/ui/root_wheel.gd")
const Opening = preload("res://scripts/core/opening.gd")
## The kinds of effect a talent page can be filtered by, each by the modifiers that make it.
const EFFECTS := {
	"修炼": ["cultivation", "retreat_days", "fresh_days", "breakthrough", "grade", "mind_need"],
	"斗法": ["attack", "defense", "damage_all", "damage_metal", "damage_wood", "damage_water", "damage_fire", "damage_earth", "max_hp", "max_qi", "orb_draw", "orb_cap", "orb_first", "orb_metal", "orb_wood", "orb_water", "orb_fire", "orb_earth"],
	"悟性心境": ["insight", "study", "mind_gain", "demon", "sense"],
	"寿元养伤": ["lifespan", "rest"],
	"机缘行路": ["boon", "encounter", "travel", "favor"],
	"丹药采集": ["pill", "pill_cooldown", "alchemy", "gather"],
	"钱财": ["stones", "sell", "buy"],
}

static func build(ui) -> void:
	var session = ui.session
	var welcome_layer := ColorRect.new()
	ui.welcome_layer = welcome_layer
	welcome_layer.z_index = 20
	ui.status_label.visible = false
	welcome_layer.color = Color(0.025, 0.045, 0.055, 0.97)
	welcome_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(welcome_layer)
	TitleView.backdrop(ui, welcome_layer)
	# Over the choosing the mountains darken, so that the scroll stays the brightest thing.
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.color = Color(0.03, 0.07, 0.09, 0.42)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	welcome_layer.add_child(veil)
	# The skip box lives on the overview page; none until it is drawn.
	ui.skip_intro = null
	var scroll := ScrollContainer.new()
	scroll.name = "Choosing"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 14
	scroll.offset_bottom = -14
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	welcome_layer.add_child(scroll)
	var centered := CenterContainer.new()
	centered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centered.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(centered)
	var panel: PanelContainer = ui.panel()
	panel.custom_minimum_size.x = 1000
	centered.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 22)
	box.add_child(heading)
	heading.add_child(ui.label("新的旅程", 34, ui.GOLD))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(space)
	heading.add_child(ui.button("返回", func() -> void: show_title(ui), "回到开始画面"))
	var name_input := LineEdit.new()
	ui.name_input = name_input
	name_input.placeholder_text = "道号（最多 16 字）"
	name_input.max_length = 16
	name_input.custom_minimum_size.y = 46
	# Enter begins only from a complete choice; otherwise it shows the overview and what is missing.
	name_input.text_submitted.connect(func(_value: String) -> void:
		if Opening.block(session.content, ui.welcome_choice).is_empty():
			ui.embark()
		else:
			goto(ui, shown_pages(ui).size() - 1))
	box.add_child(name_input)
	# The choice survives the screen being built again (back from settings); a new one starts fresh.
	if ui.welcome_choice.is_empty():
		ui.welcome_choice = Opening.fresh(session.content)
		ui.welcome_page = 0
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	ui.welcome_body = body
	box.add_child(body)
	_render(ui)
	TitleView.build(ui, welcome_layer)
	# From within a journey 新旅程 has been asked for already.
	if ui.started:
		choose(ui)
	else:
		show_title(ui)

static func show_title(ui) -> void:
	_front(ui, true)

## 新的旅程: the choosing opens over the mountains.
static func choose(ui) -> void:
	_front(ui, false)

static func _front(ui, title: bool) -> void:
	ui.welcome_layer.get_node("TitleFront").visible = title
	ui.welcome_layer.get_node("Choosing").visible = not title
	ui.welcome_layer.get_node("Veil").visible = not title
	if title:
		for slip: Button in ui.welcome_layer.get_node("TitleFront/TitleSlips").get_children():
			if not slip.disabled:
				slip.grab_focus()
				return
	elif ui.name_input.visible:
		ui.name_input.grab_focus()

## The three steps of a new journey, unless 自定义 is chosen.
const STEPS: Array[Dictionary] = [{"id": "roots", "name": "一 · 灵根"}, {"id": "life", "name": "二 · 来历"}, {"id": "name", "name": "三 · 道号"}]

## The pages shown now: the three steps, or all of 自定义's.
static func shown_pages(ui) -> Array[Dictionary]:
	return pages(ui.session.content) if bool(ui.welcome_choice.get("custom", false)) else STEPS

## 自定义's pages in order: difficulty, roots, the talent pages, the overview.
static func pages(content) -> Array[Dictionary]:
	var found: Array[Dictionary] = [{"id": "difficulty", "name": "起点"}, {"id": "challenge", "name": "难度"}, {"id": "roots", "name": "灵根"}]
	for entry: Dictionary in Opening.data(content).pages:
		found.append({"id": str(entry.id), "name": str(entry.name)})
	found.append({"id": "summary", "name": "总览"})
	return found

## The roots and talents the journey will start with, kept on the interface for begin().
static func _sync(ui) -> void:
	var content = ui.session.content
	ui.welcome_roots = ui.welcome_choice.get("roots", []).duplicate()
	ui.welcome_born = Opening.born(content, ui.welcome_choice)

static func goto(ui, index: int) -> void:
	ui.welcome_page = clampi(index, 0, shown_pages(ui).size() - 1)
	_render(ui)

static func _render(ui) -> void:
	var content = ui.session.content
	_sync(ui)
	var body: VBoxContainer = ui.welcome_body
	ui.clear(body)
	var steps := HFlowContainer.new()
	steps.add_theme_constant_override("h_separation", 6)
	steps.add_theme_constant_override("v_separation", 6)
	body.add_child(steps)
	var custom := bool(ui.welcome_choice.get("custom", false))
	var all := shown_pages(ui)
	# The name is asked where it belongs: at the last step (自定义 keeps it over every page).
	ui.name_input.visible = custom or int(ui.welcome_page) == all.size() - 1
	for index: int in all.size():
		var at := index
		var step: Button = ui.button(str(all[index].name), func() -> void: goto(ui, at))
		step.toggle_mode = true
		step.button_pressed = index == int(ui.welcome_page)
		step.custom_minimum_size.y = 36
		steps.add_child(step)
	var gap := Control.new()
	gap.custom_minimum_size.x = 18
	steps.add_child(gap)
	var mode: Button = ui.button("回到三步" if custom else "自定义", func() -> void:
		ui.welcome_choice.custom = not custom
		goto(ui, 0), "回到灵根、来历、道号三步" if custom else "逐页挑选：天赋点、灵根、出身、体质、天资、性格与经历")
	mode.custom_minimum_size.y = 36
	steps.add_child(mode)
	var left: int = Opening.left(content, ui.welcome_choice)
	if custom:
		body.add_child(ui.label("天赋点 · 剩余 %d / %d" % [left, Opening.points(content, ui.welcome_choice)], 18, ui.GOLD if left >= 0 else Color("#e0574e")))
	var page: Dictionary = all[int(ui.welcome_page)]
	match str(page.id):
		"difficulty":
			_difficulty(ui, body)
		"challenge":
			_challenge(ui, body)
		"roots":
			_roots(ui, body)
		"life":
			_lives(ui, body)
		"name":
			_name_step(ui, body)
		"summary":
			_summary(ui, body)
		_:
			_talents(ui, body, str(page.id))
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	body.add_child(nav)
	if int(ui.welcome_page) > 0:
		nav.add_child(ui.button("上一页", func() -> void: goto(ui, int(ui.welcome_page) - 1)))
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(push)
	if int(ui.welcome_page) < all.size() - 1:
		var next: Button = ui.button("下一页", func() -> void: goto(ui, int(ui.welcome_page) + 1))
		next.custom_minimum_size = Vector2(180, 46)
		nav.add_child(next)

## 来历: a ready-made life, each a few talents that go together; none is a fair start too.
static func _lives(ui, body: VBoxContainer) -> void:
	var content = ui.session.content
	body.add_child(ui.paragraph("踏上仙途之前，你是谁？挑一个来历，或者什么都不带。"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	var taken: String = Opening.life_of(content, ui.welcome_choice)
	for life: Dictionary in Opening.data(content).lives:
		var id := str(life.id)
		var card: Button = ui.button(str(life.name), func() -> void:
			Opening.take_life(content, ui.welcome_choice, id)
			_render(ui), "\n".join(life.picks.values().map(func(talent: Variant) -> String: return TalentCards.tooltip(content, str(talent)))))
		card.toggle_mode = true
		card.button_pressed = id == taken
		card.custom_minimum_size = Vector2(300, 158)
		_life_face(ui, card, life)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
	var plain: Button = ui.button("寻常人家，什么都不带", func() -> void:
		ui.welcome_choice.picks = {}
		_render(ui))
	plain.toggle_mode = true
	plain.button_pressed = ui.welcome_choice.get("picks", {}).is_empty()
	body.add_child(plain)

## A life's card: the thing it is known by, its name, where one comes from and what that is good for.
static func _life_face(ui, card: Button, life: Dictionary) -> void:
	# The button's own words give way to the ones laid out on it.
	for part: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		card.add_theme_color_override(part, Color.TRANSPARENT)
	var face := HBoxContainer.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	face.add_theme_constant_override("separation", 10)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(face)
	var picture := TextureRect.new()
	picture.texture = ArtLibrary.texture("res://assets/art/lives/%s.png" % life.id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.custom_minimum_size.x = 92
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(words)
	words.add_child(ui.label(str(life.name), 21, ui.GOLD))
	for line: Array in [[life.text, ui.INK], [life.line, Color("#9cc9a4")]]:
		var told: Label = ui.paragraph(str(line[0]), line[1])
		told.add_theme_font_size_override("font_size", 14)
		words.add_child(told)

## The last step: how hard duels are, what one is and brings, and off.
static func _name_step(ui, outer: VBoxContainer) -> void:
	var content = ui.session.content
	var beside := HBoxContainer.new()
	beside.add_theme_constant_override("separation", 26)
	outer.add_child(beside)
	var frame: Dictionary = ArtLibrary.actor_frame("hero", "idle")
	if not frame.is_empty():
		var atlas := AtlasTexture.new()
		atlas.atlas = frame.texture
		atlas.region = frame.region
		var figure := TextureRect.new()
		figure.texture = atlas
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		figure.custom_minimum_size = Vector2(270, 340)
		figure.flip_h = not bool(frame.faces_right)
		beside.add_child(figure)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	beside.add_child(body)
	body.add_child(ui.paragraph("斗法的难易，一局定下便不能改。"))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	body.add_child(row)
	var chosen := str(ui.welcome_choice.get("challenge", Opening.Difficulty.default_id(content)))
	for entry: Dictionary in Opening.Difficulty.levels(content):
		var id := str(entry.id)
		var choice: Button = ui.button(str(entry.name), func() -> void:
			ui.welcome_choice.challenge = id
			_render(ui), str(entry.get("text", "")))
		choice.toggle_mode = true
		choice.button_pressed = chosen == id
		choice.custom_minimum_size.x = 96
		row.add_child(choice)
	body.add_child(ui.paragraph(str(Opening.Difficulty.level(content, chosen).get("text", "")), ui.MUTED))
	_summary(ui, body)

static func _difficulty(ui, body: VBoxContainer) -> void:
	var content = ui.session.content
	body.add_child(ui.paragraph("起点只决定开局的天赋点，不改别的规则；斗法的难易在下一页另选。"))
	for entry: Dictionary in Opening.data(content).difficulties:
		var id := str(entry.id)
		var choice: Button = ui.button("%s · %d 点　%s" % [entry.name, int(entry.points), entry.get("text", "")], func() -> void:
			ui.welcome_choice.difficulty = id
			_render(ui))
		choice.toggle_mode = true
		choice.button_pressed = str(ui.welcome_choice.get("difficulty", "")) == id
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.add_child(choice)

## 难度 (difficulty.gd): duels only, fixed for the journey.
static func _challenge(ui, body: VBoxContainer) -> void:
	var content = ui.session.content
	body.add_child(ui.paragraph("难度只管斗法：对手下手多重、多经打，每回合与开局吸几颗灵气；天劫、心魔也照此。一局定下便不能改。"))
	for entry: Dictionary in Opening.Difficulty.levels(content):
		var id := str(entry.id)
		var about := "%s · 对手伤害 ×%s、气血 ×%s　%s" % [entry.name, str(entry.foe_damage), str(entry.foe_hp), entry.get("text", "")]
		var choice: Button = ui.button(about, func() -> void:
			ui.welcome_choice.challenge = id
			_render(ui))
		choice.toggle_mode = true
		choice.button_pressed = str(ui.welcome_choice.get("challenge", Opening.Difficulty.default_id(content))) == id
		choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.add_child(choice)

## What a number of roots is like to live with.
const GRADE_WORDS := {1: "一条路走到黑，也走得最快", 2: "快，也还有个转圜", 3: "不快不慢，路子不缺", 4: "样样都沾，样样都慢", 5: "人都说修不成，偏有人不信"}

static func _roots(ui, body: VBoxContainer) -> void:
	var content = ui.session.content
	var spec: Dictionary = content.rules.spirit_roots
	var custom := bool(ui.welcome_choice.get("custom", false))
	body.add_child(ui.paragraph("先选品类，再点选对应个数的五行。灵根越少修炼越快，花的点数也越多；四灵根、伪灵根反倒返还点数。" if custom else "灵根越少，修炼越快，能用的灵气也越专一；灵根多，路子就宽。先选几行，再点选是哪几行。"))
	# The grades down the left, the ring of the elements beside them.
	var side := HBoxContainer.new()
	side.add_theme_constant_override("separation", 46)
	body.add_child(side)
	var kinds := VBoxContainer.new()
	kinds.add_theme_constant_override("separation", 6 if custom else 10)
	kinds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kinds.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(kinds)
	for grade: Dictionary in spec.grades:
		var count := int(grade.count)
		var price: int = Opening.root_cost(content, count)
		var kind: Button = ui.button("%s（%s · 修炼 ×%.2f）" % [grade.name, _price_text(price), float(grade.speed)] if custom else "%s · 修炼 ×%.2f" % [grade.name, float(grade.speed)], func() -> void:
			Opening.set_root_count(content, ui.welcome_choice, count)
			_render(ui))
		kind.toggle_mode = true
		kind.button_pressed = int(ui.welcome_choice.root_count) == count
		kind.text += "　" + str(GRADE_WORDS.get(count, ""))
		kind.alignment = HORIZONTAL_ALIGNMENT_LEFT
		kind.custom_minimum_size.y = 42 if custom else 50
		kinds.add_child(kind)
	var roots: Array = ui.welcome_choice.get("roots", [])
	var wheel := RootWheel.new(custom)
	wheel.roots = roots
	side.add_child(wheel)
	for element: String in spec.elements:
		var picked := element
		var toggle: Button = ui.button(str(spec.names[element]), func() -> void:
			Opening.toggle_root(content, ui.welcome_choice, picked)
			_render(ui))
		toggle.toggle_mode = true
		toggle.button_pressed = element in roots
		toggle.disabled = int(ui.welcome_choice.root_count) >= 5
		wheel.add(toggle, element)
	var count := int(ui.welcome_choice.root_count)
	if roots.size() == count:
		body.add_child(ui.label("灵根 · %s" % content.root_title(roots), 18, ui.GOLD))
	else:
		body.add_child(ui.label("还要选 %d 行。" % (count - roots.size()), 16, ui.MUTED))

static func _talents(ui, body: VBoxContainer, page_id: String) -> void:
	var content = ui.session.content
	var page: Dictionary = Opening.page(content, page_id)
	var roots: Array = ui.welcome_choice.get("roots", [])
	var picked := str(ui.welcome_choice.picks.get(page_id, ""))
	body.add_child(ui.paragraph("此页只选一样，或什么都不选。鼠标停留可看效果；缺陷返还点数，与灵根相关的只在有那一行灵根时出现。"))
	var all: Array[String] = Opening.offered(content, page_id, roots)
	var shown: Array = all.filter(func(id: String) -> bool: return id == picked or _passes(ui, page_id, id))
	_filters(ui, body, all.size(), shown.size())
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	body.add_child(flow)
	var plain: Button = ui.button("%s（0）" % page.plain, func() -> void:
		ui.welcome_choice.picks.erase(page_id)
		_render(ui))
	plain.toggle_mode = true
	plain.button_pressed = picked.is_empty()
	flow.add_child(plain)
	for id: String in shown:
		var entry := id
		var price: int = Opening.cost(content, id)
		var reason: String = "" if id == picked else Opening.pick_block(content, ui.welcome_choice, page_id, id)
		var tip: String = TalentCards.tooltip(content, id) + ("\n" + reason if not reason.is_empty() else "")
		var option: Button = ui.button("%s（%s）" % [Talents.definition(content, id).get("name", id), _price_text(price)], func() -> void:
			ui.welcome_choice.picks[page_id] = entry
			_render(ui), tip)
		option.toggle_mode = true
		option.button_pressed = id == picked
		option.disabled = not reason.is_empty()
		option.add_theme_color_override("font_color", Color(str(Talents.tier_of(content, id).get("color", "#d6d0c2"))))
		flow.add_child(option)

## The filter row: by grade (缺陷 among them), by kind of effect, only what the points still allow.
static func _filters(ui, body: VBoxContainer, total: int, shown: int) -> void:
	var content = ui.session.content
	var filter: Dictionary = ui.welcome_filter
	var tiers := HFlowContainer.new()
	tiers.add_theme_constant_override("h_separation", 6)
	tiers.add_theme_constant_override("v_separation", 6)
	body.add_child(tiers)
	var grades: Array = [["", "全部品级", ui.INK]]
	for tier: Dictionary in content.talent_data.tiers:
		grades.append([str(tier.id), str(tier.name), Color(str(tier.color))])
	grades.append(["flaw", "缺陷", Color(str(content.talent_data.flaw.color))])
	for grade: Array in grades:
		var value := str(grade[0])
		var chip: Button = ui.button(str(grade[1]), func() -> void:
			ui.welcome_filter.tier = value
			_render(ui))
		chip.toggle_mode = true
		chip.button_pressed = str(filter.get("tier", "")) == value
		chip.custom_minimum_size.y = 34
		chip.add_theme_color_override("font_color", grade[2])
		tiers.add_child(chip)
	var effects := HFlowContainer.new()
	effects.add_theme_constant_override("h_separation", 6)
	effects.add_theme_constant_override("v_separation", 6)
	body.add_child(effects)
	for kind: String in [""] + EFFECTS.keys():
		var value := kind
		var chip: Button = ui.button("全部效果" if kind.is_empty() else kind, func() -> void:
			ui.welcome_filter.effect = value
			_render(ui))
		chip.toggle_mode = true
		chip.button_pressed = str(filter.get("effect", "")) == value
		chip.custom_minimum_size.y = 34
		effects.add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	var affordable := CheckBox.new()
	affordable.text = "只看点数够的"
	affordable.button_pressed = bool(filter.get("affordable", false))
	affordable.toggled.connect(func(on: bool) -> void:
		ui.welcome_filter.affordable = on
		_render(ui))
	row.add_child(affordable)
	row.add_child(ui.label("显示 %d / %d 项" % [shown, total], 15, ui.MUTED))

## Whether an entry passes the filter (the one taken is always shown).
static func _passes(ui, page_id: String, id: String) -> bool:
	var content = ui.session.content
	var filter: Dictionary = ui.welcome_filter
	var tier := str(filter.get("tier", ""))
	if not tier.is_empty():
		var flaw: bool = Talents.is_flaw(content, id)
		if (tier == "flaw") != flaw or (not flaw and str(Talents.definition(content, id).get("tier", "")) != tier):
			return false
	var kind := str(filter.get("effect", ""))
	if not kind.is_empty():
		var mods: Dictionary = Talents.definition(content, id).get("mods", {})
		if not EFFECTS.get(kind, []).any(func(key: String) -> bool: return int(mods.get(key, 0)) != 0):
			return false
	if bool(filter.get("affordable", false)) and Opening.pick_block(content, ui.welcome_choice, page_id, id).contains("不够"):
		return false
	return true

static func _summary(ui, body: VBoxContainer) -> void:
	var content = ui.session.content
	var choice: Dictionary = ui.welcome_choice
	var roots: Array = choice.get("roots", [])
	body.add_child(ui.label("%s · 难度%s · 灵根 %s" % [Opening.difficulty(content, str(choice.get("difficulty", ""))).get("name", ""), Opening.Difficulty.level(content, str(choice.get("challenge", Opening.Difficulty.default_id(content)))).get("name", ""), content.root_title(roots) if roots.size() == int(choice.root_count) else "未选全"], 18, ui.GOLD))
	var born: Dictionary = ui.welcome_born
	body.add_child(TalentCards.row(ui, content, born))
	# What the 出身 and the rest bring from home, spelled out before the journey begins.
	var brought: Array[String] = []
	for id: Variant in born.talents:
		var text: String = TalentCards.start_text(content, Talents.definition(content, str(id)).get("start", []))
		if not text.is_empty():
			brought.append(text)
	var stones := int(content.rules.starting_stones)
	for id: Variant in born.talents + born.flaws:
		stones += int(Talents.definition(content, str(id)).get("mods", {}).get("stones", 0))
	body.add_child(ui.paragraph("开局所带：灵石 %d%s" % [maxi(0, stones), "、" + "、".join(brought) if not brought.is_empty() else ""], ui.INK))
	if roots.size() == int(choice.root_count):
		var score := Talents.score(content, Talents.root_score(content, roots), born.talents + born.flaws)
		body.add_child(TalentCards.aptitude_label(ui, Talents.aptitude(content, score)))
	# The 入世 opening is played the first time; once finished, a new journey may skip it.
	ui.skip_intro = null
	if ui.intro_finished_once:
		var skip := CheckBox.new()
		skip.text = "跳过序章与入世经历（直接以散修身份自由行动）"
		body.add_child(skip)
		ui.skip_intro = skip
	var reason: String = Opening.block(content, choice)
	var begin_button: Button = ui.button("踏入仙途", ui.embark, reason)
	begin_button.disabled = not reason.is_empty()
	body.add_child(begin_button)
	if not reason.is_empty():
		body.add_child(ui.label(reason, 16, Color("#e0574e")))

static func _price_text(price: int) -> String:
	return "返还 %d" % -price if price < 0 else str(price)

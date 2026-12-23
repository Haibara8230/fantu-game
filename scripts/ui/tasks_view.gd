extends RefCounted
## 任务卷轴: what there is to aim for and to keep — current goals (goals.gd), the storylines under way,
## accepted commissions with their progress and deadline, the 传音 received, the appointments coming up,
## and the messages received lately.
const Calendar = preload("res://scripts/core/calendar.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const Goals = preload("res://scripts/ui/goals.gd")
const Chronicle = preload("res://scripts/core/chronicle.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")

# Turn-by-turn duel records stay in the 编年史; 消息 keeps what happened.
const QUIET := ["skill_attack", "skill_heal", "skill_guard", "defend", "enemy_attack", "battle_start", "spar_start"]
const MESSAGE_COUNT := 80

## 消息: what has reached the player lately, newest first under its date — notices, 传音, world news,
## outcomes — so nothing that passed during a retreat or a stay is lost once its notice fades.
static func render_messages(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var entries: Array = session.chronicle.entries.filter(func(entry: Dictionary) -> bool: return not str(entry.id) in QUIET)
	entries = entries.slice(-MESSAGE_COUNT)
	entries.reverse()
	center.add_child(ui.label("近来消息 · 最近 %d 条，更早的在「编年史」" % entries.size(), 15, ui.MUTED))
	var important := true
	center.add_child(ui.label("要事与传音", 18, ui.GOLD))
	for row: Dictionary in preload("res://scripts/ui/experience_text.gd").messages(session, entries):
		if important and not row.important:
			important = false
			center.add_child(ui.label("日常与故人近况", 18, ui.MUTED))
		var date := Calendar.short_text(int(row.day)) + " · " if int(row.day) >= 0 else ""
		center.add_child(ui.paragraph(date + str(row.text), ui.GOLD if row.important else ui.INK))
	center.add_child(ui.button("查看完整编年史", func() -> void: ui.set_view("chronicle")))

static func render_goals(ui) -> void:
	var center: VBoxContainer = ui.center
	var current: Array[Dictionary] = Goals.displayed(ui)
	if current.is_empty():
		center.add_child(ui.paragraph("眼下没有特别的目标，随心修行便是。"))
		return
	for goal: Dictionary in current:
		center.add_child(_goal_slip(ui, goal))

## One goal on a slip of paper: what kind it is, the words, and at the right the way there and the mark
## that puts it first.
static func _goal_slip(ui, goal: Dictionary) -> PanelContainer:
	var session = ui.session
	var goal_id := str(goal.id)
	var tracked: bool = ui.tracked_goal == goal_id
	var waiting: bool = goal.get("state", "ready") == "waiting"
	var slip := PanelContainer.new()
	slip.name = "Goal_" + goal_id.validate_node_name()
	slip.add_theme_stylebox_override("panel", UiSkin.paper(tracked))
	if waiting:
		slip.modulate = Color(1, 1, 1, 0.72)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	slip.add_child(row)
	var kind: Array = ["剧情", Color("#8a3b2c")] if goal_id.begins_with("story:") else (["等候", Color("#2f6a62")] if goal_id.begins_with("scene:") else ["修行", Color("#7a5a22")])
	var seal := PanelContainer.new()
	seal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	seal.add_theme_stylebox_override("panel", ui.style(kind[1], kind[1], 6))
	seal.add_child(ui.label("\n".join(str(kind[0]).split("")), 15, Color("#f5ecd6")))
	row.add_child(seal)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	words.add_child(ui.label(("暂缓 · " if waiting else "") + str(goal.title), 20, UiSkin.PAPER_TITLE))
	words.add_child(ui.paragraph(str(goal.text), UiSkin.PAPER_INK))
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 172
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	if goal_id.begins_with("fortune:"):
		var clue_id := goal_id.trim_prefix("fortune:")
		side.add_child(ui.button("追寻线索", func() -> void: ui.run(func() -> String: return session.Fortune.pursue(session, clue_id))))
	var place := Goals.place_of(session, goal)
	if not waiting and not place.is_empty() and place != str(session.player.location) and session.location_visible(place):
		var path: Array[String] = []
		path.assign(session.Journey.preview(session, place).path)
		if not path.is_empty():
			side.add_child(ui.button("去%s · %d 日" % [session.content.locations[place].name, session.path_days(path)], func() -> void: ui.map_to(place), "打开舆图，去处已经选好"))
	var mark: Button = ui.button("追踪中" if tracked else "追踪", func() -> void:
		ui.tracked_goal = "" if tracked else goal_id
		ui.render(), "再按一次取消追踪" if tracked else "追踪的目标排在最前，其他目标仍然保留")
	if tracked:
		ui.tint(mark, ui.GOLD)
	side.add_child(mark)
	return slip

## A slip with somebody's face on the left (or none), the words in the middle and buttons at the right:
## returns {"slip", "words", "side"}.
static func _note(ui, person_id: String = "", chosen: bool = false) -> Dictionary:
	var slip := PanelContainer.new()
	slip.add_theme_stylebox_override("panel", UiSkin.paper(chosen))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	slip.add_child(row)
	if not person_id.is_empty():
		var face: Control = PeopleView.portrait(ui, person_id, ui.session.person(person_id), Vector2(68, 85))
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)
	var side := VBoxContainer.new()
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	return {"slip": slip, "words": words, "side": side}

## The way to a place, days and all, when it is known and not here.
static func _way(ui, side: Control, place: String) -> void:
	var session = ui.session
	if place.is_empty() or place == str(session.player.location) or not session.location_visible(place):
		return
	var path: Array[String] = []
	path.assign(session.Journey.preview(session, place).path)
	if path.is_empty():
		return
	var go: Button = ui.button("去%s · %d 日" % [session.content.locations[place].name, session.path_days(path)], func() -> void: ui.map_to(place), "打开舆图，去处已经选好")
	go.custom_minimum_size.x = 172
	side.add_child(go)

## What a commission is about, at the head of its slip: the goods asked for, or the one to be fought.
static func _picture(row: Control, session, quest: Dictionary) -> void:
	var picture: Texture2D = null
	if quest.has("item"):
		picture = ArtLibrary.item_icon(session.content, session.content.item(str(quest.item)))
	elif quest.has("enemy") or quest.has("wanted"):
		var frame: Dictionary = ArtLibrary.actor_frame(str(quest.enemy if quest.has("enemy") else quest.wanted.enemy), "idle")
		if not frame.is_empty():
			var cut := AtlasTexture.new()
			cut.atlas = frame.texture
			cut.region = frame.region
			picture = cut
	if picture == null:
		return
	var image := TextureRect.new()
	image.texture = picture
	image.custom_minimum_size = Vector2(72, 72)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(image)
	row.move_child(image, 0)

## How far along a storyline is: a bead for each of its steps, those behind filled in.
static func _beads(done: int, count: int) -> Control:
	var beads := Control.new()
	beads.custom_minimum_size = Vector2(count * 20.0, 18)
	beads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beads.draw.connect(func() -> void:
		beads.draw_line(Vector2(8, 9), Vector2(8 + (count - 1) * 20.0, 9), Color("#a8966d"), 2.0)
		for index: int in count:
			var at := Vector2(8 + index * 20.0, 9)
			beads.draw_circle(at, 6.5, Color("#8a3b2c") if index < done else (Color("#d9a441") if index == done else Color("#c9bb98")))
			beads.draw_arc(at, 6.5, 0, TAU, 20, UiSkin.PAPER_INK, 1.4, true))
	return beads

static func render_quests(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	if session.player.get("quests", []).is_empty():
		center.add_child(ui.paragraph("没有接下的委托。执事堂与坊市长街贴有委托告示。"))
		return
	for quest: Dictionary in session.player.quests:
		var progress := ""
		if quest.has("enemy"):
			progress = " %d/%d" % [int(quest.progress), int(quest.count)]
		elif quest.has("item"):
			progress = " %d/%d" % [mini(session.item_count(quest.item), int(quest.count)), int(quest.count)]
		elif quest.has("place"):
			progress = " · 已巡视" if int(quest.progress) > 0 else " · 未去"
		var note := _note(ui)
		center.add_child(note.slip)
		_picture(note.words.get_parent(), session, quest)
		note.words.add_child(ui.label(session.commission_text(quest).title + progress, 20, UiSkin.PAPER_TITLE))
		var board: Dictionary = session.content.commission_data.boards[quest.board]
		var left := int(quest.deadline) - int(session.world.day)
		note.words.add_child(ui.paragraph("限 %s（还有 %d 日）· 交付于%s · 赏灵石 %d" % [Calendar.short_text(int(quest.deadline)), maxi(0, left), board.name, int(quest.reward.stones)], Color("#8a3b2c") if left <= 15 else UiSkin.PAPER_INK))
		var where: String = session.Commissions.whereabouts(session, quest)
		if not where.is_empty():
			note.words.add_child(ui.paragraph(where, UiSkin.PAPER_INK))
		for place: String in session.Commissions.grounds(session, quest).slice(0, 2):
			_way(ui, note.side, place)

## 剧情: the storylines under way with the step at hand (or what they wait for), then those finished.
static func render_stories(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var finished: Array[String] = []
	var any := false
	for story_id: String in session.content.storylines:
		var definition: Dictionary = session.content.storylines[story_id]
		var state: String = session.story_state(story_id)
		if state in ["done", "closed"]:
			finished.append("%s%s" % [definition.title, "（作罢）" if state == "closed" else ""])
			continue
		if state != "active":
			continue
		var step: Dictionary = Goals.described_step(session, session.story_step(story_id))
		var giver: String = session.content.people[definition.giver].name
		var line := ""
		if session.story_at(story_id, str(step.id)) and step.has("goal"):
			line = str(step.goal)
		elif step.has("wait_days"):
			line = "暂无吩咐。%s若有事，自会传音。" % giver
		else:
			line = "时机未到。"
		any = true
		var note := _note(ui, str(definition.giver))
		center.add_child(note.slip)
		note.words.add_child(ui.label("%s · %s" % [definition.title, giver], 20, UiSkin.PAPER_TITLE))
		note.words.add_child(ui.paragraph(line, UiSkin.PAPER_INK))
		if definition.steps.size() > 1:
			note.words.add_child(_beads(int(session.world.storylines[story_id].step), definition.steps.size()))
		if session.story_at(story_id, str(step.id)):
			_way(ui, note.side, str(step.get("place", "")))
	if not any:
		center.add_child(ui.paragraph("眼下没有托付在身的事。与重要人物多打交道，或许会有人求到你头上。"))
	if not finished.is_empty():
		center.add_child(ui.label("已了之事", 16, ui.MUTED))
		center.add_child(ui.paragraph("、".join(finished)))

## 传音: the letters received, newest first; those unread when the inbox was opened are marked.
static func render_letters(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	_render_invites(ui)
	var letters: Array = session.world.get("letters", [])
	if letters.is_empty():
		center.add_child(ui.paragraph("还没有收到传音。与人交情深了（相熟）会互留传音符，往后对方有事、有约、有喜，都会传音过来。"))
		return
	var fresh: int = ui.letters_fresh
	for index: int in range(letters.size() - 1, -1, -1):
		var letter: Dictionary = letters[index]
		var person: Dictionary = session.person(str(letter.npc))
		var mark := "新 · " if index >= letters.size() - fresh else ""
		var note := _note(ui, str(letter.npc), not mark.is_empty())
		center.add_child(note.slip)
		note.words.add_child(ui.label("%s%s · %s" % [mark, person.get("name", letter.npc), Calendar.short_text(int(letter.day))], 18, UiSkin.PAPER_TITLE))
		note.words.add_child(ui.paragraph(Chronicle.letter_text(letter, session.content), UiSkin.PAPER_INK))

## Friends' appointments and requests that wait for an answer: where to find them and by when; silver
## asked for can be lent or refused from here.
static func _render_invites(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var invites: Array = session.open_invites()
	if invites.is_empty():
		return
	center.add_child(ui.label("待 回 复", 18, ui.GOLD))
	for invite: Dictionary in invites:
		var person: Dictionary = session.person(str(invite.npc))
		var where: String = session.npc_location(str(invite.npc))
		var place: String = session.content.locations[where].name if not where.is_empty() else "行踪不明"
		var until := "，限 %s" % Calendar.short_text(int(invite.deadline)) if invite.has("deadline") else ""
		var line := ""
		match str(invite.kind):
			"spar":
				line = "%s约你切磋（此刻在%s%s）" % [person.name, place, until]
			"help":
				line = "%s求%s×%d（此刻在%s%s）" % [person.name, session.content.item(invite.item).name, int(invite.count), place, until]
			"outing":
				line = "%s约你同去%s采药%s" % [person.name, session.content.locations[invite.place].name, until]
			"loan":
				line = "%s想借 %d 灵石，半年后还一倍半%s" % [person.name, int(invite.amount), until]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		center.add_child(row)
		var text: Label = ui.label(line, 16, ui.INK)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		if invite.kind == "loan":
			var invite_id: String = invite.id
			var lend: Button = ui.button("借给他", func() -> void: ui.run(func() -> String: return session.answer_loan(invite_id, true)), "若他半年内故去，这笔钱便收不回来")
			lend.disabled = int(session.player.stones) < int(invite.amount)
			row.add_child(lend)
			row.add_child(ui.button("婉拒", func() -> void: ui.run(func() -> String: return session.answer_loan(invite_id, false)), "好感略减"))
	center.add_child(HSeparator.new())

## When this life runs out, and the appointments coming up.
static func render_upcoming(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	center.add_child(ui.label("寿元尽于历元 %d 年" % Calendar.year(session.lifespan_end_day()), 16, ui.MUTED))
	# 思绪 not absorbed in time are gone (dao.gd).
	var lost: Dictionary = session.Dao.next_lost(session)
	if not lost.is_empty():
		center.add_child(ui.label("感悟 · %s道 %d 点（%s）于 %s 散去，闭关感悟可吸收" % [session.content.dao_data.paths[str(lost.path)], int(lost.amount), str(lost.from), Calendar.short_text(int(lost.until))], 16, Color("#e3c08a")))
	var soon: Array[Dictionary] = session.upcoming()
	if soon.is_empty():
		center.add_child(ui.paragraph("近期没有约定。"))
		return
	center.add_child(_year_strip(ui, soon))
	for entry: Dictionary in soon:
		var place: String = session.content.locations[entry.location].name
		var state := "进行中" if int(entry.from) <= int(session.world.day) else "始于 " + Calendar.short_text(int(entry.from))
		var note := _note(ui, "", int(entry.from) <= int(session.world.day))
		center.add_child(note.slip)
		note.words.add_child(ui.label("%s · %s" % [entry.title, place], 20, UiSkin.PAPER_TITLE))
		var wait := int(entry.from) - int(session.world.day)
		note.words.add_child(ui.paragraph("%s，至 %s%s" % [state, Calendar.short_text(int(entry.to)), "　还有 %s" % Calendar.duration_text(wait) if wait > 0 else ""], UiSkin.PAPER_INK))
		_way(ui, note.side, str(entry.location))

## The twelve months from now on a strip of paper: where today stands, and when each appointment is held.
static func _year_strip(ui, soon: Array[Dictionary]) -> Control:
	var session = ui.session
	var today := int(session.world.day)
	var first := today - posmod(today, Calendar.DAYS_PER_MONTH)
	var span := Calendar.DAYS_PER_MONTH * 12
	var held: Array[Dictionary] = []
	for entry: Dictionary in soon:
		if int(entry.from) < first + span and int(entry.to) >= first:
			held.append(entry)
	var strip := PanelContainer.new()
	strip.name = "YearStrip"
	strip.add_theme_stylebox_override("panel", UiSkin.paper(false, 14.0))
	var sheet := Control.new()
	var rows := clampi(held.size(), 1, 4)
	sheet.custom_minimum_size = Vector2(0, 40 + rows * 28)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(sheet)
	var font: Font = ui.get_theme_default_font()
	sheet.draw.connect(func() -> void:
		var month := sheet.size.x / 12.0
		var colors: Array[Color] = [Color("#7fae7a"), Color("#d08a4a"), Color("#c25a45"), Color("#7e9fc0")]
		for index: int in 12:
			var number := posmod(first / Calendar.DAYS_PER_MONTH + index, 12)
			var tint := colors[number / 3]
			sheet.draw_rect(Rect2(month * index, 0, month, sheet.size.y), Color(tint, 0.14 if index % 2 else 0.22))
			sheet.draw_line(Vector2(month * index, 0), Vector2(month * index, sheet.size.y), Color(UiSkin.PAPER_INK, 0.25), 1.0)
			var name := "%d月" % (number + 1)
			sheet.draw_string(font, Vector2(month * index + 6, 19), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiSkin.PAPER_INK)
		sheet.draw_line(Vector2(0, 28), Vector2(sheet.size.x, 28), Color(UiSkin.PAPER_INK, 0.5), 1.5)
		for index: int in held.size():
			var entry := held[index]
			var y := 36.0 + (index % rows) * 28.0
			var from := clampf(float(int(entry.from) - first) / span, 0.0, 1.0) * sheet.size.x
			var to := clampf(float(int(entry.to) + 1 - first) / span, 0.0, 1.0) * sheet.size.x
			var bar := Rect2(from, y, maxf(8.0, to - from), 22)
			sheet.draw_rect(bar, Color("#8a3b2c"))
			var width := font.get_string_size(str(entry.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var x := bar.end.x + 7 if bar.end.x + 9 + width < sheet.size.x else bar.position.x - width - 7
			sheet.draw_string(font, Vector2(x, y + 16), str(entry.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiSkin.PAPER_TITLE)
		var now := float(today - first) / span * sheet.size.x
		sheet.draw_line(Vector2(now, 0), Vector2(now, sheet.size.y), Color("#2f6a62"), 2.5)
		sheet.draw_colored_polygon(PackedVector2Array([Vector2(now - 7, sheet.size.y), Vector2(now + 7, sheet.size.y), Vector2(now, sheet.size.y - 10)]), Color("#2f6a62")))
	return strip

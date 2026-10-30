extends RefCounted
## 论道 (debate.gd): first the topics — every 道 both know, the other's 道境 against the player's, how
## many topics and what each brings at the 灵感 held — then the game of cards: the topics asked, the
## hand, merging two of a level and laying down a card good enough. Rules are always read from Debate.
const PeopleView = preload("res://scripts/ui/people_view.gd")
const CARD := Vector2(78, 104)

static func _stage_name(ui, stage: int) -> String:
	return "未入门" if stage <= 0 else str(ui.session.content.dao_data.stages[stage - 1].name)

static func _head(ui, opponent_id: String, title: String) -> void:
	var session = ui.session
	var debate = session.Debate
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	ui.center.add_child(head)
	if not opponent_id.begins_with(debate.ELDER):
		head.add_child(PeopleView._portrait(ui, opponent_id, session.person(opponent_id), Vector2(72, 88)))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	words.add_child(ui.label(title, 26, ui.GOLD))
	var points: int = debate.inspiration(session)
	words.add_child(ui.label("灵感 %d / %d · 收益 ×%.2f" % [points, int(session.content.dao_data.inspiration.most), debate.scale_for(session.content, points)], 17, ui.INK))

## The topics: whom to debate on which 道, and why.
static func render_topics(ui) -> void:
	var session = ui.session
	var debate = session.Debate
	var opponent_id: String = ui.debate_with
	_head(ui, opponent_id, "论 道  ·  " + debate.name_of(session, opponent_id))
	ui.center.add_child(ui.paragraph("选一条双方都通晓的道。对方不精的道能多论几题；对方精通的道每题要更高的牌，论成所得也更多。灵感一局用尽，越多所得越多。"))
	var reason: String = debate.block(session, opponent_id)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	ui.center.add_child(list)
	for topic: Dictionary in debate.topics(session, opponent_id):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ui.style(Color(0.06, 0.1, 0.11, 0.85), Color("#4d5f55"), 10))
		list.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		row.add_child(line)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		var path_name := str(session.content.dao_data.paths[str(topic.path)])
		words.add_child(ui.label("%s道 · 对方%s · 你%s" % [path_name, _stage_name(ui, int(topic.theirs)), _stage_name(ui, int(topic.mine))], 19, ui.GOLD))
		words.add_child(ui.paragraph("论题 %d 条，每条要%s级牌；每论成一条得%s道感悟 %d" % [int(topic.count), session.Calendar.DIGITS[int(topic.need)], path_name, int(topic.each)], ui.INK))
		var path := str(topic.path)
		var start: Button = ui.button("论此道", func() -> void: begin(ui, path), reason)
		start.disabled = not reason.is_empty()
		start.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(start)
	if not reason.is_empty():
		ui.center.add_child(ui.paragraph(reason, ui.MUTED))
	ui.center.add_child(ui.button("返回", func() -> void: leave(ui)))

static func begin(ui, path: String) -> void:
	var reason: String = ui.session.Debate.begin(ui.session, ui.debate_with, path)
	ui.debate_pick = -1
	if not reason.is_empty():
		ui.notice(reason)
	ui.render()

static func leave(ui) -> void:
	var opponent_id: String = ui.debate_with
	ui.debate_with = ""
	if opponent_id.begins_with(ui.session.Debate.ELDER):
		ui.set_view("dao")
	else:
		ui.open_person(opponent_id)

## The game under way.
static func render_game(ui) -> void:
	var session = ui.session
	var debate = session.Debate
	var game: Dictionary = session.lundao
	var path_name := str(session.content.dao_data.paths[str(game.path)])
	_head(ui, str(game.with), "论 道  ·  %s · %s道" % [debate.name_of(session, str(game.with)), path_name])
	var rounds := int(debate.rules(session.content).rounds)
	ui.center.add_child(ui.label("第 %d / %d 回合 · 论成 %d / %d" % [int(game.round), rounds, int(game.done), int(game.count)], 18, ui.INK))
	# The topics asked: each wants a card of their 道境 or above.
	var asked := HBoxContainer.new()
	asked.add_theme_constant_override("separation", 10)
	ui.center.add_child(asked)
	for index: int in int(game.count):
		var made: bool = index < int(game.done)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(118, 64)
		slot.add_theme_stylebox_override("panel", ui.style(Color("#2c2a1c") if made else Color(0.06, 0.1, 0.11, 0.85), ui.GOLD if made else Color("#4d5f55"), 8))
		asked.add_child(slot)
		var words: Label = ui.label("论题%s\n%s" % [session.Calendar.DIGITS[index + 1], "成" if made else "要%s级" % session.Calendar.DIGITS[int(game.need)]], 16, ui.GOLD if made else ui.INK)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(words)
	ui.center.add_child(ui.paragraph("点两张同级的牌合成高一级（得悟道值）；点够级的牌立论。每回合发 %d 张，手牌至多 %d 张，多出的低级牌散去。" % [int(debate.rules(session.content).draw), int(debate.rules(session.content).hand)]))
	var hand := HBoxContainer.new()
	hand.name = "DebateHand"
	hand.add_theme_constant_override("separation", 8)
	ui.center.add_child(hand)
	for index: int in game.hand.size():
		var level := int(game.hand[index])
		var color: Color = session.content.rarity_color(level - 1)
		var card: Button = ui.button("%s\n%s" % [path_name, session.Calendar.DIGITS[level]], func() -> void: pick(ui, index))
		card.name = "DebateCard%d" % index
		card.custom_minimum_size = CARD
		card.add_theme_font_size_override("font_size", 22)
		var picked: bool = index == ui.debate_pick
		card.add_theme_stylebox_override("normal", ui.style(Color("#22382f") if picked else Color("#14282c"), color, 8))
		card.add_theme_stylebox_override("hover", ui.style(Color("#1d3434"), color, 8))
		ui.tint(card, color)
		hand.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	ui.center.add_child(row)
	var last: bool = int(game.round) >= rounds or int(game.done) >= int(game.count)
	row.add_child(ui.button("结束论道（%d 日）" % int(debate.rules(session.content).days) if last else "下一回合", func() -> void:
		ui.debate_pick = -1
		ui.run(func() -> String: return debate.next_round(session))
		if session.lundao.is_empty():
			leave(ui)))
	row.add_child(ui.button("起身离去（不计）", func() -> void:
		debate.abandon(session)
		ui.debate_pick = -1
		ui.render(), "什么也不花，什么也不得。"))

## A card clicked: one good enough is laid down; otherwise it is picked, and a second of its level
## merges with it.
static func pick(ui, index: int) -> void:
	var session = ui.session
	var game: Dictionary = session.lundao
	var reason := ""
	if int(game.hand[index]) >= int(game.need) and int(game.done) < int(game.count):
		reason = session.Debate.present(session, index)
		ui.debate_pick = -1
	elif ui.debate_pick == index:
		ui.debate_pick = -1
	elif ui.debate_pick >= 0 and ui.debate_pick < game.hand.size() and int(game.hand[ui.debate_pick]) == int(game.hand[index]):
		reason = session.Debate.merge(session, ui.debate_pick, index)
		ui.debate_pick = -1
	else:
		ui.debate_pick = index
	if not reason.is_empty():
		ui.notice(reason)
	ui.render()

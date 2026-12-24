extends RefCounted
## A pending event with its choices, a story moment, a realm reached and the end of a life with its
## major milestones. An event's or story's illustration fills the screen behind them (main.gd).
const Later = preload("res://scripts/ui/later.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const ConditionText = preload("res://scripts/ui/condition_text.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Settings = preload("res://scripts/ui/settings.gd")
const Mood = preload("res://scripts/ui/mood.gd")

static func render_event(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var definition: Dictionary = session.pending_definition()
	var beats: Array = session.Events.scene(session)
	_prop(ui, thing(session))
	if not beats.is_empty():
		_stand(ui, beats)
		if ui.scene_step < beats.size():
			_render_beat(ui, beats, str(definition.title), session.pending_event.hash())
			return
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 20)
	center.add_child(title_row)
	title_row.add_child(ui.label(definition.title, 30, ui.GOLD))
	var where := str(session.content.locations[session.player.location].name)
	title_row.add_child(ui.label("往%s的路上" % where if str(definition.get("trigger", "")) == "route" else where, 16, ui.MUTED))
	# An event raised with values (an avenger's name, an outlaw's) shows them in its words.
	var values: Dictionary = session.pending_event.get("values", {})
	var text: Label = ui.paragraph(session.Events.telling(session), ui.INK)
	center.add_child(text)
	ui.type_out(text, "event|%d" % session.pending_event.hash())
	if str(session.pending_event.id) == "victory_terms":
		var release := CheckBox.new()
		release.text = "今后普通遭遇战获胜后默认放行"
		release.button_pressed = session.auto_release
		release.toggled.connect(func(on: bool) -> void:
			session.auto_release = on
			Settings.save_state(ui))
		center.add_child(release)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 10)
	center.add_child(choices)
	for choice: Dictionary in definition.choices:
		# A school the player's roots cannot feed (paths.gd) is not a choice at all.
		# Nor is what only a memory of the player's makes possible ("quiet") spoken of without it.
		if (bool(choice.get("quiet", false)) or choice.get("conditions", []).any(func(condition: Dictionary) -> bool: return condition.has("path_open"))) and not session.choice_available(choice):
			continue
		var choice_id: String = choice.id
		var label := str(choice.label).format(values) + ("（此选将结束这一生）" if bool(choice.get("final", false)) else "")
		var option: Button = ui.button(label, func() -> void: ui.choose(choice_id), ConditionText.missing(session, choice.get("conditions", [])))
		option.disabled = not session.choice_available(choice)
		choices.add_child(option)
		if option.disabled:
			choices.add_child(ui.paragraph(ConditionText.missing(session, choice.get("conditions", [])), ui.MUTED))

## One line of a scene: who says it, the words, and on. A click on 继续, Space or Enter goes on; Esc goes
## straight to the choice.
static func _render_beat(ui, beats: Array, title: String, telling: int) -> void:
	var beat: Dictionary = beats[ui.scene_step]
	var who := str(beat.get("who", ""))
	var speaker_name := str(beat.get("name", ""))
	if who == "me":
		speaker_name = str(ui.session.player.name)
	elif not who.is_empty():
		speaker_name = str(ui.session.person(who).name)
	var heading: Label = ui.label(speaker_name if not speaker_name.is_empty() else title, 24 if not speaker_name.is_empty() else 20, ui.GOLD if not speaker_name.is_empty() else ui.MUTED)
	ui.center.add_child(heading)
	var words: Label = ui.paragraph(str(beat.text), ui.INK)
	words.add_theme_font_size_override("font_size", 21)
	words.custom_minimum_size.y = 62
	ui.center.add_child(words)
	ui.type_out(words, "scene|%d|%d" % [telling, ui.scene_step])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	ui.center.add_child(row)
	var on: Button = ui.button("继续", ui.scene_on, "空格或回车")
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(on)
	row.add_child(ui.button("直接看抉择" if ui.story.is_empty() else "略过", ui.scene_skip, "Esc"))

## Those of the scene who have spoken so far stand in it, the one speaking in full light; the last two at
## most, the first to come on the right.
static func _stand(ui, beats: Array) -> void:
	var cast: Array[String] = []
	var places := {}
	for index: int in mini(ui.scene_step + 1, beats.size()):
		# Moved elsewhere (`art`), the scene leaves behind those who stood in it.
		if beats[index].has("art"):
			cast.clear()
			places.clear()
		var who := _shown(beats[index])
		if who.is_empty() or who == "me" or ArtLibrary.standing(who) == null:
			continue
		if not places.has(who):
			places[who] = places.size() % 2
		cast.erase(who)
		cast.append(who)
	# A stranger's words, or one's own, leave everybody standing in the shade.
	var speaking := ""
	if ui.scene_step < beats.size():
		var line: Dictionary = beats[ui.scene_step]
		speaking = _shown(line) if line.has("figure") else str(line.get("name", _shown(line)))
	var shown := {}
	for index: int in range(cast.size() - 1, -1, -1):
		if not shown.has(places[cast[index]]):
			shown[places[cast[index]]] = cast[index]
	for side: int in shown:
		_figure(ui, shown[side], side, speaking.is_empty() or speaking == shown[side])
		if speaking == shown[side]:
			_feel(ui, ui.scene_layer.get_child(-1), shown[side], side, str(beats[ui.scene_step].get("mood", "")))

## The one speaking stirs, with a mark of what they feel; the move is made once a line.
static func _feel(ui, picture: Control, person_id: String, side: int, kind: String) -> void:
	var mood := Mood.new()
	mood.kind = kind
	mood.head = ArtLibrary.standing_head(person_id)
	mood.facing = -1 if side == 0 else 1
	var line := "%d|%d" % [ui.scene_event.hash(), ui.scene_step]
	if ui.get_meta("felt", "") == line:
		mood.time = 5.0
	ui.set_meta("felt", line)
	picture.add_child(mood)

## What stands in the pending event's scene: the thing it is about, or whoever is met there with a blade in hand.
static func thing(session) -> Dictionary:
	var event_id := str(session.pending_event.get("id", ""))
	var values: Dictionary = session.pending_event.get("values", {})
	var place := "road" if event_id in ["grudge_ambush", "bounty_hunter"] else str(values.get("ground", session.player.get("location", "")))
	match event_id:
		"victory_terms":
			return ArtLibrary.foe_prop(str(values.get("enemy", "")), "hit", place, true)
		"grudge_ambush":
			return ArtLibrary.foe_prop(str(session.Feuds.pending(session).get("enemy", "")), "prepare", place)
		"bounty_hunter":
			return ArtLibrary.foe_prop(session.Renown.hunter_enemy(session), "idle", place)
	return ArtLibrary.event_prop(event_id)

## The thing met on the way stands on the ground of its scene, right above the scroll. The ground is drawn
## larger and higher than elsewhere, for its horizon to show behind the thing and not behind the scroll.
const GROUND_SCALE := 1.42
## Where the ground begins in those pictures, from their top.
const HORIZON := 0.655
static func _prop(ui, prop: Dictionary) -> void:
	if prop.is_empty():
		return
	var ground := TextureRect.new()
	ground.texture = ArtLibrary.texture(ArtLibrary.prop_ground(prop))
	ground.name = "PropGround"
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.modulate = Color(str(prop.get("tint", "#ffffff")))
	ui.scene_layer.add_child(ground)
	var shadow := Control.new()
	shadow.name = "PropShadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.scene_layer.add_child(shadow)
	var picture := TextureRect.new()
	picture.texture = prop.picture if prop.has("picture") else ArtLibrary.texture(str(prop.texture))
	picture.name = "Prop"
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.scene_layer.add_child(picture)
	shadow.draw.connect(func() -> void:
		if bool(prop.get("floats", false)):
			return
		shadow.draw_set_transform(Vector2(picture.position.x + picture.size.x * 0.5, picture.position.y + picture.size.y * 0.965), 0.0, Vector2(1.0, 0.11))
		shadow.draw_circle(Vector2.ZERO, picture.size.x * float(prop.get("shadow", 0.54)), Color(0.05, 0.07, 0.08, 0.42)))
	var stand := func() -> void:
		if not is_instance_valid(picture) or not picture.is_inside_tree():
			return
		var foot: float = ui.window.position.y - 16.0
		var tall := minf(ui.size.y * float(prop.height), foot - 14.0)
		var wide: float = tall * picture.texture.get_width() / picture.texture.get_height()
		picture.position = Vector2((ui.size.x - wide) * 0.5, foot - tall)
		picture.size = Vector2(wide, tall)
		var horizon := float(prop.get("horizon", HORIZON))
		var deep := maxf(ui.size.y * GROUND_SCALE, (ui.size.y - foot) / (1.0 - horizon))
		ground.size = Vector2(deep * ui.size.x / ui.size.y, deep)
		ground.position = Vector2((ui.size.x - ground.size.x) * 0.5, foot - deep * horizon)
		shadow.queue_redraw()
	Later.run(picture, stand)
	# The scroll grows with its words; the thing keeps to its upper edge.
	ui.window.resized.connect(stand)
	picture.tree_exiting.connect(func() -> void: ui.window.resized.disconnect(stand))

## Whose figure a line belongs to: someone outside the people table names their picture (`figure`).
static func _shown(beat: Dictionary) -> String:
	return str(beat.get("figure", beat.get("who", "")))

static func _figure(ui, person_id: String, side: int, lit: bool) -> void:
	var picture := TextureRect.new()
	picture.texture = ArtLibrary.standing(person_id)
	picture.name = "Standing" + str(side)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var middle := 0.75 if side == 0 else 0.25
	picture.anchor_left = middle
	picture.anchor_right = middle
	picture.anchor_top = 0.12
	picture.anchor_bottom = 0.86
	picture.offset_left = -240.0
	picture.offset_right = 240.0
	# They face each other: the portraits look to the right.
	picture.flip_h = side == 0
	picture.modulate = Color.WHITE if lit else Color(0.5, 0.54, 0.58)
	ui.scene_layer.add_child(picture)

## A moment that needed no choice but deserves a look (the serpent breaking out), until 继续.
static func render_story(ui) -> void:
	var center: VBoxContainer = ui.center
	var story: Dictionary = ui.story
	var beats: Array = ui.scene_lines()
	if not beats.is_empty():
		_stand(ui, beats)
		if ui.scene_step < beats.size():
			_render_beat(ui, beats, str(story.title), ui.scene_event.hash())
			return
	center.add_child(ui.label(str(story.title), 30, ui.GOLD))
	var text: Label = ui.paragraph(str(story.text), ui.INK)
	var person_id := speaker(ui)
	if not person_id.is_empty() and ArtLibrary.standing(person_id) != null:
		_figure(ui, person_id, 0, true)
		center.add_child(ui.label(ui.session.person(person_id).name, 18, ui.GOLD))
		center.add_child(text)
	elif not person_id.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		center.add_child(row)
		row.add_child(PeopleView.portrait(ui, person_id, ui.session.person(person_id), Vector2(128, 160)))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		words.add_child(ui.label(ui.session.person(person_id).name, 18, ui.GOLD))
		words.add_child(text)
	else:
		center.add_child(text)
	ui.type_out(text, "story|%d" % int(story.get("mark", 0)))
	var on: Button = ui.button("继续", ui.close_story)
	if not bool(story.get("dream", false)):
		center.add_child(on)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(on)
	row.add_child(ui.button("略过这个梦", ui.wake))

## A realm reached: its name large, a few lines of what it feels like, and what it brought, until 确定.
static func render_ceremony(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	if ui.ceremony.get("failed", false):
		_render_failure(ui)
		return
	var realm: Dictionary = session.content.realm(int(ui.ceremony.realm))
	var before: Dictionary = ui.ceremony.before
	center.add_child(_gap(44.0))
	var title: Label = ui.label(str(realm.name), 96, ui.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	var text: Label = ui.paragraph(str(realm.get("breakthrough_text", "")), ui.INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 18)
	center.add_child(text)
	ui.type_out(text, "ceremony|%d" % int(ui.ceremony.realm))
	var stage: Label = ui.label(session.realm_name(), 22, ui.GOLD)
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(stage)
	var core: Dictionary = session.core_grade()
	var nascent: Dictionary = session.nascent_grade()
	var grade: Dictionary = nascent if not nascent.is_empty() else (core if not core.is_empty() else session.foundation_grade())
	if int(ui.ceremony.get("grade", -1)) >= 0 and not grade.is_empty():
		var top := 3 if not nascent.is_empty() else (7 if not core.is_empty() else 3)
		var named: Label = ui.label(("元婴 · %s" if not nascent.is_empty() else ("金丹 · %s" if not core.is_empty() else "根基 · %s")) % grade.name, 26, Color("#e59d52") if int(ui.ceremony.grade) >= top else ui.INK)
		named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(named)
	center.add_child(HSeparator.new())
	for gain: String in ["气血上限 %d → %d" % [int(before.max_hp), int(session.player.max_hp)], "灵力上限 %d → %d" % [int(before.max_qi), int(session.player.max_qi)], "寿元 %d → %d 年" % [int(before.lifespan), session.lifespan()]]:
		var line: Label = ui.label(gain, 20)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(line)
	center.add_child(HSeparator.new())
	# What opened with the realm (unlocks.gd).
	for piece: Dictionary in ui.ceremony.get("news", []):
		var opened: Label = ui.paragraph("%s　%s" % [str(piece.title), str(piece.text)], ui.INK)
		opened.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(opened)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(row)
	var done: Button = ui.button("确定", ui.close_ceremony)
	done.custom_minimum_size.x = 200
	row.add_child(done)

static func _gap(high: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size.y = high
	return gap

## A breakthrough that failed: what it cost, until 确定.
static func _render_failure(ui) -> void:
	var center: VBoxContainer = ui.center
	var session = ui.session
	center.add_child(_gap(44.0))
	var title: Label = ui.label("冲 关 失 败", 72, Color("#c9877a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)
	var text: Label = ui.paragraph(str(ui.ceremony.text), ui.INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 18)
	center.add_child(text)
	center.add_child(HSeparator.new())
	var before: Dictionary = ui.ceremony.get("before", {})
	var told: Array[String] = []
	if before.has("xp"):
		told.append("修为 %d → %d" % [int(before.xp), int(session.player.xp)])
	told.append("气血 %d / %d" % [int(session.player.hp), int(session.player.max_hp)])
	var lessons := int(session.player.get("lessons", 0))
	if lessons > 0:
		told.append("前车之鉴　下次突破把握 +%d" % (lessons * int(session.Breakthrough.rules(session).lesson.bonus)))
	for words: String in told:
		var line: Label = ui.label(words, 20, ui.GOLD if words.begins_with("前车") else ui.INK)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(line)
	center.add_child(HSeparator.new())
	var next: Label = ui.paragraph("养好经脉，补回修为，再备些突破之物，下回仍有机会。")
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(next)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(row)
	var done: Button = ui.button("确定", ui.close_ceremony)
	done.custom_minimum_size.x = 200
	row.add_child(done)

## An ending's title and its first words, centred, clear of the frame's corners.
static func _ending_head(ui, center: VBoxContainer, title: String, words: String) -> void:
	var heading: Label = ui.label(title, 30, ui.GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(heading)
	var line: Label = ui.paragraph(words, ui.INK)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(line)

static func render_ending(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	if session.at_brink():
		# Once in a life the end waits: to sit in peace, or to defy fate.
		_ending_head(ui, center, "大 限 将 至", "%s，%s，寿元已尽，享年 %d 岁。气机一点点散去，是就此坐化，还是强提最后一口真元，逆冲死关？" % [session.player.name, session.realm_name(), session.age()])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		center.add_child(row)
		var years := int(session.content.rules.longevity.defy_years)
		var defy: Button = ui.button("逆天续命 · 约 %d%% 成算" % int(round(session.defy_chance() * 100.0)), func() -> void: ui.run(session.defy_fate), "成则续命 %d 年，经脉重创须将养许久；败则此生就此终结。一生只此一次。" % years)
		defy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(defy)
		var rest: Button = ui.button("就此坐化", func() -> void: ui.run(session.accept_end), "平静地走完这一生")
		rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rest)
		return
	if str(session.ended.get("kind", "")) == "ascension":
		_ending_head(ui, center, "白 日 飞 升", "%s，%s，享年 %d 岁，踏天河而去，大道得成。%s" % [session.player.name, session.realm_name(), session.age(), session.Ascension.ending_text(session)])
	elif str(session.ended.get("kind", "")) == "story":
		_ending_head(ui, center, "此 生 已 了", "%s，%s，%d 岁。%s" % [session.player.name, session.realm_name(), session.age(), str(session.ended.get("text", ""))])
		if ui.choice_store.has_save():
			center.add_child(ui.button("读取抉择前存档", ui.load_choice, "回到做这个抉择之前"))
	elif str(session.ended.get("kind", "")) == "fallen":
		_ending_head(ui, center, "斗 法 陨 落", "%s，%s，在一场死斗中落败，陨落时 %d 岁。" % [session.player.name, session.realm_name(), session.age()])
		if ui.trial_store.has_save():
			var back: Button = ui.button("读取劫前存档", ui.load_trial, "回到这场死斗开打之时")
			center.add_child(back)
	else:
		_ending_head(ui, center, "此 生 已 尽", "%s，%s，享年 %d 岁。" % [session.player.name, session.realm_name(), session.age()])
	center.add_child(ui.label("生 平", 16, ui.GOLD))
	for entry: Dictionary in session.chronicle.entries:
		if entry.major:
			center.add_child(ui.paragraph("【%s】%s" % [Calendar.short_text(int(entry.day)), session.chronicle.format(entry, session.content)]))
	center.add_child(ui.paragraph("可按 %s 读取手动存档，或开启新旅程。" % Settings.key_name(ui, "load"), ui.GOLD))

## Only a known storyline author or an explicitly supplied speaker receives a portrait.
static func speaker(ui) -> String:
	var explicit := str(ui.story.get("speaker", ""))
	if ui.session.content.people.has(explicit):
		return explicit
	var event_id := str(ui.story.get("event", ""))
	if event_id.begins_with("story:"):
		var story_id := event_id.get_slice(":", 1)
		return str(ui.session.content.storylines.get(story_id, {}).get("giver", ""))
	return ""

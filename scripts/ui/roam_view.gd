extends RefCounted
## 神游太虚 (spells.gd), a tab of the retreat scroll from 化神: the 仙术 held and what each does in the
## 飞升天劫, what the next roam would bring, roaming, facing one's phantom (感应), and asking the elder of
## the sect here for a 秘术.
const WARN := Color("#e3c08a")

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var spells = session.Spells
	var rule: Dictionary = spells.data(session)
	center.add_child(ui.label("神 游 太 虚", 26, ui.GOLD))
	center.add_child(ui.paragraph("化神之后，可在可闭关之处神游太虚：每次 %d 日，肉身照样修行，领悟或加深一门仙术。仙术只在飞升天劫里用，每门每场一次。天地凭合道之道，最深到那条道的道境；秘术向各宗长老或化神的人请教，神游加深；感应要与己身幻象斗一场，剩下的气血越多越深。" % int(rule.roam.days)))
	var block: String = spells.roam_block(session)
	if int(session.player.realm) < session.content.realms.size() - 1 or session.player.get("deity", {}).is_empty():
		center.add_child(ui.paragraph("唯有化神方能神游太虚。", WARN))
		return
	center.add_child(ui.label("仙 术", 18, ui.GOLD))
	var held: Array = spells.keys(session)
	if held.is_empty():
		center.add_child(ui.label("还没有一门仙术。", 15, ui.MUTED))
	for key: String in held:
		center.add_child(ui.label("%s · 第 %d / %d 层 · %s" % [spells.name_of(session, key), spells.level(session, key), int(rule.most), spells.effect_text(session, key)], 16, ui.INK))
	var next: String = spells.next_roam(session)
	var about := "下一次神游：%s升到第 %d 层（%s）。" % [spells.name_of(session, next), spells.level(session, next) + 1, spells.effect_text(session, next, spells.level(session, next) + 1)] if not next.is_empty() else "神游已无仙术可进：天地已到合道之道的道境，秘术已到顶或还没学到。去请教秘术，或与幻象一斗。"
	center.add_child(ui.paragraph(about))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 10)
	center.add_child(actions)
	var go: Button = ui.button("神游太虚 · %d 日" % int(rule.roam.days), func() -> void: ui.run(session.roam), block if not block.is_empty() else about)
	go.disabled = not block.is_empty()
	actions.add_child(go)
	var face: String = spells.phantom_block(session)
	var mirror: Button = ui.button("照见己身幻象", func() -> void: ui.run(session.face_phantom), face if not face.is_empty() else "与己身幻象斗一场：胜了，剩下的气血越多，感应越深；比上回差则不变。眼下感应第 %d 层。" % spells.level(session, "sense"))
	mirror.disabled = not face.is_empty()
	actions.add_child(mirror)
	var sect: String = session.Sect.here(session)
	if not sect.is_empty():
		var why: String = spells.elder_block(session, sect)
		var asked := sect
		var elder: Button = ui.button("请教%s长老秘术 · %d 日" % [session.Sect.name_of(session, sect), int(rule.secret.days)], func() -> void: ui.run(func() -> String: return session.ask_spell(asked)), why if not why.is_empty() else "长老传你一门秘术：%s。" % spells.effect_text(session, spells.secret_key(sect), 1))
		elder.disabled = not why.is_empty()
		actions.add_child(elder)
	else:
		center.add_child(ui.paragraph("各宗山门的长老都懂秘术；名声到「侠名远播」，到山门便可请教。化神的人交情深了也肯传授。", ui.MUTED))
	_tribulation(ui, center)

## 千年天劫 (ascension.gd): when it falls, the way settled and what that way has made ready or lacks.
static func _tribulation(ui, center: VBoxContainer) -> void:
	var session = ui.session
	var ascension = session.Ascension
	center.add_child(HSeparator.new())
	center.add_child(ui.label("天 劫", 18, ui.GOLD))
	var due: int = ascension.due(session)
	if due >= 0:
		var years := maxi(0, (due - int(session.world.day)) / session.Calendar.DAYS_PER_YEAR)
		center.add_child(ui.label("还有 %d 年，落于历元 %d 年。到期在你所在之处落下，撑不过便身死道消；先去白鹭渡主动渡劫，失败只是养伤一年。" % [years, session.Calendar.year(due)], 15, ui.INK))
	var way: String = ascension.route(session)
	var settled := way if not way.is_empty() else "self"
	center.add_child(ui.label("通路：%s" % (str(ascension.rules(session).routes[way].name) if not way.is_empty() else "未定（到期按自寻通路渡劫）"), 15, ui.INK))
	for line: String in ascension.readiness(session, settled):
		center.add_child(ui.label(line, 15, ui.INK))

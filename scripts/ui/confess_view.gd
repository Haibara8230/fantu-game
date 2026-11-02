extends RefCounted
## 表白 (courtship.gd): the person's three questions by their temper, an answer picked for each, and the
## score as it stands — each part's points written out — before the confession is made.

static func render(ui) -> void:
	var session = ui.session
	var center: VBoxContainer = ui.center
	var person_id: String = ui.confess_with
	var someone: Dictionary = session.person(person_id)
	center.add_child(ui.label("表 白 · %s" % str(someone.get("name", "")), 26, ui.GOLD))
	center.add_child(ui.paragraph("%s性子%s。先答对方三问，再看好感、境界、年岁、名声与家底，合起来够了才肯结为道侣；不成要等一年，好感也会淡些。" % [str(someone.get("name", "")), str(someone.get("personality", ""))]))
	var asked: Array = session.Courtship.questions(session, person_id)
	for index: int in asked.size():
		center.add_child(ui.label("%d. %s" % [index + 1, str(asked[index][0])], 17, ui.INK))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		center.add_child(row)
		for pick: int in asked[index][1].size():
			var at := index
			var chosen := pick
			var answer: Button = ui.button(str(asked[index][1][pick][0]), func() -> void:
				ui.confess_answers[at] = chosen
				ui.render())
			answer.toggle_mode = true
			answer.button_pressed = int(ui.confess_answers[index]) == pick
			row.add_child(answer)
	var result: Dictionary = session.Courtship.score(session, person_id, ui.confess_answers)
	var lines: Array[String] = []
	for part: Array in result.parts:
		lines.append("%s %+d" % [str(part[0]), int(part[1])])
	center.add_child(ui.label("合计 %d / 需 %d：%s" % [int(result.total), int(result.need), "、".join(lines)], 16, ui.GOLD if int(result.total) >= int(result.need) else ui.MUTED))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	center.add_child(actions)
	var reason: String = session.Courtship.confess_block(session, person_id)
	var answered: bool = not ui.confess_answers.has(-1)
	var go: Button = ui.button("表白", func() -> void:
		var picked: Array = ui.confess_answers.duplicate()
		ui.close_overlay()
		ui.run(func() -> String: return session.confess(person_id, picked)), reason if not reason.is_empty() else ("三问都答了再说" if not answered else "说出口"))
	go.disabled = not reason.is_empty() or not answered
	actions.add_child(go)
	actions.add_child(ui.button("返回", ui.close_overlay))

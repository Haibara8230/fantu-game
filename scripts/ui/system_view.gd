extends RefCounted
## 系统: this life so far on a sheet of paper; beside it saving and loading by hand, a new journey, the
## settings and the keys.
const Settings = preload("res://scripts/ui/settings.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const Calendar = preload("res://scripts/core/calendar.gd")

static func render(ui) -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	ui.center.add_child(columns)
	_life(ui, columns)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 400
	side.add_theme_constant_override("separation", 10)
	columns.add_child(side)
	ui.save_button = ui.button("保存 " + Settings.key_name(ui, "save"), ui._save_manual, "手动存档，可随时读回这个时刻")
	ui.load_button = ui.button("读取 " + Settings.key_name(ui, "load"), ui._load_manual, "读取手动存档")
	var kept: int = ui.manual_store.saved_at()
	ui.load_button.disabled = kept < 0
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	side.add_child(grid)
	for entry: Button in [ui.save_button, ui.load_button, ui.button("新旅程", ui._ask_new_game), ui.button("设置", ui._open_settings)]:
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.custom_minimum_size.y = 46
		grid.add_child(entry)
	side.add_child(ui.paragraph("手动存档　%s\n自动存档　%s" % [_when(kept), _when(ui.auto_store.saved_at()) if ui.autosave_enabled else "已关闭"], ui.INK))
	side.add_child(ui.label("按键", 20, ui.GOLD))
	var hints: Dictionary = Settings.key_hints(ui)
	for line: Array in [[[hints.save], "保存"], [[hints.load], "读取"], [["Esc"], "关闭面板、取消配气"], [str(hints.skills).split(" / "), "斗法选招"], [[hints.end_turn], "确认、结束回合"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		side.add_child(row)
		for key: String in line[0]:
			row.add_child(_cap(ui, key))
		var use: Label = ui.label(str(line[1]), 15, ui.INK)
		use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		use.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(use)
	if not ui.audio.library.get("music_credits", []).is_empty():
		side.add_child(ui.button("配乐鸣谢", func() -> void: _show_music_credits(ui)))

## 此生: this life so far on one sheet of paper: who and since when, what has been done, and the last of
## the days worth remembering.
static func _life(ui, parent: HBoxContainer) -> void:
	var session = ui.session
	var sheet := PanelContainer.new()
	sheet.name = "LifeSheet"
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_theme_stylebox_override("panel", UiSkin.paper(false, 22.0))
	parent.add_child(sheet)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 8)
	sheet.add_child(words)
	var name: Label = ui.label(str(session.player.name), 34, UiSkin.PAPER_TITLE)
	name.add_theme_font_override("font", UiSkin.title_font())
	words.add_child(name)
	words.add_child(ui.label("%s · %s · %d 岁" % [session.realm_name(), session.root_title(), session.age()], 17, UiSkin.PAPER_INK))
	words.add_child(_rule())
	var tallies := GridContainer.new()
	tallies.columns = 4
	tallies.add_theme_constant_override("h_separation", 10)
	tallies.add_theme_constant_override("v_separation", 12)
	words.add_child(tallies)
	for pair: Array in tally(session):
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 0)
		tallies.add_child(cell)
		cell.add_child(ui.label(str(pair[0]), 26, Color("#8a3b2c")))
		cell.add_child(ui.label(str(pair[1]), 15, UiSkin.PAPER_INK))
	var closest := _closest(session)
	if not closest.is_empty():
		words.add_child(ui.paragraph(closest, UiSkin.PAPER_INK))
	words.add_child(_rule())
	words.add_child(ui.label("此生大事", 19, UiSkin.PAPER_TITLE))
	var major: Array = session.chronicle.entries.filter(func(entry: Dictionary) -> bool: return bool(entry.major))
	for entry: Dictionary in major.slice(-3):
		words.add_child(ui.paragraph("%s　%s" % [Calendar.short_text(int(entry.day)), session.chronicle.format(entry, session.content)], UiSkin.PAPER_INK))
	if major.is_empty():
		words.add_child(ui.paragraph("还没有。日子才刚开头。", UiSkin.PAPER_INK))

## What this life has come to in numbers: [[number, what of], …].
static func tally(session) -> Array:
	var deeds: Dictionary = session.player.get("deeds", {})
	var kinds: int = deeds.keys().filter(func(deed: String) -> bool: return deed.begins_with("win:")).size()
	return [[Calendar.duration_text(int(deeds.get("retreat_days", 0))) if int(deeds.get("retreat_days", 0)) > 0 else "未曾", "闭关"],
		["%d 场" % int(deeds.get("duel", 0)), "斗法"], ["%d 种" % kinds, "胜过的对手"], ["%d 位" % _acquainted(session), "相识的人"],
		["%d 件" % int(deeds.get("commission", 0)), "交付的委托"], ["%d 回" % int(deeds.get("gather", 0)), "采药"], ["%d 次" % int(deeds.get("help", 0)), "出手相助"], ["%d 门" % session.player.learned.size(), "学会的功法"]]

## Those the 相识 page shows by face: people of the story once met, and others with some feeling between.
static func _acquainted(session) -> int:
	return session.known_npcs().filter(func(person_id: String) -> bool: return session.favor(person_id) != 0 or not session.is_generated(person_id)).size()

## Who is dearest and which foe was met the most, or "".
static func _closest(session) -> String:
	var parts: Array[String] = []
	var dear := ""
	for person_id: String in session.known_npcs():
		if session.favor(person_id) > (session.favor(dear) if not dear.is_empty() else 19):
			dear = person_id
	if not dear.is_empty():
		parts.append("来往最深的是%s。" % session.person(dear).name)
	var often := ""
	var deeds: Dictionary = session.player.get("deeds", {})
	for deed: String in deeds:
		if deed.begins_with("win:") and session.content.enemies.has(deed.trim_prefix("win:")) and int(deeds[deed]) > (int(deeds[often]) if not often.is_empty() else 1):
			often = deed
	if not often.is_empty():
		parts.append("最常打的是%s，胜了 %d 回。" % [session.content.enemies[often.trim_prefix("win:")].name, int(deeds[often])])
	return "".join(parts)

static func _when(seconds: int) -> String:
	if seconds < 0:
		return "还没有"
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var at := Time.get_datetime_dict_from_unix_time(seconds + bias)
	return "%d 月 %d 日 %02d:%02d" % [at.month, at.day, at.hour, at.minute]

static func _rule() -> Control:
	var line := ColorRect.new()
	line.color = Color("#a8966d")
	line.custom_minimum_size.y = 1
	return line

## A key drawn as its cap.
static func _cap(ui, key: String) -> Control:
	var cap := PanelContainer.new()
	var face := StyleBoxFlat.new()
	face.bg_color = Color("#e9dfc4")
	face.border_color = Color("#6b5536")
	face.set_border_width_all(1)
	face.border_width_bottom = 4
	face.set_corner_radius_all(5)
	face.content_margin_left = 8
	face.content_margin_right = 8
	face.content_margin_top = 1
	face.content_margin_bottom = 3
	cap.add_theme_stylebox_override("panel", face)
	cap.add_child(ui.label(key, 14, UiSkin.PAPER_INK))
	return cap

## Credits travel in audio.json, so they are available in source builds and exported games alike.
static func _show_music_credits(ui) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "配乐鸣谢"
	dialog.ok_button_text = "关闭"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	for entry: Dictionary in ui.audio.library.get("music_credits", []):
		body.add_child(ui.label("%s · %s" % [entry.title, entry.author], 17, ui.GOLD))
		body.add_child(ui.paragraph(str(entry.changes)))
		var links := HBoxContainer.new()
		links.add_theme_constant_override("separation", 24)
		body.add_child(links)
		var source := LinkButton.new()
		source.text = "作品来源"
		source.pressed.connect(func() -> void: OS.shell_open(str(entry.source)))
		links.add_child(source)
		var license_link := LinkButton.new()
		license_link.text = str(entry.license)
		license_link.pressed.connect(func() -> void: OS.shell_open(str(entry.license_url)))
		links.add_child(license_link)
	ui.add_child(dialog)
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered(Vector2i(740, 480))

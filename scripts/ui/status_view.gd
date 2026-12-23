extends RefCounted
## 属性: the character page of the panel, after Mi Chang Sheng and Tale of Immortal — the full figure on
## the left with name, realm and standing; the attributes in groups in the middle (cultivation, body,
## lifespan, mind, roots and pills), each with a tooltip saying what it does; aptitude and talents,
## what is worn and the arts in use on the right, coloured by 品级.
const Calendar = preload("res://scripts/core/calendar.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const TalentCards = preload("res://scripts/ui/talent_cards.gd")
const WARN := Color("#e3c08a")
const BAD := Color("#e39a82")

static func render(ui) -> void:
	var session = ui.session
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 26)
	ui.center.add_child(columns)
	_figure(ui, columns)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.size_flags_stretch_ratio = 1.15
	middle.add_theme_constant_override("separation", 6)
	columns.add_child(middle)
	_cultivation(ui, middle)
	_body(ui, middle)
	_life(ui, middle)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)
	_roots(ui, right)
	_loadout(ui, right)

## The full figure, name, realm, lineage and standing in the sect.
static func _figure(ui, parent: HBoxContainer) -> void:
	var session = ui.session
	var p: Dictionary = session.player
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 250
	column.add_theme_constant_override("separation", 4)
	parent.add_child(column)
	var frame: Dictionary = ArtLibrary.actor_frame("hero", "idle")
	if not frame.is_empty():
		var atlas := AtlasTexture.new()
		atlas.atlas = frame.texture
		atlas.region = frame.region
		var figure := TextureRect.new()
		figure.texture = atlas
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		figure.custom_minimum_size = Vector2(250, 330)
		figure.flip_h = not bool(frame.faces_right)
		column.add_child(figure)
	var name_label: Label = ui.label(str(p.name), 28, ui.GOLD)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var realm: Label = ui.label(session.realm_name(), 19, ui.INK)
	realm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(realm)
	var standing: Label = ui.label("%s · %s传承" % [session.Sect.name_of(session, session.affiliation()) + str(session.sect_rank().name) if session.Sect.member(session) else ("散修 · %s" % ("副盟主" if session.League.deputy(session) else "散修盟") if session.League.member(session) else "散修"), session.content.sects[p.get("sect", "wanderer")].name], 15, ui.MUTED)
	standing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(standing)
	# 天骄榜 (tianji.gd): the seat on the scroll of the player's realm, else the best ever held.
	var scroll_id: String = session.Tianji.own_scroll(session)
	var seat: int = 0 if scroll_id.is_empty() else session.Tianji.rank(session, scroll_id)
	var fame := ""
	if seat > 0:
		fame = "%s第 %d" % [session.Tianji.scroll(session, scroll_id).name, seat]
	else:
		for held_id: String in session.Tianji.data(session).scrolls:
			if session.Tianji.best(session, held_id) > 0:
				fame = "曾列%s第 %d" % [session.Tianji.scroll(session, held_id).name, session.Tianji.best(session, held_id)]
	if not fame.is_empty():
		var ranked: Label = ui.label(fame, 15, ui.GOLD)
		ranked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(ranked)
	var purse: Label = ui.label("灵石 %d · 贡献 %d" % [int(p.stones), int(p.get("contribution", 0))], 15, ui.GOLD)
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(purse)

## A group heading.
## A section's name, with the cloud-scroll divider (assets/art/ui/divider.svg) under it.
static func _heading(ui, parent: VBoxContainer, title: String) -> void:
	if parent.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		parent.add_child(gap)
	parent.add_child(ui.label(title, 18, ui.GOLD))
	var line := TextureRect.new()
	line.texture = ArtLibrary.ui_icon("divider")
	line.custom_minimum_size = Vector2(0, 12)
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	line.modulate = Color(1, 1, 1, 0.8)
	parent.add_child(line)

## One attribute: its name, its value and what it means when the pointer rests on it.
static func _row(ui, parent: VBoxContainer, title: String, value: String, tooltip: String, color: Color = Color(0, 0, 0, 0)) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.tooltip_text = tooltip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	var name: Label = ui.label(title, 15, ui.MUTED)
	name.custom_minimum_size.x = 76
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	name.tooltip_text = tooltip
	row.add_child(name)
	var shown: Label = ui.label(value, 15, ui.INK if color.a == 0.0 else color)
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shown.mouse_filter = Control.MOUSE_FILTER_PASS
	shown.tooltip_text = tooltip
	row.add_child(shown)

static func _cultivation(ui, parent: VBoxContainer) -> void:
	var session = ui.session
	var p: Dictionary = session.player
	_heading(ui, parent, "修 为")
	ui.meter(parent, "修为", p.xp, maxi(1, maxi(int(p.xp), xp_goal(session))), ui.GOLD)
	_row(ui, parent, "修炼速度", "×%.2f · 每月闭关约 %d 修为" % [session.cultivation_speed(), session.cultivation_rate()], "灵根、心法与宝物、根基、宗门身份共同决定")
	if session.xp_limit() >= 0:
		_row(ui, parent, "历练", "%d / %d" % [int(p.insight), session.insight_needed()], "斗法、切磋、委托、奇遇积累历练，攒满可冲开下一个瓶颈")
		var vigor: Dictionary = session.content.rules.get("vigor", {})
		if not vigor.is_empty():
			_row(ui, parent, "精进", "%d / %d 日" % [session.Cultivation.vigor_days(session), int(vigor.most)], "胜过不弱于自己的对手，每场得 %d 日；精进在身时闭关修为 +%d%%，闭关一日耗一日" % [int(vigor.days), int(vigor.percent)])
	if session.at_bottleneck():
		_row(ui, parent, "瓶颈", "修为卡在瓶颈，闭关难进", "需外出历练，或服一枚破障丹", BAD)
	var grade: Dictionary = session.foundation_grade()
	var core: Dictionary = session.core_grade()
	if not grade.is_empty():
		_row(ui, parent, "根基", str(grade.name), "筑基时的根基品质；结丹前影响体魄与修炼速度，结丹时决定金丹品级的大半")
	if not core.is_empty():
		_row(ui, parent, "金丹", str(core.name), "结丹时凝成的灵珠数定下，影响体魄与修炼速度")
	var nascent: Dictionary = session.nascent_grade()
	if not nascent.is_empty():
		_row(ui, parent, "元婴", str(nascent.name), "结婴时剩下的意志定下，与金丹品级一并影响体魄与修炼速度")
	var deity: Dictionary = session.player.get("deity", {})
	if int(session.player.realm) >= 4 and not deity.is_empty():
		var gains: Dictionary = session.Deifying.gains(session.content, session.player)
		_row(ui, parent, "合道", "%s道 · 淬体 %d · 塑魂 %d" % [session.content.dao_data.paths[str(deity.dao)], int(deity.temper), int(deity.soul)], "化神时合道之道与关卡中的淬体、塑魂：气血上限 +%d、神识 +%d。%s" % [int(gains.max_hp), int(gains.sense), ("斗法中可展开%s：%s。" % [session.Domain.name_of(session), session.Domain.describe(session)]) if not session.Domain.path_of(session).is_empty() else ""])

static func _body(ui, parent: VBoxContainer) -> void:
	var session = ui.session
	var p: Dictionary = session.player
	_heading(ui, parent, "体 魄")
	ui.meter(parent, "气血", p.hp, p.max_hp, Color("#a96f66"))
	ui.meter(parent, "灵力", p.qi, p.max_qi, Color("#5f999b"))
	_row(ui, parent, "攻击加成", "+%d" % session.attack_bonus(), "每次神通伤害额外增加；随境界与宝物、天赋提升")
	_row(ui, parent, "减伤", "%d%%" % int(round(session.defense() * 100.0)), "受到的伤害减少，至多五成")
	var school: String = session.Schools.player(session)
	if not school.is_empty():
		var way: Dictionary = session.content.technique_data.schools[school]
		_row(ui, parent, "流派", str(way.name), str(way.text))
	_row(ui, parent, "神识", str(session.sense()), "随境界与天赋增长：识破洞府机关、看见暗格，看穿神识不及你的人的天赋")
	_row(ui, parent, "遁速", str(session.Combat.speed(session)), "随境界、天赋与属性丹增长：斗法中定先手与遁逃；属性丹加的遁速也让赶路快些")
	var elixirs: String = session.Elixirs.summary(session)
	if not elixirs.is_empty():
		_row(ui, parent, "属性丹", elixirs, "服下的属性丹累计所得：%s。同种丹越服越弱" % session.Elixirs.taken_text(session), ui.GOLD)
	var medicines: Array = session.Prebattle.pending(session)
	if not medicines.is_empty():
		_row(ui, parent, "战前药力", "、".join(medicines.map(func(id: String) -> String: return session.content.item(id).name)), "\n".join(medicines.map(func(id: String) -> String: return session.Prebattle.describe(session, id))), ui.GOLD)
	var toxin: int = session.toxin()
	var rule: Dictionary = session.content.alchemy_data.toxin
	_row(ui, parent, "丹毒", "%d / %d · 每日消退 %d" % [toxin, int(rule.limit), int(rule.decay_per_day)] + (" · 突破把握 -%d" % (toxin / int(rule.breakthrough_step)) if toxin >= int(rule.breakthrough_step) else "") + (" · 斗法每回合少吸 %d 颗灵气" % session.Alchemy.duel_short(session) if session.Alchemy.duel_short(session) > 0 else ""), "服凝气丹、属性丹等会积丹毒；积满便服不下，突破时也少几分把握；到 %d 起斗法每回合少吸灵气。突破大境界后丹毒只留一半" % int(rule.duel_from), ui.INK if toxin * 2 < int(rule.limit) else WARN)
	if session.Combat.wounded(session):
		_row(ui, parent, "外伤", "尚需将养 %s" % Calendar.duration_text(int(p.wound_until) - int(session.world.day)), "斗法留下的外伤：其间开打时气血至多七成半。服疗伤丹或到客栈歇一夜可治", BAD)
	if session.injured():
		_row(ui, parent, "内伤", "尚需将养 %s" % Calendar.duration_text(int(p.injury_until) - int(session.world.day)), "冲关受创或斗法落败所致，其间闭关收益减半", BAD)

static func _life(ui, parent: VBoxContainer) -> void:
	var session = ui.session
	var p: Dictionary = session.player
	_heading(ui, parent, "心 性 与 寿 元")
	var efficiency: int = session.retreat_efficiency()
	var mood := "平和" if efficiency >= 100 else ("浮躁" if efficiency >= 75 else "倦怠")
	var mind_percent: int = session.mind_percent()
	_row(ui, parent, "心境", "%d / %d · 闭关收益 %d%%" % [int(p.mind), session.mind_needed(), mind_percent], "阅历沉淀的定力；不及此境所需时闭关收益减半", ui.INK if mind_percent >= 100 else WARN)
	_row(ui, parent, "心神", "%s · 闭关收益 %d%%" % [mood, efficiency], "连日闭关心神渐倦；外出做些别的事可平复")
	_row(ui, parent, "闭关上限", Calendar.duration_text(session.retreat_cap()), "单次闭关至多这么久，随境界与心境放宽")
	_row(ui, parent, "年岁", "%d 岁 · 寿元 %d · 尽于历元 %d 年" % [session.age(), session.lifespan(), Calendar.year(session.lifespan_end_day())], "寿元耗尽此生便终；突破境界可增寿")
	var challenge: Dictionary = session.Difficulty.current(session)
	_row(ui, parent, "难度", str(challenge.name), "只管斗法：对手伤害 ×%s、气血 ×%s。%s" % [str(challenge.foe_damage), str(challenge.foe_hp), str(challenge.text)])
	# 千年天劫 (ascension.gd), from 化神 on.
	var due: int = session.Ascension.due(session)
	if due >= 0:
		_row(ui, parent, "天劫", "还有 %d 年 · 落于历元 %d 年" % [maxi(0, (due - int(session.world.day)) / Calendar.DAYS_PER_YEAR), Calendar.year(due)], "到期天劫在你所在之处落下，撑不过便身死道消；也可先去白鹭渡主动渡劫（失败只是养伤）。每展开一次领域提前 %d 年，避劫丹可推迟。" % int(session.Ascension.rules(session).domain_years))
	var fame: Dictionary = session.Renown.tier(session)
	var bounty: int = session.Renown.bounty(session)
	var fame_text := "%s · %d" % [fame.name, session.Renown.value(session)]
	if int(fame.get("price", 0)) > 0:
		fame_text += " · 店家加价 %d%%" % int(fame.price)
	if int(fame.get("reward", 0)) > 0:
		fame_text += " · 委托多赏 %d%%" % int(fame.reward)
	if bounty > 0:
		fame_text += " · 凶人榜赏格 %d 灵石" % bounty
	_row(ui, parent, "名声", fame_text, "天南的名声：办委托、帮人、拿下通缉犯会变好；威胁、劫杀、叛出师门、去鬼市销赃雇凶会变坏，每月向寻常回落一点。名声坏到一定地步，凶人榜挂出你的赏格，路上会有杀手来；杀退的人多了，再来的人便会掂量。", ui.INK if bounty <= 0 else WARN)
	var companion := str(session.world.get("companion", ""))
	if not companion.is_empty():
		_row(ui, parent, "道侣", str(session.person(companion).get("name", "")) + ("" if session.Bonds.companion_speed(session) > 0 else " · 已故"), "同修之人在世时，修炼速度 +%d%%；在洞府同修闭关收益 +%d%%，积下的精元下回在洞府闭关时化为修为、道侣同享。精元 %d；双修秘术：%s" % [int(session.content.bonds_data.companion.speed), int(round(session.Courtship.estate_rate(session) * 100.0)), int(session.player.get("jingyuan", 0)), "、".join(session.player.get("dual_arts", []).map(func(art: String) -> String: return str(session.content.bonds_data.companion.arts[art].name))) if not session.player.get("dual_arts", []).is_empty() else "无"])
	var sworn: Array = session.world.get("sworn", [])
	if not sworn.is_empty():
		_row(ui, parent, "结义", "、".join(sworn.map(func(person_id: String) -> String: return str(session.person(person_id).get("name", "")))), "结义兄弟姐妹在信赖时就肯应你的传音求援")
	var disciples: Array = session.world.get("disciples", [])
	if not disciples.is_empty():
		_row(ui, parent, "弟子", "、".join(disciples.map(func(person_id: String) -> String: return str(session.person(person_id).get("name", "")))), "每年可传道一次；弟子不时捎来灵石")

static func _roots(ui, parent: VBoxContainer) -> void:
	var session = ui.session
	_heading(ui, parent, "根 骨")
	_row(ui, parent, "灵根", session.root_title(), "灵根越少越纯，修炼越快；与灵根相合的心法利于突破")
	var aptitude: Dictionary = session.aptitude()
	_row(ui, parent, "资质", str(aptitude.name), "灵根与天赋合成资质，决定每一次突破的难易；洗髓丹一类的属性丹也能提升", Color(str(aptitude.color)))
	_row(ui, parent, "悟性", "%d · %s" % [session.Elixirs.wit(session), session.Elixirs.wit_text(session)], "天赋与属性丹所得的悟性：悟性越高，参悟功法、突破功法层数越快（至多计 %d）" % int(session.content.elixir_data.wit.most))
	parent.add_child(ui.label("先天天赋（鼠标停留可看效果）", 14, ui.MUTED))
	parent.add_child(TalentCards.row(ui, session.content, session.talents_of()))

## What is worn and the arts and methods in use, each in its 品级's colour.
static func _loadout(ui, parent: VBoxContainer) -> void:
	var session = ui.session
	var p: Dictionary = session.player
	_heading(ui, parent, "宝 物")
	for slot: String in session.content.equipment_data.slots:
		var item_id := str(p.equipment.get(slot, ""))
		var gear: Dictionary = session.gear_item(item_id) if not item_id.is_empty() else {}
		_row(ui, parent, str(session.content.equipment_data.slots[slot]), str(gear.get("name", "未佩戴")), str(gear.get("description", "在「行囊」里佩戴宝物")), ui.MUTED if gear.is_empty() else ui.grade_color(gear))
	_heading(ui, parent, "神 通 与 心 法")
	var path: String = session.Paths.path(session)
	if not path.is_empty():
		var school: Dictionary = session.Paths.data(session.content).schools[path]
		var left: int = session.Paths.wins_left(session)
		_row(ui, parent, "所择之道", str(school.name) + (" · 再胜 %d 场" % left if left > 0 else ""), str(school.text) + ("\n再胜 %d 个不弱于你的对手，便悟出「%s」。" % [left, session.content.technique(str(school.third)).name] if left > 0 else ""), ui.GOLD)
	for technique_id: Variant in p.get("arts", []) + p.get("methods", []):
		var t: Dictionary = session.held_technique(str(technique_id))
		if t.is_empty():
			continue
		_row(ui, parent, "心法" if t.slot == "method" else "神通", t.name, "%s · 第 %d / %d 层\n%s" % [session.Arsenal.technique_tag(session.content, t), int(t.layer), int(t.layers), t.description], ui.grade_color(t))

## The next xp milestone: the next sub-stage, or the breakthrough once at the last stage.
static func xp_goal(session) -> int:
	var stages: Array = session.content.realm(int(session.player.realm)).stages
	if int(session.player.stage) + 1 < stages.size():
		return int(stages[int(session.player.stage) + 1].xp)
	return int(session.next_breakthrough().get("xp", 0))

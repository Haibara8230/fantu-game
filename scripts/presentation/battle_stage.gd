extends Control
## Plays a completed, authoritative turn as sequential readable animation events.
## Hit feel (after the common "game feel" practice): a freeze on each hit (hit-stop), screen shake from
## a decaying trauma with a kick along the blow, an impact frame and a push of the camera on heavy hits,
## the target squashed and knocked back, afterimages behind fast moves, damage numbers that pop (larger
## on a heavy hit), and a health bar that leaves a pale chip behind before it catches up. Textured
## particles (sprite_fx.gd) are layered over the vector effects; sounds vary by element and weight.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const Actor = preload("res://scripts/presentation/actor.gd")
const Effect = preload("res://scripts/presentation/effect.gd")
const SpriteFx = preload("res://scripts/presentation/sprite_fx.gd")
const Scenery = preload("res://scripts/ui/scenery.gd")
const Storm = preload("res://scripts/presentation/storm.gd")
# The most the screen moves at full trauma, in pixels, and how fast trauma fades per second.
const SHAKE_PIXELS := 18.0
const TRAUMA_DECAY := 1.8
# Hit-stop bounds in seconds, and the share of a target's health that makes a hit heavy.
const HIT_STOP := Vector2(0.04, 0.18)
const HEAVY_SHARE := 0.15
# Below this share of health the player is in peril: the screen's edges redden with the heartbeat.
const PERIL_SHARE := 0.3
static var _peril_edge: GradientTexture2D
# Sounds by the visual of an art: which element's release and impact it plays.
const SOUND_ELEMENTS := {"sword": "sword", "sword_rain": "sword", "sword_arc": "sword", "flame_bolt": "fire", "fire": "fire", "fire_burst": "fire", "vine": "wood", "leaf_blade": "wood", "water": "water", "ice_lance": "ice", "earth": "earth", "rock_spire": "earth", "spear": "sword", "hammer": "earth", "whip": "wood", "enemy": "beast"}
signal cue(kind: String)
## What to play on the sound bus: the cue, or a cue of its element and weight ("impact_fire").
signal sound(kind: String)
signal hit_resolved(enemy_target: bool, amount: int, hp_after: int)
var art: Dictionary = {}
var skills: Dictionary = {}
var sects: Dictionary = {}
var profiles: Dictionary = {}
var recoil_handle: Tween
var flash_handle: Tween
var hero_sect: String = "wanderer"
var enemy_sect: String = "qingyun"
var world := Node2D.new()
var hero
var enemy
# The rest of a pack, standing behind the lead.
var others: Array = []
var background: Texture2D
# The background as a picture behind all the stage draws, and what moves in it (scenery.gd).
var ground := TextureRect.new()
var scenery := Scenery.new()
var enemy_names := {}
var enemy_max_hps := {}
var enemy_id := ""
var enemy_art: Dictionary = {}
var met_on := 0 # the day of the duel: settles which fellow disciple is met
var human_enemy := false
var tier_layers: Array = []
# Each sect's signature motif for its own arts (data/vfx_tiers.json "legacy").
var legacy_motifs: Dictionary = {}
var hero_name := ""
var enemy_name := ""
var hero_hp: int
var hero_max_hp: int
var enemy_hp: int
var enemy_max_hp: int
var phase := 0.0
# Screen shake: trauma (0–1, the shake grows with its square) and a kick along the last blow.
var trauma := 0.0
var kick := Vector2.ZERO
# Health shown as a pale chip behind each bar, catching up with the health after a moment.
var hero_chip := 0.0
var enemy_chip := 0.0
var chip_hold := 0.0
# The impact frame of a heavy hit: where it landed and until when (real milliseconds) it shows.
var impact_point := Vector2.ZERO
var impact_until := 0
var overlay := Node2D.new()
# 天劫's clouds and bolts (storm.gd), only for a tribulation.
var storm: Control = null
var qi_view: Control
var hero_qi := 0
var enemy_qi := 0
var qi_cap := 4
# 破绽 (tempo.gd) as the opponent's row of beads shows it, when the last one lit, and 失衡.
var poise := 0
var poise_most := 0
var poise_lit := -10.0
var staggered := false
# Shields as they stand on the stage, drawn as a dome about each figure.
var hero_shield := 0
var enemy_shield := 0
var hero_element := "fire"
var enemy_element := "fire"
var busy := false
var motion_enabled := true
## How fast a turn is played out (the player's setting), and how much faster once they press on.
var pace := 1.0
const HURRY := 4.0
var _hurried := false
var _can_hurry := false
var _frozen := false
# The clock's own speed before the show, given back after it.
var _clock := 1.0
var last_cue := ""
var banner := ""
var cue_count := 0
var flash_alpha := 0.0
# The high tiers' staging: the stage tinted toward the art's color, darkened behind the duel with
# streaks, the camera pushed in toward the target, and the art's name in close-up.
var tint_color := Color.WHITE
var tint_alpha := 0.0
var backdrop_alpha := 0.0
var zoom := 0.0
var zoom_focus := Vector2.ZERO
var closeup := ""
var effect_font := SystemFont.new()

func configure(snapshot: Dictionary, enemy_definition: Dictionary) -> void:
	art = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	background = load(art_path(background_candidates(art, snapshot.battle)))
	ground.texture = background
	if ground.get_parent() == null:
		ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ground.show_behind_parent = true
		add_child(ground)
		scenery.backdrop = ground
		scenery.stretched = true
		scenery.show_behind_parent = true
		add_child(scenery)
	scenery.follow(art.get("scenery", {}), int(snapshot.world.day))
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	skills = definitions.skills
	enemy_names = {}
	for id: String in definitions.enemies:
		enemy_names[id] = str(definitions.enemies[id].name)
		enemy_max_hps[id] = int(definitions.enemies[id].hp)
	sects = definitions.sects
	profiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx.json"))
	hero_sect = snapshot.player.get("sect", "wanderer")
	enemy_sect = snapshot.battle.get("opponent_sect", "qingyun")
	enemy_id = snapshot.battle.enemy_id
	human_enemy = bool(enemy_definition.get("human", false))
	# In the dream before the journey nobody belongs to anything.
	var dreamt: bool = str(snapshot.battle.get("context", "")) == "dream"
	hero_name = snapshot.player.name + ("" if dreamt else " · " + str(sects[hero_sect].name))
	enemy_name = enemy_definition.name
	# Whose disciple it is, where that is known and the name does not say so already (玄岳弟子).
	var belongs := str(sects.get(str(enemy_definition.get("belongs", "")), {}).get("name", ""))
	if not belongs.is_empty() and not dreamt and not enemy_name.contains(belongs.left(2)):
		enemy_name += " · " + belongs
	# A named foe (an avenger, an outlaw) goes by their own name.
	if snapshot.battle.has("title"):
		enemy_name = "%s · %s" % [snapshot.battle.title, enemy_definition.name]
	hero_hp = int(snapshot.player.hp)
	hero_qi = snapshot.battle.get("orbs", []).size()
	enemy_qi = snapshot.battle.get("foe_orbs", []).size()
	hero_element = str(snapshot.player.get("roots", ["fire"])[0]) if not snapshot.player.get("roots", []).is_empty() else "fire"
	enemy_element = str(snapshot.battle.get("foe", {}).get("element", enemy_definition.get("element", "fire")))
	if not enemy_element in ["metal", "water", "wood", "fire", "earth"]:
		enemy_element = "fire"
	poise = int(snapshot.battle.get("poise", 0))
	hero_shield = int(snapshot.battle.get("shield", 0))
	enemy_shield = int(snapshot.battle.get("foe_shield", 0))
	staggered = bool(snapshot.battle.get("staggered", false))
	poise_most = 0 if str(snapshot.battle.get("context", "")) == "tribulation" else int(enemy_definition.get("poise", definitions.rules.duel.tempo.poise))
	hero_max_hp = int(snapshot.player.max_hp)
	enemy_hp = int(snapshot.battle.hp)
	enemy_max_hp = int(enemy_definition.hp)
	hero_chip = hero_hp
	enemy_chip = enemy_hp
	effect_font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(world)
	hero = Actor.new()
	hero.configure(ArtLibrary.with_figure(art.actors.hero), true)
	world.add_child(hero)
	enemy = Actor.new()
	met_on = int(snapshot.get("world", {}).get("day", 0))
	enemy_art = _enemy_art(enemy_id, snapshot.battle)
	enemy.configure(enemy_art, false)
	# A shape made of something else (the dream's, of water) wears its colour all over.
	if enemy_art.has("tint"):
		enemy.modulate = Color(str(enemy_art.tint))
	world.add_child(enemy)
	if staggered:
		enemy.set_pose("hit")
	# 群敌: the others stand behind the lead, a little smaller and in its shade.
	for member: Dictionary in snapshot.battle.get("pack", []).slice(0, 4):
		var other = Actor.new()
		var look := _enemy_art(str(member.enemy_id), {})
		other.configure(look, false)
		other.set_meta("human", bool(definitions.enemies[str(member.enemy_id)].get("human", false)))
		other.set_meta("ratio", float(look.get("height_ratio", 0.64)))
		other.modulate = Color(0.86, 0.88, 0.92)
		other.phase = 1.3 * (others.size() + 1)
		world.add_child(other)
		world.move_child(other, 0)
		others.append(other)
	if enemy_id.begins_with("tribulation"):
		# The sky above the clouds, behind the health bars, which the storm itself leaves clear.
		var above := ColorRect.new()
		above.color = Color(0.13, 0.14, 0.22, 0.93)
		above.show_behind_parent = true
		above.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(above)
		above.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		above.offset_bottom = Storm.TOP + 1.0
		storm = Storm.new()
		add_child(storm)
	overlay.z_index = 20
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	resized.connect(_layout)
	_layout()

## The first image path that exists, so art dropped into its folder replaces the shared fallback.
## The duel's backdrop, best first: the contest's stage (潜龙会, a 擂台大会 by contest), the place's own
## picture, a picture another place lends it (data/art.json `place_battle_art`), then the default.
static func background_candidates(art_config: Dictionary, battle: Dictionary) -> Array:
	var stages: Dictionary = art_config.get("stage_background", {})
	var context := str(battle.get("context", ""))
	var place := str(battle.get("place", ""))
	var candidates := []
	for key: String in ["%s:%s" % [context, str(battle.get("contest", ""))], context]:
		if stages.has(key):
			candidates.append(str(stages[key]))
	candidates.append(str(art_config.place_background) % place)
	if art_config.get("place_battle_art", {}).has(place):
		candidates.append(str(art_config.place_battle_art[place]))
	candidates.append(art_config.background)
	return candidates

static func art_path(candidates: Array) -> String:
	for path: Variant in candidates:
		if ResourceLoader.exists(str(path)):
			return str(path)
	return str(candidates.back())

## The opponent's atlas: a generated person's sect-and-gender look, a named foe's own sprite,
## else the shared one. Preferred atlases can carry their own frame registration.
func _enemy_art(id: String, battle: Dictionary) -> Dictionary:
	var definition: Dictionary = art.actors[id].duplicate()
	var foe: Dictionary = battle.get("foe", {})
	var candidates: Array = []
	if definition.has("look") and foe.has("sect") and foe.has("gender"):
		candidates.append(str(definition.look) % [foe.sect, foe.gender])
	# A fellow disciple wears the colours of the sect whose arts are met (青云's own is `preferred`).
	var kin := str(battle.get("opponent_sect", "qingyun"))
	if definition.has("sect_look") and kin != "qingyun":
		candidates.append(str(definition.sect_look) % [kin, "female" if met_on % 2 == 0 else "male"])
	if definition.has("preferred"):
		candidates.append(definition.preferred)
	candidates.append(definition.texture)
	return ArtLibrary.selected_actor(definition, art_path(candidates))

func _layout() -> void:
	if not is_instance_valid(hero):
		return
	hero.set_height(size.y * 0.30)
	enemy.set_height(size.y * (0.30 if human_enemy else minf(0.4, float(enemy_art.height_ratio) * 0.5)))
	hero.position = Vector2(size.x * 0.24, size.y * 0.66)
	enemy.position = Vector2(size.x * 0.76, size.y * 0.66)
	for index: int in others.size():
		others[index].set_height(size.y * (0.27 if bool(others[index].get_meta("human")) else minf(0.32, float(others[index].get_meta("ratio")) * 0.4)))
		others[index].position = foe_feet(index + 1)
	if storm != null:
		storm.fit(size)
	queue_redraw()

## Where a foe stands: 0 the lead, the others of its pack behind and to the right of it.
func foe_feet(index: int) -> Vector2:
	if index == 0:
		return enemy.position
	var step := minf(0.086, 0.19 / maxi(1, others.size()))
	return Vector2(size.x * (0.76 + step * index), size.y * (0.66 - 0.022 * index))

func _process(delta: float) -> void:
	phase += delta
	trauma = maxf(0.0, trauma - delta * TRAUMA_DECAY)
	kick = kick.lerp(Vector2.ZERO, minf(1.0, delta * 14.0))
	var amount := trauma * trauma * SHAKE_PIXELS
	var offset := Vector2(sin(phase * 83.0) + sin(phase * 37.0) * 0.5, cos(phase * 71.0) * 0.6 + sin(phase * 29.0) * 0.3) * amount + kick if motion_enabled else Vector2.ZERO
	world.scale = Vector2.ONE * (1.0 + zoom)
	world.position = offset - zoom_focus * zoom
	for actor in [hero, enemy] + others:
		actor.set_sway(1.0 if motion_enabled else 0.0)
	flash_alpha = maxf(0.0, flash_alpha - delta * 2.4)
	chip_hold = maxf(0.0, chip_hold - delta)
	if chip_hold <= 0.0:
		hero_chip = move_toward(hero_chip, hero_hp, delta * hero_max_hp * 0.9)
		enemy_chip = move_toward(enemy_chip, enemy_hp, delta * enemy_max_hp * 0.9)
	queue_redraw()
	overlay.queue_redraw()

## Shake from a blow: trauma added (it adds up to 1), with a kick along `direction`.
func add_trauma(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	if not motion_enabled:
		return
	trauma = minf(1.0, trauma + amount)
	kick += direction * amount * 22.0

## Freezes the duel for `seconds` of real time (hit-stop): everything, tweens and effects included,
## all but stops, then resumes.
func _freeze(seconds: float) -> void:
	if seconds <= 0.0 or not is_inside_tree():
		return
	var before := Engine.time_scale
	_frozen = true
	Engine.time_scale = 0.02
	await get_tree().create_timer(seconds / _speed(), true, false, true).timeout
	_frozen = false
	Engine.time_scale = _clock * _speed() if busy else before

func _speed() -> float:
	return maxf(pace, HURRY) if _hurried else pace

## A key or a click while a turn plays hurries the rest of it; the duel itself takes no input then.
func _input(event: InputEvent) -> void:
	if not busy or not _can_hurry or _hurried:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if pressed:
		_hurried = true
		if not _frozen:
			Engine.time_scale = _clock * _speed()

func _exit_tree() -> void:
	if busy or _frozen:
		Engine.time_scale = _clock

## How near to falling the player is: 0 above PERIL_SHARE of their health, 1 at the last of it.
func peril() -> float:
	if hero_hp <= 0 or hero_max_hp <= 0 or float(hero_hp) / hero_max_hp >= PERIL_SHARE:
		return 0.0
	return 0.45 + 0.55 * (1.0 - float(hero_hp) / hero_max_hp / PERIL_SHARE)

## Two beats and a rest, faster the nearer the end; held still where movement is turned off.
func heartbeat() -> float:
	if not motion_enabled:
		return 0.6
	var beat := fmod(phase * (0.85 + 0.45 * peril()), 1.0)
	return maxf(exp(-beat * 9.0), 0.75 * exp(-absf(beat - 0.26) * 14.0))

## Dark red that comes in from the four edges, over a clear middle.
static func _edge() -> GradientTexture2D:
	if _peril_edge == null:
		var shades := Gradient.new()
		shades.offsets = PackedFloat32Array([0.0, 0.58, 0.84, 1.0])
		shades.colors = PackedColorArray([Color(0.55, 0.05, 0.04, 0.0), Color(0.55, 0.05, 0.04, 0.0), Color(0.52, 0.04, 0.03, 0.46), Color(0.34, 0.02, 0.02, 0.78)])
		_peril_edge = GradientTexture2D.new()
		_peril_edge.gradient = shades
		_peril_edge.fill = GradientTexture2D.FILL_RADIAL
		_peril_edge.fill_from = Vector2(0.5, 0.5)
		_peril_edge.fill_to = Vector2(1.08, 0.86)
		_peril_edge.width = 256
		_peril_edge.height = 144
	return _peril_edge

## The impact frame over everything: the screen darkened for an instant, and lines bursting from where
## a heavy blow landed.
func _draw_overlay() -> void:
	var danger := peril()
	if danger > 0.0:
		overlay.draw_texture_rect(_edge(), Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, danger * (0.55 + 0.45 * heartbeat())))
	for entry: Array in [[hero, hero_shield], [enemy, enemy_shield]]:
		if int(entry[1]) > 0 and is_instance_valid(entry[0]) and entry[0].modulate.a > 0.5:
			_draw_dome(entry[0], int(entry[1]))
	if staggered and is_instance_valid(enemy) and enemy.modulate.a > 0.5:
		_draw_daze(world.position + (enemy.position + Vector2(0, -enemy.visual_height * 1.0)) * world.scale)
	if Time.get_ticks_msec() >= impact_until or not motion_enabled:
		return
	overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.55))
	var center := world.position + impact_point * world.scale
	for i: int in range(26):
		var axis := Vector2.from_angle(TAU * i / 26.0 + i * 0.37)
		var near := 40.0 + float(i % 4) * 22.0
		overlay.draw_line(center + axis * near, center + axis * (near + 160.0 + float(i % 3) * 90.0), Color(1, 1, 1, 0.85), 2.0 + float(i % 3), true)
	overlay.draw_circle(center, 26.0, Color(1, 1, 1, 0.9))

## A shield that stands: a pale dome about the figure, and what it still stops.
func _draw_dome(actor, amount: int) -> void:
	var tall: float = actor.visual_height * 0.62 * world.scale.y
	var center: Vector2 = world.position + (actor.position + Vector2(0, -actor.visual_height * 0.5)) * world.scale
	var hue := Color("#a9e2ff")
	var outline := PackedVector2Array()
	for step: int in 41:
		outline.append(center + Vector2(cos(TAU * step / 40.0) * 0.86, sin(TAU * step / 40.0)) * tall)
	overlay.draw_colored_polygon(outline.slice(0, 40), Color(hue, 0.07 + 0.02 * sin(phase * 2.0)))
	overlay.draw_polyline(outline, Color(hue, 0.55), 2.5, true)
	# A gleam that slides round the rim.
	var from := int(fmod(phase * 6.0, 40.0)) if motion_enabled else 26
	for step: int in 9:
		overlay.draw_line(outline[(from + step) % 40], outline[(from + step + 1) % 40], Color(1, 1, 1, 0.75 * (1.0 - absf(step - 4.0) / 5.0)), 3.5, true)
	var scale_by := size.x / 1280.0
	var badge := ArtLibrary.ui_icon("intent/guard")
	var at := center + Vector2(-0.70, 0.62) * tall
	var side := 30.0 * scale_by
	if badge != null:
		overlay.draw_texture_rect(badge, Rect2(at - Vector2(side, side * 0.5), Vector2(side, side)), false)
	var words := str(amount)
	var font_size := int(22 * scale_by)
	overlay.draw_string_outline(UiSkin.title_font(), at + Vector2(4, font_size * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(6 * scale_by), Color("#10202b"))
	overlay.draw_string(UiSkin.title_font(), at + Vector2(4, font_size * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#d9f2ff"))

## 失衡: stars wheeling round the head.
func _draw_daze(center: Vector2) -> void:
	var span: float = enemy.visual_height * 0.2
	for index: int in 5:
		var angle := phase * (3.2 if motion_enabled else 0.0) + TAU * index / 5.0
		var at := center + Vector2(cos(angle) * span, sin(angle) * span * 0.3)
		var near := 0.72 + 0.28 * sin(angle)
		var points := PackedVector2Array()
		for corner: int in 10:
			points.append(at + Vector2.from_angle(-PI / 2 + PI * corner / 5.0) * (9.0 if corner % 2 == 0 else 4.0) * near * size.x / 1280.0)
		overlay.draw_colored_polygon(points, Color("#ffe08a"))
		points.append(points[0])
		overlay.draw_polyline(points, Color("#4a3312"), 1.6, true)

func _draw() -> void:
	if background == null:
		return
	if tint_alpha > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(tint_color, tint_alpha))
	if backdrop_alpha > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.05, backdrop_alpha))
		for i: int in range(14):
			var y := fmod(i * 53.0, size.y)
			var x := fmod(phase * 900.0 + i * 197.0, size.x + 240.0) - 120.0
			draw_line(Vector2(x, y), Vector2(x + 120 + (i % 3) * 40, y), Color(tint_color, backdrop_alpha * 0.5), 2)
	# Ground shadows remain separate from sprite art.
	for actor in [hero, enemy] + others:
		if actor == null or actor.modulate.a < 0.5:
			continue
		var width: float = actor.visual_height * (0.18 if actor == hero or (actor == enemy and human_enemy) or bool(actor.get_meta("human", false)) else 0.35)
		draw_set_transform(actor.position + Vector2(0, -5), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, width, Color(0.1, 0.18, 0.14, 0.22))
	draw_set_transform(Vector2.ZERO)
	var header_scale := size.x / 1280.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * header_scale)
	_draw_health(Vector2(12, 4), 410, hero_name, hero_hp, hero_max_hp, Color("#bd3320"), hero_chip)
	_draw_health(Vector2(858, 4), 410, enemy_name, enemy_hp, enemy_max_hp, Color("#bd3320"), enemy_chip, true)
	_draw_poise(Vector2(1210, 62))
	draw_set_transform(Vector2.ZERO)
	if not banner.is_empty():
		var text_size := effect_font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		draw_rect(Rect2(size.x * 0.5 - text_size.x * 0.5 - 14, 62, text_size.x + 28, 32), Color(0.05, 0.12, 0.12, 0.72))
		draw_string(effect_font, Vector2(size.x * 0.5 - text_size.x * 0.5, 84), banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f3e4bd"))
	if not closeup.is_empty():
		var closeup_size := effect_font.get_string_size(closeup, HORIZONTAL_ALIGNMENT_LEFT, -1, 36)
		var band := Rect2(0, size.y * 0.3 - 30, size.x, 52)
		draw_rect(band, Color(0.02, 0.03, 0.05, 0.6))
		draw_string(effect_font, Vector2(size.x * 0.5 - closeup_size.x * 0.5, size.y * 0.3 + 10), closeup, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(tint_color.lightened(0.5), 1.0))
	if flash_alpha > 0 and motion_enabled:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.89, 0.65, flash_alpha))

func _draw_health(origin: Vector2, width: float, title: String, hp: int, maximum: int, color: Color, chip: float = -1.0, foe: bool = false) -> void:
	var bar := Rect2(origin + Vector2(45 if not foe else 14, 29), Vector2(width - 60, 15))
	draw_rect(bar, Color("#302c22"))
	if chip > hp:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(chip / maximum, 0.0, 1.0), 15)), Color("#f6e6c4"))
	var fraction := clampf(float(hp) / maxi(1, maximum), 0.0, 1.0)
	var fill := Rect2(bar.position, Vector2(bar.size.x * fraction, 15))
	if foe:
		fill.position.x += bar.size.x * (1.0 - fraction)
	var beat := heartbeat() if not foe and peril() > 0.0 else 0.0
	draw_rect(fill, color.lerp(Color("#ff7a52"), beat * 0.8))
	var frame := ArtLibrary.ui_icon("battle/health_frame")
	if frame != null:
		if foe:
			# The foe's frame is the same art mirrored: a rect of negative width draws nothing, so the
			# mirror goes into the transform (the header's scale with x turned round about the frame).
			var header_scale := size.x / 1280.0
			draw_set_transform(Vector2((origin.x + width) * header_scale, origin.y * header_scale), 0.0, Vector2(-header_scale, header_scale))
			draw_texture_rect(frame, Rect2(Vector2.ZERO, Vector2(width, 64)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * header_scale)
		else:
			draw_texture_rect(frame, Rect2(origin, Vector2(width, 64)), false)
	var emblem := ArtLibrary.ui_icon("orbs/" + (enemy_element if foe else hero_element))
	if emblem != null:
		draw_texture_rect(emblem, Rect2(origin + Vector2(width - 46 if foe else 14, 13), Vector2(32, 32)), false)
	var name_at := origin + Vector2(76 if not foe else 134, 22)
	var name_width := 200.0
	_draw_plate(name_at, title, name_width, 16, Color("#fff0c8"))
	var qi_text := "%d/%d" % [enemy_qi if foe else hero_qi, qi_cap]
	_draw_plate(origin + Vector2(306 if not foe else 40, 22), "灵气 " + qi_text, 90.0, 14, Color("#f2edc4"))
	var hp_text := "%d/%d" % [hp, maximum]
	var text_width := effect_font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(effect_font, Vector2(bar.get_center().x - text_width * 0.5, bar.position.y + 12), hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff0cc") if foe or peril() <= 0.0 else Color("#ffb59a"))

## 破绽: beads under the opponent's health, filling from the right; all lit, it loses its footing.
func _draw_poise(right: Vector2) -> void:
	if poise_most <= 0:
		return
	draw_rect(Rect2(right + Vector2(-poise_most * 17.0 - 34.0, -11), Vector2(poise_most * 17.0 + 46.0, 22)), Color(0.05, 0.1, 0.09, 0.55))
	var lit := poise_most if staggered else mini(poise, poise_most)
	var pop := clampf(1.0 - (phase - poise_lit) * 2.6, 0.0, 1.0)
	for index: int in poise_most:
		var at := right - Vector2(index * 17.0, 0)
		var on := index < lit
		var reach := 6.2 + (4.5 * pop if on and index == lit - 1 else 0.0)
		if staggered:
			reach += 1.2 * sin(phase * 6.0 + index)
		var diamond := PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)])
		draw_colored_polygon(diamond, (Color("#d8a2ff") if staggered else Color("#ffb547").lerp(Color.WHITE, pop)) if on else Color(0.12, 0.15, 0.13, 0.8))
		diamond.append(diamond[0])
		draw_polyline(diamond, Color("#3a2a14") if on else Color("#c8b27a", 0.8), 1.6, true)
	var words := "失衡" if staggered else "破绽"
	_draw_plate(right + Vector2(-poise_most * 17.0 - 28.0, 6), words, 60.0, 15, Color("#e9c8ff") if staggered else Color("#f6e0ae"))

## A word over an actor, larger than the numbers: 打断, 挡下, 失衡.
func _shout(actor, words: String, color: Color) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", UiSkin.title_font())
	label.add_theme_font_size_override("font_size", 46)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#2a1d18"))
	label.add_theme_constant_override("outline_size", 10)
	label.z_index = 9
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(label)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	label.position = actor.position + Vector2(0, -actor.visual_height * 1.12) - label.size * 0.5
	label.scale = Vector2.ONE * 2.1
	label.rotation = -0.05
	var settle := create_tween()
	settle.tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fade := create_tween().set_parallel(true)
	fade.tween_property(label, "position:y", label.position.y - 26, 0.9).set_delay(0.25)
	fade.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.75)
	fade.chain().tween_callback(label.queue_free)

## Shards flying out of what was broken.
func _shatter(at: Vector2, color: Color) -> void:
	SpriteFx.play(world, at, SpriteFx.recipes().get("heavy", []), color, Vector2.RIGHT, 1.0)
	SpriteFx.play(world, at, SpriteFx.recipe("impact", "ice_shatter"), color, Vector2.RIGHT, 1.3)
	if motion_enabled:
		impact_point = at
		impact_until = Time.get_ticks_msec() + 60

## A nameplate's words, outlined so that they read over any sky.
func _draw_plate(at: Vector2, words: String, width: float, font_size: int, color: Color) -> void:
	var face := UiSkin.title_font()
	draw_string_outline(face, at, words, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, 5, Color(0.05, 0.1, 0.09, 0.85))
	draw_string(face, at, words, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)

## A beat of the duel: `kind` for the duel's own watchers, and a sound — `voice` when it has its own
## (an element's release or impact), else the beat's.
func _emit_cue(kind: String, voice: String = "") -> void:
	last_cue = kind
	cue_count += 1
	cue.emit(kind)
	sound.emit(kind if voice.is_empty() else voice)

func _effect(kind: String, from: Vector2, to: Vector2, duration: float, color: Color, variation: int = 0, tier: int = 1) -> void:
	var effect = Effect.new()
	effect.setup(kind, from, to, duration, color, variation)
	effect.layers = _layers(tier)
	world.add_child(effect)

## A supporting layer (the charge, a rune circle, a sect's signature, a mark left behind, a glow).
func _layer(kind: String, at: Vector2, duration: float, color: Color, extra: Dictionary = {}) -> void:
	var effect = Effect.new()
	effect.setup(kind, at, at, duration, color)
	effect.extra = extra
	world.add_child(effect)

## Tier layers from data/vfx_tiers.json (tier 1 adds nothing).
func _layers(tier: int) -> Dictionary:
	if tier_layers.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vfx_tiers.json"))
		tier_layers = data.tiers
		legacy_motifs = data.get("legacy", {})
	return tier_layers[clampi(tier - 1, 0, tier_layers.size() - 1)]

## Sets the high tiers' staging (0 clears it) over `seconds`.
func _stage_mood(color: Color, tint: float, backdrop: float, seconds: float) -> void:
	tint_color = color
	var mood := create_tween().set_parallel(true)
	mood.tween_property(self, "tint_alpha", tint, seconds)
	mood.tween_property(self, "backdrop_alpha", backdrop, seconds)

## A number over an actor that pops in large and settles: a heavy hit's is bigger, golden and shaken.
func _number(actor, amount: int, healing: bool = false, heavy: bool = false, words: String = "") -> void:
	var label := Label.new()
	label.text = words if not words.is_empty() else ("+" if healing else "−") + str(amount) + ("！" if heavy else "")
	label.add_theme_font_override("font", effect_font)
	label.add_theme_font_size_override("font_size", 40 if heavy else 30)
	label.add_theme_color_override("font_color", Color("#9fd8ff") if not words.is_empty() else (Color("#8ff0a6") if healing else (Color("#ffd35c") if heavy else Color("#fff0cc"))))
	label.add_theme_color_override("font_outline_color", Color("#322b28"))
	label.add_theme_constant_override("outline_size", 7 if heavy else 5)
	label.position = actor.chest() + Vector2(-16 + randf_range(-14.0, 14.0), -20)
	label.z_index = 8
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.pivot_offset = Vector2(24, 20)
	label.scale = Vector2.ONE * (2.0 if heavy else 1.6)
	world.add_child(label)
	var settle := create_tween()
	settle.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 70, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tween.chain().tween_callback(label.queue_free)

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func play(events: Array[Dictionary]) -> void:
	busy = true
	# A stage already taken down (the duel cleared before its first frame) has nothing to play.
	if not is_inside_tree():
		busy = false
		return
	_clock = Engine.time_scale
	_hurried = false
	_can_hurry = false
	Engine.time_scale = _clock * _speed()
	# Container layout settles one frame after this stage is inserted. The key that began the turn is
	# done with by then too, so it hurries nothing.
	await get_tree().process_frame
	_can_hurry = true
	_layout()
	for event: Dictionary in events:
		match event.type:
			"draw", "discard", "spend":
				if is_instance_valid(qi_view):
					await qi_view.play_event(event)
			"attack":
				await _attack(event)
			"self_harm":
				hero_hp = int(event.hp_after)
				_number(hero, int(event.amount), false)
				banner = str(event.name)
				if motion_enabled:
					await _pause(0.2)
			"poise":
				poise = int(event.poise)
				poise_most = int(event.most)
				poise_lit = phase
				sound.emit("chain")
				if motion_enabled:
					await _pause(0.12)
			"break":
				banner = "%s · 破去%s" % [str(event.name), str(event.broken)]
				_shout(enemy, "打断！" if str(event.broken) != "护罩" else "破盾！", Color("#ffdf8a"))
				enemy_shield = 0
				_shatter(enemy.chest(), Color("#ffe9b0"))
				enemy.squash(Vector2(1.14, 0.88), 0.4)
				add_trauma(0.4, Vector2.RIGHT)
				_emit_cue("impact", "impact_ice")
				await _freeze(0.09)
				await _pause(0.4)
			"parry":
				_shout(hero, "挡下！", Color("#bfe9ff"))
				_effect(sects[hero_sect].guard_vfx, hero.chest(), hero.chest(), 0.6, Color("#bfe9ff"))
				hero.set_pose("guard")
				hero.squash(Vector2(1.06, 0.95), 0.3)
				add_trauma(0.2, Vector2.LEFT)
				_emit_cue("guard")
				await _pause(0.4)
				hero.set_pose("idle")
			"stagger":
				staggered = true
				banner = "%s失衡" % enemy_name.get_slice(" · ", 0)
				_shout(enemy, "失衡！", Color("#e3bcff"))
				_shatter(enemy.chest(), Color("#d8a2ff"))
				enemy.set_pose("hit")
				enemy.squash(Vector2(1.2, 0.8), 0.6)
				SpriteFx.play(world, enemy.position, SpriteFx.recipes().get("dust", []), Color.WHITE, Vector2.UP, 1.2)
				add_trauma(0.7, Vector2.RIGHT)
				_emit_cue("impact")
				sound.emit("impact_heavy")
				await _freeze(0.14)
				await _pause(0.65)
			"phase":
				# A boss changes its ways (combat.gd phases): its name over the stage and a shudder.
				banner = str(event.get("name", ""))
				enemy.squash(Vector2(1.08, 0.94), 0.5)
				_emit_cue("impact")
				await _pause(0.6)
			"heal":
				# Either side heals: the player's arts and pills, a generated opponent's arts.
				var foe_side: bool = event.get("actor", "player") == "enemy"
				var healer = enemy if foe_side else hero
				var skill: Dictionary = skills.get(event.get("style", "wood"), skills.wood)
				var healing_profile: Dictionary = profiles.get(str(event.get("vfx", skill.vfx)), profiles.heal)
				banner = str(event.get("name", skill.name))
				healer.set_pose("cast")
				_effect(healing_profile.kind, healer.chest(), healer.chest() + Vector2(0, 35), 0.85, Color(healing_profile.color), 0, int(event.get("tier", 1)))
				SpriteFx.play(world, healer.chest(), SpriteFx.recipes().get("heal", []), Color(healing_profile.color))
				healer.squash(Vector2(0.96, 1.05), 0.4)
				_emit_cue("heal")
				await _pause(0.3)
				if foe_side:
					enemy_hp = int(event.hp_after)
				else:
					hero_hp = int(event.hp_after)
				_number(healer, int(event.amount), true)
				await _pause(0.4)
				healer.set_pose("idle")
			"guard":
				var foe_guard: bool = event.get("actor", "player") == "enemy"
				var guarding = enemy if foe_guard else hero
				var guard_skill: Dictionary = skills.get(event.get("style", ""), {})
				var sect: Dictionary = sects[enemy_sect if foe_guard else hero_sect]
				banner = str(event.get("name", guard_skill.get("name", "护体神通")))
				guarding.set_pose("guard")
				_effect(sect.guard_vfx, guarding.chest(), guarding.chest(), 1.6, Color(sect.color), 0, int(event.get("tier", 1)))
				SpriteFx.play(world, guarding.chest(), SpriteFx.recipes().get("guard", []), Color(sect.color))
				guarding.squash(Vector2(1.06, 0.95), 0.3)
				if int(event.get("shield", 0)) > 0:
					_number(guarding, int(event.shield), true, false, "护盾 %d" % int(event.shield))
					if foe_guard:
						enemy_shield = int(event.shield)
					else:
						hero_shield = int(event.shield)
				_emit_cue("guard")
				await _pause(0.25)
				guarding.set_pose("idle")
			"fell":
				# 群敌: one of the pack falls (the lead fades; the next steps up in "next_foe").
				banner = "%s 倒下" % enemy_names.get(str(event.enemy_id), "")
				_emit_cue("impact")
				await _pause(0.45)
			"next_foe":
				var fade := create_tween()
				fade.tween_property(enemy, "modulate:a", 0.0, 0.2)
				if not others.is_empty():
					fade.parallel().tween_property(others.pop_front(), "modulate:a", 0.0, 0.2)
				await fade.finished
				enemy_name = enemy_names.get(str(event.enemy_id), enemy_name)
				enemy_max_hp = int(enemy_max_hps.get(str(event.enemy_id), enemy_max_hp))
				enemy_hp = int(event.hp_after)
				enemy_chip = enemy_hp
				poise = 0
				enemy_shield = 0
				staggered = false
				enemy.set_pose("idle")
				banner = "%s 顶了上来" % enemy_name
				var back := create_tween()
				back.tween_property(enemy, "modulate:a", 1.0, 0.25)
				await _pause(0.5)
			"combo":
				# 连击: the art followed one of the element its combo names.
				banner = "连击 · %s" % str(event.name)
				_emit_cue("chain")
				await _pause(0.4)
			"lead":
				banner = "对手遁速更快，抢先出手"
				await _pause(0.6)
			"qi_trigger":
				var names := {"generate": "生", "same": "同", "overcome": "克"}
				banner = "%s · %s" % ["／".join(event.triggers.map(func(key: String) -> String: return names[key])), str(event.name)]
				_emit_cue("chain")
				if motion_enabled:
					await _pause(0.2)
			"resource":
				banner = "%s · %d 层" % [str(event.name), int(event.moved)]
				if motion_enabled:
					await _pause(0.15)
			"spirit":
				# 印 and 聚气: qi turned or gathered, no blow.
				var caster = enemy if event.get("actor", "player") == "enemy" else hero
				caster.set_pose("cast")
				banner = str(event.get("name", ""))
				await _pause(0.35)
				caster.set_pose("idle")
			"end":
				banner = {"win": "斗法获胜", "lose": "斗法落败", "flee": "收势撤离"}.get(event.result, "")
				if event.result == "win":
					SpriteFx.play(world, enemy.chest(), SpriteFx.recipes().get("dust", []), Color.WHITE, Vector2.UP, 1.4)
					var tween := create_tween()
					tween.tween_property(enemy, "modulate:a", 0.0, 0.4)
				elif event.result == "lose":
					hero.set_pose("hit")
				_emit_cue(event.result)
				await _pause(0.55)
	banner = ""
	hero.set_pose("idle")
	enemy.set_pose("hit" if staggered else "idle")
	busy = false
	Engine.time_scale = _clock

func _attack(event: Dictionary) -> void:
	var attacking = hero if event.actor == "player" else enemy
	var target = enemy if event.actor == "player" else hero
	var origin: Vector2 = attacking.position
	var target_home: Vector2 = target.position
	var push_direction: float = 1.0 if event.actor == "player" else -1.0
	var skill: Dictionary = skills.get(event.style, {})
	var visual_id: String = str(event.get("vfx", skill.get("vfx", event.style)))
	var tier: int = int(event.get("tier", 1))
	var layers := _layers(tier)
	var profile: Dictionary = profiles.get(visual_id, profiles.enemy)
	var color := Color(profile.color)
	var melee: bool = profile.delivery == "melee"
	var hit_count: int = int(event.get("hits", skill.get("hits", 1)))
	var art_name: String = str(event.get("name", skill.get("name", enemy_name)))
	var lineage: String = str(event.get("legacy", ""))
	banner = art_name + (" · 传承" if not lineage.is_empty() else "") + (" · 反击" if event.actor == "enemy" else "") + {"克": " · 克制", "被克": " · 被克"}.get(str(event.get("counter", "")), "") + (" · 重复，半效" if bool(event.get("repeated", false)) else "")
	# From 玄阶 an art gathers before it is released; from 地阶 a rune circle opens under the caster and
	# the stage takes the art's color; at 天阶 the duel darkens, slows and the camera pushes in.
	var charge := float(layers.get("charge", 0.0))
	var slow := float(layers.get("slow", 0.0))
	var prepare_time := float(profile.prepare) + charge
	var travel_time: float = float(profile.travel) * (1.0 + slow)
	attacking.idle_enabled = false
	attacking.set_pose(profile.prepare_pose)
	if not str(profile.charge).is_empty():
		_effect(profile.charge, attacking.chest(), attacking.chest(), prepare_time + 0.15, color)
	if prepare_time >= 0.25:
		SpriteFx.play(world, attacking.chest(), SpriteFx.recipes().get("charge", []), color, Vector2.RIGHT * push_direction, 0.8 + prepare_time)
	attacking.squash(Vector2(0.94, 1.06), prepare_time + 0.1)
	if charge > 0:
		_layer("gather", attacking.chest(), prepare_time, color, {"count": int(layers.get("swarm", 10))})
	if int(layers.get("rune", 0)) > 0:
		_layer("array", attacking.position + Vector2(0, -6), prepare_time + travel_time + 0.5, color, {"count": int(layers.rune)})
	if not lineage.is_empty() and sects.has(lineage):
		_layer("legacy", attacking.chest(), prepare_time + travel_time + 0.4, Color(sects[lineage].color), {"motif": str(legacy_motifs.get(lineage, ""))})
	if float(layers.get("tint", 0.0)) > 0 or float(layers.get("backdrop", 0.0)) > 0:
		_stage_mood(color, float(layers.get("tint", 0.0)), float(layers.get("backdrop", 0.0)), prepare_time)
	if float(layers.get("backdrop", 0.0)) > 0:
		closeup = art_name
	var prepare := create_tween().set_parallel(true)
	prepare.tween_property(attacking, "position:x", origin.x - push_direction * (10 if visual_id.begins_with("sword") else 3), prepare_time).set_trans(Tween.TRANS_QUAD)
	var stance_offset: float = 4.0 if visual_id in ["earth", "rock_spire"] else (-4.0 if visual_id in ["water", "ice_lance"] else 0.0)
	prepare.tween_property(attacking, "position:y", origin.y + stance_offset, prepare_time)
	_emit_cue("prepare", "prepare_sword" if visual_id.begins_with("sword") else "prepare")
	await prepare.finished
	attacking.set_pose(profile.release_pose)
	# A 天雷 comes down from the clouds onto its mark.
	if storm != null and event.actor == "enemy":
		storm.strike(world.position + target.chest() * world.scale)
	var aim: Vector2 = (target.chest() - attacking.chest()).normalized()
	# The release: a stretch toward the target, a flash at the hand, afterimages behind a fast move.
	attacking.squash(Vector2(1.12, 0.92), 0.2)
	SpriteFx.play(world, attacking.chest() + aim * attacking.visual_height * 0.2, SpriteFx.recipe("release", visual_id), color, aim)
	if melee or visual_id.begins_with("sword"):
		for ghost: int in range(3):
			get_tree().create_timer(0.03 * ghost).timeout.connect(func() -> void:
				if is_instance_valid(attacking):
					attacking.afterimage(world, color))
	if melee:
		SpriteFx.play(world, attacking.position, SpriteFx.recipes().get("dust", []), Color.WHITE, Vector2.RIGHT * push_direction)
	var release := create_tween().set_parallel(true)
	var attack_x: float = target.position.x - push_direction * (target.visual_height * 0.25 + attacking.visual_height * 0.45) if melee else origin.x + push_direction * (18 if visual_id.begins_with("sword") else 5)
	release.tween_property(attacking, "position:x", attack_x, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	release.tween_property(attacking, "position:y", origin.y, 0.12)
	if float(layers.get("zoom", 0.0)) > 0 and motion_enabled:
		zoom_focus = target.chest()
		create_tween().tween_property(self, "zoom", float(layers.zoom), travel_time * 0.8).set_trans(Tween.TRANS_SINE)
	# Effects begin before the cue, so frame capture and UI see the actual release.
	if not melee:
		_effect(profile.kind, attacking.chest(), target.chest(), travel_time + (0.3 if profile.delivery == "ground" else 0.0), color, 0, tier)
		if profile.delivery != "ground":
			SpriteFx.trail(world, attacking.chest(), target.chest(), travel_time, SpriteFx.recipe("trail", visual_id), color, float(layers.get("scale", 1.0)))
	# The highest tier's own sound layer, under the release.
	if float(layers.get("surge", 0.0)) > 0:
		_emit_cue("surge")
	_emit_cue("release", "release_" + str(SOUND_ELEMENTS.get(visual_id, "beast")))
	var before_hp: int = enemy_hp if event.actor == "player" else hero_hp
	var total: int = int(event.amount)
	for hit_index: int in range(hit_count):
		if hit_index > 0:
			attacking.set_pose(profile.release_pose)
			_effect(profile.kind, attacking.chest(), target.chest(), travel_time, color, hit_index, tier)
			if not melee and profile.delivery != "ground":
				SpriteFx.trail(world, attacking.chest(), target.chest(), travel_time, SpriteFx.recipe("trail", visual_id), color, float(layers.get("scale", 1.0)))
			_emit_cue("release", "release_" + str(SOUND_ELEMENTS.get(visual_id, "beast")))
		await _pause(travel_time)
		var portion: int = total / hit_count + (1 if hit_index < total % hit_count else 0)
		before_hp = maxi(0, before_hp - portion)
		var displayed_hp: int = int(event.hp_after) if hit_index == hit_count - 1 else before_hp
		if hit_index == 0 and int(event.get("absorbed", 0)) > 0:
			_number(target, int(event.absorbed), false, false, "护盾 −%d" % int(event.absorbed))
			if target == enemy:
				enemy_shield = maxi(0, enemy_shield - int(event.absorbed))
			else:
				hero_shield = maxi(0, hero_shield - int(event.absorbed))
		await _hit(target, target_home, event.actor == "player", portion, displayed_hp, push_direction, profile, color, layers, str(event.get("element", "")), visual_id, tier)
		if hit_index < hit_count - 1:
			await _pause(0.08)
	if zoom > 0 or tint_alpha > 0 or backdrop_alpha > 0:
		closeup = ""
		_stage_mood(tint_color, 0.0, 0.0, 0.3)
		create_tween().tween_property(self, "zoom", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	var recovery := create_tween()
	recovery.tween_property(attacking, "position", origin, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _pause(0.28)
	attacking.position = origin
	target.position = target_home
	attacking.set_pose("idle")
	attacking.idle_enabled = true
	target.set_pose("hit" if staggered and target == enemy else "idle")
	target.flash(0)
	await _pause(0.08)

func _hit(target, home: Vector2, enemy_target: bool, amount: int, hp_after: int, direction: float, profile: Dictionary, color: Color, layers: Dictionary = {}, element: String = "", visual_id: String = "", tier: int = 1) -> void:
	if recoil_handle != null and recoil_handle.is_running():
		recoil_handle.kill()
	if flash_handle != null and flash_handle.is_running():
		flash_handle.kill()
	var maximum: int = enemy_max_hp if enemy_target else hero_max_hp
	# A heavy blow: a large share of the target's health, a high tier, or a weighty art.
	var heavy: bool = float(amount) >= float(maximum) * HEAVY_SHARE or tier >= 4 or float(profile.hit_stop) >= 0.08
	target.position = home
	target.set_pose("hit")
	target.flash(1.0, color.lightened(0.75))
	target.squash(Vector2(1.18, 0.84) if heavy else Vector2(1.1, 0.9), 0.26)
	chip_hold = 0.35
	if enemy_target:
		enemy_hp = hp_after
	else:
		hero_hp = hp_after
	# A blow the shield took whole shows only the shield's number.
	if amount > 0:
		_number(target, amount, false, heavy)
	hit_resolved.emit(enemy_target, amount, hp_after)
	_effect(profile.impact, target.chest(), target.chest(), 0.48, color)
	var blow := Vector2(direction, -0.15).normalized()
	var size := float(layers.get("scale", 1.0)) * (1.25 if heavy else 1.0)
	SpriteFx.play(world, target.chest(), SpriteFx.recipe("impact", str(profile.impact)), color, blow, size)
	if heavy:
		SpriteFx.play(world, target.chest(), SpriteFx.recipes().get("heavy", []), color, blow, size)
		if motion_enabled:
			impact_point = target.chest()
			impact_until = Time.get_ticks_msec() + 70
	if float(layers.get("residue", 0.0)) > 0:
		_layer("residue", target.chest(), float(layers.residue), color, {"element": element})
	if float(layers.get("bloom", 0.0)) > 0:
		_layer("bloom", target.chest(), 0.6, color, {"strength": float(layers.bloom)})
	add_trauma(clampf(float(profile.shake) * float(layers.get("shake", 1.0)) * 0.09, 0.15, 0.6) + (0.25 if heavy else 0.0), blow)
	flash_alpha = (0.055 if profile.impact == "fire_explosion" else 0.0) + float(layers.get("flash", 0.0)) + (0.06 if heavy else 0.0) if motion_enabled else 0.0
	if heavy and motion_enabled and zoom < 0.02:
		zoom_focus = target.chest()
		var punch := create_tween()
		punch.tween_property(self, "zoom", 0.035, 0.05)
		punch.tween_property(self, "zoom", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	_emit_cue("impact", "impact_" + str(SOUND_ELEMENTS.get(visual_id, "beast")))
	if heavy:
		sound.emit("impact_heavy")
	var stop := clampf(float(profile.hit_stop) * (1.0 + float(layers.get("slow", 0.0)) * 2.0) + (0.05 if heavy else 0.0), HIT_STOP.x, HIT_STOP.y)
	await _freeze(stop)
	recoil_handle = create_tween()
	var knock := float(profile.recoil) * (1.6 if heavy else 1.0)
	recoil_handle.tween_property(target, "position:x", home.x + direction * knock, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	recoil_handle.tween_property(target, "position:x", home.x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if heavy:
		SpriteFx.play(world, target.position, SpriteFx.recipes().get("dust", []), Color.WHITE, Vector2(direction, 0), 0.9)
	flash_handle = create_tween()
	flash_handle.tween_method(func(value: float) -> void: target.flash(value, color.lightened(0.75)), 1.0, 0.0, 0.2)
	await _pause(0.1)

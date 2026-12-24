extends RefCounted
## Where painted art is expected. Anything missing falls back to code-drawn placeholders,
## so art can be dropped in later without code changes (see docs/ART_ASSETS.md).
const ROOT := "res://assets/art/"

static func map_path(region: String = "qingyun") -> String:
	return ROOT + "map/region_%s.png" % region

static func location_path(location_id: String) -> String:
	return ROOT + "locations/%s.png" % location_id

## Full-screen compositions stay separate from spot-window banners. data/art.json `location_art` lends
## one place's composition to another until it has its own (北岳 borrows 南明's).
static func fullscreen_location_path(location_id: String) -> String:
	var path := ROOT + "locations/%s_fullscreen.png" % location_id
	if ResourceLoader.exists(path):
		return path
	var lent := str(_config().get("location_art", {}).get(location_id, ""))
	if not lent.is_empty() and ResourceLoader.exists(ROOT + "locations/%s_fullscreen.png" % lent):
		return ROOT + "locations/%s_fullscreen.png" % lent
	return location_path(location_id)

## A spot's picture; data/art.json `scene_art` lends one scene's picture to another until it has its own.
static func scene_path(location_id: String, spot_id: String) -> String:
	var key := "%s_%s" % [location_id, spot_id]
	return ROOT + "scenes/%s.png" % str(_config().get("scene_art", {}).get(key, key))

## The imported texture at `path`, or null when that art has not been added yet.
## Kept once loaded: art drawn from a `_draw` (the duel's health frames, its emblems) is otherwise
## let go when the call returns, before the frame is rendered — it shows as a white box — and loaded
## from disk again every frame.
static var _textures := {}

static func texture(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	if not ResourceLoader.exists(path):
		return null
	var loaded := load(path) as Texture2D
	_textures[path] = loaded
	return loaded

## The vector art drawn for the interface (assets/art/ui/*.svg): status badges, qi orbs, grade badges, map
## markers, the seal, the paper tag and the divider. `name` is the path under ui/ without ".svg".
static func ui_icon(name: String) -> Texture2D:
	return texture(ROOT + "ui/%s.svg" % name)

## The box of a CheckBox, 22 pixels across however large it is drawn; paler while it cannot be ticked.
static func tick_box(name: String, disabled: bool) -> Texture2D:
	var drawn := ui_icon(name)
	if drawn == null:
		return null
	var image := drawn.get_image()
	if disabled:
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				var color := image.get_pixel(x, y)
				var grey := color.get_luminance()
				image.set_pixel(x, y, Color(grey, grey, grey, color.a * 0.6))
	var box := ImageTexture.create_from_image(image)
	box.set_size_override(Vector2i(22, 22))
	return box

## A small picture for a control: the art at `name`, shown `side` pixels square, smoothed as it shrinks.
static func icon_rect(name: String, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = ui_icon(name)
	rect.custom_minimum_size = Vector2(side, side)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_PASS
	return rect

## An item's picture (docs/WORLD_EXPANSION.md 2.8): data/art.json `item_art` if it names one, else the
## item's own file, else a picture shared by its kind (gear by base, slips by the art they teach, then the
## category). "" until any of them is drawn; lists then show the name alone.
static func item_icon_path(item: Dictionary, include_category: bool = true) -> String:
	var id := str(item.get("id", ""))
	var candidates: Array[String] = []
	var mapped := str(_config().get("item_art", {}).get(id, ""))
	if not mapped.is_empty():
		candidates.append(mapped)
	candidates.append(ROOT + "items/%s.png" % id.replace(":", "_"))
	if id.begins_with("e:"):
		candidates.append(ROOT + "items/gear_%s.png" % id.get_slice(":", 1))
	if id.begins_with("j:"):
		candidates.append(ROOT + "items/manual_%s.png" % id.get_slice(":", 2))
	if include_category:
		candidates.append(ROOT + "items/category_%s.png" % str(item.get("category", "")))
	for path: String in candidates:
		if ResourceLoader.exists(path):
			return path
	return ""

# --- Technique and treasure icons, composed from vector parts (assets/art/icons) ---------------------
# Each icon stacks three 64x64 SVG parts — a back by element, a subject, a frame by grade (白绿蓝紫橙红)
# — after the square, framed icons of 觅长生 and 鬼谷八荒. The parts' text is joined into one SVG and
# rasterized once per kind (Image.load_svg_from_string), so it works headless and needs no texture
# import; an exported build must include the *.svg files (export filter). The parts are written by
# tools/art/make_item_icons.py (the other UI art by tools/art/make_ui_art.py).
const ICONS := "res://assets/art/icons/"
const ICON_SCALE := 2.0
static var _icon_cache := {}
static var _part_cache := {}

## What a technique's icon shows: its archetype (法术, 连击, 重击, 疗愈, 护体; 吐纳, 炼体, 凝神, 元气). A sect's
## handwritten art is read by what it does.
static func technique_kind(t: Dictionary) -> String:
	if t.has("archetype"):
		return str(t.archetype)
	match str(t.get("kind", "")):
		"heal":
			return "mend"
		"guard":
			return "ward"
		# 印 and 聚气 turn and gather qi, and a named 心法 (《藏息录》) settles the breath: the 凝神 figure.
		"spirit", "passive":
			return "focus"
	if int(t.get("hits", 1)) > 1:
		return "barrage"
	var orbs := 0
	for key: String in t.get("cost", {}):
		orbs += int(t.cost[key])
	return "burst" if orbs >= 3 else "bolt"

## A technique's icon: its element's back, its kind, the frame of its tier. null if the parts are missing.
static func technique_icon(t: Dictionary) -> Texture2D:
	if t.is_empty():
		return null
	var element := str(t.get("element", "metal"))
	var grade := clampi(int(t.get("tier", 1)) - 1, 0, 5)
	return _composed("t:%s:%d" % [_art_part(t), grade], ["backs/" + element, _art_part(t), "frames/grade_%d" % grade])

## The figure of an art: its own (`arts/own_<id>.svg`) when it is a named one, else its kind's in its element.
static func _art_part(t: Dictionary) -> String:
	var own := "arts/own_" + str(t.get("id", ""))
	if not str(t.get("id", "")).contains(":") and FileAccess.file_exists(ICONS + own + ".svg"):
		return own
	return "arts/%s_%s" % [technique_kind(t), str(t.get("element", "metal"))]

## A 宝物's icon: its element's back (plain without one), its base in the tier's material, the tier's frame.
static func gear_icon(item: Dictionary) -> Texture2D:
	var id := str(item.get("id", ""))
	if not id.begins_with("e:"):
		return null
	var base := id.get_slice(":", 1)
	var tier := clampi(int(item.get("tier", 1)), 1, 5)
	var element := str(item.get("element", "none"))
	return _composed("e:%s:%d:%s" % [base, tier, element], ["backs/" + element, "gear/%s_%d" % [base, tier], "frames/grade_%d" % (tier - 1)])

## A 玉简's icon: the technique it teaches, with a jade slip in the corner.
static func manual_icon(content, item: Dictionary) -> Texture2D:
	var taught: Dictionary = content.technique(str(item.get("teaches", "")))
	if taught.is_empty():
		return null
	var element := str(taught.get("element", "metal"))
	var grade := clampi(int(taught.get("tier", 1)) - 1, 0, 5)
	return _composed("j:%s:%d" % [_art_part(taught), grade], ["backs/" + element, _art_part(taught), "frames/grade_%d" % grade, "slip"])

## A catalogue item's icon (data/items.json): its own drawing with its back, in the frame of its 品级.
## null for an item nobody drew yet.
static func goods_icon(content, item: Dictionary) -> Texture2D:
	var id := str(item.get("id", ""))
	if id.is_empty() or id.contains(":"):
		return null
	var grade: int = content.rarity_of(item)
	return _composed("i:%s:%d" % [id, grade], ["items/" + id, "frames/grade_%d" % grade])

## Any item's picture: its own painted art first, then a composed icon (宝物, 玉简, catalogue items), then
## the category's painted picture. null when none exists.
static func item_icon(content, item: Dictionary) -> Texture2D:
	var own := item_icon_path(item, false)
	if not own.is_empty():
		return texture(own)
	var composed: Texture2D = null
	match str(item.get("category", "")):
		"equipment":
			composed = gear_icon(item)
		"manual":
			composed = manual_icon(content, item)
		_:
			composed = goods_icon(content, item)
	if composed != null:
		return composed
	var shared := item_icon_path(item)
	return texture(shared) if not shared.is_empty() else null

static func _composed(key: String, parts: Array) -> Texture2D:
	if _icon_cache.has(key):
		return _icon_cache[key]
	var body := ""
	for part: String in parts:
		var inner := _part(part)
		if inner.is_empty():
			_icon_cache[key] = null
			return null
		body += inner
	var image := Image.new()
	if image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">%s</svg>' % body, ICON_SCALE) != OK:
		_icon_cache[key] = null
		return null
	image.generate_mipmaps()
	var made := ImageTexture.create_from_image(image)
	_icon_cache[key] = made
	return made

## A part's drawing: the SVG file's content between its <svg> tags, "" when missing.
static func _part(part: String) -> String:
	if _part_cache.has(part):
		return _part_cache[part]
	var path := ICONS + part + ".svg"
	var inner := ""
	if FileAccess.file_exists(path):
		var text := FileAccess.get_file_as_string(path)
		var start := text.find(">", text.find("<svg")) + 1
		inner = text.substr(start, text.rfind("</svg>") - start)
	_part_cache[part] = inner
	return inner

static func preferred_portrait_path(person_id: String) -> String:
	return str(_config().get("portrait_art", {}).get(person_id, ""))

## Only the known old pool copies yield to curated art; custom portrait files still win.
static func placeholder_portrait(person_id: String, path: String) -> bool:
	var digest := str(_config().get("portrait_placeholders", {}).get(person_id, ""))
	return not digest.is_empty() and not path.is_empty() and FileAccess.get_sha256(path) == digest

## A person cut out of their portrait's ground, to stand in a scene (tools/art/cut_portraits.py), or null.
## What moves in the painted places (scenery.gd).
static func scenery() -> Dictionary:
	return _config().get("scenery", {})

## What each room of a cave is furnished with on its map (data/art.json cave_rooms, cave_map.gd PROPS).
static func cave_rooms(cave_id: String) -> Dictionary:
	return _config().get("cave_rooms", {}).get(cave_id, {})

## Where the head is in someone's standing figure (data/art.json standing_heads).
static func standing_head(person_id: String) -> Array:
	var heads: Dictionary = _config().get("standing_heads", {})
	return heads.get(person_id, heads.get(preferred_portrait_path(person_id).get_file().get_basename(), [0.48, 0.18, 0.03, 0.19]))

static func standing(person_id: String) -> Texture2D:
	var path := ROOT + "standing/%s.png" % person_id
	if not ResourceLoader.exists(path):
		# Their portrait may go by a name of its own (portrait_art).
		path = ROOT + "standing/%s.png" % preferred_portrait_path(person_id).get_file().get_basename()
	return texture(path) if ResourceLoader.exists(path) else null

static func shop_keeper(location_id: String) -> String:
	return str(_config().get("shop_keepers", {}).get(location_id, ""))

static func portrait_path(person_id: String) -> String:
	return ROOT + "portraits/%s.png" % person_id

# Story illustrations are named for their scene, not their event, so data/art.json maps them.
static var _art_config := {}

static func _config() -> Dictionary:
	if _art_config.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
		_art_config = parsed if parsed is Dictionary else {"event_art": {}, "person_art": {}}
	return _art_config

## Where the map's route window stands, by region (map_view.gd).
static func map_panels() -> Dictionary:
	return _config().get("map_panels", {})

## Apply an atlas-specific layout only when that preferred texture was actually selected.
## Borrowed fallbacks and generated sect looks retain their original frame registration.
static func selected_actor(definition: Dictionary, path: String) -> Dictionary:
	var selected := definition.duplicate(true)
	selected.texture = path
	if not path.is_empty() and path == str(definition.get("preferred", "")):
		for key: String in definition.get("preferred_layout", {}):
			var value: Variant = definition.preferred_layout[key]
			if value == null:
				selected.erase(key)
			else:
				selected[key] = value
	return with_figure(selected)

## The definition with where its atlas's figure stands (data/art.json `figures`, by texture), if known.
static func with_figure(definition: Dictionary) -> Dictionary:
	var figure: Array = _config().get("figures", {}).get(str(definition.get("texture", "")), [])
	if figure.is_empty():
		return definition
	var placed := definition.duplicate(true)
	placed.figure = figure
	return placed

static func actor_definition(actor_id: String) -> Dictionary:
	var definition: Dictionary = _config().get("actors", {}).get(actor_id, {})
	var preferred := str(definition.get("preferred", ""))
	var path := preferred if not preferred.is_empty() and ResourceLoader.exists(preferred) else str(definition.get("texture", ""))
	return selected_actor(definition, path)

## One frame of a duel actor's atlas (data/art.json `actors`): {"texture", "region", "faces_right"}, or {}
## when the art is missing. The map's traveller is drawn with the hero's.
static func actor_frame(actor_id: String, frame: String) -> Dictionary:
	var definition := actor_definition(actor_id)
	var sheet := texture(str(definition.get("texture", "")))
	if sheet == null:
		return {}
	var columns := int(definition.get("columns", 1))
	var rows := int(definition.get("rows", 1))
	var index := int(definition.get("frames", {}).get(frame, 0))
	var cell := Vector2(sheet.get_width() / float(columns), sheet.get_height() / float(rows))
	var region := Rect2(Vector2(index % columns, index / columns) * cell, cell)
	if definition.has("frame_regions") and index < definition.frame_regions.size():
		var r: Array = definition.frame_regions[index]
		region = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	return {"texture": sheet, "region": region, "faces_right": bool(definition.get("faces_right", true))}

## The illustration of an event's key moment, or "" when it has none.
## Who or what is met on a walk through the wilds, as it stands on the route map; null when undrawn.
static func meeting_art(meeting_id: String) -> Texture2D:
	var path := str(_config().get("meeting_art", {}).get(meeting_id, ""))
	return texture(path) if not path.is_empty() and ResourceLoader.exists(path) else null

static func event_art(event_id: String) -> String:
	return str(_config().get("event_art", {}).get(event_id, ""))

## What stands in the small scene of an event without an illustration, {texture, ground, height}, or {}.
static func event_prop(event_id: String) -> Dictionary:
	var prop: Variant = _config().get("event_props", {}).get(event_id, {})
	return prop if prop is Dictionary else {}

## Someone met with a blade in hand, as a thing standing on the ground of `place`: the duel figure in one pose
## (`frame`), or, once beaten, down on their knees (assets/art/props/beaten_<figure>.png); {} when undrawn.
static func foe_prop(enemy_id: String, frame: String, place: String, beaten: bool = false) -> Dictionary:
	var ground := duel_ground(place)
	var shown := actor_frame(enemy_id, frame)
	if ground.is_empty() or shown.is_empty():
		return {}
	var definition := actor_definition(enemy_id)
	if beaten:
		var down := ROOT + "props/beaten_%s.png" % str(definition.get("texture", "")).get_file().get_basename()
		return {"texture": down, "ground_path": ground, "height": 0.42} if ResourceLoader.exists(down) else {}
	var stands: Array = definition.get("figure", [0.0, 1.0])
	# A little more above, for a hat stands higher than the head it was measured by.
	var top := maxf(0.0, float(stands[0]) - 0.05)
	var cut := AtlasTexture.new()
	cut.atlas = shown.texture
	cut.region = Rect2(shown.region.position + Vector2(0.0, shown.region.size.y * top), Vector2(shown.region.size.x, shown.region.size.y * (float(stands[1]) - top)))
	return {"picture": cut, "ground_path": ground, "height": 0.56, "shadow": 0.3}

## The picture a duel at `place` is fought before (battle_stage.gd), "" when it has none of its own.
static func duel_ground(place: String) -> String:
	for path: String in [str(_config().get("place_background", "")) % place, str(_config().get("place_battle_art", {}).get(place, ""))]:
		if not path.is_empty() and ResourceLoader.exists(path):
			return path
	return ""

## Where that thing stands: a duelling ground by name, or a scene (`scenes/town_inn`).
static func prop_ground(prop: Dictionary) -> String:
	if prop.has("ground_path"):
		return str(prop.ground_path)
	var ground := str(prop.get("ground", ""))
	return "res://assets/art/%s.png" % (ground if ground.contains("/") else "battle/" + ground)

## The illustration of the scene a person is met in (the storyteller on his stage), or "".
static func person_art(person_id: String) -> String:
	return str(_config().get("person_art", {}).get(person_id, ""))

## Small painted decorations for the scrolls, kept in the art catalog.
static func ui_art(art_id: String) -> String:
	return str(_config().get("ui_art", {}).get(art_id, ""))

# --- Local portrait pack (assets/local, committed with the project) -------------------
# Portrait images read straight from disk. The folder carries a .gdignore, so Godot does not import it;
# images are read straight from disk. Layout:
#   portraits/<person id>.png          replaces that person's portrait (":" written as "_", e.g. g_3.png)
#   portraits/pool/<gender>_<age>/*    pool for generated people; age is young, middle or old
#   portraits/pool/*                   pool images usable for anyone
# A file name starting with a role (disciple_, wanderer_, trader_, gatherer_, visitor_) is preferred
# for people of that role.
const LOCAL_PORTRAITS := "res://assets/local/portraits/"
const IMAGE_EXTENSIONS := ["png", "jpg", "jpeg", "webp"]
static var _local_cache := {}

## The image file for `base` (path without extension) if one exists, else "".
static func find_image(base: String) -> String:
	for extension: String in IMAGE_EXTENSIONS:
		if FileAccess.file_exists(base + "." + extension):
			return base + "." + extension
	return ""

static func local_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _local_cache.has(path):
		return _local_cache[path]
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		return null
	# Shown from the size of a card down to a thumbnail: the smaller levels keep the lines whole.
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_local_cache[path] = texture
	return texture

## Pool images by group ("male_young", ..., or "any"), each list sorted for stable assignment.
static func pool_index(root: String) -> Dictionary:
	# Listing the folder for every face of a crowd was most of what drawing a place cost; pictures the player adds
	# show up a moment later.
	if root == _pool_root and Time.get_ticks_msec() < _pool_until:
		return _pool_groups
	_pool_groups = _list_pool(root)
	_pool_hash = _pool_groups.hash()
	_pool_root = root
	_pool_until = Time.get_ticks_msec() + 2000
	return _pool_groups

static var _pool_groups := {}
static var _pool_hash := 0
static var _pool_root := ""
static var _pool_until := 0

## Tells one state of the pool from another.
static func pool_mark(root: String) -> int:
	pool_index(root)
	return _pool_hash

static func _list_pool(root: String) -> Dictionary:
	var groups := {}
	var pool := root.path_join("pool")
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(pool)):
		return groups
	for folder: String in [""] + Array(DirAccess.get_directories_at(pool)):
		var directory := pool.path_join(folder) if not folder.is_empty() else pool
		var files: Array[String] = []
		for file_name: String in DirAccess.get_files_at(directory):
			if file_name.get_extension().to_lower() in IMAGE_EXTENSIONS:
				files.append(directory.path_join(file_name))
		files.sort()
		if not files.is_empty():
			groups["any" if folder.is_empty() else folder] = files
	return groups

static func age_band(age: int) -> String:
	return "young" if age < 35 else ("middle" if age < 55 else "old")

## A generated person's pool image: same gender and age band first, then same gender, then anything;
## images named for the person's role are preferred. A pure function of the person and the pool, so
## a person always keeps their face; with more people than images, faces repeat across people.
static func pick_portrait(person_id: String, person: Dictionary, world_seed: int, index: Dictionary) -> String:
	if index.is_empty() or person.is_empty():
		return ""
	var gender: String = person.get("gender", "male")
	var candidates: Array = index.get("%s_%s" % [gender, age_band(int(person.get("age", 30)))], [])
	if candidates.is_empty():
		for key: String in index:
			if key.begins_with(gender + "_"):
				candidates = candidates + index[key]
	if candidates.is_empty():
		for key: String in index:
			candidates = candidates + index[key]
	var role: String = str(person.get("kind", "")) + "_"
	var preferred := candidates.filter(func(path: String) -> bool: return path.get_file().begins_with(role))
	var choices: Array = preferred if not preferred.is_empty() else candidates
	# A face lent to one of the story's own people is nobody else's: the next one is taken.
	var taken: Array = _config().get("portrait_taken", [])
	var at := absi(hash([world_seed, person_id])) % choices.size()
	for step: int in choices.size():
		var found: String = choices[(at + step) % choices.size()]
		if not found.get_file().get_basename() in taken:
			return found
	return choices[at]

static var _robes := {}

## The dye of a disciple's robe: their sect's colour (data/art.json sect_robes), a little lighter or darker,
## a little warmer or cooler from one person to the next. Null for anyone who wears none.
static func robe(person_id: String, person: Dictionary, file: String) -> ShaderMaterial:
	var dye: Variant = _config().get("sect_robes", {}).get(str(person.get("sect", "")))
	if not dye is Dictionary or not file.get_file().begins_with("disciple_"):
		return null
	var shade := absi(hash("robe:" + person_id)) % 9
	var key := "%s:%d" % [person.sect, shade]
	if not _robes.has(key):
		var material := ShaderMaterial.new()
		material.shader = load("res://assets/shaders/robe.gdshader")
		material.set_shader_parameter("hue", fposmod(float(dye.hue) + (shade % 3 - 1) * 5.0, 360.0) / 360.0)
		material.set_shader_parameter("saturation", float(dye.saturation))
		material.set_shader_parameter("value", float(dye.value) * (0.88 + 0.12 * float(shade / 3)))
		_robes[key] = material
	return _robes[key]

## Pool images for several people at once (tools and tests).
static func assign_pool(people: Dictionary, world_seed: int, index: Dictionary) -> Dictionary:
	var assigned := {}
	for person_id: String in people:
		if people[person_id].get("generated", false):
			assigned[person_id] = pick_portrait(person_id, people[person_id], world_seed, index)
	return assigned

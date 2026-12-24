class_name Stage
extends Node3D
## What every place shares: camera, sky, building blocks, collision, fight, HUD and menu.
## A place overrides _build(), and limits of the ground in inside().

const CAM_PITCH := 31.0
const CAM_FOV := 24.0

var ground: Node3D          # everything that belongs to the place, turned as it likes
var hero: Hero
var cam: Camera3D
var cam_dist := 17.5
var env: Environment
var focus := Vector3.ZERO
var close := 1.0               # how near the camera goes for a while; see fx/trance.gd
var _rapt := false             # breaking through
var trance: Trance
var _hearth := Vector3.INF     # the fire they sit by; then the camera looks there
var solids: Array[Vector3] = []   # x, z, radius in world space
var embers: Array[OmniLight3D] = []
var fight: Fight
var menu: Menu
var jolt := 0.0             # camera shake, metres
var surge := 0.0            # how strongly the place answers a great move
var talk: Talk
var people: Array[Person] = []
var spots: Array = []       # things to look at or walk through: {who, at, r, word}
var near := {}              # the one within reach now
var daylight := 0.0         # grass by day is another green
var peace := false          # a place where swords stay sheathed
var gleam := 1.0            # how strongly the ground answers sudden lights; snow answers too well
var tread := "step"         # the sound of a foot here
var place := ""             # name shown on arrival
const ROCKS := ["rubble", "rock1", "rock2", "boulder", "crag"]
const GROWN := ["snowfir", "snowrock", "bamboo", "sgate", "slamp", "hall", "tower", "dummy", "fir", "fir2", "dead", "maple", "maple2", "hillgod", "fern", "boulder", "log", "bones", "willow", "wood", "hbloom", "hbeds", "hhall", "hbooks", "hdry", "hjar", "htable", "hpile", "osman", "laundry", "stove", "horse"]      # never metal, never polished

var _veil: ColorRect
var _screens: Array = []    # tall things that may hide the hero: mesh, place, half width, height
var faded: Array[String] = []     # models that show here almost without colour
var snowy := false         # snow lies on the leaves
var ordeal: Tempest          # the thunder that is over him now, or null
var mossy := 0.0            # how much of a rock is green
var trip := false           # on a walk: the place is only scenery, its own story keeps silent
var sky := ""               # another hour or weather than the place was made in (see Weather)
var night := 0.0: set = _set_night       # 1 while the black umbrella hangs over everything (see Founder)
var patch := Vector3(0, 0, -1)           # x, z, radius: the one place where it is still day
var _by_day := {}
var _leaving := false
var _due := ""            # a conversation that starts by itself in a moment
var _due_in := 0.0
var _t := 0.0


func _ready() -> void:
	trip = Me.next.get("trip", false)
	Tale.road = trip
	Tale.home = false
	ground = Node3D.new()
	add_child(ground)
	fight = Fight.new()
	fight.world = self
	fight.snd = Snd.new()
	fight.snd.place = (get_script() as Script).resource_path.get_file().get_basename()
	fight.hud = Hud.new()
	fight.hud.fight = fight
	hero = Hero.new()
	hero.world = self
	hero.fight = fight
	fight.hero = hero
	_build()
	var layer := CanvasLayer.new()
	layer.add_child(fight.hud)
	fight.add_child(fight.snd)
	add_child(fight)
	talk = Talk.new()
	talk.world = self
	talk.ended.connect(_told)
	layer.add_child(talk)
	_veil = ColorRect.new()
	_veil.color = Color(0.008, 0.011, 0.016)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	create_tween().tween_property(_veil, "modulate:a", 0.0, 0.9)
	menu = Menu.new()
	menu.world = self
	menu.chosen.connect(_chose)
	layer.add_child(menu)
	add_child(layer)
	add_child(hero)
	sky = Me.next.get("sky", sky)
	if trip and not Trip.here(Me.d.trip).is_empty():
		sky = Trip.sky(Trip.here(Me.d.trip))
	Weather.over(self, sky)
	Fine.apply(self, Me.d.fine)
	cam = Camera3D.new()
	cam.fov = CAM_FOV
	cam.near = 2.0
	cam.far = 160.0
	add_child(cam)
	cam.make_current()
	focus = hero.position
	if not trip:
		_opened(layer)
	var args := OS.get_cmdline_user_args()
	if has_meta("driven"):
		pass
	elif args.size() > 0:
		var c: Node = load("res://capture.gd").new()
		c.set("world", self)
		c.set("args", args)
		add_child(c)
	else:
		start_here()
	_move_camera(1.0)


func start_here() -> void:
	if trip:
		_travel()
	else:
		_begin()


## A stage of a walk (云游): a fight, a meeting, a fire, a market.
func _travel() -> void:
	Me.use("tale")
	Tale.road = true
	var n := Trip.here(Me.d.trip)
	if n.is_empty():
		go("terrace")
		return
	var from: Array = Trip.PLACES[n.place][1]
	var p: Array = from[n.roll % from.size()]
	hero.position = hold_in(ground.to_global(Vector3(p[0], 0, p[1])))
	focus = hero.position
	hero.hp = maxf(1.0, float(Me.s.hp) * float(Me.d.trip.hp))
	hero.ghost = Me.d.trip.hp
	fight.state = "roam"
	fight.hud.title(n.name)
	fight.cleared.connect(_road_clear)
	if Bond.beside(Me.d) != "":
		Mate.join(fight, Bond.beside(Me.d))
	if n.kind in ["fight", "tide", "guard", "elite", "boss"]:
		peace = false
		fight.stage(Trip.plan(n, Me.d.trip.done, Me.d.level, Me.s, Bond.weight(Me.d)))
		return
	peace = true
	fight.snd.music("calm", -15.0)
	if n.kind == "rest":
		_by_the_fire()
		soon("rest", 3.2)
		return
	var ids := Road.MEET.keys()
	ids = ids.filter(func(i: String) -> bool: return Road.MEET[i] == "" or Road.MEET[i] != Bond.beside(Me.d))
	var id: String = "market" if n.kind == "market" else ids[n.roll % ids.size()]
	var who: String = "man" if n.kind == "market" else Road.MEET[id]
	if who == "":
		soon(id, 1.8)
		return
	var at := hold_in(hero.position + Vector3(3.0, 0, -1.6))
	if at.distance_to(hero.position) < 1.8:
		at = hold_in(hero.position + Vector3(-3.0, 0, -0.6))
	var q := person(who, at, {"granny": 1.5, "xiaoman": 1.3, "lu": 1.84}.get(who, 1.74), rad_to_deg(atan2(hero.position.x - at.x, hero.position.z - at.z)))
	q.who = id


## The best place to sit within `reach`: bare ground all round it and nothing tall between it and the eye.
func room_to_sit(reach: float) -> Vector3:
	var best := hero.position
	var most := -99.0
	for i in 41:
		var a := TAU * i / 40.0
		var p := hero.position if i == 40 else hold_in(hero.position + Vector3(sin(a), 0, cos(a) * 0.8) * (0.4 + (reach - 0.4) * fposmod(i * 0.37, 1.0)), 1.2)
		var free := -0.35 * p.distance_to(hero.position)
		for k in 16:
			var w := p + (Vector3(sin(TAU * k / 10.0), 0, cos(TAU * k / 10.0)) * 1.5 if k < 10 else Vector3(-0.8 + 0.8 * (k % 3), 0, 2.2 + 0.9 * ((k - 10) / 3)))
			free += float(hold_in(w, 0.3).distance_to(Vector3(w.x, 0, w.z)) < 0.15)
		if free > most:
			most = free
			best = p
	return best


## Night falls, there is a fire, and they sit down on two sides of it.
func _by_the_fire() -> void:
	var best: Vector3 = room_to_sit(3.0)
	var fire := Campfire.light(self, best)
	hero.position = hold_in(best + Vector3(-1.05, 0, -0.42))
	hero.sit_down(best)
	if fight.mate:
		fire.seat(fight.mate)
	_hearth = best
	var t := create_tween().set_parallel()
	t.tween_method(_set_night, 0.0, 0.66 if env.ambient_light_energy * env.ambient_light_color.v > 0.42 else 0.45, 2.4)
	t.tween_property(self, "cam_dist", cam_dist * 0.66, 2.8).set_trans(Tween.TRANS_SINE)


## The last wave of a stage is down.
func _road_clear() -> void:
	var n := Trip.here(Me.d.trip)
	if n.is_empty():
		return
	peace = true
	fight.snd.music("calm", -14.0)
	var got := Trip.prize(n, Me.d.trip.done)
	if n.kind == "guard":
		var kept := float(fight.plan.get("kept", 0.0))
		if kept <= 0.0:                     # nobody thanks him
			got.xp = got.xp / 2
			got.gear = []
		else:
			hero.heal(0.20 * kept)
			if kept > 0.3 and randf() < 0.5:
				fight.give_book(hero.position + Vector3(-0.9, 0, 0.5))
	Me.gain(got.xp)
	hero.heal(0.10)
	fight.hud.word(hero.position + Vector3(0, 2.2, 0), "修为 +%d" % got.xp)
	if not got.gear.is_empty():
		Loot.drop(fight, Gear.found(got.gear[0], got.gear[1], fight._rng), hero.position + Vector3(1.0, 0, 0.5))
	if n.kind == "elite" and randf() < 0.55:
		fight.give_book(hero.position + Vector3(-0.9, 0, 0.5))
	soon("@road", 3.0)


## This stage is done with: the map opens, or the walk is over.
func _road_on() -> void:
	var n := Trip.here(Me.d.trip)
	if n.is_empty():
		return
	Bond.grow(Me.d, Bond.worth(n.kind))
	Trip.passed(Me.d.trip, hero.hp / float(Me.s.hp))
	Me.refresh()
	if Me.d.trip.on:
		Me.write()
		menu.open("trip")
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var news := Hold.walked(Me.d, true, rng)
	Me.refresh()
	Me.write()
	if Me.d.flags.has("ch4_done"):
		fight.hud.close_chapter("第%s程　走完了" % Hud.han(int(Me.d.trip.done)), "　".join(news) if not news.is_empty() else "该回家了。", "hold")
		return
	fight.hud.close_chapter("第%s程　走完了" % Hud.han(int(Me.d.trip.done)), "拦路的人让开了。前面还有山，山后面还有。")


## The same picture with its colour almost gone: moss under ash.
func _faded(n: String, tex: Texture2D) -> Texture2D:
	if not _cache.has("faded " + n):
		var im := tex.get_image()
		if im == null:                 # nothing is drawn without a window
			return tex
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		im.adjust_bcs(1.0, 1.0, 0.28)
		im.generate_mipmaps()
		_cache["faded " + n] = ImageTexture.create_from_image(im)
	return _cache["faded " + n]


## Somewhere a foe may come from: in reach of the eye, not on top of him.
func open_spot() -> Vector3:
	var best := hero.position
	var far := 0.0
	for i in 20:
		var a := randf() * TAU
		var p := hold_in(hero.position + Vector3(sin(a) * 6.4, 0, cos(a) * 4.6) * randf_range(0.85, 1.1), 0.5)
		var d := p.distance_to(hero.position)
		if fight.foes.any(func(f: Foe) -> bool: return f.position.distance_to(p) < 1.4):
			d *= 0.5
		if d > far:
			far = d
			best = p
		if d > 4.2:
			break
	return best


## The place itself: ground, walls, lights. Sets hero.position.
func _build() -> void:
	pass


## HUD and menu exist now; add what this place needs on top.
func _opened(_layer: CanvasLayer) -> void:
	pass


## Called once the player is here (not in tests).
func _begin() -> void:
	pass


## Nearest point of the ground to p.
func inside(p: Vector3) -> Vector3:
	return p


func _live(_delta: float) -> void:
	pass


## True while the player is reading or choosing and nobody should move.
func quiet() -> bool:
	return _rapt or talk.busy() or menu.page != "" or _leaving


## Whatever stands between the camera and the hero turns to glass.
func _see_through(delta: float) -> void:
	var a := hero.global_position + Vector3(0, 0.9, 0)
	var d := cam.global_position - a
	var flat := Vector2(d.x, d.z)
	_screens = _screens.filter(func(q: Array) -> bool: return is_instance_valid(q[0]))
	for q: Array in _screens:
		var m: GeometryInstance3D = q[0]
		var o := Vector2(q[1].x - a.x, q[1].z - a.z)
		var want := 0.0
		if absf(o.x) < 9.0 and o.y > 0.2 and o.y < 14.0:
			var u := clampf(o.dot(flat) / flat.length_squared(), 0.0, 1.0)
			if u > 0.0 and (o - flat * u).length() < float(q[2]) + 0.25 and a.y + d.y * u < float(q[1].y) + float(q[3]):
				want = 0.72
		if m.transparency != want:
			m.transparency = move_toward(m.transparency, want, delta * 3.5)
			if m.has_node("leaves"):
				(m.get_node("leaves") as MeshInstance3D).set_instance_shader_parameter("thin", m.transparency)


## A foe has died here.
func felled(_f: Foe) -> void:
	pass


## The end of a conversation; "@wood" and the like lead somewhere.
func _told(to: String) -> void:
	if to in ["@town", "@wood", "@terrace", "@pass", "@yard", "@pool", "@cliff", "@lamps", "@peak", "@home", "@ferry", "@tea", "@salt", "@heaven", "@old", "@grave", "@core"]:
		go(to.trim_prefix("@"), {"tale": true})
	elif to == "@road":
		_road_on()
	elif to == "@road_fight":
		var n := Trip.here(Me.d.trip)
		n.kind = "elite"
		peace = false
		for p in people:
			p.visible = false
		fight.stage(Trip.plan(n, Me.d.trip.done, Me.d.level, Me.s, Bond.weight(Me.d)))


func _set_night(k: float) -> void:
	night = k
	if _by_day.is_empty():
		_by_day = {"far": env.background_color, "air": env.ambient_light_energy, "mist": env.fog_light_color, "suns": []}
		for l: Node in get_children():
			if l is DirectionalLight3D:
				_by_day.suns.append([l, l.light_energy])
	var dark := Color(0.012, 0.014, 0.024)
	env.background_color = (_by_day.far as Color).lerp(dark, k)
	env.fog_light_color = (_by_day.mist as Color).lerp(dark, k)
	env.ambient_light_energy = lerpf(_by_day.air, 0.10, k)
	for q: Array in _by_day.suns:
		(q[0] as DirectionalLight3D).light_energy = float(q[1]) * lerpf(1.0, 0.10, k)
	_nightly(k)


## What a place has to do besides when night falls on it.
func _nightly(_k: float) -> void:
	pass


## Something to look at (word 查看) or to go through (word 离开).
func spot(who: String, at: Vector3, r: float, word := "查看") -> void:
	spots.append({"who": who, "at": at, "r": r, "word": word})


func person(who: String, at: Vector3, tall: float, face := 0.0, solid := true) -> Person:
	var p := Person.make(self, who, at, tall, face)
	people.append(p)
	if solid:
		solids.append(Vector3(at.x, at.z, 0.34))
	return p


## A conversation that begins by itself after a while. Until then nobody else can be spoken to, and it waits for open pages.
func soon(who: String, seconds: float) -> void:
	_due = who
	_due_in = seconds


func _speak_up(delta: float) -> void:
	if _due == "" or ordeal or quiet() or hero.dead:
		return
	_due_in -= delta
	if _due_in <= 0.0:
		var who := _due
		_due = ""
		if who.begins_with("@"):
			_told(who)
		else:
			talk.begin(who)


func _reach() -> void:
	near = {}
	if _due != "" or ordeal or quiet() or not fight.foes.is_empty() or fight.state in ["still", "fight"]:
		return
	var best := 99.0
	for p in people:
		if not p.visible:
			continue
		var d := p.global_position.distance_to(hero.position)
		if d < 1.7 and d < best:
			best = d
			near = {"who": p.who, "word": "交谈", "at": p.global_position + Vector3(0, 2.05, 0)}
	for s: Dictionary in spots:
		var d: float = (s.at as Vector3).distance_to(hero.position)
		if d < s.r and d < best:
			best = d
			near = {"who": s.who, "word": s.word, "at": s.at + Vector3(0, 1.5, 0)}


## 打坐突破, whenever the 修为 is there and nobody is hunting him.
func may_sit() -> bool:
	return Me.course == "tale" and Me.ready_to_rise() and fight.state == "roam" and fight.foes.is_empty() and _due == "" and ordeal == null and not quiet() and not hero.dead


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or quiet():
		return
	if e.physical_keycode == KEY_E and not near.is_empty():
		get_viewport().set_input_as_handled()
		fight.hud.did("talk")
		talk.begin(near.who)
	elif e.physical_keycode == KEY_T and may_sit():
		get_viewport().set_input_as_handled()
		sit()


func sit() -> void:
	if Ordeal.due(Me.d, Me.course == "tale"):
		if ordeal == null:
			fight.hud.did("rise")
			ordeal = Tempest.begin(self)
		return
	_ascend()


## The sky has finished with him, one way or the other.
func after_ordeal(won: bool) -> void:
	hero.hp = Me.s.hp if won else float(Me.s.hp) * 0.6
	if won:
		_ascend()
	elif trip and Me.d.trip.on and int(Me.d.trip.next) < 0:
		menu.open("trip")


func _ascend() -> void:
	if _rapt:
		return
	fight.hud.did("rise")
	_rapt = true
	var great := Ordeal.NAMES.has(int(Me.d.level))
	trance = Trance.begin(self, great)
	trance.risen.connect(_risen.bind(great))
	trance.over.connect(_choose_boon)


func _risen(great: bool) -> void:
	surge = 2.0
	fight.snd.play("bell", -2.0, 0.8)
	Fx.burst(self, hero.position + Vector3(0, 0.3, 0), Color(2.4, 1.9, 0.8), 80, 4.0, 1.4, 0.06, Vector3.UP, 30, 2.0)
	Fx.dust(self, hero.position, 14 if great else 8, 1.2, 3.4)
	fight.shake(0.22 if great else 0.10)
	if great:
		fight.snd.play("boom", -7.0, 0.7)
	Me.rise("")


func _choose_boon() -> void:
	_rapt = false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var three := Boons.offer(Me.d.boons, Me.d.level, rng)
	if three.is_empty():
		_go_on()
	else:
		menu.offer(three)


## Leaves for another place. `with` tells it what to open with.
func go(stage: String, with := {}) -> void:
	if _leaving:
		return
	if has_meta("driver"):
		Me.next = with
		get_meta("driver")._open_place.call_deferred(stage)
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_veil, "modulate:a", 1.0, 0.45)
	await tw.finished
	Me.next = {"stage": stage}
	Me.next.merge(with)
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_t += delta
	for i in embers.size():
		var l := embers[i]
		l.light_energy = float(l.get_meta("e")) * (0.86 + 0.09 * sin(_t * 9.0 + i * 2.1) + 0.07 * sin(_t * 17.0 + i))
	surge = move_toward(surge, 0.0, delta * 0.8)
	jolt = move_toward(jolt, 0.0, delta * 0.45)
	_live(delta)
	_speak_up(delta)
	_reach()
	_see_through(delta)
	_move_camera(1.0 - exp(-delta * 4.0))


func _move_camera(k: float) -> void:
	if cam.has_meta("fixed"):
		return
	if _title_view():
		return
	focus = focus.lerp(_look() if _hearth == Vector3.INF else _hearth + Vector3(0, 0, 0.9), k)
	aim(focus + Vector3(0, 0.7, 0), cam_dist * close)
	if jolt > 0.0:
		cam.position += cam.global_basis * Vector3(sin(_t * 71.0), sin(_t * 93.0 + 1.0), 0) * jolt


## Where the camera would like to look.
func _look() -> Vector3:
	return hero.position


func _title_view() -> bool:
	return false


func aim(at: Vector3, dist: float) -> void:
	var p := deg_to_rad(CAM_PITCH)
	cam.position = at + Vector3(0, sin(p), cos(p)) * dist
	cam.look_at(at, Vector3.UP)


func _lamp(at: Vector3, colour: Color, energy: float, reach: float, shadow := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.shadow_blur = 1.5
	l.light_volumetric_fog_energy = 1.2
	l.set_meta("e", energy)
	add_child(l)
	l.global_position = at
	embers.append(l)
	return l


func _tex(n: String) -> Texture2D:
	return load("res://art/" + n) as Texture2D


## Earth and grass as they look close by, for the ground shader.
func grain(m: ShaderMaterial) -> void:
	for q: String in ["soil", "soil_n", "turf", "turf_n"]:
		m.set_shader_parameter(q, _tex((q if "_" in q else q + "_c") + ".jpg"))
	m.set_shader_parameter("real", 1.0)


## Loose rock keeps its shape but gets real stone, and moss where it looks up (see `mossy`).
func _rock(was: StandardMaterial3D, tint: Color, foot: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/rock.gdshader")
	for q: Array in [["own", was.albedo_texture], ["grain", _tex("stone_c.jpg")], ["grain_n", _tex("stone_n.jpg")], ["green", _tex("turf_c.jpg")], ["noise", _tex("cloud.png")], ["tint", tint], ["moss", mossy], ["snow", 1.0 if snowy else 0.0], ["foot", foot]]:
		m.set_shader_parameter(q[0], q[1])
	if was.normal_texture:
		m.set_shader_parameter("bumps", was.normal_texture)
		m.set_shader_parameter("bumpy", 1.0)
	return m


## Rain water left standing: [x, z, width, depth] each. One mirror serves them all.
func puddles(all: Array, over: Color, rain := 1.0, mud := Color(0.070, 0.058, 0.044), share := 0.4) -> void:
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/puddle.gdshader")
	for q: Array in [["noise", _tex("cloud.png")], ["sky", over], ["rain", rain], ["mud", mud], ["vivid", 0.95 if rain > 0.0 else 0.62]]:
		s.set_shader_parameter(q[0], q[1])
	Mirror.under(self, s, ground.global_position.y + 0.02, share)
	for i in all.size():
		var q := PlaneMesh.new()
		q.size = Vector2(all[i][2], all[i][3])
		var m := MeshInstance3D.new()
		m.mesh = q
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = Mirror.WATER
		m.position = Vector3(all[i][0], 0.012 + 0.0006 * i, all[i][1])
		ground.add_child(m)


func stone(tint := Color(1, 1, 1), size := 0.42) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("stone_c.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = _tex("stone_n.jpg")
	m.normal_scale = 1.1
	m.roughness = 0.86
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * size
	return m


func block(size: Vector3, at: Vector3, mat: Material, parent: Node3D = null, bevel := 0.025) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bevelled(size, bevel)
	mi.material_override = mat
	mi.position = at
	(parent if parent else ground).add_child(mi)
	return mi


## A box whose edges are cut, so that the moon has something to catch.
func _bevelled(s: Vector3, b: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := s * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.6)
	var i := h - Vector3.ONE * b
	var quad := func(a: Vector3, c: Vector3, d: Vector3, e: Vector3) -> void:
		var n := (c - a).cross(d - a).normalized()
		var mid := (a + c + d + e) / 4.0
		var pts := [a, c, d, a, d, e]
		if n.dot(mid) > 0.0:
			pts = [a, d, c, a, e, d]
		else:
			n = -n
		for p: Vector3 in pts:
			st.set_normal(n)
			st.add_vertex(p)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = uv.x * i[u]
				p[v] = uv.y * i[v]
				q.append(p)
			quad.call(q[0], q[1], q[2], q[3])
			for sv: float in [-1.0, 1.0]:
				var e: Array[Vector3] = []
				for w: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1)]:
					var p := Vector3.ZERO
					p[ax] = sg * (h[ax] if w.x < 0.5 else i[ax])
					p[u] = sv * (i[u] if w.x < 0.5 else h[u])
					p[v] = w.y * i[v]
					e.append(p)
				quad.call(e[0], e[1], e[2], e[3])
	for c in 8:                   # and the eight corners
		var s_ := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		var z := s_ * Vector3(i.x, i.y, h.z)
		quad.call(s_ * Vector3(h.x, i.y, i.z), s_ * Vector3(i.x, h.y, i.z), z, z)
	return st.commit()


var _cache := {}

## Puts a model down with its foot on the ground, `tall` metres high. `at` is in ground space.
func prop(n: String, at: Vector3, tall: float, turn := 0.0, tint := Color(1, 1, 1), radius := 0.0, parent: Node3D = null, lean := Vector3.ZERO, thin := 1.0) -> Node3D:
	if not ResourceLoader.exists("res://art/props/%s.glb" % n):
		push_warning("no model " + n)
		return null
	if not _cache.has(n):
		var ps := load("res://art/props/%s.glb" % n) as PackedScene
		var root := ps.instantiate()
		var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_cache[n] = [mi.mesh, mi.get_active_material(0)]
		root.free()
	var mesh: Mesh = _cache[n][0]
	var box := mesh.get_aabb()
	var hold := Node3D.new()
	hold.position = at
	hold.rotation_degrees = Vector3(lean.x, turn, lean.z)
	(parent if parent else ground).add_child(hold)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var k := tall / box.size.y
	m.scale = Vector3(k, k, k * thin)
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z * thin) * k
	var mat := (_cache[n][1] as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	if n in faded:
		mat.albedo_texture = _faded(n, mat.albedo_texture)
	if n in GROWN:
		mat.metallic_texture = null
		mat.metallic = 0.0
		mat.roughness_texture = null
		mat.roughness = 0.88
		mat.metallic_specular = 0.30
	if ResourceLoader.exists("res://art/%s_e.png" % n):
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture = _tex(n + "_e.png")
		mat.emission_energy_multiplier = 4.5
	m.set_surface_override_material(0, _rock(mat, tint, hold.global_position.y) if n in ROCKS else mat)
	if mesh.get_surface_count() > 1:
		m.set_surface_override_material(1, stone(Color(0.62, 0.62, 0.62), 0.8))
	hold.add_child(m)
	if n in SPRIGS:
		_dress(m, n, tint)
	if tall > 1.9 and lean == Vector3.ZERO:
		var flat := maxf(box.size.x, box.size.z * thin) * k * 0.42
		_screens.append([m, hold.global_position, flat, tall])
	if radius > 0.0:
		var w := hold.global_position
		solids.append(Vector3(w.x, w.z, radius))
	return hold


## Which sprigs a tree is dressed in. The cards are made by mkleaves.py and lie in art/leaves.
const SPRIGS := {"osman": "osman", "maple": "maple", "maple2": "maple", "fir": "fir", "fir2": "fir", "pine": "pine", "willow": "willow", "bamboo": "bamboo", "snowfir": "fir", "hbloom": "cherry", "plum": "plum"}
const HUES := {"pine": Vector3(0.42, 0.56, 0.58), "osman": Vector3(1.0, 1.0, 0.86), "snowfir": Vector3(0.62, 0.74, 0.78), "bamboo": Vector3(0.74, 0.80, 0.66)}


func _dress(m: MeshInstance3D, n: String, tint: Color) -> void:
	var key := "leaves " + n
	if not _cache.has(key):
		var root := (load("res://art/leaves/%s.glb" % n) as PackedScene).instantiate()
		_cache[key] = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		root.free()
	var l := MeshInstance3D.new()
	l.name = "leaves"
	l.mesh = _cache[key]
	l.lod_bias = 128.0            # fewer corners would tear the cards
	l.extra_cull_margin = 0.5
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF          # the hard leaves inside do that
	var mat := ShaderMaterial.new()
	mat.shader = load("res://fx/leaf.gdshader")
	mat.set_shader_parameter("sprigs", _tex("leaves/%s.png" % SPRIGS[n]))
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) * (HUES.get(n, Vector3.ONE) as Vector3))
	mat.set_shader_parameter("keep", 0.16 if n == "pine" else 0.38)
	mat.set_shader_parameter("snow", 1.0 if n == "snowfir" else ((0.3 if n == "plum" else 0.75) if snowy else 0.0))
	mat.set_shader_parameter("ash", 0.85 if n in faded else 0.0)
	l.set_surface_override_material(0, mat)
	m.add_child(l)


## Many of one thing, laid out in squares so that those far away can be drawn with fewer corners and those out of sight not at all.
func scatter(mesh: Mesh, mat: Material, where: Array[Transform3D], side := 9.0) -> void:
	var heap := {}
	for t in where:
		var c := Vector2i(floori(t.origin.x / side), floori(t.origin.z / side))
		if not heap.has(c):
			heap[c] = [] as Array[Transform3D]
		(heap[c] as Array[Transform3D]).append(t)
	for c: Vector2i in heap:
		var mine: Array[Transform3D] = heap[c]
		var mid := Vector3((c.x + 0.5) * side, 0, (c.y + 0.5) * side)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = mine.size()
		for i in mine.size():
			mm.set_instance_transform(i, Transform3D(mine[i].basis, mine[i].origin - mid))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.position = mid
		if mid.length() > 24.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.add_child(mi)


## Iron links hanging between two points.
func _chain(a: Vector3, b: Vector3) -> void:
	var tor := TorusMesh.new()
	tor.inner_radius = 0.045
	tor.outer_radius = 0.078
	tor.rings = 14
	tor.ring_segments = 7
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.15, 0.12)
	m.metallic = 0.55
	m.roughness = 0.6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tor
	var sag := 0.55
	var at := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
	var n := int(a.distance_to(b) * 1.08 / 0.135)
	mm.instance_count = n
	for i in n:
		var u := (i + 0.5) / n
		var along: Vector3 = (at.call(u + 0.01) - at.call(u - 0.01)).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var up := side.cross(along)
		if i % 2 == 0:
			var h := side
			side = up
			up = -h
		mm.set_instance_transform(i, Transform3D(Basis(along * 1.35, up, side * 0.85), at.call(u)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	add_child(mi)


## Keeps a walker on the stone and out of the pillars.
func hold_in(p: Vector3, r := 0.28) -> Vector3:
	p = inside(p)
	for s in solids:
		var d := Vector2(p.x - s.x, p.z - s.y)
		if d.length() < s.z + r:
			d = d.normalized() * (s.z + r) if d.length() > 0.001 else Vector2(0, s.z + r)
			p.x = s.x + d.x
			p.z = s.y + d.y
	p.y = 0.0
	return p


## Does something flying at chest height run into a pillar or leave the stone?
func blocked(p: Vector3) -> bool:
	if inside(p).distance_to(Vector3(p.x, inside(p).y, p.z)) > 1.6:
		return true
	for s in solids:
		if s.z > 0.4 and Vector2(p.x - s.x, p.z - s.y).length() < s.z * 0.8:
			return true
	return false


## The point on the stone under the pointer.
func under_mouse() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(m)
	var dir := cam.project_ray_normal(m)
	return from + dir * (from.y / maxf(-dir.y, 0.05))


func enter(n: int) -> void:
	Me.next = {}
	menu.open("")
	hero.script_dir = Vector3.INF if OS.get_cmdline_user_args().is_empty() else hero.script_dir
	fight.hud.clear()
	fight.begin(n)


## The result has been read. Rise if there is enough 修为, otherwise straight on.
func after(won: bool) -> void:
	if _rapt:
		return
	if menu.page != "":
		return
	if not won and trip:
		Trip.failed(Me.d.trip)
		Hold.walked(Me.d, false, fight._rng)
		Me.refresh()
		Me.write()
		if Me.d.flags.has("ch4_done"):
			go("hold", {"tale": true})
		else:
			go("terrace")
		return
	if not won:
		if Me.course == "tale":
			Me.falls += 1
		_retry()
		return
	fight.hud.clear()
	if Me.ready_to_rise():
		sit()
		return
	_go_on()


func _retry() -> void:
	Me.next = {"trial": fight.trial}
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _chose(id: String) -> void:
	Me.rise_boon(id)
	fight.hud.title(Boons.ALL[id].name)
	_go_on()


func _go_on() -> void:
	hero.hp = minf(Me.s.hp, hero.hp + float(Me.s.hp) * 0.5)
	hero.ghost = hero.hp / float(Me.s.hp)
	hero.qi = Me.s.qi
	if trip and Me.d.trip.on and int(Me.d.trip.next) < 0:
		menu.open("trip")
	if Me.course == "trial":
		fight.again(fight.trial + 1)


## A dark sky with fog, glow and contact shadow; places change what they need in `env`.
func _sky() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.040, 0.055, 0.078)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.50, 0.56, 0.64)
	e.ambient_light_energy = 0.30
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.6
	e.ssao_power = 1.6
	e.ssil_enabled = true
	e.ssil_radius = 3.0
	e.ssil_intensity = 0.9
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(4, 0.7)
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.055, 0.080, 0.120)
	e.fog_density = 0.0006
	e.fog_height = -2.4
	e.fog_height_density = 0.10
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.0045
	e.volumetric_fog_albedo = Color(0.72, 0.82, 0.95)
	e.volumetric_fog_length = 48.0
	e.volumetric_fog_anisotropy = 0.35
	e.volumetric_fog_ambient_inject = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.10
	e.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	env = e


## A light like the sun or moon, standing at `from` and looking at the middle.
func sun(from: Vector3, colour: Color, energy: float, shadow := false, mask := 0xFFFFF) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.light_specular = 1.0 if shadow else 0.2
	l.light_cull_mask = mask
	l.light_volumetric_fog_energy = 0.7 if shadow else 0.0
	if shadow:
		l.light_angular_distance = 0.7
		l.shadow_enabled = true
		l.shadow_blur = 1.1
		l.shadow_bias = 0.045
		l.shadow_normal_bias = 1.7
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		l.directional_shadow_max_distance = 40.0
	add_child(l)
	l.look_at_from_position(from, Vector3.ZERO, Vector3.UP)
	return l


## Tufts of grass at the given transforms.
func grass(xs: Array[Transform3D]) -> void:
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in [[-0.012, 0.0], [0.012, 0.0], [0.010, 0.09], [-0.012, 0.0], [0.010, 0.09], [-0.006, 0.09], [-0.006, 0.09], [0.010, 0.09], [0.020, 0.17]]:
		blade.set_uv(Vector2(0.5, v[1] / 0.17))
		blade.set_normal(Vector3.UP)
		blade.add_vertex(Vector3(v[0], v[1], (v[1] as float) * (v[1] as float) * 1.4))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color(rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://grass.gdshader")
	sm.set_shader_parameter("day", daylight)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)


## Adds one tuft to a list for grass().
func tuft(xs: Array[Transform3D], o: Vector3, rng: RandomNumberGenerator, wide := 0.07, tall := 1.0) -> void:
	for k in rng.randi_range(8, 26):
		var s := rng.randf_range(0.5, 1.35) * tall
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.55))
		xs.append(Transform3D(b.scaled(Vector3(s, s, s)), o + Vector3(rng.randfn(0, wide), 0, rng.randfn(0, wide))))


## Drifting sparks or motes. ring > 0 lets them rise from a ring, otherwise from a ball of `ball` metres.
## A mist that lies on the ground. `size` is the box it fills; needs the volumetric fog that `_sky` turns on.
func mist(at: Vector3, size: Vector3, tint := Color(0.62, 0.72, 0.92), thick := 0.30) -> void:
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/mist.gdshader")
	for q: Array in [["noise", _tex("cloud.png")], ["tint", tint], ["thick", thick], ["high", size.y]]:
		s.set_shader_parameter(q[0], q[1])
	var f := FogVolume.new()
	f.size = Vector3(size.x, size.y * 2.0, size.z)
	f.material = s
	f.position = at
	ground.add_child(f)


func motes(at: Vector3, colour: Color, amount: int, life: float, size: float, speed: Vector2, ball := 0.24, ring := 0.0, box := Vector3.ZERO) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_fog = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _tex("dot.png")
	mat.vertex_color_use_as_albedo = true
	if size > 0.5:                # large soft ones must not be cut where they meet the ground
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 0.8
	pm.gravity = Vector3(0.05, 0.12, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.0
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	var fade := GradientTexture1D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	gr.offsets = PackedFloat32Array([0, 0.25, 1])
	fade.gradient = gr
	pm.color_ramp = fade
	p.amount = amount
	p.lifetime = life
	q.size = Vector2.ONE * size
	mat.albedo_color = colour
	pm.direction = Vector3.UP
	pm.spread = 14
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	if box != Vector3.ZERO:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = box
		pm.spread = 180
		p.visibility_aabb = AABB(-box - Vector3.ONE * 2.0, box * 2.0 + Vector3.ONE * 4.0)
	elif ring > 0.0:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_radius = ring
		pm.emission_ring_inner_radius = ring * 0.2
		pm.emission_ring_height = 0.05
	else:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = ball
	q.material = mat
	p.draw_pass_1 = q
	p.process_material = pm
	p.preprocess = 5.0
	p.position = at
	ground.add_child(p)
	return p

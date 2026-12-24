class_name Snd
extends Node
## All sounds go through here. Names with several takes are picked from at random.

const TAKES := {"thunder": ["thunder0", "thunder1", "thunder2"], "far": ["far0", "far1"], "zap": ["zap0", "zap1"], "fire": ["fire0", "fire1"], "ice": ["ice0", "ice1"], "string": ["string0", "string1"], "whoosh": ["whoosh0", "whoosh1", "whoosh2"], "clang": ["clang0", "clang1", "clang2"], "hit": ["hit0", "hit1", "hit2"], "step": ["step0", "step1", "step2", "step3"], "snow": ["snow0", "snow1", "snow2", "snow3"], "leaf": ["leaf0", "leaf1", "leaf2", "leaf3"]}

## What is played in each place: while it is quiet, and when blades are out. A piece that is not there yet gives way to the old one.
const SCORE := {
	"town": ["town", "battle"], "wood": ["wood", "fight2"], "terrace": ["calm", "battle"],
	"pass": ["snow", "fight2"], "yard": ["snow", "battle"], "pool": ["snow", "fight2"],
	"cliff": ["ash", "fight2"], "lamps": ["ash", "battle"], "peak": ["ash", "fight2"],
	"home": ["ghost", "fight2"], "ferry": ["ghost", "battle"], "hold": ["home", "battle"],
	"tea": ["wood", "battle"], "salt": ["salt", "fight2"], "heaven": ["salt", "fight2"],
	"old": ["home", "fight2"], "grave": ["ash", "fight2"], "core": ["ghost", "founder"]}
const LORDS := {"zu": "founder", "xie": "founder", "seam": "founder", "dust": "founder"}        # the rest share one piece

var place := ""
var _lib := {}
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _air: AudioStreamPlayer
var _last := {}


func _ready() -> void:
	for b in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	levels()
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_air = AudioStreamPlayer.new()
	_air.bus = "Sfx"
	add_child(_air)
	_loop(_air, "wind", -14.0)


func levels() -> void:
	for q: Array in [["Music", Me.d.music], ["Sfx", Me.d.volume]]:
		var i := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(q[1]))))
		AudioServer.set_bus_mute(i, float(q[1]) <= 0.0)


func play(n: String, db := 0.0, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -1000)) < 35:
		return
	_last[n] = now
	var takes: Array = TAKES.get(n, [n])
	var s := _find(takes.pick_random())
	if s == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = s
			p.volume_db = db
			p.pitch_scale = pitch * randf_range(0.94, 1.06)
			p.play()
			return


## `n`: "calm", "battle", "boss" or the name of a piece.
func music(n: String, db := -11.0) -> void:
	n = _piece(n)
	if _music.get_meta("n", "") == n:
		return
	_music.set_meta("n", n)
	var t := create_tween()
	if _music.playing:
		t.tween_property(_music, "volume_db", -50.0, 0.8)
	t.tween_callback(func() -> void: _loop(_music, n, db) if n != "" else _music.stop())


func _piece(n: String) -> String:
	var k := ["calm", "battle"].find(n)
	var want: String = SCORE[place][k] if k >= 0 and SCORE.has(place) else n
	if want == "" or _find(want) != null:
		return want
	return "calm" if n == "calm" else "battle"


## The music for a lord.
func lord(kind: String) -> void:
	music(LORDS.get(kind, "boss"))


## A second layer under the wind: river, insects.
func under(n: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.bus = "Sfx"
	add_child(p)
	_loop(p, n, db)


func _loop(p: AudioStreamPlayer, n: String, db: float) -> void:
	var s := _find(n)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		(s as AudioStreamWAV).loop_end = int((s as AudioStreamWAV).get_length() * (s as AudioStreamWAV).mix_rate)
	p.stream = s
	p.volume_db = db
	p.play()


func _find(n: String) -> AudioStream:
	if not _lib.has(n):
		for e in [".ogg", ".wav"]:
			if ResourceLoader.exists("res://audio/" + n + e):
				_lib[n] = load("res://audio/" + n + e)
				break
	return _lib.get(n)

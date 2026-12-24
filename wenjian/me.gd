extends Node
## The player's own record: stage, 修为, what was chosen, what was done. Autoloaded as `Me`.

const PATH := "user://save.json"
const FRESH := {"version": 1, "level": 0, "xp": 0, "boons": [], "trial": 0, "best": 0, "flags": {}, "bag": {}, "volume": 0.8, "music": 0.7, "full": false}

var d: Dictionary = FRESH.duplicate(true)
var s := {}                 # stats as they stand now
var next := {}              # what the next scene should open with
var keep := true            # tests switch saving off


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		keep = false
	else:
		read()
	refresh()


func has(boon: String) -> bool:
	return boon in d.boons


func refresh() -> void:
	s = Realm.stats(d.level)
	if has("gold"):
		s.hp = roundf(s.hp * 1.25)
	if has("edge"):
		s.atk = roundf(s.atk * 1.12)
	if has("origin"):
		s.qi_regen *= 1.6
	if has("clear"):
		s.crit += 0.15


func gain(xp: int) -> void:
	d.xp = int(d.xp) + xp


func ready_to_rise() -> bool:
	return not Realm.is_last(d.level) and int(d.xp) >= Realm.need(d.level)


func rise_boon(boon: String) -> void:
	if not has(boon):
		d.boons.append(boon)
	refresh()
	write()


func rise(boon: String) -> void:
	if ready_to_rise():
		d.xp = int(d.xp) - Realm.need(d.level)
		d.level = int(d.level) + 1
	if boon != "" and not has(boon):
		d.boons.append(boon)
	refresh()
	write()


func begin_again() -> void:
	var held := {"best": d.best, "volume": d.volume, "music": d.music, "full": d.full}
	d = FRESH.duplicate(true)
	d.merge(held, true)
	refresh()
	write()


func write() -> void:
	if not keep:
		return
	var f := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	DirAccess.rename_absolute(PATH + ".new", PATH)


func read() -> void:
	if not FileAccess.file_exists(PATH):
		return
	d = sound(JSON.parse_string(FileAccess.get_file_as_string(PATH)))


## Takes whatever was in the file and returns a record that can be trusted.
static func sound(raw: Variant) -> Dictionary:
	var out := FRESH.duplicate(true)
	if not raw is Dictionary:
		return out
	for k: String in FRESH:
		if not raw.has(k):
			continue
		var was: Variant = FRESH[k]
		var v: Variant = raw[k]
		if was is int and (v is float or v is int):
			out[k] = maxi(0, int(v))
		elif was is float and (v is float or v is int):
			out[k] = clampf(float(v), 0.0, 1.0)
		elif typeof(was) == typeof(v):
			out[k] = v
	out.level = clampi(out.level, 0, Realm.STAGES.size() - 1)
	out.boons = out.boons.filter(func(b: Variant) -> bool: return b is String and Boons.ALL.has(b))
	out.version = 1
	return out

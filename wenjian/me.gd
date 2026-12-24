extends Node
## The player's own record: stage, 修为, what was chosen, what was done. Autoloaded as `Me`.

const FILES := {"trial": "user://save.json", "tale": "user://tale.json"}      # 试剑 and the story are kept apart
const FRESH := {"version": 1, "level": 0, "xp": 0, "boons": [], "trial": 0, "best": 0, "salt": 0, "chapter": 1, "flags": {}, "bag": {}, "gear": {"on": {}, "bag": []}, "place": "", "arts": {"known": {}, "on": {}}, "trip": {"on": false, "seed": 0, "trail": [], "next": -1, "hp": 1.0, "done": 0, "got": 0}, "hold": {"hall": 0, "forge": 0, "books": 0, "herbs": 0, "yard": 0, "crop": 0, "bless": "", "fought": [], "beaten": [], "tale": []}, "mates": {"with": "", "bond": {}, "said": [], "used": false}, "ordeal": {"lost": 0, "marks": {}}, "volume": 0.8, "music": 0.7, "full": false, "fine": 2, "ease": 1, "shake": true, "figures": true, "learnt": []}
const SHARED := ["volume", "music", "full", "fine", "ease", "shake", "figures", "learnt"]      # settings: they belong to the player, not to a story
const OWN := "user://settings.json"
const MARK := "user://tale_ch%d.json"        # the story as it stood when a chapter was opened
const LAST := "user://tale_last.json"        # and as it stood before he turned back
const EASE := [["从容", 0.60], ["寻常", 1.0], ["凌厉", 1.40]]

var d: Dictionary = FRESH.duplicate(true)
var s := {}                 # stats as they stand now
var lent: Array = []        # boons that come with what he wears
var next := {}              # what the next scene should open with
var keep := true            # tests switch saving off
var course := "trial"
var falls := 0              # times fallen in a row in the story; each makes blows a little lighter


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		keep = false
	else:
		read()
		read_own()
		if d.full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	refresh()


## What part of a blow still reaches him.
func mercy() -> float:
	return 1.0 - 0.10 * mini(falls, 4) if course == "tale" else 1.0


## And how hard the player wants them. 试剑 is the same for everybody.
func ease_() -> float:
	return EASE[d.ease][1] if course == "tale" else 1.0


## Switches between 试剑 and the story. Settings come along.
func use(c: String) -> void:
	if c == course:
		return
	write()
	var held := {}
	for k: String in SHARED:
		held[k] = d[k]
	course = c
	d = FRESH.duplicate(true)
	if keep:
		read()
	d.merge(held, true)
	refresh()


## A short look at the other record, for the title page.
func peek(c: String) -> Dictionary:
	if c == course:
		return d
	if not keep or not FileAccess.file_exists(FILES[c]):
		return FRESH
	return sound(JSON.parse_string(FileAccess.get_file_as_string(FILES[c])))


## 万剑归宗 has to be learnt first in the story.
func knows(move: String) -> bool:
	if move == "relic":
		return art("relic") != ""
	return move != "array" or course == "trial" or d.flags.has("swords")


## Which art answers to a key.
func art(slot: String) -> String:
	return Arts.worn(d.arts, slot)


func has(boon: String) -> bool:
	return boon in d.boons or boon in lent


func refresh() -> void:
	s = Realm.stats(d.level)
	lent = Gear.lent(d.gear.on)
	if has("gold"):
		s.hp = roundf(s.hp * 1.25)
	if has("edge"):
		s.atk = roundf(s.atk * 1.12)
	if has("origin"):
		s.qi_regen *= 1.6
	if has("clear"):
		s.crit += 0.15
	if d.flags.has("mended"):
		s.atk = roundf(s.atk * 1.15)
	if d.flags.has("blade_a"):
		s.atk = roundf(s.atk * 1.12)
	if d.flags.has("blade_b"):
		s.crit += 0.10
	if d.flags.has("blade_c"):
		s.hp = roundf(s.hp * 1.15)
	s.atk = roundf(s.atk * (1.0 + 0.06 * clampi(int(d.bag.get("temper", 0)), 0, 3)))
	if int(d.bag.get("coin", 0)) > 0:
		s.guard += 15.0
	if int(d.bag.get("charm", 0)) > 0:
		s.hp = roundf(s.hp * 1.15)
	if int(d.bag.get("knot", 0)) > 0:
		s.hp = roundf(s.hp * 1.10)
	var stood := Ordeal.worth(d)
	s.hp = roundf(s.hp * stood)
	s.atk = roundf(s.atk * stood)
	var home := Hold.gifts(d.hold)
	s.hp = roundf(s.hp * float(home.hp))
	s.atk = roundf(s.atk * float(home.atk))
	var g := Gear.sum(d.gear.on)
	s.hp = roundf(s.hp * (1.0 + g.hp / 100.0))
	s.atk = roundf(s.atk * (1.0 + g.atk / 100.0))
	s.guard += roundf(g.guard)
	s.crit += g.crit / 100.0
	s.crit_mul += g.crit_mul / 100.0
	s.qi_regen *= 1.0 + g.regen / 100.0
	s["speed"] = 1.0 + g.speed / 100.0
	s["haste"] = (1.0 - g.haste / 100.0) * float(home.haste)       # what is left of every wait
	s["will"] = 1.0 + g.will / 100.0
	s["leech"] = g.leech / 100.0
	s["tough"] = 1.0 - g.tough / 100.0
	Bond.lend(d, s)
	for k: String in ["slash", "rain", "cleave", "array"]:
		s[k] = 1.0 + g[k] / 100.0


## Takes something up. An empty place is filled at once; a full bag melts the poorest thing in it.
func receive(it: Dictionary, hud: Hud) -> void:
	var word := ""
	if it.has("art"):
		var deep := Arts.learn(d.arts, it.art)
		var tool: bool = Arts.ALL[it.art].slot == "relic"
		var first := tool and art("relic") == ""
		if first:
			Arts.choose(d.arts, it.art)
		write()
		if hud:
			hud.got(it, "已祭炼　交手时按 E" if first else ("新法宝" if tool else "新功法") + "　按 C 换上" if deep == 1 else "第%s重" % Hud.han(deep))
		return
	if not d.gear.on.has(it.slot):
		d.gear.on[it.slot] = it
		word = "已佩上"
	else:
		if d.gear.bag.size() >= Gear.FULL:
			var worst := 0
			for i in d.gear.bag.size():
				if Gear.score(d.gear.bag[i]) < Gear.score(d.gear.bag[worst]):
					worst = i
			gain(Gear.MELT[d.gear.bag[worst].grade])
			d.gear.bag.remove_at(worst)
		d.gear.bag.append(it)
		word = "C 行装"
	refresh()
	write()
	if hud:
		hud.got(it, word)


## Puts on the carried thing at `i`; what was worn goes where it lay.
func wear(i: int) -> void:
	var it: Dictionary = d.gear.bag[i]
	if d.gear.on.has(it.slot):
		d.gear.bag[i] = d.gear.on[it.slot]
	else:
		d.gear.bag.remove_at(i)
	d.gear.on[it.slot] = it
	refresh()
	write()


func take_off(slot: String) -> void:
	if d.gear.on.has(slot) and d.gear.bag.size() < Gear.FULL:
		d.gear.bag.append(d.gear.on[slot])
		d.gear.on.erase(slot)
		refresh()
		write()


func melt(i: int) -> void:
	gain(Gear.MELT[d.gear.bag[i].grade])
	d.gear.bag.remove_at(i)
	write()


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
	falls = 0
	var held := {"best": d.best}
	for k: String in SHARED:
		held[k] = d[k]
	d = FRESH.duplicate(true)
	d.merge(held, true)
	d.salt = randi() % 1000000
	refresh()
	write()


func write() -> void:
	if not keep:
		return
	var path: String = FILES[course]
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	DirAccess.rename_absolute(path + ".new", path)


## The settings lie in a file of their own.
func write_own() -> void:
	if not keep:
		return
	var out := {}
	for k: String in SHARED:
		out[k] = d[k]
	var f := FileAccess.open(OWN + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	DirAccess.rename_absolute(OWN + ".new", OWN)


func read_own() -> void:
	if not FileAccess.file_exists(OWN):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(OWN))
	if raw is Dictionary:
		var good := sound(raw)
		for k: String in SHARED:
			if raw.has(k):
				d[k] = good[k]


## Called when a chapter opens: from here it can be read again.
func mark() -> void:
	if keep and course == "tale":
		write()
		DirAccess.copy_absolute(FILES.tale, MARK % int(d.chapter))


func marked(chapter: int) -> bool:
	return keep and FileAccess.file_exists(MARK % chapter)


## The story as it lies in one of those files; {} when there is none.
func lying(path: String) -> Dictionary:
	return sound(JSON.parse_string(FileAccess.get_file_as_string(path))) if keep and FileAccess.file_exists(path) else {}


## Takes up another record of the story. What was in hand goes to LAST, so nothing is lost by turning back.
func take_up(was: Dictionary) -> void:
	use("tale")
	write()
	if keep and (d.place != "" or int(d.chapter) > 1):
		DirAccess.copy_absolute(FILES.tale, LAST)
	if was.is_empty():
		begin_again()
		return
	falls = 0
	for k: String in SHARED:
		was[k] = d[k]
	d = was
	refresh()
	write()


func read() -> void:
	if not FileAccess.file_exists(FILES[course]):
		return
	d = sound(JSON.parse_string(FileAccess.get_file_as_string(FILES[course])))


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
	out.gear = Gear.sound(out.gear)
	out.trip = Trip.sound(out.trip)
	out.arts = Arts.sound(out.arts)
	out.hold = Hold.sound(out.hold)
	out.mates = Bond.sound(out.mates)
	out.ordeal = Ordeal.sound(out.ordeal)
	out.chapter = clampi(out.chapter, 1, Lore.CHAPTERS)
	out.fine = clampi(out.fine, 0, 2)
	out.ease = clampi(out.ease, 0, 2)
	out.learnt = out.learnt.filter(func(l: Variant) -> bool: return l is String and Lessons.ALL.has(l))
	out.version = 1
	return out

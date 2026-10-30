extends SceneTree
## Where a month of waiting goes (docs/MCS_ROADMAP_20261028.md, batch 3): the events_smoke 500-year run
## (seed 12, in town, lifespans 2000 years) waited month by month, with wait()'s body replayed step by step
## and each step timed. Prints a MONTH_PROFILE JSON line: total microseconds and calls per step.
## The replay follows Session.wait and advance_days; if they change, this changes with them.
##
## Usage: godot --headless --path . --script res://tools/month_profile.gd -- [years=500] [span=30]
const Session = preload("res://scripts/core/session.gd")

var spent := {}
var calls := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 500
	var span := int(args[1]) if args.size() > 1 else 30
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("事件", 12)
	for realm: Dictionary in game.content.realms:
		realm.lifespan_years = 2000
	game.travel("town")
	var last := years * 360
	var started := Time.get_ticks_usec()
	var waits := 0
	while int(game.world.day) < last and game.pending_event.is_empty():
		_wait(game, mini(span, last - int(game.world.day)))
		waits += 1
	var total := Time.get_ticks_usec() - started
	var steps := {}
	for key: String in spent:
		steps[key] = {"usec": spent[key], "calls": calls[key], "share": snappedf(float(spent[key]) / float(total), 0.001)}
	print("MONTH_PROFILE " + JSON.stringify({"years": years, "span": span, "waits": waits, "usec": total, "per_wait_usec": total / maxi(1, waits), "steps": steps, "near": game.world.lives.near.size(), "states": game.world.lives.people.size(), "met": game.world.people.size()}))
	# Timers placed inside the hot functions by hand while measuring (scripts/core/prof.gd), if any.
	if ResourceLoader.exists("res://scripts/core/prof.gd"):
		var prof = load("res://scripts/core/prof.gd")
		var inner := {}
		for key: String in prof.spent:
			inner[key] = {"usec": prof.spent[key], "calls": prof.calls[key]}
		print("MONTH_PROFILE_INNER " + JSON.stringify(inner))
	quit(0)

func _time(key: String, started: int) -> void:
	spent[key] = int(spent.get(key, 0)) + Time.get_ticks_usec() - started
	calls[key] = int(calls.get(key, 0)) + 1

func _wait(s: Session, days: int) -> void:
	var t := Time.get_ticks_usec()
	s.blocked()
	_time("blocked", t)
	var start := int(s.world.day)
	var passed := _advance(s, days)
	t = Time.get_ticks_usec()
	s.meet_during(start + 1, int(s.world.day))
	_time("meet_during", t)
	t = Time.get_ticks_usec()
	var text := s.log_event("wait", {"days": passed.elapsed, "location": s.player.location})
	_time("log_event", t)
	t = Time.get_ticks_usec()
	Session.Fortune.after_wait(s, int(passed.elapsed))
	_time("fortune", t)
	t = Time.get_ticks_usec()
	Session.Commissions.expire(s)
	_time("commissions_expire", t)
	t = Time.get_ticks_usec()
	Session.Bonds.expire(s)
	_time("bonds_expire", t)
	t = Time.get_ticks_usec()
	Session.Events.check_location(s)
	_time("check_location", t)
	t = Time.get_ticks_usec()
	Session.Storylines.update(s)
	_time("storylines_update", t)
	t = Time.get_ticks_usec()
	s.changed.emit()
	_time("changed_emit", t)

func _advance(s: Session, days: int) -> Dictionary:
	var start := int(s.world.day)
	var target := start + days
	while s.ended.is_empty():
		var t := Time.get_ticks_usec()
		var due: Dictionary = Session.Events.next_due(s, int(s.world.day))
		_time("next_due", t)
		if due.is_empty() or int(due.day) > target:
			break
		s.world.day = int(due.day)
		t = Time.get_ticks_usec()
		var result: Dictionary = Session.Events.fire(s, due)
		_time("fire:" + str(due.kind), t)
		if result.interrupt and int(s.world.day) < target:
			break
	if s.ended.is_empty():
		s.world.day = maxi(int(s.world.day), target)
	var t := Time.get_ticks_usec()
	if s.ended.is_empty():
		Session.People.lives_catch_up(s)
	_time("lives_catch_up", t)
	t = Time.get_ticks_usec()
	Session.Sect.pay_passive(s, start)
	Session.Guest.pay_passive(s)
	Session.Tianji.pay_passive(s)
	_time("pay_passive", t)
	return {"elapsed": int(s.world.day) - start}

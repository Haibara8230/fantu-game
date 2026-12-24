extends Node
## Opens the place named in Me.next, or the terrace with the title page.

func _ready() -> void:
	var n: String = Me.next.get("stage", "terrace")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("stage="):
			n = a.trim_prefix("stage=")
		elif a.begins_with("chapter="):          # only for the test pictures: chapter=4 or chapter=4:flag,flag
			var q := a.trim_prefix("chapter=").split(":")
			Me.course = "tale"
			Me.d.chapter = int(q[0])
			for f in (q[1].split(",") if q.size() > 1 else PackedStringArray()):
				Me.d.flags[f] = true
		elif a.begins_with("sky="):
			Me.next["sky"] = a.trim_prefix("sky=")
		elif a.begins_with("walks="):
			Me.d.trip.done = int(a.trim_prefix("walks="))
		elif a.begins_with("house="):            # and house=2 for every part of the house at that level, house=2,1,0,3,1 for each
			var q := a.trim_prefix("house=").split(",")
			for i in 5:
				Me.d.hold[Hold.PARTS.keys()[i]] = int(q[mini(i, q.size() - 1)])
	add_child(load("res://stages/%s.gd" % n).new())

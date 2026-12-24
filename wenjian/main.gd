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
	add_child(load("res://stages/%s.gd" % n).new())

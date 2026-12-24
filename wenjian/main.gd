extends Node
## Opens the place named in Me.next, or the terrace with the title page.

func _ready() -> void:
	var n: String = Me.next.get("stage", "terrace")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("stage="):
			n = a.trim_prefix("stage=")
	add_child(load("res://stages/%s.gd" % n).new())

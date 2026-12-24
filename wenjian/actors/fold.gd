class_name Fold
extends Foe
## One of the paper women 纸衣娘 folds out of herself. Looks the same; casts no shadow. Struck, it goes up in flames.

var _quiet := false


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.set_shader_parameter("ember", Color(1.0, 0.42, 0.08))


func _think(delta: float) -> void:
	face_hero(8.0, delta)
	if state == "enter" and t > 0.3:
		anim.play("cast", 0.2, 0.35)
		go("stand")


func _stagger() -> void:
	pass


## Folded up again without harm.
func away() -> void:
	_quiet = true
	hp = 0.0
	_die(Vector3.ZERO)


func _die(from: Vector3) -> void:
	super(from)
	Paper.scraps(fight.world, chest(), 16)
	if not _quiet:
		fight.eruption(self, position, 1.5, 0.45, 0.8)

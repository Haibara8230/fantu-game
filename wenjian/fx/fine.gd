class_name Fine
## How much the machine has to draw. 0 流畅, 1 均衡, 2 精细 (the pictures as they were made).

const NAMES := ["流畅", "均衡", "精细"]
const SHARE := [0.62, 0.80, 1.0]


static func apply(w: Node3D, level: int) -> void:
	var v := w.get_viewport()
	v.scaling_3d_scale = SHARE[level]
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if level == 2 else Viewport.SCALING_3D_MODE_FSR
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096][level], true)
	var fog: int = [48, 64, 96][level]
	RenderingServer.environment_set_volumetric_fog_volume_size(fog, fog)
	var e: Environment = w.env
	if e == null:
		return
	if not e.has_meta("made"):
		e.set_meta("made", [e.ssil_enabled, e.ssr_enabled, e.volumetric_fog_enabled, e.ssao_enabled])
	var made: Array = e.get_meta("made")
	e.ssil_enabled = made[0] and level == 2
	e.ssr_enabled = made[1] and level > 0
	e.volumetric_fog_enabled = made[2] and level > 0
	e.ssao_enabled = made[3] and level > 0
	for m in w.get_children():
		if m is Mirror:
			if not m.has_meta("whole"):
				m.set_meta("whole", m.get_meta("share"))
			m.set_meta("share", float(m.get_meta("whole")) * [0.45, 0.7, 1.0][level])

class_name Book
## What the moves and the enemies are, in numbers. No scene code in here.

const HERO := {
	"name": "沈砚", "stage": "炼气九层", "hp": 1860.0, "qi": 100.0, "qi_regen": 5.0,
	"atk": 185.0, "guard": 24.0, "crit": 0.20, "crit_mul": 1.7, "speed": 3.63,
}

## power: share of attack; at: seconds from the start of the clip to the blow; next: when another move may follow
const MOVES := {
	"slash1": {"name": "流云", "clip": "slash1", "rate": 1.25, "power": 1.0, "reach": 2.35, "arc": 150.0, "at": 0.27, "next": 0.44, "gain": 5.0, "push": 2.2, "step": 1.7},
	"slash2": {"name": "回风", "clip": "slash2", "rate": 1.30, "power": 1.2, "reach": 2.5, "arc": 170.0, "at": 0.24, "next": 0.50, "gain": 6.0, "push": 3.4, "step": 2.2, "wave": 0.7},
	"rain": {"name": "飞剑诀", "clip": "cast", "rate": 1.9, "power": 0.62, "at": 0.24, "next": 0.52, "cost": 22.0, "cool": 3.0, "count": 6, "push": 1.2, "step": 0.0},
	"cleave": {"name": "断岳", "clip": "slash2", "rate": 0.95, "power": 2.9, "at": 0.28, "next": 0.78, "cost": 34.0, "cool": 5.0, "push": 6.5, "step": 3.0},
	"array": {"name": "万剑归宗", "clip": "cast", "rate": 0.95, "power": 0.95, "at": 0.55, "next": 1.45, "will": 100.0, "cool": 1.0, "count": 26, "radius": 4.4, "push": 0.6, "step": 0.0},
	"dodge": {"name": "踏雪", "clip": "dodge", "rate": 1.0, "cool": 0.75, "safe": 0.34, "next": 0.34},
}

const FOES := {
	"wolf": {"name": "妖狼", "hp": 1450.0, "atk": 165.0, "guard": 10.0, "poise": 3, "radius": 0.45, "tall": 1.15, "prowl": 1.16, "run": 4.1, "will": 7.0},
	"elder": {"name": "血衣客", "stage": "筑基初期", "hp": 13500.0, "atk": 215.0, "guard": 30.0, "poise": 7, "radius": 0.42, "tall": 1.9, "walk": 1.5, "will": 3.0, "boss": true},
}

## Each wave starts once the one before has fallen. Places are on the terrace, in its own axes.
const WAVES := [
	{"say": "山道上传来狼嚎。", "foes": [["wolf", 0.0, 7.2], ["wolf", -7.2, 0.0]]},
	{"say": "三头妖狼围了上来。", "foes": [["wolf", 0.7, 7.4], ["wolf", -7.4, 0.8], ["wolf", -7.4, -0.8]]},
	{"say": "血衣客：“沈家的剑，果然还没断干净。”", "foes": [["elder", 1.6, -1.6]]},
]


## One blow. `luck` and `edge` are rolls between 0 and 1, handed in so that the result can be tested.
static func blow(atk: float, power: float, guard: float, crit: float, crit_mul: float, luck: float, edge: float) -> Dictionary:
	var is_crit := luck < crit
	var v := atk * power * lerpf(0.92, 1.08, edge) * (crit_mul if is_crit else 1.0)
	return {"amount": maxf(1.0, roundf(v - guard)), "crit": is_crit}


## Is a target inside a sweep? Angles in degrees, everything on the ground plane.
static func in_sweep(from: Vector3, facing: float, at: Vector3, radius: float, reach: float, arc: float) -> bool:
	var d := Vector2(at.x - from.x, at.z - from.z)
	var far := d.length()
	if far > reach + radius:
		return false
	if far < radius + 0.35:
		return true
	return absf(angle_difference(facing, atan2(d.x, d.y))) <= deg_to_rad(arc * 0.5) + atan2(radius, far)

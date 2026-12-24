class_name Book
## What the moves and the enemies are, in numbers. No scene code in here.

## power: share of attack; at: seconds from the start of the clip to the blow; next: when another move may follow
const MOVES := {
	"slash1": {"name": "流云", "clip": "slash1", "rate": 1.25, "power": 1.0, "reach": 2.35, "arc": 150.0, "at": 0.27, "next": 0.44, "gain": 5.0, "push": 2.2, "step": 1.7},
	"slash2": {"name": "回风", "clip": "slash2", "rate": 1.30, "power": 1.2, "reach": 2.5, "arc": 170.0, "at": 0.24, "next": 0.50, "gain": 6.0, "push": 3.4, "step": 2.2, "wave": 0.7},
	"slash3": {"name": "旋雪", "clip": "slash1", "rate": 1.15, "power": 1.55, "reach": 2.7, "arc": 360.0, "at": 0.30, "next": 0.62, "gain": 8.0, "push": 5.0, "step": 1.2, "spin": 0.42},
	"rain": {"name": "飞剑诀", "clip": "cast", "rate": 1.9, "power": 0.62, "at": 0.24, "next": 0.52, "cost": 22.0, "cool": 3.0, "count": 6, "push": 1.2, "step": 0.0},
	"cleave": {"name": "断岳", "clip": "slash2", "rate": 0.95, "power": 2.9, "at": 0.28, "next": 0.78, "cost": 34.0, "cool": 5.0, "push": 6.5, "step": 3.0},
	"array": {"name": "万剑归宗", "clip": "cast", "rate": 0.95, "power": 0.95, "at": 0.55, "next": 1.45, "will": 100.0, "cool": 1.0, "count": 26, "radius": 4.4, "push": 0.6, "step": 0.0},
	"orbit": {"name": "护身剑轮", "clip": "cast", "rate": 1.9, "power": 0.62, "at": 0.20, "next": 0.46, "cost": 26.0, "cool": 8.0, "count": 6, "push": 0.9, "step": 0.0},
	"lotus": {"name": "火莲诀", "clip": "cast", "rate": 1.8, "power": 2.3, "at": 0.24, "next": 0.52, "cost": 26.0, "cool": 4.6, "radius": 2.3, "push": 3.0, "step": 0.0},
	"chain": {"name": "掌心雷", "clip": "cast", "rate": 2.0, "power": 1.4, "at": 0.22, "next": 0.48, "cost": 24.0, "cool": 3.2, "count": 5, "push": 1.0, "step": 0.0},
	"moon": {"name": "寒月斩", "clip": "slash1", "rate": 1.05, "power": 2.4, "at": 0.30, "next": 0.66, "cost": 32.0, "cool": 5.5, "radius": 4.2, "push": 4.0, "step": 0.6, "spin": 0.42},
	"pierce": {"name": "一线天", "clip": "slash2", "rate": 1.25, "power": 1.7, "at": 0.16, "next": 0.52, "cost": 30.0, "cool": 4.6, "reach": 5.6, "push": 0.6, "step": 0.0},
	"waves": {"name": "叠浪", "clip": "slash2", "rate": 1.0, "power": 1.15, "at": 0.26, "next": 0.80, "cost": 34.0, "cool": 5.0, "count": 3, "push": 2.6, "step": 1.0},
	"giant": {"name": "天外一剑", "clip": "cast", "rate": 1.0, "power": 6.2, "at": 0.50, "next": 1.20, "will": 100.0, "cool": 1.0, "radius": 2.7, "push": 5.0, "step": 0.0},
	"dragon": {"name": "青龙出海", "clip": "cast", "rate": 1.0, "power": 1.5, "at": 0.50, "next": 1.10, "will": 100.0, "cool": 1.0, "reach": 6.4, "push": 0.0, "step": 0.0},
	"hush": {"name": "雪落无声", "clip": "cast", "rate": 1.2, "power": 0.75, "at": 0.42, "next": 0.95, "will": 100.0, "cool": 1.0, "radius": 5.4, "push": 0.3, "step": 0.0},
	"qlamp": {"name": "青鹤灯", "clip": "cast", "rate": 2.0, "power": 0.42, "at": 0.14, "next": 0.30, "cool": 17.0, "radius": 3.1, "push": 0.0, "step": 0.0},
	"seal": {"name": "镇山印", "clip": "cast", "rate": 2.0, "power": 3.4, "at": 0.14, "next": 0.30, "cool": 12.0, "radius": 2.5, "push": 5.0, "step": 0.0},
	"mirror": {"name": "照骨镜", "clip": "cast", "rate": 2.0, "power": 0.46, "at": 0.14, "next": 0.30, "cool": 12.0, "reach": 8.0, "wide": 0.95, "push": 0.2, "step": 0.0},
	"rbell": {"name": "落魄钟", "clip": "cast", "rate": 2.0, "power": 1.15, "at": 0.14, "next": 0.30, "cool": 15.0, "radius": 4.6, "count": 3, "push": 5.0, "step": 0.0},
	"rope": {"name": "捆仙索", "clip": "cast", "rate": 2.0, "power": 1.2, "at": 0.14, "next": 0.30, "cool": 13.0, "count": 4, "hold": 2.6, "push": 0.4, "step": 0.0},
	"gourd": {"name": "紫金葫芦", "clip": "cast", "rate": 2.0, "power": 2.6, "at": 0.14, "next": 0.30, "cool": 16.0, "radius": 4.0, "bite": 0.07, "push": 0.0, "step": 0.0},
	"blink": {"name": "缩地", "clip": "dodge", "rate": 1.6, "cool": 1.5, "safe": 0.38, "next": 0.26, "reach": 4.6},
	"guard": {"name": "不动如山", "clip": "cast", "rate": 1.5, "cool": 1.6, "safe": 0.0, "next": 0.56, "ward": 0.56, "power": 2.2},
	"dodge": {"name": "踏雪", "clip": "dodge", "rate": 1.0, "cool": 0.75, "safe": 0.34, "next": 0.34},
}

const FOES := {
	"wolf": {"name": "妖狼", "model": "wolf", "hp": 1250.0, "atk": 150.0, "guard": 10.0, "poise": 3, "radius": 0.45, "tall": 1.15, "prowl": 1.16, "run": 4.1, "will": 7.0, "xp": 14},
	"alpha": {"name": "狼王", "model": "wolf", "hp": 4600.0, "atk": 205.0, "guard": 22.0, "poise": 6, "radius": 0.60, "tall": 1.6, "prowl": 1.25, "run": 4.6, "will": 4.0, "xp": 60, "size": 1.38},
	"wraith": {"name": "剑客残魂", "model": "hero", "hp": 2000.0, "atk": 165.0, "guard": 16.0, "poise": 4, "radius": 0.36, "tall": 1.8, "run": 3.1, "will": 6.0, "xp": 28},
	"elder": {"name": "血衣客", "model": "elder", "stage": "筑基初期", "hp": 11000.0, "atk": 165.0, "guard": 30.0, "poise": 7, "radius": 0.42, "tall": 1.9, "walk": 1.5, "will": 3.0, "boss": true, "xp": 160},
	"golem": {"name": "石傀", "model": "golem", "hp": 8200.0, "atk": 300.0, "guard": 60.0, "poise": 9, "radius": 0.62, "tall": 2.4, "run": 1.5, "will": 5.0, "xp": 90},
	"lu": {"name": "陆沉舟", "model": "lu", "stage": "筑基后期", "hp": 25000.0, "atk": 285.0, "guard": 45.0, "poise": 8, "radius": 0.36, "tall": 1.8, "run": 3.4, "will": 3.0, "boss": true, "xp": 200},
	"umb": {"name": "沈怀璧", "model": "umb", "stage": "金丹初期", "hp": 40000.0, "atk": 320.0, "guard": 60.0, "poise": 10, "radius": 0.36, "tall": 1.8, "run": 3.0, "will": 2.6, "boss": true, "xp": 320},
	"cinder": {"name": "灰人", "model": "cinder", "hp": 7500.0, "atk": 460.0, "guard": 50.0, "poise": 4, "radius": 0.36, "tall": 1.8, "run": 1.9, "will": 6.0, "xp": 34},
	"archer": {"name": "山匪弩手", "model": "archer", "hp": 1500.0, "atk": 165.0, "guard": 12.0, "poise": 2, "radius": 0.34, "tall": 1.8, "run": 2.5, "will": 6.0, "xp": 20},
	"caller": {"name": "幡使", "model": "caller", "hp": 3400.0, "atk": 160.0, "guard": 18.0, "poise": 5, "radius": 0.36, "tall": 1.9, "run": 1.5, "will": 5.0, "xp": 46},
	"paper": {"name": "纸人", "model": "paper", "hp": 420.0, "atk": 175.0, "guard": 0.0, "poise": 2, "radius": 0.26, "tall": 1.3, "run": 2.9, "will": 3.0, "xp": 4},
	"seam": {"name": "纸衣娘", "model": "seam", "stage": "元婴初期", "hp": 200000.0, "atk": 960.0, "guard": 80.0, "poise": 14, "radius": 0.34, "tall": 1.74, "run": 2.4, "will": 2.2, "boss": true, "xp": 560},
	"fold": {"name": "纸影", "model": "seam", "hp": 300.0, "atk": 200.0, "guard": 0.0, "poise": 99, "radius": 0.34, "tall": 1.74, "will": 1.0, "xp": 0},
	"gloom": {"name": "无主的影子", "model": "hero", "hp": 15000.0, "atk": 820.0, "guard": 60.0, "poise": 4, "radius": 0.36, "tall": 1.8, "run": 3.2, "will": 6.0, "xp": 60},
	"zu": {"name": "祖师", "model": "zu", "stage": "无境", "hp": 290000.0, "atk": 1080.0, "guard": 90.0, "poise": 14, "radius": 0.36, "tall": 1.84, "run": 3.0, "will": 2.2, "boss": true, "xp": 680},
	"dust": {"name": "尘", "model": "hero", "stage": "你自己", "hp": 470000.0, "atk": 1320.0, "guard": 100.0, "poise": 14, "radius": 0.36, "tall": 1.8, "run": 3.4, "will": 2.0, "boss": true, "xp": 820},
	"raider": {"name": "血衣人", "model": "raider", "hp": 19000.0, "atk": 900.0, "guard": 70.0, "poise": 5, "radius": 0.36, "tall": 1.8, "run": 3.0, "will": 5.0, "xp": 70},
	"egui": {"name": "饿鬼", "model": "egui", "way": "bite", "small": true, "near": 1.35, "hp": 420.0, "atk": 95.0, "guard": 5.0, "poise": 1, "radius": 0.30, "tall": 1.10, "run": 3.0, "will": 1.6, "xp": 3},
	"shanxiao": {"name": "山魈", "model": "shanxiao", "way": "leap", "small": true, "near": 1.35, "hp": 560.0, "atk": 120.0, "guard": 6.0, "poise": 2, "radius": 0.32, "tall": 0.84, "run": 3.5, "will": 1.8, "xp": 4},
	"yong": {"name": "陶俑", "model": "yong", "way": "poke", "small": true, "near": 2.3, "tint": Vector3(0.62, 0.47, 0.36), "hp": 720.0, "atk": 135.0, "guard": 16.0, "poise": 3, "radius": 0.34, "tall": 1.35, "run": 1.7, "will": 2.4, "xp": 5, "blood": Color(0.9, 0.7, 0.5)},
	"huoya": {"name": "火鸦", "model": "huoya", "way": "dive", "small": true, "near": 5.0, "hp": 330.0, "atk": 110.0, "guard": 4.0, "poise": 1, "radius": 0.30, "tall": 0.95, "run": 3.6, "will": 1.6, "xp": 4, "blood": Color(2.4, 0.8, 0.15)},
	"lock": {"name": "灯柱", "model": "props/lamps", "hp": 15000.0, "atk": 1.0, "guard": 40.0, "poise": 999, "radius": 0.60, "tall": 2.3, "will": 2.0, "xp": 20},
	"wick": {"name": "命灯", "model": "props/lamps", "hp": 8000.0, "atk": 1.0, "guard": 40.0, "poise": 999, "radius": 0.45, "tall": 1.5, "will": 4.0, "xp": 0},
	"xie": {"name": "谢掌门", "model": "xie", "stage": "金丹后期", "hp": 115000.0, "atk": 560.0, "guard": 70.0, "poise": 14, "radius": 0.38, "tall": 1.86, "run": 2.2, "will": 2.4, "boss": true, "xp": 460},
}

## Places are on the terrace, in its own axes: the two stairs, and four spots on the stone.
const STAIRS := [[0.0, 7.2], [-7.2, 0.0], [0.8, 7.5], [-7.5, 0.8], [-0.8, 7.5], [-7.5, -0.8]]
const SPOTS := [[2.4, -2.4], [-2.6, -2.2], [2.4, 2.2], [0.0, -3.0]]

const TRIALS := [
	[["山道上传来狼嚎。", ["wolf", "wolf"]], ["三头妖狼围了上来。", ["wolf", "wolf", "wolf"]], ["最后两头，眼睛是红的。", ["wolf", "wolf"]]],
	[["石缝里渗出剑光。败在这里的人，还没有走。", ["wraith"]], ["残魂与狼同来。", ["wraith", "wolf", "wolf"]], ["又一柄断剑亮了起来。", ["wraith", "wraith"]]],
	[["狼群散开，让出一条路。", ["wolf", "wolf"]], ["雾里还有更多。", ["wolf", "wolf", "wolf"]], ["狼王到了。", ["alpha", "wolf"]]],
	[["有人雇了弩手，埋伏在石阶上。", ["archer", "archer"]], ["弩弦又响。狼也来了。", ["archer", "wolf", "wolf"]], ["残魂挡在弩手前面。", ["wraith", "archer", "archer"]]],
	[["血衣客：“沈家的剑，果然还没断干净。”", ["elder"]]],
	[["石头里的光一明一暗。", ["golem"]], ["残魂绕着石傀打转。", ["golem", "wraith"]], ["两尊一起醒了。", ["golem", "golem"]]],
	[["灰落下来，灰里有人站起来。", ["cinder", "cinder"]], ["他们没有声音。", ["cinder", "cinder", "cinder"]], ["灰还在落。", ["cinder", "cinder", "wraith"]]],
	[["陆沉舟：“这里比演武坪清净。请。”", ["lu"]]],
	[["一杆白幡立在雾里。幡下有人在笑。", ["caller"]], ["纸人排成一排，朝你鞠了一躬。", ["paper", "paper", "paper", "archer"]], ["两杆幡。", ["caller", "caller"]]],
]
## The later ones bring foes made for later chapters: [health, attack], so that a trial asks no more than its number says.
const SCALE := {5: [0.42, 0.55], 6: [0.31, 0.37], 7: [0.42, 0.62]}


## 兽潮: which small ones come together. The last of each lists who leads them.
const TIDES := [
	["山上的东西，都下来了。", ["egui", "egui", "shanxiao"]],
	["天黑了一块。是翅膀。", ["huoya", "egui", "huoya"]],
	["土里的兵，一个一个站了起来。", ["yong", "egui", "yong"]],
	["山魈在笑，笑声从四面来。", ["shanxiao", "shanxiao", "huoya"]],
]


## A flood: `many` in all, never more than `most` at once, and at the end `lords`.
static func tide(which: int, many: int, most: int, lords: Array) -> Dictionary:
	var q: Array = TIDES[which % TIDES.size()]
	return {"say": q[0], "kinds": q[1], "many": many, "most": most, "lords": lords}


## 守灯: `seconds` until morning, never more than `most` who come for the lamp, which bears `life` ordinary blows.
## guests: larger ones who come for him and not for it, each at a share of the time.
static func vigil(roll: int, seconds: float, most: int, life: float, row: int) -> Dictionary:
	const GUESTS := [["wolf", "wolf"], ["wraith"], ["archer"], ["cinder"], ["alpha"]]
	return {"kinds": [["egui", "egui", "shanxiao"], ["egui", "huoya", "egui", "egui"], ["yong", "egui", "egui"], ["shanxiao", "egui", "egui", "huoya"]][roll % 4],
		"seconds": seconds, "left": seconds, "most": most, "life": life, "every": 2.6,
		"guests": [[0.34, GUESTS[roll / 5 % 5]], [0.70, GUESTS[roll / 31 % 5]]] if row > 3 else [[0.5, GUESTS[roll / 5 % 5]]]}


## The waves of trial n (from 1) and how much stronger everything in it is.
## 变数: from the fourth trial on, something is different each time. id: [name, what it does]
const TWISTS := {
	"swift": ["疾风", "妖物快两成"],
	"blast": ["血爆", "倒下的敌人片刻后炸开"],
	"tide": ["狼潮", "每一波多两头狼"],
	"stone": ["石肤", "敌人护体加五十"],
	"dry": ["灵涸", "真气恢复减半"],
	"storm": ["天怒", "天雷隔几息就落在你脚下"],
	"thirst": ["饮血", "敌人打中你会回复气血"],
}


## Which ones the n-th trial has: one from the fourth, two from the ninth, three from the sixteenth. The same trial of one run always asks the same.
static func twists(n: int, salt: int) -> Array:
	var many := 0 if n < 4 else (1 if n < 9 else (2 if n < 16 else 3))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([n, salt])
	var ids := TWISTS.keys()
	var out := []
	while out.size() < many:
		out.append(ids.pop_at(rng.randi() % ids.size()))
	return out


static func trial(n: int) -> Dictionary:
	var i := (n - 1) % TRIALS.size()
	var lap := (n - 1) / TRIALS.size()
	var k: Array = SCALE.get(i, [1.0, 1.0])
	if i == 5:                    # the whole hill at once
		return {"waves": [], "tide": tide(lap, 90 + 15 * lap, 26 + 2 * lap, ["alpha"]), "hp": pow(1.22, n - 1) * 0.62, "atk": pow(1.14, n - 1) * 0.62, "extra": 0, "twists": []}
	return {"waves": TRIALS[i], "hp": pow(1.22, n - 1) * k[0], "atk": pow(1.14, n - 1) * k[1], "extra": lap, "twists": []}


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

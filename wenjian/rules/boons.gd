class_name Boons
## 逆天改命. Each may be taken once. Grades: 1 绿 2 蓝 3 紫 4 橙 5 红.

const GRADE := ["凡", "良", "珍", "绝", "天", "逆天"]
const TINT := [Color(0.80, 0.82, 0.82), Color(0.42, 0.78, 0.50), Color(0.36, 0.64, 0.95), Color(0.70, 0.45, 0.95), Color(0.97, 0.62, 0.22), Color(0.95, 0.25, 0.20)]
const ALL := {
	"wave": {"name": "剑气纵横", "grade": 2, "move": "左键", "text": "回风的剑气飞得更远，威力加五成。"},
	"triple": {"name": "流云三叠", "grade": 3, "move": "左键", "text": "每第三剑向前方撒出三道剑气。"},
	"frost": {"name": "寒锋", "grade": 2, "move": "左键", "text": "剑刃带霜，砍中的敌人慢三成，两息才化。"},
	"nine": {"name": "九星连珠", "grade": 2, "move": "Q", "text": "灵技多出一半：飞剑、剑轮多三把，火莲多两朵，雷多跳三次。"},
	"return": {"name": "回锋", "grade": 3, "move": "Q", "text": "飞剑刺穿敌人后折返再刺；别的灵技片刻后自己再来一次，六成威力。"},
	"split": {"name": "裂地", "grade": 3, "move": "右键", "text": "绝技劈过的地面接连炸开三次。"},
	"borrow": {"name": "借势", "grade": 2, "move": "空格", "text": "擦身躲过一击后，绝技立刻可用，不耗真气。"},
	"twice": {"name": "踏雪无痕", "grade": 2, "move": "空格", "text": "身法可以连用两次。"},
	"shade": {"name": "剑影", "grade": 3, "move": "空格", "text": "用身法时原地留下剑影，片刻后炸开。"},
	"grand": {"name": "周天大阵", "grade": 4, "move": "R", "text": "神通范围大三成，万剑归宗多落十二把剑。"},
	"endless": {"name": "剑意不绝", "grade": 3, "move": "R", "text": "剑意涨得快五成。"},
	"clear": {"name": "剑心通明", "grade": 2, "move": "", "text": "会心机会加一成五。"},
	"soul": {"name": "夺魄", "grade": 2, "move": "", "text": "每次会心回六点真气。"},
	"blood": {"name": "饮血", "grade": 3, "move": "", "text": "击杀敌人回复一成气血。"},
	"gold": {"name": "金身", "grade": 1, "move": "", "text": "气血上限加两成五。"},
	"origin": {"name": "归元", "grade": 1, "move": "", "text": "真气恢复快六成。"},
	"edge": {"name": "问尘", "grade": 1, "move": "", "text": "攻击加一成二。"},
	"defy": {"name": "逆命", "grade": 4, "move": "", "text": "每场一次，致命一击打不死你，留三成气血。"},
	"burn": {"name": "焚血", "grade": 5, "move": "", "text": "气血低于四成时，攻击加五成。"},
	"ash": {"name": "灰伞", "grade": 4, "move": "", "text": "每场一次，气血跌破一半时，伞影护身三息，什么都落不到你身上。"},
	"cold": {"name": "收账", "grade": 4, "move": "", "text": "敌人气血低于三成时，对它的伤害加六成。"},
	"thunder": {"name": "引雷", "grade": 4, "move": "", "text": "每命中八次，天雷劈下一道。"},
	"thread": {"name": "红线", "grade": 4, "move": "", "text": "砍中一个敌人，三成伤害顺着红线传给最近的另一个。"},
	"river": {"name": "河灯", "grade": 4, "move": "", "text": "倒下的敌人留下一盏河灯，走过去回气血与剑意。"},
	"name": {"name": "问名", "grade": 4, "move": "", "text": "第一次砍中每个敌人，必定会心，伤害加八成。"},
	"thousand": {"name": "数到一千", "grade": 4, "move": "左键", "text": "每第十剑必定会心，伤害再加一倍。"},
	"bowl": {"name": "两副碗", "grade": 4, "move": "", "text": "五息没有挨打，每息回复二分气血。"},
	"still": {"name": "无影", "grade": 4, "move": "空格", "text": "用过身法，下一次命中伤害加五成。"},
}


## Three different ones not yet taken. Better grades turn up more often the higher the stage.
static func offer(taken: Array, level: int, rng: RandomNumberGenerator) -> Array:
	var pool := []
	for id: String in ALL:
		if not id in taken:
			var g: int = ALL[id].grade
			pool.append([id, maxf(0.05, 1.3 - 0.24 * g + 0.045 * level * g)])
	var out := []
	while out.size() < 3 and not pool.is_empty():
		var sum := 0.0
		for p: Array in pool:
			sum += p[1]
		var roll := rng.randf() * sum
		for p: Array in pool:
			roll -= p[1]
			if roll <= 0.0 or p == pool[-1]:
				out.append(p[0])
				pool.erase(p)
				break
	return out

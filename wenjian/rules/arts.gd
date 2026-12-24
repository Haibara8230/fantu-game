class_name Arts
## 功法. What each of the five keys does can be learnt anew: from 秘籍 that strong foes leave, that are sold, that are met with.
## The numbers of each stand in Book.MOVES under the same id; those of the left key bend the three strokes instead.
## The record (Me.d.arts): known = {id: 重}, on = {slot: id}. The first of each slot is known from the start and not written down.

const SLOTS := ["slash", "rain", "cleave", "dodge", "array", "relic"]
const SLOT_NAME := {"slash": ["剑法", "左键"], "rain": ["灵技", "Q"], "cleave": ["绝技", "右键"], "dodge": ["身法", "空格"], "array": ["神通", "R"], "relic": ["法宝", "E"]}
const FIRST := {"slash": "flow", "rain": "rain", "cleave": "cleave", "dodge": "dodge", "array": "array", "relic": ""}      # nobody is born with a 法宝
const TOP := 5              # 重
const DEEPER := 0.12        # what each 重 past the first adds to its force

## icon: file in ui/ ; power, rate (left key only): how the strokes differ
const ALL := {
	"flow": {"slot": "slash", "name": "流云剑", "grade": 0, "icon": "slash", "power": 1.0, "rate": 1.0, "text": "沈家的剑。两剑一旋，第二剑带剑气，第三剑扫一整圈。"},
	"blaze": {"slot": "slash", "name": "赤霄剑", "grade": 3, "icon": "blaze", "power": 1.22, "rate": 0.87, "text": "剑上有火。慢一成三，重两成二，砍中的敌人烧三息。"},
	"ripple": {"slot": "slash", "name": "听潮剑", "grade": 3, "icon": "ripple", "power": 0.84, "rate": 1.18, "text": "快一成八，轻一成六。每第三剑荡开一圈潮水，把四周推远。"},
	"rain": {"slot": "rain", "name": "飞剑诀", "grade": 0, "icon": "rain", "text": "六把飞剑，自己找目标。"},
	"orbit": {"slot": "rain", "name": "护身剑轮", "grade": 2, "icon": "orbit", "text": "六把剑绕身六息，谁靠近就割谁，还能劈碎飞来的血球。"},
	"lotus": {"slot": "rain", "name": "火莲诀", "grade": 3, "icon": "lotus", "text": "鼠标所指处开一朵火莲。花开时炸，花落后烧。"},
	"chain": {"slot": "rain", "name": "掌心雷", "grade": 3, "icon": "chain", "text": "一道雷在敌人之间来回跳五次，越跳越轻。"},
	"cleave": {"slot": "cleave", "name": "断岳", "grade": 0, "icon": "cleave", "text": "一道大剑气，直直劈出去。"},
	"moon": {"slot": "cleave", "name": "寒月斩", "grade": 2, "icon": "moon", "text": "以身为轴，霜环扫开四丈，扫到的敌人慢三息。"},
	"pierce": {"slot": "cleave", "name": "一线天", "grade": 4, "icon": "pierce", "text": "人随剑走，穿过一条直线，路上什么都碰不到你。片刻之后，线上再裂一次。"},
	"waves": {"slot": "cleave", "name": "叠浪", "grade": 2, "icon": "waves", "text": "三道剑气一道推着一道，后一道更宽。"},
	"dodge": {"slot": "dodge", "name": "踏雪", "grade": 0, "icon": "dodge", "text": "闪开一步。擦着躲过一击，会涨剑意。"},
	"blink": {"slot": "dodge", "name": "缩地", "grade": 3, "icon": "blink", "text": "一步四丈，中间的路不存在。间隔比踏雪长。"},
	"guard": {"slot": "dodge", "name": "不动如山", "grade": 4, "icon": "guard", "text": "立定半息。这半息里挨的打全都还回去，震开四周。"},
	"array": {"slot": "array", "name": "万剑归宗", "grade": 0, "icon": "array", "text": "剑阵落在鼠标所指处，二十六把剑从天而降。"},
	"giant": {"slot": "array", "name": "天外一剑", "grade": 5, "icon": "giant", "text": "只有一把，很大。落得慢，落下来就是落下来了。"},
	"dragon": {"slot": "array", "name": "青龙出海", "grade": 4, "icon": "dragon", "text": "剑意化龙，蜿蜒而去，再折回来，把沿途的敌人卷在一起。"},
	"hush": {"slot": "array", "name": "雪落无声", "grade": 4, "icon": "hush", "text": "八息之内，你身边一直下雪。雪里的敌人慢下来，不时有冰剑落在他们头上。"},
	"qlamp": {"slot": "relic", "name": "青鹤灯", "grade": 2, "icon": "qlamp", "text": "把灯放在鼠标所指处，亮七息。灯圈里你缓缓回血回气，敌人一直在烧。"},
	"seal": {"slot": "relic", "name": "镇山印", "grade": 3, "icon": "seal", "text": "一方小印，见风就长，当头压下。压着的人一时动弹不得。"},
	"mirror": {"slot": "relic", "name": "照骨镜", "grade": 3, "icon": "mirror", "text": "镜光照出一条路，跟着鼠标转。照得久了，人会冻在原地。飞来的东西一照就散。"},
	"rbell": {"slot": "relic", "name": "落魄钟", "grade": 3, "icon": "rbell", "text": "悬在头顶，自己响三声。听见的敌人被推开，五息之内下手轻三成五。"},
	"rope": {"slot": "relic", "name": "捆仙索", "grade": 4, "icon": "rope", "text": "一根绳子连捆四个。捆住的人动不了，挨的打重两成半。"},
	"gourd": {"slot": "relic", "name": "紫金葫芦", "grade": 4, "icon": "gourd", "text": "葫芦口朝下，把四周的人和飞来的东西都往里吸，吸够了一口气吐出来。吞得越多吐得越重。"},
}


static func of(slot: String) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id].slot == slot)


static func fresh() -> Dictionary:
	return {"known": {}, "on": {}}


## How deep it is known; 0 is not at all.
static func layer(d: Dictionary, id: String) -> int:
	return maxi(1 if FIRST[ALL[id].slot] == id else 0, int(d.known.get(id, 0)))


static func worn(d: Dictionary, slot: String) -> String:
	return d.on.get(slot, FIRST[slot])


static func force(d: Dictionary, id: String) -> float:
	return 1.0 + DEEPER * (maxi(1, layer(d, id)) - 1)


## Another copy of the same book takes it one 重 deeper.
static func learn(d: Dictionary, id: String) -> int:
	d.known[id] = mini(TOP, layer(d, id) + 1)
	return d.known[id]


static func choose(d: Dictionary, id: String) -> bool:
	if layer(d, id) == 0:
		return false
	d.on[ALL[id].slot] = id
	return true


## A book by chance: rather one he has not read, never one he has read to the end. {} when nothing is left to learn.
static func found(d: Dictionary, rng: RandomNumberGenerator, relic := false) -> Dictionary:
	var sum := 0.0
	var pool := []
	for id: String in ALL:
		if (ALL[id].slot == "relic") != relic:
			continue
		var l := layer(d, id)
		if l < TOP:
			var w: float = (4.0 if l == 0 else (0.5 if ALL[id].grade == 0 else 1.0)) * (1.3 - 0.12 * float(ALL[id].grade))
			sum += w
			pool.append([id, w])
	var roll := rng.randf() * sum
	for q: Array in pool:
		roll -= q[1]
		if roll <= 0.0 or q == pool[-1]:
			return {"art": q[0], "grade": maxi(1, ALL[q[0]].grade)}
	return {}


## How likely a fallen foe leaves a book.
const LEAVES := {"alpha": 0.30, "golem": 0.15, "caller": 0.12, "elder": 1.0, "lu": 1.0, "umb": 1.0, "xie": 1.0, "seam": 1.0, "zu": 1.0, "dust": 1.0, "raider": 0.05, "gloom": 0.05}


static func sound(raw: Variant) -> Dictionary:
	var out := fresh()
	if not raw is Dictionary:
		return out
	if raw.get("known") is Dictionary:
		for id: Variant in raw.known:
			if id is String and ALL.has(id) and (raw.known[id] is float or raw.known[id] is int):
				out.known[id] = clampi(int(raw.known[id]), 1, TOP)
	if raw.get("on") is Dictionary:
		for slot: String in SLOTS:
			var id: Variant = raw.on.get(slot)
			if id is String and ALL.has(id) and ALL[id].slot == slot and layer(out, id) > 0:
				out.on[slot] = id
	return out

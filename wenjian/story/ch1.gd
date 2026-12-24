class_name Ch1
## 第一章《旧账》. Words and conditions only; Tale reads them.
##
## START: who -> list of [condition, node]; the first condition that holds is used.
## Condition: {"flag": [...], "no": [...], "bag": {item: at least}, "less": {item: fewer than}} – every part optional.
## Node: say = [[speaker, line], ...]   speaker "" is narration
##       ask = [[text, node or ""], ...] with an optional third entry: a condition
##       set = flags, give / take = items, boon = 改命, heart = counts an answer, to = next node

const START := {
	"arrive": [[{}, "arrive"]],
	"smith": [
		[{"flag": ["mended"]}, "smith_done"],
		[{"flag": ["smith_asked"], "bag": {"fang": 3}}, "smith_mend"],
		[{"flag": ["smith_asked"]}, "smith_wait"],
		[{}, "smith_1"]],
	"liu": [
		[{"flag": ["clue_liu", "mended"], "no": ["liu_pill"]}, "liu_wine"],
		[{"flag": ["clue_liu"]}, "liu_done"],
		[{"flag": ["liu_lied"]}, "liu_again"],
		[{}, "liu_1"]],
	"taoist": [
		[{"flag": ["swords"]}, "tao_done"],
		[{}, "tao_1"]],
	"xiaoman": [
		[{"flag": ["charm"]}, "man_done"],
		[{"flag": ["gu_home"]}, "man_thanks"],
		[{"flag": ["man_asked"]}, "man_wait"],
		[{}, "man_1"]],
	"xiaogu": [
		[{"flag": ["gu_home"]}, "gu_home"],
		[{}, "gu_1"]],
	"bones": [[{"no": ["bell"]}, "bones"], [{}, "bones_2"]],
	"man": [
		[{"flag": ["bell"], "no": ["bell_back"]}, "folk_bell"],
		[{"flag": ["mended"], "no": ["heard_smith"]}, "folk_2"],
		[{"no": ["met_man"]}, "folk_1"],
		[{}, "shop"]],
	"granny": [
		[{"flag": ["gu_home"]}, "granny_2"],
		[{}, "granny_1"]],
	"boat": [[{}, "boat"]],
	"well": [[{}, "well"]],
	"gate": [
		[{"flag": ["mended"]}, "gate_both"],
		[{"flag": ["smith_asked"]}, "gate_wood"],
		[{"flag": ["man_asked"]}, "gate_wood"],
		[{}, "gate_shut"]],
	"wood": [[{}, "wood"]],
	"temple": [[{"flag": ["man_asked"], "no": ["gu_found"]}, "temple"], [{}, "temple_empty"]],
	"back": [[{}, "back"]],
	"stage": [[{}, "stage"]],
	"kneel": [[{}, "kneel_1"]],
}

const NODES := {
	# ------------------------------------------------ 青石镇
	"arrive": {"say": [
		["", "青石镇。十二年了，桥还是那座桥。"],
		["", "战书是今早钉在门上的。八个字：今夜子时，问剑台见。没有落款，只有一个血手印。"],
		["shen", "剑断了三寸。先找人接上。"]], "set": ["arrived"]},

	"smith_1": {"say": [
		["smith", "看什么看，打烊了。"],
		["smith", "……等等。你手里那把剑，拿来我看。"],
		["", "他把锤子放下了。"],
		["smith", "问尘。沈家的问尘。我当你们沈家没人了。"]],
		"ask": [["断了三寸，能接吗？", "smith_2"], ["你认得这把剑？", "smith_know"]]},
	"smith_know": {"say": [
		["smith", "剑脊上这道纹，是我师父打的。你爹来取剑那天，我还在边上拉风箱。"],
		["smith", "他试剑，只试了一下，说：好，往后我儿子也用它。"],
		["shen", "……"]],
		"ask": [["断了三寸，能接吗？", "smith_2"]]},
	"smith_2": {"say": [
		["smith", "接得上。差一味引子：妖狼牙，三枚，磨成粉入铁，剑才吃得住灵气。"],
		["smith", "镇东出去就是松林，天黑以后它们自己会找你。"],
		["smith", "炉子我给你烧着。快去快回。"]], "set": ["smith_asked"]},
	"smith_wait": {"say": [["smith", "狼牙，三枚。少一枚火候都不对。"]]},
	"smith_mend": {"say": [
		["smith", "三枚，够了。站远些。"],
		["", "炉火由红转白。锤声响了一刻钟，中间一次也没有停。"],
		["smith", "拿去。三寸给你接回来了，往后别再让它断。"],
		["shen", "多少钱？"],
		["smith", "你爹当年多付了一锭。两清。"]], "take": {"fang": 3}, "set": ["mended"], "to": "smith_where"},
	"smith_where": {"say": [["smith", "这么急着要剑，今晚去哪？"]],
		"ask": [["问剑台。", "smith_live"], ["随便走走。", "smith_lie"]]},
	"smith_live": {"say": [["smith", "……活着回来。炉子我不熄。"]]},
	"smith_lie": {"say": [["smith", "你爹那晚也是这么说的。"], ["smith", "活着回来。炉子我不熄。"]]},
	"smith_done": {"say": [["smith", "还不走？子时可不等人。"], ["smith", "剑要是还嫌钝，拿灵石来。火里加一把，比什么都强。"]],
		"ask": [["淬第一回，二十灵石。", "smith_temper", {"bag": {"stone": 20}, "less": {"temper": 1}}],
			["淬第二回，三十五灵石。", "smith_temper_2", {"bag": {"stone": 35, "temper": 1}, "less": {"temper": 2}}],
			["淬第三回，五十灵石。", "smith_temper_3", {"bag": {"stone": 50, "temper": 2}, "less": {"temper": 3}}],
			["（离开）", ""]]},
	"smith_temper": {"say": [["", "灵石投进炉里，火苗矮下去，变成青色。"], ["smith", "听这声。活了。"]], "take": {"stone": 20}, "give": {"temper": 1}},
	"smith_temper_2": {"say": [["", "第二回，他换了把小锤，只敲剑脊。"], ["smith", "我师父当年就停在这一步。说再往下，剑要认人。"]], "take": {"stone": 35}, "give": {"temper": 1}},
	"smith_temper_3": {"say": [["", "第三回，他没有动锤，只把剑按进水里，等。"], ["", "水响了很久。剑身上那道纹，从头到尾亮了一遍。"], ["smith", "认了。往后它断，也只会断在你手里。"]], "take": {"stone": 50}, "give": {"temper": 1}},

	"liu_1": {"say": [
		["liu", "客官打尖还是——"],
		["", "她看清了你的脸，手里的抹布停了一下。"],
		["liu", "……住店。天字房，不收你钱。"]],
		"ask": [["为什么不收？", "liu_2"], ["你见过我？", "liu_2"]]},
	"liu_2": {"say": [["liu", "你长得像一个人。十二年前，他在我这儿喝了最后一顿酒。"]],
		"ask": [["那是我爹。", "liu_true"], ["你认错人了。", "liu_lie"]]},
	"liu_true": {"say": [
		["liu", "我知道。"],
		["liu", "沈庄主那晚没喝几口，一直往门外看。他说在等自家兄弟，从玄霄宗回来。"],
		["shen", "等到了吗？"],
		["liu", "等到了。那人没进门，撑一把白伞，在桥上站了一会儿，朝剑阁去了。"],
		["liu", "后半夜，山上就起了火。"]], "set": ["clue_liu"]},
	"liu_lie": {"say": [
		["liu", "是么。那便是我老了，眼花。"],
		["", "她转过身去擦杯子，擦了很久。"]], "set": ["liu_lied"]},
	"liu_again": {"say": [["liu", "酒三十文，别的不卖。"]],
		"ask": [["三娘，我姓沈。", "liu_true"], ["（离开）", ""]]},
	"liu_wine": {"say": [
		["liu", "剑接好了？给我看看。……和当年一样亮。"],
		["liu", "这两颗回春丹是你爹那晚押在我这儿的酒钱。押了十二年，该还了。"]], "give": {"pill": 2}, "set": ["liu_pill"]},
	"liu_done": {"say": [["liu", "桥上那人撑的是白伞。那晚没有下雨。旁的，我真不知道了。"]]},

	"tao_1": {"say": [
		["taoist", "小友，借个火。……没有？那借三句话。"],
		["taoist", "头一句。剑断了，人该不该断？"]],
		"ask": [["断过，才知道哪里脆。", "tao_2", {}, "clear"], ["断了就拿断的杀。", "tao_2", {}, "edge"], ["人不是剑。", "tao_2", {}, "origin"]]},
	"tao_2": {"say": [["taoist", "仇家跪在你面前，剑在你手里。那时候你先听见什么？"]],
		"ask": [["我爹的声音。", "tao_3", {}, "edge"], ["他的心跳。", "tao_3", {}, "clear"], ["风。", "tao_3", {}, "origin"]]},
	"tao_3": {"say": [["taoist", "最后一句。要是天底下没人记得这笔账了，你还算不算？"]],
		"ask": [["算。一笔都不少。", "tao_4", {}, "edge"], ["先弄清是谁欠的。", "tao_4", {}, "clear"], ["我记得，就够了。", "tao_4", {}, "origin"]]},
	"tao_4": {"say": [
		["taoist", "答得都不怎么样。不过没撒谎。"],
		["taoist", "这几页剑谱垫酒葫芦垫了三十年，拿去吧。沾了点酒，不碍事。"],
		["", "习得【万剑归宗】。攒满剑意，按 R。"],
		["shen", "前辈怎么称呼？"],
		["taoist", "喝酒的。"]], "set": ["swords"], "boon": "heart"},
	"tao_done": {"say": [["taoist", "剑多没用，要它们肯听你的。攒够了剑意再放。"]]},

	"man_1": {"say": [
		["xiaoman", "大哥！你带着剑……你会打狼吗？"],
		["xiaoman", "我弟进林子采药，天黑了还没出来。他叫小谷，才九岁。"]],
		"ask": [["在哪一片？", "man_2"], ["我还有事。", "man_no"]]},
	"man_no": {"say": [["xiaoman", "……那我自己去。"], ["", "她把药篓的带子紧了紧，腿在抖。"]],
		"ask": [["等等。我去。", "man_2"], ["（离开）", ""]]},
	"man_2": {"say": [
		["xiaoman", "破庙那边！他说过庙后头长着月见草。"],
		["xiaoman", "你要是找着他……跟他说，我没生气。"]], "set": ["man_asked"]},
	"man_wait": {"say": [["xiaoman", "松林最里头有座破庙。他怕黑，不会乱跑的。"]]},
	"man_thanks": {"say": [
		["xiaoman", "小谷！……你手怎么这么凉。"],
		["xiaogu", "姐，我没哭。"],
		["xiaoman", "大哥，这是我娘留下的平安扣。你带着，别推。"],
		["xiaoman", "你今晚要去的地方，比林子里还黑吧。"]], "give": {"charm": 1}, "set": ["charm"]},
	"man_done": {"say": [["xiaoman", "明早我给你留一碗热粥。你可得来喝。"]]},

	"folk_1": {"say": [["man", "天一黑就别往东边走。昨晚老赵家的牛，只剩个铃铛。"], ["man", "真要去，身上带点东西。我这儿收灵石，狼肚子里就有。"]], "set": ["met_man"], "to": "shop"},
	"folk_2": {"say": [["man", "刚才是老秦在打铁？这炉子……有十二年没烧这么旺了。"]], "set": ["heard_smith", "met_man"], "to": "shop"},
	"shop": {"say": [["man", "看看吧，都是走远路的人用得上的。"]],
		"ask": [["回春丹，十二灵石。", "buy_pill", {"bag": {"stone": 12}}], ["五帝铜符，三十灵石。", "buy_coin", {"bag": {"stone": 30}, "no": ["coin"]}], ["旧货里挑一件，四十灵石。", "buy_gear", {"bag": {"stone": 40}}], ["（离开）", ""]]},
	"buy_gear": {"say": [["man", "都是从别人手里收来的，来路我不问，你也别问。"]], "take": {"stone": 40}, "gear": [2.0, 1], "to": "shop"},
	"buy_pill": {"say": [["man", "饭前吃饭后吃都行，挨打的时候吃最好。"]], "take": {"stone": 12}, "give": {"pill": 1}, "to": "shop"},
	"buy_coin": {"say": [["man", "五枚钱，五个年号。替你挡过一次，就算回本。"]], "take": {"stone": 30}, "give": {"coin": 1}, "set": ["coin"], "to": "shop"},
	"folk_bell": {"say": [["man", "这铃铛……是老赵家的牛。"], ["man", "我替他谢你。这颗药你带上，他去年摔断腿时剩的。"]], "give": {"pill": 1}, "set": ["bell_back"]},
	"granny_1": {"say": [["granny", "后生，看见我家小孙女没有？背药篓的，叫小满。这孩子，饭也不回来吃。"]]},
	"granny_2": {"say": [["granny", "都回来了，都回来了。我去把锅再热一热。"]]},
	"boat": {"say": [["", "乌篷船里没有人。船板上放着一把收好的伞，白的。"]], "set": ["umbrella"]},
	"well": {"say": [["", "井很深。你低头看，水里的月亮碎了一下，又合上。"]]},

	"gate_shut": {"say": [["", "出镇往东是松林，往北的石阶通向问剑台。"], ["shen", "剑还断着。先把该问的人问了。"]]},
	"gate_wood": {"say": [["", "出镇往东，就是松林。"]], "ask": [["进松林。", "@wood"], ["再等等。", ""]]},
	"gate_both": {"say": [["", "往东是松林。往北，石阶一级一级没进云里。"]],
		"ask": [["子时了。上问剑台。", "@terrace"], ["进松林。", "@wood"], ["再等等。", ""]]},

	# ------------------------------------------------ 松林
	"wood": {"say": [["", "松涛很响。响到一半，忽然停了。"], ["shen", "来了。"]], "set": ["wood_seen"]},
	"temple": {"say": [
		["", "供桌底下有动静。"],
		["shen", "小谷？你姐让我来的。"],
		["xiaogu", "……你骗人。我姐肯定生气了。"],
		["shen", "她说她没生气。"],
		["", "桌布掀开一条缝。一个小孩攥着一把草爬出来，草上还沾着土。"],
		["xiaogu", "给我奶奶的，治咳嗽。分你一根。"]], "set": ["gu_found", "gu_home"], "give": {"herb": 1}},
	"bones": {"say": [["", "牛骨头，还很新。旁边有只铜铃铛，绳子断了。"], ["", "你把铃铛收了起来。"]], "set": ["bell"]},
	"bones_2": {"say": [["", "只剩骨头了。"]]},
	"temple_empty": {"say": [["", "山神像缺了半边脸。供桌上的灰，被人用袖子擦干净了一小块。"]]},
	"gu_1": {"say": [["xiaogu", "你走前面。我不怕，我就是走得慢。"]]},
	"gu_home": {"say": [["xiaogu", "我长大了也要学剑。学会了，先打那只狼王。"]]},
	"back": {"say": [["", "往回走就是青石镇。"]], "ask": [["回镇上。", "@town"], ["再待一会儿。", ""]]},

	# ------------------------------------------------ 问剑台
	"stage": {"say": [
		["", "子时。月亮正在头顶。"],
		["", "台上没有人。石阶下面，先上来的是狼。"]], "to": "@fight"},
	"kneel_1": {"say": [
		["", "血衣客拄着骨杖，跪了下去。血衣底下，其实是个很瘦的老人。"],
		["elder", "……像。真像你爹。他死的时候，也是这么看我的。"]],
		"ask": [["当年是谁开的门？", "kneel_2"], ["为什么约我来？", "kneel_why"]]},
	"kneel_why": {"say": [["elder", "欠了十二年的账，总得有人来收。我等得比你还急。"]],
		"ask": [["当年是谁开的门？", "kneel_2"]]},
	"kneel_2": {"say": [
		["elder", "哈……你以为沈家的护山阵，外人破得了？"],
		["elder", "开门的人，姓沈。"],
		["", "风从台上刮过去。插在石缝里的断剑，一把接一把响起来。"]],
		"ask": [["（出剑。）", "kill"], ["（收剑。）", "spare"]]},
	"kill": {"say": [
		["elder", "好……剑够快。"],
		["", "剑尖滴下来的血，有一瞬间是黑的。"],
		["", "你握剑的手没有抖。这反倒让你有些不安。"]], "set": ["killed", "ch1_done"], "boon": "burn", "to": "@end"},
	"spare": {"say": [
		["elder", "……你会后悔的。"],
		["", "他从怀里摸出一样东西，放在石头上，用两根手指推过来。"],
		["elder", "玄霄宗的腰牌，只有半块。另外半块，在开门那人身上。"],
		["", "雾上来又散开。跪着的地方，只剩一根骨杖。"]], "set": ["spared", "ch1_done"], "give": {"token": 1}, "boon": "defy", "to": "@end"},
}

## What to do next, shown at the edge of the screen: first condition that holds.
const GOALS := [
	[{"flag": ["ch1_done"]}, "第一章　旧账　完"],
	[{"flag": ["mended"]}, "子时，去问剑台（镇东牌坊）"],
	[{"flag": ["smith_asked"], "bag": {"fang": 3}}, "狼牙够了，回去找老秦"],
	[{"flag": ["smith_asked"]}, "松林里取三枚妖狼牙"],
	[{}, "找铁匠把剑接上（镇西）"],
]
const SIDE := [
	[{"flag": ["gu_home"], "no": ["charm"]}, "告诉小满，小谷回来了"],
	[{"flag": ["man_asked"], "no": ["gu_found"]}, "去松林破庙找小谷"],
]

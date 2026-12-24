class_name Road
## What one meets on a walk (云游). Same shape as the chapters; "~0.6 a b" goes to a with that chance, otherwise to b.
## heal / hurt are parts of his whole health, xp is 修为. "@road" ends the meeting, "@road_fight" turns it into a fight.

const GOALS := [[{}, "云游"]]
const SIDE := []

## Who stands there ("" for nobody: it begins by itself), and where it may happen ("" anywhere calm).
const MEET := {
	"wine": "taoist", "herb": "granny", "wager": "lu", "ledger": "han", "child": "xiaoman",
	"sweeper": "sweeper", "smith": "smith", "peddler": "man",
	"grave": "", "sword": "", "well": "", "snow": "", "bell": "", "bird": "",
}

const START := {
	"rest": [[{}, "rest"]],
	"market": [[{}, "shop"]],
	"wine": [[{}, "wine"]],
	"herb": [[{"bag": {"herb": 1}}, "herb_have"], [{}, "herb"]],
	"wager": [[{}, "wager"]],
	"ledger": [[{}, "ledger"]],
	"child": [[{}, "child"]],
	"sweeper": [[{}, "sweep"]],
	"smith": [[{}, "smith"]],
	"peddler": [[{}, "peddler"]],
	"grave": [[{}, "grave"]],
	"sword": [[{}, "sword"]],
	"well": [[{}, "well"]],
	"snow": [[{}, "snow"]],
	"bell": [[{}, "bell"]],
	"bird": [[{}, "bird"]],
}

const NODES := {
	# ------------------------------------------------ 歇脚
	"rest": {"say": [["", "背风处有前人垒的灶，灰还是干的。你捡了些枯枝，火很快着了。"]],
		"ask": [["靠着火睡一觉。（回四成气血）", "rest_sleep"], ["就着火光磨剑。（修为）", "rest_whet"], ["添柴，守到天亮。（两样各得一点）", "rest_watch"]]},
	"rest_sleep": {"say": [["", "没有做梦。醒来的时候，火堆旁边多了一串小小的爪印，绕了一圈，又走了。"]], "heal": 0.40, "to": "@road"},
	"rest_whet": {"say": [["", "磨刀石的声音很慢。磨到后半夜，你忽然明白了某一招为什么总是慢半分。"]], "xp": 70, "to": "@road"},
	"rest_watch": {"say": [["", "后半夜下了一阵小雨。你把火护住了，火也把你护住了。"]], "heal": 0.20, "xp": 30, "to": "@road"},

	# ------------------------------------------------ 市集
	"shop": {"say": [["man", "哟，熟客。山里转一圈，灵石该有几个响吧？"]],
		"ask": [["回春丹，十五灵石。", "shop_pill", {"bag": {"stone": 15}}], ["旧货里挑一件，六十灵石。", "shop_gear", {"bag": {"stone": 60}}], ["箱底那一件，一百八十灵石。", "shop_best", {"bag": {"stone": 180}}], ["翻一翻那摞旧书，一百二十灵石。", "shop_book", {"bag": {"stone": 120}}], ["（继续赶路）", "@road"]]},
	"shop_book": {"say": [["man", "字我不认得几个。按斤收的，按本卖。"]], "take": {"stone": 120}, "book": true, "to": "shop"},
	"shop_pill": {"say": [["man", "少挨两下打，比什么药都强。"]], "take": {"stone": 15}, "give": {"pill": 1}, "to": "shop"},
	"shop_gear": {"say": [["man", "挑这个？眼光不错。上一个主人眼光也不错。"]], "take": {"stone": 60}, "gear": [4.0, 2], "to": "shop"},
	"shop_best": {"say": [["man", "这件我本来想留给自己。……算了，我又不跟人动手。"]], "take": {"stone": 180}, "gear": [9.0, 3], "to": "shop"},

	# ------------------------------------------------ 有人
	"wine": {"say": [["taoist", "小子，坐。我这壶里只剩两口，一口是好酒，一口是我三年前灌进去的药渣水。"], ["taoist", "喝不喝？"]],
		"ask": [["喝。", "~0.6 wine_good wine_bad"], ["前辈自己留着。", "wine_no"]]},
	"wine_good": {"say": [["", "一线热从喉咙落到丹田，在那里慢慢化开。"], ["taoist", "运气。这一口够我心疼半年。"]], "xp": 95, "to": "@road"},
	"wine_bad": {"say": [["", "苦得你眼前一黑。"], ["taoist", "哈哈哈哈！三年了，总算有人替我喝了！"], ["taoist", "……别瞪我，拿着，这颗药是真的。"]], "hurt": 0.15, "give": {"pill": 1}, "to": "@road"},
	"wine_no": {"say": [["taoist", "没意思。你爹当年可是抢着喝的，两口都喝了。"]], "xp": 20, "to": "@road"},

	"herb": {"say": [["granny", "后生，你往山里去？我老头子的咳，只有月见草压得住。你要是看见了，替我留一棵。"], ["granny", "没有也不打紧。吃个饼再走，热的。"]], "heal": 0.15, "to": "@road"},
	"herb_have": {"say": [["granny", "后生，你往山里去？我老头子的咳，只有月见草压得住……"]],
		"ask": [["我这儿正好有一棵。", "herb_give"], ["（没有作声）", "herb_keep"]]},
	"herb_give": {"say": [["granny", "哎呀，哎呀……这叫我拿什么谢你。"], ["granny", "这是老头子年轻时候戴的，他说戴着它跑得快。跑得再快，不还是叫我追上了。"]], "take": {"herb": 1}, "gear": [5.0, 2], "to": "@road"},
	"herb_keep": {"say": [["granny", "没有也不打紧。你走路看脚下，天要黑了。"]], "to": "@road"},

	"wager": {"say": [["lu", "你走得比我想的慢。"], ["lu", "这边上有三头东西，我盯了两天。你去，还是我去？"]],
		"ask": [["我去。", "wager_me"], ["一人一半。", "wager_half"], ["你盯的，你去。", "wager_you"]]},
	"wager_me": {"say": [["lu", "好。我在这儿看着，不插手。"]], "to": "@road_fight"},
	"wager_half": {"say": [["", "他先动的手。等你拔出剑，三头已经倒了两头。"], ["lu", "一半。你欠我半头。"]], "hurt": 0.08, "xp": 55, "to": "@road"},
	"wager_you": {"say": [["", "他点点头，进了林子。没有声音。过了一盏茶的工夫，他拎着剑出来，袖口沾了一点红。"], ["lu", "捡的。我用不上。"]], "give": {"stone": 25}, "to": "@road"},

	"ledger": {"say": [["han", "我如今不记名册了，改记路。哪儿塌了，哪儿有水，哪儿埋着人。"], ["han", "你走过的这一段，跟我讲讲？"]],
		"ask": [["一处一处讲给他听。", "ledger_tell"], ["问他前面有什么。", "ledger_ask"]]},
	"ledger_tell": {"say": [["", "讲着讲着，你发现有几处自己当时并没有看清。"], ["han", "记下来，才算走过。"]], "xp": 65, "to": "@road"},
	"ledger_ask": {"say": [["han", "前面有个歇脚的灶，灶膛第三块砖是松的。"], ["", "砖后面果然有个油纸包。"]], "give": {"pill": 1, "stone": 12}, "to": "@road"},

	"child": {"say": [["xiaoman", "沈大哥！我跟你说，我在那边崖缝里看见一个亮的东西，我手短，够不着。"]],
		"ask": [["我来够。", "~0.65 child_got child_bite"], ["太险了，咱们回去。", "child_home"]]},
	"child_got": {"say": [["", "指尖碰到一点冰凉。你把它勾了出来。"], ["xiaoman", "哇……给你！我要这个也没有用，我又不会打架。"]], "gear": [4.0, 1], "to": "@road"},
	"child_bite": {"say": [["", "亮的是一只眼睛。"], ["xiaoman", "啊——！"], ["", "你把手抽回来的时候，上头多了两个牙印。那东西也吓得不轻，丢下几颗石子跑了。"]], "hurt": 0.12, "give": {"stone": 30}, "to": "@road"},
	"child_home": {"say": [["xiaoman", "好吧。那你吃这个，月见草，我采了一整晚。"]], "give": {"herb": 1}, "to": "@road"},

	"sweep": {"say": [["taoist", "扫雪。扫了又下，下了又扫。"], ["taoist", "你替我扫一会儿，我去看看我的酒冻上没有。"]],
		"ask": [["接过扫帚。", "sweep_do"], ["前辈，我赶路。", "sweep_no"]]},
	"sweep_do": {"say": [["", "扫到第三遍，手里的扫帚忽然轻了。雪落下来，自己绕开了你。"], ["taoist", "嗯。比你爹学得快，比你二叔扫得脏。"]], "xp": 80, "to": "@road"},
	"sweep_no": {"say": [["taoist", "赶吧赶吧。路又不会跑。"]], "xp": 15, "to": "@road"},

	"smith": {"say": [["smith", "出来找铁。山上掉下来的石头，有的里头是好铁。"], ["smith", "剑给我看看。……又卷了。你拿它砍柴？"]],
		"ask": [["请他修一修，三十灵石。", "smith_do", {"bag": {"stone": 30}}], ["帮他把石头背下山。", "smith_carry"], ["（把剑收回来）", "@road"]]},
	"smith_do": {"say": [["", "他就地生火，拿石头当砧，叮叮当当敲了半个时辰。"], ["smith", "拿去。剑穗也给你换了，旧的那条丑。"]], "take": {"stone": 30}, "gear": [6.0, 2], "to": "@road"},
	"smith_carry": {"say": [["", "一共四趟。第四趟的时候，你发觉自己已经不喘了。"], ["smith", "行，有你爹那把子力气了。"]], "hurt": 0.10, "xp": 100, "to": "@road"},

	"peddler": {"say": [["man", "别走别走，来猜一把。左手，右手，有一只手里是好东西。十个灵石一次，童叟无欺。"]],
		"ask": [["左手。", "~0.5 guess_yes guess_no", {"bag": {"stone": 10}}], ["右手。", "~0.5 guess_yes guess_no", {"bag": {"stone": 10}}], ["两只手都张开。", "guess_both"], ["（不玩）", "@road"]]},
	"guess_yes": {"say": [["man", "……你是不是看见我塞袖子里了？"]], "take": {"stone": 10}, "gear": [4.0, 1], "to": "@road"},
	"guess_no": {"say": [["man", "哎，空的。小本生意，小本生意。"]], "take": {"stone": 10}, "to": "@road"},
	"guess_both": {"say": [["", "两只手都是空的。"], ["man", "……客官，咱们不必闹到这个地步。这颗药，算我请的。"]], "give": {"pill": 1}, "to": "@road"},

	# ------------------------------------------------ 无人
	"grave": {"say": [["", "路边一座没有碑的坟，土是新的。坟前插着一柄剑，剑柄上系着半条褪色的穗子。"]],
		"ask": [["培一把土，再走。", "grave_bow"], ["把剑拔出来。", "~0.45 grave_take grave_wake"]]},
	"grave_bow": {"say": [["", "你从旁边捡了块平整的石头立上。没有名字可刻，就刻了今天的日子。"], ["", "起身的时候，肩上的旧伤忽然不疼了。"]], "heal": 0.25, "xp": 20, "to": "@road"},
	"grave_take": {"say": [["", "剑锈死在鞘里。鞘上的东西倒还完好。"], ["shen", "借用。用完了，还你。"]], "gear": [6.0, 2], "to": "@road"},
	"grave_wake": {"say": [["", "土动了一下。"], ["", "有人很轻地叹了口气，像是被吵醒了。"]], "to": "@road_fight"},

	"sword": {"say": [["", "半截剑插在石头里，剑身上有人用指甲刻了一行小字：“出剑之前，先数三下。”"]],
		"ask": [["站在它面前，数三下。", "sword_three"], ["照着剑痕，比划一遍。", "sword_try"]]},
	"sword_three": {"say": [["", "一。二。"], ["", "数到三的时候，你发现自己并不想拔剑了。"]], "heal": 0.12, "xp": 55, "to": "@road"},
	"sword_try": {"say": [["", "第七遍，你的虎口裂了。第八遍，剑痕与你的剑合上了。"]], "hurt": 0.14, "xp": 40, "book": true, "to": "@road"},

	"well": {"say": [["", "一口枯井。你往里看，井底有月亮。"], ["", "你抬头。今晚没有月亮。"]],
		"ask": [["往井里投一枚灵石。", "~0.55 well_up well_down", {"bag": {"stone": 1}}], ["对着井说一句话。", "well_say"], ["走开。", "@road"]]},
	"well_up": {"say": [["", "没有听见落地的声音。过了一会儿，井里慢慢浮上来一个匣子。"]], "take": {"stone": 1}, "gear": [5.0, 1], "to": "@road"},
	"well_down": {"say": [["", "没有听见落地的声音。你等了很久，井里的月亮眨了一下。"]], "take": {"stone": 1}, "xp": 40, "to": "@road"},
	"well_say": {"say": [["shen", "爹，我路过。"], ["", "井里很久没有动静。后来有一阵风，从下往上，暖的。"]], "heal": 0.20, "to": "@road"},

	"snow": {"say": [["", "雪地里有一行脚印，左脚比右脚深。"], ["", "脚印走到一棵树下，就没有了。树上也没有人。"]],
		"ask": [["顺着原路踩回去。", "snow_back"], ["在树下等一等。", "~0.5 snow_wait snow_fight"]]},
	"snow_back": {"say": [["", "一步一步，正好合上你的脚。走到头，是一户没人的屋子，桌上摆着两副碗筷，粥是温的。"]], "heal": 0.35, "to": "@road"},
	"snow_wait": {"say": [["", "等到雪停。树枝上掉下来一小团雪，雪里包着一颗药。"]], "give": {"pill": 2}, "to": "@road"},
	"snow_fight": {"say": [["", "等来的不是人。"]], "to": "@road_fight"},

	"bell": {"say": [["", "倒塌的钟楼下面，一口钟扣在地上。敲一下，里头有人跟着敲了一下。"]],
		"ask": [["把钟掀起来。", "~0.5 bell_gear bell_fight"], ["再敲三下，听它怎么答。", "bell_three"]]},
	"bell_gear": {"say": [["", "底下只有一副打坐的骨头，衣裳还是新的一样。它膝上的东西，朝你这边推了推。"]], "gear": [7.0, 2], "to": "@road"},
	"bell_fight": {"say": [["", "底下的东西等这一下，等了很久。"]], "to": "@road_fight"},
	"bell_three": {"say": [["", "它答了四下。多出来的那一下，正好敲在你一直想不通的地方。"]], "xp": 85, "to": "@road"},

	"bird": {"say": [["", "一只白鹤落在路中间，翅膀底下夹着一支旧箭。它看着你，没有躲。"]],
		"ask": [["替它把箭拔了。", "bird_help"], ["绕过去。", "@road"]]},
	"bird_help": {"say": [["", "它疼得啄了你一口，然后飞走了。"], ["", "走出三里地，头顶掉下来一样东西，正好落在你手里。"]], "hurt": 0.05, "gear": [4.5, 1], "to": "@road"},
}

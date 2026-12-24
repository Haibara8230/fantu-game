class_name Street
## What people in 青石镇 say in passing. Nobody has to stop for it. Conditions are those of Tale.

const SAYS := {
	"porter": [
		[{}, "让一让，让一让，借个光。"],
		[{}, "麻袋是空的？空的你来扛。"],
		[{"no": ["ch1_done"]}, "松林那头这两天没人敢走。"],
		[{"no": ["ch1_done"]}, "听说有人往山上下了战书。"],
		[{"flag": ["ch1_done"]}, "山道通了，一趟能多挣三个铜板。"]],
	"scholar": [
		[{}, "“孤舟蓑笠”……下一句是什么来着。"],
		[{}, "柳三娘家的酒，赊了二十一回。"],
		[{"no": ["ch1_done"]}, "十二年前那场火，县志上只写了一行。"],
		[{"flag": ["ch1_done"]}, "沈家的事，县志该重写了。"]],
	"basket": [
		[{}, "今天的菜新鲜，就是贵。"],
		[{}, "小石头，慢点跑！"],
		[{"no": ["ch1_done"]}, "天一黑就关门，谁敲也别开。"],
		[{"flag": ["ch1_done"]}, "昨晚总算没听见狼叫。"]],
	"kid": [
		[{}, "驾！驾！"],
		[{}, "它跑不过我！"],
		[{}, "你的剑能借我看看吗？就看一下。"],
		[{"flag": ["ch1_done"]}, "你就是打赢了的那个人！"]]}


static func says(who: String) -> Array:
	return SAYS.get(who, []).filter(func(q: Array) -> bool: return Tale.holds(q[0])).map(func(q: Array) -> String: return q[1])

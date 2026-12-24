class_name Lessons
## What a player has to be told once: which key does what, at the moment it is of use. Hud shows it, the doing of it ends it.
## The list of what has been learnt lies with the settings (Me.d.learnt), so a second story does not begin it all again.

const ALL := {
	"walk": [["W", "A", "S", "D"], "走动"],
	"pill": [["F"], "服一颗回春丹"],
	"dodge": [["空格"], "地上亮起红光，落下来之前闪开"],
	"array": [["R"], "剑意满了，放神通"],
	"slash": [["左键"], "出剑，朝着鼠标指的方向。按住不放，三剑相连"],
	"rain": [["Q"], "灵技，耗真气"],
	"cleave": [["右键"], "绝技，正面一大片"],
	"relic": [["E"], "祭出法宝"],
	"rise": [["T"], "修为满了，打坐突破"],
	"self": [["C"], "看一看新得的东西"],
	"talk": [["E"], "说话、查看、进出"],
}
const LASTS := 10.0         # seconds one of them stays when nobody does it
const PAUSE := 14.0         # and how long it then keeps quiet

static var off := false     # tests and pictures do without


## `st`: foes, near, qi, will, hp (0..1), pill, threat, sit, new (something not looked at). Returns "" when there is nothing to say.
static func now(st: Dictionary, learnt: Array) -> String:
	if off:
		return ""
	for id: String in ALL:
		if not id in learnt and fits(id, st, learnt):
			return id
	return ""


static func fits(id: String, st: Dictionary, learnt: Array) -> bool:
	var at_blows: bool = st.foes > 0
	match id:
		"walk": return true
		"talk": return st.near and not at_blows
		"pill": return at_blows and st.hp < 0.45 and st.pill > 0
		"dodge": return at_blows and st.threat
		"array": return at_blows and st.will >= 100.0
		"slash": return at_blows
		"rain": return at_blows and "slash" in learnt and st.qi >= 30.0
		"cleave": return at_blows and "rain" in learnt and st.qi >= 45.0
		"relic": return at_blows and st.get("relic", false) and "slash" in learnt
		"rise": return st.sit
		"self": return st.new and not at_blows
	return false

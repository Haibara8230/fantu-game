class_name Realm
## Stages of cultivation: what each asks for and what each gives.

const STAGES := ["炼气七层", "炼气八层", "炼气九层", "炼气圆满", "筑基初期", "筑基中期", "筑基后期", "筑基圆满", "金丹初期", "金丹中期", "金丹后期", "金丹圆满", "元婴初期", "元婴中期", "元婴后期", "元婴圆满", "化神初期", "化神中期", "化神后期", "化神圆满"]
const NEED := [65, 85, 110, 135, 160, 190, 220, 260, 300, 340, 390, 450, 520, 600, 690, 800, 920, 1050, 1190, 1350]     # 修为 to leave this stage


static func title(level: int) -> String:
	return STAGES[clampi(level, 0, STAGES.size() - 1)]


static func need(level: int) -> int:
	return NEED[clampi(level, 0, NEED.size() - 1)]


static func is_last(level: int) -> bool:
	return level >= STAGES.size() - 1


## A great step (炼气 to 筑基, 筑基 to 金丹, 金丹 to 元婴, 元婴 to 化神) gives more than a small one.
static func stats(level: int) -> Dictionary:
	var hp := 1500.0
	var atk := 165.0
	var guard := 18.0
	for i in clampi(level, 0, STAGES.size() - 1):
		var great := i == 3 or i == 7 or i == 11 or i == 15
		hp *= 1.22 if great else 1.07
		atk *= 1.20 if great else 1.06
		guard += 10.0 if great else 3.0
	return {"hp": roundf(hp), "atk": roundf(atk), "guard": guard, "qi": 100.0, "qi_regen": 5.0, "crit": 0.20, "crit_mul": 1.7}

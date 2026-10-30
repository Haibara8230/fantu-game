extends SceneTree
## Calibrates the batch 3 life rules (scripts/core/lives.gd, data population.json `lives`): newcomers'
## whole lives, by the far projection and by the near rules, and the share whose highest realm is each
## realm. The targets (docs/MCS_ROADMAP_20261028.md, 已定事项 11): 筑基 about 30%, 金丹 about 8%,
## 元婴 1–2%. Also the microseconds a projection and a near life take.
##
## Usage: godot --headless --path . --script res://tools/lives_calibrate.gd -- [lives=2000]
const Session = preload("res://scripts/core/session.gd")
const Population = preload("res://scripts/core/population.gd")
const Lives = preload("res://scripts/core/lives.gd")
# Before any day: every life here is a newcomer.
const NO_ORIGIN := -2147483647

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 2000
	var game := Session.new()
	game.new_game("校准", 3)
	var content = game.content
	var lives: Array = []
	for index: int in count:
		var seat := index % int(content.population_data.world_total)
		var first := Population.next_life(content, 1000 + index / 1200, seat, {}, true)
		first.death_old = int(first.death)
		var life := Population.next_life(content, 1000 + index / 1200, seat, first, true)
		life.death_old = int(life.death)
		lives.append([1000 + index / 1200, life])
	var result := {}
	for mode: String in ["far", "near"]:
		var peaks := [0, 0, 0, 0, 0]
		var ages := 0
		var causes := {}
		var started := Time.get_ticks_usec()
		for pair: Array in lives:
			var seed: int = pair[0]
			var life: Dictionary = pair[1].duplicate(true)
			var from := Lives.start(content, life, NO_ORIGIN)
			var peak := 0
			var death := 0
			var cause := "age"
			if mode == "far":
				var projection := Lives.project(content, seed, life, from, true, NO_ORIGIN)
				for segment: Dictionary in projection.segments:
					peak = maxi(peak, int(segment.realm))
				death = int(projection.death)
				cause = str(projection.cause)
			else:
				var state := Lives.taken_up(content, seed, life, from, int(from.day), [])
				Lives.settle(content, seed, life, state, 1 << 40, 1 << 30, true, NO_ORIGIN)
				peak = int(state.realm)
				death = Lives.near_death(content, seed, life, state, true, NO_ORIGIN)
				cause = str(state.cause) if int(state.died) >= 0 else "age"
			peaks[peak] += 1
			ages += (death - int(life.birth)) / 360
			causes[cause] = int(causes.get(cause, 0)) + 1
		var usec := Time.get_ticks_usec() - started
		result[mode] = {
			"peak_share": peaks.map(func(n: int) -> float: return snappedf(float(n) / lives.size(), 0.001)),
			"mean_age": ages / lives.size(), "causes": causes, "usec_per_life": snappedf(float(usec) / lives.size(), 0.1),
		}
	print("LIVES_CALIBRATE " + JSON.stringify({"lives": lives.size(), "result": result}))
	quit(0)

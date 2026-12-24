extends SceneTree
## A tireless player who clicks at random: the real interface, headless, saves kept in .tmp. Every button that
## can be seen may be clicked where it stands (what lies over it takes the click, as for a player), now and then
## a key instead; what was seldom tried is preferred. Prints each step, so that a script error in the log can be
## traced to it, and checks every so often that the journey can be saved and read back.
## Usage: godot --headless --path . --script res://tools/monkey.gd -- <seed> <seconds> [snapshot.json]
const SaveStore = preload("res://scripts/core/save_store.gd")
const Session = preload("res://scripts/core/session.gd")
const KEYS := [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_1, KEY_2, KEY_3, KEY_Q, KEY_F5]
# These leave the game or open a browser.
const NEVER := ["离开游戏", "退出", "来源", "许可", "作者"]
var main
var rng := RandomNumberGenerator.new()
var tried := {}
var covered := {}
var problems := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	rng.seed = int(args[0]) if args.size() > 0 else 1
	seed(rng.seed)
	var seconds := int(args[1]) if args.size() > 1 else 60
	root.size = Vector2i(1920, 1080)
	Engine.time_scale = 12.0
	main = load("res://scenes/main.tscn").instantiate()
	var home := "res://.tmp/monkey_%d" % rng.seed
	main.manual_store = SaveStore.new(home + "/manual")
	main.auto_store = SaveStore.new(home + "/auto")
	main.trial_store = SaveStore.new(home + "/trial")
	main.choice_store = SaveStore.new(home + "/choice")
	main.guide_path = home + "/guide.cfg"
	main.settings_path = home + "/settings.cfg"
	root.add_child(main)
	main.audio.settings_path = home + "/settings.cfg"
	await _frames(6)
	# Odd seeds play the opening, even ones skip it.
	main.intro_finished_once = true
	main.close_welcome()
	main._show_welcome()
	main.name_input.text = "试手"
	if main.skip_intro != null:
		main.skip_intro.button_pressed = rng.seed % 2 == 0
	main.begin()
	if args.size() > 2 and not main.session.restore(JSON.parse_string(FileAccess.get_file_as_string(args[2]))):
		print("PROBLEM: %s cannot be read" % args[2])
		quit(1)
		return
	main.render()
	await _frames(6)
	var idle := 0
	var step := -1
	var started_at := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started_at < seconds * 1000:
		step += 1
		var before := _state()
		var did := await _act(step)
		await _settle(step)
		idle = idle + 1 if _state() == before else 0
		if idle == 60:
			problems += 1
			print("STILL %d: nothing has changed for sixty tries (%s); buttons: %s" % [step, before.left(120), ", ".join(_buttons().map(func(button: BaseButton) -> String: return _name(button)))])
			for button: BaseButton in _buttons():
				var at: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
				var move := InputEventMouseMotion.new()
				move.position = at
				move.global_position = at
				root.push_input(move, true)
				await process_frame
				if is_instance_valid(button):
					print("   over %s at %s lies %s" % [_name(button), at, root.gui_get_hovered_control()])
			root.push_input(_key(KEY_ESCAPE))
			main.session.pending_event = {} if rng.randf() < 0.2 else main.session.pending_event
		if step % 8 == 7 and not main.session.player.is_empty() and main.started:
			var kept: Variant = JSON.parse_string(JSON.stringify(main.session.snapshot()))
			if not Session.new().restore(kept):
				problems += 1
				print("UNSAVED %d after %s" % [step, did])
				# Kept to look into: which part of it a save is refused for.
				FileAccess.open("res://.tmp/unsaved.json", FileAccess.WRITE).store_string(JSON.stringify(kept))
				var file := FileAccess.open("res://.tmp/monkey_%d/unsaved_%d.json" % [rng.seed, step], FileAccess.WRITE)
				file.store_string(JSON.stringify(kept))
				file.close()
	print("MONKEY %d: %d steps, %d kinds of button, %d problems; %s" % [rng.seed, step + 1, tried.size(), problems, _state()])
	quit(0)

func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame

## Waits for what is being shown to end; one that never does is a freeze.
func _settle(step: int) -> void:
	await _frames(4)
	var since := Time.get_ticks_msec()
	while main.presenting:
		await process_frame
		if Time.get_ticks_msec() - since > 15000:
			problems += 1
			print("FROZEN %d: %s" % [step, _state()])
			main.presenting = false
			break

func _state() -> String:
	var s = main.session
	if s.player.is_empty():
		return "-"
	return "%s/%s day%d %s 境%d.%d 修%d 石%d 血%d %s%s%s" % [main.view, main.place_view if "place_view" in main else "", int(s.world.day), s.player.location, int(s.player.realm), int(s.player.stage), int(s.player.xp), int(s.player.stones), int(s.player.hp), str(s.pending_event.get("id", "")), "|斗%d敌%d" % [int(s.battle.turn), int(s.battle.hp)] if not s.battle.is_empty() else "", "|step%d" % main.scene_step]

func _name(button: BaseButton) -> String:
	var words := str(button.text) if button is Button else ""
	if words.is_empty():
		words = button.tooltip_text.left(16)
	if words.is_empty():
		words = str(button.name)
	return words.replace("\n", " ").left(24)

func _buttons() -> Array:
	# A dialog in a window of its own takes every click until it is closed.
	for window: Node in root.find_children("*", "Window", true, false):
		if window is Window and window.visible and window.is_inside_tree():
			var inside: Array = window.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.is_visible_in_tree() and not button.disabled)
			if window is AcceptDialog:
				inside = window.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.is_visible_in_tree() and not button.disabled) + [window.get_ok_button()]
			if not inside.is_empty():
				return inside
	return root.find_children("*", "BaseButton", true, false).filter(func(button: BaseButton) -> bool:
		if button is LinkButton or not button.is_visible_in_tree() or button.disabled or button.size.x < 2.0 or button.is_queued_for_deletion():
			return false
		var words := _name(button)
		if NEVER.any(func(word: String) -> bool: return words.contains(word)) or words == "离开" and not main.started:
			return false
		return Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size)).has_point(button.get_global_rect().get_center()))

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event

func _act(step: int) -> String:
	var found := _buttons()
	var fighting: bool = not main.session.battle.is_empty()
	if found.is_empty() or rng.randf() < (0.75 if fighting else 0.06):
		var code: Key = KEYS[rng.randi() % KEYS.size()]
		if fighting and rng.randf() < 0.85:
			code = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_SPACE, KEY_SPACE, KEY_ESCAPE, KEY_ESCAPE][rng.randi() % 9]
		print("%d KEY %s | %s" % [step, OS.get_keycode_string(code), _state()])
		root.push_input(_key(code))
		var up := _key(code)
		up.pressed = false
		root.push_input(up)
		return "key"
	var weights: Array[float] = []
	var total := 0.0
	for button: BaseButton in found:
		var weight := 1.0 / (1.0 + float(tried.get(_name(button), 0)))
		if _name(button) in ["新旅程", "读取 F9"]:
			weight *= 0.1
		weights.append(weight)
		total += weight
	var pick := rng.randf() * total
	var chosen: BaseButton = found[-1]
	for index: int in found.size():
		pick -= weights[index]
		if pick <= 0.0:
			chosen = found[index]
			break
	var words := _name(chosen)
	tried[words] = int(tried.get(words, 0)) + 1
	# What lies below the edge of a scroll is brought up first, as with the wheel.
	var above := chosen.get_parent()
	while above != null:
		if above is ScrollContainer:
			above.ensure_control_visible(chosen)
			await _frames(3)
			if not is_instance_valid(chosen):
				return "gone"
			break
		above = above.get_parent()
	if not is_instance_valid(chosen):
		return "gone"
	if chosen.get_window() != root:
		print("%d DIALOG %s | %s" % [step, words, _state()])
		chosen.pressed.emit()
		return words
	var at: Vector2 = chosen.get_global_transform_with_canvas() * (chosen.size * 0.5)
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame
	# Something lies over it: a player could not click it either.
	var under: Control = root.gui_get_hovered_control()
	if not is_instance_valid(chosen) or under == null or under != chosen and not chosen.is_ancestor_of(under):
		if is_instance_valid(chosen) and under != null:
			var over := "%s under %s of %s (%s)" % [words, under.get_class(), str(under.get_path()).get_slice("/", 4) if under.get_path().get_name_count() > 4 else "-", main.current_screen()]
			if not covered.has(over):
				covered[over] = true
				print("COVERED %d: %s at %s" % [step, over, at])
		return await _act(step) if rng.randf() < 0.97 else "covered"
	print("%d CLICK %s | %s" % [step, words, _state()])
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await process_frame
	return words

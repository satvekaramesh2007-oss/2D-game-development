extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	await _test_main_arena()
	await _test_level_1_progression()
	await _test_level_2_progression_and_adaptation()
	await _test_level_2_defeat_and_retry()

	if failures.is_empty():
		print("Gameplay integration tests passed.")
		quit()
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _test_main_arena() -> void:
	var arena = await _open_scene("res://scenes/main.tscn")
	if arena == null:
		return

	var player = arena.get_node("Player")
	var enemy = arena.get_node("Pursuer")
	player.global_position = enemy.global_position + Vector2(100.0, 0.0)
	await _wait_physics_frames(3)
	_check(enemy.target == player, "Main arena: pursuer did not detect the player.")
	var health_before_contact: int = player.health
	player.global_position = enemy.global_position
	await _wait_physics_frames(3)
	_check(player.health < health_before_contact, "Main arena: enemy contact did not damage the player.")
	_check(
		arena.get_node("HUD/Health").text.contains("HP: %d" % player.health),
		"Main arena: health HUD did not update after contact damage."
	)
	enemy.set_physics_process(false)

	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	await _wait_physics_frames(12)
	Input.action_release("move_right")
	_check(player.global_position.x > start_x, "Main arena: movement input did not move the player.")

	var dash_events := {"count": 0}
	player.dash_started.connect(func(): dash_events["count"] += 1)
	player.call("_start_dash", Vector2.RIGHT)
	_check(dash_events["count"] == 1, "Main arena: dash input did not emit dash_started.")

	player.velocity = Vector2.ZERO
	player.dash_remaining = 0.0
	player.global_position = enemy.global_position + Vector2(45.0, 0.0)
	await _wait_physics_frames(160)
	_check(player.charge_progress >= 1.0, "Main arena: nearby enemy did not fully charge the pulse.")
	_check(
		arena.get_node("HUD/Charge").text.contains("READY"),
		"Main arena: charge HUD did not show a ready pulse."
	)

	var enemy_exited := {"value": false}
	enemy.tree_exiting.connect(func(): enemy_exited["value"] = true)
	player.call("_start_pulse")
	await _wait_physics_frames(30)
	_check(enemy_exited["value"], "Main arena: charged pulse did not defeat the nearby pursuer.")
	_check(
		arena.get_node("HUD/Combat").text.contains("CHARGED PULSE"),
		"Main arena: combat HUD did not report the charged hit."
	)

	arena.get_node("HUD/Level2Button").pressed.emit()
	await _wait_for_scene("Level2")
	_check(current_scene != null and current_scene.name == "Level2", "Main menu: Level 2 button did not open the gauntlet.")

	current_scene.get_node("HUD/TutorialButton").pressed.emit()
	await _wait_for_scene("Main")
	_check(current_scene != null and current_scene.name == "Main", "Level 2: main arena button did not return to the arena.")

	current_scene.get_node("HUD/TutorialButton").pressed.emit()
	await _wait_for_scene("Level1")
	_check(current_scene != null and current_scene.name == "Level1", "Main arena: tutorial button did not open Level 1.")

	current_scene.get_node("HUD/Arena").pressed.emit()
	await _wait_for_scene("Main")
	_check(current_scene != null and current_scene.name == "Main", "Level 1: return-to-arena button did not return to the arena.")


func _test_level_1_progression() -> void:
	var level = await _open_scene("res://scenes/level_1.tscn")
	if level == null:
		return

	var player = level.get_node("Player")
	player.global_position.x += 110.0
	await process_frame
	_check(level.tutorial_step == 1, "Level 1: movement did not unlock the dash objective.")

	player.call("_start_dash", Vector2.RIGHT)
	_check(level.tutorial_step == 2, "Level 1: dash did not unlock the approach objective.")

	var scout = level.get_node_or_null("Scout")
	_check(scout != null, "Level 1: scout did not spawn after movement.")
	if scout == null:
		return

	player.global_position = scout.global_position + Vector2(-50.0, 0.0)
	await _wait_physics_frames(3)
	_check(level.tutorial_step == 3, "Level 1: enemy proximity did not unlock charging.")
	await _wait_until_charged(player)
	_check(level.tutorial_step == 4, "Level 1: full charge did not unlock the charged attack.")

	player.call("_start_pulse")
	await _wait_physics_frames(30)
	_check(level.tutorial_step == 5, "Level 1: charged hit did not unlock the scout defeat objective.")
	_check(
		level.get_node("HUD/TutorialPanel/Tutorial").text.contains("PROGRESS: 5 / 7"),
		"Level 1: HUD did not report progress after the attack objective."
	)
	_check(scout.get("health") == 1, "Level 1: first charged attack did not damage the scout as expected.")
	await _wait_until_charged(player)
	player.call("_start_pulse")
	await _wait_physics_frames(30)
	_check(level.tutorial_step == 6, "Level 1: scout defeat did not unlock the sentry objective.")
	_check(
		level.get_node("HUD/TutorialPanel/Tutorial").text.contains("PROGRESS: 6 / 7"),
		"Level 1: HUD did not report progress after defeating the scout."
	)

	var sentry = level.get_node_or_null("Sentry")
	_check(sentry != null, "Level 1: sentry did not spawn after scout defeat.")
	if sentry == null:
		return

	player.global_position = sentry.global_position + Vector2(-50.0, 0.0)
	player.velocity = Vector2.ZERO
	player.dash_remaining = 0.0
	await _wait_physics_frames(3)
	await _wait_until_charged(player)
	player.call("_start_pulse")
	await _wait_physics_frames(30)
	_check(level.tutorial_step == 7, "Level 1: sentry defeat did not complete the tutorial.")
	_check(level.get_node("HUD/CompletionPanel").visible, "Level 1: completion panel was not displayed.")
	_check(
		level.get_node("HUD/TutorialPanel/Tutorial").text.contains("PROGRESS: 7 / 7"),
		"Level 1: HUD did not report all tutorial objectives complete."
	)

	level.get_node("HUD/CompletionPanel/Content/Buttons/NextLevel").pressed.emit()
	await _wait_for_scene("Level2")
	_check(current_scene != null and current_scene.name == "Level2", "Level 1: continue button did not open Level 2.")

	level = await _open_scene("res://scenes/level_1.tscn")
	if level == null:
		return
	level.call("_set_tutorial_step", 7)
	level.get_node("HUD/CompletionPanel/Content/Buttons/ReturnToArena").pressed.emit()
	await _wait_for_scene("Main")
	_check(current_scene != null and current_scene.name == "Main", "Level 1: completion return button did not open the main arena.")


func _test_level_2_progression_and_adaptation() -> void:
	var level = await _open_scene("res://scenes/level_2.tscn")
	if level == null:
		return

	var player = level.get_node("Player")
	var director = level.get_node("HazardDirector")
	var west_hazard = level.get_node("HazardWest")
	var patroller = level.get_node("Patroller")
	var patrol_start_x: float = patroller.global_position.x
	await _wait_physics_frames(4)
	_check(
		patroller.target == null and patroller.global_position.x != patrol_start_x,
		"Level 2: patroller did not patrol while the player was outside detection range."
	)

	west_hazard.call("configure_pattern", 0.2, 0.2, 0.2, 0.0)
	await _wait_physics_frames(2)
	_check(west_hazard.get_node("Indicator").text.ends_with("WARNING"), "Level 2: hazard warning phase did not begin on schedule.")
	await _wait_physics_frames(14)
	_check(west_hazard.get_node("Indicator").text.ends_with("ACTIVE"), "Level 2: hazard active phase did not begin on schedule.")
	await _wait_physics_frames(14)
	_check(west_hazard.get_node("Indicator").text.ends_with("SAFE"), "Level 2: hazard safe phase did not begin on schedule.")

	var encounter_count: int = director.hazard_encounters
	var hazard_hit_count: int = director.hazard_hits
	player.global_position = west_hazard.global_position
	await _wait_physics_frames(3)
	west_hazard.call("_set_state", 1)
	_check(director.hazard_encounters > encounter_count, "Level 2: entering a hazard was not tracked.")
	_check(director.hazard_hits > hazard_hit_count, "Level 2: active hazard damage was not tracked.")
	_check(director.performance_status.text.contains("hits"), "Level 2: hazard performance feedback is missing.")
	west_hazard.call("_set_state", 2)
	_check(west_hazard.get_node("Indicator").text.ends_with("SAFE"), "Level 2: safe hazard state was not displayed.")

	var first_enemy = level.get_node("Pursuer")
	first_enemy.call("take_damage", 10)
	await _wait_physics_frames(2)
	_check(director.defeated_enemies == 1, "Level 2: first enemy defeat was not tracked.")
	_check(director.objective_status.text.contains("1 / 2"), "Level 2: objective progress HUD did not update.")
	_check(director.hazard_status.text.ends_with("STEADY"), "Level 2: enemy progression did not advance hazard difficulty.")

	player.health = player.max_health
	director.set("_checkpoint_elapsed", 18.0)
	director.set("_damage_events_since_checkpoint", 0)
	director.set("_hazard_hits_since_checkpoint", 0)
	director.call("_evaluate_player_performance")
	_check(director.hazard_status.text.ends_with("PRESSURE"), "Level 2: strong performance did not increase difficulty.")

	player.health = 2
	director.set("_checkpoint_elapsed", 18.0)
	director.set("_damage_events_since_checkpoint", 3)
	director.set("_hazard_hits_since_checkpoint", 2)
	director.call("_evaluate_player_performance")
	_check(director.hazard_status.text.ends_with("STEADY"), "Level 2: repeated damage did not ease difficulty.")

	var second_enemy = patroller
	second_enemy.call("take_damage", 10)
	await _wait_physics_frames(2)
	_check(level.get_node("HUD/CompletionPanel").visible, "Level 2: defeating both enemies did not show completion.")
	_check(level.get_node("HUD/CompletionPanel/Content/Title").text == "LEVEL 2 COMPLETE!", "Level 2: victory message is incorrect.")
	_check(not west_hazard.monitoring, "Level 2: hazards remained active behind the completion panel.")

	level.get_node("HUD/CompletionPanel/Content/Buttons/MainMenu").pressed.emit()
	await _wait_for_scene("Main")
	_check(current_scene != null and current_scene.name == "Main", "Level 2: main arena button did not return to the menu.")


func _test_level_2_defeat_and_retry() -> void:
	var level = await _open_scene("res://scenes/level_2.tscn")
	if level == null:
		return

	level.get_node("Player").call("take_damage", 10)
	await process_frame
	_check(level.get_node("HUD/CompletionPanel").visible, "Level 2: player defeat did not show the retry panel.")
	_check(level.get_node("HUD/CompletionPanel/Content/Title").text == "PULSE WARRIOR DOWN", "Level 2: defeat message is incorrect.")

	level.get_node("HUD/CompletionPanel/Content/Buttons/Replay").pressed.emit()
	await _wait_for_scene("Level2")
	_check(current_scene != null and current_scene.name == "Level2", "Level 2: replay button did not restart the gauntlet.")


func _open_scene(scene_path: String):
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
		await process_frame

	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		_check(false, "Could not load scene: %s" % scene_path)
		return null

	var scene = packed_scene.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame
	return scene


func _wait_until_charged(player: Node) -> void:
	for _frame in range(180):
		if player.charge_progress >= 1.0:
			return
		await physics_frame


func _wait_physics_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await physics_frame


func _wait_for_scene(scene_name: String) -> void:
	for _frame in range(30):
		if current_scene != null and current_scene.name == scene_name:
			return
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

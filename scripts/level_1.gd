extends Node2D

enum TutorialStep { MOVE, DASH, APPROACH, CHARGE, ATTACK, SCOUT, FOLLOWUP, COMPLETE, FAILED }

const OBJECTIVE_COUNT := 7
const MOVEMENT_DISTANCE := 100.0

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

@onready var player: PulseWarrior = $Player
@onready var health_label: Label = $HUD/Health
@onready var charge_label: Label = $HUD/Charge
@onready var tutorial_label: Label = $HUD/TutorialPanel/Tutorial
@onready var combat_label: Label = $HUD/Combat
@onready var retry_button: Button = $HUD/Retry
@onready var arena_button: Button = $HUD/Arena
@onready var completion_panel: PanelContainer = $HUD/CompletionPanel
@onready var next_level_button: Button = $HUD/CompletionPanel/Content/Buttons/NextLevel
@onready var completion_arena_button: Button = $HUD/CompletionPanel/Content/Buttons/ReturnToArena

var tutorial_step := TutorialStep.MOVE
var completed_objective_count := 0
var player_start_position: Vector2
var scout: CharacterBody2D
var sentry: CharacterBody2D
var scout_defeated := false
var sentry_defeated := false
var sentry_spawned := false


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.attack_charge_changed.connect(_on_player_attack_charge_changed)
	player.dash_started.connect(_on_player_dash_started)
	player.attack_started.connect(_on_player_attack_started)
	player.attack_resolved.connect(_on_attack_resolved)
	player.died.connect(_on_player_died)
	retry_button.pressed.connect(_on_retry_pressed)
	arena_button.pressed.connect(_on_arena_pressed)

	_on_player_health_changed(player.health, player.max_health)
	_on_player_attack_charge_changed(player.charge_progress, player.is_nearby_enemy)
	player_start_position = player.global_position
	_set_tutorial_step(TutorialStep.MOVE)
	completion_panel.visible = false
	next_level_button.pressed.connect(_on_next_level_pressed)
	completion_arena_button.pressed.connect(_on_arena_pressed)


func _process(_delta: float) -> void:
	if tutorial_step == TutorialStep.MOVE and player.global_position.distance_to(player_start_position) >= MOVEMENT_DISTANCE:
		scout = _spawn_enemy("Scout", Vector2(560.0, 360.0), "Pursuer", 3, 120.0, 170.0)
		_set_tutorial_step(TutorialStep.DASH)
	elif tutorial_step == TutorialStep.CHARGE and player.charge_progress >= 1.0:
		_set_tutorial_step(TutorialStep.ATTACK)


func _spawn_enemy(
	enemy_name: String,
	spawn_position: Vector2,
	movement_style: String,
	enemy_health: int,
	enemy_speed: float,
	patrol_distance: float
) -> CharacterBody2D:
	var enemy := ENEMY_SCENE.instantiate() as CharacterBody2D
	enemy.name = enemy_name
	enemy.position = spawn_position
	enemy.set("movement_style", movement_style)
	enemy.set("max_health", enemy_health)
	enemy.set("speed", enemy_speed)
	enemy.set("patrol_distance", patrol_distance)
	enemy.set("contact_cooldown", 1.5)
	add_child.call_deferred(enemy)
	return enemy


func _set_tutorial_step(step: int) -> void:
	tutorial_step = step as TutorialStep
	if step != TutorialStep.FAILED:
		completed_objective_count = maxi(completed_objective_count, mini(step, OBJECTIVE_COUNT))
	var instruction := ""
	match tutorial_step:
		TutorialStep.MOVE:
			instruction = "OBJECTIVE 1 / %d  MOVE   Use WASD to move around the arena." % OBJECTIVE_COUNT
		TutorialStep.DASH:
			instruction = "OBJECTIVE 2 / %d  DASH   Press SPACE to dash toward the dangerous scout." % OBJECTIVE_COUNT
		TutorialStep.APPROACH:
			instruction = "OBJECTIVE 3 / %d  APPROACH   Move close to the dangerous scout." % OBJECTIVE_COUNT
		TutorialStep.CHARGE:
			instruction = "OBJECTIVE 4 / %d  CHARGE   Stay within 180 pixels until the pulse is fully charged." % OBJECTIVE_COUNT
		TutorialStep.ATTACK:
			instruction = "OBJECTIVE 5 / %d  ATTACK   Get within pulse range and press J to release your charged pulse." % OBJECTIVE_COUNT
		TutorialStep.SCOUT:
			instruction = "OBJECTIVE 6 / %d  DEFEAT THE SCOUT   Keep close and release charged pulses with J." % OBJECTIVE_COUNT
		TutorialStep.FOLLOWUP:
			instruction = "OBJECTIVE 7 / %d  SENTRY   Approach, charge nearby, then press J until it is defeated." % OBJECTIVE_COUNT
		TutorialStep.COMPLETE:
			instruction = "LEVEL 1 COMPLETE!   You finished every movement and combat objective."
			completion_panel.visible = true
			retry_button.visible = false
			arena_button.visible = false
		TutorialStep.FAILED:
			instruction = "PULSE WARRIOR DOWN   Retry the tutorial or return to the arena."
			retry_button.visible = true
			completion_panel.visible = false

	tutorial_label.text = "PROGRESS: %d / %d OBJECTIVES COMPLETE\n%s" % [
		completed_objective_count,
		OBJECTIVE_COUNT,
		instruction
	]


func _on_player_health_changed(current_health: int, maximum_health: int) -> void:
	health_label.text = "PULSE WARRIOR  |  HP: %d / %d" % [current_health, maximum_health]


func _on_player_attack_charge_changed(progress: float, enemy_nearby: bool) -> void:
	var percent := roundi(progress * 100.0)
	if progress >= 1.0:
		charge_label.text = "PULSE CHARGE: READY  |  GOLD = DOUBLE DAMAGE"
	elif enemy_nearby:
		charge_label.text = "ENEMY IN RANGE  |  PULSE CHARGE: %d%%" % percent
	else:
		charge_label.text = "PULSE CHARGE: %d%%  |  Stay near an enemy" % percent

	if tutorial_step == TutorialStep.APPROACH and enemy_nearby:
		_set_tutorial_step(TutorialStep.CHARGE)

	if tutorial_step == TutorialStep.CHARGE and progress >= 1.0:
		_set_tutorial_step(TutorialStep.ATTACK)


func _on_player_dash_started() -> void:
	if tutorial_step == TutorialStep.DASH:
		_set_tutorial_step(TutorialStep.APPROACH)


func _on_player_attack_started(charged: bool) -> void:
	if tutorial_step != TutorialStep.ATTACK:
		return

	if charged:
		combat_label.text = "Charged pulse released. It must hit an enemy to complete this objective."
	else:
		combat_label.text = "Charge your pulse near an enemy before using J for this objective."


func _on_attack_resolved(target: Node2D, damage: int, charged: bool) -> void:
	var attack_type := "CHARGED PULSE" if charged else "PULSE"
	combat_label.text = "%s hit %s for %d damage" % [attack_type, target.name, damage]

	if tutorial_step == TutorialStep.ATTACK and charged:
		if scout_defeated:
			_advance_to_sentry_objective()
		else:
			_set_tutorial_step(TutorialStep.SCOUT)

	if target == scout and target.is_queued_for_deletion():
		scout_defeated = true
		if not sentry_spawned:
			sentry = _spawn_enemy("Sentry", Vector2(1010.0, 360.0), "Patroller", 2, 95.0, 130.0)
			sentry.set("patrol_direction", -1.0)
			sentry_spawned = true
		if tutorial_step == TutorialStep.SCOUT:
			_advance_to_sentry_objective()
	elif target == scout and tutorial_step == TutorialStep.SCOUT:
		tutorial_label.text = "PROGRESS: %d / %d OBJECTIVES COMPLETE\nOBJECTIVE 6 / %d  Scout hit for %d. Stay close, recharge, and attack with J." % [
			completed_objective_count,
			OBJECTIVE_COUNT,
			OBJECTIVE_COUNT,
			damage,
		]
	elif target == sentry and target.is_queued_for_deletion():
		sentry_defeated = true
		if tutorial_step == TutorialStep.FOLLOWUP:
			_set_tutorial_step(TutorialStep.COMPLETE)


func _advance_to_sentry_objective() -> void:
	if sentry_defeated:
		_set_tutorial_step(TutorialStep.COMPLETE)
	else:
		_set_tutorial_step(TutorialStep.FOLLOWUP)


func _on_player_died() -> void:
	_set_tutorial_step(TutorialStep.FAILED)


func _on_retry_pressed() -> void:
	var error := get_tree().reload_current_scene()
	if error != OK:
		push_error("Could not restart Level 1 (error %d)." % error)


func _on_arena_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		push_error("Could not return to the main arena (error %d)." % error)


func _on_next_level_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/level_2.tscn")
	if error != OK:
		push_error("Could not load Level 2 (error %d)." % error)

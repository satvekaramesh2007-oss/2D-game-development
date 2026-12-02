extends Node2D

enum TutorialStep { MOVE, DASH, CHARGE, STRIKE, FOLLOWUP, COMPLETE, FAILED }

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy.tscn")

@onready var player: PulseWarrior = $Player
@onready var health_label: Label = $HUD/Health
@onready var charge_label: Label = $HUD/Charge
@onready var tutorial_label: Label = $HUD/TutorialPanel/Tutorial
@onready var combat_label: Label = $HUD/Combat
@onready var retry_button: Button = $HUD/Retry
@onready var arena_button: Button = $HUD/Arena

var tutorial_step := TutorialStep.MOVE
var scout: CharacterBody2D
var sentry: CharacterBody2D


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.attack_charge_changed.connect(_on_player_attack_charge_changed)
	player.dash_started.connect(_on_player_dash_started)
	player.attack_resolved.connect(_on_attack_resolved)
	player.died.connect(_on_player_died)
	retry_button.pressed.connect(_on_retry_pressed)
	arena_button.pressed.connect(_on_arena_pressed)

	_on_player_health_changed(player.health, player.max_health)
	_on_player_attack_charge_changed(player.charge_progress, player.is_nearby_enemy)
	_set_tutorial_step(TutorialStep.MOVE)

	scout = _spawn_enemy("Scout", Vector2(560.0, 360.0), "Pursuer", 2, 120.0, 170.0)


func _process(_delta: float) -> void:
	if tutorial_step == TutorialStep.MOVE and player.global_position.x >= 270.0:
		_set_tutorial_step(TutorialStep.DASH)
	elif tutorial_step == TutorialStep.CHARGE and player.charge_progress >= 1.0:
		_set_tutorial_step(TutorialStep.STRIKE)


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
	add_child(enemy)
	return enemy


func _set_tutorial_step(step: int) -> void:
	tutorial_step = step
	match tutorial_step:
		TutorialStep.MOVE:
			tutorial_label.text = "1 / 4  MOVEMENT   Use WASD to move right and approach the scout."
		TutorialStep.DASH:
			tutorial_label.text = "2 / 4  DASH   Press SPACE to dash closer to the dangerous scout."
		TutorialStep.CHARGE:
			tutorial_label.text = "3 / 4  CHARGE   Approach the scout and stay within 180 pixels. Dashing pauses charge."
		TutorialStep.STRIKE:
			tutorial_label.text = "4 / 4  ATTACK   Keep charge full, get within pulse range, then press J to release it."
		TutorialStep.FOLLOWUP:
			tutorial_label.text = "SCOUT DEFEATED   Approach the sentry, charge nearby, and press J to attack."
		TutorialStep.COMPLETE:
			tutorial_label.text = "TUTORIAL COMPLETE   You can keep practicing or return to the arena."
			retry_button.visible = true
		TutorialStep.FAILED:
			tutorial_label.text = "PULSE WARRIOR DOWN   Retry the tutorial or return to the arena."
			retry_button.visible = true


func _on_player_health_changed(current_health: int, maximum_health: int) -> void:
	health_label.text = "PULSE WARRIOR  |  HP: %d / %d" % [current_health, maximum_health]


func _on_player_attack_charge_changed(progress: float, enemy_nearby: bool) -> void:
	var percent := roundi(progress * 100.0)
	if tutorial_step == TutorialStep.STRIKE and progress < 1.0:
		if enemy_nearby:
			charge_label.text = "CHARGE: %d%%  |  Get close before releasing J" % percent
		else:
			charge_label.text = "CHARGE: %d%%  |  Stay near an enemy" % percent
	elif progress >= 1.0:
		charge_label.text = "PULSE CHARGE: READY  |  GOLD = DOUBLE DAMAGE"
	elif enemy_nearby:
		charge_label.text = "PULSE CHARGE: %d%%" % percent
	else:
		charge_label.text = "PULSE CHARGE: %d%%  |  Stay near an enemy" % percent

	if tutorial_step == TutorialStep.CHARGE and progress >= 1.0:
		_set_tutorial_step(TutorialStep.STRIKE)


func _on_player_dash_started() -> void:
	if tutorial_step == TutorialStep.DASH:
		_set_tutorial_step(TutorialStep.CHARGE)


func _on_attack_resolved(target: Node2D, damage: int, charged: bool) -> void:
	var attack_type := "CHARGED PULSE" if charged else "PULSE"
	combat_label.text = "%s hit %s for %d damage" % [attack_type, target.name, damage]

	if tutorial_step == TutorialStep.STRIKE and target == scout:
		if charged:
			sentry = _spawn_enemy("Sentry", Vector2(1010.0, 360.0), "Patroller", 3, 95.0, 130.0)
			_set_tutorial_step(TutorialStep.FOLLOWUP)
		else:
			tutorial_label.text = "The scout is still standing. Charge near it, then use a charged J pulse."
	elif tutorial_step == TutorialStep.FOLLOWUP and target == sentry and target.is_queued_for_deletion():
		_set_tutorial_step(TutorialStep.COMPLETE)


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

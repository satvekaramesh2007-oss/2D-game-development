extends Node

signal progress_changed(defeated: int, total: int)

const ENEMY_COUNT := 2
const PERFORMANCE_CHECKPOINT := 18.0

@onready var hazard_status: Label = $"../HUD/HazardStatus"
@onready var objective_status: Label = $"../HUD/ObjectiveStatus"
@onready var performance_status: Label = $"../HUD/PerformanceStatus"
@onready var player: PulseWarrior = $"../Player"
@onready var hazards: Array[Node] = [
	$"../HazardWest",
	$"../HazardCore",
	$"../HazardEast",
]
@onready var enemies: Array[Node] = [
	$"../Pursuer",
	$"../Patroller",
]

var defeated_enemies := 0
var _configured_stage := -1
var _adaptive_adjustment := 0
var _checkpoint_elapsed := 0.0
var _damage_events_since_checkpoint := 0
var _hazard_hits_since_checkpoint := 0
var _last_health := 0
var hazard_encounters := 0
var active_hazard_encounters := 0
var hazard_hits := 0


func _ready() -> void:
	for enemy in enemies:
		enemy.tree_exiting.connect(_on_enemy_tree_exiting.bind(enemy))
	for hazard in hazards:
		hazard.connect("player_encountered", _on_hazard_encountered)
		hazard.connect("player_damaged", _on_hazard_damaged)
	_last_health = player.health
	player.health_changed.connect(_on_player_health_changed)
	_update_progress_feedback()
	_apply_adaptive_difficulty()


func _process(delta: float) -> void:
	_checkpoint_elapsed += delta
	if _checkpoint_elapsed >= PERFORMANCE_CHECKPOINT:
		_evaluate_player_performance()


func _on_enemy_tree_exiting(enemy: Node) -> void:
	if not enemy.is_queued_for_deletion():
		return

	defeated_enemies = mini(defeated_enemies + 1, ENEMY_COUNT)
	progress_changed.emit(defeated_enemies, ENEMY_COUNT)
	_update_progress_feedback()
	_evaluate_player_performance()


func _on_hazard_encountered(_pattern: String, was_active: bool) -> void:
	hazard_encounters += 1
	if was_active:
		active_hazard_encounters += 1
	_update_progress_feedback()


func _on_hazard_damaged(_pattern: String) -> void:
	hazard_hits += 1
	_hazard_hits_since_checkpoint += 1
	_update_progress_feedback()


func _on_player_health_changed(current_health: int, _maximum_health: int) -> void:
	if current_health < _last_health:
		_damage_events_since_checkpoint += 1
	_last_health = current_health


func _evaluate_player_performance() -> void:
	if _checkpoint_elapsed < PERFORMANCE_CHECKPOINT and defeated_enemies == 0:
		return

	var checkpoint_due := _checkpoint_elapsed >= PERFORMANCE_CHECKPOINT
	var health_ratio := float(player.health) / float(maxi(player.max_health, 1))
	if (
		checkpoint_due
		and health_ratio >= 0.8
		and _damage_events_since_checkpoint <= 1
		and _hazard_hits_since_checkpoint == 0
	):
		_adaptive_adjustment = mini(_adaptive_adjustment + 1, 1)
	elif (
		health_ratio <= 0.4
		or _damage_events_since_checkpoint >= 3
		or _hazard_hits_since_checkpoint >= 2
	):
		_adaptive_adjustment = maxi(_adaptive_adjustment - 1, -1)

	_checkpoint_elapsed = 0.0
	_damage_events_since_checkpoint = 0
	_hazard_hits_since_checkpoint = 0
	_apply_adaptive_difficulty()


func _apply_adaptive_difficulty() -> void:
	var target_stage := clampi(defeated_enemies + _adaptive_adjustment, 0, 2)
	var stage := target_stage
	if _configured_stage >= 0:
		stage = clampi(target_stage, maxi(_configured_stage - 1, 0), mini(_configured_stage + 1, 2))

	var warning_duration: float
	var active_duration: float
	var safe_duration: float
	var start_delays: Array[float]

	match stage:
		0:
			warning_duration = 1.6
			active_duration = 0.6
			safe_duration = 4.5
			start_delays = [0.0, 2.4, 4.8]
		1:
			warning_duration = 1.4
			active_duration = 0.8
			safe_duration = 4.0
			start_delays = [0.0, 2.0, 4.0]
		2:
			warning_duration = 1.1
			active_duration = 1.4
			safe_duration = 1.9
			start_delays = [0.0, 0.9, 1.8]
		_:
			warning_duration = 1.1
			active_duration = 1.4
			safe_duration = 1.9
			start_delays = [0.0, 0.9, 1.8]

	if stage != _configured_stage:
		_configured_stage = stage
		for index in range(hazards.size()):
			hazards[index].call(
				"configure_pattern",
				warning_duration,
				active_duration,
				safe_duration,
				start_delays[index]
			)

	var difficulty_label := "CALM" if stage == 0 else ("STEADY" if stage == 1 else "PRESSURE")
	hazard_status.text = "HAZARD DIFFICULTY: %s" % [
		difficulty_label,
	]


func _update_progress_feedback() -> void:
	objective_status.text = "OBJECTIVE: DEFEAT BOTH ENEMIES  |  %d / %d" % [
		defeated_enemies,
		ENEMY_COUNT,
	]
	performance_status.text = "HAZARD TRACKING: %d encounters  |  %d active  |  %d hits" % [
		hazard_encounters,
		active_hazard_encounters,
		hazard_hits,
	]

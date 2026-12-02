extends Node

const ENEMY_COUNT := 2

@onready var hazard_status: Label = $"../HUD/HazardStatus"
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


func _ready() -> void:
	for enemy in enemies:
		enemy.tree_exiting.connect(_on_enemy_tree_exiting.bind(enemy))
	_configure_stage(0)


func _on_enemy_tree_exiting(enemy: Node) -> void:
	if not enemy.is_queued_for_deletion():
		return

	defeated_enemies = mini(defeated_enemies + 1, ENEMY_COUNT)
	_configure_stage(defeated_enemies)


func _configure_stage(stage: int) -> void:
	if stage == _configured_stage:
		return
	_configured_stage = stage

	var warning_duration: float
	var active_duration: float
	var safe_duration: float
	var start_delays: Array[float]
	var status_text: String

	match stage:
		0:
			warning_duration = 1.4
			active_duration = 0.8
			safe_duration = 4.0
			start_delays = [0.0, 2.0, 4.0]
			status_text = "HAZARDS  |  Staggered waves. Defeat enemies to escalate."
		1:
			warning_duration = 1.3
			active_duration = 1.0
			safe_duration = 3.1
			start_delays = [0.0, 1.8, 3.6]
			status_text = "HAZARD SURGE  |  Faster waves. %d / %d enemies defeated." % [
				defeated_enemies,
				ENEMY_COUNT,
			]
		_:
			warning_duration = 1.1
			active_duration = 1.4
			safe_duration = 1.9
			start_delays = [0.0, 0.9, 1.8]
			status_text = "HAZARD OVERLAP  |  Waves overlap. %d / %d enemies defeated." % [
				defeated_enemies,
				ENEMY_COUNT,
			]

	for index in range(hazards.size()):
		hazards[index].call(
			"configure_pattern",
			warning_duration,
			active_duration,
			safe_duration,
			start_delays[index]
		)

	hazard_status.text = status_text

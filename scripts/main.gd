extends Node2D

@onready var player: PulseWarrior = $Player
@onready var health_label: Label = $HUD/Health


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	_on_player_health_changed(player.health, player.max_health)


func _on_player_health_changed(current_health: int, maximum_health: int) -> void:
	health_label.text = "PULSE WARRIOR  |  HP: %d / %d" % [current_health, maximum_health]


func _on_player_died() -> void:
	health_label.text = "PULSE WARRIOR DOWN"

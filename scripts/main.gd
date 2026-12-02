extends Node2D

@onready var player: PulseWarrior = $Player
@onready var health_label: Label = $HUD/Health
@onready var charge_label: Label = $HUD/Charge
@onready var combat_label: Label = $HUD/Combat
@onready var tutorial_button: Button = $HUD/TutorialButton


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.attack_charge_changed.connect(_on_player_attack_charge_changed)
	player.attack_resolved.connect(_on_attack_resolved)
	player.died.connect(_on_player_died)
	tutorial_button.pressed.connect(_on_tutorial_button_pressed)
	_on_player_health_changed(player.health, player.max_health)
	_on_player_attack_charge_changed(player.charge_progress, player.is_nearby_enemy)


func _on_player_health_changed(current_health: int, maximum_health: int) -> void:
	health_label.text = "PULSE WARRIOR  |  HP: %d / %d" % [current_health, maximum_health]


func _on_player_attack_charge_changed(progress: float, enemy_nearby: bool) -> void:
	var percent := roundi(progress * 100.0)
	if progress >= 1.0:
		charge_label.text = "PULSE CHARGE: READY - J TO RELEASE"
	elif enemy_nearby:
		charge_label.text = "PULSE CHARGE: %d%%" % percent
	else:
		charge_label.text = "PULSE CHARGE: %d%% - STAY NEAR AN ENEMY" % percent


func _on_attack_resolved(target: Node2D, damage: int, charged: bool) -> void:
	var attack_type := "CHARGED PULSE" if charged else "PULSE"
	combat_label.text = "%s hit %s for %d damage" % [attack_type, target.name, damage]


func _on_player_died() -> void:
	health_label.text = "PULSE WARRIOR DOWN"


func _on_tutorial_button_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/level_1.tscn")
	if error != OK:
		push_error("Could not open Level 1 tutorial (error %d)." % error)

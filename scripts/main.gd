extends Node2D

@onready var player: PulseWarrior = $Player
@onready var health_label: Label = $HUD/Health
@onready var charge_label: Label = $HUD/Charge
@onready var combat_label: Label = $HUD/Combat
@onready var tutorial_button: Button = $HUD/TutorialButton
@onready var level_2_button: Button = get_node_or_null("HUD/Level2Button")
@onready var completion_panel: PanelContainer = get_node_or_null("HUD/CompletionPanel")
@onready var completion_title: Label = get_node_or_null("HUD/CompletionPanel/Content/Title")
@onready var completion_summary: Label = get_node_or_null("HUD/CompletionPanel/Content/Summary")
@onready var completion_menu_button: Button = get_node_or_null(
	"HUD/CompletionPanel/Content/Buttons/MainMenu"
)
@onready var completion_replay_button: Button = get_node_or_null(
	"HUD/CompletionPanel/Content/Buttons/Replay"
)
@onready var hazard_director: Node = get_node_or_null("HazardDirector")

var level_finished := false

func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.attack_charge_changed.connect(_on_player_attack_charge_changed)
	player.attack_resolved.connect(_on_attack_resolved)
	player.died.connect(_on_player_died)
	tutorial_button.pressed.connect(_on_tutorial_button_pressed)
	if level_2_button != null:
		level_2_button.pressed.connect(_on_level_2_button_pressed)
	if completion_panel != null:
		completion_panel.visible = false
		tutorial_button.text = "MAIN ARENA"
		if level_2_button != null:
			level_2_button.visible = false
		completion_menu_button.pressed.connect(_on_main_menu_pressed)
		completion_replay_button.pressed.connect(_on_replay_pressed)
		if hazard_director == null:
			push_error("Level 2 is missing its hazard and performance director.")
		else:
			hazard_director.connect("progress_changed", _on_level_2_progress_changed)
	_on_player_health_changed(player.health, player.max_health)
	_on_player_attack_charge_changed(player.charge_progress, player.is_nearby_enemy)


func _on_level_2_progress_changed(defeated: int, total: int) -> void:
	if level_finished or defeated < total:
		return

	_finish_level(true)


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
	if completion_panel != null:
		_finish_level(false)


func _finish_level(victory: bool) -> void:
	if level_finished:
		return

	level_finished = true
	completion_title.text = "LEVEL 2 COMPLETE!" if victory else "PULSE WARRIOR DOWN"
	completion_summary.text = (
		"Both enemies defeated. The gauntlet is clear."
		if victory
		else "The gauntlet is unfinished. Retry or return to the main arena."
	)
	completion_replay_button.text = "PLAY AGAIN" if victory else "RETRY LEVEL 2"
	completion_panel.visible = true
	tutorial_button.visible = false
	player.velocity = Vector2.ZERO
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)

	for enemy in get_tree().get_nodes_in_group("damageable"):
		enemy.set_physics_process(false)
		var contact_area := enemy.get_node_or_null("ContactArea") as Area2D
		if contact_area != null:
			contact_area.set_deferred("monitoring", false)

	for hazard in get_tree().get_nodes_in_group("hazard"):
		hazard.set_physics_process(false)
		hazard.set_deferred("monitoring", false)

	if hazard_director != null:
		hazard_director.set_process(false)

	var hazard_status := get_node_or_null("HUD/HazardStatus") as Label
	if hazard_status != null:
		hazard_status.text = "GAUNTLET CLEARED" if victory else "RUN ENDED"


func _on_tutorial_button_pressed() -> void:
	if completion_panel != null:
		_on_main_menu_pressed()
		return

	var error := get_tree().change_scene_to_file("res://scenes/level_1.tscn")
	if error != OK:
		push_error("Could not open Level 1 tutorial (error %d)." % error)


func _on_level_2_button_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/level_2.tscn")
	if error != OK:
		push_error("Could not open Level 2 (error %d)." % error)


func _on_main_menu_pressed() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main.tscn")
	if error != OK:
		push_error("Could not return to the main arena (error %d)." % error)


func _on_replay_pressed() -> void:
	var error := get_tree().reload_current_scene()
	if error != OK:
		push_error("Could not restart Level 2 (error %d)." % error)

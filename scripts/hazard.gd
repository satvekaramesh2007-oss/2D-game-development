extends Area2D

signal player_encountered(pattern: String, was_active: bool)
signal player_damaged(pattern: String)

enum HazardState { WARNING, ACTIVE, SAFE }

@export_range(0.1, 10.0, 0.1) var warning_duration := 1.2
@export_range(0.1, 10.0, 0.1) var active_duration := 1.0
@export_range(0.1, 10.0, 0.1) var safe_duration := 2.0
@export var damage := 1
@export var pattern_name := "FIELD"

@onready var field: Polygon2D = $Field
@onready var outline: Line2D = $Outline
@onready var indicator: Label = $Indicator

var _elapsed := 0.0
var _start_delay := 0.0
var _warning_clock := 0.0
var _state := HazardState.SAFE


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_state()


func configure_pattern(
	new_warning_duration: float,
	new_active_duration: float,
	new_safe_duration: float,
	new_start_delay: float
) -> void:
	warning_duration = maxf(new_warning_duration, 0.1)
	active_duration = maxf(new_active_duration, 0.1)
	safe_duration = maxf(new_safe_duration, 0.1)
	_start_delay = maxf(new_start_delay, 0.0)
	_elapsed = 0.0
	_warning_clock = 0.0
	_set_state(HazardState.SAFE)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_warning_clock += delta
	_update_state()

	if _state == HazardState.WARNING:
		var alpha := 0.2 + (sin(_warning_clock * 12.0) + 1.0) * 0.12
		field.color = Color(1.0, 0.62, 0.12, alpha)


func _update_state() -> void:
	if _elapsed < _start_delay:
		if _state != HazardState.SAFE:
			_set_state(HazardState.SAFE)
		return

	var warning_time := maxf(warning_duration, 0.1)
	var active_time := maxf(active_duration, 0.1)
	var safe_time := maxf(safe_duration, 0.1)
	var cycle_duration := warning_time + active_time + safe_time
	var cycle_time := fposmod(_elapsed - _start_delay, cycle_duration)
	var next_state := HazardState.WARNING

	if cycle_time >= warning_time and cycle_time < warning_time + active_time:
		next_state = HazardState.ACTIVE
	elif cycle_time >= warning_time + active_time:
		next_state = HazardState.SAFE

	if next_state != _state:
		_set_state(next_state)


func _set_state(next_state: int) -> void:
	_state = next_state
	match _state:
		HazardState.WARNING:
			field.color = Color(1.0, 0.62, 0.12, 0.32)
			outline.default_color = Color(1.0, 0.72, 0.2, 1.0)
			indicator.text = "%s: WARNING" % pattern_name
			indicator.add_theme_color_override("font_color", Color(1.0, 0.78, 0.32, 1.0))
		HazardState.ACTIVE:
			field.color = Color(1.0, 0.16, 0.18, 0.48)
			outline.default_color = Color(1.0, 0.28, 0.24, 1.0)
			indicator.text = "%s: ACTIVE" % pattern_name
			indicator.add_theme_color_override("font_color", Color(1.0, 0.4, 0.36, 1.0))
			for body in get_overlapping_bodies():
				if body.is_in_group("player"):
					player_encountered.emit(pattern_name, true)
					_damage_player(body)
		HazardState.SAFE:
			field.color = Color(0.16, 0.68, 0.82, 0.14)
			outline.default_color = Color(0.3, 0.8, 0.92, 0.75)
			indicator.text = "%s: SAFE" % pattern_name
			indicator.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0, 1.0))


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	player_encountered.emit(pattern_name, _state == HazardState.ACTIVE)
	if _state == HazardState.ACTIVE:
		_damage_player(body)


func _damage_player(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		var health_before := int(body.get("health"))
		body.call("take_damage", damage)
		if int(body.get("health")) < health_before:
			player_damaged.emit(pattern_name)

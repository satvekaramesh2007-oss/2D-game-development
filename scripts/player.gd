class_name PulseWarrior
extends CharacterBody2D

signal pulse_hit(target: Node2D)
signal health_changed(current_health: int, maximum_health: int)
signal died

@export var speed: float = 240.0
@export var acceleration: float = 1500.0
@export var friction: float = 1800.0
@export var dash_speed: float = 720.0
@export var dash_duration: float = 0.14
@export var dash_cooldown: float = 0.65
@export var pulse_cooldown: float = 0.4
@export var pulse_damage: int = 1
@export var max_health: int = 5
@export var invulnerability_duration: float = 0.7

@onready var visual: Node2D = $Visual
@onready var left_leg: Polygon2D = $Visual/LeftLeg
@onready var right_leg: Polygon2D = $Visual/RightLeg
@onready var left_arm: Polygon2D = $Visual/LeftArm
@onready var right_arm: Polygon2D = $Visual/RightArm
@onready var core: Polygon2D = $Visual/Core
@onready var pulse_area: Area2D = $Pulse
@onready var pulse_visual: Line2D = $Pulse/PulseVisual

var facing_direction := Vector2.RIGHT
var dash_direction := Vector2.RIGHT
var dash_remaining := 0.0
var dash_cooldown_remaining := 0.0
var pulse_cooldown_remaining := 0.0
var pulse_animation_remaining := 0.0
var animation_clock := 0.0
var pulse_tween: Tween
var health: int
var invulnerability_remaining := 0.0
var is_dead := false


func _ready() -> void:
	health = max_health
	pulse_area.body_entered.connect(_on_pulse_body_entered)
	pulse_area.scale = Vector2(0.08, 0.08)
	pulse_visual.modulate.a = 0.0
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	animation_clock += delta
	dash_cooldown_remaining = maxf(0.0, dash_cooldown_remaining - delta)
	pulse_cooldown_remaining = maxf(0.0, pulse_cooldown_remaining - delta)
	pulse_animation_remaining = maxf(0.0, pulse_animation_remaining - delta)
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		facing_direction = direction

	if Input.is_action_just_pressed("dash") and dash_cooldown_remaining == 0.0:
		_start_dash(direction)

	if dash_remaining > 0.0:
		dash_remaining = maxf(0.0, dash_remaining - delta)
		velocity = dash_direction * dash_speed
	else:
		var target_velocity := direction * speed
		var rate := acceleration if direction != Vector2.ZERO else friction
		velocity = velocity.move_toward(target_velocity, rate * delta)

	move_and_slide()
	_update_animation()


func _unhandled_input(event: InputEvent) -> void:
	if not is_dead and event.is_action_pressed("pulse") and not event.is_echo():
		_start_pulse()


func _start_dash(direction: Vector2) -> void:
	dash_direction = direction if direction != Vector2.ZERO else facing_direction
	dash_remaining = dash_duration
	dash_cooldown_remaining = dash_cooldown


func _start_pulse() -> void:
	if is_dead or pulse_cooldown_remaining > 0.0:
		return

	pulse_cooldown_remaining = pulse_cooldown
	pulse_animation_remaining = 0.2
	pulse_area.monitoring = true
	pulse_area.scale = Vector2(0.08, 0.08)
	pulse_visual.modulate.a = 0.9

	if pulse_tween and pulse_tween.is_running():
		pulse_tween.kill()

	pulse_tween = create_tween().set_parallel(true)
	pulse_tween.tween_property(pulse_area, "scale", Vector2.ONE, 0.22)
	pulse_tween.tween_property(pulse_visual, "modulate:a", 0.0, 0.22)
	pulse_tween.chain().tween_callback(_finish_pulse)


func _finish_pulse() -> void:
	pulse_area.monitoring = false
	pulse_area.scale = Vector2(0.08, 0.08)


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0 or dash_remaining > 0.0 or invulnerability_remaining > 0.0:
		return

	health = maxi(0, health - amount)
	invulnerability_remaining = invulnerability_duration
	health_changed.emit(health, max_health)
	visual.modulate = Color(1.0, 0.4, 0.4, 1.0)

	if health == 0:
		is_dead = true
		velocity = Vector2.ZERO
		died.emit()
		return

	var damage_tween := create_tween()
	damage_tween.tween_property(visual, "modulate", Color.WHITE, 0.18)


func _update_animation() -> void:
	var movement_blend := clampf(velocity.length() / speed, 0.0, 1.0)
	var stride := sin(animation_clock * 14.0) * 0.48 * movement_blend
	var idle_bob := sin(animation_clock * 3.0) * 1.2

	visual.scale.x = -1.0 if facing_direction.x < -0.1 else 1.0
	visual.position.y = idle_bob + absf(stride) * 2.0
	left_leg.rotation = stride
	right_leg.rotation = -stride
	left_arm.rotation = -stride * 0.7
	right_arm.rotation = stride * 0.7
	core.scale = Vector2.ONE * (1.0 + sin(animation_clock * 7.0) * 0.08)

	if pulse_animation_remaining > 0.0:
		visual.rotation = -0.18 if facing_direction.x >= 0.0 else 0.18
	elif dash_remaining > 0.0:
		visual.rotation = -0.12 if facing_direction.x >= 0.0 else 0.12
	else:
		visual.rotation = move_toward(visual.rotation, 0.0, 8.0 * get_physics_process_delta_time())


func _on_pulse_body_entered(body: Node2D) -> void:
	if not body.is_in_group("damageable") or not body.has_method("take_damage"):
		return

	body.call("take_damage", pulse_damage)
	pulse_hit.emit(body)

class_name PulseWarrior
extends CharacterBody2D

signal pulse_hit(target: Node2D)
signal attack_started(charged: bool)
signal attack_resolved(target: Node2D, damage: int, charged: bool)
signal dash_started
signal health_changed(current_health: int, maximum_health: int)
signal attack_charge_changed(progress: float, enemy_nearby: bool)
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
@export var charge_duration: float = 2.5
@export var charge_decay_rate: float = 0.5
@export var charged_damage_multiplier: int = 2
@export var attack_knockback: float = 260.0
@export var attack_duration: float = 0.28

@onready var visual: Node2D = $Visual
@onready var charge_detection: Area2D = $ChargeDetection
@onready var charge_ring: Line2D = $ChargeRing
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
var charge_progress := 0.0
var is_nearby_enemy := false
var pulse_is_charged := false
var attack_damage := 0
var hit_targets: Dictionary = {}
var last_charge_display_percent := -1
var last_charge_display_enemy_nearby := false


func _ready() -> void:
	health = max_health
	pulse_area.body_entered.connect(_on_pulse_body_entered)
	pulse_area.scale = Vector2(0.08, 0.08)
	pulse_visual.modulate.a = 0.0
	charge_ring.clear_points()
	health_changed.emit(health, max_health)
	_emit_attack_charge_changed_if_needed()


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	animation_clock += delta
	dash_cooldown_remaining = maxf(0.0, dash_cooldown_remaining - delta)
	pulse_cooldown_remaining = maxf(0.0, pulse_cooldown_remaining - delta)
	pulse_animation_remaining = maxf(0.0, pulse_animation_remaining - delta)
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	_update_attack_charge(delta)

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
	dash_started.emit()


func _start_pulse() -> void:
	if is_dead or pulse_cooldown_remaining > 0.0:
		return

	pulse_is_charged = charge_progress >= 1.0
	attack_damage = maxi(0, pulse_damage) * (maxi(1, charged_damage_multiplier) if pulse_is_charged else 1)
	hit_targets.clear()
	if pulse_is_charged:
		charge_progress = 0.0
		_update_charge_feedback()
		_emit_attack_charge_changed_if_needed()

	pulse_cooldown_remaining = pulse_cooldown
	var duration := maxf(attack_duration, 0.01)
	pulse_animation_remaining = duration
	pulse_area.monitoring = true
	pulse_area.scale = Vector2(0.08, 0.08)
	pulse_visual.modulate.a = 0.9
	pulse_visual.default_color = Color(1.0, 0.72, 0.2, 0.95) if pulse_is_charged else Color(0.25, 0.9, 1.0, 0.9)
	core.modulate = pulse_visual.default_color

	if pulse_tween and pulse_tween.is_running():
		pulse_tween.kill()

	pulse_tween = create_tween().set_parallel(true)
	pulse_tween.tween_property(pulse_area, "scale", Vector2.ONE, duration)
	pulse_tween.tween_property(pulse_visual, "modulate:a", 0.0, duration)
	pulse_tween.chain().tween_callback(_finish_pulse)
	attack_started.emit(pulse_is_charged)


func _finish_pulse() -> void:
	pulse_area.monitoring = false
	pulse_area.scale = Vector2(0.08, 0.08)
	pulse_is_charged = false
	pulse_visual.default_color = Color(0.25, 0.9, 1.0, 0.9)
	core.modulate = Color.WHITE


func _update_attack_charge(delta: float) -> void:
	is_nearby_enemy = false
	for body in charge_detection.get_overlapping_bodies():
		if body.is_in_group("damageable") and body.has_method("take_damage") and not body.is_queued_for_deletion():
			is_nearby_enemy = true
			break

	if dash_remaining <= 0.0:
		if is_nearby_enemy:
			charge_progress = minf(1.0, charge_progress + delta / maxf(charge_duration, 0.01))
		else:
			charge_progress = maxf(0.0, charge_progress - maxf(charge_decay_rate, 0.0) * delta)

	_update_charge_feedback()
	_emit_attack_charge_changed_if_needed()


func _emit_attack_charge_changed_if_needed() -> void:
	var percent := roundi(charge_progress * 100.0)
	if percent == last_charge_display_percent and is_nearby_enemy == last_charge_display_enemy_nearby:
		return

	last_charge_display_percent = percent
	last_charge_display_enemy_nearby = is_nearby_enemy
	attack_charge_changed.emit(charge_progress, is_nearby_enemy)


func _update_charge_feedback() -> void:
	charge_ring.clear_points()
	if charge_progress <= 0.0:
		return

	var point_count := maxi(2, ceili(charge_progress * 32.0) + 1)
	for index in range(point_count):
		var angle := -PI * 0.5 + TAU * charge_progress * float(index) / float(point_count - 1)
		charge_ring.add_point(Vector2(cos(angle), sin(angle)) * 37.0)

	charge_ring.default_color = Color(1.0, 0.72, 0.2, 1.0) if charge_progress >= 1.0 else Color(0.25, 0.9, 1.0, 0.9)
	charge_ring.width = 2.0 + charge_progress * 2.0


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
	var charge_glow := 1.0 + charge_progress * 0.25
	core.scale = Vector2.ONE * (1.0 + sin(animation_clock * 7.0) * 0.08) * charge_glow

	if pulse_animation_remaining > 0.0:
		var attack_progress := 1.0 - pulse_animation_remaining / maxf(attack_duration, 0.01)
		var swing := sin(attack_progress * PI)
		visual.rotation = (-0.12 + swing * 0.22) if facing_direction.x >= 0.0 else (0.12 - swing * 0.22)
		left_arm.rotation = -0.7 - swing * 1.1
		right_arm.rotation = 0.7 + swing * 1.1
	elif dash_remaining > 0.0:
		visual.rotation = -0.12 if facing_direction.x >= 0.0 else 0.12
	else:
		visual.rotation = move_toward(visual.rotation, 0.0, 8.0 * get_physics_process_delta_time())


func _on_pulse_body_entered(body: Node2D) -> void:
	if (
		not body.is_in_group("damageable")
		or not body.has_method("take_damage")
		or body.is_queued_for_deletion()
		or hit_targets.has(body.get_instance_id())
	):
		return

	hit_targets[body.get_instance_id()] = true
	body.call("take_damage", attack_damage)
	if body.has_method("apply_knockback"):
		var knockback_direction := (body.global_position - global_position).normalized()
		if knockback_direction == Vector2.ZERO:
			knockback_direction = facing_direction
		body.call("apply_knockback", knockback_direction, attack_knockback)
	pulse_hit.emit(body)
	attack_resolved.emit(body, attack_damage, pulse_is_charged)

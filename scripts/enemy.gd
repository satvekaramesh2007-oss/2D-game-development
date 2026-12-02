extends CharacterBody2D

@export_enum("Pursuer", "Patroller") var movement_style: String = "Pursuer"
@export var speed: float = 115.0
@export var patrol_distance: float = 170.0
@export var detection_range: float = 340.0
@export var max_health: int = 2
@export var contact_damage: int = 1
@export var contact_cooldown: float = 0.8

@onready var detection_area: Area2D = $DetectionArea
@onready var contact_area: Area2D = $ContactArea
@onready var visual: Node2D = $Visual
@onready var health_fill: Polygon2D = $HealthBar/Fill

var health: int
var target: Node2D
var patrol_origin_x: float
var patrol_direction := 1.0
var contact_cooldown_remaining := 0.0
var animation_clock := 0.0
var damage_tween: Tween
var knockback_velocity := Vector2.ZERO
var knockback_remaining := 0.0


func _ready() -> void:
	health = max_health
	patrol_origin_x = global_position.x
	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)
	_update_health_bar()


func _physics_process(delta: float) -> void:
	animation_clock += delta
	contact_cooldown_remaining = maxf(0.0, contact_cooldown_remaining - delta)
	visual.position.y = sin(animation_clock * 5.0) * 2.0

	if is_instance_valid(target) and global_position.distance_to(target.global_position) > detection_range:
		target = null

	if knockback_remaining > 0.0:
		knockback_remaining = maxf(0.0, knockback_remaining - delta)
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1100.0 * delta)
		velocity = knockback_velocity
	elif is_instance_valid(target):
		var direction := global_position.direction_to(target.global_position)
		velocity = direction * speed
	else:
		velocity = Vector2(patrol_direction * speed * 0.65, 0.0) if movement_style == "Patroller" else Vector2.ZERO
		if movement_style == "Patroller" and (
			(patrol_direction > 0.0 and global_position.x >= patrol_origin_x + patrol_distance)
			or (patrol_direction < 0.0 and global_position.x <= patrol_origin_x - patrol_distance)
		):
			patrol_direction *= -1.0

	move_and_slide()
	if movement_style == "Patroller" and target == null and knockback_remaining <= 0.0 and is_on_wall():
		patrol_direction *= -1.0

	if contact_cooldown_remaining == 0.0:
		for body in contact_area.get_overlapping_bodies():
			if body.is_in_group("player") and body.has_method("take_damage"):
				body.call("take_damage", contact_damage)
				contact_cooldown_remaining = contact_cooldown
				break

	if velocity.x != 0.0:
		visual.scale.x = signf(velocity.x)


func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0:
		return

	health = maxi(0, health - amount)
	_update_health_bar()
	if health == 0:
		queue_free()
		return

	if damage_tween and damage_tween.is_running():
		damage_tween.kill()
	visual.modulate = Color(1.0, 0.35, 0.35, 1.0)
	damage_tween = create_tween()
	damage_tween.tween_property(visual, "modulate", Color.WHITE, 0.16)


func apply_knockback(direction: Vector2, strength: float) -> void:
	if health <= 0 or direction == Vector2.ZERO or strength <= 0.0:
		return

	knockback_velocity = direction.normalized() * strength
	knockback_remaining = 0.16


func _update_health_bar() -> void:
	health_fill.scale.x = clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)


func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		target = body


func _on_detection_body_exited(body: Node2D) -> void:
	if body == target:
		target = null


extends CharacterBody2D

@export var move_speed: float = 120.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: String = "down"


func _ready() -> void:
	animated_sprite.play("idle_down")


func _physics_process(_delta: float) -> void:

	# รับ Input การเคลื่อนที่
	var direction := Vector2.ZERO

	direction.x = Input.get_axis("move_left", "move_right")
	direction.y = Input.get_axis("move_up", "move_down")

	direction = direction.normalized()

	# กำหนดความเร็ว
	velocity = direction * move_speed

	# เคลื่อนที่ Player
	move_and_slide()

	# ตรวจสอบทิศทางล่าสุด
	if direction != Vector2.ZERO:

		if abs(direction.x) > abs(direction.y):
			if direction.x > 0:
				last_direction = "right"
			else:
				last_direction = "left"

		else:
			if direction.y > 0:
				last_direction = "down"
			else:
				last_direction = "up"

	# กลับด้านภาพเมื่อหันซ้าย
	animated_sprite.flip_h = last_direction == "left"

	# จัดการ Animation
	if direction != Vector2.ZERO:

		if last_direction == "left":
			animated_sprite.play("walk_right")
		else:
			animated_sprite.play("walk_" + last_direction)

	else:

		if last_direction == "left":
			animated_sprite.play("idle_right")
		else:
			animated_sprite.play("idle_" + last_direction)

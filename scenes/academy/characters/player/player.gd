class_name PlayerCharacter
extends CharacterBody2D


@export var move_speed: float = 120.0


@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var state_machine: StateMachine = $StateMachine


var last_direction: String = "down"


func _ready() -> void:

	state_machine.initialize(
		$StateMachine/Idle,
		self
	)


# รับทิศทางจาก Input
func GetInputDirection() -> Vector2:

	var direction := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
        "move_down"
	)

	return direction


# อัปเดตทิศทางล่าสุด
func UpdateDirection(direction: Vector2) -> void:

	if direction == Vector2.ZERO:
		return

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


# จัดการ Animation
func UpdateAnimation(animation_name: String) -> void:

	# กลับด้านภาพเมื่อหันซ้าย
	animated_sprite.flip_h = last_direction == "left"

	# ใช้ Animation ฝั่งขวาแทนฝั่งซ้าย
	if last_direction == "left":
		animation_name = animation_name.replace("_left", "_right")

	# ป้องกัน Animation เริ่มใหม่ทุก Frame
	if animated_sprite.animation != animation_name:
		animated_sprite.play(animation_name)


extends CharacterBody2D

@export var move_speed: float = 120.0


signal collection_updated(current: int, total: int)
signal collection_completed

const REQUIRED_LETTERS := 10

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var can_move: bool = false
var can_collect: bool = false
var collected_letters: Array[String] = []


func _ready() -> void:
	animated_sprite.play("idle")
	add_to_group("player")
	print("Player is ready!")


func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Vector2.ZERO

	direction.x = Input.get_axis("move_left", "move_right")
	direction.y = Input.get_axis("move_up", "move_down")

	direction = direction.normalized()

	velocity = direction * move_speed

	move_and_slide()



func collect_letter(new_letter: String) -> bool:

	if not can_collect:
		return false

	if collected_letters.size() >= REQUIRED_LETTERS:
		return false

	collected_letters.append(new_letter)

	collection_updated.emit(
		collected_letters.size(),
		REQUIRED_LETTERS
	)

	print("Collected: ", new_letter)
	print("Total: ", collected_letters.size())

	# ตรวจสอบเมื่อเก็บครบ
	if collected_letters.size() >= REQUIRED_LETTERS:
		can_collect = false
		can_move = false

		print("Collection completed!")

		collection_completed.emit()

	return true

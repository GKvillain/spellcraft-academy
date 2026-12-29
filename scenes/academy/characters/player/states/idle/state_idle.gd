class_name State_Idle
extends State


func Enter() -> void:

	player.velocity = Vector2.ZERO

	player.UpdateAnimation(
		"idle_" + player.last_direction
	)


func Exit() -> void:
	pass


func Physics(_delta: float) -> State:

	var direction := player.GetInputDirection()

	# ถ้ามี Input ให้เปลี่ยนไป Walk
	if direction != Vector2.ZERO:
		return $"../Walk"

	return null

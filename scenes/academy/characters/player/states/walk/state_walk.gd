class_name State_Walk
extends State


func Enter() -> void:
	pass


func Exit() -> void:
	player.velocity = Vector2.ZERO


func Physics(_delta: float) -> State:

	var direction := player.GetInputDirection()

	# ถ้าไม่มี Input ให้กลับไป Idle
	if direction == Vector2.ZERO:
		return $"../Idle"

	# อัปเดตทิศทางล่าสุด
	player.UpdateDirection(direction)

	# คำนวณความเร็ว
	player.velocity = direction * player.move_speed

	# เคลื่อนที่ Player
	player.move_and_slide()

	# เล่น Animation เดิน
	player.UpdateAnimation(
		"walk_" + player.last_direction
	)

	return null

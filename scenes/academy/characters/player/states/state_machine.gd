class_name StateMachine
extends Node

var current_state: State


func initialize(initial_state: State, player_reference: PlayerCharacter) -> void:

	# กำหนด Player ให้ทุก State
	for child in get_children():

		if child is State:
			child.player = player_reference

	# กำหนด State เริ่มต้น
	current_state = initial_state

	# เริ่มต้น State
	current_state.Enter()


func _process(delta: float) -> void:

	if current_state == null:
		return

	var new_state := current_state.Process(delta)

	if new_state != null:
		ChangeState(new_state)


func _physics_process(delta: float) -> void:

	if current_state == null:
		return

	var new_state := current_state.Physics(delta)

	if new_state != null:
		ChangeState(new_state)


func _unhandled_input(event: InputEvent) -> void:

	if current_state == null:
		return

	var new_state := current_state.HandleInput(event)

	if new_state != null:
		ChangeState(new_state)


func ChangeState(new_state: State) -> void:

	if new_state == current_state:
		return

	# ออกจาก State เก่า
	current_state.Exit()

	# เปลี่ยน State
	current_state = new_state

	# เข้าสู่ State ใหม่
	current_state.Enter()

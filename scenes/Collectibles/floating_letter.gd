
extends Area2D

@onready var label: Label = $Label

var letter: String = ""


func setup(new_letter: String) -> void:
	letter = new_letter

	if is_node_ready():
		label.text = letter


func _ready() -> void:
	label.text = letter

	# ตรวจจับ Player
	body_entered.connect(_on_body_entered)

	# Animation ลอยขึ้นลง
	var tween = create_tween()
	tween.set_loops()

	tween.tween_property(
		self,
		"position:y",
		position.y - 8,
		1.0
	).set_trans(Tween.TRANS_SINE)

	tween.tween_property(
		self,
		"position:y",
		position.y + 8,
		1.0
	).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node2D) -> void:
	print("Body detected: ", body.name)

	if body.is_in_group("player"):
		print("Player detected!")

		if body.has_method("collect_letter"):
			print("Collect function found!")

			var collected = body.collect_letter(letter)

			if collected:
				print("Collected: ", letter)
				queue_free()
		else:
			print("collect_letter() not found!")

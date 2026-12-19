
extends Node2D

var letters = [
	{"text": "I", "position": Vector2(120, 180)},
	{"text": "A", "position": Vector2(210, 150)},
	{"text": "S", "position": Vector2(300, 190)},
	{"text": "T", "position": Vector2(400, 150)},
	{"text": "R", "position": Vector2(500, 180)}
]

func _ready() -> void:
	create_letters()


func create_letters() -> void:
	for data in letters:
		var letter := Label.new()

		letter.text = data["text"]
		letter.position = data["position"]
		letter.add_theme_font_size_override("font_size", 28)
		letter.add_theme_color_override(
			"font_color",
			Color("#38E8FF")
		)

		add_child(letter)
		animate_letter(letter)


func animate_letter(letter: Label) -> void:
	var original_y := letter.position.y
	var tween := create_tween().set_loops()

	tween.tween_property(
		letter,
		"position:y",
		original_y - 8,
		1.2
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		letter,
		"position:y",
		original_y + 8,
		1.2
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

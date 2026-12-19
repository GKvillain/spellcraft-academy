extends Node2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var story_dialogue = $StoryDialogue

func _ready() -> void:
	animation_player.animation_finished.connect(_on_animation_finished)
	animation_player.play("opening")


func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == "opening":

		var dialogue_lines: Array[Dictionary] = [
			{
				"speaker": "???",
				"text": "ตื่นขึ้นเถิด เจ้าตัวน้อย..."
			},
			{
				"speaker": "???",
				"text": "เจ้าได้ยินเสียงของข้าหรือไม่?"
			},{
				"speaker": "???",
				"text": "เจ้ารู้หรือไม่ว่าตอนนี้เจ้าอยู่ที่ไหน?"
			}
		]

		story_dialogue.start_dialogue(dialogue_lines)

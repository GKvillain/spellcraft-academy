
extends Node2D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var letter_container: Node2D = $LetterContainer
@onready var quest_hud = $QuestHUD
@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect
const DIALOGUE_SCENE = preload("res://scenes/dialogue/character/character_dialogue.tscn")

var story_dialogue: Node
#const LETTER_SCENE = preload("res://scenes/Collectibles/floating_letter.tscn")
var transition_started := false
#var letters = [
#	"I",
#	"F", "i", "n", "d",
#	"a",
#	"S", "t", "a", "r"
#]

var spawn_area := Rect2(
	Vector2(-1020, -460),
	Vector2(3704, 1592)
)

@onready var player_wisp: CharacterBody2D = $PlayerWisp


func _ready() -> void:
	randomize()

	# สร้าง Dialogue UI
	story_dialogue = DIALOGUE_SCENE.instantiate()
	add_child(story_dialogue)

	# ตั้งค่าเริ่มต้น
	fade_rect.modulate.a = 0.0

	player_wisp.collection_updated.connect(
		quest_hud.update_progress
	)

	player_wisp.collection_completed.connect(
		_on_collection_completed
	)

	animation_player.animation_finished.connect(
		_on_animation_finished
	)

	story_dialogue.dialogue_finished.connect(
		_on_dialogue_finished
	)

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
			},
			{
				"speaker": "???",
				"text": "เจ้ารู้หรือไม่ว่าตอนนี้เจ้าอยู่ที่ไหน? ที่นี่คือ Wordspace... ดินแดนแห่งถ้อยคำ"
			},
			{
				"speaker": "???",
				"text": "ลองมองไปรอบ ๆ สิ เห็นแสงเหล่านั้นหรือไม่? พวกมันคือตัวอักษร ทุกตัวล้วนมีความหมาย"
			},
			{
				"speaker": "???",
				"text": "ลองออกตามหาพวกมันดูสิ บางทีเจ้าอาจค้นพบอะไรบางอย่าง"
			}
		]

		story_dialogue.start_dialogue(dialogue_lines)


# ทำงานเมื่อ Dialogue จบ
func _on_dialogue_finished() -> void:

	# ถ้าเก็บตัวอักษรครบแล้ว ให้เปลี่ยนฉาก
	if transition_started:
		await start_svo_transition()
		return

	# กำหนดรายละเอียดเควส
	#quest_hud.set_quest(
	#	"The First Word",
	#	"ค้นหาตัวอักษรที่กระจัดกระจายอยู่ทั่ว Wordspace",
	#	"รวบรวมตัวอักษร",
	#	letters.size()
	#)

	# เปิดให้ผู้เล่นเคลื่อนที่และเก็บตัวอักษร
	player_wisp.can_move = true
	player_wisp.can_collect = true

	# สร้างตัวอักษร
	#spawn_random_letters()

func start_svo_transition() -> void:

	var tween = create_tween()

	tween.tween_property(
		$TransitionLayer/FadeRect,
		"modulate:a",
		1.0,
		1.5
	)

	await tween.finished

	get_tree().change_scene_to_file(
        "res://scenes/lessons/svo_lesson.tscn"
	)
#
#func spawn_random_letters() -> void:
#
#	for letter in letters:
#		var new_letter = LETTER_SCENE.instantiate()
#
#		# กำหนดตัวอักษร
#		new_letter.setup(letter)
#
#		# สุ่มตำแหน่ง X และ Y
#		var random_position = Vector2(
#			randf_range(spawn_area.position.x, spawn_area.end.x),
#			randf_range(spawn_area.position.y, spawn_area.end.y)
#		)
#
#		# กำหนดตำแหน่งก่อนเพิ่มเข้า Scene Tree
#		new_letter.position = random_position
#
#		# ค่อยเพิ่ม Node เข้าไป
#		letter_container.add_child(new_letter)
#
#		print("Letter: ", letter, " Position: ", random_position)


func _on_collection_completed() -> void:

	if transition_started:
		return

	transition_started = true

	print("All letters collected!")

	var dialogue_lines: Array[Dictionary] = [
		{
			"speaker": "???",
			"text": "ทำได้ดีมาก เจ้าตัวน้อย..."
		},
		{
			"speaker": "???",
			"text": "เจ้ารวบรวมตัวอักษรได้ครบแล้ว"
		},
		{
			"speaker": "???",
			"text": "แต่เจ้ารู้หรือไม่ว่าตัวอักษรเหล่านี้สามารถสร้างสิ่งใดได้?"
		},
		{
			"speaker": "???",
			"text": "จงมองขึ้นไปบนท้องฟ้าสิ ข้าจะให้เจ้าดูบางอย่าง"
		}
	]

	story_dialogue.start_dialogue(dialogue_lines)

extends Node2D

const TALK_UI_SCENE = preload(
	"res://scenes/dialogue/character/character_dialogue.tscn"
)

const FMC_PORTRAIT = preload(
	"res://assets/characters/potraits/Fmc_potrait.png"
)

var talk_ui: CanvasLayer


func _ready() -> void:
	print("Academy Courtyard Ready")

	# สร้าง Dialogue UI
	talk_ui = TALK_UI_SCENE.instantiate() as CanvasLayer

	if talk_ui == null:
		push_error("Cannot create TalkUI")
		return

	add_child(talk_ui)

	print("TalkUI added: ", talk_ui)
	print("TalkUI visible: ", talk_ui.visible)

	# เชื่อม Signal
	talk_ui.dialogue_started.connect(
		func(): print("Dialogue Started")
	)

	talk_ui.dialogue_finished.connect(
		func(): print("Dialogue Finished")
	)

	# เริ่มบทสนทนา
	start_story()


func start_story() -> void:

	var player_name: String = GameManager.player_name

	if player_name.is_empty():
		player_name = "Wisp"

	var dialogue_lines: Array[Dictionary] = [
		{
			"speaker": player_name,
			"text": "ที่นี่... ด้านหน้า Spellcraft Academy?",
			"image": FMC_PORTRAIT
		},
		{
			"speaker": player_name,
			"text": "จำไม่ได้เลยว่ามาถึงได้ยังไง แต่จดหมายใบนี้เขียนชื่อเราไว้ชัดเจน",
			"image": FMC_PORTRAIT
		},
		{
			"speaker": player_name,
			"text": "I am %s. Let's begin." % player_name,
			"image": FMC_PORTRAIT
		}
	]

	print("Starting dialogue...")
	talk_ui.start_dialogue(dialogue_lines)

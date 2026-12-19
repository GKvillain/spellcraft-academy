
extends CanvasLayer

signal dialogue_started
signal dialogue_finished
signal line_changed(speaker: String, text: String)

@export var dialogue_font_color: Color = Color("#49345A")
@onready var dialogue_frame: Control = $DialogueFrame
@onready var name_label: Label = $DialogueFrame/MarginContainer/VBoxContainer/NameLabel
@onready var dialogue_text: RichTextLabel = $DialogueFrame/MarginContainer/VBoxContainer/DialogueText

var dialogues: Array[Dictionary] = []
var current_index: int = 0
var is_active: bool = false


func _ready() -> void:
	
	dialogue_frame.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_frame.offset_left = 30
	dialogue_frame.offset_top = -190
	dialogue_frame.offset_right = -30
	dialogue_frame.offset_bottom = -20
	hide()

	dialogue_text.add_theme_color_override(
		"default_color",
		dialogue_font_color
	)


# เริ่มบทสนทนา
func start_dialogue(lines: Array[Dictionary]) -> void:

	if lines.is_empty():
		return

	dialogues = lines
	current_index = 0
	is_active = true

	show()
	dialogue_started.emit()

	show_next_dialogue()


# แสดงข้อความถัดไป
func show_next_dialogue() -> void:

	if not is_active:
		return

	if current_index >= dialogues.size():
		finish_dialogue()
		return

	var current_dialogue = dialogues[current_index]

	name_label.text = current_dialogue.get("speaker", "")
	dialogue_text.text = current_dialogue.get("text", "")

	line_changed.emit(
		name_label.text,
		dialogue_text.text
	)

	current_index += 1


# จบบทสนทนา
func finish_dialogue() -> void:

	is_active = false
	hide()

	dialogues.clear()
	current_index = 0

	dialogue_finished.emit()


# รับ Input
func _input(event: InputEvent) -> void:

	if is_active and event.is_action_pressed("ui_accept"):
		show_next_dialogue()
		get_viewport().set_input_as_handled()


# ปิดบทสนทนาจากภายนอก
func cancel_dialogue() -> void:

	if is_active:
		finish_dialogue()

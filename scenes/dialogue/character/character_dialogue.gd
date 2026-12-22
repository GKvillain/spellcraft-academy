
extends CanvasLayer

signal dialogue_started
signal dialogue_finished
signal line_changed(speaker: String, text: String)

@onready var dialogue_frame: Control = $DialogueFrame
@onready var character_image: TextureRect = $DialogueFrame/MarginContainer/HBoxContainer/CharacterImage
@onready var name_label: Label = $DialogueFrame/MarginContainer/HBoxContainer/VBoxContainer/NameLabel
@onready var dialogue_text: RichTextLabel = $DialogueFrame/MarginContainer/HBoxContainer/VBoxContainer/DialogueText

@export var dialogue_font_color: Color = Color("#49345A")
@export var speaker_font_color: Color = Color("#2E1D3B")

@export var box_max_width: float = 980.0
@export var box_height: float = 200.0
@export var bottom_margin: float = 28.0
@export var type_speed: float = 0.025

var dialogues: Array[Dictionary] = []
var current_index: int = 0
var is_active: bool = false
var _is_typing: bool = false
var _type_tween: Tween


func _ready() -> void:
	_setup_styles()

	get_viewport().size_changed.connect(_on_viewport_resized)

	hide()
	_update_frame_anchors()


func _update_frame_anchors() -> void:

	var viewport_size := get_viewport().get_visible_rect().size

	var usable_width: float = min(
		box_max_width,
		max(320.0, viewport_size.x - 64.0)
	)

	var half_w: float = usable_width * 0.5

	dialogue_frame.anchor_left = 0.5
	dialogue_frame.anchor_right = 0.5
	dialogue_frame.anchor_top = 1.0
	dialogue_frame.anchor_bottom = 1.0

	dialogue_frame.offset_left = -half_w
	dialogue_frame.offset_right = half_w
	dialogue_frame.offset_top = -(box_height + bottom_margin)
	dialogue_frame.offset_bottom = -bottom_margin


func _on_viewport_resized() -> void:
	if is_node_ready():
		_update_frame_anchors()


# --------------------------------------------------
# Styles
# --------------------------------------------------

func _setup_styles() -> void:

	name_label.add_theme_color_override(
		"font_color",
		speaker_font_color
	)

	dialogue_text.add_theme_color_override(
		"default_color",
		dialogue_font_color
	)


# --------------------------------------------------
# Start Dialogue
# --------------------------------------------------

func start_dialogue(lines: Array[Dictionary]) -> void:

	if lines.is_empty():
		push_warning("Dialogue lines are empty")
		return

	dialogues = lines
	current_index = 0
	is_active = true

	_update_frame_anchors()

	show()

	dialogue_started.emit()

	_show_line_at_current_index()


# --------------------------------------------------
# Show Dialogue
# --------------------------------------------------

func show_next_dialogue() -> void:

	if not is_active:
		return

	if _is_typing:
		_finish_typing_immediately()
		return

	current_index += 1

	if current_index >= dialogues.size():
		finish_dialogue()
		return

	_show_line_at_current_index()


func _show_line_at_current_index() -> void:

	var current_dialogue: Dictionary = dialogues[current_index]

	var speaker: String = current_dialogue.get("speaker", "")
	var text: String = current_dialogue.get("text", "")
	var image: Texture2D = current_dialogue.get("image", null)

	name_label.text = speaker
	name_label.visible = not speaker.is_empty()

	if image != null:
		character_image.texture = image
		character_image.show()
	else:
		character_image.texture = null
		character_image.hide()

	_start_typing(text)

	line_changed.emit(speaker, text)


# --------------------------------------------------
# Typewriter Effect
# --------------------------------------------------

func _start_typing(text: String) -> void:

	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()

	dialogue_text.text = text

	if type_speed <= 0.0:
		dialogue_text.visible_ratio = 1.0
		_is_typing = false
		return

	_is_typing = true
	dialogue_text.visible_ratio = 0.0

	var duration: float = max(
		0.15,
		text.length() * type_speed
	)

	_type_tween = create_tween()

	_type_tween.tween_property(
		dialogue_text,
		"visible_ratio",
		1.0,
		duration
	)

	_type_tween.finished.connect(func() -> void:
		_is_typing = false
	)


func _finish_typing_immediately() -> void:

	if _type_tween and _type_tween.is_valid():
		_type_tween.kill()

	dialogue_text.visible_ratio = 1.0
	_is_typing = false


# --------------------------------------------------
# Finish Dialogue
# --------------------------------------------------

func finish_dialogue() -> void:

	_finish_typing_immediately()

	is_active = false

	hide()

	dialogues.clear()
	current_index = 0

	dialogue_finished.emit()


func cancel_dialogue() -> void:

	if is_active:
		finish_dialogue()


# --------------------------------------------------
# Input
# --------------------------------------------------

func _input(event: InputEvent) -> void:

	if not is_active:
		return

	if event.is_action_pressed("ui_accept"):

		show_next_dialogue()

		get_viewport().set_input_as_handled()

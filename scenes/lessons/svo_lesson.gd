extends Node2D

signal lesson_completed

# ==================================
# Constants
# ==================================

const COLOR_SUBJECT := Color("#8EC5FF")
const COLOR_VERB := Color("#7CE5B5")
const COLOR_OBJECT := Color("#F5C477")
const COLOR_LETTER := Color("#C5A5FF")
const COLOR_CORRECT := Color("#7CE5B5")
const COLOR_WRONG := Color("#FF8E8E")
const COLOR_HINT := Color(1, 1, 1, 0.5)

# คำ -> ช่องที่ใช้ได้
const WORD_DATA := {
	"I": "subject",
	"You": "subject",
	"see": "verb",
	"find": "verb",
	"a star": "object",
	"a book": "object",
}

const SLOT_DEFAULT_TEXT := {
	"subject": "Subject",
	"verb": "Verb",
	"object": "Object",
}

# letters = ตัวอักษรที่ลอยมารวมเป็นคำ (text)
const INTRO_WORDS := [
	{"text": "I",    "letters": "I"},
	{"text": "find", "letters": "Find"},
	{"text": "a",    "letters": "a"},
	{"text": "star", "letters": "Star"},
]

# การจัดวาง (พิกัดสัมพัทธ์กับกึ่งกลางหน้าจอ)

const LETTER_CELL := 40.0
const LETTER_START_GAP := 50.0
const WORD_GAP := 30.0

# ตัวอักษรและคำศัพท์
const INTRO_Y := -65.0

# ความหมายภาษาไทย
const MEANING_Y := 15.0

# SVO Layout
const SVO_WIDTHS := [120.0, 120.0, 160.0]
const SVO_GAP := 20.0

const SVO_Y := -55.0
const SVO_DESC_Y := 10.0

# Skip Hint
const HINT_Y := 130.0
const SKIP_SPEED := 100.0        # ความเร็วตอนกดข้าม


# ==================================
# Node References
# ==================================

@onready var sentence_container: Node2D = $SentenceContainer

@onready var subject: Label = $SentenceContainer/Subject
@onready var verb: Label = $SentenceContainer/Verb
@onready var object: Label = $SentenceContainer/Object

@onready var subject_desc: Label = $SentenceContainer/SubjectDescription
@onready var verb_desc: Label = $SentenceContainer/VerbDescription
@onready var object_desc: Label = $SentenceContainer/ObjectDescription

@onready var interaction_ui: CanvasLayer = $InteractionUI
@onready var panel: Panel = $InteractionUI/Panel
@onready var vbox: VBoxContainer = $InteractionUI/Panel/VBoxContainer
@onready var instruction: Label = $InteractionUI/Panel/VBoxContainer/Instruction
@onready var slots_row: BoxContainer = $InteractionUI/Panel/VBoxContainer/SentenceSlots
@onready var subject_slot: Button = $InteractionUI/Panel/VBoxContainer/SentenceSlots/SubjectSlot
@onready var verb_slot: Button = $InteractionUI/Panel/VBoxContainer/SentenceSlots/VerbSlot
@onready var object_slot: Button = $InteractionUI/Panel/VBoxContainer/SentenceSlots/ObjectSlot
@onready var word_options: HBoxContainer = $InteractionUI/Panel/VBoxContainer/WordOptions
@onready var check_button: Button = $InteractionUI/Panel/VBoxContainer/CheckButton
@onready var feedback: Label = $InteractionUI/Panel/VBoxContainer/Feedback

@onready var slots: Dictionary = {
	"subject": subject_slot,
	"verb": verb_slot,
	"object": object_slot,
}

@onready var sentence_labels: Array[Label] = [
	subject, verb, object, subject_desc, verb_desc, object_desc
]


# ==================================
# Variables
# ==================================

var letters: Array[Label] = []
var word_labels: Array[Label] = []
var selected_words := {"subject": "", "verb": "", "object": ""}

var intro_playing := false
var skipped := false
var active_tween: Tween


# ==================================
# Ready
# ==================================

func _ready() -> void:
	interaction_ui.hide()

	# จัดให้อยู่กึ่งกลางหน้าจอ (และจัดใหม่เมื่อขนาดหน้าต่างเปลี่ยน)
	_center_container()
	get_viewport().size_changed.connect(_center_container)
	_layout_interaction_ui()

	_connect_ui_signals()
	_setup_sentence_labels()
	_build_intro_labels()

	await play_intro()
	start_interaction()


# ==================================
# Skip Input
# ==================================

func _unhandled_input(event: InputEvent) -> void:
	if not intro_playing or skipped:
		return

	var pressed: bool = false

	if event.is_action_pressed("ui_accept"):
		pressed = true
	elif event is InputEventMouseButton:
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed

	if pressed:
		skipped = true
		# เร่ง tween ที่กำลังเล่นอยู่ให้จบเร็ว ๆ
		if active_tween and active_tween.is_valid():
			active_tween.set_speed_scale(SKIP_SPEED)
		get_viewport().set_input_as_handled()

# ==================================
# Layout (จัดกึ่งกลาง)
# ==================================

func _center_container() -> void:

	var screen_center = get_viewport_rect().size / 2.0

	# แปลงตำแหน่งกลางหน้าจอเป็นพิกัด World
	var world_center = get_canvas_transform().affine_inverse() * screen_center

	sentence_container.global_position = world_center

# คำนวณตำแหน่ง x ของแต่ละคอลัมน์ ให้ทั้งแถวอยู่กึ่งกลางที่ x = 0
func _row_positions(widths: Array, gap: float) -> Array[float]:
	var total := gap * (widths.size() - 1)
	for w in widths:
		total += w

	var result: Array[float] = []
	var x := -total / 2.0
	for w in widths:
		result.append(x)
		x += w + gap
	return result


func _layout_interaction_ui() -> void:
	# Panel อยู่กึ่งกลางหน้าจอ (คงขนาดเดิมไว้)
	panel.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE
	)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	# VBox เต็ม Panel เว้นขอบ 16px
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16
	vbox.offset_top = 16
	vbox.offset_right = -16
	vbox.offset_bottom = -16
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	# แถวช่องคำตอบและแถวตัวเลือกจัดกึ่งกลาง
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	word_options.alignment = BoxContainer.ALIGNMENT_CENTER

	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for slot in slots.values():
		slot.custom_minimum_size = Vector2(120, 44)


# ==================================
# Setup
# ==================================

func _setup_sentence_labels() -> void:
	var xs := _row_positions(SVO_WIDTHS, SVO_GAP)

	setup_label(subject, "I", Vector2(xs[0], SVO_Y), Vector2(SVO_WIDTHS[0], 50), 32, COLOR_SUBJECT)
	setup_label(verb, "find", Vector2(xs[1], SVO_Y), Vector2(SVO_WIDTHS[1], 50), 32, COLOR_VERB)
	setup_label(object, "a star.", Vector2(xs[2], SVO_Y), Vector2(SVO_WIDTHS[2], 50), 32, COLOR_OBJECT)

	setup_label(subject_desc, "ประธาน\nผู้กระทำ", Vector2(xs[0], SVO_DESC_Y), Vector2(SVO_WIDTHS[0], 60), 18, Color.WHITE)
	setup_label(verb_desc, "กริยา\nการกระทำ", Vector2(xs[1], SVO_DESC_Y), Vector2(SVO_WIDTHS[1], 60), 18, Color.WHITE)
	setup_label(object_desc, "กรรม\nสิ่งที่ถูกกระทำ", Vector2(xs[2], SVO_DESC_Y), Vector2(SVO_WIDTHS[2], 60), 18, Color.WHITE)

	for label in sentence_labels:
		label.hide()


func _build_intro_labels() -> void:
	# ความกว้างของแต่ละคำ และตำแหน่ง x เริ่มต้นของคำ (จัดกึ่งกลางทั้งแถว)
	var widths: Array = []
	var total_letters := 0
	for word_data in INTRO_WORDS:
		var count: int = word_data["letters"].length()
		widths.append(count * LETTER_CELL)
		total_letters += count

	var word_xs := _row_positions(widths, WORD_GAP)

	# ตำแหน่งเริ่มต้นของตัวอักษร (กระจายเป็นแถวกึ่งกลาง)
	var start_x := -((total_letters - 1) * LETTER_START_GAP + LETTER_CELL) / 2.0
	var index := 0

	for i in range(INTRO_WORDS.size()):
		var word_data: Dictionary = INTRO_WORDS[i]

		for j in range(word_data["letters"].length()):
			var letter := create_label(
				word_data["letters"][j],
				Vector2(start_x + index * LETTER_START_GAP, INTRO_Y),
				Vector2(LETTER_CELL, 60), 32, COLOR_LETTER
			)
			letter.set_meta("target", Vector2(word_xs[i] + j * LETTER_CELL, INTRO_Y))
			letter.hide()
			letters.append(letter)
			index += 1

		var word := create_label(
			word_data["text"],
			Vector2(word_xs[i], INTRO_Y),
			Vector2(widths[i], 60), 36, COLOR_LETTER
		)
		word.hide()
		word_labels.append(word)


func _connect_ui_signals() -> void:
	for slot_name in slots:
		slots[slot_name].pressed.connect(clear_slot.bind(slot_name))
	check_button.pressed.connect(check_answer)


# ==================================
# Intro Animation
# ==================================

func play_intro() -> void:
	intro_playing = true

	# ข้อความบอกวิธีข้าม
	var hint := create_label(
		"กด Space หรือคลิกเพื่อข้าม",
		Vector2(-160, HINT_Y), Vector2(320, 30), 16, COLOR_HINT
	)

	await wait(1.0)

	# 1. ตัวอักษรค่อย ๆ ปรากฏทีละตัว
	for letter in letters:
		letter.modulate.a = 0.0
		letter.show()
		await fade_to([letter], 1.0, 0.4)
		await wait(0.15)

	# 2. รวมตัวอักษรเป็นกลุ่มคำ
	await wait(0.5)
	var merge_tween := _new_tween().set_parallel(true)
	for letter in letters:
		merge_tween.tween_property(letter, "position", letter.get_meta("target"), 1.0) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await merge_tween.finished

	# 3. เปลี่ยนตัวอักษรเป็นคำศัพท์
	await wait(0.5)
	await fade_to(letters, 0.0, 0.4)
	for letter in letters:
		letter.hide()

	for word in word_labels:
		word.modulate.a = 0.0
		word.show()
		await fade_to([word], 1.0, 0.5)
		await wait(0.2)

	# 4. แสดงความหมาย
	await wait(0.8)
	var meaning := create_label(
		"ฉันค้นพบดวงดาวหนึ่งดวง",
		Vector2(-180, MEANING_Y), Vector2(360, 40), 20, Color.WHITE
	)
	meaning.modulate.a = 0.0
	await fade_to([meaning], 1.0, 0.8)
	await wait(2.0)

	# 5. ซ่อนคำศัพท์และความหมาย
	var to_hide: Array = word_labels.duplicate()
	to_hide.append(meaning)
	await fade_to(to_hide, 0.0, 0.5)
	for node in to_hide:
		node.hide()
	meaning.queue_free()

	# 6. แสดงประโยค SVO ทีละส่วน
	await wait(0.5)
	await show_word(subject, subject_desc)
	await wait(0.5)
	await show_word(verb, verb_desc)
	await wait(0.5)
	await show_word(object, object_desc)

	# 7. จบ Animation
	await wait(2.0)
	await fade_to(sentence_labels, 0.0, 0.5)
	for label in sentence_labels:
		label.hide()

	hint.queue_free()
	intro_playing = false


# ==================================
# Helper Functions
# ==================================

# สร้าง Tween ที่รองรับการข้าม (ถ้าข้ามแล้วจะเล่นเร็วมาก)
func _new_tween() -> Tween:
	var tween := create_tween()
	if skipped:
		tween.set_speed_scale(SKIP_SPEED)
	active_tween = tween
	return tween


func wait(seconds: float) -> void:
	var tween := _new_tween()
	tween.tween_interval(seconds)
	await tween.finished


# Fade หลาย node พร้อมกัน
func fade_to(nodes: Array, alpha: float, duration: float) -> void:
	var tween := _new_tween().set_parallel(true)
	for node in nodes:
		tween.tween_property(node, "modulate:a", alpha, duration)
	await tween.finished


func _style_label(
	label: Label, content: String, pos: Vector2,
	label_size: Vector2, font_size: int, font_color: Color
) -> void:
	label.text = content
	label.position = pos
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func setup_label(
	label: Label, content: String, pos: Vector2,
	label_size: Vector2, font_size: int, font_color: Color
) -> void:
	_style_label(label, content, pos, label_size, font_size, font_color)


func create_label(
	content: String, pos: Vector2, label_size: Vector2,
	font_size: int, font_color: Color
) -> Label:
	var label := Label.new()
	_style_label(label, content, pos, label_size, font_size, font_color)
	sentence_container.add_child(label)
	return label


func show_word(word: Label, description: Label) -> void:
	word.modulate.a = 0.0
	description.modulate.a = 0.0
	word.show()
	description.show()
	await fade_to([word, description], 1.0, 0.8)


# ==================================
# Interactive Learning
# ==================================

func start_interaction() -> void:
	interaction_ui.show()
	instruction.text = "Can you create your own sentence?"
	set_feedback("")
	check_button.disabled = false

	for slot_name in slots:
		selected_words[slot_name] = ""
		slots[slot_name].text = SLOT_DEFAULT_TEXT[slot_name]

	# ลบตัวเลือกเก่า
	for child in word_options.get_children():
		child.queue_free()

	# สุ่มลำดับปุ่มคำศัพท์ทุกครั้งที่เริ่มรอบใหม่
	var words: Array = WORD_DATA.keys()
	words.shuffle()

	for word in words:
		var button := Button.new()
		button.text = word
		button.custom_minimum_size = Vector2(90, 40)
		button.pressed.connect(select_word.bind(word))
		word_options.add_child(button)


func select_word(word: String) -> void:
	var slot_name: String = WORD_DATA[word]
	selected_words[slot_name] = word
	slots[slot_name].text = word
	set_feedback("")


func clear_slot(slot_name: String) -> void:
	selected_words[slot_name] = ""
	slots[slot_name].text = SLOT_DEFAULT_TEXT[slot_name]
	set_feedback("")


func check_answer() -> void:
	if "" in selected_words.values():
		set_feedback("Please fill all three slots.", COLOR_WRONG)
		return

	instruction.text = "%s %s %s." % [
		selected_words["subject"],
		selected_words["verb"],
		selected_words["object"],
	]
	set_feedback("Correct! You created a sentence!", COLOR_CORRECT)
	check_button.disabled = true
	lesson_completed.emit()


func set_feedback(message: String, color: Color = Color.WHITE) -> void:
	feedback.text = message
	feedback.add_theme_color_override("font_color", color)

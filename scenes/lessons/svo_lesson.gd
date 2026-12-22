extends Node2D

signal lesson_completed

# ==================================
# Constants (ธีมเดียวกับ spell_casting.gd)
# ==================================

const COLOR_BG_TOP := Color("#070514")
const COLOR_BG_BOTTOM := Color("#1B1240")
const COLOR_GOLD := Color("#FFE28A")
const COLOR_SUBJECT := Color("#8EC5FF")
const COLOR_VERB := Color("#7CE5B5")
const COLOR_OBJECT := Color("#F5C477")
const COLOR_LETTER := Color("#C5A5FF")
const COLOR_CORRECT := Color("#7CE5B5")
const COLOR_WRONG := Color("#FF8E8E")
const COLOR_HINT := Color(0.88, 0.85, 1.0, 0.72)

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

const INTRO_WORDS := [
	{"text": "I",    "letters": "I"},
	{"text": "find", "letters": "Find"},
	{"text": "a",    "letters": "a"},
	{"text": "star", "letters": "Star"},
]

const LETTER_CELL := 44.0
const LETTER_START_GAP := 54.0
const WORD_GAP := 32.0

const INTRO_Y := -72.0
const MEANING_Y := 18.0

const SVO_WIDTHS := [130.0, 130.0, 175.0]
const SVO_GAP := 22.0
const SVO_Y := -64.0
const SVO_DESC_Y := 12.0

const HINT_Y := 145.0
const SKIP_SPEED := 100.0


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
var svo_cards: Array[Panel] = []
var selected_words := {"subject": "", "verb": "", "object": ""}

var backdrop_layer: CanvasLayer
var stars: Array[Dictionary] = []
var time_passed := 0.0

var intro_playing := false
var skipped := false
var active_tween: Tween


# ==================================
# Ready & Process
# ==================================

func _ready() -> void:
	interaction_ui.hide()

	_build_backdrop()
	_center_container()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_layout_interaction_ui()

	_connect_ui_signals()
	_setup_sentence_labels()
	_build_intro_labels()

	await play_intro()
	start_interaction()


func _on_viewport_resized() -> void:
	_center_container()
	_layout_stars()


func _process(delta: float) -> void:
	time_passed += delta
	if not backdrop_layer or not is_instance_valid(backdrop_layer):
		return
	for s in stars:
		var node: ColorRect = s["node"]
		if not is_instance_valid(node):
			continue
		var wave := 0.5 + 0.5 * sin(time_passed * s["speed"] + s["phase"])
		node.color.a = s["base_a"] * (0.4 + 0.6 * wave)

# ==================================
# Backdrop (พื้นหลังเวทมนตร์เฉพาะช่วงสอน)
# ==================================

func _build_backdrop() -> void:
	backdrop_layer = CanvasLayer.new()
	backdrop_layer.layer = -10
	add_child(backdrop_layer)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([COLOR_BG_TOP, COLOR_BG_BOTTOM])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)

	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop_layer.add_child(bg)

	var screen := get_viewport_rect().size
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 50:
		var s := ColorRect.new()
		var sz := rng.randf_range(1.5, 3.6)
		s.size = Vector2(sz, sz)
		s.color = Color(1, 1, 1, rng.randf_range(0.15, 0.8))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop_layer.add_child(s)
		stars.append({
			"node": s,
			"rx": rng.randf(),
			"ry": rng.randf(),
			"position": Vector2(rng.randf_range(0, screen.x), rng.randf_range(0, screen.y)),
			"speed": rng.randf_range(1.2, 3.4),
			"phase": rng.randf_range(0, TAU),
			"base_a": s.color.a,
		})
	_layout_stars()


func _layout_stars() -> void:
	var screen := get_viewport_rect().size
	for s in stars:
		s["node"].position = Vector2(s["rx"] * screen.x, s["ry"] * screen.y)


# ==================================
# Skip Input
# ==================================

func _unhandled_input(event: InputEvent) -> void:
	if not intro_playing or skipped:
		return

	var pressed := false
	if event.is_action_pressed("ui_accept"):
		pressed = true
	elif event is InputEventMouseButton and event.pressed:
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true

	if pressed:
		skipped = true
		if active_tween and active_tween.is_valid():
			active_tween.set_speed_scale(SKIP_SPEED)
		get_viewport().set_input_as_handled()


# ==================================
# Layout
# ==================================

func _center_container() -> void:
	var screen_center := get_viewport_rect().size / 2.0
	var world_center := get_canvas_transform().affine_inverse() * screen_center
	sentence_container.global_position = world_center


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
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _make_card_box(Color(0.08, 0.05, 0.20, 0.92), COLOR_LETTER, 20))

	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 16
	vbox.offset_top = 16
	vbox.offset_right = -16
	vbox.offset_bottom = -16
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER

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
	var roles := [
		{"node": subject, "desc": subject_desc, "word": "I", "desc_txt": "ประธาน\nผู้กระทำ", "color": COLOR_SUBJECT, "x": xs[0], "w": SVO_WIDTHS[0]},
		{"node": verb, "desc": verb_desc, "word": "find", "desc_txt": "กริยา\nการกระทำ", "color": COLOR_VERB, "x": xs[1], "w": SVO_WIDTHS[1]},
		{"node": object, "desc": object_desc, "word": "a star.", "desc_txt": "กรรม\nสิ่งที่ถูกกระทำ", "color": COLOR_OBJECT, "x": xs[2], "w": SVO_WIDTHS[2]},
	]

	for r in roles:
		var card := Panel.new()
		card.position = Vector2(r["x"], SVO_Y - 12.0)
		card.size = Vector2(r["w"], 148.0)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", _make_card_box(Color(0.11, 0.07, 0.26, 0.72), r["color"], 16))
		card.modulate.a = 0.0
		card.hide()
		sentence_container.add_child(card)
		svo_cards.append(card)

		_style_label(r["node"], r["word"], Vector2(r["x"], SVO_Y), Vector2(r["w"], 50), 32, r["color"], true)
		_style_label(r["desc"], r["desc_txt"], Vector2(r["x"], SVO_DESC_Y), Vector2(r["w"], 66), 17, Color(0.95, 0.94, 1.0), false)

	for lbl in sentence_labels:
		lbl.hide()


func _build_intro_labels() -> void:
	var widths: Array = []
	var total_letters := 0
	for word_data in INTRO_WORDS:
		var count: int = word_data["letters"].length()
		widths.append(count * LETTER_CELL)
		total_letters += count

	var word_xs := _row_positions(widths, WORD_GAP)
	var start_x := -((total_letters - 1) * LETTER_START_GAP + LETTER_CELL) / 2.0
	var index := 0

	for i in range(INTRO_WORDS.size()):
		var word_data: Dictionary = INTRO_WORDS[i]

		for j in range(word_data["letters"].length()):
			var letter := create_label(
				word_data["letters"][j],
				Vector2(start_x + index * LETTER_START_GAP, INTRO_Y),
				Vector2(LETTER_CELL, 60), 32, COLOR_LETTER, true
			)
			letter.set_meta("target", Vector2(word_xs[i] + j * LETTER_CELL, INTRO_Y))
			letter.hide()
			letters.append(letter)
			index += 1

		var word := create_label(
			word_data["text"],
			Vector2(word_xs[i], INTRO_Y),
			Vector2(widths[i], 60), 36, COLOR_GOLD, true
		)
		word.hide()
		word_labels.append(word)


func _connect_ui_signals() -> void:
	for slot_name in slots:
		slots[slot_name].pressed.connect(clear_slot.bind(slot_name))
	check_button.pressed.connect(check_answer)


# ==================================
# Intro Animation (ปรับจังหวะและเอฟเฟกต์)
# ==================================

func play_intro() -> void:
	intro_playing = true

	var hint := create_label(
		"กด Space หรือคลิกเพื่อข้าม",
		Vector2(-160, HINT_Y), Vector2(320, 30), 15, COLOR_HINT, false
	)

	await wait(0.8)

	# 1. เศษอักษรลอยขึ้นทีละตัว
	for letter in letters:
		letter.modulate.a = 0.0
		letter.position.y = INTRO_Y + 14.0
		letter.show()
		var t := _new_tween().set_parallel(true)
		t.tween_property(letter, "modulate:a", 1.0, 0.35)
		t.tween_property(letter, "position:y", INTRO_Y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await t.finished
		await wait(0.1)

	# 2. รวมอักษรเป็นกลุ่มคำ
	await wait(0.4)
	var merge_tween := _new_tween().set_parallel(true)
	for letter in letters:
		merge_tween.tween_property(letter, "position", letter.get_meta("target"), 0.85) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await merge_tween.finished

	# 3. ผสานเป็นคำสีทองพร้อม pop เบา ๆ
	await wait(0.35)
	await fade_to(letters, 0.0, 0.3)
	for letter in letters:
		letter.hide()

	for word in word_labels:
		word.modulate.a = 0.0
		word.pivot_offset = word.size / 2.0
		word.scale = Vector2(0.85, 0.85)
		word.show()
		var wt := _new_tween().set_parallel(true)
		wt.tween_property(word, "modulate:a", 1.0, 0.35)
		wt.tween_property(word, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await wt.finished
		await wait(0.12)

	# 4. ความหมายภาษาไทย
	await wait(0.6)
	var meaning := create_label(
		"ฉันค้นพบดวงดาวหนึ่งดวง",
		Vector2(-190, MEANING_Y), Vector2(380, 42), 21, Color(0.95, 0.93, 1.0), true
	)
	meaning.modulate.a = 0.0
	await fade_to([meaning], 1.0, 0.65)
	await wait(1.7)

	# 5. เฟดออกก่อนเข้าโครงสร้าง S-V-O
	var to_hide: Array = word_labels.duplicate()
	to_hide.append(meaning)
	await fade_to(to_hide, 0.0, 0.4)
	for node in to_hide:
		node.hide()
	meaning.queue_free()

	# 6. เปิดการ์ด S - V - O ทีละส่วน
	await wait(0.35)
	for i in 3:
		await _show_svo_part(i)
		await wait(0.35)

# 7. ปิด Intro อย่างนุ่มนวล
	await wait(1.7)
	var outro_nodes: Array = []
	outro_nodes.append_array(sentence_labels)
	outro_nodes.append_array(svo_cards)
	await fade_to(outro_nodes, 0.0, 0.5)
	for n in outro_nodes:
		n.hide()

	hint.queue_free()
	sentence_container.hide()
	intro_playing = false


func _show_svo_part(index: int) -> void:
	var card: Panel = svo_cards[index]
	var word_lbl: Label = [subject, verb, object][index]
	var desc_lbl: Label = [subject_desc, verb_desc, object_desc][index]

	card.modulate.a = 0.0
	word_lbl.modulate.a = 0.0
	desc_lbl.modulate.a = 0.0
	card.show()
	word_lbl.show()
	desc_lbl.show()

	var t := _new_tween().set_parallel(true)
	t.tween_property(card, "modulate:a", 1.0, 0.55)
	t.tween_property(word_lbl, "modulate:a", 1.0, 0.55)
	t.tween_property(desc_lbl, "modulate:a", 1.0, 0.65)
	await t.finished

# ==================================
# Helper Functions
# ==================================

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


func fade_to(nodes: Array, alpha: float, duration: float) -> void:
	var tween := _new_tween().set_parallel(true)
	for node in nodes:
		tween.tween_property(node, "modulate:a", alpha, duration)
	await tween.finished


func _make_card_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(border.r, border.g, border.b, 0.65)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	return s


func _style_label(
	lbl: Label, content: String, pos: Vector2,
	label_size: Vector2, font_size: int, font_color: Color, glow := false
) -> void:
	lbl.text = content
	lbl.position = pos
	lbl.size = label_size
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", font_color)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if glow:
		lbl.add_theme_color_override("font_shadow_color", Color(font_color.r, font_color.g, font_color.b, 0.35))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 0)
		lbl.add_theme_constant_override("shadow_outline_size", 8)


func setup_label(
	lbl: Label, content: String, pos: Vector2,
	label_size: Vector2, font_size: int, font_color: Color
) -> void:
	_style_label(lbl, content, pos, label_size, font_size, font_color, false)


func create_label(
	content: String, pos: Vector2, label_size: Vector2,
	font_size: int, font_color: Color, glow := false
) -> Label:
	var lbl := Label.new()
	_style_label(lbl, content, pos, label_size, font_size, font_color, glow)
	sentence_container.add_child(lbl)
	return lbl

func start_interaction() -> void:
	stars.clear()
	if backdrop_layer and is_instance_valid(backdrop_layer):
		backdrop_layer.queue_free()
		backdrop_layer = null
	set_process(false)
	_start_grammar_lesson()


func _start_grammar_lesson() -> void:
	var lesson := preload("res://scenes/academy/wordspace/lesson_subject_verb.gd").new()
	lesson.completed.connect(func():
		lesson.queue_free()
		_start_spell_casting())
	add_child(lesson)

func _start_spell_casting() -> void:
	var spell := preload("res://scenes/academy/wordspace/spell_casting.gd").new()
	spell.completed.connect(func():
		lesson_completed.emit()
		get_tree().change_scene_to_file("res://scenes/academy/courtyard/academy_courtyard.tscn"))
	add_child(spell)

func clear_slot(_slot_name: String) -> void:
	pass


func check_answer() -> void:
	pass

extends CanvasLayer
# บทเรียนแรก: ประธาน + กริยา + กรรม (สอน -> ฝึก -> สร้างเอง)

signal completed

const BG_TOP := Color("#070514")
const BG_BOTTOM := Color("#1B1240")
const GOLD := Color("#FFE28A")
const PURPLE := Color("#C5A5FF")
const CYAN := Color("#8EC5FF")
const CORRECT := Color("#7CE5B5")
const WRONG := Color("#FF8E8E")
const HINT := Color(0.88, 0.85, 1.0, 0.72)

# [คำ, ความหมาย, คำอธิบาย, เติม s ไหม]
const SUBJECTS := [
	["I", "ฉัน", "ใช้พูดถึงตัวเอง", false],
	["You", "คุณ / พวกคุณ", "คนที่เรากำลังคุยด้วย", false],
	["We", "พวกเรา", "ตัวเรารวมกับคนอื่น", false],
	["They", "พวกเขา", "คนหรือของหลายอย่าง", false],
	["He", "เขา (ผู้ชาย)", "ผู้ชายหนึ่งคน", true],
	["She", "เธอ (ผู้หญิง)", "ผู้หญิงหนึ่งคน", true],
	["It", "มัน", "สัตว์หรือสิ่งของหนึ่งอย่าง", true],
]
# [กริยา, กริยาเติม s, ความหมาย, กรรม]
const VERBS := [
	["find", "finds", "พบ", "a star"],
	["read", "reads", "อ่าน", "a book"],
	["like", "likes", "ชอบ", "apples"],
	["drink", "drinks", "ดื่ม", "water"],
	["have", "has", "มี", "a wand"],
]
# [ประธาน, ลำดับกริยา]
const QUIZ := [[0, 0], [3, 1], [5, 1], [2, 2], [6, 3], [4, 4]]

var box: VBoxContainer
var stage_card: PanelContainer
var stars: Array[Dictionary] = []
var time_passed := 0.0
var quiz_index := 0
var pick_s := -1
var pick_v := -1
var _set_info: Callable


func _ready() -> void:
	_build_backdrop()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(center)

	stage_card = PanelContainer.new()
	stage_card.custom_minimum_size = Vector2(680, 0)
	stage_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_card.add_theme_stylebox_override(
		"panel",
		_box(Color(0.08, 0.05, 0.20, 0.88), PURPLE, 2, 24)
	)
	center.add_child(stage_card)

	var inner_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner_margin.add_theme_constant_override("margin_" + side, 28)
	stage_card.add_child(inner_margin)

	box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	inner_margin.add_child(box)

	get_viewport().size_changed.connect(_layout_stars)
	_teach_subjects()


func _process(delta: float) -> void:
	time_passed += delta
	for s in stars:
		var node: ColorRect = s["node"]
		if not is_instance_valid(node):
			continue
		var wave := 0.5 + 0.5 * sin(time_passed * s["speed"] + s["phase"])
		node.color.a = s["base_a"] * (0.4 + 0.6 * wave)


func _build_backdrop() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([BG_TOP, BG_BOTTOM])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)

	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 48:
		var s := ColorRect.new()
		var sz := rng.randf_range(1.5, 3.6)
		s.size = Vector2(sz, sz)
		s.color = Color(1, 1, 1, rng.randf_range(0.15, 0.8))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(s)
		stars.append({
			"node": s,
			"rx": rng.randf(),
			"ry": rng.randf(),
			"speed": rng.randf_range(1.2, 3.4),
			"phase": rng.randf_range(0, TAU),
			"base_a": s.color.a,
		})
	_layout_stars()


func _layout_stars() -> void:
	var screen := get_viewport().get_visible_rect().size
	for s in stars:
		var node: ColorRect = s["node"]
		if is_instance_valid(node):
			node.position = Vector2(s["rx"] * screen.x, s["ry"] * screen.y)


# ---------- ขั้นที่ 1: รู้จักประธาน ----------
func _teach_subjects() -> void:
	_clear()
	_badge("STEP 1 / 5  •  SUBJECT", CYAN)
	_text("Subject (ประธาน) คือ ผู้กระทำ", 30, GOLD, true)
	_text("แตะผลึกให้ครบทุกดวงเพื่อรู้จักความหมาย", 17, PURPLE)

	var row := _row()
	_info_panel("เลือกผลึกประธานด้านบนเพื่อดูความหมาย", PURPLE)
	var next := _action_button("เรียนกริยาต่อ", _teach_verbs)
	next.disabled = true
	var seen := {}

	for s in SUBJECTS:
		var b := _orb_button(s[0], row, CYAN)
		b.toggle_mode = true
		b.pressed.connect(func():
			_set_info.call("%s = %s  •  %s" % [s[0], s[1], s[2]], CYAN)
			seen[s[0]] = true
			next.disabled = seen.size() < SUBJECTS.size()
			_pop(b))


# ---------- ขั้นที่ 2: รู้จักกริยา ----------
func _teach_verbs() -> void:
	_clear()
	_badge("STEP 2 / 5  •  VERB & OBJECT", CORRECT)
	_text("Verb (กริยา) คือ การกระทำ", 30, GOLD, true)
	_text("Object (กรรม) คือ สิ่งที่ถูกกระทำ  •  แตะกริยาเพื่อดูตัวอย่าง", 17, PURPLE)

	var row := _row()
	_info_panel("แตะคำกริยาเพื่อดูตัวอย่างประโยค", CORRECT)
	var next := _action_button("เรียนกฎเติม s", _teach_rule)
	next.disabled = true
	var seen := {}

	for v in VERBS:
		var b := _orb_button(v[0], row, CORRECT)
		b.toggle_mode = true
		b.pressed.connect(func():
			_set_info.call("%s = %s\nI %s %s." % [v[0], v[2], v[0], v[3]], CORRECT)
			seen[v[0]] = true
			next.disabled = seen.size() < VERBS.size()
			_pop(b))


# ---------- ขั้นที่ 3: กฎ ----------
func _teach_rule() -> void:
	_clear()
	_badge("STEP 3 / 5  •  SPELL RULE", GOLD)
	_text("ประธานเปลี่ยน กริยาอาจเปลี่ยน", 30, GOLD, true)

	var rule_card := PanelContainer.new()
	rule_card.add_theme_stylebox_override(
		"panel",
		_box(Color(0.12, 0.08, 0.28, 0.9), PURPLE, 1, 18)
	)
	box.add_child(rule_card)

	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	rule_card.add_child(pad)

	var rule_box := VBoxContainer.new()
	rule_box.add_theme_constant_override("separation", 10)
	pad.add_child(rule_box)

	var l1 := Label.new()
	l1.text = "I / You / We / They   +   find"
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 24)
	l1.add_theme_color_override("font_color", CYAN)
	rule_box.add_child(l1)

	var l2 := Label.new()
	l2.text = "He / She / It   +   finds  (เติม s)"
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 24)
	l2.add_theme_color_override("font_color", CORRECT)
	rule_box.add_child(l2)

	var l3 := Label.new()
	l3.text = "ยกเว้น: have จะเปลี่ยนเป็น has"
	l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l3.add_theme_font_size_override("font_size", 18)
	l3.add_theme_color_override("font_color", GOLD)
	rule_box.add_child(l3)

	_action_button("✦ ลองฝึกร่ายเวท ✦", _quiz)


# ---------- ขั้นที่ 4: ฝึกพร้อมคำอธิบาย ----------
func _quiz() -> void:
	_clear()
	var s: Array = SUBJECTS[QUIZ[quiz_index][0]]
	var v: Array = VERBS[QUIZ[quiz_index][1]]
	var answer: String = v[1] if s[3] else v[0]

	_badge("ฝึกที่ %d / %d" % [quiz_index + 1, QUIZ.size()], PURPLE)
	_text("%s  ____  %s." % [s[0], v[3]], 36, GOLD, true)
	_text("%s%s %s" % [s[1], v[2], v[3]], 20, HINT)

	var row := _row()
	_info_panel("เลือกคำกริยาให้สอดคล้องกับประธาน", PURPLE)
	var next := _action_button("ต่อไป", func():
		quiz_index += 1
		if quiz_index < QUIZ.size():
			_quiz()
		else:
			_free_build())
	next.disabled = true

	for choice in [v[0], v[1]]:
		var b := _orb_button(choice, row, GOLD)
		b.pressed.connect(func():
			if choice == answer:
				b.add_theme_stylebox_override("normal", _box(Color(0.11, 0.30, 0.24, 0.95), CORRECT, 2, 26))
				_set_info.call("ถูกต้อง! %s %s %s." % [s[0], answer, v[3]], CORRECT)
				next.disabled = false
				_pop(b)
			else:
				b.add_theme_stylebox_override("normal", _box(Color(0.32, 0.11, 0.16, 0.95), WRONG, 2, 26))
				_set_info.call("ลองอีกครั้ง: ดูว่า %s อยู่กลุ่มที่กริยาต้องเติม s หรือไม่" % s[0], WRONG)
				_shake(b))


# ---------- ขั้นที่ 5: สร้างประโยคเอง ----------
func _free_build() -> void:
	_clear()
	pick_s = -1
	pick_v = -1

	_badge("STEP 5 / 5  •  FORGE SENTENCE", GOLD)
	_text("สร้างประโยคของเจ้าเอง", 30, GOLD, true)
	_text("เลือกประธานและกริยา", 17, PURPLE)

	var s_row := _row()
	var v_row := _row()
	_info_panel("ประโยคของเจ้าจะปรากฏที่นี่", GOLD)
	var done := _action_button("✦ จบบทเรียน ✦", func(): completed.emit())
	done.disabled = true

	var refresh := func():
		if pick_s < 0 or pick_v < 0:
			return
		var s: Array = SUBJECTS[pick_s]
		var v: Array = VERBS[pick_v]
		if s[0] == "It" and v[0] == "read":
			_set_info.call("ปกติ \"มัน\" อ่านหนังสือไม่ได้ ลองกริยาอื่น", WRONG)
			done.disabled = true
			return
		var sentence := "%s %s %s." % [s[0], v[1] if s[3] else v[0], v[3]]
		_set_info.call(sentence, GOLD)
		done.disabled = false

	var s_group := ButtonGroup.new()
	var v_group := ButtonGroup.new()
	for i in SUBJECTS.size():
		var b := _orb_button(SUBJECTS[i][0], s_row, CYAN)
		b.toggle_mode = true
		b.button_group = s_group
		b.pressed.connect(func():
			pick_s = i
			refresh.call()
			_pop(b))

	for i in VERBS.size():
		var b := _orb_button(VERBS[i][0], v_row, CORRECT)
		b.toggle_mode = true
		b.button_group = v_group
		b.pressed.connect(func():
			pick_v = i
			refresh.call()
			_pop(b))


# ---------- ตัวช่วย ----------
func _clear() -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	stage_card.modulate.a = 0.35
	var t := create_tween()
	t.tween_property(stage_card, "modulate:a", 1.0, 0.25)


func _badge(value: String, accent: Color) -> void:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override(
		"panel",
		_box(Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.35, 0.85), accent, 1, 999)
	)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 4)
	m.add_theme_constant_override("margin_bottom", 4)
	pill.add_child(m)

	var lbl := Label.new()
	lbl.text = value
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", accent)
	m.add_child(lbl)
	box.add_child(pill)


func _text(value: String, size: int, color: Color, glow := false) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if glow:
		label.add_theme_color_override("font_shadow_color", Color(color.r, color.g, color.b, 0.35))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 0)
		label.add_theme_constant_override("shadow_outline_size", 8)
	box.add_child(label)
	return label


func _info_panel(initial_text: String, accent: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 76)
	card.add_theme_stylebox_override(
		"panel",
		_box(Color(0.06, 0.04, 0.16, 0.9), Color(accent.r, accent.g, accent.b, 0.45), 1, 16)
	)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	card.add_child(m)

	var lbl := Label.new()
	lbl.text = initial_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	m.add_child(lbl)

	_set_info = func(txt: String, col: Color):
		lbl.text = txt
		lbl.add_theme_color_override("font_color", col)
		card.add_theme_stylebox_override(
			"panel",
			_box(Color(0.06, 0.04, 0.16, 0.92), col, 2, 16)
		)
		_pop(card)

	box.add_child(card)
	return card


func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	box.add_child(row)
	return row


func _orb_button(value: String, parent: Node, accent: Color) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(96, 52)
	b.pivot_offset = Vector2(48, 26)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_stylebox_override("normal", _box(Color(0.14, 0.10, 0.30, 0.88), accent, 2, 26))
	b.add_theme_stylebox_override("hover", _box(Color(0.24, 0.16, 0.46, 0.96), GOLD, 2, 26))
	b.add_theme_stylebox_override("pressed", _box(Color(0.36, 0.24, 0.62, 1.0), GOLD, 3, 26))
	b.add_theme_stylebox_override("focus", _box(Color(0.22, 0.15, 0.44, 0.95), GOLD, 2, 26))
	parent.add_child(b)
	return b


func _action_button(value: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(220, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pivot_offset = Vector2(110, 28)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.32))
	b.add_theme_stylebox_override("normal", _box(Color("#25194D"), PURPLE, 2, 28))
	b.add_theme_stylebox_override("hover", _box(Color("#36256D"), GOLD, 2, 28))
	b.add_theme_stylebox_override("pressed", _box(Color("#4B338C"), GOLD, 3, 28))
	b.add_theme_stylebox_override("disabled", _box(Color(0.10, 0.08, 0.20, 0.55), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.25), 1, 28))
	b.pressed.connect(action)
	box.add_child(b)
	return b


func _box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	return s


func _pop(node: Control) -> void:
	node.pivot_offset = node.size / 2.0
	var t := create_tween()
	t.tween_property(node, "scale", Vector2(1.07, 1.07), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _shake(node: Control) -> void:
	var base_x := node.position.x
	var t := create_tween()
	t.tween_property(node, "position:x", base_x - 8, 0.05)
	t.tween_property(node, "position:x", base_x + 8, 0.05)
	t.tween_property(node, "position:x", base_x - 5, 0.05)
	t.tween_property(node, "position:x", base_x, 0.05)

extends CanvasLayer

signal completed

const GOLD := Color("#FFE28A")
const PURPLE := Color("#C5A5FF")
const CYAN := Color("#8EC5FF")
const DEEP_BG_TOP := Color("#070514")
const DEEP_BG_BOTTOM := Color("#1B1240")
const CHARGE_TIME := 1.6

var spells := [
	{
		"words": ["I", "find", "a", "star"],
		"gather": "STAR",
		"meaning": "เศษความทรงจำ: ฉันพบดวงดาวหนึ่งดวง",
		"voice": "รวบรวมเศษอักษรที่ยังหลงเหลือ เพื่อปลุกความหมายแรก",
		"action": "✦ ปลุกถ้อยคำ ✦",
		"after": "อักษรผสานกันเป็นภาพจริง Word Crystal สั่นไหวเบา ๆ",
	},
	{
		"words": ["I", "am", "a", "student"],
		"gather": "STUDENT",
		"meaning": "บทบาทแรก: ฉันเป็นนักเรียน",
		"voice": "\"เมื่อเจ้าเริ่มเข้าใจสิ่งที่อยู่รอบตัว... แล้วเจ้าล่ะ คือใคร?\"",
		"action": "✦ จารึกบทบาท ✦",
		"after": "ถ้อยคำทิ้งร่องรอยไว้ในแสง เงาของเจ้าเริ่มมีเค้าโครง",
	},
	{
		"words": ["I", "am", "a", "learner"],
		"gather": "LEARNER",
		"meaning": "เจตจำนง: ฉันเป็นผู้เรียนรู้",
		"voice": "\"ตำแหน่งเป็นเพียงจุดเริ่ม แต่การเป็นผู้เรียนรู้คือสิ่งที่เจ้าเลือก\"",
		"action": "✦ ผนึกถ้อยคำ ✦",
		"after": "แสงสีทองห่อหุ้มร่าง Wisp ถ้อยคำเริ่มจับตัวชัดเจนขึ้น",
	},
	{
		"words": ["I", "am"],
		"gather": "",
		"meaning": "",
		"voice": "จงเอ่ยนามที่เจ้าจะใช้เรียกตัวเอง",
		"action": "✦ ขานนาม ✦",
		"after": "นามของเจ้าผสานกับแสง เตรียมก้าวสู่ Spellcraft Academy",
	},
]

var spell_index := 0
var words: Array = []
var next_index := 0
var charging := false
var power := 0.0
var player_name := ""
var time_passed := 0.0

var screen: Vector2
var root: Control
var stage: Control          # ของชั่วคราวในแต่ละขั้น
var crystal_group: Node2D
var crystal_core: Polygon2D
var crystal_glow: Polygon2D
var magic_ring: Node2D
var wisp_group: Node2D
var wisp: Polygon2D
var wisp_glow: Polygon2D
var voice: Label
var line: Label
var hint: Label
var bar: ProgressBar
var cast_btn: Button
var stars: Array[Dictionary] = []


func _ready() -> void:
	screen = get_viewport().get_visible_rect().size
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_build_background()
	_build_crystal()
	_build_wisp()

	voice = _label(0.05, 22, PURPLE, true)
	line = _label(0.39, 38, GOLD, true)
	hint = _label(0.92, 16, Color(0.88, 0.85, 1.0, 0.8), false)

	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)

	_start_spell()


# ---------- สร้างฉากหลัง คริสตัล และดวงวิญญาณเวท ----------

func _build_background() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([DEEP_BG_TOP, DEEP_BG_BOTTOM])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 55:
		var s := ColorRect.new()
		var sz := rng.randf_range(1.5, 3.8)
		s.size = Vector2(sz, sz)
		s.position = Vector2(rng.randf_range(0, screen.x), rng.randf_range(0, screen.y))
		s.color = Color(1, 1, 1, rng.randf_range(0.15, 0.85))
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(s)
		stars.append({
			"node": s,
			"speed": rng.randf_range(1.2, 3.5),
			"phase": rng.randf_range(0, TAU),
			"base_a": s.color.a
		})


func _build_crystal() -> void:
	crystal_group = Node2D.new()
	crystal_group.position = Vector2(screen.x / 2.0, screen.y * 0.23)
	root.add_child(crystal_group)

	magic_ring = Node2D.new()
	magic_ring.modulate = Color(CYAN.r, CYAN.g, CYAN.b, 0.25)
	crystal_group.add_child(magic_ring)
	var ring_pts: Array[Vector2] = []
	for i in 8:
		var ang := TAU * i / 8.0
		ring_pts.append(Vector2.from_angle(ang) * 78.0)
	var outer := Line2D.new()
	outer.points = PackedVector2Array(ring_pts + [ring_pts[0]])
	outer.width = 1.5
	outer.default_color = CYAN
	magic_ring.add_child(outer)

	var inner := Line2D.new()
	var sq_pts: Array[Vector2] = [Vector2(0, -64), Vector2(64, 0), Vector2(0, 64), Vector2(-64, 0), Vector2(0, -64)]
	inner.points = PackedVector2Array(sq_pts)
	inner.width = 1.0
	inner.default_color = PURPLE
	magic_ring.add_child(inner)

	crystal_glow = Polygon2D.new()
	crystal_glow.polygon = PackedVector2Array(_circle_pts(60.0, 28))
	crystal_glow.color = Color(CYAN.r, CYAN.g, CYAN.b, 0.14)
	crystal_group.add_child(crystal_glow)

	crystal_core = Polygon2D.new()
	crystal_core.polygon = PackedVector2Array([
		Vector2(0, -56), Vector2(30, -8), Vector2(22, 18),
		Vector2(0, 56), Vector2(-22, 18), Vector2(-30, -8)
	])
	crystal_core.color = CYAN
	crystal_group.add_child(crystal_core)

	var highlight := Polygon2D.new()
	highlight.polygon = PackedVector2Array([Vector2(0, -56), Vector2(30, -8), Vector2(0, 0), Vector2(-10, -18)])
	highlight.color = Color(1, 1, 1, 0.35)
	crystal_group.add_child(highlight)

	var shadow := Polygon2D.new()
	shadow.polygon = PackedVector2Array([Vector2(0, 0), Vector2(22, 18), Vector2(0, 56), Vector2(-22, 18)])
	shadow.color = Color("#2C5BA8", 0.45)
	crystal_group.add_child(shadow)

	crystal_group.modulate.a = 0.25


func _build_wisp() -> void:
	wisp_group = Node2D.new()
	wisp_group.position = Vector2(screen.x / 2.0, screen.y * 0.80)
	root.add_child(wisp_group)

	wisp_glow = Polygon2D.new()
	wisp_glow.polygon = PackedVector2Array(_circle_pts(36.0, 24))
	wisp_glow.color = Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.25)
	wisp_group.add_child(wisp_glow)

	wisp = Polygon2D.new()
	wisp.polygon = PackedVector2Array(_circle_pts(15.0, 24))
	wisp.color = PURPLE
	wisp_group.add_child(wisp)

	var core := Polygon2D.new()
	core.polygon = PackedVector2Array(_circle_pts(7.0, 16))
	core.color = Color(1, 1, 1, 0.9)
	wisp_group.add_child(core)


# ---------- ลูปแอนิเมชันและระบบเกม ----------

func _process(delta: float) -> void:
	time_passed += delta

	for s in stars:
		var node: ColorRect = s["node"]
		var wave := 0.5 + 0.5 * sin(time_passed * s["speed"] + s["phase"])
		node.color.a = s["base_a"] * (0.4 + 0.6 * wave)

	if crystal_group:
		crystal_group.position.y = screen.y * 0.23 + sin(time_passed * 1.4) * 6.0
		magic_ring.rotation += delta * (0.25 + spell_index * 0.06)

	if wisp_group and not charging:
		var breathe := 1.0 + sin(time_passed * 3.0) * 0.06
		wisp_group.position.x = screen.x / 2.0
		wisp_group.position.y = screen.y * 0.80 + cos(time_passed * 2.0) * 4.0
		wisp_group.scale = Vector2.ONE * (1.0 + spell_index * 0.15) * breathe

	if not is_instance_valid(bar) or bar.is_queued_for_deletion():
		return
	power = clampf(power + (delta if charging else -delta * 1.8) / CHARGE_TIME, 0.0, 1.0)
	bar.value = power
	var target_scale := 1.0 + spell_index * 0.15 + power * 1.15
	wisp_group.scale = Vector2.ONE * target_scale
	wisp.color = PURPLE.lerp(GOLD, power)
	wisp_glow.color = Color(wisp.color.r, wisp.color.g, wisp.color.b, 0.28 + power * 0.35)

	if power > 0.05 and charging:
		var shake := power * 4.0
		wisp_group.position = Vector2(
			screen.x / 2.0 + randf_range(-shake, shake),
			screen.y * 0.80 + randf_range(-shake, shake)
		)
	if power >= 1.0:
		_cast()


func _start_spell() -> void:
	_clear_stage()
	var spell: Dictionary = spells[spell_index]
	_fade_text(voice, spell["voice"])
	line.text = ""
	words = spell["words"].duplicate()
	next_index = 0

	if spell["gather"] == "":
		_ask_name()
		return

	var target: String = spell["gather"]
	hint.text = "แตะอักษรที่ลอยอยู่ ตามลำดับให้เป็นคำว่า %s" % target
	var chars: Array = []
	for c in target:
		chars.append(c)
	chars.shuffle()
	for i in chars.size():
		_orb(chars[i], i, chars.size(), _gather.bind(target), true)


func _gather(orb: Button, target: String) -> void:
	if orb.text != target[next_index]:
		_reject(orb, "อักษรนี้ยังไม่ถึงลำดับ")
		return
	next_index += 1
	line.text = target.left(next_index)
	_pop_label(line)
	_absorb(orb)
	if next_index == target.length():
		await get_tree().create_timer(0.8).timeout
		_weave()


func _weave() -> void:
	_clear_stage()
	next_index = 0
	line.text = ""
	hint.text = "ประกอบถ้อยคำตามลำดับ ประธาน → กริยา → ส่วนที่เหลือ"
	var meaning: String = spells[spell_index]["meaning"]
	if meaning != "":
		_fade_text(voice, meaning)
	else:
		_fade_text(voice, "ยืนยันตัวตนของเจ้า: ฉันคือ %s" % player_name)
	var shuffled := words.duplicate()
	shuffled.shuffle()
	for i in shuffled.size():
		_orb(shuffled[i], i, shuffled.size(), _pick_word, false)


func _pick_word(orb: Button) -> void:
	if orb.text != words[next_index]:
		var role: String = ["ประธาน (Subject)", "กริยา (Verb)", "คำต่อจากกริยา", "ส่วนเติมเต็ม"][mini(next_index, 3)]
		_reject(orb, "ถ้อยคำยังไม่ลงตัว... ตอนนี้ต้องการ " + role)
		return
	next_index += 1
	line.text = " ".join(words.slice(0, next_index))
	_pop_label(line)
	_absorb(orb)
	if next_index == words.size():
		line.text += "."
		_prepare_cast()


func _prepare_cast() -> void:
	power = 0.0
	hint.text = "กดปุ่มค้างไว้จนพลังเต็ม"

	bar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.size = Vector2(280, 14)
	bar.position = Vector2((screen.x - 280) / 2.0, screen.y * 0.54)
	bar.add_theme_stylebox_override("background", _box(Color(0.08, 0.06, 0.18, 0.85), Color(PURPLE.r, PURPLE.g, PURPLE.b, 0.5), 1, 7))
	bar.add_theme_stylebox_override("fill", _box(GOLD, Color.WHITE, 0, 7))
	stage.add_child(bar)

	cast_btn = Button.new()
	cast_btn.text = spells[spell_index]["action"]
	cast_btn.size = Vector2(220, 58)
	cast_btn.position = Vector2((screen.x - 220) / 2.0, screen.y * 0.60)
	cast_btn.add_theme_font_size_override("font_size", 22)
	cast_btn.add_theme_color_override("font_color", GOLD)
	cast_btn.add_theme_stylebox_override("normal", _box(Color("#25194D"), PURPLE, 2, 29))
	cast_btn.add_theme_stylebox_override("hover", _box(Color("#36256D"), GOLD, 2, 29))
	cast_btn.add_theme_stylebox_override("pressed", _box(Color("#4B338C"), GOLD, 3, 29))
	cast_btn.button_down.connect(func(): charging = true)
	cast_btn.button_up.connect(func(): charging = false)
	stage.add_child(cast_btn)


func _cast() -> void:
	charging = false
	_clear_stage()
	hint.text = ""

	await _crystal_closeup()    # ตัดภาพไปที่คริสตัล

	_fade_text(voice, spells[spell_index]["after"])
	var target_alpha := 0.25 + 0.18 * (spell_index + 1)
	var tween := create_tween()
	tween.tween_property(crystal_group, "modulate:a", clampf(target_alpha, 0.0, 1.0), 1.0)
	await get_tree().create_timer(2.4).timeout

	spell_index += 1
	if spell_index < spells.size():
		_start_spell()
		return
	wisp.color = GOLD
	wisp_glow.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
	_fade_text(voice, "\"จงรักษาถ้อยคำที่เจ้าได้เรียนรู้เอาไว้ เพราะถ้อยคำคือจุดเริ่มต้นของทุกสิ่ง\"")
	line.text = "%s\nนักเรียนปีหนึ่งแห่ง Spellcraft Academy" % player_name
	await get_tree().create_timer(2.6).timeout
	completed.emit()


func _crystal_closeup() -> void:
	# ฉากมืดเต็มจอ บังทุกอย่างไว้ (ตัดภาพทันที)
	var shot := ColorRect.new()
	shot.color = Color("#030209")
	shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shot)

	# คัดลอกคริสตัลมาขยายกลางจอ
	var big: Node2D = crystal_group.duplicate()
	big.position = screen / 2.0
	big.scale = Vector2.ONE * 2.4
	big.modulate = Color.WHITE
	shot.add_child(big)

	# กระพริบ สว่าง-หรี่ และค่อย ๆ ซูมเข้า
	var blink := big.create_tween().set_loops(5)
	blink.tween_property(big, "modulate", Color(1.8, 1.8, 1.8, 1.0), 0.18)
	blink.tween_property(big, "modulate", Color(0.6, 0.6, 0.8, 0.5), 0.22)
	big.create_tween().tween_property(big, "scale", Vector2.ONE * 2.9, 2.0)

	await blink.finished
	shot.queue_free()    # ตัดกลับฉากเดิม

func _ask_name() -> void:
	hint.text = "พิมพ์ชื่อของเจ้า แล้วกด Enter"
	var input := LineEdit.new()
	input.placeholder_text = "Your name"
	input.max_length = 12
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.size = Vector2(260, 48)
	input.position = Vector2((screen.x - 260) / 2.0, screen.y * 0.55)
	input.add_theme_font_size_override("font_size", 22)
	input.add_theme_color_override("font_color", GOLD)
	input.add_theme_stylebox_override("normal", _box(Color(0.1, 0.07, 0.24, 0.9), PURPLE, 2, 16))
	input.add_theme_stylebox_override("focus", _box(Color(0.14, 0.1, 0.32, 0.95), GOLD, 2, 16))
	input.text_submitted.connect(func(text: String):
		player_name = text.strip_edges()

		if player_name != "":
			GameManager.player_name = player_name
			words.append(player_name)
			_weave()
		)
	stage.add_child(input)
	input.grab_focus()


# ---------- ตัวช่วยตกแต่งและแอนิเมชัน ----------

func _orb(text: String, index: int, total: int, action: Callable, is_char: bool) -> void:
	var orb := Button.new()
	orb.text = text
	var w := 64.0 if is_char else maxf(88.0, text.length() * 18.0 + 36.0)
	var h := 64.0 if is_char else 54.0
	orb.size = Vector2(w, h)
	orb.pivot_offset = orb.size / 2.0
	orb.add_theme_font_size_override("font_size", 26 if is_char else 22)
	orb.add_theme_color_override("font_color", GOLD if is_char else Color.WHITE)
	orb.add_theme_color_override("font_hover_color", GOLD)

	var radius := int(h / 2.0)
	orb.add_theme_stylebox_override("normal", _box(Color(0.14, 0.10, 0.30, 0.85), PURPLE, 2, radius))
	orb.add_theme_stylebox_override("hover", _box(Color(0.24, 0.16, 0.46, 0.95), GOLD, 2, radius))
	orb.add_theme_stylebox_override("pressed", _box(Color(0.35, 0.24, 0.62, 1.0), GOLD, 3, radius))

	var x := screen.x * (index + 1) / (total + 1) - w / 2.0
	var y := screen.y * (0.55 if index % 2 == 0 else 0.66)
	orb.position = Vector2(x, y)
	orb.scale = Vector2.ZERO
	stage.add_child(orb)
	orb.pressed.connect(action.bind(orb))

	var spawn := orb.create_tween()
	spawn.tween_interval(index * 0.06)
	spawn.tween_property(orb, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var float_tween := orb.create_tween().set_loops()
	float_tween.tween_property(orb, "position:y", y - 12.0, 1.1 + index * 0.12).set_trans(Tween.TRANS_SINE)
	float_tween.tween_property(orb, "position:y", y, 1.1 + index * 0.12).set_trans(Tween.TRANS_SINE)
	orb.set_meta("float", float_tween)


func _absorb(orb: Button) -> void:
	orb.disabled = true
	orb.get_meta("float").kill()
	var target := Vector2(screen.x / 2.0 - orb.size.x / 2.0, screen.y * 0.39)
	var tween := orb.create_tween().set_parallel(true)
	tween.tween_property(orb, "position", target, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(orb, "scale", Vector2(0.3, 0.3), 0.38)
	tween.tween_property(orb, "modulate:a", 0.0, 0.38)


func _reject(orb: Button, message: String) -> void:
	hint.text = message
	orb.modulate = Color("#FF7A8A")
	var base_x := orb.position.x
	var shake := orb.create_tween()
	shake.tween_property(orb, "position:x", base_x - 8, 0.05)
	shake.tween_property(orb, "position:x", base_x + 8, 0.05)
	shake.tween_property(orb, "position:x", base_x - 5, 0.05)
	shake.tween_property(orb, "position:x", base_x, 0.05)
	shake.parallel().tween_property(orb, "modulate", Color.WHITE, 0.45)


func _pop_label(lbl: Label) -> void:
	lbl.pivot_offset = lbl.size / 2.0
	var t := lbl.create_tween()
	t.tween_property(lbl, "scale", Vector2(1.12, 1.12), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(lbl, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _fade_text(lbl: Label, new_text: String) -> void:
	lbl.modulate.a = 0.0
	lbl.text = new_text
	lbl.create_tween().tween_property(lbl, "modulate:a", 1.0, 0.5)


func _clear_stage() -> void:
	for child in stage.get_children():
		child.queue_free()


func _box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	return s


func _label(y_ratio: float, font_size: int, color: Color, glow: bool) -> Label:
	var label := Label.new()
	label.position = Vector2(24, screen.y * y_ratio)
	label.size = Vector2(screen.x - 48, 80)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if glow:
		label.add_theme_color_override("font_shadow_color", Color(color.r, color.g, color.b, 0.35))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 0)
		label.add_theme_constant_override("shadow_outline_size", 8)
	root.add_child(label)
	return label


func _circle_pts(radius: float, steps: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for i in steps:
		pts.append(Vector2.from_angle(TAU * i / float(steps)) * radius)
	return pts

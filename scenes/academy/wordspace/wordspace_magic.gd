
extends Node2D

# ==========================================
# WORDSPACE MAGICAL ATMOSPHERE
# ==========================================

@export_group("World Area")
@export var effect_area := Rect2(
	Vector2(-1020, -460),
	Vector2(3704, 1592)
)

@export_group("Fireflies")
@export_range(0, 100) var firefly_amount := 35
@export var firefly_color := Color("#8CEBFF")

@export_group("Magic Particles")
@export_range(0, 100) var magic_amount := 45
@export var magic_color := Color("#B69AFF")

@export_group("Magical Wisps")
@export_range(0, 20) var wisp_amount := 8
@export var wisp_color := Color("#72D9F2")

@export_group("Animation")
@export var movement_speed := 1.0
@export var glow_intensity := 1.0

var rng := RandomNumberGenerator.new()

var fireflies: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var wisps: Array[Dictionary] = []

var elapsed := 0.0


func _ready() -> void:
	rng.randomize()

	create_fireflies()
	create_magic_particles()
	create_wisps()

	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta * movement_speed

	update_fireflies(delta)
	update_magic_particles(delta)
	update_wisps(delta)

	queue_redraw()


# ==========================================
# CREATE EFFECTS
# ==========================================

func random_position() -> Vector2:
	return Vector2(
		rng.randf_range(
			effect_area.position.x,
			effect_area.end.x
		),
		rng.randf_range(
			effect_area.position.y,
			effect_area.end.y
		)
	)


func create_fireflies() -> void:
	fireflies.clear()

	for i in range(firefly_amount):
		fireflies.append({
			"pos": random_position(),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.3, 0.8),
			"radius": rng.randf_range(1.0, 2.0),
			"drift": rng.randf_range(5.0, 15.0)
		})


func create_magic_particles() -> void:
	particles.clear()

	for i in range(magic_amount):
		particles.append({
			"pos": random_position(),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(8.0, 20.0),
			"size": rng.randf_range(1.0, 2.0),
			"sway": rng.randf_range(5.0, 12.0)
		})


func create_wisps() -> void:
	wisps.clear()

	for i in range(wisp_amount):
		wisps.append({
			"pos": random_position(),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.4, 0.8),
			"radius": rng.randf_range(2.0, 3.0)
		})


# ==========================================
# UPDATE ANIMATIONS
# ==========================================

func update_fireflies(delta: float) -> void:
	for f in fireflies:
		f.pos.y -= f.speed * 5.0 * delta * movement_speed
		f.pos.x += sin(elapsed * f.speed + f.phase) * f.drift * delta

		if f.pos.y < effect_area.position.y:
			f.pos.y = effect_area.end.y

		if f.pos.x < effect_area.position.x:
			f.pos.x = effect_area.end.x

		if f.pos.x > effect_area.end.x:
			f.pos.x = effect_area.position.x


func update_magic_particles(delta: float) -> void:
	for p in particles:
		p.pos.y -= p.speed * delta * movement_speed
		p.pos.x += sin(elapsed + p.phase) * p.sway * delta

		if p.pos.y < effect_area.position.y:
			p.pos.y = effect_area.end.y
			p.pos.x = rng.randf_range(
				effect_area.position.x,
				effect_area.end.x
			)


func update_wisps(delta: float) -> void:
	for w in wisps:
		w.pos.y += sin(elapsed * w.speed + w.phase) * 8.0 * delta
		w.pos.x += cos(elapsed * w.speed * 0.7 + w.phase) * 6.0 * delta


# ==========================================
# DRAW EFFECTS
# ==========================================

func draw_glow(pos: Vector2, color: Color, radius: float) -> void:
	var glow := color
	glow.a = 0.08 * glow_intensity

	draw_circle(pos, radius * 3.0, glow)

	glow.a = 0.18 * glow_intensity
	draw_circle(pos, radius * 1.8, glow)

	var core := color
	core.a = 0.9

	draw_circle(pos, radius, core)


func _draw() -> void:
	draw_fireflies()
	draw_magic_particles()
	draw_wisps()


func draw_fireflies() -> void:
	for f in fireflies:
		var pulse := (sin(elapsed * 2.0 + f.phase) + 1.0) / 2.0

		var radius: float = f.radius * (0.7 + pulse * 0.4)

		var color := firefly_color
		color.a = 0.3 + pulse * 0.7

		draw_glow(f.pos, color, radius)


func draw_magic_particles() -> void:
	for p in particles:
		var pulse := (sin(elapsed * 3.0 + p.phase) + 1.0) / 2.0

		var color := magic_color.lerp(
			Color("#E6D9FF"),
			pulse
		)

		color.a = 0.3 + pulse * 0.6

		var size: float = p.size

		# Four-point sparkle
		var pos: Vector2 = p.pos

		draw_line(
			pos + Vector2(-size * 2.0, 0),
			pos + Vector2(size * 2.0, 0),
			color,
			1.0
		)

		draw_line(
			pos + Vector2(0, -size * 2.0),
			pos + Vector2(0, size * 2.0),
			color,
			1.0
		)

		draw_circle(pos, size * 0.6, color)


func draw_wisps() -> void:
	for w in wisps:
		var pulse := (sin(elapsed * 2.0 + w.phase) + 1.0) / 2.0

		var color := wisp_color
		color.a = 0.35 + pulse * 0.5

		draw_glow(
			w.pos,
			color,
			w.radius * (0.8 + pulse * 0.3)
		)

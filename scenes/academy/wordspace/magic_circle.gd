
extends Node2D

@export var radius := 55.0
@export var rune_color := Color("#9670FF")
@export var rotation_speed := 0.12

var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta

	queue_redraw()


func _draw() -> void:
	var pulse := (sin(elapsed * 1.5) + 1.0) / 2.0

	var color := rune_color
	color.a = 0.35 + pulse * 0.35

	# Outer circle
	draw_arc(
		Vector2.ZERO,
		radius,
		0,
		TAU,
		96,
		color,
		1.0
	)

	# Inner circle
	draw_arc(
		Vector2.ZERO,
		radius * 0.75,
		0,
		TAU,
		96,
		color,
		1.0
	)

	# Rune marks
	for i in range(8):
		var angle := TAU * i / 8.0 + elapsed * rotation_speed

		var direction := Vector2(
			cos(angle),
			sin(angle)
		)

		var start := direction * (radius * 0.82)
		var finish := direction * (radius * 0.95)

		draw_line(
			start,
			finish,
			color,
			2.0
		)

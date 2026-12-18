
extends Control

@onready var start_button: Button = $CenterContainer/Content/MenuButton/StartButton
@onready var continue_button: Button = $CenterContainer/Content/MenuButton/ContinueButton
@onready var settings_button: Button = $CenterContainer/Content/MenuButton/SettingsButton
@onready var quit_button: Button = $CenterContainer/Content/MenuButton/QuitButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/academy/courtyard/academy_courtyard.tscn")

func _on_continue_pressed() -> void:
	print("Continue Game")

func _on_settings_pressed() -> void:
	print("Open Settings")

func _on_quit_pressed() -> void:
	get_tree().quit()

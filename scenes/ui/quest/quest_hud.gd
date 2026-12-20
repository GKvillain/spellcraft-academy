extends CanvasLayer

@onready var header_label: Label = $QuestPanel/MarginContainer/VBoxContainer/HeaderLabel
@onready var quest_name: Label = $QuestPanel/MarginContainer/VBoxContainer/QuestName
@onready var description_label: Label = $QuestPanel/MarginContainer/VBoxContainer/DescriptionLabel

@onready var objective_label: Label = $QuestPanel/MarginContainer/VBoxContainer/HBoxContainer/ObjectiveLabel
@onready var progress_label: Label = $QuestPanel/MarginContainer/VBoxContainer/HBoxContainer/ProgressLabel


func _ready() -> void:
	hide()


func set_quest(
	title: String,
	description: String,
	objective: String,
	total: int,
	header: String = "CURRENT QUEST"
) -> void:

	show()

	header_label.text = header
	quest_name.text = title
	description_label.text = description
	objective_label.text = objective

	update_progress(0, total)


func update_progress(current: int, total: int) -> void:

	progress_label.text = str(current) + " / " + str(total)

	if current >= total:
		print("Quest Completed!")
		hide()

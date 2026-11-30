extends Node2D


@onready var cnfrmbtn: Button = $Control/ColorRect/HBoxContainer/cnfrmbtn

@onready var line_edit: LineEdit = $Control/ColorRect/HBoxContainer/LineEdit



func _on_cnfrmbtn_pressed() -> void:
	var pname = line_edit.text
	if pname != "":
		GameStateGlobal.player_name = pname
		get_tree().change_scene_to_file("res://Main/Levels/test_level.tscn")

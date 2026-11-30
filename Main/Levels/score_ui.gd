extends CanvasLayer

@onready var score_a: Label = $Control/PanelContainer/MarginContainer/hbox/HBoxContainer/ScoreA



func _process(_delta: float) -> void:

	if GameStateGlobal.round_message != "":
		score_a.text = GameStateGlobal.round_message
	else:
		score_a.text = str(GameStateGlobal.time_display)
	

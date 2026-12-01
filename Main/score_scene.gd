extends Node2D

@onready var pname: Label = $Control/ColorRect/VBoxContainer/pname


@onready var wintext: Label = $Control/ColorRect/VBoxContainer/wintext

var winner
# Called when the node enters the scene tree for the first time.
var all_scores : Dictionary = {}

func _ready() -> void:
	
	for p in get_tree().get_nodes_in_group("players"):
		var n = p.call("get_pname")
		all_scores[n] = p.call("get_deaths")
	
	calc_result()


func calc_result():
	var min_d = INF

	for player_name in all_scores:
		var deaths = all_scores[player_name]

		if deaths < min_d:
			min_d = deaths
			winner = player_name

	print("Winner is ", winner)
	print("deaths :", min_d)
	
	pname.text = winner

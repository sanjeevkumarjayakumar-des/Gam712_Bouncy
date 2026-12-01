extends Node2D


# Called when the node enters the scene tree for the first time


func _on_boost_area_body_entered(body: Node2D) -> void:
	if body.has_method("Boost"):
		body.call("Boost")


extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):

	if body.is_multiplayer_authority():

		if body.has_method("finish_game"):

			body.finish_game()

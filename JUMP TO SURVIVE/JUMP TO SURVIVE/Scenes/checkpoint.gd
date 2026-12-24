
extends Area3D

@export var checkpoint_number: int = 1

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):

	# Only activate for the locally controlled player
	if body.is_multiplayer_authority():

		if body.has_method("set_checkpoint"):

			body.set_checkpoint(body.global_position)

			print("Checkpoint ", checkpoint_number, " activated!")

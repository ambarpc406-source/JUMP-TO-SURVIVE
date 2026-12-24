
extends CharacterBody3D

@export var speed: float = 8.0
@export var jump_velocity: float = 7.0
@export var gravity: float = 20.0
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var player_mesh: MeshInstance3D = $MeshInstance3D

var pitch: float = 0.0
var checkpoint_position: Vector3
var start_position: Vector3

var target_position: Vector3
var target_yaw: float = 0.0
var target_pitch: float = 0.0

var sync_timer: float = 0.0


func _ready():
	start_position = global_position
	checkpoint_position = start_position
	target_position = global_position

	if is_multiplayer_authority():
		camera.make_current()
		player_mesh.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		camera.current = false
		player_mesh.visible = true


func _unhandled_input(event):
	if not is_multiplayer_authority():
		return

	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * mouse_sensitivity)

			pitch -= event.relative.y * mouse_sensitivity
			pitch = clamp(
				pitch,
				deg_to_rad(-85),
				deg_to_rad(85)
			)

			head.rotation = Vector3(pitch, 0, 0)

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta):
	if not is_multiplayer_authority():
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
        "move_backward"
	)

	var direction = (
		transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	).normalized()

	if direction.length() > 0:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()

	if global_position.y < -20:
		respawn()

	sync_timer += delta

	if sync_timer >= 0.05:
		sync_timer = 0.0
		sync_player.rpc(
			global_position,
			rotation.y,
			pitch
		)


func _process(delta):
	if is_multiplayer_authority():
		return

	global_position = global_position.lerp(
		target_position,
		delta * 10.0
	)

	rotation.y = lerp_angle(
		rotation.y,
		target_yaw,
		delta * 10.0
	)

	head.rotation.x = lerp_angle(
		head.rotation.x,
		target_pitch,
		delta * 10.0
	)


@rpc("any_peer", "unreliable")
func sync_player(pos: Vector3, player_yaw: float, player_pitch: float):
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return

	target_position = pos
	target_yaw = player_yaw
	target_pitch = player_pitch


func set_checkpoint(pos: Vector3):
	if not is_multiplayer_authority():
		return

	checkpoint_position = pos + Vector3(0, 1.5, 0)


func respawn():
	if not is_multiplayer_authority():
		return

	global_position = checkpoint_position
	velocity = Vector3.ZERO


func finish_game():
	if not is_multiplayer_authority():
		return

	global_position = start_position
	velocity = Vector3.ZERO

	rotation.y = 0.0
	pitch = 0.0
	head.rotation = Vector3.ZERO

	checkpoint_position = start_position

	target_position = start_position
	target_yaw = 0.0
	target_pitch = 0.0

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

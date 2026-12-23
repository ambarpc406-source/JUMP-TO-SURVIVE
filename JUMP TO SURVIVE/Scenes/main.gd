
extends Node3D

const PORT: int = 7000
const MAX_CLIENTS: int = 1

const PLAYER_SCENE = preload("res://Scenes/Player.tscn")
const ARENA_SCENE = preload("res://Scenes/Arena.tscn")

@onready var players: Node3D = $Players
@onready var ui: CanvasLayer = $UI

@onready var ip_input: LineEdit = $UI/Control/CenterContainer/PanelContainer/VBoxContainer/IPInput

@onready var host_button: Button = $UI/Control/CenterContainer/PanelContainer/VBoxContainer/HostButton

@onready var join_button: Button = $UI/Control/CenterContainer/PanelContainer/VBoxContainer/JoinButton

@onready var status_label: Label = $UI/Control/CenterContainer/PanelContainer/VBoxContainer/StatusLabel


func _ready():

	# LOAD ARENA
	var arena = ARENA_SCENE.instantiate()

	add_child(arena)

	move_child(arena, 0)

	# CONNECT BUTTONS
	host_button.pressed.connect(host_game)
	join_button.pressed.connect(join_game)

	# MULTIPLAYER SIGNALS
	multiplayer.peer_connected.connect(_on_peer_connected)

	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

	multiplayer.connected_to_server.connect(_on_connected)

	multiplayer.connection_failed.connect(_on_connection_failed)

	multiplayer.server_disconnected.connect(_on_server_disconnected)

	status_label.text = "Choose Host or Join"


# HOST GAME
func host_game():

	var peer = ENetMultiplayerPeer.new()

	var error = peer.create_server(PORT, MAX_CLIENTS)

	if error != OK:

		status_label.text = "Could not create server: " + str(error)

		return

	multiplayer.multiplayer_peer = peer

	status_label.text = "Hosting game..."

	ui.visible = false

	# SPAWN HOST PLAYER
	spawn_player.rpc(1)

	print("SERVER STARTED ON PORT ", PORT)


# JOIN GAME
func join_game():

	var address = ip_input.text.strip_edges()

	if address.is_empty():

		status_label.text = "Enter host IP address"

		return

	var peer = ENetMultiplayerPeer.new()

	var error = peer.create_client(address, PORT)

	if error != OK:

		status_label.text = "Could not connect: " + str(error)

		return

	multiplayer.multiplayer_peer = peer

	status_label.text = "Connecting to host..."

	host_button.disabled = true
	join_button.disabled = true

	print("CONNECTING TO ", address)


# PLAYER CONNECTED
func _on_peer_connected(id: int):

	if not multiplayer.is_server():
		return

	print("PLAYER CONNECTED: ", id)

	# ALL CONNECTED PLAYER IDS
	var ids = multiplayer.get_peers()

	ids.append(1)

	# SPAWN EVERY PLAYER ON ALL COMPUTERS
	for peer_id in ids:

		spawn_player.rpc(peer_id)


# SPAWN PLAYER
@rpc("authority", "call_local", "reliable")
func spawn_player(peer_id: int):

	var player_name = "Player_" + str(peer_id)

	# PREVENT DUPLICATES
	if players.has_node(player_name):
		return

	var player = PLAYER_SCENE.instantiate()

	player.name = player_name

	# ASSIGN MULTIPLAYER AUTHORITY
	player.set_multiplayer_authority(peer_id)

	# PLAYER SPAWN POSITIONS
	if peer_id == 1:

		player.position = Vector3(0, 0, 0)

		player.rotation.y = 0

	else:

		player.position = Vector3(0, 0, 0)

		player.rotation.y = PI

	players.add_child(player)

	print("SPAWNED ", player_name, " AT ", player.global_position)


# CLIENT CONNECTED
func _on_connected():

	status_label.text = "Connected!"

	ui.visible = false

	print("CONNECTED TO SERVER")


# CONNECTION FAILED
func _on_connection_failed():

	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

	status_label.text = "Connection failed. Check IP and port."

	host_button.disabled = false
	join_button.disabled = false


# PLAYER DISCONNECTED
func _on_peer_disconnected(id: int):

	print("PLAYER DISCONNECTED: ", id)

	var player_name = "Player_" + str(id)

	if players.has_node(player_name):

		players.get_node(player_name).queue_free()


# SERVER DISCONNECTED
func _on_server_disconnected():

	status_label.text = "Disconnected from server"

	ui.visible = true

	host_button.disabled = false
	join_button.disabled = false

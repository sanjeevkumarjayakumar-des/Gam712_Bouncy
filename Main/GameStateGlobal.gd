extends Node

var can_be_hunter: bool = true   # used by the spawner to pick the first bomb holder
var player_name: String

var bomb_holder: int = 0         # peer ID of whoever holds the bomb (server only)

var tag_cooldown_ms: int = 2000  # 2 seconds
var last_tag_time: int = -100000

var maxrounds: int = 3
var curr_round: int = 0




# Round timer
var round_length: int = 5      # seconds per round
var time_left: float = 0.0
var timer_running: bool = false
var time_display: int = 0        # what every screen shows
var round_message: String = ""
var _last_sent: int = -1
var _exploding: bool = false

# No passing during an explosion or between rounds
func can_tag_now() -> bool:
	if not timer_running or _exploding:
		return false
	return Time.get_ticks_msec() - last_tag_time >= tag_cooldown_ms

func start_tag_cooldown() -> void:
	last_tag_time = Time.get_ticks_msec()

# The only way the bomb should ever change hands (server only)
func set_bomb_holder(id: int) -> void:
	if not multiplayer.is_server():
		return
	bomb_holder = id
	for p in get_tree().get_nodes_in_group("players"):
		p.set_hunter.rpc(p.name.to_int() == id)

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func _on_peer_connected(_id: int) -> void:
	if multiplayer.is_server():
		if not timer_running and not _exploding and multiplayer.get_peers().size() >= 1:
			start_round()

# If the bomb holder leaves, hand the bomb to someone else
func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server() or id != bomb_holder:
		return
	var others := get_tree().get_nodes_in_group("players").filter(
		func(p): return p.name.to_int() != id)
	if not others.is_empty():
		set_bomb_holder(others.pick_random().name.to_int())

func start_round() -> void:
	if not multiplayer.is_server():
		return
	curr_round += 1
	if curr_round <= maxrounds:
		time_left = round_length
		_last_sent = -1
		timer_running = true
	
	else:
		get_tree().change_scene_to_file("res://Main/score_scene.tscn")

func _process(delta: float) -> void:
	if not timer_running:
		return
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	time_left -= delta
	var whole: int = maxi(ceili(time_left), 0)
	if whole != _last_sent:  # only send when the number changes (once a second)
		_last_sent = whole
		sync_time.rpc(whole)
	if time_left <= 0.0:
		timer_running = false
		_explode()

func _explode() -> void:
	_exploding = true
	var holder: Node = null
	for p in get_tree().get_nodes_in_group("players"):
		#print("explode check: ", p.name, " is_hunter=", p.is_hunter)
		if p.name.to_int() == bomb_holder:
			holder = p
	#print("bomb_holder = ", bomb_holder, " | found = ", holder != null)

	if holder:
		holder.explode_frog.rpc()           # everyone sees the explosion
		show_boom.rpc(holder.get_pname())
	else:
		show_boom.rpc("Somebody")
	await get_tree().create_timer(3.0).timeout

	if not multiplayer.has_multiplayer_peer():
		_exploding = false
		return
	_reset_round()
	_exploding = false
	if multiplayer.get_peers().size() >= 1:
		start_round()

func _reset_round() -> void:
	var players := get_tree().get_nodes_in_group("players")
	if players.is_empty():
		return
	var markers := get_tree().get_nodes_in_group("spawn_points")
	var new_holder = players.pick_random()
	bomb_holder = new_holder.name.to_int()
	start_tag_cooldown()   # no instant pass right after the reset
	for i in players.size():
		var pos := Vector2(150 * i, 0)   # fallback if there are too few markers
		if i < markers.size():
			pos = markers[i].global_position
		# reset_player also resets the animation on every peer
		players[i].reset_player.rpc(pos, players[i] == new_holder)

# Runs on every peer, including the server
@rpc("authority", "call_local", "reliable")
func sync_time(seconds: int) -> void:
	time_display = seconds
	round_message = ""

@rpc("authority", "call_local", "reliable")
func show_boom(holder_name: String) -> void:
	round_message = "ughh! " + holder_name + " Succumbed to the infection"

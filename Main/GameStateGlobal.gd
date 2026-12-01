extends Node

var can_be_hunter: bool = true   # used by the spawner to pick the first bomb holder
var player_name: String

var tag_cooldown_ms: int = 2000  # 2 seconds
var last_tag_time: int = -100000

# Round timer
var round_length: int = 60        # seconds per round
var time_left: float = 0.0
var timer_running: bool = false
var time_display: int = 0         # what every screen shows
var round_message: String = ""    # shown instead of the time (e.g. BOOM)
var _last_sent: int = -1
var _exploding: bool = false

func can_tag_now() -> bool:
	return Time.get_ticks_msec() - last_tag_time >= tag_cooldown_ms

func start_tag_cooldown() -> void:
	last_tag_time = Time.get_ticks_msec()

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)

func _on_peer_connected(_id: int) -> void:
	if multiplayer.is_server():
		# start the first round once two players are in
		if not timer_running and not _exploding and multiplayer.get_peers().size() >= 2:
			start_round()

func start_round() -> void:
	if not multiplayer.is_server():
		return
	time_left = round_length
	_last_sent = -1
	timer_running = true

func _process(delta: float) -> void:
	if not multiplayer.is_server() or not timer_running:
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
	var holder_name := "?"
	for p in get_tree().get_nodes_in_group("players"):
		if p.is_hunter:
			holder_name = p.call("get_pname")
	show_boom.rpc(holder_name)
	await get_tree().create_timer(3.0).timeout
	_exploding = false
	if multiplayer.get_peers().size() >= 2:
		start_round()

# Runs on every peer, including the server
@rpc("authority", "call_local", "reliable")
func sync_time(seconds: int) -> void:
	time_display = seconds
	round_message = ""

@rpc("authority", "call_local", "reliable")
func show_boom(holder_name: String) -> void:
	round_message = "ughh! Player " + holder_name + " Succumbed to the infection"

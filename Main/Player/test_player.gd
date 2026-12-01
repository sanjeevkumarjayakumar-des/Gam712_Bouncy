extends RigidBody2D

@onready var statlabel: Label = $Sprite2D/statlabel
@onready var camera_2d: Camera2D = $Camera2D

var on_air: bool


var is_hunter: bool = false:
	set(value):
		is_hunter = value
		if is_node_ready():
			_update_label()

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	add_to_group("players")
	_update_label()
	if not is_multiplayer_authority():
		freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
		freeze = true
		
	
	camera_2d.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		camera_2d.make_current()

func setup_player_name():
	statlabel.text = GameStateGlobal.player_name


func Boost():
	print(" player boosted ")
	apply_impulse(Vector2(5, -2900), Vector2(0, 0))


func get_pname():
	return statlabel.text



func _update_label() -> void:
	setup_player_name()
	if is_hunter:
		#statlabel.text = "Hunter"
		$Sprite2D.self_modulate = Color(0.672, 0.0, 0.0, 1.0)
	else:
		#statlabel.text = "Player"
		$Sprite2D.self_modulate = Color(1.0, 1.0, 1.0, 1.0)

func can_be_tagged() -> bool:
	return not is_hunter

# Runs on every peer. Only the server is allowed to trigger it.
@rpc("any_peer", "call_local", "reliable")
func set_hunter(value: bool) -> void:
	if multiplayer.get_remote_sender_id() not in [0, 1]:
		return
	is_hunter = value  

func _physics_process(_delta: float) -> void:
	if !is_multiplayer_authority():
		return

	if Input.is_action_just_pressed("RightPush"):
		apply_impulse(Vector2(-300, 5), Vector2(10, 0))
	elif Input.is_action_just_pressed("LeftPush"):
		apply_impulse(Vector2(300, 5), Vector2(-10, 0))
	elif Input.is_action_just_pressed("UpPush") :
			apply_impulse(Vector2(5, -600), Vector2(0, 10))
			#on_air = true

func _on_tag_area_player_body_entered(body: Node2D) -> void:
	if not multiplayer.is_server() or not is_hunter:
		return
	if body != self and body.has_method("can_be_tagged") and body.can_be_tagged():
		if not GameStateGlobal.can_tag_now():
			return
		GameStateGlobal.start_tag_cooldown()

		body.set_hunter.rpc(true)
		set_hunter.rpc(false)

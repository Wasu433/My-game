class_name Player
extends Actor
## The heroine. 4-direction movement (RPG Maker style), Shift to run,
## Z / Enter / Space to inspect whatever she is facing.

signal moved(distance: float)

const WALK_SPEED := 80.0
const RUN_SPEED := 150.0

var camera: Camera2D
var _probe: Area2D


func _ready() -> void:
	# Real art (cut from assets/characters/heroine/source/ by a script).
	sprites = {
		Vector2.DOWN: preload("res://assets/characters/heroine/heroine_down.png"),
		Vector2.UP: preload("res://assets/characters/heroine/heroine_up.png"),
		Vector2.LEFT: preload("res://assets/characters/heroine/heroine_left.png"),
		Vector2.RIGHT: preload("res://assets/characters/heroine/heroine_right.png"),
	}
	sprite_eyes_closed = preload("res://assets/characters/heroine/heroine_down_closed.png")
	# The textures are 4x the drawn size; smooth filtering keeps them clean when shrunk.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	# Fallback colors for the code drawing (only used if the sprites are removed),
	# matching the model: long black hair, red eyes, white shirt, red skirt, black socks.
	hair_color = Color("#16141c")
	eye_color = Color("#c4202a")
	two_piece = true
	shirt_color = Color("#f4f2f0")
	skirt_color = Color("#c0282f")
	sock_color = Color("#1a1a20")
	hair_length = 17.0

	# A small area in front of her that finds Interactables.
	_probe = Area2D.new()
	_probe.collision_layer = 0
	_probe.collision_mask = 2  # Interactables
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	_probe.add_child(shape)
	add_child(_probe)

	camera = Camera2D.new()
	camera.zoom = Vector2(2, 2)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)


## Keeps the camera inside `rect`. If the area is smaller than the screen, it gets centered.
func set_camera_limits(rect: Rect2) -> void:
	var view := get_viewport_rect().size / camera.zoom
	# The side borders cover part of the screen, so let the camera scroll further
	# until the edges of the level are visible inside the borders.
	var border := ScreenFrame.WIDTH / camera.zoom.x if Game.frame.visible else 0.0
	var r := rect.grow_individual(border, 0, border, 0)
	if r.size.x < view.x:
		r = r.grow_individual((view.x - r.size.x) / 2.0, 0, (view.x - r.size.x) / 2.0, 0)
	if r.size.y < view.y:
		r = r.grow_individual(0, (view.y - r.size.y) / 2.0, 0, (view.y - r.size.y) / 2.0)
	camera.limit_left = int(r.position.x)
	camera.limit_top = int(r.position.y)
	camera.limit_right = int(r.end.x)
	camera.limit_bottom = int(r.end.y)
	camera.reset_smoothing()


func _physics_process(_delta: float) -> void:
	var input := Vector2.ZERO
	if not Game.busy:
		input = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_up", "move_down"))
		if input.x != 0.0:
			input.y = 0.0  # 4 directions only
	if input != Vector2.ZERO:
		facing = Vector2(signf(input.x), signf(input.y))

	var speed := RUN_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	velocity = input.normalized() * speed
	var before := global_position
	move_and_slide()
	var dist := global_position.distance_to(before)
	moving = dist > 0.05
	if moving:
		moved.emit(dist)

	_probe.position = Vector2(0, -4) + facing * 12.0
	if not Game.busy and Input.is_action_just_pressed("interact"):
		_try_interact()
	elif not Game.busy and Input.is_action_just_pressed("talk_party"):
		_talk_to_party()


## E: talk to the party member walking with her (no need to walk up to them).
func _talk_to_party() -> void:
	for node in get_tree().get_nodes_in_group(Follower.PARTY_GROUP):
		var member := node as Follower
		if member and member.following and member.leader == self:
			member.talk()
			return


func _try_interact() -> void:
	var best: Interactable = null
	var best_dist := INF
	for area in _probe.get_overlapping_areas():
		var target := area as Interactable
		if target == null or not target.enabled:
			continue
		var d := target.global_position.distance_to(_probe.global_position)
		if d < best_dist:
			best = target
			best_dist = d
	if best:
		best.interact()

@tool
extends Node2D
## The yard above the flower garden, with a wooden log cabin at the top (Arc 1).
## Like the garden, it is one picture (BG_TEXTURE) drawn at 1 / ART_SCALE size, and
## everything solid is a box in SOLIDS.
## The picture is drawn by assets/environments/wooden_house/source/HouseBuild.cs (with the
## shared helpers in assets/environments/pixel_art/PixelArt.cs). That script also prints
## SOLIDS and LOOKS below, so paste them here again after changing the picture.
##
## She comes in at the bottom of the stone path, from the garden's top exit.
## Down (bottom of the path) = back to the garden, at its top exit.

const ART_SCALE := 2.0
const BG_TEXTURE := preload("res://assets/environments/wooden_house/wooden_house.png")
const GARDEN_SCENE := "res://scenes/flower_garden/flower_garden.tscn"
## Where the cabin door leads (inside the house, ground floor). Empty = it doesn't open yet.
const INSIDE_SCENE := "res://scenes/house/house_floor_1.tscn"

# ============================================================
#  LAYOUT. All numbers are in PICTURE pixels. Rect2(x, y, width, height).
#  Tick "show_guides" in the Inspector to see them over the picture.
# ============================================================

## Solid things. Lamp posts aren't solid (they're thin), so the path stays easy to walk.
## Made by HouseBuild.cs: if you change the picture there, paste its new lists here.
## Round things are cut into a few strips.
const SOLIDS := [
	Rect2(0, 0, 1440, 54),  # Hedge, top
	Rect2(0, 0, 60, 960),  # Hedge, left
	Rect2(1380, 0, 60, 960),  # Hedge, right
	Rect2(0, 900, 615, 60),  # Hedge, bottom-left
	Rect2(825, 900, 615, 60),  # Hedge, bottom-right
	Rect2(369, 345, 102, 18),  # Bed, small left
	Rect2(354, 363, 132, 36),  # Bed, small left (2)
	Rect2(360, 399, 120, 18),  # Bed, small left (3)
	Rect2(402, 417, 36, 9),  # Bed, small left (4)
	Rect2(969, 345, 102, 18),  # Bed, small right
	Rect2(954, 363, 132, 36),  # Bed, small right (2)
	Rect2(960, 399, 120, 18),  # Bed, small right (3)
	Rect2(1002, 417, 36, 9),  # Bed, small right (4)
	Rect2(213, 495, 174, 18),  # Bed, big left
	Rect2(174, 513, 252, 18),  # Bed, big left (2)
	Rect2(150, 531, 300, 18),  # Bed, big left (3)
	Rect2(135, 549, 330, 18),  # Bed, big left (4)
	Rect2(129, 567, 342, 18),  # Bed, big left (5)
	Rect2(126, 585, 348, 36),  # Bed, big left (6)
	Rect2(129, 621, 342, 18),  # Bed, big left (7)
	Rect2(141, 639, 318, 18),  # Bed, big left (8)
	Rect2(156, 657, 288, 18),  # Bed, big left (9)
	Rect2(186, 675, 228, 18),  # Bed, big left (10)
	Rect2(234, 693, 132, 15),  # Bed, big left (11)
	Rect2(1053, 495, 174, 18),  # Bed, big right
	Rect2(1014, 513, 252, 18),  # Bed, big right (2)
	Rect2(990, 531, 300, 18),  # Bed, big right (3)
	Rect2(975, 549, 330, 18),  # Bed, big right (4)
	Rect2(969, 567, 342, 18),  # Bed, big right (5)
	Rect2(966, 585, 348, 36),  # Bed, big right (6)
	Rect2(969, 621, 342, 18),  # Bed, big right (7)
	Rect2(981, 639, 318, 18),  # Bed, big right (8)
	Rect2(996, 657, 288, 18),  # Bed, big right (9)
	Rect2(1026, 675, 228, 18),  # Bed, big right (10)
	Rect2(1074, 693, 132, 15),  # Bed, big right (11)
	Rect2(138, 90, 96, 18),  # Tree, top-left
	Rect2(114, 108, 144, 18),  # Tree, top-left (2)
	Rect2(102, 126, 168, 18),  # Tree, top-left (3)
	Rect2(96, 144, 180, 36),  # Tree, top-left (4)
	Rect2(99, 180, 174, 18),  # Tree, top-left (5)
	Rect2(105, 198, 162, 18),  # Tree, top-left (6)
	Rect2(120, 216, 132, 18),  # Tree, top-left (7)
	Rect2(156, 234, 60, 18),  # Tree, top-left (8)
	Rect2(174, 252, 27, 48),  # Tree, top-left (9)
	Rect2(1206, 90, 96, 18),  # Tree, top-right
	Rect2(1182, 108, 144, 18),  # Tree, top-right (2)
	Rect2(1170, 126, 168, 18),  # Tree, top-right (3)
	Rect2(1164, 144, 180, 36),  # Tree, top-right (4)
	Rect2(1167, 180, 174, 18),  # Tree, top-right (5)
	Rect2(1173, 198, 162, 18),  # Tree, top-right (6)
	Rect2(1188, 216, 132, 18),  # Tree, top-right (7)
	Rect2(1224, 234, 60, 18),  # Tree, top-right (8)
	Rect2(1242, 252, 27, 48),  # Tree, top-right (9)
	Rect2(492, 0, 456, 195),  # Cabin roof and chimney
	Rect2(516, 195, 408, 117),  # Cabin walls (the steps are walkable)
	Rect2(888, 786, 90, 39),  # Bench
	Rect2(93, 720, 54, 18),  # Bush, left
	Rect2(84, 738, 72, 36),  # Bush, left (2)
	Rect2(93, 774, 54, 18),  # Bush, left (3)
	Rect2(1293, 720, 54, 18),  # Bush, right
	Rect2(1284, 738, 72, 36),  # Bush, right (2)
	Rect2(1293, 774, 54, 18),  # Bush, right (3)
]

## Things she can inspect: id -> rect. The dialogue key is "house_" + the part of the id
## before any "_" (so "window_1" and "window_2" both read "house_window").
const LOOKS := {
	"door": Rect2(690, 300, 60, 36),
	"window_1": Rect2(564, 288, 66, 36),
	"window_2": Rect2(810, 288, 66, 36),
	"bench": Rect2(885, 780, 96, 51),
}

const EXIT_DOWN_X := Vector2(615, 825)  # Bottom of the stone path
const EXIT_MARGIN := 10.0               # Game pixels from the edge that count as "walked out"
const START := Vector2(720, 915)        # Where she arrives (picture pixels), facing up
const START_DOOR := Vector2(720, 352)   # Coming out of the house, facing down

## The door (picture pixels). When Maria is with her, Maria opens it.
const DOOR_OPENING := Rect2(693, 225, 54, 87)  # The doorway, drawn dark once the door is open
const DOOR_STEPS := Rect2(681, 312, 78, 24)    # Walking up into the door from here = going in
const PLAYER_ASIDE := Vector2(672, 354)        # She steps aside here so Maria can reach the door
const MARIA_AT_DOOR := Vector2(720, 330)       # Maria opens the door from here
const MARIA_WAITS := Vector2(786, 336)         # Then waits here, next to the steps

## Editor only: red boxes for SOLIDS, cyan for LOOKS, green for the exit.
@export var show_guides := false:
	set(value):
		show_guides = value
		queue_redraw()

var _player: Player
var _follower: Follower
var _leaving := false
var _busy := false
var _door_open := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint():
		return
	Game.frame.visible = true
	y_sort_enabled = true
	var mood := CanvasModulate.new()
	mood.color = Color(0.94, 0.95, 1.0)
	add_child(mood)

	var size := _size()
	_add_body(Rect2(-16, -16, size.x + 32, 16))
	_add_body(Rect2(-16, size.y, size.x + 32, 16))
	_add_body(Rect2(-16, 0, 16, size.y))
	_add_body(Rect2(size.x, 0, 16, size.y))
	for r: Rect2 in SOLIDS:
		_add_body(_to_game(r))
	for id: String in LOOKS:
		var look := Interactable.new(id, _to_game(LOOKS[id]))
		look.interacted.connect(_on_look)
		add_child(look)

	_player = Player.new()
	if Game.flags.get("yard_entry", "") == "door":
		_player.position = START_DOOR / ART_SCALE
		_player.facing = Vector2.DOWN
	else:
		_player.position = START / ART_SCALE
		_player.facing = Vector2.UP
	Game.flags.erase("yard_entry")
	add_child(_player)
	_player.set_camera_limits(Rect2(Vector2.ZERO, size))
	_follower = Follower.add_maria(self, _player)  # Maria walks behind her once she has joined.
	_door_open = Game.flags.get("house_door_open", false)
	queue_redraw()
	_arrive()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / ART_SCALE)
	draw_texture(BG_TEXTURE, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _door_open:
		# Dark doorway, the door swung inward on the left, and the threshold.
		var r := _to_game(DOOR_OPENING)
		draw_rect(r, Color("#120d10"))
		draw_rect(Rect2(r.position, Vector2(4.5, r.size.y)), Color("#553624"))
		draw_rect(Rect2(r.position.x + 4.5, r.position.y, 1.5, r.size.y), Color("#2e1d14"))
		draw_rect(Rect2(r.position.x, r.end.y - 1.5, r.size.x, 1.5), Color("#3d281d"))
	if not (show_guides and Engine.is_editor_hint()):
		return
	for r: Rect2 in SOLIDS:
		draw_rect(_to_game(r), Color(1, 0, 0, 0.8), false, 1.0)
	for id: String in LOOKS:
		draw_rect(_to_game(LOOKS[id]), Color(0, 1, 1, 0.8), false, 1.0)
	var size := _size()
	draw_line(Vector2(EXIT_DOWN_X.x / ART_SCALE, size.y), Vector2(EXIT_DOWN_X.y / ART_SCALE, size.y), Color.GREEN, 3.0)
	draw_circle(START / ART_SCALE, 3.0, Color.CYAN)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _leaving or not _player:
		return
	var p := _player.position
	var x := p.x * ART_SCALE
	if p.y > _size().y - EXIT_MARGIN and x >= EXIT_DOWN_X.x and x <= EXIT_DOWN_X.y:
		_leaving = true
		Game.flags["garden_entry"] = "top"
		Game.change_scene(GARDEN_SCENE)
	elif _door_open and not _busy and not Game.busy and _player.moving and _player.facing == Vector2.UP \
			and _to_game(DOOR_STEPS).has_point(p):
		_enter_house()


func _arrive() -> void:
	Game.lock()
	await Game.fade_in(0.8)
	if not Game.flags.get("house_seen", false):
		Game.flags["house_seen"] = true
		await Game.say("house_arrive")
		if _follower:
			# First time here with Maria: they talk.
			var was := _player.facing
			_follower.face_leader()
			await get_tree().create_timer(0.3).timeout
			await Game.say("house_arrive_maria")
			_player.facing = was
	Game.unlock()


func _on_look(id: String) -> void:
	if id == "door":
		if _door_open:
			_enter_house()
		elif _follower:
			_maria_opens_door()
		else:
			await Game.say("house_door")  # Locked (she has no one to open it).
		return
	await Game.say("house_" + id.get_slice("_", 0))


## Maria walks up to the door and opens it, then waits beside the steps.
func _maria_opens_door() -> void:
	if _busy:
		return
	_busy = true
	Game.lock()
	_follower.following = false
	_follower.facing = Actor.dir_to_facing(_player.position - _follower.position)
	await Game.say("house_door_maria")
	await _player.walk_to(PLAYER_ASIDE / ART_SCALE, 80.0)
	_player.facing = Vector2.UP
	await _follower.walk_to(MARIA_AT_DOOR / ART_SCALE, 70.0)
	_follower.facing = Vector2.UP
	await get_tree().create_timer(0.5).timeout
	_door_open = true
	Game.flags["house_door_open"] = true
	queue_redraw()
	await Game.say("house_door_open")
	await _follower.walk_to(MARIA_WAITS / ART_SCALE, 70.0)
	_follower.facing = Vector2.LEFT
	await Game.say("house_door_in")
	Game.unlock()
	_busy = false


## Going in through the open door. Maria goes in first.
func _enter_house() -> void:
	if INSIDE_SCENE == "":
		# The inside of the house isn't made yet.
		_player.position.y += 10.0
		Game.toast("ข้างในบ้านยังไม่ได้ทำ", 2.0)
		return
	_busy = true
	_leaving = true
	Game.lock()
	var inside := _to_game(DOOR_OPENING).get_center() + Vector2(0, 20)
	if _follower:
		_follower.following = false
		await _follower.walk_to(inside, 80.0)
		create_tween().tween_property(_follower, "modulate:a", 0.0, 0.3)
	await _player.walk_to(inside, 80.0)
	Game.change_scene(INSIDE_SCENE)


## Size of the yard in game pixels.
func _size() -> Vector2:
	return BG_TEXTURE.get_size() / ART_SCALE


func _to_game(r: Rect2) -> Rect2:
	return Rect2(r.position / ART_SCALE, r.size / ART_SCALE)


func _add_body(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

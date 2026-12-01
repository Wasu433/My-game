@tool
extends PictureLevel
## Inside the wooden house, ground floor. In from the front door at the bottom: the entrance
## hall leads up into the living room (dining table, sofa, TV, stairs up on the right).
## The kitchen is through the doorway on the left of the living room; the bathroom is off
## the hall.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs, which
## also prints SOLIDS and LOOKS below (paste them in again after changing the picture).
## Dialogue: data/dialogue/house.json ("home_" + id).

const BG := preload("res://assets/environments/house_interior/house_floor_1.png")
const YARD_SCENE := "res://scenes/wooden_house/wooden_house.tscn"
const UPSTAIRS_SCENE := "res://scenes/house/house_floor_2.tscn"

## Made by InteriorBuild.cs. Walls, the void and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 1200, 192),  # Wall / furniture
	Rect2(0, 192, 372, 48),  # Wall / furniture (2)
	Rect2(636, 192, 120, 24),  # Wall / furniture (3)
	Rect2(996, 192, 12, 228),  # Wall / furniture (4)
	Rect2(1128, 192, 72, 720),  # Wall / furniture (5)
	Rect2(381, 210, 36, 30),  # Wall / furniture (6)
	Rect2(0, 240, 72, 672),  # Wall / furniture (7)
	Rect2(354, 240, 18, 108),  # Wall / furniture (8)
	Rect2(414, 246, 150, 156),  # Wall / furniture (9)
	Rect2(654, 312, 84, 42),  # Wall / furniture (10)
	Rect2(144, 336, 132, 132),  # Wall / furniture (11)
	Rect2(612, 408, 168, 48),  # Wall / furniture (12)
	Rect2(804, 438, 18, 15),  # Wall / furniture (13)
	Rect2(354, 480, 18, 432),  # Wall / furniture (14)
	Rect2(78, 528, 30, 36),  # Wall / furniture (15)
	Rect2(1080, 528, 36, 30),  # Wall / furniture (16)
	Rect2(72, 570, 282, 342),  # Wall / furniture (17)
	Rect2(372, 570, 288, 72),  # Wall / furniture (18)
	Rect2(768, 570, 360, 72),  # Wall / furniture (19)
	Rect2(372, 642, 18, 270),  # Wall / furniture (20)
	Rect2(402, 642, 126, 78),  # Wall / furniture (21)
	Rect2(558, 642, 48, 54),  # Wall / furniture (22)
	Rect2(624, 642, 18, 90),  # Wall / furniture (23)
	Rect2(786, 642, 342, 270),  # Wall / furniture (24)
	Rect2(756, 666, 30, 90),  # Wall / furniture (25)
	Rect2(390, 762, 48, 66),  # Wall / furniture (26)
	Rect2(624, 822, 18, 90),  # Wall / furniture (27)
	Rect2(390, 876, 234, 36),  # Wall / furniture (28)
	Rect2(642, 876, 42, 36),  # Wall / furniture (29)
	Rect2(744, 876, 42, 36),  # Wall / furniture (30)
]

const LOOKS := {
	"tv": Rect2(630, 168, 132, 60),
	"sofa": Rect2(600, 396, 192, 72),
	"dining": Rect2(408, 240, 162, 174),
	"plant_1": Rect2(375, 192, 48, 60),
	"plant_2": Rect2(1074, 510, 48, 60),
	"frame_1": Rect2(546, 162, 48, 42),
	"frame_2": Rect2(786, 162, 48, 42),
	"window_1": Rect2(432, 162, 90, 42),
	"window_2": Rect2(864, 162, 90, 42),
	"stove": Rect2(138, 186, 60, 66),
	"sink": Rect2(276, 186, 72, 66),
	"fridge": Rect2(72, 180, 60, 72),
	"tub": Rect2(396, 630, 138, 102),
	"toilet": Rect2(552, 630, 60, 78),
	"basin": Rect2(384, 750, 66, 90),
	"shoes": Rect2(744, 654, 48, 114),
}

## Picture pixels.
const FRONT_DOOR_X := Vector2(684, 744)        # Walking out of the bottom here = back to the yard
const STAIRS_TOP := Rect2(1008, 192, 108, 36)  # Walking up into here = upstairs
const START_DOOR := Vector2(714, 852)          # Coming in from the yard, facing up
const START_STAIRS := Vector2(1062, 450)       # Coming down the stairs, facing down

## First time in: Maria leads her up the hall to the dining table, then goes to the kitchen
## to make tea (picture pixels). After that Maria stays in the kitchen and no longer follows.
const MARIA_LEADS := [Vector2(744, 820), Vector2(744, 600), Vector2(588, 380)]
const PLAYER_FOLLOWS := [Vector2(714, 600), Vector2(500, 440)]
const MARIA_TO_KITCHEN := [Vector2(588, 450), Vector2(366, 420), Vector2(240, 258)]
const MARIA_IN_KITCHEN := Vector2(240, 258)    # At the counter, facing it
## Sitting at the dining table (bottom-left chair, facing the table).
const CHAIR_FRONT := Vector2(453, 430)
const CHAIR_SEAT := Vector2(453, 390)

var _maria_walking := false
var _sitting := false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	# Coming back later: Maria is still busy in the kitchen.
	if Game.flags.get("maria_in_kitchen", false) and _follower == null:
		_follower = Follower.maria()
		_follower.leader = _player
		_follower.following = false
		_follower.talk_key = "home_maria_kitchen"
		_follower.position = MARIA_IN_KITCHEN / ART_SCALE
		_follower.facing = Vector2.UP
		add_child(_follower)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _sitting or Game.busy:
		return
	# Any move key gets her up from the chair.
	if Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") \
			or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right"):
		_stand_up()


func _texture() -> Texture2D:
	return BG


func _solids() -> Array:
	return SOLIDS


func _looks() -> Dictionary:
	return LOOKS


func _dialogue_prefix() -> String:
	return "home_"


func _start() -> Array:
	var entry: String = Game.flags.get("house_entry", "")
	Game.flags.erase("house_entry")
	if entry == "upstairs":
		return [START_STAIRS, Vector2.DOWN]
	return [START_DOOR, Vector2.UP]


func _arrived() -> void:
	if Game.flags.get("home_seen", false):
		return
	Game.flags["home_seen"] = true
	await Game.say("home_arrive")
	if _follower == null:
		return
	# Maria walks ahead up the hall to the dining table; the heroine follows her.
	_follower.following = false
	_follow_path(_follower, MARIA_LEADS, 70.0)
	await get_tree().create_timer(0.6).timeout
	await _walk_path(_player, PLAYER_FOLLOWS, 70.0)
	while _maria_walking:
		await get_tree().process_frame
	_player.facing = Vector2.RIGHT
	_follower.facing = Vector2.LEFT
	await Game.say("home_tea")
	# She goes off to the kitchen and stays there. She's no longer in the party.
	Game.flags["maria_follows"] = false
	Game.flags["maria_in_kitchen"] = true
	_follower.talk_key = "home_maria_kitchen"
	await _walk_path(_follower, MARIA_TO_KITCHEN, 70.0)
	_follower.facing = Vector2.UP
	Game.toast("ไปนั่งรอที่โต๊ะทานข้าว", 3.0)


## Walks `actor` through `points` (picture pixels), one after the other.
func _walk_path(actor: Actor, points: Array, speed: float) -> void:
	for p: Vector2 in points:
		await actor.walk_to(p / ART_SCALE, speed)


## Like _walk_path, but doesn't wait: _maria_walking is true until she gets there.
func _follow_path(actor: Actor, points: Array, speed: float) -> void:
	_maria_walking = true
	await _walk_path(actor, points, speed)
	_maria_walking = false


func _on_look(id: String) -> void:
	if id == "dining" and Game.flags.get("maria_in_kitchen", false) and not _sitting:
		_offer_seat()
		return
	super(id)


func _offer_seat() -> void:
	var pick := await Game.choose("นั่งรอที่โต๊ะไหม?", ["นั่ง", "ยังก่อน"], 1)
	if pick != 0:
		return
	Game.lock()
	await _player.walk_to(CHAIR_FRONT / ART_SCALE, 70.0)
	await _player.walk_to(CHAIR_SEAT / ART_SCALE, 40.0)
	_player.facing = Vector2.UP
	_player.set_physics_process(false)  # She stays on the chair until a move key is pressed.
	_sitting = true
	await Game.say("home_sit")
	Game.unlock()
	# What happens next (Maria coming back with the tea) isn't designed yet.


func _stand_up() -> void:
	_sitting = false
	Game.lock()
	await _player.walk_to(CHAIR_FRONT / ART_SCALE, 50.0)
	_player.set_physics_process(true)
	Game.unlock()


func _check_exits(p: Vector2) -> void:
	if p.y > BG.get_height() - EXIT_MARGIN * ART_SCALE and p.x >= FRONT_DOOR_X.x and p.x <= FRONT_DOOR_X.y:
		go_to(YARD_SCENE, "yard_entry", "door")
	elif STAIRS_TOP.has_point(p) and _player.moving and _player.facing == Vector2.UP:
		go_to(UPSTAIRS_SCENE, "house_entry", "downstairs")

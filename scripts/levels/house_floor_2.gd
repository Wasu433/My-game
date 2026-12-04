@tool
extends PictureLevel
## Upstairs in the wooden house: just the corridor. Three closed doors in its back wall; walking
## up into one goes to that room's own map (big bedroom, bathroom, small bedroom). The stairs
## down are at the right end.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs, which
## also prints SOLIDS and LOOKS below (paste them in again after changing the picture).
## Dialogue: data/dialogue/house.json ("home_" + id).

const BG := preload("res://assets/environments/house_interior/house_floor_2.png")
## The same place gone old and about to fall apart (after the tea party: Game.flags["house_ruined"]).
const BG_RUINED := preload("res://assets/environments/house_interior/house_floor_2_ruined.png")
const DOWNSTAIRS_SCENE := "res://scenes/house/house_floor_1.tscn"

## Made by InteriorBuild.cs. Walls, the void and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 1200, 120),  # Wall / furniture
	Rect2(0, 120, 72, 228),  # Wall / furniture (2)
	Rect2(1128, 120, 72, 228),  # Wall / furniture (3)
	Rect2(75, 147, 36, 27),  # Wall / furniture (4)
	Rect2(1014, 168, 12, 180),  # Wall / furniture (5)
	Rect2(72, 306, 942, 42),  # Wall / furniture (6)
	Rect2(1026, 306, 102, 42),  # Wall / furniture (7)
]

const LOOKS := {
	"frame_4": Rect2(114, 90, 48, 48),
	"frame_5": Rect2(396, 90, 48, 48),
	"frame_6": Rect2(684, 90, 48, 48),
	"plant_3": Rect2(72, 132, 48, 54),
}

## The rooms behind the doors: house_entry value -> [scene, door's x range, where she stands
## when she comes back out (facing down)]. Picture pixels.
const ROOMS := {
	"bedroom_1": ["res://scenes/house/house_bedroom_1.tscn", Vector2(222, 288), Vector2(255, 156)],
	"bathroom_2": ["res://scenes/house/house_bathroom_2.tscn", Vector2(546, 612), Vector2(579, 156)],
	"bedroom_2": ["res://scenes/house/house_bedroom_2.tscn", Vector2(822, 888), Vector2(855, 156)],
}
## Doors that won't open (both bedrooms) until she has KEY_ITEM (in Game.flags["items"]).
## The key is in the chest in the basement under the living room (house_basement.gd).
const LOCKED := ["bedroom_1", "bedroom_2"]
const KEY_ITEM := "กุญแจเก่า"
const DOOR_Y := 150.0                             # Above this (picture px), at a door = going in
const STAIRS_BOTTOM := Rect2(1026, 276, 102, 30)  # Walking down into here = downstairs
const START_STAIRS := Vector2(990, 180)           # Coming up the stairs, facing left


func _texture() -> Texture2D:
	return BG_RUINED if not Engine.is_editor_hint() and Game.flags.get("house_ruined", false) else BG


func _solids() -> Array:
	return SOLIDS


func _looks() -> Dictionary:
	return LOOKS


func _dialogue_prefix() -> String:
	return "home_"


## In the ruined house, "ruin_" lines are used where they exist.
func _alt_prefix() -> String:
	return "ruin_" if Game.flags.get("house_ruined", false) else ""


func _start() -> Array:
	var entry: String = Game.flags.get("house_entry", "")
	Game.flags.erase("house_entry")
	if ROOMS.has(entry):
		return [ROOMS[entry][2], Vector2.DOWN]
	return [START_STAIRS, Vector2.LEFT]


func _arrived() -> void:
	if not Game.flags.get("home_upstairs_seen", false):
		Game.flags["home_upstairs_seen"] = true
		await Game.say("home_upstairs")


func _check_exits(p: Vector2) -> void:
	if STAIRS_BOTTOM.has_point(p) and _player.moving and _player.facing == Vector2.DOWN:
		go_to(DOWNSTAIRS_SCENE, "house_entry", "upstairs")
		return
	if p.y > DOOR_Y or not _player.moving or _player.facing != Vector2.UP:
		return
	for room: String in ROOMS:
		var xs: Vector2 = ROOMS[room][1]
		if p.x >= xs.x and p.x <= xs.y:
			if room in LOCKED and not Game.has_item(KEY_ITEM):
				_player.position.y += 8.0  # Step back from the door
				var ruined: bool = Game.flags.get("house_ruined", false)
				await Game.say("ruin_locked" if ruined else "home_locked")
			else:
				go_to(ROOMS[room][0])
			return

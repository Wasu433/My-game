@tool
extends PictureLevel
## Upstairs in the wooden house: the bathroom, on its own map. The way out is the gap in the
## bottom wall, back to the corridor (house_floor_2), in front of this room's door.
## The picture is drawn by assets/environments/house_interior/source/InteriorBuild.cs, which
## also prints SOLIDS and LOOKS below (paste them in again after changing the picture).
## Dialogue: data/dialogue/house.json ("home_" + id).

const BG := preload("res://assets/environments/house_interior/house_bathroom_2.png")
## The same place gone old and about to fall apart (after the tea party: Game.flags["house_ruined"]).
const BG_RUINED := preload("res://assets/environments/house_interior/house_bathroom_2_ruined.png")
const CORRIDOR_SCENE := "res://scenes/house/house_floor_2.tscn"

## Made by InteriorBuild.cs. Walls, the void and furniture, cut into boxes.
const SOLIDS := [
	Rect2(0, 0, 480, 120),  # Wall / furniture
	Rect2(0, 120, 72, 390),  # Wall / furniture (2)
	Rect2(84, 120, 132, 72),  # Wall / furniture (3)
	Rect2(336, 120, 48, 54),  # Wall / furniture (4)
	Rect2(408, 120, 72, 390),  # Wall / furniture (5)
	Rect2(354, 288, 54, 60),  # Wall / furniture (6)
	Rect2(72, 444, 132, 66),  # Wall / furniture (7)
	Rect2(276, 444, 132, 66),  # Wall / furniture (8)
]

const LOOKS := {
	"tub": Rect2(78, 114, 144, 90),
	"toilet": Rect2(330, 114, 60, 72),
	"basin": Rect2(342, 282, 66, 72),
}

## Picture pixels.
const DOOR_X := Vector2(204, 276)    # Walking out of the bottom here = back to the corridor
const START := Vector2(240, 420)    # Where she comes in, facing up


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
	return [START, Vector2.UP]


func _check_exits(p: Vector2) -> void:
	if p.y > BG.get_height() - EXIT_MARGIN * ART_SCALE and p.x >= DOOR_X.x and p.x <= DOOR_X.y:
		go_to(CORRIDOR_SCENE, "house_entry", "bathroom_2")
